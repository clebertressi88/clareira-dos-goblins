extends Node
# Private, host-authoritative LAN for eight players (host + seven guests). No UPnP, relay or solo save access.
const STORE = preload("res://lan_store.gd")
const FURNACE_QUEUE=preload("res://furnace_queue.gd")
const DISCOVERY = preload("res://lan_discovery.gd")
var discovery: Node
const PORT := 24863
const PROTOCOL := 16
const MAX_PLAYERS := 8
# Smooth only the rendered avatar. Host-authoritative positions stay unchanged.
const AVATAR_SMOOTH_SECONDS := .10
const AVATAR_SNAP_DISTANCE := 3.0
const AVATAR_CROUCH_SCALE:=.90
const AVATAR_CROUCH_SECONDS:=.16
const SLOT_COLORS := [Color("#d28a37"),Color("#497cc6"),Color("#59ac78"),Color("#b775c6"),Color("#dd6966"),Color("#52aaa9"),Color("#e3c650"),Color("#a3a7ae")]
const BLOCKS := STORE.BLOCKS
const ORIENTED := STORE.ORIENTED
var orientations: Dictionary={}
# Cosmetic only: one active chest per admitted participant, never persisted.
var chest_viewers: Dictionary={}
var chest_view_actions: Dictionary={}
var shared_chests: Dictionary={}
var shared_furnaces: Dictionary={}
var furnace_request_seen: Dictionary={}
var shared_signs:Dictionary={}
var furnace_tick:=0.0
# Authoritative material drops. Clients receive visual snapshots/deltas only.
var ground_drops: Dictionary={}
var ground_item_total:=0
var next_ground_drop_id:=1
var ground_tick:=0.0
const ITEMS := STORE.ITEMS
const DEFAULT_SLOTS := STORE.DEFAULT_SLOTS
const MAX_EDITS := STORE.MAX_EDITS
const HOST_SAVE := "user://voxel_lan_host_v1.json"
const HOST_CAVERN_SAVE := "user://voxel_lan_host_cavernas_v2.json"
const HOST_BIOMES_SAVE := "user://voxel_lan_host_biomas_v1.json"
const DEVICE_SAVE := "user://voxel_lan_identity_v1.json"
var game
var ready_for_play := false
var pvp := false
var hosting := false
var status := "LAN: desconectado"
var avatars: Dictionary = {}
# One cached mesh per slot: blocky silhouette without extra draw calls.
var avatar_meshes: Dictionary = {}
var positions: Dictionary = {}
var previous_positions: Dictionary={}
var pose_motion: Dictionary={}
var recent_placements: Dictionary={} # Host only; short-lived, never persisted.
var rotations: Dictionary = {}
var crouch_states: Dictionary={} # Cosmetic, never persisted.
var inventories: Dictionary = {}
var mine_tickets: Dictionary={}
var last_actions: Dictionary = {}
var last_hits: Dictionary = {}
# Water exposure and damage are calculated exclusively by the host.
var eye_offsets: Dictionary={}
var drown_serials: Dictionary={}
var drown_pending: Dictionary={}
var local_drown_serial:=0
# Hunger activity is calculated by the host from the admitted pose stream.
var hunger_pose_ms: Dictionary={}
var hunger_activity: Dictionary={}
var pose_timer := 0.0
var save_timer := 0.0
var crop_timer := 0.0
var render_timer := 0.0
var connect_timer := 0.0
var world_path := HOST_SAVE
var identity_path := DEVICE_SAVE
var device_identity := ""
var world_id := ""
var generation := 0
# Host-selected terrain profile; guest is unconfigured until descriptor.
var terrain_generation:=0
var terrain_descriptor_received:=false
var terrain_descriptor_rejected:=false
var profiles: Dictionary = {}
var participants: Dictionary = {}
var participant_slots: Dictionary = {}
var participant_names: Dictionary = {}
var device_nickname := ""
var local_slot := 0
var local_label := ""
var pending_peers: Dictionary = {}
var save_failed := false
var loaded_ok := false
var leave_finished := false
var leave_ok := false
var craft_pending := false
var bucket_request_seen: Dictionary={}
var bucket_serial:=0
var bucket_pending:=false
var host_recovered := false

static func private_address(address: String) -> bool:
	var pieces := address.split(".")
	if pieces.size()!=4: return false
	for part in pieces:
		if not part.is_valid_int() or int(part)<0 or int(part)>255: return false
	var a:=int(pieces[0])
	var b:=int(pieces[1])
	return a==10 or a==127 or (a==192 and b==168) or (a==172 and b>=16 and b<=31)

static func local_addresses() -> PackedStringArray:
	var result:=PackedStringArray()
	for address in IP.get_local_addresses():
		if private_address(address) and not address.begins_with("127."): result.append(address)
	return result

func start(world: Node, host: bool, address: String, allow_pvp: bool=false, host_save: String=HOST_SAVE, device_save: String=DEVICE_SAVE,nickname: String="",map_generation: int=1) -> bool:
	game=world
	hosting=host
	pvp=allow_pvp if host else false
	world_path=host_save
	identity_path=device_save
	device_nickname=STORE.clean_name(nickname)
	if not private_address(address):
		status="LAN: endereço IPv4 privado inválido."
		return false
	if host and address not in IP.get_local_addresses() and address!="127.0.0.1":
		status="LAN: endereço não pertence a este computador."
		return false
	if host:
		if map_generation not in [1,2,3] or (world_path==HOST_SAVE and map_generation!=1) or (world_path==HOST_CAVERN_SAVE and map_generation!=2) or (world_path==HOST_BIOMES_SAVE and map_generation!=3):
			status="LAN: perfil do terreno não corresponde ao arquivo selecionado."
			return false
		var recovered:=STORE.load_recovery(world_path,false,map_generation)
		if not bool(recovered.get("ok",false)):
			status="LAN: arquivo do mundo inválido; cópias preservadas. Não foi sobrescrito."
			return false
		# Host generation is fixed before any host save edits or restored position.
		if not _prepare_world_generation(map_generation):
			status="LAN: geração incompatível com o terreno selecionado."
			return false
		terrain_generation=map_generation
		terrain_descriptor_received=true
		if bool(recovered.get("exists",false)):
			var data: Dictionary=recovered["data"]
			world_id=data["world_id"]
			generation=int(data["generation"])
			profiles=data["profiles"].duplicate(true)
			host_recovered=String(recovered.get("source",""))!=""
			if game.has_method("lan_load_tree_sapling_rows"): game.lan_load_tree_sapling_rows(data.get("sapling_sites",[]))
			for row in data["edits"]:
				var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
				game.ensure_dynamic_tree(game.sector_at(cell))
				game.changes[cell]=int(row[3])
				if game.has_method("lan_update_torch_cell"): game.lan_update_torch_cell(cell,int(row[3]))
			if game.has_method("lan_resume_tree_decay"): game.lan_resume_tree_decay()
			for row in data.get("orientations",[]):
				_set_turn(Vector3i(int(row[0]),int(row[1]),int(row[2])),int(row[3]))
			for row in data.get("chests",[]):
				_chest_sync(Vector3i(int(row[0]),int(row[1]),int(row[2])),row[3])
			for row in data.get("furnaces",[]):
				_furnace_sync(Vector3i(int(row[0]),int(row[1]),int(row[2])),FURNACE_QUEUE.wire(FURNACE_QUEUE.from_wire(row.slice(3))))
			for row in data.get("signs",[]):
				_sign_sync(Vector3i(int(row[0]),int(row[1]),int(row[2])),str(row[3]))
			for row in data["crops"]:
				var crop_cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
				game.crop_growth[crop_cell]=float(row[3])
				game.crop_kinds[crop_cell]=int(row[4]) if row.size()==5 else 44
			game.day_clock=float(data["day_clock"])
			_restore_ground_drops(data.get("drops",[]))
			if game.has_method("lan_apply_water_rows"): game.lan_apply_water_rows(data.get("water_sources",[]),data.get("removed_water_sources",[]),false)
			_rebuild_snapshot()
		else:
			world_id=STORE.token()
			profiles["host"]=game.lan_capture_profile()
			profiles["host"].erase("crouching")
			profiles["host"]["inventory"]=[]
			profiles["host"]["tools"]=[]
		participants[1]="host"
		participant_slots[1]=1
		participant_names[1]="Anfitrião"
		local_slot=1
		local_label=_slot_label(1,"Anfitrião")
		inventories[1]=STORE.inventory_from_rows(profiles["host"]["inventory"])
		game.lan_restore_profile(profiles["host"])
		positions[1]=game.player.position
		rotations[1]=game.player.rotation.y
		loaded_ok=true
		if not save_now():
			loaded_ok=false
			status="LAN: não foi possível salvar o mundo no host."
			return false
	else:
		var identity:=STORE.load_recovery(identity_path,true)
		if not bool(identity.get("ok",false)):
			status="LAN: identidade inválida; arquivo preservado. Não foi criado outro perfil."
			return false
		if bool(identity.get("exists",false)):
			device_identity=String(identity["data"]["id"])
		else:
			device_identity=STORE.token()
			if not STORE.write_atomic(identity_path,{"format":STORE.ID_FORMAT,"id":device_identity},true):
				status="LAN: não foi possível guardar a identidade deste dispositivo."
				return false
	multiplayer.peer_connected.connect(_peer_joined)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_failed)
	var peer:=ENetMultiplayerPeer.new()
	var error: Error
	if host:
		peer.set_bind_ip(address)
		error=peer.create_server(PORT,MAX_PLAYERS-1)
	else:
		error=peer.create_client(address,PORT)
	if error!=OK:
		status="LAN: falha de conexão (%s)" % error_string(error)
		return false
	multiplayer.multiplayer_peer=peer
	if host:
		ready_for_play=true
		_publish_ground_drops(ground_drops.keys(),[],1)
		status="LAN: mundo %s em %s:%d | 1/%d jogadores | PvP %s" % ["recuperado" if host_recovered else "salvo",address,PORT,MAX_PLAYERS,"ligado" if pvp else "desligado"]
		discovery=DISCOVERY.new()
		add_child(discovery)
		discovery.call("start_advertising",address,pvp,"127.0.0.1" if address.begins_with("127.") else "255.255.255.255",terrain_generation)
		_refresh_capacity()
	else:
		status="LAN: conectando a %s:%d" % [address,PORT]
	return true

func _prepare_world_generation(value: int) -> bool:
	if value not in [1,2,3]: return false
	if game.has_method("lan_prepare_generation"): return bool(game.call("lan_prepare_generation",value))
	# Legacy test doubles/older world adapters can only represent generation 1.
	return value==1

func _rebuild_snapshot() -> void:
	game.recompute_water({},true)
	for key: Vector2i in game.chunks.keys(): game.build_sector(key)
	game.apply_daylight()
	game.lan_render_crops()

func _capture_host() -> void:
	if not participants.has(1): return
	var record: Dictionary=game.lan_capture_profile()
	crouch_states[1]=_valid_crouch_report(game.player.position,record.get("crouching",false))
	var blocked:Variant=record.get("blocked_placement",null)
	record.erase("blocked_placement")
	record.erase("crouching")
	record["inventory"]=STORE.inventory_rows(inventories[1])
	record["tools"]=profiles["host"].get("tools",[]).duplicate(true)
	record["display_name"]="Anfitrião"
	record["preferred_slot"]=1
	if STORE.valid_profile(record): profiles["host"]=record
	positions[1]=game.player.position
	rotations[1]=game.player.rotation.y
	if blocked is Vector3i: _try_trapped_rollback(1,blocked,positions[1],positions[1],0.0)

func save_now() -> bool:
	if not hosting or not loaded_ok: return true
	_capture_host()
	var edits: Array=[]
	for cell: Vector3i in game.changes: edits.append([cell.x,cell.y,cell.z,int(game.changes[cell])])
	var crops: Array=[]
	for cell: Vector3i in game.crop_growth: crops.append([cell.x,cell.y,cell.z,float(game.crop_growth[cell]),int(game.crop_kinds.get(cell,44))])
	var turns: Array=[]
	for cell: Vector3i in orientations: turns.append([cell.x,cell.y,cell.z,int(orientations[cell])])
	var chests: Array=[]
	for cell: Vector3i in shared_chests: chests.append([cell.x,cell.y,cell.z,STORE.inventory_rows(shared_chests[cell])])
	var furnaces: Array=[]
	for cell: Vector3i in shared_furnaces:
		var f:Dictionary=shared_furnaces[cell]
		if not FURNACE_QUEUE.empty(f): furnaces.append([cell.x,cell.y,cell.z]+FURNACE_QUEUE.wire(f))
	var signs:Array=[]
	for cell:Vector3i in shared_signs: signs.append([cell.x,cell.y,cell.z,str(shared_signs[cell])])
	var next_generation:=generation+1
	var data: Dictionary={"format":STORE.FORMAT,"world_id":world_id,"generation":next_generation,"day_clock":fposmod(float(game.day_clock),1600.0),"edits":edits,"crops":crops,"profiles":profiles,"orientations":turns,"chests":chests,"furnaces":furnaces,"signs":signs,"drops":_ground_save_rows()}
	if game.has_method("lan_tree_sapling_rows"): data["sapling_sites"]=game.lan_tree_sapling_rows()
	if game.has_method("lan_water_rows"):
		var water: Array=game.lan_water_rows()
		data["water_sources"]=water[0]
		data["removed_water_sources"]=water[1]
	if terrain_generation!=1: data["terrain_generation"]=terrain_generation
	if not STORE.write_atomic(world_path,data,false,terrain_generation):
		save_failed=true
		status="LAN: falha ao salvar; cópia anterior preservada."
		return false
	generation=next_generation
	if save_failed: status="LAN: salvamento recuperado."
	save_failed=false
	save_timer=0.0
	return true

