extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const SOURCE:=Vector3i(114,0,-40)
const NEIGHBOR:=Vector3i(113,0,-40)
const DEST:=Vector3i(114,3,-40)
const POS:=Vector3(114.5,1.0,-40.5)
func _initialize() -> void: run.call_deferred()
func check(ok:bool,why:String) -> bool:
	if not ok: printerr("BIOME BUCKET FAIL "+why); quit(1)
	return ok
func wait_for(test:Callable,seconds:float=25) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func state(g:Node) -> bool:
	return g.removed_water_sources.has(SOURCE) and not g.is_natural_water_source(SOURCE) and g.is_natural_water_source(NEIGHBOR) and g.custom_water_sources.has(DEST)
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0] in ["--lan-host-biomas","--lan-host-vilas"]
	var profile:int=4 if args[0]=="--lan-host-vilas" or "vilas" in args else 3
	var resume:bool="resume" in args
	if not check(STORE.valid_water_rows([],[[114,0,-40]],profile) and not STORE.valid_water_rows([],[[114,0,-40]],1) and not STORE.valid_water_rows([],[[114,0,-40]],2) and not STORE.valid_water_rows([],[[121,0,-40]],profile),"bounded exact terrain-specific natural source validation"): return
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var l:Node=g.lan
	if host:
		if not check(g.terrain_generation==profile and (state(g) if resume else g.is_natural_water_source(SOURCE)),"host natural biome water at startup"): return
		print("BIOME BUCKET HOST READY")
		if not check(await wait_for(func(): return l.participants.size()==2),"peer connected"): return
		var id:=0
		for peer:int in l.participants:
			if peer!=1: id=peer
		if not resume:
			if not check(l._stock_add(id,43,3),"iron fixture"): return
			l._send_stock(id)
		if not check(await wait_for(func(): return l.participants.size()==1,45),"guest left"): return
		if not check(state(g) and l.save_now(),"only chosen natural source removed; custom source saved"): return
		var data:Dictionary=STORE.load_recovery(l.world_path,false,profile).get("data",{})
		if not check(not data.is_empty() and data.get("removed_water_sources",[]).any(func(row): return Vector3i(int(row[0]),int(row[1]),int(row[2]))==SOURCE) and data.get("water_sources",[]).any(func(row): return Vector3i(int(row[0]),int(row[1]),int(row[2]))==DEST),"source rows persisted"): return
		print("BIOME BUCKET HOST OK")
	else:
		if not check(await wait_for(func(): return l.ready_for_play) and g.terrain_generation==profile,"guest ready with expected generation"): return
		if not resume:
			if not check(await wait_for(func(): return g.stock(43)==3),"iron materials"): return
			l.request_craft([43,0,43,0,43,0,0,0,0])
			if not check(await wait_for(func(): return not l.craft_pending and g.stock(63)==1),"craft iron bucket"): return
			g.player.position=POS
			g.ensure_near(POS)
			await create_timer(.5).timeout
			if not check(g.lan_bucket_reachable(g.camera.global_position,SOURCE) and g.bucket_available_source(SOURCE),"fixture eye ray and available source"): return
			l.request_bucket(SOURCE,63)
			if not check(await wait_for(func(): return not l.bucket_pending and g.stock(64)==1 and g.removed_water_sources.has(SOURCE),8),"natural pickup replicated to guest"): return
			if not check(g.tool_remaining(64)==20 and g.is_natural_water_source(NEIGHBOR),"neighbor stays and no pickup wear"): return
			await create_timer(.2).timeout
			l.request_bucket(DEST,64)
			if not check(await wait_for(func(): return not l.bucket_pending and g.stock(63)==1 and g.custom_water_sources.has(DEST),8),"pour replicated to guest"): return
		if not check(state(g) and g.stock(63)==1 and g.tool_remaining(63)==19,"guest source and wear agree after restart"): return
		l.begin_leave()
		if not check(await wait_for(func(): return l.leave_finished,8) and l.leave_ok,"save confirmed"): return
		print("BIOME BUCKET GUEST OK")
	quit(0)
