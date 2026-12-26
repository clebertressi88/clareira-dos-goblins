extends Node
const SPECIES=preload("res://wood_species.gd")
# Private, host-authoritative LAN for eight players (host + seven guests). No UPnP, relay or solo save access.
const SEEDS=preload("res://world_seeds.gd")
const STORE = preload("res://lan_store.gd")
const FURNACE_QUEUE=preload("res://furnace_queue.gd")
const INFERNO_MOBS=preload("res://inferno_mobs.gd")
var lava_elapsed:Dictionary={}
const SUFFOCATION=preload("res://suffocation.gd")
const HUNGER_RULES=preload("res://hunger_rules.gd")
const DISCOVERY = preload("res://lan_discovery.gd")
var discovery: Node
const PORT := 24863
const PROTOCOL := 42
const WOLF=preload("res://wolf_clothing.gd")
const EQUIP=preload("res://armor_equipment.gd")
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
var chest_break_invalidated:Dictionary={}
var chest_view_actions: Dictionary={}
const CHEST_LAYOUT=preload("res://chest_slots.gd")
var shared_chest_slots:Dictionary={}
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
const SLEEP_POSE=preload("res://sleep_pose.gd")
const DEFAULT_SLOTS := STORE.DEFAULT_SLOTS
const MAX_EDITS := STORE.MAX_EDITS
const HOST_SAVE := "user://voxel_lan_host_v1.json"
const HOST_CAVERN_SAVE := "user://voxel_lan_host_cavernas_v2.json"
const HOST_BIOMES_SAVE := "user://voxel_lan_host_biomas_v1.json"
const HOST_VILLAGES_SAVE := "user://voxel_lan_host_biomas_vilas_v1.json"
const BIOME_V4=preload("res://biome_transition_prototype.gd")
const DEVICE_SAVE := "user://voxel_lan_identity_v1.json"
var game
var ready_for_play := false
var pvp := false
var pvp_epoch:=0
var restricted_miners:Dictionary={}
var local_mining_allowed:=true
var hosting := false
var performance_logger:RefCounted
var status := "LAN: desconectado"
var avatars: Dictionary = {}
# One cached mesh per slot: blocky silhouette without extra draw calls.
var avatar_meshes: Dictionary = {}
var positions: Dictionary = {}
var previous_positions: Dictionary={}
var pose_motion: Dictionary={}
# A per-peer epoch excludes old unreliable poses after a reliable host teleport.
var admin_tp_serials:Dictionary={}
var local_admin_tp_serial:=0
const PLAYER_BODY_LAYER:=16
const PLAYER_CONTACT_RANGE:=.68
const PLAYER_CONTACT_SKIN:=.608
const PLAYER_CONTACT_MAX:=1.25
const PLAYER_CONTACT_FRESH_MS:=750
var contact_forces:Dictionary={}
var recent_placements: Dictionary={} # Host only; short-lived, never persisted.
var rotations: Dictionary = {}
var crouch_states: Dictionary={} # Cosmetic, never persisted.
# Transient guest intent, bound to its last accepted host-owned hotbar slot.
# Stance never enters the save or grants stock; damage and wear remain authoritative.
var shield_stances:Dictionary={}
const SHIELD_KIND:=54
const SHIELD_POSE_FRESH_MS:=450
var inventories: Dictionary = {}
var mine_tickets: Dictionary={}
# One monotonic gesture token per participant, not persisted and never tied to
# stock. Replayed/late requests cannot create a second authoritative break.
var mine_latest_serial: Dictionary={}
var mine_last_feedback: Dictionary={}
var mining_request_serial:=0
var mining_local_feedback: Dictionary={}
var last_actions: Dictionary = {}
# Server-created, bounded virtual arrows. Clients send aim only.
const BOW_REACH:=16.0
const BOW_SPEED:=25.0
const BOW_COOLDOWN_MS:=750
const BOW_MAX_SHOTS:=8
var bow_shots:Dictionary={}
var bow_last_fire:Dictionary={}
var next_bow_shot:=1
var last_hits: Dictionary = {}
# Water exposure and damage are calculated exclusively by the host.
var eye_offsets: Dictionary={}
var drown_serials: Dictionary={}
var suffocation_elapsed: Dictionary={}
var drown_pending: Dictionary={}
var local_drown_serial:=0
# Hunger activity is calculated by the host from the admitted pose stream.
var hunger_pose_ms: Dictionary={}
var regeneration_elapsed: Dictionary={}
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
var terrain_seed:=0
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
var session_ending:=false
var disconnection_seen:=false
var last_host_activity_ms:=0
const HOST_HEARTBEAT_TIMEOUT_MS:=12000
var craft_pending := false
var hotbar_pending:=false
var hotbar_serial:=0
var bucket_request_seen: Dictionary={}
var bucket_serial:=0
var bucket_pending:=false
var host_recovered := false
var sleep_votes: Dictionary={}
var last_sleep_count:=Vector2i(-1,-1)
var sleep_round_serial:=0
var sleep_round_elapsed:=-1.0
var sleep_round_fading:=false
var sleep_round_acks:Dictionary={}
var fall_death_pending:=false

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

func start(world: Node, host: bool, address: String, allow_pvp: bool=false, host_save: String=HOST_SAVE, device_save: String=DEVICE_SAVE,nickname: String="",map_generation: int=1,map_seed:int=0) -> bool:
	game=world
	if game.has_method("performance_diagnostics"):performance_logger=game.performance_diagnostics()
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
		if map_generation not in [1,2,3,4,5,6,7,8,9,10,11,12] or (world_path==HOST_SAVE and map_generation!=1) or (world_path==HOST_CAVERN_SAVE and map_generation!=2) or (world_path==HOST_BIOMES_SAVE and map_generation!=3) or (world_path==HOST_VILLAGES_SAVE and map_generation!=4) or (map_generation==4 and world_path!=HOST_VILLAGES_SAVE) or (map_generation in [5,6,7,8,9,10,11,12] and (not SEEDS.valid(map_seed) or world_path!=SEEDS.path_for(map_seed,true,map_generation))) or (map_generation not in [5,6,7,8,9,10,11,12] and (map_seed!=0 or (world_path.begins_with("user://"+SEEDS.LAN_PREFIX) or world_path.begins_with("user://"+SEEDS.LAN_INFERNO_PREFIX) or world_path.begins_with("user://"+SEEDS.LAN_INFERNO_NEW_PREFIX)))):
			status="LAN: perfil do terreno não corresponde ao arquivo selecionado."
			return false
		var recovered:=STORE.load_recovery(world_path,false,map_generation,map_seed)
		if not bool(recovered.get("ok",false)):
			status="LAN: arquivo do mundo inválido; cópias preservadas. Não foi sobrescrito."
			return false
		# Host generation is fixed before any host save edits or restored position.
		if not _prepare_world_generation(map_generation,map_seed):
			status="LAN: geração incompatível com o terreno selecionado."
			return false
		terrain_generation=map_generation
		terrain_seed=BIOME_V4.SEED if map_generation==4 else map_seed
		terrain_descriptor_received=true
		if bool(recovered.get("exists",false)):
			var data: Dictionary=recovered["data"]
			world_id=data["world_id"]
			generation=int(data["generation"])
			profiles=data["profiles"].duplicate(true)
			for identity in data.get("restricted_miners",[]):restricted_miners[str(identity)]=true
			host_recovered=String(recovered.get("source",""))!=""
			if game.has_method("lan_load_tree_sapling_rows"): game.lan_load_tree_sapling_rows(data.get("sapling_sites",[]))
			if game.has_method("load_grass_tuft_rows"):game.load_grass_tuft_rows(data.get("removed_grass_tufts",[]))
			if game.has_method("lan_apply_planted_rows"): game.lan_apply_planted_rows(data.get("planted",[]),data.get("plantings",[]))
			for row in data["edits"]:
				var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
				game.ensure_dynamic_tree(game.sector_at(cell))
				game.changes[cell]=int(row[3])
				if game.has_method("lan_update_torch_cell"): game.lan_update_torch_cell(cell,int(row[3]))
			if game.has_method("lan_resume_tree_decay"): game.lan_resume_tree_decay()
			for row in data.get("orientations",[]):
				_set_turn(Vector3i(int(row[0]),int(row[1]),int(row[2])),int(row[3]))
			var chest_layout_rows:Dictionary={}
			for row in data.get("chest_slot_layouts",[]):
				if row is Array and row.size()==4 and row[3] is Array:chest_layout_rows[Vector3i(int(row[0]),int(row[1]),int(row[2]))]=row[3]
			for row in data.get("chests",[]):
				var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
				_chest_sync(cell,row[3],chest_layout_rows.get(cell,[]))
			for row in data.get("furnaces",[]):
				_furnace_sync(Vector3i(int(row[0]),int(row[1]),int(row[2])),FURNACE_QUEUE.wire(FURNACE_QUEUE.from_wire(row.slice(3))))
			for row in data.get("signs",[]):
				_sign_sync(Vector3i(int(row[0]),int(row[1]),int(row[2])),str(row[3]))
			for row in data["crops"]:
				var crop_cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
				game.crop_growth[crop_cell]=float(row[3])
				game.crop_kinds[crop_cell]=int(row[4]) if row.size()==5 else 44
			game.day_clock=float(data["day_clock"])
			if game.has_method("lan_restore_rabbit_family"):game.lan_restore_rabbit_family(data.get("rabbit_families",[]))
			_restore_ground_drops(data.get("drops",[]))
			if game.has_method("lan_apply_water_rows"): game.lan_apply_water_rows(data.get("water_sources",[]),data.get("removed_water_sources",[]),false)
			_rebuild_snapshot()
			if game.has_method("lan_resume_grass"): game.lan_resume_grass()
		else:
			world_id=STORE.token()
			profiles["host"]=game.lan_capture_profile()
			profiles["host"].erase("crouching")
			profiles["host"]["inventory"]=[]
			profiles["host"]["tools"]=[]
		participants[1]="host"
		participant_slots[1]=1
		var host_name:=device_nickname
		if host_name.is_empty():host_name=STORE.clean_name(str(profiles["host"].get("display_name","")))
		if host_name.is_empty():host_name="Anfitrião"
		participant_names[1]=host_name
		local_slot=1
		local_label=_slot_label(1,host_name)
		inventories[1]=STORE.inventory_from_rows(profiles["host"]["inventory"])
		_profile_hotbar(1)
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
		_refresh_host_sleep_count()
		if game.has_method("sand_resume_edits"): game.sand_resume_edits()
		_publish_ground_drops(ground_drops.keys(),[],1)
		status="LAN: mundo %s em %s:%d | 1/%d jogadores | PvP %s" % ["recuperado" if host_recovered else "salvo",address,PORT,MAX_PLAYERS,"ligado" if pvp else "desligado"]
		discovery=DISCOVERY.new()
		add_child(discovery)
		discovery.call("start_advertising",address,pvp,"127.0.0.1" if address.begins_with("127.") else "255.255.255.255",terrain_generation,str(participant_names.get(1,"Anfitrião")))
		_refresh_capacity()
	else:
		status="LAN: conectando a %s:%d" % [address,PORT]
	return true

func _prepare_world_generation(value: int,seed:int=0) -> bool:
	if value not in [1,2,3,4,5,6,7,8,9,10,11,12]: return false
	if game.has_method("lan_prepare_generation"):
		if value in [5,6,7,8,9,10,11,12]:return bool(game.call("lan_prepare_generation",value,seed))
		return bool(game.call("lan_prepare_generation",value))
	# Legacy test doubles/older world adapters can only represent generation 1.
	return value==1

func _rebuild_snapshot() -> void:
	game.recompute_water({},true)
	for key: Vector2i in game.chunks.keys(): game.build_sector(key)
	game.apply_daylight()
	game.lan_render_crops()
	if game.has_method("lan_render_saplings"): game.lan_render_saplings()

func _capture_host() -> void:
	if not participants.has(1): return
	var record: Dictionary=game.lan_capture_profile()
	var layout:=_profile_hotbar(1)
	record["slots"]=layout["slots"]
	record["hotbar_amounts"]=layout["amounts"]
	record["backpack_slots"]=layout["bag_rows"]
	crouch_states[1]=_valid_crouch_report(game.player.position,record.get("crouching",false))
	var blocked:Variant=record.get("blocked_placement",null)
	record.erase("blocked_placement")
	record.erase("crouching")
	record.erase("shield_block")
	record["inventory"]=STORE.inventory_rows(inventories[1])
	record["tools"]=profiles["host"].get("tools",[]).duplicate(true)
	record["wolf_armor"]=profiles["host"].get("wolf_armor",[]).duplicate(true)
	record["bed_spawn"]=profiles["host"].get("bed_spawn",[]).duplicate()
	record["display_name"]=str(participant_names.get(1,"Anfitrião"))
	record["preferred_slot"]=1
	if STORE.valid_profile(record): profiles["host"]=record
	positions[1]=game.player.position
	rotations[1]=game.player.rotation.y
	if blocked is Vector3i: _try_trapped_rollback(1,blocked,positions[1],positions[1],0.0)

func save_now() -> bool:
	if performance_logger==null or not performance_logger.enabled:return _perf_save_now()
	var started:=Time.get_ticks_usec()
	var result:=_perf_save_now()
	performance_logger.record_work("lan_save",Time.get_ticks_usec()-started)
	return result

func _perf_save_now() -> bool:
	if not hosting or not loaded_ok: return true
	_capture_host()
	var edits: Array=[]
	for cell: Vector3i in game.changes: edits.append([cell.x,cell.y,cell.z,int(game.changes[cell])])
	var crops: Array=[]
	for cell: Vector3i in game.crop_growth: crops.append([cell.x,cell.y,cell.z,float(game.crop_growth[cell]),int(game.crop_kinds.get(cell,44))])
	var turns: Array=[]
	for cell: Vector3i in orientations: turns.append([cell.x,cell.y,cell.z,int(orientations[cell])])
	var chests:Array=[]
	var chest_layout_rows:Array=[]
	for cell:Vector3i in shared_chests:
		chests.append([cell.x,cell.y,cell.z,STORE.inventory_rows(shared_chests[cell])])
		chest_layout_rows.append([cell.x,cell.y,cell.z,_chest_slots_at(cell)])
	var furnaces: Array=[]
	for cell: Vector3i in shared_furnaces:
		var f:Dictionary=shared_furnaces[cell]
		if not FURNACE_QUEUE.empty(f): furnaces.append([cell.x,cell.y,cell.z]+FURNACE_QUEUE.wire(f))
	var signs:Array=[]
	for cell:Vector3i in shared_signs: signs.append([cell.x,cell.y,cell.z,str(shared_signs[cell])])
	var next_generation:=generation+1
	var data: Dictionary={"format":STORE.FORMAT,"world_id":world_id,"generation":next_generation,"day_clock":fposmod(float(game.day_clock),1600.0),"edits":edits,"crops":crops,"profiles":creative_saved_profiles() if not creative_peers.is_empty() else profiles,"orientations":turns,"chests":chests,"chest_slot_layouts":chest_layout_rows,"furnaces":furnaces,"signs":signs,"drops":_ground_save_rows(),"pvp":pvp,"restricted_miners":restricted_miners.keys()}
	if game.has_method("lan_tree_sapling_rows"): data["sapling_sites"]=game.lan_tree_sapling_rows()
	if game.has_method("grass_tuft_rows"):data["removed_grass_tufts"]=game.grass_tuft_rows()
	if game.has_method("lan_rabbit_family_rows"):data["rabbit_families"]=game.lan_rabbit_family_rows()
	if game.has_method("lan_sapling_rows"):
		var trees:Array=game.lan_sapling_rows()
		data["plantings"]=trees[0]
		data["planted"]=trees[1]
	if game.has_method("lan_water_rows"):
		var water: Array=game.lan_water_rows()
		data["water_sources"]=water[0]
		data["removed_water_sources"]=water[1]
	if terrain_generation!=1: data["terrain_generation"]=terrain_generation
	if terrain_generation in [4,5,6,7,8,9,10,11,12]: data["terrain_seed"]=terrain_seed
	if not STORE.write_atomic(world_path,data,false,terrain_generation,terrain_seed if terrain_generation in [5,6,7,8,9,10,11,12] else 0):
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
		if session_ending: return
		leave_ok=save_now()
		if not leave_ok:
			leave_finished=true
			return
		# Commit before announcing shutdown. Give the reliable notice time to
		# reach every admitted guest before closing the ENet transport.
		session_ending=true
		ready_for_play=false
		if is_instance_valid(discovery): discovery.stop_advertising()
		for id:int in participants:
			if id!=1: _host_ended.rpc_id(id)
		await get_tree().create_timer(.25).timeout
		if multiplayer.multiplayer_peer!=null: multiplayer.multiplayer_peer.close()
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

@rpc("authority","call_remote","reliable")
func _host_ended() -> void:
	if not hosting: _mark_guest_disconnected("O anfitrião encerrou a partida e salvou o mundo.",true)

func _failed() -> void:
	if hosting: return
	_mark_guest_disconnected("Conexão com o anfitrião perdida. O último salvamento confirmado fica no host." if terrain_descriptor_received else "Não foi possível conectar ao anfitrião. Confira o IP e a versão.")

func _mark_guest_disconnected(reason:String,graceful:bool=false) -> void:
	if hosting or disconnection_seen: return
	disconnection_seen=true
	ready_for_play=false
	_set_sleep_count(0,0)
	terrain_descriptor_rejected=true # Ignore any in-flight snapshot/edits.
	status="LAN: "+reason
	craft_pending=false
	bucket_pending=false
	if is_instance_valid(game) and game.has_method("lan_clear_chest_views"): game.lan_clear_chest_views()
	if is_instance_valid(game) and game.has_method("lan_clear_player_contact"):game.lan_clear_player_contact()
	for avatar in avatars.values():
		if is_instance_valid(avatar): avatar.queue_free()
	avatars.clear()
	# Never switch to solo authority, nor reuse this guest world for a join.
	if graceful: get_tree().create_timer(.65).timeout.connect(_disconnect_transport)
	else: call_deferred("_disconnect_transport")
	if is_instance_valid(game) and game.has_method("lan_connection_lost"): game.call_deferred("lan_connection_lost",reason)

func _disconnect_transport() -> void:
	if not disconnection_seen or hosting: return
	if multiplayer.multiplayer_peer!=null: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer=null

func _refresh_capacity() -> void:
	if not is_instance_valid(discovery): return
	var occupied:=participants.size()+pending_peers.size()
	discovery.call("set_available",ready_for_play and occupied<MAX_PLAYERS,mini(MAX_PLAYERS,occupied),MAX_PLAYERS)

func _set_sleep_count(sleeping:int,total:int)->void:
	var state:=Vector2i(sleeping,total)
	if last_sleep_count==state:return
	last_sleep_count=state
	if is_instance_valid(game) and game.has_method("lan_set_sleep_count"):game.lan_set_sleep_count(sleeping,total)

func _refresh_host_sleep_count()->void:
	if not hosting:return
	var count:=0
	for id:int in sleep_votes:
		if participants.has(id):count+=1
	_set_sleep_count(count,participants.size())

func _host_count_status() -> void:
	_refresh_host_sleep_count()
	if not save_failed:
		status="LAN: %d/%d jogadores | PvP %s" % [participants.size(),MAX_PLAYERS,"ligado" if pvp else "desligado"]
	if is_instance_valid(game) and game.has_method("refresh_lan_rules_menu"):game.refresh_lan_rules_menu()

# Permission only exists on the authoritative host, never client writable.
var creative_peers:Dictionary={}
func is_creative(id:int)->bool:
	return hosting and creative_peers.has(id) and participants.has(id)

func creative_saved_profiles()->Dictionary:
	var result:=profiles.duplicate(true)
	for id:int in creative_peers:
		if not participants.has(id):continue
		var identity:String=participants[id]
		var safe:Vector3=game.creative_landing(positions.get(id,game.player.position),id)
		var pose:Array=result[identity]["pose"]
		pose[0]=safe.x;pose[1]=safe.y;pose[2]=safe.z
	return result

func admin_creative_mode(enabled:bool,selector:String="")->String:
	if not hosting or not multiplayer.is_server():return "Somente o anfitrião pode mudar o modo."
	if not ready_for_play or session_ending or save_failed:return "Aguarde o mundo LAN."
	var id:=1 if selector.strip_edges().is_empty() else _admin_tp_peer(selector)
	if id<=0 or not participants.has(id):return "Jogador não identificado. Use /jogadores."
	if enabled==is_creative(id):return ""
	var landing:=Vector3.INF
	if enabled:
		creative_peers[id]=true
	else:
		landing=game.creative_landing(positions.get(id,game.player.position),id)
		creative_peers.erase(id)
		var pose:Array=profiles[participants[id]]["pose"]
		pose[0]=landing.x;pose[1]=landing.y;pose[2]=landing.z
		positions[id]=landing
	_wake_player(id)
	mine_tickets.erase(id)
	_set_chest_viewer(id,Vector3i.ZERO,false)
	if id==1:game.set_creative_mode(enabled,landing)
	else:
		if not enabled:
			var serial:=int(admin_tp_serials.get(id,0))+1
			admin_tp_serials[id]=serial
			_admin_teleport.rpc_id(id,serial,landing)
		_creative_mode_sync.rpc_id(id,enabled)
	return ""

@rpc("authority","call_remote","reliable")
func _creative_mode_sync(enabled:bool)->void:
	if not hosting and ready_for_play:game.set_creative_mode(enabled,game.player.position)

func request_creative_edit(cell:Vector3i,placing:bool,kind:int)->void:
	if not ready_for_play or not game.creative_mode:return
	if hosting:_apply_creative_edit(1,cell,placing,kind)
	else:_creative_edit.rpc_id(1,cell,placing,kind)

@rpc("any_peer","call_remote","reliable")
func _creative_edit(cell:Vector3i,placing:bool,kind:int)->void:
	if multiplayer.is_server():_apply_creative_edit(multiplayer.get_remote_sender_id(),cell,placing,kind)

func _apply_creative_edit(id:int,cell:Vector3i,placing:bool,kind:int)->bool:
	if not is_creative(id) or (not placing and not can_break_blocks(id)) or not _within_reach(id,cell) or not _rate_limit(id):return false
	if not game.changes.has(cell) and game.changes.size()>=MAX_EDITS:return false
	if not game.creative_cell_allowed(cell,placing,kind):return false
	if placing and _occupied(cell,id):return false
	var old:int=game.block_at(cell)
	# Never let a guest target a water cell behind a solid wall. The
	# same bounded line-of-sight check used for water buckets is independent
	# of transient water meshes and keeps host authority.
	if placing and old==7:
		var actor_pos:Vector3=game.player.position if id==1 else positions[id]
		if not game.lan_bucket_reachable(actor_pos+Vector3.UP*1.5,cell):return false
	var next:=kind if placing else 0
	_apply_block(cell,next,0,0,0)
	for peer:int in participants:
		if peer!=1:_commit_block.rpc_id(peer,cell,next,0,0,0)
	return true

func can_break_blocks(id:int)->bool:
	if not hosting:return local_mining_allowed if id==multiplayer.get_unique_id() else false
	return id==1 or (participants.has(id) and not restricted_miners.has(participants[id]))

func set_pvp_enabled(enabled:bool)->bool:
	if not hosting or not ready_for_play or session_ending:return false
	if pvp==enabled:return true
	pvp=enabled
	pvp_epoch+=1
	if is_instance_valid(discovery):discovery.set_pvp(pvp)
	_host_count_status()
	for id:int in participants:
		if id!=1:_send_rules(id)
	# Existing atomic world save on the next process tick, not a new file.
	save_timer=5.0
	if game.has_method("lan_rules_changed"):game.lan_rules_changed(pvp,true)
	return true

func set_mining_allowed(id:int,allowed:bool)->bool:
	if not hosting or not ready_for_play or session_ending or id==1 or not participants.has(id):return false
	var identity:String=participants[id]
	if can_break_blocks(id)==allowed:return true
	if allowed:restricted_miners.erase(identity)
	else:
		restricted_miners[identity]=true
		# Consume the active mining ticket before notifying the guest, so a
		# queued finish cannot destroy a block or wear the tool.
		if mine_tickets.has(id):
			var ticket:Dictionary=mine_tickets[id]
			mine_tickets.erase(id)
			_send_mining_feedback(id,int(ticket["serial"]),"denied")
	_send_rules(id)
	save_timer=5.0
	_host_count_status()
	return true

func _send_rules(id:int)->void:
	if id!=1 and participants.has(id):_rules_sync.rpc_id(id,pvp,pvp_epoch,can_break_blocks(id))

