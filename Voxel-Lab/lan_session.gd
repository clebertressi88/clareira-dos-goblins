extends Node
# Private, host-authoritative LAN for eight players (host + seven guests). No UPnP, relay or solo save access.
const STORE = preload("res://lan_store.gd")
const DISCOVERY = preload("res://lan_discovery.gd")
var discovery: Node
const PORT := 24863
const PROTOCOL := 13
const MAX_PLAYERS := 8
# Smooth only the rendered avatar. Host-authoritative positions stay unchanged.
const AVATAR_SMOOTH_SECONDS := .10
const AVATAR_SNAP_DISTANCE := 3.0
const SLOT_COLORS := [Color("#d28a37"),Color("#497cc6"),Color("#59ac78"),Color("#b775c6"),Color("#dd6966"),Color("#52aaa9"),Color("#e3c650"),Color("#a3a7ae")]
const BLOCKS := STORE.BLOCKS
const ORIENTED := STORE.ORIENTED
var orientations: Dictionary={}
var shared_chests: Dictionary={}
var shared_furnaces: Dictionary={}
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
var rotations: Dictionary = {}
var inventories: Dictionary = {}
var mine_tickets: Dictionary={}
var last_actions: Dictionary = {}
var last_hits: Dictionary = {}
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

func start(world: Node, host: bool, address: String, allow_pvp: bool=false, host_save: String=HOST_SAVE, device_save: String=DEVICE_SAVE,nickname: String="") -> bool:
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
		var recovered:=STORE.load_recovery(world_path)
		if not bool(recovered.get("ok",false)):
			status="LAN: arquivo do mundo inválido; cópias preservadas. Não foi sobrescrito."
			return false
		if bool(recovered.get("exists",false)):
			var data: Dictionary=recovered["data"]
			world_id=data["world_id"]
			generation=int(data["generation"])
			profiles=data["profiles"].duplicate(true)
			host_recovered=String(recovered.get("source",""))!=""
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
				_furnace_sync(Vector3i(int(row[0]),int(row[1]),int(row[2])),float(row[3]),int(row[4]))
			for row in data.get("signs",[]):
				_sign_sync(Vector3i(int(row[0]),int(row[1]),int(row[2])),str(row[3]))
			for row in data["crops"]:
				var crop_cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
				game.crop_growth[crop_cell]=float(row[3])
				game.crop_kinds[crop_cell]=int(row[4]) if row.size()==5 else 44
			game.day_clock=float(data["day_clock"])
			_restore_ground_drops(data.get("drops",[]))
			_rebuild_snapshot()
		else:
			world_id=STORE.token()
			profiles["host"]=game.lan_capture_profile()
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
		discovery.call("start_advertising",address,pvp)
		_refresh_capacity()
	else:
		status="LAN: conectando a %s:%d" % [address,PORT]
	return true

func _rebuild_snapshot() -> void:
	game.recompute_water({},true)
	for key: Vector2i in game.chunks.keys(): game.build_sector(key)
	game.apply_daylight()
	game.lan_render_crops()

func _capture_host() -> void:
	if not participants.has(1): return
	var record: Dictionary=game.lan_capture_profile()
	record["inventory"]=STORE.inventory_rows(inventories[1])
	record["tools"]=profiles["host"].get("tools",[]).duplicate(true)
	record["display_name"]="Anfitrião"
	record["preferred_slot"]=1
	if STORE.valid_profile(record): profiles["host"]=record
	positions[1]=game.player.position
	rotations[1]=game.player.rotation.y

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
		furnaces.append([cell.x,cell.y,cell.z,float(f["remaining"]),int(f["output"])])
	var signs:Array=[]
	for cell:Vector3i in shared_signs: signs.append([cell.x,cell.y,cell.z,str(shared_signs[cell])])
	var next_generation:=generation+1
	var data: Dictionary={"format":STORE.FORMAT,"world_id":world_id,"generation":next_generation,"day_clock":fposmod(float(game.day_clock),1600.0),"edits":edits,"crops":crops,"profiles":profiles,"orientations":turns,"chests":chests,"furnaces":furnaces,"signs":signs,"drops":_ground_save_rows()}
	if not STORE.write_atomic(world_path,data):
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
	for cell: Vector3i in shared_chests: _chest_sync.rpc_id(id,cell,STORE.inventory_rows(shared_chests[cell]))
	for cell: Vector3i in shared_furnaces:
		var f:Dictionary=shared_furnaces[cell]
		_furnace_sync.rpc_id(id,cell,float(f["remaining"]),int(f["output"]))
	for cell:Vector3i in shared_signs: _sign_sync.rpc_id(id,cell,str(shared_signs[cell]))
	_publish_ground_drops(ground_drops.keys(),[],id)
	_snapshot_end.rpc_id(id,pvp,record,float(game.day_clock))
	_host_count_status()
	_refresh_capacity()