func begin_leave() -> void:
	leave_finished=false
	leave_ok=false
	if hosting:
		leave_ok=save_now()
		leave_finished=true
	elif ready_for_play:
		_leave_request.rpc_id(1,game.lan_capture_profile())
	else:
		# Guest writes no world; no live host is available to acknowledge.
		leave_ok=true
		leave_finished=true

@rpc("any_peer","call_remote","reliable")
func _leave_request(record: Dictionary) -> void:
	if not multiplayer.is_server(): return
	var id:=multiplayer.get_remote_sender_id()
	if not participants.has(id): return
	_accept_profile(id,record)
	_leave_ack.rpc_id(id,save_now())

@rpc("authority","call_remote","reliable")
func _leave_ack(ok: bool) -> void:
	leave_ok=ok
	leave_finished=true

func _connected() -> void:
	status="LAN: conectando perfil e sincronizando terreno."
	_hello.rpc_id(1,PROTOCOL,device_identity,device_nickname)

func _failed() -> void:
	if game.has_method("lan_clear_chest_views"): game.lan_clear_chest_views()
	ready_for_play=false
	status="LAN: conexão encerrada; progresso guardado no host. Use /lan sair."
	craft_pending=false
	for avatar in avatars.values():
		if is_instance_valid(avatar): avatar.queue_free()
	avatars.clear()

func _refresh_capacity() -> void:
	if not is_instance_valid(discovery): return
	var occupied:=participants.size()+pending_peers.size()
	discovery.call("set_available",ready_for_play and occupied<MAX_PLAYERS,mini(MAX_PLAYERS,occupied),MAX_PLAYERS)

func _host_count_status() -> void:
	if not save_failed:
		status="LAN: %d/%d jogadores | PvP %s" % [participants.size(),MAX_PLAYERS,"ligado" if pvp else "desligado"]

func _allocate_slot(preferred: int=0) -> int:
	if preferred>=2 and preferred<=MAX_PLAYERS and preferred not in participant_slots.values(): return preferred
	for slot in range(2,MAX_PLAYERS+1):
		if slot not in participant_slots.values(): return slot
	return 0

func _slot_label(slot: int,nickname: String) -> String:
	if nickname.is_empty(): return "Jogador %d" % slot
	return "%s · J%d" % [nickname,slot]

func _peer_joined(id: int) -> void:
	if not multiplayer.is_server(): return
	if participants.size()+pending_peers.size()>=MAX_PLAYERS:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	pending_peers[id]=Time.get_ticks_msec()
	_refresh_capacity()

@rpc("any_peer","call_remote","reliable")
func _hello(protocol: int,identity: String,nickname: String) -> void:
	if not multiplayer.is_server(): return
	var id:=multiplayer.get_remote_sender_id()
	if not pending_peers.has(id) or protocol!=PROTOCOL or not STORE.valid_token(identity) or identity in participants.values():
		_reject.rpc_id(id,"LAN: versão incompatível ou identidade inválida.")
		return
	if participants.size()>=MAX_PLAYERS:
		_reject.rpc_id(id,"LAN: partida cheia (8 jogadores).")
		return
	if not profiles.has(identity):
		if profiles.size()>=STORE.MAX_PROFILES:
			_reject.rpc_id(id,"LAN: limite de perfis alcançado.")
			return
		var spawn: Vector3=game.safe_spawn()
		profiles[identity]={"pose":[spawn.x,spawn.y,spawn.z,0.0,0.0],"health":100,"slots":STORE.DEFAULT_SLOTS.duplicate(),"selected":1,"inventory":[]}
	var record: Dictionary=profiles[identity]
	var slot:=_allocate_slot(int(record.get("preferred_slot",0)))
	if slot==0:
		_reject.rpc_id(id,"LAN: partida cheia.")
		return
	var clean:=STORE.clean_name(nickname)
	if clean.is_empty(): clean=STORE.clean_name(str(record.get("display_name","")))
	record["display_name"]=clean
	record["preferred_slot"]=slot
	participants[id]=identity
	participant_slots[id]=slot
	participant_names[id]=clean
	inventories[id]=STORE.inventory_from_rows(record["inventory"])
	var pose: Array=record["pose"]
	positions[id]=Vector3(float(pose[0]),float(pose[1]),float(pose[2]))
	rotations[id]=float(pose[3])
	pending_peers.erase(id)
	last_actions.erase(id)
	last_hits.erase(id)
	# All these RPCs are reliable on the same channel. Guests cannot apply a
	# single terrain edit before locking the authoritative generation descriptor.
	_snapshot_begin.rpc_id(id,terrain_generation,world_id)
	var batch: Array=[]
	for cell: Vector3i in game.changes:
		batch.append([cell,int(game.changes[cell]),int(orientations.get(cell,-1))])
		if batch.size()>=256:
			_snapshot.rpc_id(id,batch)
			batch=[]
	if not batch.is_empty(): _snapshot.rpc_id(id,batch)
	var crops: Array=[]
	for cell: Vector3i in game.crop_growth: crops.append([cell,float(game.crop_growth[cell]),int(game.crop_kinds.get(cell,44))])
	_snapshot_crops.rpc_id(id,crops)
	if game.has_method("lan_water_rows"):
		var water: Array=game.lan_water_rows()
		_water_sync.rpc_id(id,water[0],water[1])
	for cell: Vector3i in shared_chests: _chest_sync.rpc_id(id,cell,STORE.inventory_rows(shared_chests[cell]))
	for cell: Vector3i in shared_furnaces:
		_furnace_sync.rpc_id(id,cell,FURNACE_QUEUE.wire(shared_furnaces[cell]))
	for cell:Vector3i in shared_signs: _sign_sync.rpc_id(id,cell,str(shared_signs[cell]))
	_publish_ground_drops(ground_drops.keys(),[],id)
	_snapshot_end.rpc_id(id,pvp,record,float(game.day_clock))
	for cell: Vector3i in chest_viewers.values(): _chest_view_sync.rpc_id(id,cell,true)
	_host_count_status()
	_refresh_capacity()

@rpc("authority","call_remote","reliable")
func _reject(reason: String) -> void:
	ready_for_play=false
	status=reason

func _peer_left(id: int) -> void:
	bucket_request_seen.erase(id)
	hunger_pose_ms.erase(id)
	crouch_states.erase(id)
	hunger_activity.erase(id)
	eye_offsets.erase(id)
	drown_serials.erase(id)
	drown_pending.erase(id)
	furnace_request_seen.erase(id)
	chest_view_actions.erase(id)
	var had_profile:=participants.has(id)
	if had_profile: save_now()
	pending_peers.erase(id)
	participants.erase(id)
	if hosting: _set_chest_viewer(id,Vector3i.ZERO,false)
	participant_slots.erase(id)
	participant_names.erase(id)
	inventories.erase(id)
	mine_tickets.erase(id)
	positions.erase(id)
	previous_positions.erase(id)
	pose_motion.erase(id)
	rotations.erase(id)
	last_actions.erase(id)
	last_hits.erase(id)
	_remove_avatar(id)
	if hosting:
		_host_count_status()
		_refresh_capacity()

func _remove_avatar(id: int) -> void:
	if avatars.has(id):
		var avatar: Node=avatars[id]
		if is_instance_valid(avatar): avatar.queue_free()
		avatars.erase(id)


@rpc("authority","call_remote","reliable")
func _snapshot_begin(value: int,id: String) -> void:
	if hosting or terrain_descriptor_rejected: return
	if terrain_descriptor_received or ready_for_play or value not in [1,2,3] or not STORE.valid_token(id) or not _prepare_world_generation(value):
		terrain_descriptor_rejected=true
		ready_for_play=false
		status="LAN: descrição do terreno inválida ou incompatível."
		return
	terrain_generation=value
	world_id=id
	terrain_descriptor_received=true

@rpc("authority","call_remote","reliable")
func _snapshot(batch: Array) -> void:
	if not terrain_descriptor_received or terrain_descriptor_rejected: return
	for row in batch:
		if row is Array and row.size()==3 and row[0] is Vector3i:
			var cell: Vector3i=row[0]
			game.ensure_dynamic_tree(game.sector_at(cell))
			game.changes[cell]=int(row[1])
			if int(row[1]) in ORIENTED: _set_turn(cell,int(row[2]))
			if game.has_method("lan_update_torch_cell"): game.lan_update_torch_cell(cell,int(row[1]))

@rpc("authority","call_remote","reliable")
func _snapshot_crops(rows: Array) -> void:
	if not terrain_descriptor_received or terrain_descriptor_rejected: return
	game.crop_growth.clear()
	game.crop_kinds.clear()
	for row in rows:
		if row is Array and row.size()==3 and row[0] is Vector3i and int(row[2]) in STORE.CROP_SEEDS:
			game.crop_growth[row[0]]=clampf(float(row[1]),0.0,40.0)
			game.crop_kinds[row[0]]=int(row[2])

@rpc("authority","call_remote","reliable")
func _snapshot_end(enabled: bool,record: Dictionary,day: float) -> void:
	if hosting or ready_for_play: return
	if not terrain_descriptor_received or terrain_descriptor_rejected or terrain_generation not in [1,2,3]:
		status="LAN: terreno não confirmado; entrada bloqueada."
		return
	if not STORE.valid_profile(record):
		status="LAN: perfil recebido inválido."
		return
	pvp=enabled
	game.day_clock=fposmod(day,1600.0)
	_rebuild_snapshot()
	game.lan_restore_profile(record)
	ready_for_play=true
	status="LAN: progresso restaurado | PvP %s" % ("ligado" if pvp else "desligado")

func _process(dt: float) -> void:
	if not is_instance_valid(game) or not is_instance_valid(game.player): return
	if hosting:
		_refresh_capacity()
		for id: int in pending_peers.keys():
			if Time.get_ticks_msec()-int(pending_peers[id])>10000:
				pending_peers.erase(id)
				multiplayer.multiplayer_peer.disconnect_peer(id)
	elif not ready_for_play:
		connect_timer+=dt
		if connect_timer>20.0 and status.begins_with("LAN: conectando"): status="LAN: tempo de conexão esgotado. Confira a mesma versão do anfitrião e dos convidados. Use /lan sair."
	if not ready_for_play: return
	_advance_avatars(dt)
	if hosting:
		_advance_oxygen(dt)
		_advance_hunger(dt)
		_advance_leaf_decay(dt)
		ground_tick+=dt
		if ground_tick>=.2:
			_advance_ground_drops(ground_tick)
			ground_tick=0.0
		furnace_tick+=dt
		if furnace_tick>=.25:
			_advance_shared_furnaces(furnace_tick)
			furnace_tick=0.0
		save_timer+=dt
		crop_timer+=dt
		if crop_timer>=1.0:
			_advance_crops(crop_timer)
			crop_timer=0.0
		if save_timer>=5.0: save_now(); save_timer=0.0
	render_timer+=dt
	if render_timer>=.5:
		render_timer=0.0
		game.lan_render_crops()
	pose_timer+=dt
	if pose_timer<.10: return
	pose_timer=0.0
	if multiplayer.is_server():
		_capture_host()
		for viewer: int in chest_viewers.keys():
			var cell: Vector3i=chest_viewers[viewer]
			if not _within_reach(viewer,cell) or game.block_at(cell)!=30: _set_chest_viewer(viewer,cell,false)
		for id: int in mine_tickets.keys():
			var ticket: Dictionary=mine_tickets[id]
			if not _within_reach(id,ticket["cell"]) or Time.get_ticks_msec()-int(ticket["start"])>int(ticket["duration"])+5000: mine_tickets.erase(id)
		var snapshot: Array=[]
		for id: int in positions:
			var slot: int=int(participant_slots.get(id,1))
			var nickname: String=str(participant_names.get(id,""))
			var crouched:=bool(crouch_states.get(id,false))
			if id!=1 and Time.get_ticks_msec()-int(hunger_pose_ms.get(id,0))>750:
				crouched=false
				crouch_states[id]=false
			snapshot.append([id,positions[id],rotations.get(id,0.0),slot,nickname,float(profiles[participants[id]].get("oxygen",100.0)),int(drown_serials.get(id,0)),float(profiles[participants[id]].get("hunger",100.0)),crouched])
			if id!=1: _update_avatar(id,positions[id],float(rotations.get(id,0.0)),slot,nickname,crouched)
		for id: int in participants:
			if id!=1: _render_poses.rpc_id(id,snapshot,float(game.day_clock))
	else:
		var report: Dictionary=game.lan_capture_profile()
		report["drown_ack"]=local_drown_serial
		if game.has_method("lan_set_oxygen"): report["eye_offset"]=game.camera.global_position-game.player.global_position
		_submit_pose.rpc_id(1,report)