@rpc("authority","call_remote","reliable")
func _rules_sync(enabled:bool,epoch:int,may_mine:bool)->void:
	if hosting or not ready_for_play or terrain_descriptor_rejected or epoch<pvp_epoch:return
	pvp=enabled
	pvp_epoch=epoch
	local_mining_allowed=may_mine
	if game.has_method("lan_rules_changed"):game.lan_rules_changed(enabled,may_mine)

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
	_profile_hotbar(id)
	var pose: Array=record["pose"]
	positions[id]=Vector3(float(pose[0]),float(pose[1]),float(pose[2]))
	rotations[id]=float(pose[3])
	pending_peers.erase(id)
	last_actions.erase(id)
	last_hits.erase(id)
	# All these RPCs are reliable on the same channel. Guests cannot apply a
	# single terrain edit before locking the authoritative generation descriptor.
	_snapshot_begin.rpc_id(id,terrain_generation,world_id,terrain_seed)
	if game.has_method("lan_sapling_rows"):
		var trees:Array=game.lan_sapling_rows()
		_tree_snapshot.rpc_id(id,trees[1],trees[0])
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
	if game.has_method("grass_tuft_rows"):
		var tufts:Array=game.grass_tuft_rows()
		for start in range(0,tufts.size(),256):
			_grass_tuft_snapshot.rpc_id(id,tufts.slice(start,start+256))
	if game.has_method("lan_water_rows"):
		var water: Array=game.lan_water_rows()
		_water_sync.rpc_id(id,water[0],water[1])
	for cell:Vector3i in shared_chests:_chest_sync.rpc_id(id,cell,STORE.inventory_rows(shared_chests[cell]),_chest_slots_at(cell))
	for cell: Vector3i in shared_furnaces:
		_furnace_sync.rpc_id(id,cell,FURNACE_QUEUE.wire(shared_furnaces[cell]))
	for cell:Vector3i in shared_signs: _sign_sync.rpc_id(id,cell,str(shared_signs[cell]))
	_publish_ground_drops(ground_drops.keys(),[],id)
	_snapshot_end.rpc_id(id,pvp,record,float(game.day_clock))
	_send_rules(id)
	for cell: Vector3i in chest_viewers.values():
		for p: Vector3i in _chest_cells(cell): _chest_view_sync.rpc_id(id,p,true)
	_host_count_status()
	_refresh_capacity()

@rpc("authority","call_remote","reliable")
func _reject(reason: String) -> void:
	if not hosting: _mark_guest_disconnected(reason.trim_prefix("LAN: "))

func _peer_left(id: int) -> void:
	if session_ending: return # shutdown snapshot already saved, do not broadcast to exiting peers
	suffocation_elapsed.erase(id)
	lava_elapsed.erase(id)
	sleep_votes.erase(id)
	sleep_round_acks.erase(id)
	bucket_request_seen.erase(id)
	hunger_pose_ms.erase(id)
	regeneration_elapsed.erase(id)
	crouch_states.erase(id)
	shield_stances.erase(id)
	hunger_activity.erase(id)
	eye_offsets.erase(id)
	drown_serials.erase(id)
	drown_pending.erase(id)
	furnace_request_seen.erase(id)
	chest_view_actions.erase(id)
	chest_break_invalidated.erase(id)
	var had_profile:=participants.has(id)
	if had_profile: save_now()
	if is_creative(id):
		var safe:Vector3=game.creative_landing(positions.get(id,game.player.position),id)
		var pose:Array=profiles[participants[id]]["pose"]
		pose[0]=safe.x;pose[1]=safe.y;pose[2]=safe.z
	creative_peers.erase(id)
	pending_peers.erase(id)
	participants.erase(id)
	if hosting: _set_chest_viewer(id,Vector3i.ZERO,false)
	participant_slots.erase(id)
	participant_names.erase(id)
	inventories.erase(id)
	mine_tickets.erase(id)
	mine_latest_serial.erase(id)
	mine_last_feedback.erase(id)
	positions.erase(id)
	previous_positions.erase(id)
	pose_motion.erase(id)
	admin_tp_serials.erase(id)
	contact_forces.erase(id)
	rotations.erase(id)
	last_actions.erase(id)
	last_hits.erase(id)
	bow_last_fire.erase(id)
	for shot_id:int in bow_shots.keys():
		if int(bow_shots[shot_id]["owner"])==id:_finish_bow_shot(shot_id)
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
func _snapshot_begin(value: int,id: String,seed:int=0) -> void:
	if hosting or terrain_descriptor_rejected: return
	if value in [1,2,3,4,5,6,7,8,9,10,11,12] and game.has_method("accepts_world_category") and not game.accepts_world_category(value):
		_mark_guest_disconnected("Esta partida é do Inferno. Entre pelo menu Inferno." if value in [11,12] else "Esta partida é de um mundo normal. Entre pelo menu de mundos.")
		return
	if terrain_descriptor_received or ready_for_play or value not in [1,2,3,4,5,6,7,8,9,10,11,12] or (not SEEDS.valid(seed) if value in [5,6,7,8,9,10,11,12] else seed!=(BIOME_V4.SEED if value==4 else 0)) or not STORE.valid_token(id) or not _prepare_world_generation(value,seed if value in [5,6,7,8,9,10,11,12] else 0):
		terrain_descriptor_rejected=true
		ready_for_play=false
		status="LAN: descrição do terreno inválida ou incompatível."
		return
	terrain_generation=value
	terrain_seed=seed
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
	if hosting or ready_for_play or disconnection_seen: return
	if not terrain_descriptor_received or terrain_descriptor_rejected or terrain_generation not in [1,2,3,4,5,6,7,8,9,10,11,12]:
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
	last_host_activity_ms=Time.get_ticks_msec()
	status="LAN: progresso restaurado | PvP %s" % ("ligado" if pvp else "desligado")

# Authority simulation continues independently of the host's menus/inventory.
# Only already loaded host collision sectors are eligible, keeping global AI
# and terrain work bounded even when all eight players spread out.
func _physics_process(dt: float) -> void:
	if performance_logger==null or not performance_logger.enabled:
		_perf__physics_process(dt)
		return
	var started:=Time.get_ticks_usec()
	_perf__physics_process(dt)
	performance_logger.record_work("lan_mobs",Time.get_ticks_usec()-started)

func _perf__physics_process(dt: float) -> void:
	if not hosting or not ready_for_play or not is_instance_valid(game) or not game.has_method("lan_advance_mobs"): return
	var targets: Dictionary={}
	for id: int in participants:
		if not positions.has(id): continue
		var pos: Vector3=game.player.position if id==1 else positions[id]
		if game.chunks.has(game.sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))): targets[id]=pos
	game.lan_advance_mobs(dt,targets)
	_advance_bow_authority(dt)

func _process(dt: float) -> void:
	if performance_logger==null or not performance_logger.enabled:
		_perf__process(dt)
		return
	var started:=Time.get_ticks_usec()
	_perf__process(dt)
	performance_logger.record_work("lan",Time.get_ticks_usec()-started)

func _perf__process(dt: float) -> void:
	if session_ending or disconnection_seen: return
	if not hosting and ready_for_play and last_host_activity_ms>0 and Time.get_ticks_msec()-last_host_activity_ms>HOST_HEARTBEAT_TIMEOUT_MS:
		_failed()
		return
	if not is_instance_valid(game) or not is_instance_valid(game.player): return
	if hosting:
		_refresh_capacity()
		for id: int in pending_peers.keys():
			if Time.get_ticks_msec()-int(pending_peers[id])>10000:
				pending_peers.erase(id)
				multiplayer.multiplayer_peer.disconnect_peer(id)
	elif not ready_for_play:
		connect_timer+=dt
		if connect_timer>20.0 and status.begins_with("LAN: conectando"):
			_mark_guest_disconnected("Tempo de conexão esgotado. Confira o IP e se todos estão na mesma versão.")
	if not ready_for_play: return
	_advance_avatars(dt)
	if not hosting and game.has_method("lan_advance_mob_visuals"): game.lan_advance_mob_visuals(dt)
	if hosting:
		_advance_sleep_consensus(dt)
		_advance_oxygen(dt)
		_advance_lava(dt)
		_advance_suffocation(dt)
		_advance_hunger(dt)
		_advance_regeneration(dt)
		_advance_leaf_decay(dt)
		_advance_grass(dt)
		if game.has_method("advance_sand_authority"): game.advance_sand_authority(dt)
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
			# Saplings share the host cultivation cadence, never guest ticks.
			_advance_saplings(crop_timer)
			crop_timer=0.0
		if save_timer>=5.0: save_now(); save_timer=0.0
	render_timer+=dt
	if render_timer>=.5:
		render_timer=0.0
		game.lan_render_crops()
		if game.has_method("lan_render_saplings"): game.lan_render_saplings()
	pose_timer+=dt
	if pose_timer<.10: return
	pose_timer=0.0
	if multiplayer.is_server():
		_capture_host()
		if terrain_generation in [9,10] and game.has_method("refresh_distributed_water"):game.refresh_distributed_water()
		if terrain_generation in [11,12] and game.has_method("refresh_inferno_water"):game.refresh_inferno_water()
		_advance_player_contacts()
		for viewer: int in chest_viewers.keys():
			var cell: Vector3i=chest_viewers[viewer]
			if not _chest_reach(viewer,cell) or game.block_at(cell)!=30: _set_chest_viewer(viewer,cell,false)
		for id: int in mine_tickets.keys():
			var ticket: Dictionary=mine_tickets[id]
			if not _within_reach(id,ticket["cell"]) or Time.get_ticks_msec()-int(ticket["start"])>int(ticket["duration"])+5000:
				mine_tickets.erase(id)
				_send_mining_feedback(id,int(ticket["serial"]),"denied")
		var snapshot: Array=[]
		for id: int in positions:
			var slot: int=int(participant_slots.get(id,1))
			var nickname: String=str(participant_names.get(id,""))
			var crouched:=bool(crouch_states.get(id,false))
			if id!=1 and Time.get_ticks_msec()-int(hunger_pose_ms.get(id,0))>750:
				crouched=false
				crouch_states[id]=false
			var held:=_held_item_kind(id)
			var sleeping:Variant=sleep_votes.get(id,null)
			var wolf_mask:=EQUIP.mask(profiles[participants[id]].get("wolf_armor",[]))
			snapshot.append([id,positions[id],rotations.get(id,0.0),slot,nickname,float(profiles[participants[id]].get("oxygen",100.0)),int(drown_serials.get(id,0)),float(profiles[participants[id]].get("hunger",100.0)),crouched,held,sleeping,wolf_mask,contact_forces.get(id,Vector3.ZERO)])
			if id!=1: _update_avatar(id,positions[id],float(rotations.get(id,0.0)),slot,nickname,crouched,held,sleeping,wolf_mask)
		var mob_rows: Array=game.lan_mob_rows() if game.has_method("lan_mob_rows") else [[],[]]
		for id: int in participants:
			if id!=1:
				_render_poses.rpc_id(id,snapshot,float(game.day_clock))
				_mob_snapshot.rpc_id(id,mob_rows[0],mob_rows[1])
	else:
		var report: Dictionary=game.lan_capture_profile()
		report["drown_ack"]=local_drown_serial
		report["admin_tp_ack"]=local_admin_tp_serial
		if game.has_method("lan_set_oxygen"): report["eye_offset"]=_canonical_eye()-game.player.global_position
		_submit_pose.rpc_id(1,report)

# Only the host calculates decay. Air commits also persist through the normal
# world save and snapshot, with sparse natural leaf drops and no tool wear.
@rpc("authority","call_remote","unreliable_ordered")
func _mob_snapshot(gob: Array,animals: Array) -> void:
	if hosting or not ready_for_play or not terrain_descriptor_received or terrain_descriptor_rejected: return
	if animals.size()>14 or gob.size()>9: return
	if game.has_method("lan_sync_mob_rows"): game.lan_sync_mob_rows(gob,animals)

func _advance_leaf_decay(dt: float) -> void:
	if not hosting or save_failed or not game.has_method("lan_next_leaf_decay"):return
	# Each tree has its own cadence, but global work and drop capacity stay bounded.
	for i in range(3):
		if game.changes.size()>=MAX_EDITS or not _can_spawn_ground(2):return
		var cell:Variant=game.lan_next_leaf_decay(dt if i==0 else 0.0)
		if not cell is Vector3i or not STORE.valid_cell(cell.x,cell.y,cell.z) or game.block_at(cell) not in SPECIES.LEAVES:continue
		var materials:Array[int]=game.natural_leaf_loot(cell) if game.has_method("natural_leaf_loot") else STORE.natural_leaf_loot(cell)
		if game.has_method("remember_tree_sapling_sites"):game.remember_tree_sapling_sites(cell)
		_apply_block(cell,0,0,0,0)
		for peer:int in participants:
			if peer!=1:_commit_block.rpc_id(peer,cell,0,0,0,0)
		if not materials.is_empty():_spawn_ground_materials(cell,materials)

func _advance_grass(dt: float) -> void:
	if not hosting or save_failed or not game.has_method("lan_next_grass_change"): return
	var edit: Variant=game.lan_next_grass_change(dt)
	if not edit is Vector4i: return
	var cell:=Vector3i(edit.x,edit.y,edit.z)
	var kind:=int(edit.w)
	if not STORE.valid_cell(cell.x,cell.y,cell.z) or kind not in [1,2] or (not game.changes.has(cell) and game.changes.size()>=MAX_EDITS): return
	if game.solid_at(cell)!=(2 if kind==1 else 1): return
	_apply_block(cell,kind,0,0,0)
	for peer: int in participants:
		if peer!=1: _commit_block.rpc_id(peer,cell,kind,0,0,0)

# Advance exactly the time spent with the head submerged; use the same block
# and variable fluid surface query as Solo. No client oxygen is accepted.
func _advance_oxygen(dt: float) -> void:
	if not hosting or not game.has_method("in_water") or not game.has_method("lan_set_oxygen"): return
	for id: int in participants:
		if is_creative(id):continue
		if not positions.has(id): continue
		var record: Dictionary=profiles[participants[id]]
		var feet: Vector3=game.player.position if id==1 else positions[id]
		var head: Vector3=_canonical_eye() if id==1 else feet+Vector3(eye_offsets.get(id,Vector3(0,1.52,0)))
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
	if elapsed<.025 or elapsed>.8 or distance<.015: return HUNGER_RULES.IDLE
	var speed:=distance/elapsed
	if speed>12.0: return HUNGER_RULES.IDLE
	return HUNGER_RULES.activity(true,speed>6.3)

func _advance_hunger(dt: float) -> void:
	if not hosting or not game.has_method("lan_set_hunger"): return
	var now:=Time.get_ticks_msec()
	for id: int in participants:
		if is_creative(id):continue
		if not positions.has(id): continue
		var record: Dictionary=profiles[participants[id]]
		var rate:=HUNGER_RULES.IDLE
		if id==1: rate=float(game.lan_hunger_activity)
		elif now-int(hunger_pose_ms.get(id,0))<=400: rate=float(hunger_activity.get(id,HUNGER_RULES.IDLE))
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

func _advance_regeneration(dt: float) -> void:
	if not hosting or save_failed or not game.has_method("lan_set_hunger") or not game.has_method("lan_set_health"): return
	var now:=Time.get_ticks_msec()
	for id: int in participants:
		if not positions.has(id): continue
		var record: Dictionary=profiles[participants[id]]
		var hp:=int(game.health) if id==1 else int(record["health"])
		var food:=float(record.get("hunger",100.0))
		var timer:=float(game.regeneration_timer) if id==1 else float(regeneration_elapsed.get(id,-HUNGER_RULES.DAMAGE_DELAY))
		var safe:=float(record.get("oxygen",100.0))>=99.99 and not suffocation_elapsed.has(id) and not lava_elapsed.has(id)
		if id!=1:
			# Never heal a stale reported pose or race a pending host damage event.
			safe=safe and now-int(hunger_pose_ms.get(id,-1000))<=750 and not bool(drown_pending.get(id,false))
			if drown_pending.has(id) and not bool(drown_pending[id]): continue # wait for reliable health update acknowledgment
		var recovery:=HUNGER_RULES.regenerate(timer,dt,hp,food,safe)
		if id==1: game.regeneration_timer=recovery.x
		else: regeneration_elapsed[id]=recovery.x
		if recovery.y<=0: continue
		hp=mini(100,hp+int(recovery.y))
		food=maxf(0.0,food-recovery.z)
		record["health"]=hp
		record["hunger"]=food
		if id==1:
			game.lan_set_health(hp)
			game.lan_set_hunger(food)
		else: _send_survival_event(id,0,false,positions[id],"Regeneração")

func _advance_lava(dt:float)->void:
	if not hosting or save_failed or terrain_generation not in [11,12] or not game.has_method("lava_contact"):return
	var now:=Time.get_ticks_msec()
	for id:int in participants:
		if is_creative(id):continue
		if not positions.has(id):continue
		if id!=1 and (now-int(hunger_pose_ms.get(id,-1000))>750 or bool(drown_pending.get(id,false))):
			lava_elapsed.erase(id)
			continue
		var pos:Vector3=game.player.position if id==1 else positions[id]
		var result:=INFERNO_MOBS.burn_step(float(lava_elapsed.get(id,0.0)),dt,bool(game.call("lava_contact",pos)))
		if result.x>0.0:lava_elapsed[id]=result.x
		else:lava_elapsed.erase(id)
		if int(result.y)>0:_apply_survival_damage(id,int(result.y),"Lava")

func _advance_suffocation(dt: float) -> void:
	if not hosting or not game.has_method("head_embedded_in_solid") or not game.has_method("survival_head_center"): return
	var now:=Time.get_ticks_msec()
	for id: int in participants:
		if is_creative(id):continue
		if not positions.has(id): continue
		# Use the latest accepted feet and validated crouch, not a client-reported
		# head/camera lean. Do not punish an obsolete pose or pending death.
		if id!=1 and (now-int(hunger_pose_ms.get(id,-1000))>750 or bool(drown_pending.get(id,false))):
			suffocation_elapsed.erase(id)
			continue
		var feet: Vector3=game.player.position if id==1 else positions[id]
		var crouched: bool=bool(game.get("lan_crouching")) if id==1 else bool(crouch_states.get(id,false))
		var head: Vector3=game.survival_head_center(feet,crouched)
		var result:=SUFFOCATION.advance(float(suffocation_elapsed.get(id,0.0)),dt,bool(game.head_embedded_in_solid(head)))
		if result.x>0.0: suffocation_elapsed[id]=result.x
		else: suffocation_elapsed.erase(id)
		if int(result.y)>0: _apply_survival_damage(id,int(result.y),"Sufocamento")

func _apply_drowning(id: int,amount: int) -> void:
	_apply_survival_damage(id,amount,"Afogamento")

func _apply_survival_damage(id: int,amount: int,reason: String) -> void:
	if is_creative(id):return
	if amount<=0: return
	regeneration_elapsed[id]=-HUNGER_RULES.DAMAGE_DELAY
	_wake_player(id)
	var record: Dictionary=profiles[participants[id]]
	var hp:=int(game.health) if id==1 else int(record["health"])
	var dead:=hp<=amount
	if dead:
		lava_elapsed.erase(id)
		suffocation_elapsed.erase(id)
		shield_stances.erase(id)
	if id==1:
		game.apply_damage(amount,reason)
		_capture_host()
		return
	var spawn: Vector3=positions[id]
	if dead:
		crouch_states[id]=false
		spawn=_bed_respawn(id)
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
	if dead: fall_death_pending=false
	if game.has_method("lan_survival_event"): game.lan_survival_event(hp,amount,dead,spawn,reason,air,food)
	else: game.lan_set_health(hp)

func pose_valid(pos: Vector3, yaw: float) -> bool:
	return pos.is_finite() and is_finite(yaw) and absf(pos.x)<100000.0 and absf(pos.z)<100000.0 and pos.y>-40.0 and pos.y<80.0

func _valid_crouch_report(pos:Vector3,value:Variant) -> bool:
	return value is bool and value and game.has_method("lan_crouch_pose_valid") and bool(game.lan_crouch_pose_valid(pos))

# The host decides contact forces from its own recent pose table. No
# guest-supplied impulse or collision RPC exists.
static func player_pair_push(a:Vector3,b:Vector3,va:Vector3,vb:Vector3,sa:int,sb:int)->Vector3:
	if not a.is_finite() or not b.is_finite() or absf(a.y-b.y)>1.40:return Vector3.ZERO
	var delta:=b-a
	delta.y=0.0
	var d:=delta.length()
	if d>PLAYER_CONTACT_RANGE:return Vector3.ZERO
	# Exact overlap gets a stable slot-based axis, not random per-frame jitter.
	var direction:=delta/d if d>.001 else (Vector3.RIGHT if sa<sb else Vector3.LEFT)
	var closing:=maxf(0.0,(va-vb).dot(direction))
	var depth:=maxf(0.0,PLAYER_CONTACT_SKIN-d)
	if depth<=0.0 and closing<.25:return Vector3.ZERO
	var magnitude:=clampf(depth*4.5+minf(closing*.12,.5),.20,PLAYER_CONTACT_MAX)
	return direction*magnitude

func _contact_peer_active(id:int,now:int)->bool:
	if not participants.has(id) or not positions.has(id) or sleep_votes.has(id) or bool(drown_pending.get(id,false)):return false
	if id==1:return not game.lan_sleeping and game.sleep_phase==0 and not game.lan_exit_pending
	return now-int(hunger_pose_ms.get(id,0))<=PLAYER_CONTACT_FRESH_MS

func _contact_safe_push(pos:Vector3,push:Vector3,crouched:bool)->Vector3:
	if push.length_squared()<.001:return Vector3.ZERO
	push=push.limit_length(PLAYER_CONTACT_MAX)
	var next:=pos+push*.12
	# Do not keep trying to back somebody through a wall or beyond a crouched
	# ledge. Swept local movement additionally checks actual shape collision.
	if not game.position_is_clear(next):return Vector3.ZERO
	if crouched and not game.has_edge_support(next):return Vector3.ZERO
	return push

func _advance_player_contacts()->void:
	if not hosting or not ready_for_play or not game.has_method("lan_set_player_contact"):return
	var now:=Time.get_ticks_msec()
	var ids:Array[int]=[]
	for id:int in participants:
		if _contact_peer_active(id,now):ids.append(id)
	ids.sort_custom(func(a:int,b:int):return int(participant_slots.get(a,0))<int(participant_slots.get(b,0)))
	var forces:Dictionary={}
	for i in range(ids.size()):
		var a_id:=ids[i]
		var a:Vector3=game.player.position if a_id==1 else positions[a_id]
		var va:Vector3=game.player.velocity if a_id==1 else pose_motion.get(a_id,Vector3.ZERO)
		for j in range(i+1,ids.size()):
			var b_id:=ids[j]
			var b:Vector3=game.player.position if b_id==1 else positions[b_id]
			var vb:Vector3=game.player.velocity if b_id==1 else pose_motion.get(b_id,Vector3.ZERO)
			var push:=player_pair_push(a,b,va,vb,int(participant_slots.get(a_id,1)),int(participant_slots.get(b_id,2)))
			if push==Vector3.ZERO:continue
			if not game.lan_mob_clear_path(a+Vector3.UP*.8,b+Vector3.UP*.8):continue
			forces[a_id]=Vector3(forces.get(a_id,Vector3.ZERO))-push
			forces[b_id]=Vector3(forces.get(b_id,Vector3.ZERO))+push
	contact_forces.clear()
	for id:int in participants:
		var push:Vector3=forces.get(id,Vector3.ZERO)
		if push!=Vector3.ZERO:
			var pos:Vector3=game.player.position if id==1 else positions[id]
			push=_contact_safe_push(pos,push,bool(crouch_states.get(id,false)))
		contact_forces[id]=push
		if id==1:game.lan_set_player_contact(push)
	# Guest force is carried inside its authoritative pose snapshot, using the
	# same survival serial. A separate unreliable_ordered RPC could be
	# superseded by the following larger snapshot packet.

func player_list_text()->String:
	var rows:=PackedStringArray()
	if hosting:
		var peers:Array=participants.keys()
		peers.sort_custom(func(a,b):return int(participant_slots[a])<int(participant_slots[b]))
		for id:int in peers:
			rows.append("%s (#%d · id:%d)" % [_slot_label(int(participant_slots[id]),str(participant_names.get(id,""))),int(participant_slots[id]),id])
	else:
		rows.append(local_label+" (você)")
		for id:int in avatars:
			var avatar:Node=avatars[id]
			rows.append("%s (#%d · id:%d)" % [str(avatar.get_meta("lan_label","Jogador")),int(avatar.get_meta("lan_slot",0)),id])
	return "Jogadores: " + ", ".join(rows)

func _admin_tp_peer(selector:String)->int:
	var query:=selector.strip_edges().to_lower()
	if query.is_empty():return 0
	var matches:Array[int]=[]
	for id:int in participants:
		var slot:=int(participant_slots.get(id,0))
		var name:=str(participant_names.get(id,""))
		var hit:=false
		if query.begins_with("#"):hit=query.substr(1).is_valid_int() and int(query.substr(1))==slot
		elif query.begins_with("id:"):hit=query.substr(3).is_valid_int() and int(query.substr(3))==id
		else:hit=query==name.to_lower() or query==_slot_label(slot,name).to_lower()
		if hit:matches.append(id)
	return matches[0] if matches.size()==1 else (-1 if matches.size()>1 else 0)