@rpc("authority","call_remote","reliable")
func _reject(reason: String) -> void:
	ready_for_play=false
	status=reason

func _peer_left(id: int) -> void:
	var had_profile:=participants.has(id)
	if had_profile: save_now()
	pending_peers.erase(id)
	participants.erase(id)
	participant_slots.erase(id)
	participant_names.erase(id)
	inventories.erase(id)
	mine_tickets.erase(id)
	positions.erase(id)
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
func _snapshot(batch: Array) -> void:
	for row in batch:
		if row is Array and row.size()==3 and row[0] is Vector3i:
			var cell: Vector3i=row[0]
			game.ensure_dynamic_tree(game.sector_at(cell))
			game.changes[cell]=int(row[1])
			if int(row[1]) in ORIENTED: _set_turn(cell,int(row[2]))
			if game.has_method("lan_update_torch_cell"): game.lan_update_torch_cell(cell,int(row[1]))

@rpc("authority","call_remote","reliable")
func _snapshot_crops(rows: Array) -> void:
	game.crop_growth.clear()
	game.crop_kinds.clear()
	for row in rows:
		if row is Array and row.size()==3 and row[0] is Vector3i and int(row[2]) in STORE.CROP_SEEDS:
			game.crop_growth[row[0]]=clampf(float(row[1]),0.0,40.0)
			game.crop_kinds[row[0]]=int(row[2])

@rpc("authority","call_remote","reliable")
func _snapshot_end(enabled: bool,record: Dictionary,day: float) -> void:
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
		if connect_timer>20.0 and status.begins_with("LAN: conectando"): status="LAN: tempo de conexão esgotado. Use /lan sair e confira a rede."
	if not ready_for_play: return
	_advance_avatars(dt)
	if hosting:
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
		for id: int in mine_tickets.keys():
			var ticket: Dictionary=mine_tickets[id]
			if not _within_reach(id,ticket["cell"]) or Time.get_ticks_msec()-int(ticket["start"])>int(ticket["duration"])+5000: mine_tickets.erase(id)
		var snapshot: Array=[]
		for id: int in positions:
			var slot: int=int(participant_slots.get(id,1))
			var nickname: String=str(participant_names.get(id,""))
			snapshot.append([id,positions[id],rotations.get(id,0.0),slot,nickname])
			if id!=1: _update_avatar(id,positions[id],float(rotations.get(id,0.0)),slot,nickname)
		for id: int in participants:
			if id!=1: _render_poses.rpc_id(id,snapshot,float(game.day_clock))
	else:
		_submit_pose.rpc_id(1,game.lan_capture_profile())

# Only the host calculates decay. Air commits also persist through the normal
# world save and snapshot, without awarding mined items or touching tool wear.
func _advance_leaf_decay(dt: float) -> void:
	if not hosting or save_failed or game.changes.size()>=MAX_EDITS or not game.has_method("lan_next_leaf_decay"): return
	var cell: Variant=game.lan_next_leaf_decay(dt)
	if not cell is Vector3i or not STORE.valid_cell(cell.x,cell.y,cell.z) or game.block_at(cell)!=6: return
	_apply_block(cell,0,0,0,0)
	for peer: int in participants:
		if peer!=1: _commit_block.rpc_id(peer,cell,0,0,0,0)

func pose_valid(pos: Vector3, yaw: float) -> bool:
	return pos.is_finite() and is_finite(yaw) and absf(pos.x)<100000.0 and absf(pos.z)<100000.0 and pos.y>-40.0 and pos.y<80.0

