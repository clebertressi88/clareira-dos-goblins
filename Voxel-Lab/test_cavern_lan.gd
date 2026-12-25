extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const V2_EDIT:=Vector3i(-182,19,21)
const V1_EDIT:=Vector3i(-181,19,21)

func _initialize() -> void: run.call_deferred()

func check(ok: bool,reason: String) -> bool:
	if ok: return true
	printerr("CAVERN LAN FAIL: "+reason)
	quit(1)
	return false

func wait_for(predicate: Callable,seconds: float=18.0) -> bool:
	for i in range(ceili(seconds*10.0)):
		if predicate.call(): return true
		await create_timer(.1).timeout
	return predicate.call()

func make_legacy_fixture() -> bool:
	if FileAccess.file_exists(LAN.HOST_SAVE): return true
	var profile: Dictionary={"pose":[.5,5.0,.5,0.0,0.0],"health":100,"slots":STORE.DEFAULT_SLOTS.duplicate(),"selected":1,"inventory":[]}
	var legacy: Dictionary={"format":STORE.LEGACY_FORMAT,"world_id":STORE.token(),"generation":7,"day_clock":10.0,"edits":[[V1_EDIT.x,V1_EDIT.y,V1_EDIT.z,5]],"crops":[],"profiles":{"host":profile}}
	return STORE.write_atomic(LAN.HOST_SAVE,legacy)

func world_fingerprint(game: Node) -> int:
	var terrain:=PackedInt32Array()
	for x in range(-204,-160):
		for z in range(4,38):
			for y in range(-11,-3):
				terrain.append(game.solid_at(Vector3i(x,y,z)))
	return hash(terrain)

func remote_spawn(game: Node) -> Vector3:
	for x in range(-190,-174):
		for z in range(12,30):
			for y in range(-11,-5):
				var pos:=Vector3(float(x)+.5,float(y)+.04,float(z)+.5)
				if game.solid_at(Vector3i(x,y-1,z))!=game.AIR and game.position_is_clear(pos): return pos
	return Vector3(-180.5,20.0,20.5)