# Only a local authoritative host may call this; no any_peer request RPC
# exists that could give a guest an admin teleport.
func admin_teleport_player(selector:String,cell:Vector3i)->String:
	if not hosting or not multiplayer.is_server():return "Apenas o anfitrião pode teleportar outro jogador."
	if not ready_for_play or save_failed or session_ending:return "Aguarde a sessão LAN estar pronta."
	var id:=_admin_tp_peer(selector)
	if id<0:return "Nome duplicado: use /jogadores e escolha #número ou id:número."
	if id==0:return "Jogador não encontrado. Use /jogadores."
	if id==1:return "Para se teleportar use /tp X Y Z."
	if not positions.has(id) or not game.has_method("lan_admin_teleport_point"):return "Jogador não está pronto."
	var point:Vector3=game.lan_admin_teleport_point(cell)
	if not point.is_finite() or bed_spawn_occupied(point,id):return "Destino sem espaço e chão seguro, ou ocupado."
	var identity:String=participants[id]
	var previous:Array=profiles[identity]["pose"].duplicate()
	var prev_pos:Vector3=positions[id]
	var pose:Array=previous.duplicate()
	pose[0]=point.x;pose[1]=point.y;pose[2]=point.z
	profiles[identity]["pose"]=pose
	positions[id]=point
	if not save_now():
		profiles[identity]["pose"]=previous
		positions[id]=prev_pos
		return "Não foi possível salvar; teleporte cancelado."
	_wake_player(id)
	_set_chest_viewer(id,Vector3i.ZERO,false)
	mine_tickets.erase(id)
	previous_positions.erase(id)
	pose_motion.erase(id)
	contact_forces.erase(id)
	crouch_states[id]=false
	shield_stances.erase(id)
	hunger_activity[id]=HUNGER_RULES.IDLE
	hunger_pose_ms[id]=Time.get_ticks_msec()
	suffocation_elapsed.erase(id)
	lava_elapsed.erase(id)
	var serial:=int(admin_tp_serials.get(id,0))+1
	admin_tp_serials[id]=serial
	_admin_teleport.rpc_id(id,serial,point)
	game.hit_text="Teleporte de %s concluído." % _slot_label(int(participant_slots[id]),str(participant_names[id]))
	game.hud_update()
	return ""

@rpc("authority","call_remote","reliable")
func _admin_teleport(serial:int,point:Vector3)->void:
	if hosting or not ready_for_play or serial<=local_admin_tp_serial or not pose_valid(point,0.0):return
	if not game.has_method("lan_admin_apply_teleport"):return
	# Apply the authoritative point before acknowledging. Older reports can
	# never roll host state back, even after the first acknowledged pose.
	game.lan_admin_apply_teleport(point)
	fall_death_pending=false
	local_admin_tp_serial=serial
	pose_timer=.10

func _accept_profile(id: int,record: Dictionary) -> void:
	if not participants.has(id) or not inventories.has(id): return
	var epoch:Variant=record.get("admin_tp_ack",0)
	if not STORE.whole(epoch,0,2000000000) or int(epoch)!=int(admin_tp_serials.get(id,0)):return
	# Inventory and physical hotbar allocations are server-owned. Pose reports
	# can change the selected slot but cannot overwrite quantity allocations.
	var layout:=_profile_hotbar(id)
	var trusted: Dictionary={"pose":record.get("pose",null),"health":record.get("health",null),"slots":layout["slots"],"hotbar_amounts":layout["amounts"],"backpack_slots":layout["bag_rows"],"selected":record.get("selected",null),"inventory":STORE.inventory_rows(inventories[id]),"tools":profiles[participants[id]].get("tools",[]).duplicate(true),"display_name":participant_names.get(id,""),"preferred_slot":participant_slots.get(id,0)}
	if not STORE.valid_profile(trusted): return
	var previous: Dictionary=profiles[participants[id]]
	trusted["bed_spawn"]=previous.get("bed_spawn",[]).duplicate()
	trusted["wolf_armor"]=previous.get("wolf_armor",[]).duplicate(true)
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
	if int(trusted["health"])<int(previous["health"]): regeneration_elapsed[id]=-HUNGER_RULES.DAMAGE_DELAY
	trusted["health"]=mini(int(trusted["health"]),int(previous["health"]))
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
	var shield_report:Variant=record.get("shield_block",false)
	var shield_slot:=_shield_source(id) if shield_report is bool and shield_report and not sleep_votes.has(id) and not bool(drown_pending.get(id,false)) else 0
	if shield_slot>0:shield_stances[id]=shield_slot
	else:shield_stances.erase(id)
	var blocked:Variant=record.get("blocked_placement",null)
	if blocked is Vector3i and not bool(drown_pending.get(id,false)): _try_trapped_rollback(id,blocked,pos,previous_pos,elapsed)

@rpc("any_peer","call_remote","unreliable_ordered")
func _submit_pose(record: Dictionary) -> void:
	if multiplayer.is_server() and not session_ending: _accept_profile(multiplayer.get_remote_sender_id(),record)

@rpc("authority","call_remote","unreliable_ordered")
func _render_poses(snapshot: Array,day: float) -> void:
	if not ready_for_play: return
	last_host_activity_ms=Time.get_ticks_msec()
	if not (game.sleep_dawn_committed and day>=game.DAY_SECONDS):
		game.day_clock=fposmod(day,1600.0)
	# The actual game interpolates exposure on its local physics clock.
	# Do not snap its daylight at each 10 Hz network snapshot.
	if not game.has_method("advance_cave_light"): game.apply_daylight()
	var active: Dictionary={}
	var eligible:Dictionary={}
	var asleep:Dictionary={}
	for row in snapshot:
		if not row is Array or row.size()!=13 or not STORE.whole(row[11],0,255) or not EQUIP.mask_valid(int(row[11])) or not row[12] is Vector3 or not row[12].is_finite() or absf(row[12].y)>.001 or row[12].length()>PLAYER_CONTACT_MAX+.01 or not row[8] is bool or not STORE.whole(row[9],0,STORE.MAX_ITEM_KIND) or (int(row[9])!=0 and int(row[9]) not in STORE.ITEMS) or not STORE.whole(row[3],1,MAX_PLAYERS): continue
		if row[10]!=null and (not row[10] is Vector3i or not STORE.valid_cell(row[10].x,row[10].y,row[10].z)): continue
		var id:=int(row[0])
		if id>0 and row[1] is Vector3:
			eligible[id]=true
			if row[10]!=null:asleep[id]=true
		if id==multiplayer.get_unique_id():
			local_slot=int(row[3])
			local_label=_slot_label(local_slot,str(row[4]))
			if int(row[6])==local_drown_serial:
				if game.has_method("lan_set_player_contact"):game.lan_set_player_contact(row[12])
				if game.has_method("lan_set_oxygen") and STORE.valid_number(row[5]): game.lan_set_oxygen(float(row[5]))
				if game.has_method("lan_set_hunger") and STORE.valid_number(row[7]): game.lan_set_hunger(float(row[7]))
			continue
		if row[1] is Vector3:
			active[id]=true
			_update_avatar(id,row[1],float(row[2]),int(row[3]),str(row[4]),bool(row[8]),int(row[9]),row[10],int(row[11]))
	for id: int in avatars.keys():
		if not active.has(id): _remove_avatar(id)
	if eligible.has(multiplayer.get_unique_id()) and eligible.size()<=MAX_PLAYERS:
		_set_sleep_count(asleep.size() if game.day_clock>=game.DAY_SECONDS else 0,eligible.size())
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

func _avatar_mesh(slot: int,wolf_mask:int=0,arm_separate:bool=false) -> ArrayMesh:
	var color_index:=clampi(slot-1,0,MAX_PLAYERS-1)
	var key:=color_index+wolf_mask*MAX_PLAYERS+(256*MAX_PLAYERS if arm_separate else 0)
	if avatar_meshes.has(key): return avatar_meshes[key]
	if avatar_meshes.size()>=64:avatar_meshes.clear()
	var shirt: Color=SLOT_COLORS[color_index]
	var skin:=Color("#d7ab7f")
	var hair:=Color("#49342c")
	var trousers:=Color("#37404b")
	var boots:=Color("#242326")
	var eyes:=Color("#27252a")
	var fur:=Color("#82766b")
	var cuffs:=Color("#d0c4b5")
	var steel:=Color("#aab8c0")
	var steel_edge:=Color("#53636e")
	var steel_highlight:=Color("#e3e8e8")
	if wolf_mask&2:shirt=fur
	if wolf_mask&4:trousers=fur.darkened(.15)
	if wolf_mask&8:boots=fur.darkened(.35)
	if wolf_mask&32:shirt=steel
	if wolf_mask&64:trousers=steel.darkened(.17)
	if wolf_mask&128:boots=steel_edge
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The player faces -Z, as does the camera. Limbs have a visible gap.
	for side in [-1.0,1.0]:
		_avatar_beveled(surface,Vector3(side*.118,.105,-.05),Vector3(.215,.21,.335),boots,.027)
		_avatar_beveled(surface,Vector3(side*.118,.385,0),Vector3(.19,.48,.25),trousers,.04)
		if not arm_separate or side<0.0:
			_avatar_beveled(surface,Vector3(side*.292,1.085,0),Vector3(.19,.25,.23),shirt,.04)
			_avatar_beveled(surface,Vector3(side*.287,.87,0),Vector3(.155,.23,.19),shirt.darkened(.10),.029)
			_avatar_beveled(surface,Vector3(side*.283,.70,-.012),Vector3(.145,.15,.18),skin,.032)
			if wolf_mask&2:_avatar_box(surface,Vector3(side*.287,.79,0),Vector3(.17,.075,.21),cuffs)
			if wolf_mask&32:_avatar_box(surface,Vector3(side*.30,1.13,0),Vector3(.23,.15,.27),steel_edge)
		if wolf_mask&8:_avatar_box(surface,Vector3(side*.118,.18,0),Vector3(.23,.07,.28),cuffs)
		if wolf_mask&64:_avatar_box(surface,Vector3(side*.118,.37,-.13),Vector3(.18,.14,.055),steel_highlight)
		if wolf_mask&128:_avatar_box(surface,Vector3(side*.118,.095,-.172),Vector3(.21,.12,.10),steel)
	_avatar_beveled(surface,Vector3(0,.94,0),Vector3(.48,.62,.29),shirt,.065)
	_avatar_box(surface,Vector3(0,.65,0),Vector3(.43,.06,.27),SLOT_COLORS[color_index].darkened(.30))
	if wolf_mask&2:_avatar_box(surface,Vector3(0,1.20,-.02),Vector3(.36,.09,.33),cuffs)
	if wolf_mask&32:
		_avatar_beveled(surface,Vector3(0,1.01,-.15),Vector3(.43,.32,.085),steel_highlight,.02)
		_avatar_box(surface,Vector3(0,.79,-.16),Vector3(.37,.06,.06),steel_edge)
	_avatar_beveled(surface,Vector3(0,1.27,0),Vector3(.17,.13,.17),skin,.029)
	_avatar_beveled(surface,Vector3(0,1.50,0),Vector3(.39,.41,.34),skin,.065)
	_avatar_beveled(surface,Vector3(0,1.68,.01),Vector3(.40,.14,.35),hair,.039)
	_avatar_beveled(surface,Vector3(0,1.57,.151),Vector3(.39,.21,.08),hair,.022)
	if wolf_mask&1:
		_avatar_beveled(surface,Vector3(0,1.73,0),Vector3(.45,.18,.40),fur,.05)
		_avatar_box(surface,Vector3(0,1.65,0),Vector3(.46,.075,.41),cuffs)
	if wolf_mask&16:
		_avatar_beveled(surface,Vector3(0,1.73,0),Vector3(.46,.18,.41),steel,.035)
		_avatar_box(surface,Vector3(0,1.65,-.026),Vector3(.47,.075,.43),steel_edge)
		for side in [-1.0,1.0]:_avatar_box(surface,Vector3(side*.202,1.52,.018),Vector3(.055,.20,.31),steel)
	for side in [-1.0,1.0]:
		_avatar_box(surface,Vector3(side*.093,1.54,-.171),Vector3(.075,.042,.012),Color("#f2eee3"))
		_avatar_box(surface,Vector3(side*.093,1.54,-.179),Vector3(.035,.036,.009),eyes)
		_avatar_box(surface,Vector3(side*.093,1.592,-.166),Vector3(.068,.017,.012),hair)
	_avatar_beveled(surface,Vector3(0,1.48,-.181),Vector3(.057,.08,.065),skin.darkened(.06),.015)
	_avatar_box(surface,Vector3(0,1.41,-.161),Vector3(.087,.018,.012),Color("#805546"))
	var model:=surface.commit()
	avatar_meshes[key]=model
	return model

# Host-authoritative inventory, not client-reported item or stack.
func _held_item_kind(id:int) -> int:
	if not participants.has(id): return 0
	var record:Dictionary=profiles.get(participants[id],{})
	var slots:Array=record.get("slots",[])
	var selected:int=int(record.get("selected",0))
	if selected<1 or selected>slots.size(): return 0
	var kind:int=int(slots[selected-1])
	return kind if kind in STORE.ITEMS and int(inventories.get(id,{}).get(kind,0))>0 else 0

# Two visual-only arm hinges reuse the player's own faceted shirt, skin,
# wolf/steel shoulder detail. The existing collision body never changes.
func _avatar_food_arm(visual:MeshInstance3D,slot:int,mask:int)->Node3D:
	var shirt:Color=SLOT_COLORS[clampi(slot-1,0,MAX_PLAYERS-1)]
	if mask&2:shirt=Color("#82766b")
	if mask&32:shirt=Color("#aab8c0")
	var upper:=MeshInstance3D.new()
	upper.name="EatingArm"
	var surf:=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	_avatar_beveled(surf,Vector3(0,-.125,0),Vector3(.19,.25,.23),shirt,.04)
	if mask&32:_avatar_box(surf,Vector3(.008,-.08,0),Vector3(.23,.15,.27),Color("#53636e"))
	upper.mesh=surf.commit()
	upper.material_override=visual.material_override
	visual.add_child(upper)
	upper.position=Vector3(.292,1.21,0)
	var lower:=MeshInstance3D.new()
	lower.name="Forearm"
	surf=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	_avatar_beveled(surf,Vector3(-.005,-.09,0),Vector3(.155,.23,.19),shirt.darkened(.10),.029)
	_avatar_beveled(surf,Vector3(-.009,-.26,-.012),Vector3(.145,.15,.18),Color("#d7ab7f"),.032)
	if mask&2:_avatar_box(surf,Vector3(-.005,-.17,0),Vector3(.17,.075,.21),Color("#d0c4b5"))
	lower.mesh=surf.commit()
	lower.material_override=visual.material_override
	upper.add_child(lower)
	lower.position=Vector3(0,-.25,0)
	return upper

func _begin_avatar_food(id:int,kind:int)->void:
	if not avatars.has(id):return
	var avatar:StaticBody3D=avatars[id]
	if bool(avatar.get_meta("contact_sleeping",false)) or int(avatar.get_meta("sleep_visual_state",0))!=0:return
	var visual:MeshInstance3D=avatar.get_node("PlayerVisual")
	var arm:=visual.get_node_or_null("EatingArm")
	if is_instance_valid(arm):
		visual.remove_child(arm)
		arm.queue_free()
	var slot:=int(avatar.get_meta("lan_slot",1))
	var mask:=int(avatar.get_meta("wolf_mask",0))
	visual.mesh=_avatar_mesh(slot,mask,true)
	_avatar_food_arm(visual,slot,mask)
	avatar.set_meta("food_kind",kind)
	avatar.set_meta("food_elapsed",0.0)
	avatar.set_meta("food_beats",0)
	var item:MeshInstance3D=visual.get_node_or_null("HeldItem")
	if is_instance_valid(item):game.configure_held_visual(item,kind,true)

func _end_avatar_food(avatar:StaticBody3D)->void:
	if not avatar.has_meta("food_kind"):return
	avatar.remove_meta("food_kind")
	avatar.remove_meta("food_elapsed")
	avatar.remove_meta("food_beats")
	var visual:MeshInstance3D=avatar.get_node("PlayerVisual")
	var arm:=visual.get_node_or_null("EatingArm")
	if is_instance_valid(arm):
		visual.remove_child(arm)
		arm.queue_free()
	visual.mesh=_avatar_mesh(int(avatar.get_meta("lan_slot",1)),int(avatar.get_meta("wolf_mask",0)))
	var item:MeshInstance3D=visual.get_node_or_null("HeldItem")
	if is_instance_valid(item):game.configure_held_visual(item,int(item.get_meta("held_kind",0)),true)

func _advance_avatar_food(avatar:StaticBody3D,dt:float)->void:
	if not avatar.has_meta("food_kind"):return
	var elapsed:=float(avatar.get_meta("food_elapsed",0.0))+maxf(dt,0.0)
	if bool(avatar.get_meta("contact_sleeping",false)) or int(avatar.get_meta("sleep_visual_state",0))!=0:
		_end_avatar_food(avatar)
		return
	avatar.set_meta("food_elapsed",elapsed)
	var beats:=int(avatar.get_meta("food_beats",0))
	var moments:Array=[.23,.67,1.11]
	while beats<moments.size() and elapsed>=moments[beats]:
		beats+=1
		if game.has_method("notify_food_chew"):game.notify_food_chew(avatar.global_position+Vector3.UP*1.41)
	avatar.set_meta("food_beats",beats)
	if elapsed>=1.32:
		_end_avatar_food(avatar)
		return
	var bite:float=game.food_bite_weight(elapsed)
	var visual:MeshInstance3D=avatar.get_node("PlayerVisual")
	var arm:Node3D=visual.get_node_or_null("EatingArm")
	if not is_instance_valid(arm):return
	var lower:Node3D=arm.get_node("Forearm")
	arm.rotation=Vector3(1.18*bite,0,-.75*bite)
	lower.rotation=Vector3(2.02*bite,0,-.30*bite)
	var item:MeshInstance3D=visual.get_node_or_null("HeldItem")
	if is_instance_valid(item) and item.mesh!=null:
		var wrist:=arm.transform*lower.transform*Vector3(-.009,-.26,-.085)
		item.rotation=Vector3(-.3*bite,.35,.16)
		item.position=wrist-item.basis*item.mesh.get_aabb().get_center()
		item.show()

func _show_food_eaten(peer:int,kind:int)->void:
	if kind not in [8,45,61,62,74]:return
	if peer==multiplayer.get_unique_id():
		if game.has_method("begin_food_eating"):game.begin_food_eating(kind)
	elif is_instance_valid(game) and game.has_method("food_bite_weight"):_begin_avatar_food(peer,kind)

@rpc("authority","call_remote","reliable")
func _food_eaten(peer:int,kind:int)->void:
	if ready_for_play:_show_food_eaten(peer,kind)

func _canonical_eye()->Vector3:
	return game.canonical_eye_position() if game.has_method("canonical_eye_position") else game.camera.global_position

func _update_avatar(id: int,pos: Vector3,yaw: float,slot: int,nickname: String,crouching: bool=false,held:int=0,sleeping:Variant=null,wolf_mask:int=0) -> void:
	if id==multiplayer.get_unique_id():return
	var avatar:StaticBody3D
	var snapped:=false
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
		mesh.mesh=_avatar_mesh(slot,wolf_mask)
		avatar.set_meta("wolf_mask",wolf_mask)
		var material:=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.roughness=.9
		mesh.material_override=material
		avatar.add_child(mesh)
		if is_instance_valid(game) and game.has_method("configure_held_visual"):
			var item:=MeshInstance3D.new()
			item.name="HeldItem"
			item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			item.hide()
			mesh.add_child(item)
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
		var label:=_slot_label(slot,nickname)
		if str(avatar.get_meta("lan_label",""))!=label:
			avatar.set_meta("lan_label",label)
			avatar.get_node("PlayerLabel").text=label
		if avatar.global_position.distance_to(pos)>AVATAR_SNAP_DISTANCE:
			_end_avatar_food(avatar)
			snapped=true
			avatar.global_position=pos
			avatar.rotation.y=yaw
			avatar.set_meta("contact_suppress_until",Time.get_ticks_msec()+160)
	avatar.set_meta("contact_last_update",Time.get_ticks_msec())
	avatar.set_meta("contact_sleeping",sleeping!=null)
	avatar.collision_layer=2|(PLAYER_BODY_LAYER if sleeping==null and Time.get_ticks_msec()>=int(avatar.get_meta("contact_suppress_until",0)) else 0)
	if int(avatar.get_meta("wolf_mask",-1))!=wolf_mask:
		_end_avatar_food(avatar)
		avatar.get_node("PlayerVisual").mesh=_avatar_mesh(slot,wolf_mask)
		avatar.set_meta("wolf_mask",wolf_mask)
	var item:MeshInstance3D=avatar.get_node_or_null("PlayerVisual/HeldItem")
	if avatar.has_meta("food_kind"):
		var eating:=int(avatar.get_meta("food_kind"))
		if sleeping!=null or (held!=eating and held!=0 and not (eating==74 and held==73)):_end_avatar_food(avatar)
	if is_instance_valid(item) and is_instance_valid(game) and int(item.get_meta("held_kind",-1))!=held:
		if not avatar.has_meta("food_kind"):game.configure_held_visual(item,held,true)
		item.set_meta("held_kind",held)
	avatar.set_meta("pose_start",avatar.global_position)
	avatar.set_meta("pose_yaw_start",avatar.rotation.y)
	avatar.set_meta("pose_target",pos)
	avatar.set_meta("pose_yaw_target",yaw)
	avatar.set_meta("pose_elapsed",0.0)
	avatar.set_meta("crouch_target",AVATAR_CROUCH_SCALE if crouching else 1.0)
	var visual: MeshInstance3D=avatar.get_node("PlayerVisual")
	var tag: Label3D=avatar.get_node("PlayerLabel")
	var sleep_state:=int(avatar.get_meta("sleep_visual_state",0))
	# An authoritative respawn/teleport is not an ordinary rise from bed.
	# Restore the visual at the new body instead of flying across the map.
	if snapped and sleeping==null and sleep_state!=0:
		sleep_state=0
		avatar.set_meta("sleep_visual_state",0)
		visual.top_level=false
		visual.transform=Transform3D(Basis.IDENTITY.scaled(Vector3(1,float(avatar.get_meta("crouch_target",1.0)),1)),Vector3.ZERO)
	if sleeping is Vector3i and orientations.has(sleeping):
		if is_instance_valid(item):item.hide()
		var target:=SLEEP_POSE.body(sleeping,int(orientations[sleeping]))
		# Network snapshots repeat at 10 Hz; start the animation only on
		# state/target change, never reset its clock on repeated reports.
		if sleep_state not in [1,2] or avatar.get_meta("sleep_visual_goal",Transform3D.IDENTITY)!=target:
			var from:=visual.global_transform
			visual.top_level=true
			visual.global_transform=from
			tag.top_level=true
			tag.global_position=from*Vector3(0,1.75,0)+Vector3.UP*.33
			avatar.set_meta("sleep_visual_from",from)
			avatar.set_meta("sleep_visual_goal",target)
			avatar.set_meta("sleep_visual_elapsed",0.0)
			avatar.set_meta("sleep_visual_state",1)
	elif sleep_state in [1,2]:
		if is_instance_valid(item):item.hide()
		avatar.set_meta("sleep_visual_from",visual.global_transform)
		avatar.set_meta("sleep_visual_elapsed",0.0)
		avatar.set_meta("sleep_visual_state",3)
	elif sleep_state==3:
		if is_instance_valid(item):item.hide()
	else:
		if is_instance_valid(item):item.visible=(held!=0 or avatar.has_meta("food_kind")) and item.mesh!=null
		visual.top_level=false
		visual.position=Vector3.ZERO
		visual.rotation=Vector3.ZERO
		tag.top_level=false
		# Preserve the interpolated crouch label in the awake pose.
		tag.position=Vector3(0,2.08-(1.0-visual.scale.y)*1.75,0)

# Only sleepers/risers use an extra per-frame transform. The collision body
# and ordinary standing avatars retain their exact existing interpolation.
func _advance_sleep_avatar(avatar:StaticBody3D,mesh:MeshInstance3D,dt:float)->bool:
	var state:=int(avatar.get_meta("sleep_visual_state",0))
	if state==0:return false
	if state==2:return true
	var duration:=SLEEP_POSE.LIE_SECONDS if state==1 else SLEEP_POSE.WAKE_SECONDS
	var elapsed:=minf(duration,float(avatar.get_meta("sleep_visual_elapsed",0.0))+maxf(0.0,dt))
	avatar.set_meta("sleep_visual_elapsed",elapsed)
	var from:Transform3D=avatar.get_meta("sleep_visual_from")
	var target:Transform3D=avatar.get_meta("sleep_visual_goal") if state==1 else avatar.global_transform*Transform3D(Basis.IDENTITY.scaled(Vector3(1,float(avatar.get_meta("crouch_target",1.0)),1)),Vector3.ZERO)
	mesh.global_transform=from.interpolate_with(target,smoothstep(0.0,duration,elapsed))
	var tag:Label3D=avatar.get_node_or_null("PlayerLabel")
	if is_instance_valid(tag):tag.global_position=mesh.global_transform*Vector3(0,1.75,0)+Vector3.UP*.33
	if elapsed>=duration:
		if state==1:
			avatar.set_meta("sleep_visual_state",2)
		else:
			mesh.top_level=false
			mesh.transform=Transform3D(Basis.IDENTITY.scaled(Vector3(1,float(avatar.get_meta("crouch_target",1.0)),1)),Vector3.ZERO)
			if is_instance_valid(tag):
				tag.top_level=false
				tag.position=Vector3(0,2.08-(1.0-mesh.scale.y)*1.75,0)
			var item:MeshInstance3D=mesh.get_node_or_null("HeldItem")
			if is_instance_valid(item):item.visible=int(item.get_meta("held_kind",0))!=0 and item.mesh!=null
			avatar.set_meta("sleep_visual_state",0)
	return true