func _accept_profile(id: int,record: Dictionary) -> void:
	if not participants.has(id) or not inventories.has(id): return
	# A client can report movement, local fall damage, and hotbar selection.
	# Inventory is never accepted from the client.
	var trusted: Dictionary={"pose":record.get("pose",null),"health":record.get("health",null),"slots":record.get("slots",null),"selected":record.get("selected",null),"inventory":STORE.inventory_rows(inventories[id]),"tools":profiles[participants[id]].get("tools",[]).duplicate(true),"display_name":participant_names.get(id,""),"preferred_slot":participant_slots.get(id,0)}
	if not STORE.valid_profile(trusted): return
	var pose: Array=trusted["pose"]
	var pos:=Vector3(float(pose[0]),float(pose[1]),float(pose[2]))
	positions[id]=pos
	rotations[id]=float(pose[3])
	profiles[participants[id]]=trusted

@rpc("any_peer","call_remote","unreliable_ordered")
func _submit_pose(record: Dictionary) -> void:
	if multiplayer.is_server(): _accept_profile(multiplayer.get_remote_sender_id(),record)

@rpc("authority","call_remote","unreliable_ordered")
func _render_poses(snapshot: Array,day: float) -> void:
	if not ready_for_play: return
	game.day_clock=fposmod(day,1600.0)
	game.apply_daylight()
	var active: Dictionary={}
	for row in snapshot:
		if not row is Array or row.size()!=5 or not STORE.whole(row[3],1,MAX_PLAYERS): continue
		var id:=int(row[0])
		if id==multiplayer.get_unique_id():
			local_slot=int(row[3])
			local_label=_slot_label(local_slot,str(row[4]))
			continue
		if row[1] is Vector3:
			active[id]=true
			_update_avatar(id,row[1],float(row[2]),int(row[3]),str(row[4]))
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

func _update_avatar(id: int,pos: Vector3,yaw: float,slot: int,nickname: String) -> void:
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

func _advance_avatars(dt: float) -> void:
	for avatar: StaticBody3D in avatars.values():
		if not is_instance_valid(avatar) or not avatar.has_meta("pose_target"): continue
		var elapsed:=minf(AVATAR_SMOOTH_SECONDS,float(avatar.get_meta("pose_elapsed"))+maxf(dt,0.0))
		var weight:=elapsed/AVATAR_SMOOTH_SECONDS
		avatar.global_position=Vector3(avatar.get_meta("pose_start")).lerp(Vector3(avatar.get_meta("pose_target")),weight)
		avatar.rotation.y=lerp_angle(float(avatar.get_meta("pose_yaw_start")),float(avatar.get_meta("pose_yaw_target")),weight)
		avatar.set_meta("pose_elapsed",elapsed)


func _within_reach(id: int,cell: Vector3i) -> bool:
	if not inventories.has(id) or not positions.has(id): return false
	if not STORE.valid_cell(cell.x,cell.y,cell.z): return false
	var pos: Vector3=positions[id]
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
	game.lan_apply_inventory(rows)

func _send_tools(id: int) -> void:
	var rows: Array=profiles[participants[id]].get("tools",[])
	if id==1: _tool_sync(rows)
	else: _tool_sync.rpc_id(id,rows)

@rpc("authority","call_remote","reliable")
func _tool_sync(rows: Array) -> void:
	if game.has_method("lan_apply_tools"): game.lan_apply_tools(rows)

# Mining duration matches the solo tool/terrain rules; time is measured on the host.
static func mining_duration(kind: int,tool: int) -> float:
	var base:=.5
	if kind in [3,40,41]: base=1.7
	elif kind in [5,10,15]: base=1.0
	elif kind==6: base=.2
	if kind in [3,40,41] and tool in [17,18]: return base*(.45 if tool==17 else .24)
	if kind in [5,10,15] and tool in [19,20]: return base*(.42 if tool==19 else .24)
	if kind in [1,2] and tool in [21,22]: return base*(.42 if tool==21 else .24)
	return base

