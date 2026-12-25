extends SceneTree
func _initialize() -> void: run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok: printerr("SWIM SHORE FAIL: "+why); quit(1)
	return ok
func wait_for(f:Callable,seconds:float)->bool:
	for i in range(ceili(seconds*20)):
		if f.call(): return true
		await create_timer(.05).timeout
	return f.call()
func key(k:Key,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
func fixture(g:Node,z:int,bank:int,tier:int)->void:
	for x in range(-7,5):
		g.changes[Vector3i(x,18,z)]=g.STONE
		for dz in [-1,1]:
			for y in range(18,23): g.changes[Vector3i(x,y,z+dz)]=g.STONE
	for y in range(19,23): g.changes[Vector3i(-7,y,z)]=g.STONE
	for x in range(2,5):
		for y in range(19,bank+1): g.changes[Vector3i(x,y,z)]=g.STONE
	g.custom_water_sources[Vector3i(1-tier,19,z)]=true
func trial(g:Node,z:int,bank:int,tier:int,expect:bool)->bool:
	var wet:=Vector3i(1,19,z)
	if not check(g.block_at(wet)==g.WATER,"real source/current tier="+str(tier)): return false
	if not check(int(g.water_level[wet])==tier,"actual water tier="+str(g.water_level[wet])): return false
	if not check(g.bucket_available_source(wet)==(tier==0),"source-only bucket collection"): return false
	g.player.position=Vector3(1.30,19.05,z+.5)
	g.player.rotation.y=-PI/2.0
	g.player.velocity=Vector3.ZERO
	g.menu_open=false
	g.inventory_open=false
	g.command_open=false
	g.set_physics_process(true)
	await create_timer(.16).timeout
	key(KEY_W,true)
	key(KEY_SPACE,true)
	var escaped:=await wait_for(func():return g.player.position.x>2.34 and g.player.position.y>=bank+.94,3.0)
	key(KEY_W,false)
	key(KEY_SPACE,false)
	g.set_physics_process(false)
	print("SWIM TRIAL tier=",tier," bank=",bank," escaped=",escaped," final=",g.player.position)
	return check(escaped==expect,"expected escape="+str(expect)+" bank="+str(bank))
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	if solo or host:
		for tier in range(7): fixture(g,2+tier*3,19,tier)
		fixture(g,23,20,0)
		fixture(g,26,21,0)
		g.refresh_bucket_water()
		for i in range(400): g.advance_water(.2)
		for p:Vector3i in [Vector3i(-7,19,2),Vector3i(1,19,2),Vector3i(-7,19,17),Vector3i(1,19,17)]: g.build_sector(g.sector_at(p))
		if host:
			g.lan.save_now()
			print("SWIM HOST FIXTURE READY")
	if not solo:
		if not check(await wait_for(func():return g.lan.ready_for_play and (g.lan.participants.size()==2 if host else g.block_at(Vector3i(1,19,2))==g.WATER),30),"real LAN ready with host fixture"):return
		for i in range(400): g.advance_water(.2)
	# Keep each participant in separate runs, not colliding with one another.
	if host:
		g.player.position=Vector3(8.5,20.0,8.5)
		if not check(await wait_for(func(): return g.lan.participants.size()==1,70),"guest finished and left host"): return
		print("SWIM SHORE HOST OK")
		quit(0)
		return
	for tier in range(7):
		if not await trial(g,2+tier*3,19,tier,true): return
	if not await trial(g,23,20,0,true): return
	if not await trial(g,26,21,0,false): return
	if not solo:
		g.lan.begin_leave()
		if not check(await wait_for(func(): return g.lan.leave_finished,10) and g.lan.leave_ok,"guest graceful leave saved"): return
	print("SWIM SHORE SOLO OK" if solo else "SWIM SHORE GUEST OK")
	quit(0)