func mesh_fingerprint(game: Node) -> Array:
	var sector: Vector2i=game.sector_at(Vector3i(-182,-10,21))
	game.build_sector(sector)
	var node: MeshInstance3D=game.chunks[sector].get_node("Mesh")
	var combined:=PackedVector3Array()
	for i in range(node.mesh.get_surface_count()):
		combined.append_array(node.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	return [combined.size(),hash(combined)]

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var action:=args[0]
	var host: bool=action in ["--lan-host","--lan-host-cavernas"]
	var expected:int=1 if action=="--lan-host" or "expect=1" in args else 2
	var resume:bool="resume" in args
	var legacy_before: String=""
	if host and expected==2:
		if not check(make_legacy_fixture(),"create separate old implicit generation fixture"): return
		legacy_before=FileAccess.get_file_as_string(LAN.HOST_SAVE)
		if not check(not STORE.load_recovery(LAN.HOST_SAVE,false,2).get("ok",false),"wrong version cannot load old file"): return
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var lan: Node=game.lan
	if not check(game.lan_mode and is_instance_valid(lan),"actual scene entry"): return
	if not host:
		if not check(game.terrain_generation==0 and game.chunks.is_empty() and not lan.terrain_descriptor_received and not lan.ready_for_play,"guest has no guessed generation/meshes before handshake"): return
		game.build_sector(Vector2i.ZERO)
		if not check(game.chunks.is_empty() and game.execute_command("/tp 0 3 0").contains("sincronização"),"unknown terrain cannot render or be used by command"): return
		print("CAVERN LAN GUEST WAIT OK: no provisional world")
	if host:
		if not check(lan.ready_for_play and lan.terrain_descriptor_received and lan.terrain_generation==expected and game.terrain_generation==expected,"host generation locked before terrain/save"): return
		var host_path: String=LAN.HOST_CAVERN_SAVE if expected==2 else LAN.HOST_SAVE
		if not check(lan.world_path==host_path,"correct separate host save path"): return
		if expected==2:
			if resume:
				if not check(game.changes.get(V2_EDIT,-1)==game.WOOD and not game.changes.has(V1_EDIT),"resumed v2 edits don't include legacy map"): return
			else:
				if not check(not game.changes.has(V1_EDIT),"new v2 world never imported old map edit"): return
				game.changes[V2_EDIT]=game.WOOD
				game.rebuild_around(V2_EDIT)
				# A remote uncollected drop in this world is sent after descriptor.
				lan._spawn_ground_materials(Vector3i(120,17,120),[game.WOOD])
			if not check(lan.save_now() and FileAccess.get_file_as_string(LAN.HOST_SAVE)==legacy_before,"v2 writes only its own host save; legacy bytes unchanged"): return
			var saved: Dictionary=STORE.load_recovery(host_path,false,2).get("data",{})
			if not check(saved.get("terrain_generation",0)==2 and not STORE.load_recovery(host_path,false,1).get("ok",false) and not STORE.write_atomic(LAN.HOST_SAVE,saved,false,2),"generation marker and wrong-profile overwrite refused"): return
		else:
			if not check(game.changes.get(V1_EDIT,-1)==game.WOOD and not game.changes.has(V2_EDIT),"classic host restores legacy edit only"): return
		var fingerprint:=world_fingerprint(game)
		var mesh:=mesh_fingerprint(game)
		print("CAVERN LAN HOST READY: terrain=",expected," world=",lan.world_id," fingerprint=",fingerprint," mesh=",mesh)
		if not check(await wait_for(func(): return lan.participants.size()==2),"host saw real guest"): return
		if not check(await wait_for(func(): return lan.participants.size()==1,25.0),"guest disconnected"): return
		if not check(lan.profiles.size()>=2 and lan.save_now(),"guest profile saved"): return
		if expected==2 and not check(FileAccess.get_file_as_string(LAN.HOST_SAVE)==legacy_before,"legacy map remains untouched after guest save"): return
		print("CAVERN LAN HOST OK: terrain=",expected," world=",lan.world_id)
		quit(0)
		return
	if not check(await wait_for(func(): return lan.ready_for_play,20.0),"guest descriptor/snapshot handshake completed: "+str(lan.status)): return
	if not check(lan.terrain_descriptor_received and not lan.terrain_descriptor_rejected and game.terrain_generation==expected and lan.terrain_generation==expected and STORE.valid_token(lan.world_id) and not game.chunks.is_empty(),"resolved host generation before mesh build"): return
	if expected==2:
		if not check(game.changes.get(V2_EDIT,-1)==game.WOOD and not game.changes.has(V1_EDIT) and game.apple_drops.size()>=1,"host v2 edits and ground drops arrived after descriptor"): return
	else:
		if not check(game.changes.get(V1_EDIT,-1)==game.WOOD and not game.changes.has(V2_EDIT),"classic descriptor loads only old world edits"): return
	var fingerprint:=world_fingerprint(game)
	var mesh:=mesh_fingerprint(game)
	print("CAVERN LAN GUEST READY: terrain=",expected," world=",lan.world_id," fingerprint=",fingerprint," mesh=",mesh)
	if expected==2:
		var target:=remote_spawn(game)
		if not check(target.y<0.0 and game.position_is_clear(target),"remote cave position is navigable in client world"): return
		if resume and not check(game.player.position.distance_to(target)<.2,"guest reconnect restored safe remote cave position"): return
		game.player.position=target
		game.ensure_near(target)
		await create_timer(.4).timeout
	lan.begin_leave()
	if not check(await wait_for(func(): return lan.leave_finished,8.0) and lan.leave_ok,"host confirms guest progress"): return
	if not check(not FileAccess.file_exists(LAN.HOST_SAVE) and not FileAccess.file_exists(LAN.HOST_CAVERN_SAVE) and not FileAccess.file_exists(game.SAVE_PATH) and not FileAccess.file_exists(game.CAVERN_V2_SAVE_PATH),"guest writes no host/solo save"): return
	print("CAVERN LAN GUEST OK: terrain=",expected," world=",lan.world_id)
	quit(0)