func _advance_avatars(dt: float) -> void:
	for avatar: StaticBody3D in avatars.values():
		if not is_instance_valid(avatar) or not avatar.has_meta("pose_target"): continue
		var now:=Time.get_ticks_msec()
		var physical:=not bool(avatar.get_meta("contact_sleeping",false)) and now-int(avatar.get_meta("contact_last_update",0))<=PLAYER_CONTACT_FRESH_MS and now>=int(avatar.get_meta("contact_suppress_until",0))
		avatar.collision_layer=2|(PLAYER_BODY_LAYER if physical else 0)
		var elapsed:=minf(AVATAR_SMOOTH_SECONDS,float(avatar.get_meta("pose_elapsed"))+maxf(dt,0.0))
		var weight:=elapsed/AVATAR_SMOOTH_SECONDS
		avatar.global_position=Vector3(avatar.get_meta("pose_start")).lerp(Vector3(avatar.get_meta("pose_target")),weight)
		avatar.rotation.y=lerp_angle(float(avatar.get_meta("pose_yaw_start")),float(avatar.get_meta("pose_yaw_target")),weight)
		avatar.set_meta("pose_elapsed",elapsed)
		# Compress the visual only, matching the existing .17 m camera
		# drop. Feet stay anchored, the full-height collision is untouched.
		var mesh:MeshInstance3D=avatar.get_node_or_null("PlayerVisual")
		_advance_avatar_food(avatar,dt)
		if is_instance_valid(mesh) and _advance_sleep_avatar(avatar,mesh,dt):continue
		if is_instance_valid(mesh) and not mesh.top_level:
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
	if save_failed or session_ending: return false
	var now:=Time.get_ticks_msec()
	if now-int(last_actions.get(id,-1000))<80: return false
	last_actions[id]=now
	return true

func _profile_hotbar(id:int,spill:bool=true)->Dictionary:
	var record:Dictionary=profiles[participants[id]]
	var source_rows:Array=record.get("backpack_slots",[])
	var previous:=STORE.physical_layout(inventories[id],record.get("slots",[]),record.get("hotbar_amounts",[]),source_rows,false)
	var layout:=STORE.physical_layout(inventories[id],record.get("slots",[]),record.get("hotbar_amounts",[]),source_rows,spill)
	if previous["slots"]!=layout["slots"]:
		var tools:=STORE.tools_from_rows(record.get("tools",[]))
		var reordered:=STORE.physical_spill_tool_order(tools,previous,layout,source_rows.is_empty() or STORE.BAG.occupied(source_rows)==0)
		if not tools.is_empty() and reordered.is_empty():layout=previous
		else:record["tools"]=STORE.tool_rows(reordered)
	record["slots"]=layout["slots"]
	record["hotbar_amounts"]=layout["amounts"]
	record["backpack_slots"]=layout["bag_rows"]
	return layout

func _inventory_room(id:int,kind:int)->int:
	var layout:=_profile_hotbar(id)
	return STORE.inventory_room(inventories[id],kind,layout["slots"],layout["amounts"],layout["bag_rows"])

func request_hotbar_move(source:int,target:int,kind:int,amount:int,bag_offset:int=0,bag_source:int=-1,bag_target:int=-1)->bool:
	if not ready_for_play or hotbar_pending:return false
	hotbar_serial+=1
	hotbar_pending=true
	if hosting:
		return _apply_hotbar_move(1,source,target,kind,amount,hotbar_serial,bag_offset,bag_source,bag_target)
	_hotbar_move_request.rpc_id(1,source,target,kind,amount,hotbar_serial,bag_offset,bag_source,bag_target)
	return true

@rpc("any_peer","call_remote","reliable")
func _hotbar_move_request(source:int,target:int,kind:int,amount:int,serial:int,bag_offset:int,bag_source:int=-1,bag_target:int=-1)->void:
	if multiplayer.is_server():_apply_hotbar_move(multiplayer.get_remote_sender_id(),source,target,kind,amount,serial,bag_offset,bag_source,bag_target)

func _apply_hotbar_move(id:int,source:int,target:int,kind:int,amount:int,serial:int,bag_offset:int=0,bag_source:int=-1,bag_target:int=-1)->bool:
	if not participants.has(id) or not inventories.has(id):return false
	var old:=_profile_hotbar(id)
	var proposed:=STORE.physical_bag_move(inventories[id],old["slots"],old["amounts"],old["bag_rows"],source,target,kind,amount,bag_source,bag_target) if not session_ending and not save_failed else {}
	var ok:=not proposed.is_empty()
	if ok:
		var record:Dictionary=profiles[participants[id]]
		var tools:=STORE.tools_from_rows(record.get("tools",[]))
		var ordered:=STORE.physical_tool_order(tools,old["slots"],old["bag_rows"],proposed,source,target,kind,bag_offset,bag_source,bag_target)
		if not tools.is_empty() and ordered.is_empty():ok=false
		else:
			record["slots"]=proposed["slots"]
			record["hotbar_amounts"]=proposed["amounts"]
			record["backpack_slots"]=proposed["bag_rows"]
			record["tools"]=STORE.tool_rows(ordered)
			shield_stances.erase(id) # A new physical allocation needs a fresh stance.
	_send_stock(id)
	if ok:_send_tools(id)
	if id==1:_hotbar_move_response(serial,ok)
	else:_hotbar_move_response.rpc_id(id,serial,ok)
	return ok

@rpc("authority","call_remote","reliable")
func _hotbar_move_response(serial:int,ok:bool)->void:
	if serial!=hotbar_serial:return
	hotbar_pending=false
	if not ok:game.hit_text="Anfitrião: não há espaço para mover a pilha."

func _stock_add(id:int,kind:int,delta:int,legacy_refund:bool=false,pickup:bool=false,source_slot:int=0,bag_source:int=-1,bag_target:int=-1)->bool:
	if not inventories.has(id) or kind not in ITEMS or kind in STORE.TOOL_IDS: return false
	var inventory: Dictionary=inventories[id]
	var next:=int(inventory.get(kind,0))+delta
	if next<0 or next>STORE.MAX_STOCK: return false
	var layout:=_profile_hotbar(id)
	if delta>0 and not legacy_refund and delta>STORE.inventory_room(inventory,kind,layout["slots"],layout["amounts"],layout["bag_rows"]):return false
	if bag_source>=0:
		if source_slot>0 or delta>=0:return false
		var rows:=STORE.BAG.remove_exact(layout["bag_rows"],bag_source,kind,-delta)
		if rows.is_empty():return false
		layout["bag_rows"]=rows
	if bag_target>=0:
		if delta<=0:return false
		var rows:=STORE.BAG.place_exact(layout["bag_rows"],bag_target,kind,delta)
		if rows.is_empty():return false
		layout["bag_rows"]=rows
	if source_slot>0:
		if source_slot>6 or delta>=0 or int(layout["slots"][source_slot-1])!=kind or int(layout["amounts"][source_slot-1])<-delta:return false
		layout["amounts"][source_slot-1]=int(layout["amounts"][source_slot-1])+delta
		if int(layout["amounts"][source_slot-1])==0:layout["slots"][source_slot-1]=0
	if next==0: inventory.erase(kind)
	else: inventory[kind]=next
	inventories[id]=inventory
	var next_hot:=STORE.hotbar_pickup(inventory,layout["slots"],layout["amounts"],kind,delta) if pickup and delta>0 else layout
	var new_layout:=STORE.physical_layout(inventory,next_hot["slots"],next_hot["amounts"],layout["bag_rows"])
	var record:Dictionary=profiles[participants[id]]
	record["slots"]=new_layout["slots"]
	record["hotbar_amounts"]=new_layout["amounts"]
	record["backpack_slots"]=new_layout["bag_rows"]
	record["inventory"]=STORE.inventory_rows(inventory)
	return true

func _selected_source(id:int,kind:int)->int:
	var profile:Dictionary=profiles[participants[id]]
	var layout:=_profile_hotbar(id)
	var selected_slot:=int(game.selected) if id==1 else int(profile.get("selected",1))
	return selected_slot if selected_slot>=1 and selected_slot<=6 and int(layout["slots"][selected_slot-1])==kind and int(layout["amounts"][selected_slot-1])>0 else 0

func _send_stock(id: int) -> void:
	var rows:=STORE.inventory_rows(inventories[id])
	var layout:=_profile_hotbar(id)
	if id==1: _inventory_sync(rows,layout["slots"],layout["amounts"],layout["bag_rows"])
	else: _inventory_sync.rpc_id(id,rows,layout["slots"],layout["amounts"],layout["bag_rows"])

@rpc("authority","call_remote","reliable")
func _inventory_sync(rows:Array,slots:Array=[],amounts:Array=[],bag_rows:Array=[])->void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	if game.has_method("inventory_cell_rows"):game.lan_apply_inventory(rows,slots,amounts,bag_rows)
	else:game.lan_apply_inventory(rows,slots,amounts)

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
	return kind not in SPECIES.LEAVES+[47] and (not hard_rock(kind) or tool in [17,18,72]) # leaves without shears and shattered glass give no block

static func mining_duration(kind: int,tool: int) -> float:
	var base:=.5
	if kind in [3,40,41]: base=1.7
	elif kind in SPECIES.WOODS+SPECIES.PLANKS+[15]: base=1.0
	elif kind in SPECIES.LEAVES: base=.2
	if hard_rock(kind):
		if tool in [17,18,72]: return base*(.45 if tool==17 else (.24 if tool==18 else .16))
		return 5.1
	if kind in SPECIES.WOODS+SPECIES.PLANKS+[15] and tool in [19,20]: return base*(.42 if tool==19 else .24)
	if kind in SPECIES.WOODS: return 3.0 # trunk: hands/wrong tools take three times longer; timber still drops
	if kind in [1,2,75] and tool in [21,22]: return base*(.56 if tool==21 else .32) # 0.28s/0.16s: more control on dirt/grass only
	return base

func mining_feedback_for(serial:int) -> Dictionary:
	if serial<=0 or int(mining_local_feedback.get("serial",0))!=serial:return {}
	return mining_local_feedback.duplicate()

func _send_mining_feedback(id:int,serial:int,status:String,remaining:int=0) -> void:
	if not participants.has(id) or serial!=int(mine_latest_serial.get(id,0)):return
	mine_last_feedback[id]={"serial":serial,"status":status,"remaining":remaining}
	if id==1:_mining_feedback(serial,status,remaining)
	else:_mining_feedback.rpc_id(id,serial,status,remaining)

@rpc("authority","call_remote","reliable")
func _mining_feedback(serial:int,status:String,remaining:int) -> void:
	if serial!=mining_request_serial or status not in ["begun","early","done","changed","denied","cancelled","chest_no_space"]:return
	if str(mining_local_feedback.get("status","")) in ["cancelling","cancelled"] and status in ["begun","early"]:return
	mining_local_feedback={"serial":serial,"status":status,"ready_at":Time.get_ticks_msec()+clampi(remaining,0,6000)}

func request_mining_begin(cell: Vector3i,kind: int) -> int:
	if not ready_for_play or kind in [16,23,55] or (not hosting and not local_mining_allowed):return 0
	mining_request_serial+=1
	var serial:=mining_request_serial
	mining_local_feedback={"serial":serial,"status":"pending","ready_at":0}
	var tool:=kind if kind in STORE.MINING_TOOL_IDS else 0
	if hosting:_mining_begin(1,cell,tool,serial)
	else:_mine_begin_request.rpc_id(1,cell,tool,serial)
	return serial

@rpc("any_peer","call_remote","reliable")
func _mine_begin_request(cell: Vector3i,tool: int,serial:int) -> void:
	if multiplayer.is_server(): _mining_begin(multiplayer.get_remote_sender_id(),cell,tool,serial)

func _mining_sword_equipped(id:int)->bool:
	var held:=int(game.selected_material()) if id==1 and game.has_method("selected_material") else _held_item_kind(id)
	return held in [16,23,55]

func _valid_mining_tool(id: int,tool: int) -> bool:
	if _mining_sword_equipped(id):return false
	if tool==0:return true
	if tool not in STORE.MINING_TOOL_IDS or int(inventories.get(id,{}).get(tool,0))<=0 or not participants.has(id):return false
	var uses: Array=STORE.tools_from_rows(profiles[participants[id]].get("tools",[])).get(tool,[])
	return not uses.is_empty() and int(uses[0])>0

func _mining_remaining(ticket:Dictionary) -> int:
	return maxi(0,int(ticket["duration"])-(Time.get_ticks_msec()-int(ticket["start"])))

func _replay_mining_feedback(id:int,serial:int) -> void:
	if serial!=int(mine_latest_serial.get(id,0)):return
	if mine_tickets.has(id):
		var ticket:Dictionary=mine_tickets[id]
		_send_mining_feedback(id,serial,"early",_mining_remaining(ticket))
		return
	var last:Dictionary=mine_last_feedback.get(id,{})
	if int(last.get("serial",0))==serial:
		_send_mining_feedback(id,serial,str(last["status"]),int(last["remaining"]))

func _mining_begin(id: int,cell: Vector3i,tool: int,serial:int) -> void:
	if not participants.has(id) or not STORE.whole(serial,1,2000000000):return
	var newest:=int(mine_latest_serial.get(id,0))
	if serial<=newest:
		# A duplicate BEGIN never resets the authoritative clock or restores a
		# consumed/cancelled ticket. Older tokens cannot touch the current one.
		if serial==newest:_replay_mining_feedback(id,serial)
		return
	mine_latest_serial[id]=serial
	mine_tickets.erase(id)
	if not can_break_blocks(id) or not _within_reach(id,cell) or save_failed or not _valid_mining_tool(id,tool):
		_send_mining_feedback(id,serial,"denied")
		return
	game.ensure_dynamic_tree(game.sector_at(cell))
	var old: int=game.block_at(cell)
	if old not in BLOCKS:
		_send_mining_feedback(id,serial,"changed")
		return
	var now:=Time.get_ticks_msec()
	var duration:=ceili(mining_duration(old,tool)*1000.0)
	mine_tickets[id]={"cell":cell,"tool":tool,"old":old,"start":now,"duration":duration,"serial":serial}
	_send_mining_feedback(id,serial,"begun",duration)

func request_mining_cancel(serial:int=-1) -> void:
	if not ready_for_play:return
	if serial<0:serial=mining_request_serial
	if serial<=0:return
	if serial==mining_request_serial:mining_local_feedback={"serial":serial,"status":"cancelling","ready_at":0}
	if hosting:_mining_cancel(1,serial)
	else:_mine_cancel_request.rpc_id(1,serial)

func _mining_cancel(id:int,serial:int) -> void:
	if serial!=int(mine_latest_serial.get(id,0)):return
	if not mine_tickets.has(id):
		_replay_mining_feedback(id,serial)
		return
	mine_tickets.erase(id)
	_send_mining_feedback(id,serial,"cancelled")

@rpc("any_peer","call_remote","reliable")
func _mine_cancel_request(serial:int) -> void:
	if multiplayer.is_server():_mining_cancel(multiplayer.get_remote_sender_id(),serial)

func request_mining_finish(cell: Vector3i,kind: int,serial:int=-1) -> void:
	if not ready_for_play:return
	if serial<0:serial=mining_request_serial
	if serial<=0:return
	var tool:=kind if kind in STORE.MINING_TOOL_IDS else 0
	if serial==mining_request_serial:mining_local_feedback={"serial":serial,"status":"finishing","ready_at":0}
	if hosting:_mining_finish(1,cell,tool,serial)
	else:_mine_finish_request.rpc_id(1,cell,tool,serial)

@rpc("any_peer","call_remote","reliable")
func _mine_finish_request(cell: Vector3i,tool: int,serial:int) -> void:
	if multiplayer.is_server():_mining_finish(multiplayer.get_remote_sender_id(),cell,tool,serial)

func _mining_finish(id: int,cell: Vector3i,tool: int,serial:int) -> void:
	if serial!=int(mine_latest_serial.get(id,0)):return
	var ticket: Dictionary=mine_tickets.get(id,{})
	if ticket.is_empty():
		_replay_mining_feedback(id,serial)
		return
	if int(ticket["serial"])!=serial or ticket["cell"]!=cell or int(ticket["tool"])!=tool:return
	if not can_break_blocks(id) or not _within_reach(id,cell) or not _valid_mining_tool(id,tool) or save_failed or session_ending or Time.get_ticks_msec()-int(ticket["start"])>int(ticket["duration"])+5000:
		mine_tickets.erase(id)
		_send_mining_feedback(id,serial,"denied")
		return
	var old: int=game.block_at(cell)
	if old!=int(ticket["old"]):
		mine_tickets.erase(id)
		_send_mining_feedback(id,serial,"changed")
		return
	# An early FINISH is not invalid mining. Keep the same host clock/token and
	# tell the player how much remains (including shared action-rate budget).
	var remaining:=maxi(_mining_remaining(ticket),80-(Time.get_ticks_msec()-int(last_actions.get(id,-1000))))
	if remaining>0:
		_send_mining_feedback(id,serial,"early",remaining)
		return
	# Consume BEFORE committing; repeated FINISH/BEGIN with this serial cannot
	# spend durability or spawn material twice, even if a new block replaces it.
	mine_tickets.erase(id)
	_apply_request(id,false,cell,0,tool)
	if game.block_at(cell)!=old:
		if tool!=0:_wear_authoritative_tool(id,tool)
		_send_mining_feedback(id,serial,"done")
	else:_send_mining_feedback(id,serial,"chest_no_space" if old==30 and _chest_break_plan(cell).is_empty() else "denied")

func _wear_authoritative_tool(id: int,kind: int) -> void:
	var record: Dictionary=profiles[participants[id]]
	var tools:=STORE.tools_from_rows(record.get("tools",[]))
	var uses: Array=tools.get(kind,[])
	if uses.is_empty(): return
	var source:=_selected_source(id,kind)
	var index:=maxi(0,STORE.hotbar_tool_index(record.get("slots",[]),source,kind))
	if index>=uses.size():return
	uses[index]=int(uses[index])-1
	if int(uses[index])<=0:
		uses.pop_at(index)
		if source>0:
			record["slots"][source-1]=0
			record["hotbar_amounts"][source-1]=0
		if uses.is_empty(): inventories[id].erase(kind)
		else: inventories[id][kind]=uses.size()
		record["inventory"]=STORE.inventory_rows(inventories[id])
		if kind==SHIELD_KIND:shield_stances.erase(id)
		record["tools"]=STORE.tool_rows(tools)
		_send_stock(id)
	else:record["tools"]=STORE.tool_rows(tools)
	_send_tools(id)

func request_block(placing: bool,cell: Vector3i,kind: int,mount: int=4) -> void:
	if not ready_for_play or (not placing and not hosting and not local_mining_allowed):return
	if hosting: _apply_request(1,placing,cell,kind,-1,mount)
	else:
		# Placement is reliable, but periodic poses are not. Check the exact
		# clicked pose locally, then include it as an additional server guard.
		var pos:Vector3=game.player.position
		if placing and kind not in [32,STORE.RABBIT_RUG] and placement_overlaps_player(cell,pos): return
		if placing and kind in STORE.DOOR_ITEMS and placement_overlaps_player(cell+Vector3i.UP,pos): return
		if placing and kind in STORE.BED_ITEMS and placement_overlaps_player(cell+STORE.bed_direction(_local_placement_turn()),pos): return
		_block_request.rpc_id(1,placing,cell,kind,mount,pos)

func _local_placement_turn()->int:
	var facing:=Vector3.FORWARD.rotated(Vector3.UP,game.player.rotation.y)
	return posmod(roundi(atan2(facing.x,facing.z)/(PI*.5)),4)

@rpc("any_peer","call_remote","reliable")
func _block_request(placing: bool,cell: Vector3i,kind: int,mount: int,click_pos:Vector3) -> void:
	if not multiplayer.is_server():return
	var id:=multiplayer.get_remote_sender_id()
	if placing:
		# Never move the server pose from placement reports. Reject implausible
		# clicks and require BOTH the official pose and the clicked body to
		# clear. This prevents stale reports authorizing self-intersection.
		if not positions.has(id) or not click_pos.is_finite():return
		if click_pos.distance_to(positions[id])>3.0:return
		if kind not in [32,STORE.RABBIT_RUG] and placement_overlaps_player(cell,click_pos):return
		if kind in STORE.DOOR_ITEMS and placement_overlaps_player(cell+Vector3i.UP,click_pos):return
		if kind in STORE.BED_ITEMS and placement_overlaps_player(cell+STORE.bed_direction(_turn_for(id)),click_pos):return
	_apply_request(id,placing,cell,kind,-1,mount)

# Only the authority consumes stock and creates a single physical drop.
func request_drop(kind: int) -> void:
	if not ready_for_play or kind not in ITEMS: return
	if hosting: _apply_drop_request(1,kind)
	else: _drop_request.rpc_id(1,kind)

@rpc("any_peer","call_remote","reliable")
func _drop_request(kind: int) -> void:
	if multiplayer.is_server(): _apply_drop_request(multiplayer.get_remote_sender_id(),kind)

func _apply_drop_request(id: int,kind: int) -> void:
	if not participants.has(id) or not inventories.has(id) or not positions.has(id) or kind not in ITEMS or int(inventories[id].get(kind,0))<=0 or not _can_spawn_ground(1) or not _rate_limit(id): return
	var foot: Vector3=game.player.position if id==1 else positions[id]
	var yaw: float=game.player.rotation.y if id==1 else float(rotations.get(id,0.0))
	var origin:=foot+Vector3.UP*.8
	var pos:=origin+Vector3(-sin(yaw),0,-cos(yaw))*1.75
	var cell:=Vector3i(pos.floor())
	if not STORE.valid_cell(cell.x,cell.y,cell.z): pos=origin
	game.ensure_dynamic_tree(game.sector_at(Vector3i(pos.floor())))
	if not STORE.ground_path_clear(game,origin,pos): pos=origin
	cell=Vector3i(pos.floor())
	if not STORE.valid_cell(cell.x,cell.y,cell.z) or game.solid_at(cell) not in [0,32]: return
	var uses:=0
	var profile: Dictionary=profiles[participants[id]]
	if kind in STORE.TOOL_IDS:
		var tools:=STORE.tools_from_rows(profile.get("tools",[]))
		var held: Array=tools.get(kind,[])
		if held.is_empty() or held.size()!=int(inventories[id].get(kind,0)): return
		var source:=_selected_source(id,kind)
		var index:=maxi(0,STORE.hotbar_tool_index(profile.get("slots",[]),source,kind))
		if index>=held.size():return
		uses=int(held.pop_at(index))
		if source>0:
			profile["slots"][source-1]=0
			profile["hotbar_amounts"][source-1]=0
		if held.is_empty():
			tools.erase(kind)
			inventories[id].erase(kind)
		else:
			tools[kind]=held
			inventories[id][kind]=held.size()
		profile["tools"]=STORE.tool_rows(tools)
		profile["inventory"]=STORE.inventory_rows(inventories[id])
		if kind==SHIELD_KIND:shield_stances.erase(id)
	elif not _stock_add(id,kind,-1,false,false,_selected_source(id,kind)): return
	if next_ground_drop_id>2000000000: next_ground_drop_id=1
	while ground_drops.has(next_ground_drop_id): next_ground_drop_id+=1
	var drop_id:=next_ground_drop_id
	next_ground_drop_id+=1
	var record: Dictionary={"pos":pos,"kind":kind,"delay":2.0,"amount":1,"batches":[[1,300.0]]}
	if uses>0: record["uses"]=uses
	ground_drops[drop_id]=record
	ground_item_total+=1
	_send_stock(id)
	if uses>0: _send_tools(id)
	_publish_ground_drops([drop_id],[])

func _ground_save_rows() -> Array:
	var rows: Array=[]
	for id: int in ground_drops:
		var record: Dictionary=ground_drops[id]
		var pos: Vector3=record["pos"]
		var row: Array=[id,pos.x,pos.y,pos.z,record["kind"],record["delay"],record["batches"]]
		if int(record["kind"]) in STORE.TOOL_IDS: row.append(int(record["uses"]))
		rows.append(row)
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
		if row.size()==8: ground_drops[id]["uses"]=int(row[7])
		ground_item_total+=amount
		next_ground_drop_id=maxi(next_ground_drop_id,id+1)

func _can_spawn_ground(amount: int) -> bool:
	return amount>0 and ground_item_total+amount<=STORE.MAX_GROUND_ITEMS

func _chest_break_plan(cell:Vector3i)->Dictionary:
	return CHEST_LAYOUT.break_loot(shared_chests.get(cell,{}),ITEMS,false,STORE.MAX_GROUND_ITEMS-ground_item_total)

func _spawn_chest_spill(cell:Vector3i,rows:Array)->void:
	var dirty:Array=[]
	for i in range(rows.size()):
		var row:Array=rows[i]
		if next_ground_drop_id>2000000000:next_ground_drop_id=1
		while ground_drops.has(next_ground_drop_id):next_ground_drop_id+=1
		var id:=next_ground_drop_id
		next_ground_drop_id+=1
		var amount:=int(row[1])
		ground_drops[id]={"pos":CHEST_LAYOUT.spill_position(cell,i),"kind":int(row[0]),"delay":1.25,"amount":amount,"batches":[[amount,300.0]]}
		ground_item_total+=amount
		dirty.append(id)
	_publish_ground_drops(dirty,[])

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