# Only the host calculates decay. Air commits also persist through the normal
# world save and snapshot, with sparse natural leaf drops and no tool wear.
func _advance_leaf_decay(dt: float) -> void:
	if not hosting or save_failed or game.changes.size()>=MAX_EDITS or not game.has_method("lan_next_leaf_decay"): return
	# Do not pop the decay queue while the host cannot safely spawn its possible rewards.
	if not _can_spawn_ground(2): return
	var cell: Variant=game.lan_next_leaf_decay(dt)
	if not cell is Vector3i or not STORE.valid_cell(cell.x,cell.y,cell.z) or game.block_at(cell)!=6: return
	var materials:Array[int]=game.natural_leaf_loot(cell) if game.has_method("natural_leaf_loot") else STORE.natural_leaf_loot(cell)
	if game.has_method("remember_tree_sapling_sites"): game.remember_tree_sapling_sites(cell)
	_apply_block(cell,0,0,0,0)
	for peer: int in participants:
		if peer!=1: _commit_block.rpc_id(peer,cell,0,0,0,0)
	if not materials.is_empty(): _spawn_ground_materials(cell,materials)

# Advance exactly the time spent with the head submerged; use the same block
# and variable fluid surface query as Solo. No client oxygen is accepted.
func _advance_oxygen(dt: float) -> void:
	if not hosting or not game.has_method("in_water") or not game.has_method("lan_set_oxygen"): return
	for id: int in participants:
		if not positions.has(id): continue
		var record: Dictionary=profiles[participants[id]]
		var feet: Vector3=game.player.position if id==1 else positions[id]
		var head: Vector3=game.camera.global_position if id==1 else feet+Vector3(eye_offsets.get(id,Vector3(0,1.52,0)))
		var air:=clampf(float(record.get("oxygen",100.0)),0.0,100.0)
		var timer:=clampf(float(record.get("drown_timer",0.0)),0.0,.999999)
		if game.in_water(head):
			var drain_time:=air/(100.0/15.0)
			air=maxf(0.0,air-dt*(100.0/15.0))
			if air<=0.0: timer+=maxf(0.0,dt-drain_time)
		else:
			air=minf(100.0,air+dt*25.0)
			timer=0.0
		record["oxygen"]=air
		record["drown_timer"]=fmod(timer,1.0)
		if id==1:
			game.lan_set_oxygen(air)
			game.drown_timer=float(record["drown_timer"])
		if timer>=1.0: _apply_drowning(id,mini(10,floori(timer))*10)

# Same solo drain rates. Position changes, not client-supplied hunger or
# sprint claims, determine guest activity; stale/teleport poses count as idle.
static func _hunger_rate(distance: float,elapsed: float) -> float:
	if elapsed<.025 or elapsed>.8 or distance<.015: return .08
	var speed:=distance/elapsed
	if speed>12.0: return .08
	return .50 if speed>6.3 else .22

func _advance_hunger(dt: float) -> void:
	if not hosting or not game.has_method("lan_set_hunger"): return
	var now:=Time.get_ticks_msec()
	for id: int in participants:
		if not positions.has(id): continue
		var record: Dictionary=profiles[participants[id]]
		var rate:=.08
		if id==1: rate=float(game.lan_hunger_activity)
		elif now-int(hunger_pose_ms.get(id,0))<=400: rate=float(hunger_activity.get(id,.08))
		var food:=clampf(float(record.get("hunger",100.0)),0.0,100.0)
		var timer:=clampf(float(record.get("starving_timer",0.0)),0.0,4.999999)
		var time_until_empty:=food/rate
		food=maxf(0.0,food-dt*rate)
		if food<=0.0: timer+=maxf(0.0,dt-time_until_empty)
		else: timer=0.0
		record["hunger"]=food
		record["starving_timer"]=fmod(timer,5.0)
		if id==1:
			game.lan_set_hunger(food)
			game.starving_timer=float(record["starving_timer"])
		if timer>=5.0: _apply_survival_damage(id,mini(20,floori(timer/5.0))*5,"Fome")

func _apply_drowning(id: int,amount: int) -> void:
	_apply_survival_damage(id,amount,"Afogamento")

func _apply_survival_damage(id: int,amount: int,reason: String) -> void:
	var record: Dictionary=profiles[participants[id]]
	var hp:=int(game.health) if id==1 else int(record["health"])
	var dead:=hp<=amount
	if id==1:
		game.apply_damage(amount,reason)
		_capture_host()
		return
	var spawn: Vector3=positions[id]
	if dead:
		crouch_states[id]=false
		spawn=game.safe_spawn()
		var pose: Array=record["pose"]
		pose[0]=spawn.x; pose[1]=spawn.y; pose[2]=spawn.z
		positions[id]=spawn
		record["oxygen"]=100.0
		record["drown_timer"]=0.0
		record["hunger"]=100.0
		record["starving_timer"]=0.0
		record["health"]=100
	else:
		record["health"]=hp-amount
	_send_survival_event(id,amount,dead,spawn,reason)

# A single serial/ack stream orders starvation, drowning, and food healing.
# Old unreliable pose reports cannot undo a newer authoritative health change.
func _send_survival_event(id: int,amount: int,dead: bool,spawn: Vector3,reason: String) -> void:
	var record: Dictionary=profiles[participants[id]]
	var serial:=int(drown_serials.get(id,0))+1
	drown_serials[id]=serial
	drown_pending[id]=dead or bool(drown_pending.get(id,false))
	_survival_event.rpc_id(id,serial,int(record["health"]),amount,dead,spawn,reason,float(record.get("oxygen",100.0)),float(record.get("hunger",100.0)))

@rpc("authority","call_remote","reliable")
func _survival_event(serial: int,hp: int,amount: int,dead: bool,spawn: Vector3,reason: String,air: float,food: float) -> void:
	if not ready_for_play or serial<=local_drown_serial: return
	local_drown_serial=serial
	if game.has_method("lan_survival_event"): game.lan_survival_event(hp,amount,dead,spawn,reason,air,food)
	else: game.lan_set_health(hp)

func pose_valid(pos: Vector3, yaw: float) -> bool:
	return pos.is_finite() and is_finite(yaw) and absf(pos.x)<100000.0 and absf(pos.z)<100000.0 and pos.y>-40.0 and pos.y<80.0

func _valid_crouch_report(pos:Vector3,value:Variant) -> bool:
	return value is bool and value and game.has_method("lan_crouch_pose_valid") and bool(game.lan_crouch_pose_valid(pos))

func _accept_profile(id: int,record: Dictionary) -> void:
	if not participants.has(id) or not inventories.has(id): return
	# A client can report movement, local fall damage, and hotbar selection.
	# Inventory is never accepted from the client.
	var trusted: Dictionary={"pose":record.get("pose",null),"health":record.get("health",null),"slots":record.get("slots",null),"selected":record.get("selected",null),"inventory":STORE.inventory_rows(inventories[id]),"tools":profiles[participants[id]].get("tools",[]).duplicate(true),"display_name":participant_names.get(id,""),"preferred_slot":participant_slots.get(id,0)}
	if not STORE.valid_profile(trusted): return
	var previous: Dictionary=profiles[participants[id]]
	trusted["oxygen"]=float(previous.get("oxygen",100.0))
	trusted["drown_timer"]=float(previous.get("drown_timer",0.0))
	trusted["hunger"]=float(previous.get("hunger",100.0))
	trusted["starving_timer"]=float(previous.get("starving_timer",0.0))
	var ack: Variant=record.get("drown_ack",0)
	if drown_pending.has(id):
		if STORE.whole(ack,0,2000000000) and int(ack)==int(drown_serials.get(id,0)):
			drown_pending.erase(id)
		else:
			# An in-flight client report may predate host damage or a respawn.
			trusted["health"]=previous["health"]
			if bool(drown_pending[id]): trusted["pose"]=previous["pose"]
	var eye: Variant=record.get("eye_offset",null)
	if eye is Vector3 and eye.is_finite() and Vector2(eye.x,eye.z).length()<=.33 and eye.y>=1.30 and eye.y<=1.57:
		eye_offsets[id]=eye
	else: eye_offsets[id]=Vector3(0,1.52,0)
	var pose: Array=trusted["pose"]
	var pos:=Vector3(float(pose[0]),float(pose[1]),float(pose[2]))
	var now:=Time.get_ticks_msec()
	var previous_pos: Vector3=positions.get(id,pos)
	var elapsed:=float(now-int(hunger_pose_ms.get(id,now)))*.001
	var horizontal:=Vector2(pos.x-previous_pos.x,pos.z-previous_pos.z).length()
	hunger_activity[id]=_hunger_rate(horizontal,elapsed)
	if elapsed>=.025 and elapsed<=.35 and pos.distance_to(previous_pos)<=2.0 and horizontal/elapsed<=10.0:
		previous_positions[id]=previous_pos
		pose_motion[id]=(pos-previous_pos)/elapsed
	else:
		previous_positions.erase(id)
		pose_motion.erase(id)
	hunger_pose_ms[id]=now
	positions[id]=pos
	rotations[id]=float(pose[3])
	crouch_states[id]=not bool(drown_pending.get(id,false)) and _valid_crouch_report(pos,record.get("crouching",false))
	profiles[participants[id]]=trusted
	var blocked:Variant=record.get("blocked_placement",null)
	if blocked is Vector3i and not bool(drown_pending.get(id,false)): _try_trapped_rollback(id,blocked,pos,previous_pos,elapsed)

@rpc("any_peer","call_remote","unreliable_ordered")
func _submit_pose(record: Dictionary) -> void:
	if multiplayer.is_server(): _accept_profile(multiplayer.get_remote_sender_id(),record)

@rpc("authority","call_remote","unreliable_ordered")
func _render_poses(snapshot: Array,day: float) -> void:
	if not ready_for_play: return
	game.day_clock=fposmod(day,1600.0)
	# The actual game interpolates exposure on its local physics clock.
	# Do not snap its daylight at each 10 Hz network snapshot.
	if not game.has_method("advance_cave_light"): game.apply_daylight()
	var active: Dictionary={}
	for row in snapshot:
		if not row is Array or row.size()!=9 or not row[8] is bool or not STORE.whole(row[3],1,MAX_PLAYERS): continue
		var id:=int(row[0])
		if id==multiplayer.get_unique_id():
			local_slot=int(row[3])
			local_label=_slot_label(local_slot,str(row[4]))
			if int(row[6])==local_drown_serial:
				if game.has_method("lan_set_oxygen") and STORE.valid_number(row[5]): game.lan_set_oxygen(float(row[5]))
				if game.has_method("lan_set_hunger") and STORE.valid_number(row[7]): game.lan_set_hunger(float(row[7]))
			continue
		if row[1] is Vector3:
			active[id]=true
			_update_avatar(id,row[1],float(row[2]),int(row[3]),str(row[4]),bool(row[8]))
	for id: int in avatars.keys():
		if not active.has(id): _remove_avatar(id)
	status="LAN: %d/%d jogadores | PvP %s | Você: %s" % [active.size()+1,MAX_PLAYERS,"ligado" if pvp else "desligado",local_label]

# Each box contributes flat normals and per-vertex colors to one surface.
func _avatar_box(surface: SurfaceTool, center: Vector3, size: Vector3, tint: Color) -> void:
	var box:=BoxMesh.new()
	box.size=size
	var arrays:=box.get_mesh_arrays()
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	for index in indices:
		surface.set_normal(normals[index])
		surface.set_color(tint)
		surface.add_vertex(vertices[index]+center)

# Faceted bevels evoke the existing low-poly goblin's silhouette without the
# long ears or club. Three rings taper shoulders, chin and limb joints.
func _avatar_beveled(surface: SurfaceTool, center: Vector3, size: Vector3, tint: Color, bevel: float) -> void:
	var half:=size*.5
	var cut:=minf(bevel,minf(half.x,half.z)*.65)
	var height_cut:=minf(cut,half.y*.45)
	var profile: Array[Vector2]=[Vector2(-half.x+cut,-half.z),Vector2(half.x-cut,-half.z),Vector2(half.x,-half.z+cut),Vector2(half.x,half.z-cut),Vector2(half.x-cut,half.z),Vector2(-half.x+cut,half.z),Vector2(-half.x,half.z-cut),Vector2(-half.x,-half.z+cut)]
	var rings: Array=[]
	for y in [-half.y,-half.y+height_cut,half.y-height_cut,half.y]:
		var ring: Array[Vector3]=[]
		var shrink:=.82 if absf(y)>=half.y-.00001 else 1.0
		for corner in profile:
			ring.append(center+Vector3(corner.x*shrink,y,corner.y*shrink))
		rings.append(ring)
	for r in range(3):
		for side in range(8):
			var next: int=(side+1)%8
			_avatar_triangle(surface,rings[r][side],rings[r+1][side],rings[r+1][next],tint)
			_avatar_triangle(surface,rings[r][side],rings[r+1][next],rings[r][next],tint)
	for side in range(1,7):
		_avatar_triangle(surface,rings[0][0],rings[0][side],rings[0][side+1],tint)
		_avatar_triangle(surface,rings[3][0],rings[3][side+1],rings[3][side],tint)