func request_mining_begin(cell: Vector3i,kind: int) -> void:
	if not ready_for_play: return
	var tool:=kind if kind in STORE.TOOL_IDS else 0
	if hosting: _mining_begin(1,cell,tool)
	else: _mine_begin_request.rpc_id(1,cell,tool)

@rpc("any_peer","call_remote","reliable")
func _mine_begin_request(cell: Vector3i,tool: int) -> void:
	if multiplayer.is_server(): _mining_begin(multiplayer.get_remote_sender_id(),cell,tool)

func _mining_begin(id: int,cell: Vector3i,tool: int) -> void:
	mine_tickets.erase(id)
	if not _within_reach(id,cell) or save_failed: return
	if tool!=0 and (tool not in STORE.TOOL_IDS or int(inventories[id].get(tool,0))<=0): return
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
	var tool:=kind if kind in STORE.TOOL_IDS else 0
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
	if tool!=0 and int(inventories[id].get(tool,0))<=0: return
	var old: int=game.block_at(cell)
	if old!=int(ticket["old"]): return
	_apply_request(id,false,cell,0)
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

func request_block(placing: bool,cell: Vector3i,kind: int) -> void:
	if not ready_for_play: return
	if hosting: _apply_request(1,placing,cell,kind)
	else: _block_request.rpc_id(1,placing,cell,kind)

@rpc("any_peer","call_remote","reliable")
func _block_request(placing: bool,cell: Vector3i,kind: int) -> void:
	if multiplayer.is_server(): _apply_request(multiplayer.get_remote_sender_id(),placing,cell,kind)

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
	if game.has_method("lan_sync_ground_drops"): game.lan_sync_ground_drops(rows,removed)

func _ground_rest_y(pos: Vector3) -> float:
	# Same logical floor and rest height as solo dropped items. This works
	# even if the host is outside the guest's rendered region.
	var x:=floori(pos.x)
	var z:=floori(pos.z)
	game.ensure_dynamic_tree(game.sector_at(Vector3i(x,0,z)))
	for y in range(mini(24,floori(pos.y-.2)),-13,-1):
		if game.solid_at(Vector3i(x,y,z))!=0: return float(y)+1.2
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

func _apply_request(id: int,placing: bool,cell: Vector3i,kind: int) -> void:
	if not _within_reach(id,cell) or not _rate_limit(id) or (not placing and kind in STORE.TOOL_IDS): return
	if not game.changes.has(cell) and game.changes.size()>=MAX_EDITS: return
	game.ensure_dynamic_tree(game.sector_at(cell))
	var old: int=game.block_at(cell)
	if (placing and kind in [24,27,49,57]) or (not placing and old in ORIENTED):
		_apply_structure_request(id,placing,cell,kind,old)
		return
	if placing and kind in ORIENTED: return
	if not placing and old==30 and shared_chests.has(cell): return
	if not placing and old==31 and shared_furnaces.has(cell): return
	var natural_grass: bool=old==1 and not game.changes.has(cell)
	var next:=0
	var stock_kind:=old
	var delta:=0
	var materials: Array[int]=[]
	var above:=cell+Vector3i.UP
	if placing:
		if kind not in BLOCKS or old!=0 or game.crop_growth.has(cell): return
		var bounds:=AABB(Vector3(cell),Vector3.ONE)
		for peer_pos: Vector3 in positions.values():
			if bounds.intersects(AABB(peer_pos+Vector3(-.29,.02,-.29),Vector3(.58,1.61,.58))): return
		next=kind
		stock_kind=kind
		delta=-1
		if not _stock_add(id,stock_kind,delta): return
	else:
		if old not in BLOCKS or old not in ITEMS: return
		materials.append(old)
		if old==1 and absi(hash(cell))%5==0: materials.append(44)
		if natural_grass:
			if absi(hash(cell+Vector3i(89,3,19)))%7==0: materials.append(58)
			if absi(hash(cell+Vector3i(-57,7,41)))%9==0: materials.append(60)
		if game.crop_growth.has(above): materials.append(int(game.crop_kinds.get(above,44)))
		if not _can_spawn_ground(materials.size()): return
	_apply_block(cell,next,id,stock_kind,delta)
	for peer: int in participants:
		if peer!=1: _commit_block.rpc_id(peer,cell,next,id,stock_kind,delta)
	if not placing:
		if game.crop_growth.has(above):
			var seed:=int(game.crop_kinds.get(above,44))
			_send_crop(above,-1.0,seed)
		_spawn_ground_materials(cell,materials)