# Called only by the authoritative creature death transition, never by RPC.
func spawn_ember_charcoal(cell:Vector3i)->bool:
	if not hosting or save_failed or terrain_generation not in [11,12] or not _can_spawn_ground(1):return false
	if cell.y< -12 or cell.y>25 or not STORE.valid_cell(cell.x,clampi(cell.y,-11,24),cell.z):return false
	_spawn_ground_materials(cell,[36])
	return true

func spawn_wolf_hide(cell:Vector3i)->bool:
	if not hosting or save_failed or not _can_spawn_ground(1):return false
	if cell.y< -12 or cell.y>25 or not STORE.valid_cell(cell.x,clampi(cell.y,-11,24),cell.z):return false
	_spawn_ground_materials(cell,[WOLF.HIDE])
	return true

func spawn_rabbit_hide(cell: Vector3i) -> bool:
	if not hosting or save_failed or not _can_spawn_ground(1): return false
	# On the topmost solid block a rabbit can stand at y=25. Ground
	# positions allow up to y=26, unlike edits, whose maximum is y=24.
	if cell.y< -12 or cell.y>25 or not STORE.valid_cell(cell.x,clampi(cell.y,-11,24),cell.z): return false
	_spawn_ground_materials(cell,[66])
	return true

# Durable loot is a single ground item, never merged with another club.
func spawn_mob_club(cell: Vector3i,uses: int) -> bool:
	if not hosting or save_failed or not _can_spawn_ground(1) or not STORE.valid_cell(cell.x,cell.y,cell.z) or uses<1 or uses>STORE.tool_max(14): return false
	if next_ground_drop_id>2000000000: next_ground_drop_id=1
	while ground_drops.has(next_ground_drop_id): next_ground_drop_id+=1
	var id:=next_ground_drop_id
	next_ground_drop_id+=1
	ground_drops[id]={"pos":Vector3(cell)+Vector3(.5,.65,.5),"kind":14,"delay":.65,"amount":1,"batches":[[1,300.0]],"uses":uses}
	ground_item_total+=1
	_publish_ground_drops([id],[])
	return true

func _give_mob_club(id: int,uses: int) -> bool:
	return _give_ground_tool(id,14,uses,1)

func _give_ground_tool(id: int,kind: int,uses: int,amount: int) -> bool:
	if not participants.has(id) or kind not in STORE.TOOL_IDS or amount<1 or uses<1 or uses>STORE.tool_max(kind): return false
	var record: Dictionary=profiles[participants[id]]
	var tools:=STORE.tools_from_rows(record.get("tools",[]))
	var held: Array=tools.get(kind,[])
	if held.size()!=int(inventories[id].get(kind,0)) or held.size()+amount>STORE.MAX_TOOL_STACK or amount>_inventory_room(id,kind): return false
	var layout:=_profile_hotbar(id)
	for i in range(amount): held.append(uses)
	tools[kind]=held
	inventories[id][kind]=held.size()
	var receiving:=STORE.hotbar_pickup(inventories[id],layout["slots"],layout["amounts"],kind,amount)
	var reordered:=STORE.hotbar_reorder_tools(tools,layout["slots"],receiving["slots"],0,0,kind,0,amount)
	record["slots"]=receiving["slots"]
	record["hotbar_amounts"]=receiving["amounts"]
	record["inventory"]=STORE.inventory_rows(inventories[id])
	record["tools"]=STORE.tool_rows(reordered if not reordered.is_empty() else tools)
	return true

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
	# Identical floor and ejection rules for host and guest; no rendered chunk needed.
	var x:=floori(pos.x)
	var z:=floori(pos.z)
	game.ensure_dynamic_tree(game.sector_at(Vector3i(x,0,z)))
	var y:=floori(pos.y)
	if game.solid_at(Vector3i(x,y,z)) not in [0,7,32]:
		while y<=24 and game.solid_at(Vector3i(x,y,z)) not in [0,7,32]:
			y+=1
		return float(y)+.2
	for ground_y in range(mini(24,floori(pos.y-.2+.001)),-13,-1):
		if game.solid_at(Vector3i(x,ground_y,z)) not in [0,7,32]: return float(ground_y)+1.2
	return -10.8

func _advance_ground_drops(dt: float) -> void:
	if performance_logger==null or not performance_logger.enabled:
		_perf__advance_ground_drops(dt)
		return
	var started:=Time.get_ticks_usec()
	_perf__advance_ground_drops(dt)
	performance_logger.record_work("lan_drops",Time.get_ticks_usec()-started)

func _perf__advance_ground_drops(dt: float) -> void:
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
		# Preserve the lifted drop long enough to be seen on top of the new block.
		var embedded:bool=rest>pos.y+.01 and game.solid_at(Vector3i(pos.floor())) not in [0,7,32]
		if embedded: record["delay"]=maxf(float(record["delay"]),.85)
		var next_y:=rest if embedded else move_toward(pos.y,rest,dt*4.5)
		if not is_equal_approx(pos.y,next_y):
			pos.y=next_y
			record["pos"]=pos
			dirty[id]=true
		if absf(pos.y-rest)<.01:
			var kind:=int(record["kind"])
			var uses:=int(record.get("uses",0))
			for keep: int in STORE.ground_neighbors(stacks,pos,kind,uses):
				var first: Dictionary=ground_drops[keep]
				var target: Vector3=first["pos"]
				if int(first["amount"])+amount>STORE.GROUND_STACK or absf(pos.y-target.y)>=.12 or pos.distance_to(target)>STORE.GROUND_MAGNET_RADIUS or not STORE.ground_path_clear(game,pos,target): continue
				first["batches"].append_array(remaining_batches)
				first["amount"]=int(first["amount"])+amount
				first["delay"]=maxf(float(first["delay"]),float(record["delay"]))
				dirty[keep]=true
				ground_drops.erase(id)
				removed.append(id)
				break
			if ground_drops.has(id):
				var bin:=STORE.ground_bin(pos,kind,uses)
				if not stacks.has(bin): stacks[bin]=[]
				stacks[bin].append(id)
	# Pickup is an authority-only transaction, with no RPC from a guest.
	# Nearest eligible participant wins; exact ties use the stable player slot.
	var collected: Dictionary={}
	var collected_tools: Dictionary={}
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
			var take:=mini(int(record["amount"]),_inventory_room(peer,int(record["kind"])))
			if take<=0:continue
			if int(record["kind"]) in STORE.TOOL_IDS:
				if not _give_ground_tool(peer,int(record["kind"]),int(record["uses"]),take): continue
				collected_tools[peer]=true
			elif not _stock_add(peer,int(record["kind"]),take,false,true): continue
			ground_item_total-=take
			if take==int(record["amount"]):
				ground_drops.erase(id)
				removed.append(id)
			else:
				record["amount"]=int(record["amount"])-take
				record["batches"]=STORE.inventory_remainder(record["batches"],take)
				dirty[id]=true
			collected[peer]=true
			break
	for peer: int in collected: _send_stock(peer)
	for peer: int in collected_tools: _send_tools(peer)
	_publish_ground_drops(dirty.keys(),removed)

func _apply_request(id: int,placing: bool,cell: Vector3i,kind: int,mining_tool: int=-1,mount: int=4) -> void:
	if not placing and (not can_break_blocks(id) or _mining_sword_equipped(id)):return
	if not _within_reach(id,cell) or not _rate_limit(id) or (not placing and kind in STORE.TOOL_IDS): return
	if not game.changes.has(cell) and game.changes.size()>=MAX_EDITS: return
	game.ensure_dynamic_tree(game.sector_at(cell))
	var old: int=game.block_at(cell)
	# Only ordinary full blocks may displace natural/flowing water. Keep
	# movable bucket sources protected against destructive placement/rollback,
	# and reject structures/other items even while a water fill is pending.
	if placing:
		var water_aware:bool=game.has_method("lan_displace_water_source")
		var wet:bool=old==7 or (water_aware and (game.water_target.has(cell) or game.bucket_available_source(cell)))
		if wet and (kind not in [1,2,3,5,6,10,40,41,46,47,65]+SPECIES.EXTRA_FULL_BLOCKS or (water_aware and game.custom_water_sources.has(cell))): return
	# The direct legacy block RPC must not bypass the rock or trunk timer.
	if not placing and (hard_rock(old) or old in SPECIES.WOODS) and mining_tool<0: return
	if placing and kind==STORE.RABBIT_RUG:
		if old!=0 or game.crop_growth.has(cell) or (game.has_method("lan_has_sapling") and game.lan_has_sapling(cell)):return
		if game.solid_at(cell+Vector3i.DOWN) not in STORE.RUG_SUPPORT:return
		if game.has_method("rug_supported") and not game.rug_supported(cell):return
		if not _stock_add(id,kind,-1,false,false,_selected_source(id,kind)):return
		_apply_block(cell,kind,id,kind,-1)
		for peer:int in participants:
			if peer!=1:_commit_block.rpc_id(peer,cell,kind,id,kind,-1)
		return
	if placing and kind==32:
		if old!=0 or game.crop_growth.has(cell) or mount<4 or mount>8: return
		var support:=cell-STORE.torch_normal(mount)
		game.ensure_dynamic_tree(game.sector_at(support))
		if game.block_at(support) not in STORE.TORCH_SUPPORT: return
		if not _stock_add(id,kind,-1,false,false,_selected_source(id,kind)): return
		_commit_structure_rows([[cell,32,mount]],id,32,-1)
		return
	if (placing and kind in STORE.DOOR_ITEMS+[27,29,30,31,35,37,49,57,STORE.BED_LEATHER]) or (not placing and old in ORIENTED and old not in [30,31,32]):
		_apply_structure_request(id,placing,cell,kind,old,mount)
		return
	if placing and kind in ORIENTED: return
	# Plan the target half only. Other halves and other inventories are not
	# consulted or modified. No authority mutation before the entire spill fits.
	var chest_plan:Dictionary={}
	if not placing and old==30:
		chest_plan=_chest_break_plan(cell)
		if chest_plan.is_empty():
			if id==1:game.hit_text="Sem espaço no chão para soltar todo o baú. Recolha itens antes."
			return
	if not placing and old==31 and FURNACE_QUEUE.has_contents(shared_furnaces.get(cell,{})): return
	var next:=0
	var stock_kind:=old
	var delta:=0
	var materials: Array[int]=[]
	var detached: Array[Vector3i]=[]
	var wall_signs:Array[Vector3i]=[]
	var above:=cell+Vector3i.UP
	var detached_rug:bool=not placing and game.block_at(above)==STORE.RABBIT_RUG
	var detached_crop:bool=not placing and game.crop_growth.has(above)
	var detached_sapling:bool=not placing and game.has_method("lan_has_sapling") and game.lan_has_sapling(above)
	var crop_max:=((3 if float(game.crop_growth[above])>=40.0 else 1) if detached_crop else 0)
	if placing:
		if kind==75 or kind not in BLOCKS or old not in [0,7] or game.crop_growth.has(cell): return
		if _occupied(cell,id): return
		next=kind
		stock_kind=kind
		delta=-1
		if not _stock_add(id,stock_kind,delta): return
	else:
		if old not in BLOCKS or (old not in ITEMS and old!=75): return
		if old!=30 and mining_yields(old,mining_tool): materials.append(2 if old in [1,75] else old)
		if old in SPECIES.LEAVES and not game.changes.has(cell): materials.append_array(game.natural_leaf_loot(cell) if game.has_method("natural_leaf_loot") else STORE.natural_leaf_loot(cell))
		for normal: Vector3i in STORE.TORCH_NORMALS:
			var adjacent:=cell+normal
			var turn:=int(orientations.get(adjacent,0))
			if turn>=4 and turn<=8 and STORE.torch_normal(turn)==normal and game.block_at(adjacent)==32:
				detached.append(adjacent)
		wall_signs=STORE.wall_sign_cells(cell,game.block_at,orientations)
		var loot_max:=materials.size()+detached.size()+wall_signs.size()+(1 if detached_rug else 0)+crop_max+(1 if detached_sapling else 0)+int(chest_plan.get("total",0))
		if loot_max>0 and not _can_spawn_ground(loot_max): return
	# A furnace containing only spent/paid residual heat may be broken. Clear
	# that credit only after all edit/loot-capacity checks have succeeded.
	if not placing and old==31 and shared_furnaces.has(cell): _broadcast_furnace(cell,{})
	if not placing and old in SPECIES.LEAVES and not game.changes.has(cell) and game.has_method("remember_tree_sapling_sites"): game.remember_tree_sapling_sites(cell)
	_apply_block(cell,next,id,stock_kind,delta)
	if placing and kind in [1,2,3,5,6,10,15,40,41,46,47,65]+SPECIES.EXTRA_FULL_BLOCKS:
		remember_placement(cell,id,kind)
	for peer: int in participants:
		if peer!=1: _commit_block.rpc_id(peer,cell,next,id,stock_kind,delta)
	if not placing:
		if detached_rug:_detach_rug(above)
		for sign:Vector3i in wall_signs:_detach_wall_sign(sign)
		if detached_crop: _drop_detached_crop(above)
		if detached_sapling:
			var sapling:int=game.sapling_kind(above)
			_send_sapling(above,-1.0)
			_spawn_ground_materials(above,[sapling])
		if not chest_plan.is_empty():_spawn_chest_spill(cell,chest_plan["rows"])
		if not materials.is_empty(): _spawn_ground_materials(cell,materials)
		for torch: Vector3i in detached:
			_apply_block(torch,0,0,32,0)
			for peer: int in participants:
				if peer!=1: _commit_block.rpc_id(peer,torch,0,0,32,0)
			_spawn_ground_materials(torch,[32])

func _set_turn(cell: Vector3i,turn: int) -> void:
	if turn<0: orientations.erase(cell)
	else: orientations[cell]=turn if game.block_at(cell)==30 and STORE.chest_orientation_valid(turn) else clampi(turn,0,8 if game.block_at(cell) in [32,57] else (7 if game.block_at(cell)==STORE.ROOF else 3))
	if game.has_method("lan_set_structure_orientation"): game.lan_set_structure_orientation(cell,turn)

# Same full-height capsule envelope on host and guests; slight foot inset
# permits blocks UNDER a player, not inside their feet/head.
static func player_body_box(pos:Vector3,pad:float=0.0) -> AABB:
	return AABB(pos+Vector3(-.30-pad,.025,-.30-pad),Vector3(.60+pad*2.0,1.60,.60+pad*2.0))

# Actual player capsule is .30 radius and 1.65 tall. A conservative
# envelope covers its full height, less a 5mm floor-contact tolerance.
# Keep player_body_box for older unrelated navigation/escape callers.
static func placement_body_box(pos:Vector3,pad:float=0.0)->AABB:
	return AABB(pos+Vector3(-.30-pad,.005,-.30-pad),Vector3(.60+pad*2.0,1.645,.60+pad*2.0))

static func placement_overlaps_player(cell:Vector3i,pos:Vector3)->bool:
	return AABB(Vector3(cell),Vector3.ONE).intersects(placement_body_box(pos))

func _occupied(cell: Vector3i,actor:int=-1) -> bool:
	var bounds:=AABB(Vector3(cell),Vector3.ONE)
	var now:=Time.get_ticks_msec()
	for peer:int in positions:
		# Host physics is available immediately. Never rely on its cached pose.
		var pos:Vector3=game.player.position if peer==1 else positions[peer]
		if bounds.intersects(placement_body_box(pos)): return true
		if peer==1: continue
		# Remote reports arrive at 10 Hz. Reserve a small lateral margin
		# and a bounded swept corridor for RECENT movement, never long teleports.
		var age:=clampf(float(now-int(hunger_pose_ms.get(peer,now)))*.001,0.0,.25)
		var pad:=.10+minf(.35,age*1.5)
		var envelope:=placement_body_box(pos,pad)
		if peer!=actor and previous_positions.has(peer):
			var prior:Vector3=previous_positions[peer]
			if prior.distance_to(pos)<=1.5: envelope=envelope.merge(placement_body_box(prior,.08))
		var motion:Vector3=pose_motion.get(peer,Vector3.ZERO)
		var advance:=Vector3(motion.x,maxf(0.0,motion.y),motion.z)*minf(.20,.09+age)
		advance=advance.limit_length(.90)
		envelope=envelope.merge(placement_body_box(pos+advance,.08))
		if bounds.intersects(envelope): return true
	if game.has_method("lan_mob_occupies") and game.lan_mob_occupies(cell): return true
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
	var detached_signs:=STORE.wall_sign_cells(cell,game.block_at,orientations)
	if not detached_signs.is_empty() and not _can_spawn_ground(detached_signs.size()):return
	var owner:String=record["owner"]
	if not profiles.has(owner): return
	var owner_id:=0
	for peer:int in participants:
		if participants[peer]==owner: owner_id=peer
	if owner_id!=0:
		if not _stock_add(owner_id,kind,1,true): return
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
	for sign:Vector3i in detached_signs:_detach_wall_sign(sign)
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
	return cell-Vector3i.UP if kind in STORE.DOOR_TOPS else cell

func _valid_door(base: Vector3i) -> bool:
	var kind:int=game.block_at(base)
	return kind in STORE.DOOR_BASES and game.block_at(base+Vector3i.UP)==STORE.door_top(kind) and orientations.has(base) and orientations.has(base+Vector3i.UP) and orientations[base]==orientations[base+Vector3i.UP]

func _apply_structure_request(id: int,placing: bool,cell: Vector3i,kind: int,old: int,mount: int=4) -> void:
	if not placing and not can_break_blocks(id):return
	if placing:
		if old!=0 or game.crop_growth.has(cell) or _occupied(cell,id): return
		var turn:=_turn_for(id)
		if kind==57:
			if mount<4 or mount>8:return
			if STORE.wall_sign_mount(mount):
				var support:=cell-STORE.torch_normal(mount)
				game.ensure_dynamic_tree(game.sector_at(support))
				if game.block_at(support) not in STORE.WALL_SIGN_SUPPORT or (game.has_method("wall_sign_supported") and not game.wall_sign_supported(cell,mount)):return
				turn=mount
		if kind==STORE.ROOF:
			if mount not in [STORE.ROOF_MOUNT_NORMAL,STORE.ROOF_MOUNT_INVERTED]:return
			if mount==STORE.ROOF_MOUNT_INVERTED:turn+=4
		if kind in [30,31]:
			var placer: Vector3=game.player.position if id==1 else positions[id]
			var yaw: float=game.player.rotation.y if id==1 else float(rotations.get(id,0.0))
			turn=STORE.chest_turn_toward(cell,placer,yaw)+(12 if kind==30 and mount==12 else 0)
			if kind==30 and not STORE.chest_placement_allowed(cell,turn,game.block_at,orientations): return
		var rows:Array=[[cell,kind,turn]]
		if kind in STORE.DOOR_ITEMS:
			var top:=cell+Vector3i.UP
			if game.has_method("bucket_available_source") and game.bucket_available_source(top): return
			if not _room_for_edits([cell,top]) or game.block_at(top)!=0 or game.crop_growth.has(top) or _occupied(top,id) or int(game.block_at(cell+Vector3i.DOWN)) not in [1,2,3,4,5,6,10,15,40,41]+SPECIES.EXTRA_FULL_BLOCKS: return
			rows.append([top,STORE.door_top(kind),turn])
		elif kind in STORE.BED_ITEMS:
			var head:=cell+STORE.bed_direction(turn)
			game.ensure_dynamic_tree(game.sector_at(head))
			if not _room_for_edits([cell,head]) or game.block_at(head)!=0 or game.crop_growth.has(head) or _occupied(head,id): return
			if game.has_method("bucket_available_source") and game.bucket_available_source(head): return
			if game.block_at(cell+Vector3i.DOWN) not in [1,2,3,4,5,10,40,41,65]+SPECIES.EXTRA_WOODS+SPECIES.EXTRA_PLANKS or game.block_at(head+Vector3i.DOWN) not in [1,2,3,4,5,10,40,41,65]+SPECIES.EXTRA_WOODS+SPECIES.EXTRA_PLANKS: return
			rows.append([head,STORE.bed_head(kind),turn])
		elif not _room_for_edits([cell]): return
		if not _stock_add(id,kind,-1,false,false,_selected_source(id,kind)): return
		_commit_structure_rows(rows,id,kind,-1)
	else:
		var base:=_door_base(cell,old)
		var rows:Array=[[base,0,-1]]
		var item:=old if old in [29,35,49,57] else 27
		if old in STORE.DOOR_PARTS:
			if not _valid_door(base): return
			rows.append([base+Vector3i.UP,0,-1])
			item=STORE.door_item(old)
		if old in STORE.BED_PARTS:
			base=_bed_base(cell)
			if base.y==-999: return
			rows=[[base,0,-1],[base+STORE.bed_direction(int(orientations[base])),0,-1]]
			item=STORE.bed_item(old)
		if not _can_spawn_ground(1): return
		if item in STORE.BED_ITEMS: _clear_bed_checkpoints(base)
		if old==57: _broadcast_sign(base,"")
		_commit_structure_rows(rows,id,item,0)
		_spawn_ground_materials(base,[item])

# A bed is a two-cell, same-turn structure. Use host state exclusively.
func _bed_base(cell: Vector3i) -> Vector3i:
	var invalid:=Vector3i(0,-999,0)
	var kind:int=game.block_at(cell)
	if kind not in STORE.BED_PARTS or not orientations.has(cell): return invalid
	var turn:=int(orientations[cell])
	var item:=STORE.bed_item(kind)
	var base:=cell if kind in STORE.BED_ITEMS else cell-STORE.bed_direction(turn)
	var head:=base+STORE.bed_direction(turn)
	if game.block_at(base)!=item or game.block_at(head)!=STORE.bed_head(item) or int(orientations.get(base,-1))!=turn or int(orientations.get(head,-1))!=turn: return invalid
	return base

func bed_spawn_occupied(point: Vector3,peer_id: int) -> bool:
	for id: int in positions:
		if id==peer_id: continue
		var other:Vector3=game.player.position if id==1 else positions[id]
		if player_body_box(point).intersects(player_body_box(other)): return true
	return false

func _bed_respawn(id: int) -> Vector3:
	var row: Array=profiles[participants[id]].get("bed_spawn",[])
	if row.size()==3 and game.has_method("bed_safe_position"):
		var base:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if _bed_base(base)==base:
			var point:Vector3=game.bed_safe_position(base,id)
			if point.is_finite(): return point
	return game.safe_spawn()

func _clear_bed_checkpoints(base: Vector3i) -> void:
	for identity: String in profiles:
		var row: Array=profiles[identity].get("bed_spawn",[])
		# JSON numbers may return as floats; compare normalized coordinates.
		if row.size()==3 and Vector3i(int(row[0]),int(row[1]),int(row[2]))==base:
			profiles[identity]["bed_spawn"]=[]
	for id: int in participants:
		if sleep_votes.get(id)==base: _wake_player(id)
		if profiles[participants[id]].get("bed_spawn",[]).is_empty(): _bed_message(id,[],"")

func request_bed(cell: Vector3i) -> void:
	if not ready_for_play: return
	if hosting: _apply_bed(1,cell)
	else: _bed_request.rpc_id(1,cell)

@rpc("any_peer","call_remote","reliable")
func _bed_request(cell: Vector3i) -> void:
	if multiplayer.is_server(): _apply_bed(multiplayer.get_remote_sender_id(),cell)

func _apply_bed(id: int,cell: Vector3i) -> void:
	if not _within_reach(id,cell) or not _rate_limit(id) or not game.has_method("bed_safe_position"): return
	var base:=_bed_base(cell)
	if base.y==-999 or not game.bed_safe_position(base,id).is_finite(): return
	var row: Array=[base.x,base.y,base.z]
	profiles[participants[id]]["bed_spawn"]=row
	var message: String="Ponto de renascimento definido na cama."
	if game.day_clock>=game.DAY_SECONDS:
		if sleep_votes.get(id)==base: return
		if base in sleep_votes.values() and sleep_votes.get(id)!=base:
			_bed_message(id,row,"Esta cama está ocupada. Procure outra.",false)
			return
		sleep_votes[id]=base
		shield_stances.erase(id)
		_refresh_host_sleep_count()
		message+=" Aguardando os outros jogadores dormirem. Ande para levantar."
		_bed_message(id,row,message,true)
	else:
		_bed_message(id,row,message,false)
	save_now()

# Local host command only; deliberately no guest RPC. The existing authority
# clock in pose/snapshot messages synchronizes every participant.
func set_world_time(night: bool) -> bool:
	if not hosting or not loaded_ok or not ready_for_play or session_ending: return false
	var previous:float=game.day_clock
	game.day_clock=float(game.DAY_SECONDS) if night else 0.0
	if not save_now():
		game.day_clock=previous
		return false
	# Changing the world clock explicitly ends this sleep round, even when
	# resetting night to 18:00. Beds/spawn positions stay exactly as saved.
	for id: int in sleep_votes.keys(): _wake_player(id)
	game.apply_daylight()
	pose_timer=.10
	return true

func sleep_round_active()->bool:
	return sleep_round_elapsed>=0.0

func _reset_sleep_round()->void:
	sleep_round_elapsed=-1.0
	sleep_round_fading=false
	sleep_round_acks.clear()