func _avatar_triangle(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	# Godot uses clockwise front-facing triangles. Keep the outward normal.
	var normal: Vector3=(b-a).cross(c-a).normalized()
	surface.set_color(tint)
	surface.set_normal(normal)
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(b)

func _avatar_mesh(slot: int) -> ArrayMesh:
	var key:=clampi(slot-1,0,MAX_PLAYERS-1)
	if avatar_meshes.has(key): return avatar_meshes[key]
	var shirt: Color=SLOT_COLORS[key]
	var skin:=Color("#d7ab7f")
	var hair:=Color("#49342c")
	var trousers:=Color("#37404b")
	var boots:=Color("#242326")
	var eyes:=Color("#27252a")
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The player faces -Z, as does the camera. Limbs have a visible gap.
	for side in [-1.0,1.0]:
		_avatar_beveled(surface,Vector3(side*.118,.105,-.05),Vector3(.215,.21,.335),boots,.027)
		_avatar_beveled(surface,Vector3(side*.118,.385,0),Vector3(.19,.48,.25),trousers,.04)
		_avatar_beveled(surface,Vector3(side*.292,1.085,0),Vector3(.19,.25,.23),shirt,.04)
		_avatar_beveled(surface,Vector3(side*.287,.87,0),Vector3(.155,.23,.19),shirt.darkened(.10),.029)
		_avatar_beveled(surface,Vector3(side*.283,.70,-.012),Vector3(.145,.15,.18),skin,.032)
	_avatar_beveled(surface,Vector3(0,.94,0),Vector3(.48,.62,.29),shirt,.065)
	_avatar_box(surface,Vector3(0,.65,0),Vector3(.43,.06,.27),shirt.darkened(.30))
	_avatar_beveled(surface,Vector3(0,1.27,0),Vector3(.17,.13,.17),skin,.029)
	_avatar_beveled(surface,Vector3(0,1.50,0),Vector3(.39,.41,.34),skin,.065)
	_avatar_beveled(surface,Vector3(0,1.68,.01),Vector3(.40,.14,.35),hair,.039)
	_avatar_beveled(surface,Vector3(0,1.57,.151),Vector3(.39,.21,.08),hair,.022)
	for side in [-1.0,1.0]:
		_avatar_box(surface,Vector3(side*.093,1.54,-.171),Vector3(.075,.042,.012),Color("#f2eee3"))
		_avatar_box(surface,Vector3(side*.093,1.54,-.179),Vector3(.035,.036,.009),eyes)
		_avatar_box(surface,Vector3(side*.093,1.592,-.166),Vector3(.068,.017,.012),hair)
	_avatar_beveled(surface,Vector3(0,1.48,-.181),Vector3(.057,.08,.065),skin.darkened(.06),.015)
	_avatar_box(surface,Vector3(0,1.41,-.161),Vector3(.087,.018,.012),Color("#805546"))
	var model:=surface.commit()
	avatar_meshes[key]=model
	return model

func _update_avatar(id: int,pos: Vector3,yaw: float,slot: int,nickname: String,crouching: bool=false) -> void:
	var avatar: StaticBody3D
	if not avatars.has(id):
		avatar=StaticBody3D.new()
		avatar.collision_layer=2
		avatar.collision_mask=0
		avatar.set_meta("lan_peer",id)
		avatar.set_meta("lan_slot",slot)
		avatar.set_meta("lan_label",_slot_label(slot,nickname))
		var shape:=CapsuleShape3D.new()
		shape.radius=.29
		shape.height=1.65
		var collider:=CollisionShape3D.new()
		collider.shape=shape
		collider.position.y=.825
		avatar.add_child(collider)
		var mesh:=MeshInstance3D.new()
		mesh.name="PlayerVisual"
		mesh.mesh=_avatar_mesh(slot)
		var material:=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.roughness=.9
		mesh.material_override=material
		avatar.add_child(mesh)
		var tag:=Label3D.new()
		tag.name="PlayerLabel"
		tag.text=_slot_label(slot,nickname)
		tag.position.y=2.08
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size=32
		avatar.add_child(tag)
		add_child(avatar)
		avatars[id]=avatar
		avatar.global_position=pos
		avatar.rotation.y=yaw
	else:
		avatar=avatars[id]
		if avatar.global_position.distance_to(pos)>AVATAR_SNAP_DISTANCE:
			avatar.global_position=pos
			avatar.rotation.y=yaw
	avatar.set_meta("pose_start",avatar.global_position)
	avatar.set_meta("pose_yaw_start",avatar.rotation.y)
	avatar.set_meta("pose_target",pos)
	avatar.set_meta("pose_yaw_target",yaw)
	avatar.set_meta("pose_elapsed",0.0)
	avatar.set_meta("crouch_target",AVATAR_CROUCH_SCALE if crouching else 1.0)

func _advance_avatars(dt: float) -> void:
	for avatar: StaticBody3D in avatars.values():
		if not is_instance_valid(avatar) or not avatar.has_meta("pose_target"): continue
		var elapsed:=minf(AVATAR_SMOOTH_SECONDS,float(avatar.get_meta("pose_elapsed"))+maxf(dt,0.0))
		var weight:=elapsed/AVATAR_SMOOTH_SECONDS
		avatar.global_position=Vector3(avatar.get_meta("pose_start")).lerp(Vector3(avatar.get_meta("pose_target")),weight)
		avatar.rotation.y=lerp_angle(float(avatar.get_meta("pose_yaw_start")),float(avatar.get_meta("pose_yaw_target")),weight)
		avatar.set_meta("pose_elapsed",elapsed)
		# Compress the visual only, matching the existing .17 m camera
		# drop. Feet stay anchored, the full-height collision is untouched.
		var mesh:MeshInstance3D=avatar.get_node_or_null("PlayerVisual")
		if is_instance_valid(mesh):
			var scale_y:=move_toward(mesh.scale.y,float(avatar.get_meta("crouch_target",1.0)),(1.0-AVATAR_CROUCH_SCALE)*maxf(dt,0.0)/AVATAR_CROUCH_SECONDS)
			mesh.scale.y=scale_y
			var tag:Label3D=avatar.get_node_or_null("PlayerLabel")
			if is_instance_valid(tag): tag.position.y=2.08-(1.0-scale_y)*1.75


func _within_reach(id: int,cell: Vector3i) -> bool:
	if not inventories.has(id) or not positions.has(id): return false
	if not STORE.valid_cell(cell.x,cell.y,cell.z): return false
	var pos: Vector3=game.player.position if id==1 else positions[id]
	return (Vector3(cell)+Vector3.ONE*.5).distance_to(pos+Vector3.UP*.8)<=6.0

func _rate_limit(id: int) -> bool:
	if save_failed: return false
	var now:=Time.get_ticks_msec()
	if now-int(last_actions.get(id,-1000))<80: return false
	last_actions[id]=now
	return true

func _stock_add(id: int,kind: int,delta: int) -> bool:
	if not inventories.has(id) or kind not in ITEMS or kind in STORE.TOOL_IDS: return false
	var inventory: Dictionary=inventories[id]
	var next:=int(inventory.get(kind,0))+delta
	if next<0 or next>STORE.MAX_STOCK: return false
	if next==0: inventory.erase(kind)
	else: inventory[kind]=next
	inventories[id]=inventory
	# Preserve authoritative stock immediately even if a peer disconnects before next pose.
	profiles[participants[id]]["inventory"]=STORE.inventory_rows(inventory)
	return true

func _send_stock(id: int) -> void:
	var rows:=STORE.inventory_rows(inventories[id])
	if id==1: _inventory_sync(rows)
	else: _inventory_sync.rpc_id(id,rows)

@rpc("authority","call_remote","reliable")
func _inventory_sync(rows: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	game.lan_apply_inventory(rows)

func _send_tools(id: int) -> void:
	var rows: Array=profiles[participants[id]].get("tools",[])
	if id==1: _tool_sync(rows)
	else: _tool_sync.rpc_id(id,rows)

@rpc("authority","call_remote","reliable")
func _tool_sync(rows: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	if game.has_method("lan_apply_tools"): game.lan_apply_tools(rows)

# Shared mining rule; duration is measured on the host. Rock yields materials only with a working pickaxe.
static func hard_rock(kind: int) -> bool:
	return kind in [3,40,41]

static func mining_yields(kind: int,tool: int) -> bool:
	return kind!=6 and (not hard_rock(kind) or tool in [17,18]) # foliage gives no block without shears

static func mining_duration(kind: int,tool: int) -> float:
	var base:=.5
	if kind in [3,40,41]: base=1.7
	elif kind in [5,10,15]: base=1.0
	elif kind==6: base=.2
	if hard_rock(kind):
		if tool in [17,18]: return base*(.45 if tool==17 else .24)
		return 5.1
	if kind in [5,10,15] and tool in [19,20]: return base*(.42 if tool==19 else .24)
	if kind==5: return 3.0 # trunk: hands/wrong tools take three times longer; timber still drops
	if kind in [1,2] and tool in [21,22]: return base*(.42 if tool==21 else .24)
	return base

func request_mining_begin(cell: Vector3i,kind: int) -> void:
	if not ready_for_play: return
	var tool:=kind if kind in STORE.MINING_TOOL_IDS else 0
	if hosting: _mining_begin(1,cell,tool)
	else: _mine_begin_request.rpc_id(1,cell,tool)

@rpc("any_peer","call_remote","reliable")
func _mine_begin_request(cell: Vector3i,tool: int) -> void:
	if multiplayer.is_server(): _mining_begin(multiplayer.get_remote_sender_id(),cell,tool)

func _valid_mining_tool(id: int,tool: int) -> bool:
	if tool==0: return true
	if tool not in STORE.MINING_TOOL_IDS or int(inventories.get(id,{}).get(tool,0))<=0 or not participants.has(id): return false
	var uses: Array=STORE.tools_from_rows(profiles[participants[id]].get("tools",[])).get(tool,[])
	return not uses.is_empty() and int(uses[0])>0

func _mining_begin(id: int,cell: Vector3i,tool: int) -> void:
	mine_tickets.erase(id)
	if not _within_reach(id,cell) or save_failed: return
	if not _valid_mining_tool(id,tool): return
	game.ensure_dynamic_tree(game.sector_at(cell))
	var old: int=game.block_at(cell)
	if old not in BLOCKS: return
	var now:=Time.get_ticks_msec()
	mine_tickets[id]={"cell":cell,"tool":tool,"old":old,"start":now,"duration":ceili(mining_duration(old,tool)*1000.0)}

func request_mining_cancel() -> void:
	if not ready_for_play: return
	if hosting: mine_tickets.erase(1)
	else: _mine_cancel_request.rpc_id(1)

@rpc("any_peer","call_remote","reliable")
func _mine_cancel_request() -> void:
	if multiplayer.is_server(): mine_tickets.erase(multiplayer.get_remote_sender_id())

func request_mining_finish(cell: Vector3i,kind: int) -> void:
	if not ready_for_play: return
	var tool:=kind if kind in STORE.MINING_TOOL_IDS else 0
	if hosting: _mining_finish(1,cell,tool)
	else: _mine_finish_request.rpc_id(1,cell,tool)

@rpc("any_peer","call_remote","reliable")
func _mine_finish_request(cell: Vector3i,tool: int) -> void:
	if multiplayer.is_server(): _mining_finish(multiplayer.get_remote_sender_id(),cell,tool)

func _mining_finish(id: int,cell: Vector3i,tool: int) -> void:
	var ticket: Dictionary=mine_tickets.get(id,{})
	mine_tickets.erase(id)
	if ticket.is_empty() or ticket["cell"]!=cell or int(ticket["tool"])!=tool or not _within_reach(id,cell): return
	var elapsed:=Time.get_ticks_msec()-int(ticket["start"])
	if elapsed<int(ticket["duration"]) or elapsed>int(ticket["duration"])+5000: return
	if not _valid_mining_tool(id,tool): return
	var old: int=game.block_at(cell)
	if old!=int(ticket["old"]): return
	_apply_request(id,false,cell,0,tool)
	# No wear for invalid, blocked, already-broken or out-of-stock target.
	if tool!=0 and game.block_at(cell)!=old: _wear_authoritative_tool(id,tool)

func _wear_authoritative_tool(id: int,kind: int) -> void:
	var record: Dictionary=profiles[participants[id]]
	var tools:=STORE.tools_from_rows(record.get("tools",[]))
	var uses: Array=tools.get(kind,[])
	if uses.is_empty(): return
	uses[0]=int(uses[0])-1
	if int(uses[0])<=0:
		uses.pop_front()
		if uses.is_empty(): inventories[id].erase(kind)
		else: inventories[id][kind]=uses.size()
		record["inventory"]=STORE.inventory_rows(inventories[id])
		_send_stock(id)
	record["tools"]=STORE.tool_rows(tools)
	_send_tools(id)

func request_block(placing: bool,cell: Vector3i,kind: int,mount: int=4) -> void:
	if not ready_for_play: return
	if hosting: _apply_request(1,placing,cell,kind,-1,mount)
	else: _block_request.rpc_id(1,placing,cell,kind,mount)

@rpc("any_peer","call_remote","reliable")
func _block_request(placing: bool,cell: Vector3i,kind: int,mount: int) -> void:
	if multiplayer.is_server(): _apply_request(multiplayer.get_remote_sender_id(),placing,cell,kind,-1,mount)

func _ground_save_rows() -> Array:
	var rows: Array=[]
	for id: int in ground_drops:
		var record: Dictionary=ground_drops[id]
		var pos: Vector3=record["pos"]
		rows.append([id,pos.x,pos.y,pos.z,record["kind"],record["delay"],record["batches"]])
	return rows

func _restore_ground_drops(rows: Array) -> void:
	# STORE.valid_world has already validated the full snapshot.
	ground_drops.clear()
	ground_item_total=0
	next_ground_drop_id=1
	for row in rows:
		var id:=int(row[0])
		var amount:=0
		for batch in row[6]: amount+=int(batch[0])
		ground_drops[id]={"pos":Vector3(float(row[1]),float(row[2]),float(row[3])),"kind":int(row[4]),"delay":float(row[5]),"amount":amount,"batches":row[6].duplicate(true)}
		ground_item_total+=amount
		next_ground_drop_id=maxi(next_ground_drop_id,id+1)

func _can_spawn_ground(amount: int) -> bool:
	return amount>0 and ground_item_total+amount<=STORE.MAX_GROUND_ITEMS

func _spawn_ground_materials(cell: Vector3i,kinds: Array) -> void:
	# Caller checked capacity BEFORE editing the world or spending durability.
	var dirty: Array=[]
	for kind: int in kinds:
		if next_ground_drop_id>2000000000: next_ground_drop_id=1
		while ground_drops.has(next_ground_drop_id): next_ground_drop_id+=1
		var id:=next_ground_drop_id
		next_ground_drop_id+=1
		ground_drops[id]={"pos":Vector3(cell)+Vector3(.5,.65,.5),"kind":kind,"delay":.65,"amount":1,"batches":[[1,300.0]]}
		ground_item_total+=1
		dirty.append(id)
	_publish_ground_drops(dirty,[])

func _publish_ground_drops(dirty: Array,removed: Array,only_peer: int=0) -> void:
	var rows: Array=[]
	for id: int in dirty:
		if not ground_drops.has(id): continue
		var r: Dictionary=ground_drops[id]
		rows.append([id,r["pos"],r["kind"],r["amount"]])
	# Bound each reliable message, including a large restored snapshot.
	for start in range(0,maxi(rows.size(),removed.size()),128):
		var up:=rows.slice(start,start+128)
		var gone:=removed.slice(start,start+128)
		if only_peer==0 or only_peer==1: _ground_drop_sync(up,gone)
		for peer: int in participants:
			if peer!=1 and (only_peer==0 or only_peer==peer): _ground_drop_sync.rpc_id(peer,up,gone)

@rpc("authority","call_remote","reliable")
func _ground_drop_sync(rows: Array,removed: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	if game.has_method("lan_sync_ground_drops"): game.lan_sync_ground_drops(rows,removed)

func _ground_rest_y(pos: Vector3) -> float:
	# Same logical floor and rest height as solo dropped items. This works
	# even if the host is outside the guest's rendered region.
	var x:=floori(pos.x)
	var z:=floori(pos.z)
	game.ensure_dynamic_tree(game.sector_at(Vector3i(x,0,z)))
	for y in range(mini(24,floori(pos.y-.2)),-13,-1):
		if game.solid_at(Vector3i(x,y,z)) not in [0,32]: return float(y)+1.2
	return -10.8

func _advance_ground_drops(dt: float) -> void:
	if not hosting or save_failed or ground_drops.is_empty(): return
	var dirty: Dictionary={}
	var removed: Array=[]
	var stacks: Dictionary={}
	for id: int in ground_drops.keys():
		var record: Dictionary=ground_drops[id]
		var remaining_batches: Array=[]
		var amount:=0
		for batch in record["batches"]:
			var remaining:=float(batch[1])-dt
			if remaining<=0.0: continue
			var count:=int(batch[0])
			remaining_batches.append([count,remaining])
			amount+=count
		if amount!=int(record["amount"]):
			ground_item_total-=int(record["amount"])-amount
			dirty[id]=true
		if amount<=0:
			ground_drops.erase(id)
			removed.append(id)
			continue
		record["batches"]=remaining_batches
		record["amount"]=amount
		record["delay"]=maxf(0.0,float(record["delay"])-dt)
		var pos: Vector3=record["pos"]
		var rest:=_ground_rest_y(pos)
		var next_y:=move_toward(pos.y,rest,dt*4.5)
		if not is_equal_approx(pos.y,next_y):
			pos.y=next_y
			record["pos"]=pos
			dirty[id]=true
		if absf(pos.y-rest)<.01:
			var key:=Vector4i(floori(pos.x),floori(pos.y),floori(pos.z),int(record["kind"]))
			if stacks.has(key):
				var keep: int=stacks[key]
				var first: Dictionary=ground_drops[keep]
				first["batches"].append_array(remaining_batches)
				first["amount"]=int(first["amount"])+amount
				first["delay"]=maxf(float(first["delay"]),float(record["delay"]))
				dirty[keep]=true
				ground_drops.erase(id)
				removed.append(id)
			else: stacks[key]=id
	# Pickup is an authority-only transaction, with no RPC from a guest.
	# Nearest eligible participant wins; exact ties use the stable player slot.
	var collected: Dictionary={}
	for id: int in ground_drops.keys():
		var record: Dictionary=ground_drops[id]
		if float(record["delay"])>0.0: continue
		var pos: Vector3=record["pos"]
		var candidates: Array=[]
		for peer: int in participants:
			if not positions.has(peer): continue
			var foot: Vector3=game.player.position if peer==1 else positions[peer]
			var feet:=foot.distance_squared_to(pos)
			var body: float=(foot+Vector3.UP*.8).distance_squared_to(pos)
			if feet<1.35*1.35 or body<1.2*1.2: candidates.append([peer,minf(feet,body),int(participant_slots.get(peer,MAX_PLAYERS))])
		candidates.sort_custom(func(a: Array,b: Array): return a[2]<b[2] if is_equal_approx(float(a[1]),float(b[1])) else float(a[1])<float(b[1]))
		for candidate: Array in candidates:
			var peer:=int(candidate[0])
			if not _stock_add(peer,int(record["kind"]),int(record["amount"])): continue
			ground_item_total-=int(record["amount"])
			ground_drops.erase(id)
			removed.append(id)
			collected[peer]=true
			break
	for peer: int in collected: _send_stock(peer)
	_publish_ground_drops(dirty.keys(),removed)

func _apply_request(id: int,placing: bool,cell: Vector3i,kind: int,mining_tool: int=-1,mount: int=4) -> void:
	if not _within_reach(id,cell) or not _rate_limit(id) or (not placing and kind in STORE.TOOL_IDS): return
	if not game.changes.has(cell) and game.changes.size()>=MAX_EDITS: return
	game.ensure_dynamic_tree(game.sector_at(cell))
	var old: int=game.block_at(cell)
	# Even before its visual fill arrives, a live water source is occupied.
	# Deny provisional solid placement there before any stock debit/rollback.
	if placing and game.has_method("bucket_available_source") and game.bucket_available_source(cell): return
	# The direct legacy block RPC must not bypass the rock or trunk timer.
	if not placing and (hard_rock(old) or old==5) and mining_tool<0: return
	if placing and kind==32:
		if old!=0 or game.crop_growth.has(cell) or mount<4 or mount>8: return
		var support:=cell-STORE.torch_normal(mount)
		game.ensure_dynamic_tree(game.sector_at(support))
		if game.block_at(support) not in STORE.TORCH_SUPPORT: return
		if not _stock_add(id,kind,-1): return
		_commit_structure_rows([[cell,32,mount]],id,32,-1)
		return
	if (placing and kind in [24,27,30,49,57]) or (not placing and old in ORIENTED and old not in [30,32]):
		_apply_structure_request(id,placing,cell,kind,old)
		return
	if placing and kind in ORIENTED: return
	if not placing and old==30 and shared_chests.has(cell): return
	if not placing and old==31 and FURNACE_QUEUE.has_contents(shared_furnaces.get(cell,{})): return
	var natural_grass: bool=old==1 and not game.changes.has(cell)
	var next:=0
	var stock_kind:=old
	var delta:=0
	var materials: Array[int]=[]
	var detached: Array[Vector3i]=[]
	var above:=cell+Vector3i.UP
	if placing:
		if kind not in BLOCKS or old!=0 or game.crop_growth.has(cell): return
		if _occupied(cell,id): return
		next=kind
		stock_kind=kind
		delta=-1
		if not _stock_add(id,stock_kind,delta): return
	else:
		if old not in BLOCKS or old not in ITEMS: return
		if mining_yields(old,mining_tool): materials.append(old)
		if old==6 and not game.changes.has(cell): materials.append_array(game.natural_leaf_loot(cell) if game.has_method("natural_leaf_loot") else STORE.natural_leaf_loot(cell))
		if old==1 and absi(hash(cell))%5==0: materials.append(44)
		if natural_grass:
			if absi(hash(cell+Vector3i(89,3,19)))%7==0: materials.append(58)
			if absi(hash(cell+Vector3i(-57,7,41)))%9==0: materials.append(60)
		if game.crop_growth.has(above): materials.append(int(game.crop_kinds.get(above,44)))
		for normal: Vector3i in STORE.TORCH_NORMALS:
			var adjacent:=cell+normal
			var turn:=int(orientations.get(adjacent,0))
			if turn>=4 and turn<=8 and STORE.torch_normal(turn)==normal and game.block_at(adjacent)==32:
				detached.append(adjacent)
		if materials.size()+detached.size()>0 and not _can_spawn_ground(materials.size()+detached.size()): return
	# A furnace containing only spent/paid residual heat may be broken. Clear
	# that credit only after all edit/loot-capacity checks have succeeded.
	if not placing and old==31 and shared_furnaces.has(cell): _broadcast_furnace(cell,{})
	if not placing and old==6 and not game.changes.has(cell) and game.has_method("remember_tree_sapling_sites"): game.remember_tree_sapling_sites(cell)
	_apply_block(cell,next,id,stock_kind,delta)
	if placing and kind in [1,2,3,5,6,10,15,40,41,46,47]:
		remember_placement(cell,id,kind)
	for peer: int in participants:
		if peer!=1: _commit_block.rpc_id(peer,cell,next,id,stock_kind,delta)
	if not placing:
		if game.crop_growth.has(above):
			var seed:=int(game.crop_kinds.get(above,44))
			_send_crop(above,-1.0,seed)
		if not materials.is_empty(): _spawn_ground_materials(cell,materials)
		for torch: Vector3i in detached:
			_apply_block(torch,0,0,32,0)
			for peer: int in participants:
				if peer!=1: _commit_block.rpc_id(peer,torch,0,0,32,0)
			_spawn_ground_materials(torch,[32])

func _set_turn(cell: Vector3i,turn: int) -> void:
	if turn<0: orientations.erase(cell)
	else: orientations[cell]=clampi(turn,0,8 if game.block_at(cell)==32 else 3)
	if game.has_method("lan_set_structure_orientation"): game.lan_set_structure_orientation(cell,turn)

# Same full-height capsule envelope on host and guests; slight foot inset
# permits blocks UNDER a player, not inside their feet/head.
static func player_body_box(pos:Vector3,pad:float=0.0) -> AABB:
	return AABB(pos+Vector3(-.30-pad,.025,-.30-pad),Vector3(.60+pad*2.0,1.60,.60+pad*2.0))

func _occupied(cell: Vector3i,actor:int=-1) -> bool:
	var bounds:=AABB(Vector3(cell),Vector3.ONE)
	var now:=Time.get_ticks_msec()
	for peer:int in positions:
		# Host physics is available immediately. Never rely on its cached pose.
		var pos:Vector3=game.player.position if peer==1 else positions[peer]
		if bounds.intersects(player_body_box(pos)): return true
		if peer==1 or peer==actor: continue
		# Remote reports arrive at 10 Hz. Reserve a small lateral margin
		# and a bounded swept corridor for RECENT movement, never long teleports.
		var age:=clampf(float(now-int(hunger_pose_ms.get(peer,now)))*.001,0.0,.25)
		var pad:=.10+minf(.35,age*1.5)
		var envelope:=player_body_box(pos,pad)
		if previous_positions.has(peer):
			var prior:Vector3=previous_positions[peer]
			if prior.distance_to(pos)<=1.5: envelope=envelope.merge(player_body_box(prior,.08))
		var motion:Vector3=pose_motion.get(peer,Vector3.ZERO)
		var advance:=Vector3(motion.x,maxf(0.0,motion.y),motion.z)*minf(.20,.09+age)
		advance=advance.limit_length(.90)
		envelope=envelope.merge(player_body_box(pos+advance,.08))
		if bounds.intersects(envelope): return true
	return false

func remember_placement(cell:Vector3i,id:int,kind:int) -> void:
	var now:=Time.get_ticks_msec()
	for p:Vector3i in recent_placements.keys():
		if now-int(recent_placements[p]["time"])>1500: recent_placements.erase(p)
	if recent_placements.size()>=128: recent_placements.erase(recent_placements.keys()[0])
	recent_placements[cell]={"owner":participants[id],"kind":kind,"time":now}

# A request is not permission to delete blocks. Only a recent host placement,
# a plausible accepted overlapping pose, and NO bounded clear exit qualify.
func _try_trapped_rollback(id:int,cell:Vector3i,pos:Vector3,prior:Vector3,elapsed:float) -> void:
	if not hosting or save_failed or not participants.has(id) or not recent_placements.has(cell): return
	var record:Dictionary=recent_placements[cell]
	if Time.get_ticks_msec()-int(record["time"])>1500: return
	var kind:=int(record["kind"])
	if game.block_at(cell)!=kind or not player_body_box(pos).intersects(AABB(Vector3(cell),Vector3.ONE)): return
	if pos.distance_to(prior)>clampf(elapsed*10.0+.55,.55,2.0): return
	if not game.has_method("lan_find_overlap_escape") or game.lan_find_overlap_escape(pos,[cell]).is_finite(): return
	var owner:String=record["owner"]
	if not profiles.has(owner): return
	var owner_id:=0
	for peer:int in participants:
		if participants[peer]==owner: owner_id=peer
	if owner_id!=0:
		if not _stock_add(owner_id,kind,1): return
	else:
		var inventory:=STORE.inventory_from_rows(profiles[owner]["inventory"])
		var count:=int(inventory.get(kind,0))
		if count>=STORE.MAX_STOCK: return
		inventory[kind]=count+1
		profiles[owner]["inventory"]=STORE.inventory_rows(inventory)
	recent_placements.erase(cell)
	_apply_block(cell,0,0,kind,0)
	for peer:int in participants:
		if peer!=1: _commit_block.rpc_id(peer,cell,0,0,kind,0)
	if owner_id!=0: _send_stock(owner_id)

func _room_for_edits(cells: Array) -> bool:
	var additional:=0
	for cell: Vector3i in cells:
		if not STORE.valid_cell(cell.x,cell.y,cell.z): return false
		if not game.changes.has(cell): additional+=1
	return game.changes.size()+additional<=MAX_EDITS

func _turn_for(id: int) -> int:
	var facing:=Vector3.FORWARD.rotated(Vector3.UP,float(rotations.get(id,0.0)))
	return posmod(roundi(atan2(facing.x,facing.z)/(PI*.5)),4)

func _door_base(cell: Vector3i,kind: int) -> Vector3i:
	return cell-Vector3i.UP if kind in [33,34] else cell

func _valid_door(base: Vector3i) -> bool:
	var kind:int=game.block_at(base)
	return kind in [24,25] and game.block_at(base+Vector3i.UP)==kind+9 and orientations.has(base) and orientations.has(base+Vector3i.UP) and orientations[base]==orientations[base+Vector3i.UP]

func _apply_structure_request(id: int,placing: bool,cell: Vector3i,kind: int,old: int) -> void:
	if placing:
		if old!=0 or game.crop_growth.has(cell) or _occupied(cell,id): return
		var turn:=_turn_for(id)
		if kind==30:
			var placer: Vector3=game.player.position if id==1 else positions[id]
			var yaw: float=game.player.rotation.y if id==1 else float(rotations.get(id,0.0))
			turn=STORE.chest_turn_toward(cell,placer,yaw)
		var rows:Array=[[cell,kind,turn]]
		if kind==24:
			var top:=cell+Vector3i.UP
			if game.has_method("bucket_available_source") and game.bucket_available_source(top): return
			if not _room_for_edits([cell,top]) or game.block_at(top)!=0 or game.crop_growth.has(top) or _occupied(top,id) or int(game.block_at(cell+Vector3i.DOWN)) not in [1,2,3,4,5,6,10,15,40,41]: return
			rows.append([top,33,turn])
		elif not _room_for_edits([cell]): return
		if not _stock_add(id,kind,-1): return
		_commit_structure_rows(rows,id,kind,-1)
	else:
		var base:=_door_base(cell,old)
		var rows:Array=[[base,0,-1]]
		var item:=old if old in [49,57] else 27
		if old in [24,25,33,34]:
			if not _valid_door(base): return
			rows.append([base+Vector3i.UP,0,-1])
			item=24
		if not _can_spawn_ground(1): return
		if old==57: _broadcast_sign(base,"")
		_commit_structure_rows(rows,id,item,0)
		_spawn_ground_materials(base,[item])

func request_toggle(cell: Vector3i) -> void:
	if not ready_for_play: return
	if hosting: _apply_toggle(1,cell)
	else: _toggle_request.rpc_id(1,cell)

@rpc("any_peer","call_remote","reliable")
func _toggle_request(cell: Vector3i) -> void:
	if multiplayer.is_server(): _apply_toggle(multiplayer.get_remote_sender_id(),cell)

func _apply_toggle(id: int,cell: Vector3i) -> void:
	if not _within_reach(id,cell) or not _rate_limit(id): return
	var old:int=game.block_at(cell)
	if old not in [24,25,27,28,33,34]: return
	var base:=_door_base(cell,old)
	if not orientations.has(base): return
	var turn:=int(orientations[base])
	var rows:Array=[]
	if old in [24,25,33,34]:
		if not _valid_door(base): return
		var closing:bool=game.block_at(base)==25
		if closing and (_occupied(base) or _occupied(base+Vector3i.UP)): return
		var next:=24 if closing else 25
		rows=[[base,next,turn],[base+Vector3i.UP,next+9,turn]]
	else:
		if old==28 and _occupied(base): return
		rows=[[base,27 if old==28 else 28,turn]]
	_commit_structure_rows(rows,id,0,0)

func _commit_structure_rows(rows: Array,id: int,kind: int,delta: int) -> void:
	_structure_sync(rows)
	for peer: int in participants:
		if peer!=1: _structure_sync.rpc_id(peer,rows)
	if delta!=0: _send_stock(id)

@rpc("authority","call_remote","reliable")
func _structure_sync(rows: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	var door_bases: Dictionary={}
	var door_cells: Dictionary={}
	var new_solid:Array[Vector3i]=[]
	for row in rows:
		var cell:Vector3i=row[0]
		var next:=int(row[1])
		var old:int=game.block_at(cell)
		if hosting: recent_placements.erase(cell)
		if next!=old and next not in [0,7,25,28,32,34]: new_solid.append(cell)
		if old in [24,25,33,34] or next in [24,25,33,34]:
			var base:=cell-Vector3i.UP if old in [33,34] or next in [33,34] else cell
			door_bases[base]=true
			door_cells[cell]=true
		if next!=0 and game.has_method("lan_displace_water_source"): game.lan_displace_water_source(cell)
		game.changes[cell]=next
		_set_turn(cell,int(row[2]))
		if game.has_method("lan_update_torch_cell"): game.lan_update_torch_cell(cell,next)
	if not new_solid.is_empty() and game.has_method("lan_resolve_new_blocks"): game.lan_resolve_new_blocks(new_solid,false)
	for row in rows:
		if not door_cells.has(row[0]) or not game.has_method("rebuild_door_neighborhood"): game.rebuild_around(row[0])
	if game.has_method("rebuild_door_neighborhood"):
		for base: Vector3i in door_bases: game.rebuild_door_neighborhood(base)
	game.hud_update()

func request_chest_view(cell: Vector3i,opened: bool) -> void:
	if not ready_for_play: return
	if hosting: _apply_chest_view_request(1,cell,opened)
	else: _chest_view_request.rpc_id(1,cell,opened)

@rpc("any_peer","call_remote","reliable")
func _chest_view_request(cell: Vector3i,opened: bool) -> void:
	if multiplayer.is_server(): _apply_chest_view_request(multiplayer.get_remote_sender_id(),cell,opened)

func _apply_chest_view_request(id: int,cell: Vector3i,opened: bool) -> void:
	if not participants.has(id): return
	if not opened:
		if chest_viewers.get(id,Vector3i(0,-999,0))==cell: _set_chest_viewer(id,cell,false)
		return
	if not _within_reach(id,cell) or game.block_at(cell)!=30: return
	var now:=Time.get_ticks_msec()
	if now-int(chest_view_actions.get(id,-1000))<150: return
	chest_view_actions[id]=now
	_set_chest_viewer(id,cell,true)

func _set_chest_viewer(id: int,cell: Vector3i,opened: bool) -> void:
	var old: Variant=chest_viewers.get(id,null)
	if old==cell and opened: return
	if old!=null:
		chest_viewers.erase(id)
		if old not in chest_viewers.values(): _broadcast_chest_view(old,false)
	if opened:
		var first:=cell not in chest_viewers.values()
		chest_viewers[id]=cell
		if first: _broadcast_chest_view(cell,true)

func _broadcast_chest_view(cell: Vector3i,opened: bool) -> void:
	_chest_view_sync(cell,opened)
	for peer: int in participants:
		if peer!=1: _chest_view_sync.rpc_id(peer,cell,opened)

@rpc("authority","call_remote","reliable")
func _chest_view_sync(cell: Vector3i,opened: bool) -> void:
	if game.has_method("lan_chest_view_sync"): game.lan_chest_view_sync(cell,opened)

func request_chest_transfer(cell: Vector3i,kind: int,deposit: bool,amount: int) -> void:
	if not ready_for_play: return
	if hosting: _apply_chest_transfer(1,cell,kind,deposit,amount)
	else: _chest_request.rpc_id(1,cell,kind,deposit,amount)

@rpc("any_peer","call_remote","reliable")
func _chest_request(cell: Vector3i,kind: int,deposit: bool,amount: int) -> void:
	if multiplayer.is_server(): _apply_chest_transfer(multiplayer.get_remote_sender_id(),cell,kind,deposit,amount)

func _apply_chest_transfer(id: int,cell: Vector3i,kind: int,deposit: bool,amount: int) -> void:
	if not _within_reach(id,cell) or not _rate_limit(id) or game.block_at(cell)!=30 or kind not in ITEMS or kind in STORE.TOOL_IDS or amount<1 or amount>STORE.CHEST_STACK: return
	var items:Dictionary=shared_chests.get(cell,{}).duplicate()
	var current:=int(items.get(kind,0))
	var own:=int(inventories[id].get(kind,0))
	var moved:=0
	if deposit:
		if not shared_chests.has(cell) and shared_chests.size()>=STORE.MAX_CHESTS: return
		moved=mini(mini(own,amount),STORE.chest_room(items,kind))
		if moved<=0 or not _stock_add(id,kind,-moved): return
		items[kind]=current+moved
	else:
		moved=mini(mini(current,amount),STORE.MAX_STOCK-own)
		if moved<=0 or not _stock_add(id,kind,moved): return
		if current==moved: items.erase(kind)
		else: items[kind]=current-moved
	var rows:=STORE.inventory_rows(items)
	_chest_sync(cell,rows)
	for peer: int in participants:
		if peer!=1: _chest_sync.rpc_id(peer,cell,rows)
	_send_stock(id)

@rpc("authority","call_remote","reliable")
func _chest_sync(cell: Vector3i,rows: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	var items:=STORE.inventory_from_rows(rows)
	if items.is_empty(): shared_chests.erase(cell)
	else: shared_chests[cell]=items
	if game.has_method("lan_apply_chest_state"): game.lan_apply_chest_state(cell,rows)

# Retain the old one-pair API for callers/tools and compatibility tests.
# The visual furnace uses the stack-transfer API below.
func request_furnace(cell: Vector3i,start: bool,raw: int=0,fuel: int=0) -> void:
	if not ready_for_play: return
	if hosting: _apply_furnace_request(1,cell,start,raw,fuel)
	else: _furnace_request.rpc_id(1,cell,start,raw,fuel)

@rpc("any_peer","call_remote","reliable")
func _furnace_request(cell: Vector3i,start: bool,raw: int,fuel: int) -> void:
	if multiplayer.is_server(): _apply_furnace_request(multiplayer.get_remote_sender_id(),cell,start,raw,fuel)

func _apply_furnace_request(id: int,cell: Vector3i,start: bool,raw: int,fuel: int) -> void:
	if not _within_reach(id,cell) or not _rate_limit(id) or game.block_at(cell)!=31: return
	if start:
		var next: Dictionary=shared_furnaces.get(cell,FURNACE_QUEUE.blank()).duplicate(true)
		var needs_fuel:=FURNACE_QUEUE.fuel_uses(next)<=0
		if raw not in FURNACE_QUEUE.RAWS or fuel not in FURNACE_QUEUE.FUELS or FURNACE_QUEUE.has_contents(next) or (not shared_furnaces.has(cell) and shared_furnaces.size()>=STORE.MAX_FURNACES): return
		var inv:Dictionary=inventories[id]
		if int(inv.get(raw,0))<1 or (needs_fuel and int(inv.get(fuel,0))<1): return
		if not _stock_add(id,raw,-1): return
		if needs_fuel and not _stock_add(id,fuel,-1):
			_stock_add(id,raw,1)
			return
		FURNACE_QUEUE.deposit(next,FURNACE_QUEUE.RAW,raw,1)
		if needs_fuel: FURNACE_QUEUE.deposit(next,FURNACE_QUEUE.FUEL,fuel,1)
		_broadcast_furnace(cell,next)
	else:
		_change_furnace_stack(id,cell,FURNACE_QUEUE.RESULT,false,0,FURNACE_QUEUE.LIMIT)
		return
	_send_stock(id)

func request_furnace_transfer(cell: Vector3i,slot: int,deposit: bool,kind: int,amount: int,serial: int) -> void:
	if not ready_for_play: return
	if hosting: _apply_furnace_transfer(1,cell,slot,deposit,kind,amount,serial)
	else: _furnace_transfer_request.rpc_id(1,cell,slot,deposit,kind,amount,serial)

@rpc("any_peer","call_remote","reliable")
func _furnace_transfer_request(cell: Vector3i,slot: int,deposit: bool,kind: int,amount: int,serial: int) -> void:
	if multiplayer.is_server(): _apply_furnace_transfer(multiplayer.get_remote_sender_id(),cell,slot,deposit,kind,amount,serial)

func _apply_furnace_transfer(id: int,cell: Vector3i,slot: int,deposit: bool,kind: int,amount: int,serial: int) -> void:
	if not participants.has(id): return
	var ok:=false
	var previous: Dictionary=furnace_request_seen.get(id,{})
	# Retransmitted or stale UI serials never mutate inventory twice.
	if serial>0 and serial<2000000000 and serial>int(previous.get("serial",0)):
		if _within_reach(id,cell) and game.block_at(cell)==31 and _rate_limit(id):
			ok=_change_furnace_stack(id,cell,slot,deposit,kind,amount)
		furnace_request_seen[id]={"serial":serial,"cell":cell,"ok":ok}
	elif serial==int(previous.get("serial",0)) and cell==previous.get("cell"):
		ok=bool(previous.get("ok",false))
	if id==1: _furnace_transfer_response(cell,serial,ok)
	else: _furnace_transfer_response.rpc_id(id,cell,serial,ok)

@rpc("authority","call_remote","reliable")
func _furnace_transfer_response(cell: Vector3i,serial: int,ok: bool) -> void:
	if game.has_method("lan_furnace_transfer_result"): game.lan_furnace_transfer_result(cell,serial,ok)

func _change_furnace_stack(id: int,cell: Vector3i,slot: int,deposit: bool,kind: int,amount: int) -> bool:
	if amount<1 or amount>FURNACE_QUEUE.LIMIT or slot not in [FURNACE_QUEUE.RAW,FURNACE_QUEUE.FUEL,FURNACE_QUEUE.RESULT]: return false
	if not shared_furnaces.has(cell) and (not deposit or shared_furnaces.size()>=STORE.MAX_FURNACES): return false
	var current: Dictionary=shared_furnaces.get(cell,FURNACE_QUEUE.blank())
	var next: Dictionary=current.duplicate(true)
	var inv: Dictionary=inventories[id]
	if deposit:
		if slot==FURNACE_QUEUE.RESULT or kind not in STORE.ITEMS: return false
		var moved:=FURNACE_QUEUE.deposit(next,slot,kind,mini(amount,int(inv.get(kind,0))))
		if moved<=0 or not _stock_add(id,kind,-moved): return false
	else:
		var item:=FURNACE_QUEUE.slot_kind(next,slot)
		if item==0: return false
		var moved:=FURNACE_QUEUE.withdraw(next,slot,mini(amount,STORE.MAX_STOCK-int(inv.get(item,0))))
		if moved.y<=0 or not _stock_add(id,moved.x,moved.y): return false
	_broadcast_furnace(cell,next)
	_send_stock(id)
	return true

func _advance_shared_furnaces(dt: float) -> void:
	for cell: Vector3i in shared_furnaces.keys():
		var f:Dictionary=shared_furnaces[cell]
		if FURNACE_QUEUE.advance(f,dt): _broadcast_furnace(cell,f)

func _broadcast_furnace(cell: Vector3i,state: Dictionary) -> void:
	var row:=FURNACE_QUEUE.wire(state)
	_furnace_sync(cell,row)
	for peer: int in participants:
		if peer!=1: _furnace_sync.rpc_id(peer,cell,row)

@rpc("authority","call_remote","reliable")
func _furnace_sync(cell: Vector3i,row: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	var state:=FURNACE_QUEUE.from_wire(row)
	if row.is_empty(): shared_furnaces.erase(cell)
	elif state.is_empty(): return
	else: shared_furnaces[cell]=state
	if game.has_method("lan_apply_furnace_state"): game.lan_apply_furnace_state(cell,state.duplicate(true))

# Water sources are the shared authority; flood animation is reconstructed from
# the bounded source set and committed edits rather than sending every cell.
@rpc("authority","call_remote","reliable")
func _water_sync(custom: Array,removed: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	if not STORE.valid_water_rows(custom,removed,terrain_generation): return
	if game.has_method("lan_apply_water_rows"): game.lan_apply_water_rows(custom,removed,ready_for_play)

func _broadcast_water() -> void:
	if not game.has_method("lan_water_rows"): return
	var rows: Array=game.lan_water_rows()
	for peer: int in participants:
		if peer!=1: _water_sync.rpc_id(peer,rows[0],rows[1])

func request_bucket(cell: Vector3i,kind: int) -> void:
	if not ready_for_play or bucket_pending or kind not in STORE.BUCKET_IDS: return
	bucket_serial+=1
	bucket_pending=true
	if hosting: _apply_bucket_request(1,cell,kind,bucket_serial)
	else: _bucket_request.rpc_id(1,cell,kind,bucket_serial)

@rpc("any_peer","call_remote","reliable")
func _bucket_request(cell: Vector3i,kind: int,serial: int) -> void:
	if multiplayer.is_server(): _apply_bucket_request(multiplayer.get_remote_sender_id(),cell,kind,serial)

func _apply_bucket_request(id: int,cell: Vector3i,kind: int,serial: int) -> void:
	if not participants.has(id): return
	var previous:=int(bucket_request_seen.get(id,0))
	var ok:=false
	var next:=0
	if serial>previous and serial<2000000000:
		bucket_request_seen[id]=serial
		if kind in STORE.BUCKET_IDS and _within_reach(id,cell) and _rate_limit(id) and game.has_method("bucket_water_edit") and game.has_method("lan_bucket_reachable"):
			var record: Dictionary=profiles[participants[id]]
			var tools:=STORE.tools_from_rows(record.get("tools",[]))
			var uses: Array=tools.get(kind,[])
			var inv: Dictionary=inventories[id]
			var collect:=kind in [12,63]
			var opposite:=int({12:13,13:12,63:64,64:63}.get(kind,0))
			var remaining:=int(uses[0])-(0 if collect else 1) if not uses.is_empty() else -1
			var dest: Array=tools.get(opposite,[])
			game.ensure_dynamic_tree(game.sector_at(cell))
			var offset: Vector3=eye_offsets.get(id,Vector3(0,1.52,0))
			var eye:Vector3=positions[id]+offset
			if not uses.is_empty() and uses.size()==int(inv.get(kind,0)) and dest.size()==int(inv.get(opposite,0)) and (remaining==0 or dest.size()<STORE.MAX_TOOL_STACK) and game.lan_bucket_reachable(eye,cell) and game.bucket_water_edit(cell,collect):
				uses.pop_front()
				if uses.is_empty():
					tools.erase(kind)
					inv.erase(kind)
				else:
					tools[kind]=uses
					inv[kind]=uses.size()
				if remaining>0:
					dest.append(remaining)
					tools[opposite]=dest
					inv[opposite]=dest.size()
					next=opposite
				record["tools"]=STORE.tool_rows(tools)
				record["inventory"]=STORE.inventory_rows(inv)
				_broadcast_water()
				_send_stock(id)
				_send_tools(id)
				ok=true
	if id==1: _bucket_response(kind,next,serial,ok)
	else: _bucket_response.rpc_id(id,kind,next,serial,ok)

@rpc("authority","call_remote","reliable")
func _bucket_response(kind: int,next: int,serial: int,ok: bool) -> void:
	if serial!=bucket_serial or not bucket_pending: return
	bucket_pending=false
	if ok and game.has_method("bucket_slot_result"): game.bucket_slot_result(kind,next)
	elif not ok: game.hit_text="LAN: ação de balde não permitida."

func request_sign(cell:Vector3i,raw:String) -> void:
	if not ready_for_play: return
	if hosting: _apply_sign(1,cell,raw)
	else: _sign_request.rpc_id(1,cell,raw)

@rpc("any_peer","call_remote","reliable")
func _sign_request(cell:Vector3i,raw:String) -> void:
	if multiplayer.is_server(): _apply_sign(multiplayer.get_remote_sender_id(),cell,raw)

func _apply_sign(id:int,cell:Vector3i,raw:String) -> void:
	if not _within_reach(id,cell) or not _rate_limit(id) or raw.length()>160 or game.block_at(cell)!=57: return
	var text:=STORE.clean_sign(raw)
	if not text.is_empty() and not shared_signs.has(cell) and shared_signs.size()>=STORE.MAX_SIGNS: return
	_broadcast_sign(cell,text)

func _broadcast_sign(cell:Vector3i,text:String) -> void:
	_sign_sync(cell,text)
	for peer:int in participants:
		if peer!=1: _sign_sync.rpc_id(peer,cell,text)

@rpc("authority","call_remote","reliable")
func _sign_sync(cell:Vector3i,text:String) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	if text.is_empty(): shared_signs.erase(cell)
	else: shared_signs[cell]=text
	if game.has_method("lan_apply_sign"): game.lan_apply_sign(cell,text)

@rpc("authority","call_remote","reliable")
func _commit_block(cell: Vector3i,kind: int,id: int,stock_kind: int,delta: int) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	_apply_block(cell,kind,id,stock_kind,delta)

func _apply_block(cell: Vector3i,kind: int,id: int,stock_kind: int,delta: int) -> void:
	if hosting:
		recent_placements.erase(cell)
		for peer: int in mine_tickets.keys():
			if mine_tickets[peer]["cell"]==cell: mine_tickets.erase(peer)
	game.ensure_dynamic_tree(game.sector_at(cell))
	var old:int=game.block_at(cell)
	if kind==0 and old==30:
		if hosting:
			for viewer: int in chest_viewers.keys():
				if chest_viewers[viewer]==cell: _set_chest_viewer(viewer,cell,false)
		_set_turn(cell,-1)
	if kind==0 and game.block_at(cell)==32: _set_turn(cell,-1)
	if kind!=0 and game.has_method("lan_displace_water_source"): game.lan_displace_water_source(cell)
	game.changes[cell]=kind
	if kind==0 and game.has_method("lan_clear_blocked_placement"): game.lan_clear_blocked_placement(cell)
	if delta<0 and kind!=old and kind not in [0,7,32] and game.has_method("lan_resolve_new_blocks"): game.lan_resolve_new_blocks([cell],kind in [1,2,3,5,6,10,15,40,41,46,47])
	if hosting and kind==0 and game.has_method("lan_queue_tree_decay_after_edit"): game.lan_queue_tree_decay_after_edit(cell)
	if kind==0 and game.has_method("lan_chest_removed"): game.lan_chest_removed(cell)
	if game.has_method("lan_update_torch_cell"): game.lan_update_torch_cell(cell,kind)
	game.rebuild_around(cell)
	if id==multiplayer.get_unique_id():
		if delta!=0: game.change_stock(stock_kind,delta)
		game.hit_text="LAN: colocou bloco." if delta<0 else "LAN: quebrou "+game.item_name(stock_kind)+". Recolha no chão."
		game.hud_update()

static func craft_preview(cells: Array) -> Vector2i:
	var n:=cells.size()
	if n!=4 and n!=9: return Vector2i.ZERO
	var cols:=2 if n==4 else 3
	var filled:=0
	var wood:=0
	var planks:=0
	var sticks:=0
	var stones:=0
	var fuel_items:=0
	for kind in cells:
		if not STORE.whole(kind,0,64): return Vector2i.ZERO
		if int(kind)==0: continue
		filled+=1
		if int(kind)==5: wood+=1
		if int(kind)==10: planks+=1
		if int(kind)==11: sticks+=1
		if int(kind)==3: stones+=1
		if int(kind) in [36,40]: fuel_items+=1
	if filled==1 and wood==1: return Vector2i(10,4)
	if filled==1 and stones==1: return Vector2i(46,2)
	if filled==2 and planks==2:
		for index in range(n-cols):
			if cells[index]==10 and cells[index+cols]==10: return Vector2i(11,4)
	if filled==4 and planks==4:
		for row in range(cols-1):
			for col in range(cols-1):
				var index:=row*cols+col
				if cells[index]==10 and cells[index+1]==10 and cells[index+cols]==10 and cells[index+cols+1]==10: return Vector2i(15,1)
	if filled==2 and sticks==1 and fuel_items==1: return Vector2i(32,4)
	if n==9 and filled==6 and planks==4 and sticks==2:
		for row in range(2):
			var off:=row*3
			if cells.slice(off,off+6)==[10,11,10,10,11,10]: return Vector2i(26,3)
	if n==9 and filled==6 and planks==6:
		for col in range(2):
			if cells[col]==10 and cells[col+1]==10 and cells[col+3]==10 and cells[col+4]==10 and cells[col+6]==10 and cells[col+7]==10: return Vector2i(24,1)
	if n==9 and filled==6 and planks==2 and sticks==4:
		for row in range(2):
			var off:=row*3
			if cells.slice(off,off+6)==[11,10,11,11,10,11]: return Vector2i(27,1)
	if n==9 and filled==8 and planks==8 and cells[4]==0: return Vector2i(30,1)
	if n==9 and filled==8 and stones==8 and cells[4]==0: return Vector2i(31,1)
	if n==9 and filled==3 and cells.count(59)==3:
		for row in range(3):
			if cells.slice(row*3,row*3+3)==[59,59,59]: return Vector2i(62,1)
	if n==9 and filled==3:
		for material: int in [10,43]:
			if cells.count(material)!=3: continue
			for row in range(2):
				var off:=row*3
				if cells[off]==material and cells[off+2]==material and cells[off+4]==material: return Vector2i(12 if material==10 else 63,1)
	if n==9 and filled==3 and planks==3:
		for row in range(3):
			if cells.slice(row*3,row*3+3)==[10,10,10]: return Vector2i(48,6)
		if cells[0]==10 and cells[4]==10 and cells[8]==10: return Vector2i(49,3)
		if cells[2]==10 and cells[4]==10 and cells[6]==10: return Vector2i(49,3)
	if n==9 and filled==7 and planks==6 and sticks==1 and cells==[10,10,10,10,10,10,0,11,0]: return Vector2i(57,3)
	if n==9:
		for material: int in [10,3]:
			var stone:=material==3
			var material_count:=stones if stone else planks
			if filled==3 and material_count==1 and sticks==2:
				for col in range(3):
					if cells[col]==material and cells[col+3]==11 and cells[col+6]==11: return Vector2i(22 if stone else 21,1)
			if filled==5 and material_count==3 and sticks==2:
				if cells[0]==material and cells[1]==material and cells[2]==material and cells[4]==11 and cells[7]==11: return Vector2i(18 if stone else 17,1)
				for col in range(2):
					if cells[col]!=material or cells[col+1]!=material: continue
					for base_col: int in [col,col+1]:
						var handle_col: int=col+1 if base_col==col else col
						if cells[base_col+3]==material and cells[handle_col+3]==11 and cells[handle_col+6]==11: return Vector2i(20 if stone else 19,1)
	return Vector2i.ZERO

func request_craft(cells: Array,batches: int=1) -> void:
	if not ready_for_play or craft_pending: return
	craft_pending=true
	if hosting: _apply_craft(1,cells,batches)
	else: _craft_request.rpc_id(1,cells,batches)

@rpc("any_peer","call_remote","reliable")
func _craft_request(cells: Array,batches: int) -> void:
	if multiplayer.is_server(): _apply_craft(multiplayer.get_remote_sender_id(),cells,batches)

func _apply_craft(id: int,cells: Array,batches: int=1) -> void:
	if not inventories.has(id): return
	var recipe:=craft_preview(cells)
	var ok:=recipe.x!=0 and batches>=1 and batches<=64 and _rate_limit(id)
	var result: Dictionary=inventories[id].duplicate()
	var produced:=recipe.y*batches if ok else 0
	if ok:
		var needed: Dictionary={}
		for kind in cells:
			if int(kind)!=0: needed[int(kind)]=int(needed.get(int(kind),0))+batches
		for kind: int in needed:
			if int(result.get(kind,0))<int(needed[kind]):
				ok=false
				break
		if ok:
			for kind: int in needed: result[kind]=int(result.get(kind,0))-int(needed[kind])
		if int(result.get(recipe.x,0))+produced>(STORE.MAX_TOOL_STACK if recipe.x in STORE.TOOL_IDS else STORE.MAX_STOCK): ok=false
	if ok:
		result[recipe.x]=int(result.get(recipe.x,0))+produced
		inventories[id]=result
		profiles[participants[id]]["inventory"]=STORE.inventory_rows(result)
		if recipe.x in STORE.TOOL_IDS:
			var tools:=STORE.tools_from_rows(profiles[participants[id]].get("tools",[]))
			var uses: Array=tools.get(recipe.x,[])
			for i in range(batches): uses.append(STORE.tool_max(recipe.x))
			tools[recipe.x]=uses
			profiles[participants[id]]["tools"]=STORE.tool_rows(tools)
	var rows:=STORE.inventory_rows(inventories[id])
	if id==1: _craft_response(ok,recipe.x,produced if ok else 0,batches if ok else 0,rows)
	else: _craft_response.rpc_id(id,ok,recipe.x,produced if ok else 0,batches if ok else 0,rows)
	if ok and recipe.x in STORE.TOOL_IDS: _send_tools(id)

@rpc("authority","call_remote","reliable")
func _craft_response(ok: bool,kind: int,amount: int,batches: int,rows: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	craft_pending=false
	if game.has_method("lan_craft_batch_result"):
		game.lan_craft_batch_result(ok,kind,amount,batches,rows)
	else:
		game.lan_apply_inventory(rows)
		game.lan_craft_result(ok,kind,amount)

func request_crop(planting: bool,cell: Vector3i,seed: int=44) -> void:
	if not ready_for_play: return
	if hosting: _apply_crop(1,planting,cell,seed)
	else: _crop_request.rpc_id(1,planting,cell,seed)

@rpc("any_peer","call_remote","reliable")
func _crop_request(planting: bool,cell: Vector3i,seed: int) -> void:
	if multiplayer.is_server(): _apply_crop(multiplayer.get_remote_sender_id(),planting,cell,seed)

func _apply_crop(id: int,planting: bool,cell: Vector3i,seed: int=44) -> void:
	if not _within_reach(id,cell) or not _rate_limit(id): return
	if planting:
		if game.crop_growth.size()>=STORE.MAX_CROPS or game.crop_growth.has(cell) or game.block_at(cell)!=0 or game.solid_at(cell+Vector3i.DOWN) not in [1,2]: return
		if seed not in STORE.CROP_SEEDS or not _stock_add(id,seed,-1): return
		_send_crop(cell,0.0,seed)
	else:
		if not game.crop_growth.has(cell): return
		var ripe:=float(game.crop_growth[cell])>=40.0
		seed=int(game.crop_kinds.get(cell,44))
		var food:=int(STORE.CROP_FOOD[seed])
		var inventory: Dictionary=inventories[id]
		if int(inventory.get(seed,0))+(2 if ripe else 1)>STORE.MAX_STOCK or (ripe and int(inventory.get(food,0))>=STORE.MAX_STOCK): return
		# Validate room for the maximum possible harvest before rolling;
		# a failed capacity check cannot reroll a standing wheat crop.
		_stock_add(id,seed,STORE.harvest_seed_yield(seed,ripe))
		if ripe: _stock_add(id,food,1)
		_send_crop(cell,-1.0,seed)
	_send_stock(id)

func _send_crop(cell: Vector3i,growth: float,seed: int=44) -> void:
	_crop_update(cell,growth,seed)
	for peer: int in participants:
		if peer!=1: _crop_update.rpc_id(peer,cell,growth,seed)

@rpc("authority","call_remote","reliable")
func _crop_update(cell: Vector3i,growth: float,seed: int) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	if seed not in STORE.CROP_SEEDS: return
	if growth<0.0:
		game.crop_growth.erase(cell)
		game.crop_kinds.erase(cell)
	else:
		game.crop_growth[cell]=clampf(growth,0.0,40.0)
		game.crop_kinds[cell]=seed
	game.lan_render_crops()

func _advance_crops(dt: float) -> void:
	var rows: Array=[]
	for cell: Vector3i in game.crop_growth.keys():
		var before:=float(game.crop_growth[cell])
		if before>=40.0: continue
		var growth:=minf(40.0,before+dt*(2.0 if game.crop_water_near(cell) else 1.0))
		game.crop_growth[cell]=growth
		rows.append([cell,growth,int(game.crop_kinds.get(cell,44))])
	if rows.is_empty(): return
	game.lan_render_crops()
	for peer: int in participants:
		if peer!=1: _crop_batch.rpc_id(peer,rows)

@rpc("authority","call_remote","reliable")
func _crop_batch(rows: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	for row in rows:
		if row is Array and row.size()==3 and row[0] is Vector3i and int(row[2]) in STORE.CROP_SEEDS:
			game.crop_growth[row[0]]=clampf(float(row[1]),0.0,40.0)
			game.crop_kinds[row[0]]=int(row[2])
	game.lan_render_crops()

func request_eat(kind: int=45) -> void:
	if not ready_for_play: return
	if hosting: _apply_eat(1,kind)
	else: _eat_request.rpc_id(1,kind)

@rpc("any_peer","call_remote","reliable")
func _eat_request(kind: int) -> void:
	if multiplayer.is_server(): _apply_eat(multiplayer.get_remote_sender_id(),kind)

func _apply_eat(id: int,kind: int=45) -> void:
	if kind not in [8,45,61,62] or not participants.has(id) or not _rate_limit(id): return
	var record: Dictionary=profiles[participants[id]]
	var hp:=int(record["health"])
	if id==1: hp=int(game.health)
	var food:=clampf(float(record.get("hunger",100.0)),0.0,100.0)
	if (hp>=100 and food>=99.9) or not _stock_add(id,kind,-1): return
	var nutrition:=25.0 if kind==8 else (30.0 if kind==62 else (16.0 if kind==61 else 20.0))
	var healing:=20 if kind==8 else (18 if kind==62 else (8 if kind==61 else 12))
	hp=mini(100,hp+healing)
	food=minf(100.0,food+nutrition)
	record["health"]=hp
	record["hunger"]=food
	record["starving_timer"]=0.0
	_send_stock(id)
	if id==1:
		_health_update(hp)
		if game.has_method("lan_set_hunger"):
			game.lan_set_hunger(food)
			game.starving_timer=0.0
	else: _send_survival_event(id,0,false,positions[id],"Alimento")

@rpc("authority","call_remote","reliable")
func _health_update(hp: int) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	game.lan_set_health(hp)

func request_attack(target: int) -> void:
	if not ready_for_play or not pvp: return
	if hosting: _apply_attack(1,target)
	else: _attack_request.rpc_id(1,target)

@rpc("any_peer","call_remote","reliable")
func _attack_request(target: int) -> void:
	if multiplayer.is_server(): _apply_attack(multiplayer.get_remote_sender_id(),target)

func _apply_attack(attacker: int,target: int) -> void:
	if not pvp or attacker==target or not positions.has(attacker) or not positions.has(target): return
	var start: Vector3=positions[attacker]+Vector3.UP
	var end: Vector3=positions[target]+Vector3.UP
	if start.distance_to(end)>3.0: return
	for i in range(1,10):
		var point:=start.lerp(end,float(i)/10.0)
		var cell:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
		if game.solid_at(cell)!=0: return
	var now:=Time.get_ticks_msec()
	if now-int(last_hits.get(attacker,-1000))<450: return
	last_hits[attacker]=now
	if target==1: game.apply_damage(20,"Golpe de jogador")
	else: _take_hit.rpc_id(target)

@rpc("authority","call_remote","reliable")
func _take_hit() -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	game.apply_damage(20,"Golpe de jogador")