func _set_turn(cell: Vector3i,turn: int) -> void:
	if turn<0: orientations.erase(cell)
	else: orientations[cell]=clampi(turn,0,3)
	if game.has_method("lan_set_structure_orientation"): game.lan_set_structure_orientation(cell,turn)

func _occupied(cell: Vector3i) -> bool:
	var bounds:=AABB(Vector3(cell),Vector3.ONE)
	for peer_pos: Vector3 in positions.values():
		if bounds.intersects(AABB(peer_pos+Vector3(-.29,.02,-.29),Vector3(.58,1.61,.58))): return true
	return false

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
		if old!=0 or game.crop_growth.has(cell) or _occupied(cell): return
		var turn:=_turn_for(id)
		var rows:Array=[[cell,kind,turn]]
		if kind==24:
			var top:=cell+Vector3i.UP
			if not _room_for_edits([cell,top]) or game.block_at(top)!=0 or game.crop_growth.has(top) or _occupied(top) or int(game.block_at(cell+Vector3i.DOWN)) not in [1,2,3,4,5,6,10,15,40,41]: return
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
	for row in rows:
		var cell:Vector3i=row[0]
		game.changes[cell]=int(row[1])
		_set_turn(cell,int(row[2]))
	for row in rows: game.rebuild_around(row[0])
	game.hud_update()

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
		if not items.has(kind) and items.size()>=STORE.CHEST_TYPES: return
		moved=mini(mini(own,amount),STORE.CHEST_STACK-current)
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
	var items:=STORE.inventory_from_rows(rows)
	if items.is_empty(): shared_chests.erase(cell)
	else: shared_chests[cell]=items
	if game.has_method("lan_apply_chest_state"): game.lan_apply_chest_state(cell,rows)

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
		var output:=36 if raw==5 else 43 if raw==41 else 47 if raw==46 else 0
		if output==0 or fuel not in [10,36,40] or shared_furnaces.has(cell) or shared_furnaces.size()>=STORE.MAX_FURNACES: return
		var inv:Dictionary=inventories[id]
		if int(inv.get(raw,0))<1 or int(inv.get(fuel,0))<1: return
		# Both ingredients are distinct, validated before the first mutation.
		if not _stock_add(id,raw,-1): return
		if not _stock_add(id,fuel,-1):
			_stock_add(id,raw,1)
			return
		_broadcast_furnace(cell,5.0,output)
	else:
		if not shared_furnaces.has(cell): return
		var state:Dictionary=shared_furnaces[cell]
		if float(state["remaining"])>0.0 or not _stock_add(id,int(state["output"]),1): return
		_broadcast_furnace(cell,0.0,0)
	_send_stock(id)

func _advance_shared_furnaces(dt: float) -> void:
	for cell: Vector3i in shared_furnaces.keys():
		var f:Dictionary=shared_furnaces[cell]
		var before:=float(f["remaining"])
		if before<=0.0: continue
		f["remaining"]=maxf(0.0,before-dt)
		if float(f["remaining"])<=0.0: _broadcast_furnace(cell,0.0,int(f["output"]))

func _broadcast_furnace(cell: Vector3i,remaining: float,output: int) -> void:
	_furnace_sync(cell,remaining,output)
	for peer: int in participants:
		if peer!=1: _furnace_sync.rpc_id(peer,cell,remaining,output)

@rpc("authority","call_remote","reliable")
func _furnace_sync(cell: Vector3i,remaining: float,output: int) -> void:
	if output==0: shared_furnaces.erase(cell)
	else: shared_furnaces[cell]={"remaining":remaining,"output":output}
	if game.has_method("lan_apply_furnace_state"): game.lan_apply_furnace_state(cell,remaining,output)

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
	if text.is_empty(): shared_signs.erase(cell)
	else: shared_signs[cell]=text
	if game.has_method("lan_apply_sign"): game.lan_apply_sign(cell,text)