func _advance_sleep_consensus(dt:float) -> void:
	if sleep_votes.is_empty():
		_reset_sleep_round()
		return
	for id: int in sleep_votes.keys():
		if not sleep_votes.has(id): continue
		var base:Vector3i=sleep_votes[id]
		if not participants.has(id) or not _within_reach(id,base) or _bed_base(base)!=base or game.day_clock<game.DAY_SECONDS or not game.bed_safe_position(base,id).is_finite():
			_wake_player(id)
	if sleep_votes.is_empty() or sleep_votes.size()!=participants.size():
		if sleep_round_fading:
			for id:int in sleep_votes.keys(): _wake_player(id)
		_reset_sleep_round()
		return
	if not sleep_round_active():
		sleep_round_serial+=1
		sleep_round_elapsed=0.0
		sleep_round_fading=false
		sleep_round_acks.clear()
	sleep_round_elapsed+=dt
	if not sleep_round_fading:
		if sleep_round_elapsed<game.SLEEP_LIE_SECONDS+game.SLEEP_HOLD_SECONDS: return
		sleep_round_fading=true
		for id:int in participants:
			if id==1: _sleep_fade(sleep_round_serial)
			else: _sleep_fade.rpc_id(id,sleep_round_serial)
		return
	# No dawn until all connected sleepers have actually rendered black.
	if not sleep_votes.keys().all(func(id):return sleep_round_acks.has(id)):
		if sleep_round_elapsed>game.SLEEP_LIE_SECONDS+game.SLEEP_HOLD_SECONDS+8.0:
			for id:int in sleep_votes.keys(): _wake_player(id)
		return
	game.day_clock=0.0
	game.apply_daylight()
	sleep_votes.clear()
	_refresh_host_sleep_count()
	_reset_sleep_round()
	for id: int in participants:
		if id==1: _sleep_dawn()
		else: _sleep_dawn.rpc_id(id)
		_bed_message(id,profiles[participants[id]].get("bed_spawn",[]),"Todos dormiram. Amanheceu!",false)
	save_now()

@rpc("authority","call_remote","reliable")
func _sleep_fade(token:int)->void:
	game.begin_sleep_fade(token)

func sleep_black_ready(token:int)->void:
	if hosting: _accept_sleep_black(1,token)
	else: _sleep_black_ack.rpc_id(1,token)

@rpc("any_peer","call_remote","reliable")
func _sleep_black_ack(token:int)->void:
	if hosting: _accept_sleep_black(multiplayer.get_remote_sender_id(),token)

func _accept_sleep_black(id:int,token:int)->void:
	if sleep_round_fading and token==sleep_round_serial and sleep_votes.has(id):
		sleep_round_acks[id]=true

@rpc("authority","call_remote","reliable")
func _sleep_dawn()->void:
	_set_sleep_count(0,maxi(1,last_sleep_count.y))
	game.day_clock=0.0
	game.apply_daylight()
	game.begin_sleep_wake(true)

func request_wake() -> void:
	if not ready_for_play: return
	if hosting: _wake_player(1)
	else: _wake_request.rpc_id(1)

@rpc("any_peer","call_remote","reliable")
func _wake_request() -> void:
	if multiplayer.is_server(): _wake_player(multiplayer.get_remote_sender_id())

func _wake_player(id: int) -> void:
	if not sleep_votes.has(id): return
	sleep_votes.erase(id)
	sleep_round_acks.erase(id)
	_refresh_host_sleep_count()
	if participants.has(id): _bed_message(id,profiles[participants[id]].get("bed_spawn",[]),"Você levantou da cama.",false)
	# A fade interrupted by one participant cannot complete for the others.
	if sleep_round_fading:
		_reset_sleep_round()
		for remaining:int in sleep_votes.keys(): _wake_player(remaining)
	else: _reset_sleep_round()

func _bed_message(id: int,row: Array,message: String,sleeping: bool=false) -> void:
	if id==1: _bed_result(row,message,sleeping)
	else: _bed_result.rpc_id(id,row,message,sleeping)

@rpc("authority","call_remote","reliable")
func _bed_result(row: Array,message: String,sleeping: bool) -> void:
	if game.has_method("restore_bed_spawn"):
		game.restore_bed_spawn(row)
		game.set_lan_sleeping(sleeping)
	if not message.is_empty(): game.hit_text=message
	game.hud_update()

func request_fall_death() -> void:
	if hosting or not ready_for_play or fall_death_pending: return
	fall_death_pending=true
	_fall_death_request.rpc_id(1,local_admin_tp_serial)

@rpc("any_peer","call_remote","reliable")
func _fall_death_request(epoch:int=0) -> void:
	var id:=multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and participants.has(id) and epoch==int(admin_tp_serials.get(id,0)) and not bool(drown_pending.get(id,false)):
		_apply_survival_damage(id,100,"Dano de queda")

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
	if old not in STORE.DOOR_PARTS+[27,28]: return
	var base:=_door_base(cell,old)
	if not orientations.has(base): return
	var turn:=int(orientations[base])
	var rows:Array=[]
	if old in STORE.DOOR_PARTS:
		if not _valid_door(base): return
		var closing:bool=game.block_at(base) in STORE.DOOR_OPEN_PARTS
		if closing and (_occupied(base) or _occupied(base+Vector3i.UP)): return
		var item:=STORE.door_item(old)
		var next:=item if closing else item+1
		rows=[[base,next,turn],[base+Vector3i.UP,STORE.door_top(next),turn]]
	else:
		if old==28 and _occupied(base): return
		rows=[[base,27 if old==28 else 28,turn]]
	_commit_structure_rows(rows,id,0,0)

func _commit_structure_rows(rows: Array,id: int,kind: int,delta: int) -> void:
	_structure_sync(rows)
	for peer: int in participants:
		if peer!=1: _structure_sync.rpc_id(peer,rows)
	if delta!=0: _send_stock(id)
	if kind==30 and delta<0:
		var cell:Vector3i=rows[0][0]
		var group:=_chest_cells(cell)
		if group.size()==2:
			for viewer: int in chest_viewers.keys():
				if chest_viewers[viewer] in group: chest_viewers[viewer]=group[0]
			if group[0] in chest_viewers.values(): _broadcast_chest_view(group[0],true)

@rpc("authority","call_remote","reliable")
func _structure_sync(rows: Array) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	var door_bases: Dictionary={}
	var door_cells: Dictionary={}
	var changed_chests:Array[Vector3i]=[]
	var new_solid:Array[Vector3i]=[]
	for row in rows:
		var cell:Vector3i=row[0]
		var next:=int(row[1])
		var old:int=game.block_at(cell)
		if hosting: recent_placements.erase(cell)
		if next!=old and next not in [0,7,28,32]+STORE.DOOR_OPEN_PARTS: new_solid.append(cell)
		if next==30: changed_chests.append(cell)
		if old in STORE.DOOR_PARTS or next in STORE.DOOR_PARTS:
			var base:=cell-Vector3i.UP if old in STORE.DOOR_TOPS or next in STORE.DOOR_TOPS else cell
			door_bases[base]=true
			door_cells[cell]=true
		if next!=0 and game.has_method("lan_displace_water_source"): game.lan_displace_water_source(cell)
		game.changes[cell]=next
		if hosting and game.has_method("lan_queue_grass_after_edit"): game.lan_queue_grass_after_edit(cell)
		_set_turn(cell,int(row[2]))
		if game.has_method("lan_update_torch_cell"): game.lan_update_torch_cell(cell,next)
	if not new_solid.is_empty() and game.has_method("lan_resolve_new_blocks"): game.lan_resolve_new_blocks(new_solid,false)
	for row in rows:
		if not door_cells.has(row[0]) or not game.has_method("rebuild_door_neighborhood"): game.rebuild_around(row[0])
	if game.has_method("rebuild_door_neighborhood"):
		for base: Vector3i in door_bases: game.rebuild_door_neighborhood(base)
	for cell: Vector3i in changed_chests:
		var peer:=STORE.chest_pair(cell,game.block_at,orientations)
		if peer!=cell:
			if game.has_method("clear_chest_lid"): game.clear_chest_lid(peer)
			game.rebuild_around(peer)
			if game.has_method("refresh_storage_panel") and game.inventory_open and game.active_storage_kind==30 and game.active_storage_cell in [cell,peer]: game.refresh_storage_panel()
	game.hud_update()

func _chest_cells(cell: Vector3i) -> Array[Vector3i]:
	return STORE.chest_cells(cell,game.block_at,orientations)

func _chest_reach(id: int,cell: Vector3i) -> bool:
	for p: Vector3i in _chest_cells(cell):
		if _within_reach(id,p): return true
	return false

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
		if chest_viewers.get(id,Vector3i(0,-999,0)) in _chest_cells(cell): _set_chest_viewer(id,cell,false)
		return
	if not _within_reach(id,cell) or game.block_at(cell)!=30: return
	var now:=Time.get_ticks_msec()
	if now-int(chest_view_actions.get(id,-1000))<150: return
	chest_view_actions[id]=now
	# Explicitly reopening the surviving half establishes a new view.
	var blocked:Array=chest_break_invalidated.get(id,[])
	for p:Vector3i in _chest_cells(cell):blocked.erase(p)
	if blocked.is_empty():chest_break_invalidated.erase(id)
	else:chest_break_invalidated[id]=blocked
	_set_chest_viewer(id,_chest_cells(cell)[0],true)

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
	for p: Vector3i in _chest_cells(cell):
		_chest_view_sync(p,opened)
		for peer: int in participants:
			if peer!=1: _chest_view_sync.rpc_id(peer,p,opened)

@rpc("authority","call_remote","reliable")
func _chest_view_sync(cell: Vector3i,opened: bool) -> void:
	if game.has_method("lan_chest_view_sync"): game.lan_chest_view_sync(cell,opened)

func _chest_slots_at(cell:Vector3i)->Array:
	var rows:=CHEST_LAYOUT.reconcile(shared_chests.get(cell,{}),shared_chest_slots.get(cell,[]))
	shared_chest_slots[cell]=rows
	return rows

func request_chest_transfer(cell:Vector3i,kind:int,deposit:bool,amount:int,source:Vector3i=Vector3i(0,-999,0),hotbar_source:int=0,target:Vector3i=Vector3i(0,-999,0),target_slot:int=-1,source_slot:int=-1,bag_source:int=-1,bag_target:int=-1)->void:
	if not ready_for_play:return
	if hosting:_apply_chest_transfer(1,cell,kind,deposit,amount,source,hotbar_source,target,target_slot,source_slot,bag_source,bag_target)
	else:_chest_request.rpc_id(1,cell,kind,deposit,amount,source,hotbar_source,target,target_slot,source_slot,bag_source,bag_target)

@rpc("any_peer","call_remote","reliable")
func _chest_request(cell:Vector3i,kind:int,deposit:bool,amount:int,source:Vector3i,hotbar_source:int=0,target:Vector3i=Vector3i(0,-999,0),target_slot:int=-1,source_slot:int=-1,bag_source:int=-1,bag_target:int=-1)->void:
	if multiplayer.is_server():_apply_chest_transfer(multiplayer.get_remote_sender_id(),cell,kind,deposit,amount,source,hotbar_source,target,target_slot,source_slot,bag_source,bag_target)

func _apply_chest_transfer(id:int,cell:Vector3i,kind:int,deposit:bool,amount:int,source:Vector3i=Vector3i(0,-999,0),hotbar_source:int=0,target:Vector3i=Vector3i(0,-999,0),target_slot:int=-1,source_slot:int=-1,bag_source:int=-1,bag_target:int=-1)->void:
	if not participants.has(id) or not inventories.has(id) or save_failed or session_ending or not _chest_reach(id,cell) or not _rate_limit(id) or game.block_at(cell)!=30 or kind not in ITEMS or kind in STORE.TOOL_IDS or amount<1 or amount>STORE.CHEST_STACK:return
	if hotbar_source<0 or hotbar_source>6 or target_slot<-1 or source_slot<-1:return
	if cell in chest_break_invalidated.get(id,[]):return
	var group:=_chest_cells(cell)
	if deposit:
		for p:Vector3i in group:
			if _chest_slots_at(p).size()>STORE.CHEST_SLOTS:return
		if target_slot>=0:
			if target not in group or target_slot>=STORE.CHEST_SLOTS:return
			group=[target]
	elif source.y!=-999:
		if source not in group:return
		group=[source]
	elif source_slot>=0:return
	var own:=int(inventories[id].get(kind,0))
	var layout:=_profile_hotbar(id)
	if hotbar_source>0:
		if not deposit or int(layout["slots"][hotbar_source-1])!=kind:return
		own=int(layout["amounts"][hotbar_source-1])
	elif deposit:
		own=int(layout["backpack"].get(kind,0))
		if bag_source>=0:
			if bag_source>=layout["bag_rows"].size() or int(layout["bag_rows"][bag_source][0])!=kind:return
			own=int(layout["bag_rows"][bag_source][1])
	var requested:=mini(own,amount) if deposit else mini(_inventory_room(id,kind),amount)
	if not deposit and bag_target>=0:
		if bag_target>=STORE.INVENTORY_SLOTS or layout["bag_rows"].size()>STORE.INVENTORY_SLOTS:return
		var row:Array=layout["bag_rows"][bag_target]
		if int(row[0]) not in [0,kind]:return
		requested=mini(requested,STORE.inventory_stack_size(kind)-int(row[1]))
	var moved:=0
	var changes:Dictionary={}
	var new_records:=0
	for p:Vector3i in group:
		var rows:=_chest_slots_at(p)
		if deposit and not shared_chests.has(p) and shared_chests.size()+new_records>=STORE.MAX_CHESTS:continue
		var change:=CHEST_LAYOUT.deposit(rows,kind,requested-moved,[],target_slot) if deposit else CHEST_LAYOUT.withdraw(rows,kind,requested-moved,0,source_slot)
		if change.is_empty():continue
		if deposit and not shared_chests.has(p):new_records+=1
		changes[p]=change["rows"]
		moved+=int(change["moved"])
		if moved>=requested:break
	if moved<=0 or not _stock_add(id,kind,-moved if deposit else moved,false,false,hotbar_source,bag_source,bag_target):return
	for p:Vector3i in changes:_publish_chest_slots(p,changes[p])
	_send_stock(id)

func request_chest_hotbar_exchange(cell:Vector3i,chest_cell:Vector3i,chest_index:int,hot_slot:int,from_hot:bool,expected_chest:Array,expected_hot:Array)->bool:
	if not ready_for_play or hotbar_pending:return false
	if hosting:return _apply_chest_hotbar_exchange(1,cell,chest_cell,chest_index,hot_slot,from_hot,expected_chest,expected_hot)
	_chest_hotbar_exchange_request.rpc_id(1,cell,chest_cell,chest_index,hot_slot,from_hot,expected_chest,expected_hot)
	return true

@rpc("any_peer","call_remote","reliable")
func _chest_hotbar_exchange_request(cell:Vector3i,chest_cell:Vector3i,chest_index:int,hot_slot:int,from_hot:bool,expected_chest:Array,expected_hot:Array)->void:
	if multiplayer.is_server():_apply_chest_hotbar_exchange(multiplayer.get_remote_sender_id(),cell,chest_cell,chest_index,hot_slot,from_hot,expected_chest,expected_hot)

func _apply_chest_hotbar_exchange(id:int,cell:Vector3i,chest_cell:Vector3i,chest_index:int,hot_slot:int,from_hot:bool,expected_chest:Array,expected_hot:Array)->bool:
	if not participants.has(id) or not inventories.has(id) or save_failed or session_ending or game.block_at(cell)!=30 or not _chest_reach(id,cell) or not _rate_limit(id):return false
	if chest_cell not in _chest_cells(cell) or cell in chest_break_invalidated.get(id,[]) or chest_cell in chest_break_invalidated.get(id,[]):return false
	if expected_chest.size()!=3 or expected_hot.size()!=3:return false
	var layout:=_profile_hotbar(id,false);var rows:=_chest_slots_at(chest_cell)
	var record:Dictionary=profiles[participants[id]]
	var plan:=STORE.chest_hotbar_exchange(inventories[id],layout,STORE.tools_from_rows(record.get("tools",[])),rows,chest_index,hot_slot,from_hot,expected_chest,expected_hot,false)
	if plan.is_empty():return false
	if not shared_chests.has(chest_cell) and shared_chests.size()>=STORE.MAX_CHESTS and not CHEST_LAYOUT.counts(plan["rows"]).is_empty():return false
	# Count-only LAN storage continues rejecting durable tools. Both physical
	# records commit together, without awaiting any peer or touching the bag.
	inventories[id]=plan["inventory"]
	record["inventory"]=STORE.inventory_rows(inventories[id]);record["slots"]=plan["slots"];record["hotbar_amounts"]=plan["amounts"];record["backpack_slots"]=plan["bag_rows"]
	_publish_chest_slots(chest_cell,plan["rows"])
	_send_stock(id)
	return true

func request_chest_bag_swap(cell:Vector3i,chest_cell:Vector3i,chest_index:int,bag_index:int,from_bag:bool,kind:int,amount:int)->void:
	if not ready_for_play:return
	if hosting:_apply_chest_bag_swap(1,cell,chest_cell,chest_index,bag_index,from_bag,kind,amount)
	else:_chest_bag_swap_request.rpc_id(1,cell,chest_cell,chest_index,bag_index,from_bag,kind,amount)

@rpc("any_peer","call_remote","reliable")
func _chest_bag_swap_request(cell:Vector3i,chest_cell:Vector3i,chest_index:int,bag_index:int,from_bag:bool,kind:int,amount:int)->void:
	if multiplayer.is_server():_apply_chest_bag_swap(multiplayer.get_remote_sender_id(),cell,chest_cell,chest_index,bag_index,from_bag,kind,amount)

func _apply_chest_bag_swap(id:int,cell:Vector3i,chest_cell:Vector3i,chest_index:int,bag_index:int,from_bag:bool,kind:int,amount:int)->bool:
	if not participants.has(id) or save_failed or session_ending or game.block_at(cell)!=30 or not _chest_reach(id,cell) or not _rate_limit(id):return false
	if chest_cell not in _chest_cells(cell) or chest_index<0 or chest_index>=STORE.CHEST_SLOTS or bag_index<0 or bag_index>=STORE.INVENTORY_SLOTS:return false
	var layout:=_profile_hotbar(id);var rows:=_chest_slots_at(chest_cell);var bag_rows:Array=layout["bag_rows"]
	if rows.size()>STORE.CHEST_SLOTS or bag_rows.size()>STORE.INVENTORY_SLOTS:return false
	var bag:Array=bag_rows[bag_index];var chest:Array=rows[chest_index]
	var bk:=int(bag[0]);var ck:=int(chest[0]);var bn:=int(bag[1]);var cn:=int(chest[1])
	if bk==ck or bk not in ITEMS or ck not in ITEMS or bk in STORE.TOOL_IDS or ck in STORE.TOOL_IDS:return false
	var origin:Array=bag if from_bag else chest
	if int(origin[0])!=kind or int(origin[1])!=amount:return false
	var trial:Dictionary=inventories[id].duplicate()
	trial[bk]=int(trial.get(bk,0))-bn
	if int(trial[bk])<0:return false
	if int(trial[bk])==0:trial.erase(bk)
	trial[ck]=int(trial.get(ck,0))+cn
	if int(trial[ck])>STORE.MAX_STOCK:return false
	var next_bag:=bag_rows.duplicate(true);next_bag[bag_index]=[ck,cn]
	var next_chest:=rows.duplicate(true);next_chest[chest_index]=[bk,bn,0]
	if not STORE.BAG.matches(next_bag,STORE.hotbar_backpack(trial,layout["slots"],layout["amounts"])):return false
	# No yield: both records mutate atomically, and the host owns all stock.
	inventories[id]=trial
	var record:Dictionary=profiles[participants[id]]
	record["inventory"]=STORE.inventory_rows(trial);record["backpack_slots"]=next_bag
	_publish_chest_slots(chest_cell,next_chest);_send_stock(id)
	return true

func request_chest_reposition(cell:Vector3i,source:Vector3i,source_slot:int,target:Vector3i,target_slot:int,kind:int,amount:int)->void:
	if not ready_for_play:return
	if hosting:_apply_chest_reposition(1,cell,source,source_slot,target,target_slot,kind,amount)
	else:_chest_reposition_request.rpc_id(1,cell,source,source_slot,target,target_slot,kind,amount)

@rpc("any_peer","call_remote","reliable")
func _chest_reposition_request(cell:Vector3i,source:Vector3i,source_slot:int,target:Vector3i,target_slot:int,kind:int,amount:int)->void:
	if multiplayer.is_server():_apply_chest_reposition(multiplayer.get_remote_sender_id(),cell,source,source_slot,target,target_slot,kind,amount)

func _apply_chest_reposition(id:int,cell:Vector3i,source:Vector3i,source_slot:int,target:Vector3i,target_slot:int,kind:int,amount:int)->bool:
	if not participants.has(id) or save_failed or session_ending or game.block_at(cell)!=30 or not _chest_reach(id,cell) or not _rate_limit(id) or kind not in ITEMS or kind in STORE.TOOL_IDS:return false
	if cell in chest_break_invalidated.get(id,[]):return false
	var group:=_chest_cells(cell)
	if source not in group or target not in group:return false
	var change:=CHEST_LAYOUT.reposition(_chest_slots_at(source),source_slot,_chest_slots_at(target),target_slot,source==target,kind,amount)
	if change.is_empty():return false
	# Both halves are planned before one authority mutation. No yield or
	# second inventory operation may interleave with this swap.
	var resulting_count:=shared_chests.size()
	for p:Vector3i in ([source] if source==target else [source,target]):
		var rows:Array=change["source"] if p==source else change["target"]
		if shared_chests.has(p) and CHEST_LAYOUT.occupied(rows)==0:resulting_count-=1
		elif not shared_chests.has(p) and CHEST_LAYOUT.occupied(rows)>0:resulting_count+=1
	if resulting_count>STORE.MAX_CHESTS:return false
	_publish_chest_slots(source,change["source"])
	if target!=source:_publish_chest_slots(target,change["target"])
	return true

func _publish_chest_slots(cell:Vector3i,slots:Array)->void:
	var rows:=STORE.inventory_rows(CHEST_LAYOUT.counts(slots))
	_chest_sync(cell,rows,slots)
	for peer:int in participants:
		if peer!=1:_chest_sync.rpc_id(peer,cell,rows,slots)

@rpc("authority","call_remote","reliable")
func _chest_sync(cell:Vector3i,rows:Array,slots:Array=[])->void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected):return
	var items:=STORE.inventory_from_rows(rows)
	if items.is_empty():
		shared_chests.erase(cell);shared_chest_slots.erase(cell)
	else:
		shared_chests[cell]=items
		shared_chest_slots[cell]=CHEST_LAYOUT.reconcile(items,slots)
	if game.has_method("lan_apply_chest_state"):
		if game.has_method("chest_slots_at"):game.lan_apply_chest_state(cell,rows,shared_chest_slots.get(cell,[]))
		else:game.lan_apply_chest_state(cell,rows) # isolated legacy test facade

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
			_stock_add(id,raw,1,true)
			return
		FURNACE_QUEUE.deposit(next,FURNACE_QUEUE.RAW,raw,1)
		if needs_fuel: FURNACE_QUEUE.deposit(next,FURNACE_QUEUE.FUEL,fuel,1)
		_broadcast_furnace(cell,next)
	else:
		_change_furnace_stack(id,cell,FURNACE_QUEUE.RESULT,false,0,FURNACE_QUEUE.LIMIT)
		return
	_send_stock(id)

func request_furnace_transfer(cell: Vector3i,slot: int,deposit: bool,kind: int,amount: int,serial:int,hotbar_source:int=0,bag_source:int=-1,bag_target:int=-1)->void:
	if not ready_for_play: return
	if hosting: _apply_furnace_transfer(1,cell,slot,deposit,kind,amount,serial,hotbar_source,bag_source,bag_target)
	else: _furnace_transfer_request.rpc_id(1,cell,slot,deposit,kind,amount,serial,hotbar_source,bag_source,bag_target)

@rpc("any_peer","call_remote","reliable")
func _furnace_transfer_request(cell: Vector3i,slot: int,deposit: bool,kind: int,amount: int,serial:int,hotbar_source:int=0,bag_source:int=-1,bag_target:int=-1)->void:
	if multiplayer.is_server(): _apply_furnace_transfer(multiplayer.get_remote_sender_id(),cell,slot,deposit,kind,amount,serial,hotbar_source,bag_source,bag_target)

func _apply_furnace_transfer(id: int,cell: Vector3i,slot: int,deposit: bool,kind: int,amount: int,serial:int,hotbar_source:int=0,bag_source:int=-1,bag_target:int=-1)->void:
	if not participants.has(id): return
	var ok:=false
	var previous: Dictionary=furnace_request_seen.get(id,{})
	# Retransmitted or stale UI serials never mutate inventory twice.
	if serial>0 and serial<2000000000 and serial>int(previous.get("serial",0)):
		if _within_reach(id,cell) and game.block_at(cell)==31 and _rate_limit(id):
			ok=_change_furnace_stack(id,cell,slot,deposit,kind,amount,hotbar_source,bag_source,bag_target)
		furnace_request_seen[id]={"serial":serial,"cell":cell,"ok":ok}
	elif serial==int(previous.get("serial",0)) and cell==previous.get("cell"):
		ok=bool(previous.get("ok",false))
	if id==1: _furnace_transfer_response(cell,serial,ok)
	else: _furnace_transfer_response.rpc_id(id,cell,serial,ok)

@rpc("authority","call_remote","reliable")
func _furnace_transfer_response(cell: Vector3i,serial: int,ok: bool) -> void:
	if game.has_method("lan_furnace_transfer_result"): game.lan_furnace_transfer_result(cell,serial,ok)

func _change_furnace_stack(id:int,cell:Vector3i,slot:int,deposit:bool,kind:int,amount:int,hotbar_source:int=0,bag_source:int=-1,bag_target:int=-1)->bool:
	if amount<1 or amount>FURNACE_QUEUE.LIMIT or slot not in [FURNACE_QUEUE.RAW,FURNACE_QUEUE.FUEL,FURNACE_QUEUE.RESULT]: return false
	if not shared_furnaces.has(cell) and (not deposit or shared_furnaces.size()>=STORE.MAX_FURNACES): return false
	var current: Dictionary=shared_furnaces.get(cell,FURNACE_QUEUE.blank())
	var next: Dictionary=current.duplicate(true)
	var inv: Dictionary=inventories[id]
	if deposit:
		if slot==FURNACE_QUEUE.RESULT or kind not in STORE.ITEMS: return false
		var layout:=_profile_hotbar(id)
		var owned:=int(layout["backpack"].get(kind,0))
		if bag_source>=0:
			if bag_source>=layout["bag_rows"].size() or int(layout["bag_rows"][bag_source][0])!=kind:return false
			owned=int(layout["bag_rows"][bag_source][1])
		if hotbar_source>0:
			if hotbar_source>6 or int(layout["slots"][hotbar_source-1])!=kind:return false
			owned=int(layout["amounts"][hotbar_source-1])
		var moved:=FURNACE_QUEUE.deposit(next,slot,kind,mini(amount,owned))
		if moved<=0 or not _stock_add(id,kind,-moved,false,false,hotbar_source,bag_source): return false
	else:
		var item:=FURNACE_QUEUE.slot_kind(next,slot)
		if item==0: return false
		var allowed:=mini(amount,_inventory_room(id,item))
		if bag_target>=0:
			var layout:=_profile_hotbar(id)
			if bag_target>=STORE.INVENTORY_SLOTS or layout["bag_rows"].size()>STORE.INVENTORY_SLOTS:return false
			var row:Array=layout["bag_rows"][bag_target]
			if int(row[0]) not in [0,item]:return false
			allowed=mini(allowed,STORE.inventory_stack_size(item)-int(row[1]))
		var moved:=FURNACE_QUEUE.withdraw(next,slot,allowed)
		if moved.y<=0 or not _stock_add(id,moved.x,moved.y,false,false,0,-1,bag_target):return false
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
	if not STORE.valid_water_rows(custom,removed,terrain_generation,terrain_seed if terrain_generation in [5,6,7,8,9,10,11,12] else 0): return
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
			var source:=_selected_source(id,kind)
			var use_index:=maxi(0,STORE.hotbar_tool_index(record.get("slots",[]),source,kind))
			var remaining:=int(uses[use_index])-(0 if collect else 1) if use_index<uses.size() else -1
			var dest: Array=tools.get(opposite,[])
			game.ensure_dynamic_tree(game.sector_at(cell))
			var offset: Vector3=eye_offsets.get(id,Vector3(0,1.52,0))
			var eye:Vector3=positions[id]+offset
			if remaining>=0 and not uses.is_empty() and uses.size()==int(inv.get(kind,0)) and dest.size()==int(inv.get(opposite,0)) and (remaining==0 or dest.size()<STORE.MAX_TOOL_STACK) and game.lan_bucket_reachable(eye,cell) and game.bucket_water_edit(cell,collect):
				uses.pop_at(use_index)
				if source>0:
					record["slots"][source-1]=0
					record["hotbar_amounts"][source-1]=0
				if uses.is_empty():
					tools.erase(kind)
					inv.erase(kind)
				else:
					tools[kind]=uses
					inv[kind]=uses.size()
				if remaining>0:
					if source>0:
						record["slots"][source-1]=opposite
						record["hotbar_amounts"][source-1]=1
						dest.insert(STORE.hotbar_tool_index(record["slots"],source,opposite),remaining)
					else:dest.append(remaining)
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

# Only authoritative callers use this after reserving ground-drop capacity.
func _detach_wall_sign(cell:Vector3i)->void:
	if not hosting or game.block_at(cell)!=57 or not STORE.wall_sign_mount(int(orientations.get(cell,0))):return
	_broadcast_sign(cell,"")
	_commit_structure_rows([[cell,0,-1]],0,57,0)
	_spawn_ground_materials(cell,[57])

func _detach_rug(cell:Vector3i)->void:
	if not hosting or game.block_at(cell)!=STORE.RABBIT_RUG:return
	_apply_block(cell,0,0,STORE.RABBIT_RUG,0)
	for peer:int in participants:
		if peer!=1:_commit_block.rpc_id(peer,cell,0,0,STORE.RABBIT_RUG,0)
	_spawn_ground_materials(cell,[STORE.RABBIT_RUG])

# Atomic, authority-only gravity transaction. No block-request RPC and no
# stock/drop conversion: moving a sand voxel is not mining or placing it.
func commit_sand_move(source:Vector3i,destination:Vector3i) -> bool:
	if not hosting or not ready_for_play or save_failed or session_ending or not _room_for_edits([source,destination]): return false
	if source==destination or source.x!=destination.x or source.z!=destination.z or destination.y>=source.y: return false
	if game.solid_at(source)!=46 or game.solid_at(destination)!=0 or game.sand_target(source)!=destination or not game.sand_path_clear(source,destination): return false
	var rugs:Array[Vector3i]=[]
	for p:Vector3i in [source+Vector3i.UP,destination]:
		if game.block_at(p)==STORE.RABBIT_RUG and p not in rugs:rugs.append(p)
	if not rugs.is_empty():
		if not _can_spawn_ground(rugs.size()):return false
		for p:Vector3i in rugs:_detach_rug(p)
	for cell:Vector3i in [source,destination]: recent_placements.erase(cell)
	for peer:int in mine_tickets.keys():
		if mine_tickets[peer]["cell"] in [source,destination]:
			var stale:Dictionary=mine_tickets[peer]
			mine_tickets.erase(peer)
			_send_mining_feedback(peer,int(stale["serial"]),"changed")
	game.sand_apply_final(source,destination)
	for peer:int in participants:
		if peer!=1: _sand_move_sync.rpc_id(peer,source,destination)
	return true

@rpc("authority","call_remote","reliable")
func _sand_move_sync(source:Vector3i,destination:Vector3i) -> void:
	if hosting or not ready_for_play or not terrain_descriptor_received or terrain_descriptor_rejected: return
	if not STORE.valid_cell(source.x,source.y,source.z) or not STORE.valid_cell(destination.x,destination.y,destination.z) or source.x!=destination.x or source.z!=destination.z or destination.y>=source.y: return
	if game.has_method("sand_apply_final"): game.sand_apply_final(source,destination)

@rpc("authority","call_remote","reliable")
func _commit_block(cell: Vector3i,kind: int,id: int,stock_kind: int,delta: int) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	_apply_block(cell,kind,id,stock_kind,delta)

func _apply_block(cell: Vector3i,kind: int,id: int,stock_kind: int,delta: int) -> void:
	if hosting:
		recent_placements.erase(cell)
		for peer: int in mine_tickets.keys():
			if mine_tickets[peer]["cell"]==cell:
				var stale:Dictionary=mine_tickets[peer]
				mine_tickets.erase(peer)
				_send_mining_feedback(peer,int(stale["serial"]),"changed")
	game.ensure_dynamic_tree(game.sector_at(cell))
	var old:int=game.block_at(cell)
	var old_chest_pair:=STORE.chest_pair(cell,game.block_at,orientations) if old==30 else cell
	if kind==0 and old==30:
		if hosting:
			var old_group:=_chest_cells(cell)
			for viewer:int in chest_viewers.keys():
				if chest_viewers[viewer] not in old_group:continue
				var blocked:Array=chest_break_invalidated.get(viewer,[])
				for p:Vector3i in old_group:
					if p not in blocked:blocked.append(p)
				chest_break_invalidated[viewer]=blocked
				_set_chest_viewer(viewer,cell,false)
		if game.has_method("lan_close_broken_chest"):game.lan_close_broken_chest(cell,old_chest_pair)
		shared_chests.erase(cell)
		shared_chest_slots.erase(cell)
		_set_turn(cell,-1)
	if kind==0 and old in [31,32]: _set_turn(cell,-1)
	if kind!=0 and game.has_method("lan_displace_water_source"): game.lan_displace_water_source(cell)
	game.changes[cell]=kind
	# This path runs exactly once for each participant on an accepted
	# ordinary block break. Automatic terrain edits carry actor ID zero.
	if id>0 and kind==0 and old not in [0,7] and game.has_method("play_break_sfx"):
		game.play_break_sfx(old,cell)
	if hosting and game.has_method("lan_queue_grass_after_edit"): game.lan_queue_grass_after_edit(cell)
	if kind==0 and game.has_method("lan_clear_blocked_placement"): game.lan_clear_blocked_placement(cell)
	if delta<0 and kind!=old and kind not in [0,7,32,STORE.RABBIT_RUG] and game.has_method("lan_resolve_new_blocks"): game.lan_resolve_new_blocks([cell],kind in [1,2,3,5,6,10,15,40,41,46,47,65]+SPECIES.EXTRA_FULL_BLOCKS)
	if hosting and kind==0 and game.has_method("lan_queue_tree_decay_after_edit"): game.lan_queue_tree_decay_after_edit(cell)
	if kind==0:
		shared_chest_slots.erase(cell)
		if game.has_method("lan_chest_removed"):game.lan_chest_removed(cell)
	if game.has_method("lan_update_torch_cell"): game.lan_update_torch_cell(cell,kind)
	game.rebuild_around(cell)
	if old_chest_pair!=cell: game.rebuild_around(old_chest_pair)
	if id==multiplayer.get_unique_id():
		if delta!=0: game.change_stock(stock_kind,delta)
		game.hit_text="LAN: colocou bloco." if delta<0 else "LAN: quebrou "+game.item_name(stock_kind)+". Recolha no chão."
		game.hud_update()

# Shared cooking recipes; no platform-specific inventory shortcut.
static func cooking_preview(cells:Array)->Vector2i:
	if cells.size() not in [4,9]:return Vector2i.ZERO
	if cells.size()==9 and cells==[0,10,0,0,10,0,0,10,0]:return Vector2i(73,1)
	if cells.count(73)==1 and cells.count(45)==1 and cells.count(61)==1 and cells.count(0)==cells.size()-3:return Vector2i(74,1)
	return Vector2i.ZERO

static func rug_preview(cells:Array)->bool:
	if cells.size()!=9 or cells.count(66)!=2 or cells.count(0)!=7:return false
	for y in range(3):
		for x in range(2):
			if cells[y*3+x]==66 and cells[y*3+x+1]==66:return true
	return false

static func craft_preview(cells: Array) -> Vector2i:
	if cells.size() not in [4,9]:return Vector2i.ZERO
	for kind in cells:
		if not STORE.whole(kind,0,STORE.MAX_ITEM_KIND):return Vector2i.ZERO
	# Logs preserve species; no conversion to generic oak.
	for raw:int in SPECIES.WOODS:
		if cells.count(raw)==1 and cells.count(0)==cells.size()-1:
			return Vector2i(SPECIES.PLANKS[SPECIES.species_of(raw)],4)
	var normalized:Array=[]
	for kind:int in cells:normalized.append(SPECIES.canonical_material(kind))
	var result:=_craft_preview_generic(normalized)
	# A plain door has one species. Mixed wood still works for generic
	# tools/furniture but may not silently turn into an oak door.
	if result.x==24:
		for plank:int in SPECIES.PLANKS:
			if cells.count(plank)==6:return Vector2i(SPECIES.door_for_species(SPECIES.species_of(plank)),result.y)
		return Vector2i.ZERO
	return result

static func _craft_preview_generic(cells:Array)->Vector2i:
	var n:=cells.size()
	if n!=4 and n!=9: return Vector2i.ZERO
	if n==9:
		if rug_preview(cells):return Vector2i(STORE.RABBIT_RUG,1)
		if cells in STORE.WINDOW_DOOR_PATTERNS:return Vector2i(STORE.WINDOW_DOOR,1)
		if cells in [[10,10,0,0,11,0,0,11,0],[0,10,10,0,11,0,0,11,0]]:return Vector2i(76,1)
		for k:int in WOLF.ITEMS:
			if cells==WOLF.PATTERNS[k]:return Vector2i(k,1)
		for k:int in EQUIP.IRON:
			if cells==EQUIP.IRON_PATTERNS[k]:return Vector2i(k,1)
		for k:int in STORE.RANGED_PATTERNS:
			if cells==STORE.RANGED_PATTERNS[k]:return Vector2i(k,4 if k==56 else 1)
	var cols:=2 if n==4 else 3
	var filled:=0
	var wood:=0
	var planks:=0
	var sticks:=0
	var stones:=0
	var fuel_items:=0
	for kind in cells:
		if not STORE.whole(kind,0,STORE.MAX_ITEM_KIND): return Vector2i.ZERO
		if int(kind)==0: continue
		filled+=1
		if int(kind)==5: wood+=1
		if int(kind)==10: planks+=1
		if int(kind)==11: sticks+=1
		if int(kind)==3: stones+=1
		if int(kind) in [36,40]: fuel_items+=1
	var cooking:=cooking_preview(cells)
	if cooking.x!=0:return cooking
	if filled==1 and wood==1: return Vector2i(10,4)
	if filled==1 and stones==1: return Vector2i(46,2)
	if n==4 and filled==3 and planks==3:return Vector2i(12,1)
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
	if n==9 and filled==6 and planks==3:
		for material: int in [65,66,6]:
			for row in range(2):
				var off:=row*3
				if cells.slice(off,off+6)==[material,material,material,10,10,10]: return Vector2i(STORE.BED_LEATHER if material==66 else STORE.BED_HAY,1)
	if n==9 and filled==6 and planks==6:
		if cells in [[10,0,0,10,10,0,10,10,10],[0,0,10,0,10,10,10,10,10]]:return Vector2i(35,4)
		for col in range(2):
			if cells[col]==10 and cells[col+1]==10 and cells[col+3]==10 and cells[col+4]==10 and cells[col+6]==10 and cells[col+7]==10: return Vector2i(24,1)
	if n==9 and filled==6 and planks==2 and sticks==4:
		for row in range(2):
			var off:=row*3
			if cells.slice(off,off+6)==[11,10,11,11,10,11]: return Vector2i(27,1)
	if n==9 and filled==8 and planks==8 and cells[4]==0: return Vector2i(30,1)
	if n==9 and filled==8 and stones==8 and cells[4]==0: return Vector2i(31,1)
	if n==9 and filled==9 and cells.count(59)==9: return Vector2i(65,1)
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
	if n==9 and filled==7 and sticks==7 and cells[1]==0 and cells[7]==0:return Vector2i(29,3)
	if n==9 and filled==7 and planks==6 and sticks==1 and cells==[10,10,10,10,10,10,0,11,0]: return Vector2i(57,3)
	if n==9 and cells==[43,43,43,0,11,0,0,11,0]:return Vector2i(72,1)
	if n==9:
		for material: int in [10,3]:
			var stone:=material==3
			var material_count:=stones if stone else planks
			if filled==3 and material_count==2 and sticks==1:
				for col in range(3):
					if cells[col]==material and cells[col+3]==material and cells[col+6]==11:return Vector2i(23 if stone else 16,1)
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

func request_craft(cells: Array,batches: int=1,bench:Vector3i=Vector3i(0,-999,0),debits:Array=[],bag_debits:Array=[])->void:
	if not ready_for_play or craft_pending: return
	craft_pending=true
	if hosting: _apply_craft(1,cells,batches,bench,false,debits,bag_debits)
	else: _craft_request.rpc_id(1,cells,batches,bench,debits,bag_debits)

@rpc("any_peer","call_remote","reliable")
func _craft_request(cells: Array,batches: int,bench:Vector3i=Vector3i(0,-999,0),debits:Array=[],bag_debits:Array=[])->void:
	if multiplayer.is_server(): _apply_craft(multiplayer.get_remote_sender_id(),cells,batches,bench,false,debits,bag_debits)

# Book bulk is distinct from the ordinary 1..64 reserved-grid batches. The
# host recomputes the maximum from its own stock and validates the bench.
func request_book_craft(cells: Array,bench: Vector3i) -> void:
	if not ready_for_play or craft_pending: return
	craft_pending=true
	if hosting: _apply_craft(1,cells,0,bench,true)
	else: _book_craft_request.rpc_id(1,cells,bench)

@rpc("any_peer","call_remote","reliable")
func _book_craft_request(cells: Array,bench: Vector3i) -> void:
	if multiplayer.is_server(): _apply_craft(multiplayer.get_remote_sender_id(),cells,0,bench,true)

func _apply_craft(id: int,cells: Array,batches: int=1,bench: Vector3i=Vector3i(0,-999,0),maximum:bool=false,debits:Array=[],bag_debits:Array=[])->void:
	if not inventories.has(id): return
	var recipe:=craft_preview(cells)
	var result: Dictionary=inventories[id].duplicate()
	var layout:=_profile_hotbar(id)
	var permitted:=recipe.x!=0 and _rate_limit(id)
	if recipe.x in EQUIP.ITEMS or recipe.x in [16,23,29,35,54,55,56,76,STORE.WINDOW_DOOR,STORE.RABBIT_RUG]+SPECIES.EXTRA_DOORS:permitted=permitted and cells.size()==9 and _within_reach(id,bench) and game.block_at(bench)==15
	if maximum:
		permitted=permitted and cells.size()==9 and _within_reach(id,bench) and game.block_at(bench)==15
		batches=0
		if permitted:
			var per_lot:Dictionary={}
			for kind in cells:
				if int(kind)!=0: per_lot[int(kind)]=int(per_lot.get(int(kind),0))+1
			batches=STORE.inventory_recipe_limit(result,per_lot,recipe.x,recipe.y,1664,layout["slots"],layout["amounts"],layout["bag_rows"])
	var ok:=permitted and batches>=1 and (maximum or batches<=64)
	var produced:=recipe.y*batches if ok else 0
	var debit_layout:Dictionary={}
	var bag_plan:Dictionary={}
	if ok:
		var needed: Dictionary={}
		for kind in cells:
			if int(kind)!=0: needed[int(kind)]=int(needed.get(int(kind),0))+batches
		for kind: int in needed:
			if int(result.get(kind,0))<int(needed[kind]):
				ok=false
				break
		if ok:
			debit_layout=STORE.hotbar_debit_plan(result,layout["slots"],layout["amounts"],needed,debits)
			ok=not debit_layout.is_empty()
		if ok:
			bag_plan=STORE.physical_craft_bag_debits(layout["bag_rows"],needed,debits,bag_debits)
			ok=not bag_plan.is_empty()
		if ok:
			for kind: int in needed: result[kind]=int(result.get(kind,0))-int(needed[kind])
		if int(result.get(recipe.x,0))+produced>(STORE.MAX_TOOL_STACK if recipe.x in STORE.TOOL_IDS else STORE.MAX_STOCK): ok=false
		if ok:
			var trial:=result.duplicate()
			trial[recipe.x]=int(trial.get(recipe.x,0))+produced
			if not STORE.inventory_layout_fits(trial,debit_layout["slots"],debit_layout["amounts"],bag_plan["rows"]):ok=false
	if ok:
		result[recipe.x]=int(result.get(recipe.x,0))+produced
		inventories[id]=result
		profiles[participants[id]]["slots"]=debit_layout["slots"]
		profiles[participants[id]]["hotbar_amounts"]=debit_layout["amounts"]
		profiles[participants[id]]["backpack_slots"]=bag_plan["rows"]
		profiles[participants[id]]["inventory"]=STORE.inventory_rows(result)
		if recipe.x in STORE.TOOL_IDS:
			var tools:=STORE.tools_from_rows(profiles[participants[id]].get("tools",[]))
			var uses: Array=tools.get(recipe.x,[])
			for i in range(batches): uses.append(STORE.tool_max(recipe.x))
			tools[recipe.x]=uses
			profiles[participants[id]]["tools"]=STORE.tool_rows(tools)
	var rows:=STORE.inventory_rows(inventories[id])
	var final_layout:=_profile_hotbar(id)
	if id==1: _craft_response(ok,recipe.x,produced if ok else 0,batches if ok else 0,rows,final_layout["slots"],final_layout["amounts"],debits,final_layout["bag_rows"],bag_debits)
	else: _craft_response.rpc_id(id,ok,recipe.x,produced if ok else 0,batches if ok else 0,rows,final_layout["slots"],final_layout["amounts"],debits,final_layout["bag_rows"],bag_debits)
	if ok and recipe.x in STORE.TOOL_IDS: _send_tools(id)

@rpc("authority","call_remote","reliable")
func _craft_response(ok: bool,kind: int,amount: int,batches: int,rows: Array,slots:Array=[],amounts:Array=[],debits:Array=[],bag_rows:Array=[],bag_debits:Array=[])->void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	craft_pending=false
	if game.has_method("lan_craft_batch_result"):
		if game.has_method("inventory_cell_rows"):game.lan_craft_batch_result(ok,kind,amount,batches,rows,slots,amounts,debits,bag_rows,bag_debits)
		else:game.lan_craft_batch_result(ok,kind,amount,batches,rows,slots,amounts,debits)
	else:
		game.lan_apply_inventory(rows)
		game.lan_craft_result(ok,kind,amount)

@rpc("authority","call_remote","reliable")
func _tree_snapshot(planted:Array,plants:Array) -> void:
	if hosting or ready_for_play or not terrain_descriptor_received or terrain_descriptor_rejected: return
	if STORE.valid_sapling_rows(plants,planted) and game.has_method("lan_apply_planted_rows"):
		game.lan_apply_planted_rows(planted,plants)

func request_sapling(planting:bool,cell:Vector3i,kind:int=9) -> void:
	if not ready_for_play: return
	if hosting: _apply_sapling(1,planting,cell,kind)
	else: _sapling_request.rpc_id(1,planting,cell,kind)

@rpc("any_peer","call_remote","reliable")
func _sapling_request(planting:bool,cell:Vector3i,kind:int=9) -> void:
	if multiplayer.is_server(): _apply_sapling(multiplayer.get_remote_sender_id(),planting,cell,kind)

func _apply_sapling(id:int,planting:bool,cell:Vector3i,kind:int=9) -> void:
	if not game.has_method("lan_can_plant_sapling") or not _within_reach(id,cell) or not _rate_limit(id): return
	if planting:
		var species:=SPECIES.SAPLINGS.find(kind)
		if species<0 or (species>0 and _selected_source(id,kind)==0) or game.plantings.size()>=STORE.MAX_SAPLINGS or not game.lan_can_plant_sapling(cell,species): return
		if not _stock_add(id,kind,-1,false,false,_selected_source(id,kind)): return
		_send_sapling(cell,25.0,[],species)
		_send_stock(id)
	elif game.plantings.has(cell) and _can_spawn_ground(1):
		var detached:int=game.sapling_kind(cell)
		_send_sapling(cell,-1.0)
		_spawn_ground_materials(cell,[detached])

func _send_sapling(cell:Vector3i,state:float,shape:Array=[],species:int=-1) -> void:
	if species<0:species=SPECIES.SAPLINGS.find(game.sapling_kind(cell))
	_sapling_state(cell,state,shape,species)
	for peer:int in participants:
		if peer!=1:_sapling_state.rpc_id(peer,cell,state,shape,species)

@rpc("authority","call_remote","reliable")
func _sapling_state(cell:Vector3i,state:float,shape:Array=[],species:int=0) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	if species not in [0,1,2] or not STORE.valid_cell(cell.x,cell.y,cell.z) or cell.y>=18 or not is_finite(state) or (state<0.0 and state not in [-1.0,-2.0]) or state>25.0: return
	if state==-2.0 and not STORE.TREE_LOOT.valid_dense_canopy(Vector2i(cell.x,cell.z),cell.y,shape,species):return
	if game.has_method("lan_apply_sapling_state"):game.lan_apply_sapling_state(cell,state,shape,species)

func _advance_saplings(dt:float) -> void:
	if not hosting or save_failed or not game.has_method("lan_tree_space_free"): return
	var grown:=0
	for p:Vector3i in game.plantings.keys():
		if game.solid_at(p+Vector3i.DOWN) not in [1,2] or game.block_at(p)!=0:
			if _can_spawn_ground(1):
				var detached:int=game.sapling_kind(p)
				_send_sapling(p,-1.0)
				_spawn_ground_materials(p,[detached])
			continue
		game.plantings[p]=maxf(0.0,float(game.plantings[p])-dt)
		if float(game.plantings[p])>0.0 or grown>=2 or not game.lan_tree_space_free(p): continue
		var shape:Array=game.dense_canopy_rows(p)
		var blocked:=false
		for cell:Vector3i in game.dense_tree_growth_cells(p,shape):
			if _occupied(cell):
				blocked=true
				break
		if blocked: continue # Never grow solid blocks inside any player.
		_send_sapling(p,-2.0,shape)
		grown+=1

func request_grass_tuft(cell:Vector3i)->void:
	if not ready_for_play:return
	if hosting:_apply_grass_tuft(1,cell)
	else:_grass_tuft_request.rpc_id(1,cell)