@rpc("authority","call_remote","reliable")
func _commit_block(cell: Vector3i,kind: int,id: int,stock_kind: int,delta: int) -> void:
	_apply_block(cell,kind,id,stock_kind,delta)

func _apply_block(cell: Vector3i,kind: int,id: int,stock_kind: int,delta: int) -> void:
	if hosting:
		for peer: int in mine_tickets.keys():
			if mine_tickets[peer]["cell"]==cell: mine_tickets.erase(peer)
	game.ensure_dynamic_tree(game.sector_at(cell))
	game.changes[cell]=kind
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
		if not STORE.whole(kind,0,62): return Vector2i.ZERO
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
	if filled==2 and sticks==1 and (planks==1 or fuel_items==1): return Vector2i(32,4)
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

func request_craft(cells: Array) -> void:
	if not ready_for_play or craft_pending: return
	craft_pending=true
	if hosting: _apply_craft(1,cells)
	else: _craft_request.rpc_id(1,cells)

@rpc("any_peer","call_remote","reliable")
func _craft_request(cells: Array) -> void:
	if multiplayer.is_server(): _apply_craft(multiplayer.get_remote_sender_id(),cells)

func _apply_craft(id: int,cells: Array) -> void:
	if not inventories.has(id): return
	var recipe:=craft_preview(cells)
	var ok:=recipe.x!=0 and _rate_limit(id)
	var result: Dictionary=inventories[id].duplicate()
	if ok:
		for kind in cells:
			if int(kind)==0: continue
			if int(result.get(int(kind),0))<=0:
				ok=false
				break
			result[int(kind)]=int(result.get(int(kind),0))-1
		if int(result.get(recipe.x,0))+recipe.y>(STORE.MAX_TOOL_STACK if recipe.x in STORE.TOOL_IDS else STORE.MAX_STOCK): ok=false
	if ok:
		result[recipe.x]=int(result.get(recipe.x,0))+recipe.y
		inventories[id]=result
		profiles[participants[id]]["inventory"]=STORE.inventory_rows(result)
		if recipe.x in STORE.TOOL_IDS:
			var tools:=STORE.tools_from_rows(profiles[participants[id]].get("tools",[]))
			var uses: Array=tools.get(recipe.x,[])
			uses.append(STORE.tool_max(recipe.x))
			tools[recipe.x]=uses
			profiles[participants[id]]["tools"]=STORE.tool_rows(tools)
	var rows:=STORE.inventory_rows(inventories[id])
	if id==1: _craft_response(ok,recipe.x,recipe.y,rows)
	else: _craft_response.rpc_id(id,ok,recipe.x,recipe.y,rows)
	if ok and recipe.x in STORE.TOOL_IDS: _send_tools(id)

@rpc("authority","call_remote","reliable")
func _craft_response(ok: bool,kind: int,amount: int,rows: Array) -> void:
	craft_pending=false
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
		_stock_add(id,seed,2 if ripe else 1)
		if ripe: _stock_add(id,food,1)
		_send_crop(cell,-1.0,seed)
	_send_stock(id)

func _send_crop(cell: Vector3i,growth: float,seed: int=44) -> void:
	_crop_update(cell,growth,seed)
	for peer: int in participants:
		if peer!=1: _crop_update.rpc_id(peer,cell,growth,seed)

@rpc("authority","call_remote","reliable")
func _crop_update(cell: Vector3i,growth: float,seed: int) -> void:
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
	if kind not in [45,61,62] or not participants.has(id) or not _rate_limit(id): return
	var record: Dictionary=profiles[participants[id]]
	var hp:=int(record["health"])
	if id==1: hp=int(game.health)
	if hp>=100 or not _stock_add(id,kind,-1): return
	hp=mini(100,hp+(30 if kind==62 else (12 if kind==61 else 20)))
	record["health"]=hp
	_send_stock(id)
	if id==1: _health_update(hp)
	else: _health_update.rpc_id(id,hp)

@rpc("authority","call_remote","reliable")
func _health_update(hp: int) -> void:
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
	game.apply_damage(20,"Golpe de jogador")