@rpc("any_peer","call_remote","reliable")
func _grass_tuft_request(cell:Vector3i)->void:
	if multiplayer.is_server():_apply_grass_tuft(multiplayer.get_remote_sender_id(),cell)

func _apply_grass_tuft(id:int,cell:Vector3i)->void:
	if not _within_reach(id,cell) or not _rate_limit(id) or not game.has_method("grass_tuft_available"):return
	game.ensure_dynamic_tree(game.sector_at(cell))
	if game.removed_grass_tufts.size()>=STORE.TUFTS.MAX_REMOVED or not game.grass_tuft_available(cell):return
	# Reserve room before rolling; no retry can reroll a successfully cut tuft.
	if not _can_spawn_ground(1):return
	game.mark_grass_tuft_removed(cell)
	for peer:int in participants:
		if peer!=1:_grass_tuft_removed.rpc_id(peer,cell)
	var seed:=STORE.TUFTS.roll_seed()
	if seed!=0:_spawn_ground_materials(cell,[seed])

@rpc("authority","call_remote","reliable")
func _grass_tuft_removed(cell:Vector3i)->void:
	if not terrain_descriptor_received or terrain_descriptor_rejected or not STORE.valid_cell(cell.x,cell.y,cell.z):return
	if game.has_method("mark_grass_tuft_removed"):game.mark_grass_tuft_removed(cell)

@rpc("authority","call_remote","reliable")
func _grass_tuft_snapshot(rows:Array)->void:
	if hosting or ready_for_play or not terrain_descriptor_received or terrain_descriptor_rejected or not STORE.TUFTS.valid_rows(rows):return
	if not game.has_method("mark_grass_tuft_removed"):return
	for row in rows:
		game.mark_grass_tuft_removed(Vector3i(int(row[0]),int(row[1]),int(row[2])),false)

func request_till(cell:Vector3i)->void:
	if not ready_for_play:return
	if hosting:_apply_till(1,cell)
	else:_till_request.rpc_id(1,cell)

@rpc("any_peer","call_remote","reliable")
func _till_request(cell:Vector3i)->void:
	if multiplayer.is_server():_apply_till(multiplayer.get_remote_sender_id(),cell)

func _apply_till(id:int,cell:Vector3i)->bool:
	if not hosting or not ready_for_play or not participants.has(id) or not _within_reach(id,cell) or not _room_for_edits([cell]):return false
	var held:=int(game.selected_material()) if id==1 else _held_item_kind(id)
	if held!=76 or int(inventories[id].get(76,0))<1:return false
	var uses:=STORE.tools_from_rows(profiles[participants[id]].get("tools",[]))
	if uses.get(76,[]).is_empty() or not game.can_till(cell):return false
	var pos:Vector3=game.player.position if id==1 else positions[id]
	var end:=Vector3(cell)+Vector3(.5,1.02,.5)
	if (pos+Vector3.UP*1.5).distance_to(end)>5.2 or not game.lan_mob_clear_path(pos+Vector3.UP*1.5,end):return false
	if not _rate_limit(id):return false
	_apply_block(cell,75,0,0,0)
	for peer:int in participants:
		if peer!=1:_commit_block.rpc_id(peer,cell,75,0,0,0)
	_wear_authoritative_tool(id,76)
	return true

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
		if game.crop_growth.size()>=STORE.MAX_CROPS or game.crop_growth.has(cell) or game.block_at(cell)!=0 or game.solid_at(cell+Vector3i.DOWN)!=75: return
		if game.has_method("lan_has_sapling") and game.lan_has_sapling(cell): return
		if seed not in STORE.CROP_SEEDS or not _stock_add(id,seed,-1,false,false,_selected_source(id,seed)): return
		_send_crop(cell,0.0,seed)
	else:
		if not game.crop_growth.has(cell): return
		var ripe:=float(game.crop_growth[cell])>=40.0
		seed=int(game.crop_kinds.get(cell,44))
		var food:=int(STORE.CROP_FOOD[seed])
		var inventory: Dictionary=inventories[id]
		var trial:=inventory.duplicate()
		trial[seed]=int(trial.get(seed,0))+(2 if ripe else 1)
		if ripe:trial[food]=int(trial.get(food,0))+1
		var layout:=_profile_hotbar(id)
		if not STORE.inventory_layout_fits(trial,layout["slots"],layout["amounts"],layout["bag_rows"]):return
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
		if game.has_method("cover_grass_tuft") and not game.crop_growth.has(cell):game.cover_grass_tuft(cell)
		game.crop_growth[cell]=clampf(growth,0.0,40.0)
		game.crop_kinds[cell]=seed
	game.lan_render_crops()

# Reserve maximum possible yield before the RNG, then remove and spawn once.
func _drop_detached_crop(cell:Vector3i)->bool:
	if not game.crop_growth.has(cell):return false
	var ripe:=float(game.crop_growth[cell])>=40.0
	if not _can_spawn_ground(3 if ripe else 1):return false
	var seed:=int(game.crop_kinds.get(cell,44))
	var materials:=STORE.harvest_ground_yield(seed,ripe)
	_send_crop(cell,-1.0,seed)
	_spawn_ground_materials(cell,materials)
	return true

func _advance_crops(dt: float) -> void:
	var rows: Array=[]
	for cell: Vector3i in game.crop_growth.keys():
		if game.block_at(cell)!=0 or game.solid_at(cell+Vector3i.DOWN) not in [1,2,75]:
			_drop_detached_crop(cell)
			continue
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
	if kind not in [8,45,61,62,74] or not participants.has(id) or not _rate_limit(id): return
	var record: Dictionary=profiles[participants[id]]
	var hp:=int(record["health"])
	if id==1: hp=int(game.health)
	var food:=clampf(float(record.get("hunger",100.0)),0.0,100.0)
	if food>=99.9:return
	if kind==74:
		var inv:Dictionary=inventories[id]
		if int(inv.get(74,0))<=0:return
		var layout:=_profile_hotbar(id)
		var result:=STORE.hotbar_container_return(inv,layout["slots"],layout["amounts"],74,73,_selected_source(id,kind))
		if result.is_empty():
			if id==1:game.hit_text="Sem espaço para guardar a gamela. Libere um espaço."
			else:_send_survival_event(id,0,false,positions[id],"Gamela sem espaço")
			return
		inventories[id]=result["inventory"]
		record["inventory"]=STORE.inventory_rows(result["inventory"])
		record["slots"]=result["slots"]
		record["hotbar_amounts"]=result["amounts"]
	elif not _stock_add(id,kind,-1,false,false,_selected_source(id,kind)):return
	var nutrition:=40.0 if kind==74 else (25.0 if kind==8 else (30.0 if kind==62 else (16.0 if kind==61 else 20.0)))
	food=minf(100.0,food+nutrition)
	record["health"]=hp
	record["hunger"]=food
	record["starving_timer"]=0.0
	_send_stock(id)
	if id==1:
		if game.has_method("lan_set_hunger"):
			game.lan_set_hunger(food)
			game.starving_timer=0.0
		if kind==74:game.hit_text="Comeu o ensopado; gamela devolvida."
	else: _send_survival_event(id,0,false,positions[id],"Ensopado" if kind==74 else "Alimento")
	# Reliable authority-only visual event, after the stock and hunger commit.
	_show_food_eaten(id,kind)
	for peer:int in participants:
		if peer!=1:_food_eaten.rpc_id(peer,id,kind)

@rpc("authority","call_remote","reliable")
func _health_update(hp: int) -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	game.lan_set_health(hp)

# Combat target is a runtime creature ID only. The authority derives weapon,
# damage, reach, cooldown and wear; no client can submit a damage amount.
# A lure request names only the visible runtime rabbit. The host checks
# authoritative stock, selected slot, reach and line of sight.
func request_rabbit_lure(target:int)->void:
	if not ready_for_play:return
	if hosting:_apply_rabbit_lure(1,target)
	else:_rabbit_lure_request.rpc_id(1,target)

@rpc("any_peer","call_remote","reliable")
func _rabbit_lure_request(target:int)->void:
	if multiplayer.is_server():_apply_rabbit_lure(multiplayer.get_remote_sender_id(),target)

func _apply_rabbit_lure(peer:int,target:int)->bool:
	if not hosting or save_failed or session_ending or not ready_for_play or target<=0 or not participants.has(peer) or not positions.has(peer) or not game.has_method("rabbit_feedback") or not is_instance_valid(game.mob_manager):return false
	var held:=int(game.selected_material()) if peer==1 else _held_item_kind(peer)
	if held!=45 or int(inventories.get(peer,{}).get(45,0))<1:return false
	if not _rate_limit(peer):return false
	var pos:Vector3=game.player.position if peer==1 else positions[peer]
	var action:String=game.mob_manager.carrot_action(target,peer,pos)
	if action=="feed":
		var source:=_selected_source(peer,45)
		if source<=0 or not _stock_add(peer,45,-1,false,false,source):return false
		game.mob_manager.mark_fed(target)
		_send_stock(peer)
	if not action.is_empty():
		if peer==1:_rabbit_lure_feedback(action)
		else:_rabbit_lure_feedback.rpc_id(peer,action)
	return not action.is_empty()

@rpc("authority","call_remote","reliable")
func _rabbit_lure_feedback(action:String)->void:
	if not ready_for_play:return
	game.rabbit_feedback(action)
	game.hud_update()

func request_bow_fire(yaw:float,pitch:float)->bool:
	if not ready_for_play or not is_finite(yaw) or not is_finite(pitch):return false
	if hosting:return _apply_bow_fire(1,yaw,pitch)
	_bow_fire_request.rpc_id(1,yaw,pitch)
	return true

@rpc("any_peer","call_remote","reliable")
func _bow_fire_request(yaw:float,pitch:float)->void:
	if multiplayer.is_server():_apply_bow_fire(multiplayer.get_remote_sender_id(),yaw,pitch)

func _apply_bow_fire(id:int,yaw:float,pitch:float)->bool:
	if not hosting or not ready_for_play or session_ending or save_failed or not participants.has(id) or not positions.has(id) or sleep_votes.has(id):return false
	if not is_finite(yaw) or absf(yaw)>1000000.0 or not is_finite(pitch) or absf(pitch)>1.52:return false
	if bow_shots.size()>=BOW_MAX_SHOTS or not game.has_method("lan_bow_trace"):return false
	var now:=Time.get_ticks_msec()
	if now-int(bow_last_fire.get(id,-10000))<BOW_COOLDOWN_MS:return false
	var source:=_selected_source(id,55)
	if source<=0 or int(inventories[id].get(55,0))<=0 or int(inventories[id].get(56,0))<=0:return false
	var layout:=_profile_hotbar(id)
	var tools:=STORE.tools_from_rows(profiles[participants[id]].get("tools",[]))
	var uses:Array=tools.get(55,[])
	var index:=STORE.hotbar_tool_index(layout["slots"],source,55)
	if index<0 or index>=uses.size() or int(uses[index])<=0 or uses.size()!=int(inventories[id].get(55,0)):return false
	# Reported angles are input only; host derives origin, range, speed and
	# damage from its own state, never accepts client origin/target or result.
	var eye:Vector3=_canonical_eye()-game.player.global_position if id==1 else eye_offsets.get(id,Vector3(0,1.52,0))
	if not eye.is_finite() or Vector2(eye.x,eye.z).length()>.34 or eye.y<1.30 or eye.y>1.58:eye=Vector3(0,1.52,0)
	var feet:Vector3=game.player.position if id==1 else positions[id]
	var dir:=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw).normalized()
	var origin:=feet+eye
	if not origin.is_finite() or not dir.is_finite() or not _rate_limit(id):return false
	if not _stock_add(id,56,-1):return false
	_wear_authoritative_tool(id,55)
	_send_stock(id)
	bow_last_fire[id]=now
	var shot_id:=next_bow_shot
	next_bow_shot=1 if next_bow_shot>=2000000000 else next_bow_shot+1
	bow_shots[shot_id]={"owner":id,"pos":origin+dir*.15,"origin":origin,"dir":dir,"distance":0.0,"pvp_epoch":pvp_epoch if pvp else -1}
	_bow_spawn_visual(shot_id,origin+dir*.15,dir)
	for peer:int in participants:
		if peer!=1:_bow_spawn_visual.rpc_id(peer,shot_id,origin+dir*.15,dir)
	return true

@rpc("authority","call_remote","reliable")
func _bow_spawn_visual(shot_id:int,pos:Vector3,dir:Vector3)->void:
	if not ready_for_play or shot_id<=0 or not pos.is_finite() or not dir.is_finite() or absf(dir.length()-1.0)>.05:return
	if game.has_method("lan_bow_visual_spawn"):game.lan_bow_visual_spawn(shot_id,pos,dir)

@rpc("authority","call_remote","reliable")
func _bow_end_visual(shot_id:int)->void:
	if game.has_method("lan_bow_visual_remove"):game.lan_bow_visual_remove(shot_id)

func _finish_bow_shot(shot_id:int)->void:
	if not bow_shots.has(shot_id):return
	bow_shots.erase(shot_id)
	_bow_end_visual(shot_id)
	for peer:int in participants:
		if peer!=1:_bow_end_visual.rpc_id(peer,shot_id)

func _advance_bow_authority(dt:float)->void:
	if not hosting or not ready_for_play or session_ending or not game.has_method("lan_bow_trace"):return
	# Exclude interpolated player bodies from the ray; their authoritative
	# body positions below are compared against the exact same segment.
	var exclude:Array[RID]=[game.player.get_rid()]
	for avatar:Node3D in avatars.values():
		if is_instance_valid(avatar):exclude.append(avatar.get_rid())
	for shot_id:int in bow_shots.keys():
		var shot:Dictionary=bow_shots[shot_id]
		var owner:=int(shot["owner"])
		if not participants.has(owner):_finish_bow_shot(shot_id);continue
		var start:Vector3=shot["pos"]
		var distance:=minf(BOW_REACH-float(shot["distance"]),BOW_SPEED*dt)
		if distance<=.0001:_finish_bow_shot(shot_id);continue
		var end:=start+Vector3(shot["dir"])*distance
		var hit:Dictionary=game.lan_bow_trace(start,end,exclude)
		var first_distance:=float(hit.get("distance",INF))
		var target:=0
		for peer:int in participants:
			if peer==owner or not positions.has(peer):continue
			var pos:Vector3=game.player.position if peer==1 else positions[peer]
			var body:=AABB(pos+Vector3(-.30,0,-.30),Vector3(.60,1.65,.60))
			var intersection:Variant=start if body.has_point(start) else body.intersects_segment(start,end)
			if intersection is Vector3:
				var along:=start.distance_to(intersection)
				if along<first_distance:
					first_distance=along
					target=peer
		if target!=0:
			# Epoch invalidates an arrow shot before a PvP toggle, just like
			# in-flight reliable melee requests. Friendly bodies stop arrows.
			if pvp and int(shot["pvp_epoch"])==pvp_epoch:
				mob_damage_player(target,28,shot["origin"],"Flecha de jogador")
			_finish_bow_shot(shot_id)
		elif not hit.is_empty():
			if hit.has("mob"):game.lan_mob_hit(int(hit["mob"]),28,shot["origin"])
			_finish_bow_shot(shot_id)
		else:
			shot["pos"]=end
			shot["distance"]=float(shot["distance"])+distance
			if game.has_method("lan_bow_visual_move"):game.lan_bow_visual_move(shot_id,end)
			if float(shot["distance"])>=BOW_REACH:_finish_bow_shot(shot_id)

func request_mob_attack(target: int) -> void:
	if not ready_for_play: return
	if hosting: _apply_mob_attack(1,target)
	else: _mob_attack_request.rpc_id(1,target)

@rpc("any_peer","call_remote","reliable")
func _mob_attack_request(target: int) -> void:
	if multiplayer.is_server(): _apply_mob_attack(multiplayer.get_remote_sender_id(),target)

func _apply_mob_attack(id: int,target: int) -> void:
	if not hosting or save_failed or target<0 or not participants.has(id) or not positions.has(id) or not game.has_method("lan_mob_info"): return
	if sleep_votes.has(id): return
	var mob: Dictionary=game.lan_mob_info(target)
	if mob.is_empty(): return
	var source: Vector3=game.player.position if id==1 else positions[id]
	var dest: Vector3=mob["pos"]
	if source.distance_to(dest)>3.0 or not game.lan_mob_clear_path(source+Vector3.UP*1.0,dest+Vector3.UP*float(mob["height"])): return
	var now:=Time.get_ticks_msec()
	if now-int(last_hits.get(id,-1000))<450: return
	var record: Dictionary=profiles[participants[id]]
	var kind:=int(game.selected_material()) if id==1 and game.has_method("selected_material") else _held_item_kind(id)
	if kind==55:return
	var tools:=STORE.tools_from_rows(record.get("tools",[]))
	var held: Array=tools.get(kind,[])
	var armed:=kind in [14,16,23] or kind in STORE.MINING_TOOL_IDS
	armed=armed and not held.is_empty() and held.size()==int(inventories[id].get(kind,0)) and _selected_source(id,kind)>0
	var damage:=35 if armed and kind==23 else (30 if armed and kind==14 else (25 if armed and kind in [16,20] else 20))
	if not game.lan_mob_hit(target,damage,source): return
	last_hits[id]=now
	if armed: _wear_authoritative_tool(id,kind)

func request_wolf_armor(kind:int,equip:bool,source_bag:int=-1,source_hot:int=0,expected_uses:int=-1)->void:
	if not ready_for_play:return
	if hosting:_apply_wolf_armor(1,kind,equip,source_bag,source_hot,expected_uses)
	else:_wolf_armor_request.rpc_id(1,kind,equip,source_bag,source_hot,expected_uses)

@rpc("any_peer","call_remote","reliable")
func _wolf_armor_request(kind:int,equip:bool,source_bag:int,source_hot:int,expected_uses:int)->void:
	if multiplayer.is_server():_apply_wolf_armor(multiplayer.get_remote_sender_id(),kind,equip,source_bag,source_hot,expected_uses)

func _apply_wolf_armor(id:int,kind:int,equip:bool,source_bag:int=-1,source_hot:int=0,expected_uses:int=-1)->bool:
	if not hosting or not ready_for_play or save_failed or session_ending or kind not in EQUIP.ITEMS or not participants.has(id) or not inventories.has(id):return false
	if not _rate_limit(id):return false
	var record:Dictionary=profiles[participants[id]]
	var layout:=_profile_hotbar(id)
	var result:=STORE.armor_transaction(inventories[id],layout,STORE.tools_from_rows(record.get("tools",[])),record.get("wolf_armor",[]),kind,equip,_selected_source(id,kind),source_bag,source_hot,expected_uses)
	if result.is_empty():return false
	inventories[id]=result["inventory"]
	record["inventory"]=STORE.inventory_rows(result["inventory"])
	record["tools"]=result["tool_rows"]
	record["slots"]=result["slots"]
	record["hotbar_amounts"]=result["amounts"]
	record["backpack_slots"]=result["bag_rows"]
	record["wolf_armor"]=result["armor_rows"]
	_send_stock(id)
	_send_tools(id)
	_send_wolf_armor(id)
	return true

func _send_wolf_armor(id:int)->void:
	var rows:Array=profiles[participants[id]].get("wolf_armor",[])
	if id==1:_wolf_armor_sync(rows)
	else:_wolf_armor_sync.rpc_id(id,rows)

@rpc("authority","call_remote","reliable")
func _wolf_armor_sync(rows:Array)->void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected):return
	if EQUIP.valid(rows) and game.has_method("lan_apply_wolf_armor"):game.lan_apply_wolf_armor(rows)

func _wolf_armor_damage(id:int,amount:int)->int:
	if amount<=0:return amount
	var record:Dictionary=profiles[participants[id]]
	var armor:=EQUIP.as_dict(record.get("wolf_armor",[]))
	if armor.is_empty():return amount
	var rating:=0
	for kind:int in armor.keys():
		rating+=int(EQUIP.PROTECTION[kind])
		armor[kind]=int(armor[kind])-1
		if int(armor[kind])<=0:armor.erase(kind)
	record["wolf_armor"]=EQUIP.as_rows(armor)
	_send_wolf_armor(id)
	return maxi(1,ceili(float(amount)*(1.0-float(rating)/100.0)))

# Validate the actual physical selected shield, not a claimed held kind or
# client-supplied durability. Both local and remote use the same inventory.
func _shield_source(id:int)->int:
	if not participants.has(id) or not inventories.has(id):return 0
	var source:=_selected_source(id,SHIELD_KIND)
	if source<=0:return 0
	var record:Dictionary=profiles[participants[id]]
	var uses:Array=STORE.tools_from_rows(record.get("tools",[])).get(SHIELD_KIND,[])
	var index:=STORE.hotbar_tool_index(record.get("slots",[]),source,SHIELD_KIND)
	return source if index>=0 and index<uses.size() and uses.size()==int(inventories[id].get(SHIELD_KIND,0)) and int(uses[index])>0 else 0

func _shield_active(id:int)->bool:
	if not hosting or not ready_for_play or session_ending or sleep_votes.has(id) or bool(drown_pending.get(id,false)):return false
	var slot:=_shield_source(id)
	if slot<=0:return false
	if id==1:return game.has_method("shield_is_held") and bool(game.shield_is_held())
	return int(shield_stances.get(id,0))==slot and Time.get_ticks_msec()-int(hunger_pose_ms.get(id,0))<=SHIELD_POSE_FRESH_MS

# Mirror solo: only attacks from the forward arc, 70% reduction rounded up,
# one wear per actual blocked hit, then armor. No survival damage uses this.
func _shield_damage(id:int,amount:int,attacker:Vector3)->int:
	if amount<=0 or not attacker.is_finite() or not _shield_active(id):return amount
	var feet:Vector3=game.player.position if id==1 else positions.get(id,Vector3.INF)
	var yaw:float=game.player.rotation.y if id==1 else float(rotations.get(id,0.0))
	var toward:=attacker-feet
	toward.y=0.0
	if toward.length_squared()<=.001 or Vector3.FORWARD.rotated(Vector3.UP,yaw).dot(toward.normalized())<.35:return amount
	_wear_authoritative_tool(id,SHIELD_KIND)
	return maxi(1,ceili(float(amount)*.30))

func mob_damage_player(id: int,amount: int,source: Vector3,reason: String) -> void:
	if not hosting or not participants.has(id) or not positions.has(id) or not source.is_finite(): return
	var hp:=int(game.health) if id==1 else int(profiles[participants[id]]["health"])
	amount=_wolf_armor_damage(id,_shield_damage(id,amount,source))
	_apply_survival_damage(id,amount,reason)
	if hp<=amount or reason not in ["Ataque do goblin","Ataque do goblin esqueleto"]: return
	if id==1:
		if game.has_method("lan_mob_knockback"): game.lan_mob_knockback(source,reason)
	else: _mob_knockback.rpc_id(id,int(drown_serials.get(id,0)),source,reason)

@rpc("authority","call_remote","reliable")
func _mob_knockback(serial: int,source: Vector3,reason: String) -> void:
	if not ready_for_play or serial!=local_drown_serial or not source.is_finite(): return
	if game.has_method("lan_mob_knockback"): game.lan_mob_knockback(source,reason)

func request_attack(target: int) -> void:
	if not ready_for_play or not pvp:return
	if hosting:_apply_attack(1,target)
	else:_attack_request.rpc_id(1,target,pvp_epoch)

@rpc("any_peer","call_remote","reliable")
func _attack_request(target:int,epoch:int=-1)->void:
	# A hit submitted before disable cannot become valid again on re-enable.
	if multiplayer.is_server() and epoch==pvp_epoch:_apply_attack(multiplayer.get_remote_sender_id(),target)

func _apply_attack(attacker: int,target: int) -> void:
	if not hosting or not pvp or attacker==target or not positions.has(attacker) or not positions.has(target) or not participants.has(attacker) or not participants.has(target): return
	if sleep_votes.has(attacker): return
	var start: Vector3=positions[attacker]+Vector3.UP
	var end: Vector3=positions[target]+Vector3.UP
	if start.distance_to(end)>3.0: return
	for i in range(1,10):
		var point:=start.lerp(end,float(i)/10.0)
		var cell:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
		if game.solid_at(cell)!=0: return
	var now:=Time.get_ticks_msec()
	if now-int(last_hits.get(attacker,-1000))<450: return
	# Preserve normal PvP hit damage; swords match their already-defined solo damage.
	var kind:=int(game.selected_material()) if attacker==1 and game.has_method("selected_material") else _held_item_kind(attacker)
	if kind==55:return
	var uses:Array=STORE.tools_from_rows(profiles[participants[attacker]].get("tools",[])).get(kind,[])
	var sword:=kind in [16,23] and not uses.is_empty() and uses.size()==int(inventories[attacker].get(kind,0)) and _selected_source(attacker,kind)>0
	var damage:=35 if sword and kind==23 else (25 if sword else 20)
	last_hits[attacker]=now
	var source:Vector3=game.player.position if attacker==1 else positions[attacker]
	_apply_survival_damage(target,_wolf_armor_damage(target,_shield_damage(target,damage,source)),"Golpe de jogador")
	if sword:_wear_authoritative_tool(attacker,kind)

@rpc("authority","call_remote","reliable")
func _take_hit() -> void:
	if not hosting and (not terrain_descriptor_received or terrain_descriptor_rejected): return
	game.apply_damage(20,"Golpe de jogador")

