extends SceneTree
const MARK1:=Vector3i(0,22,0)
const MARK2:=Vector3i(1,22,0)
const MARK3:=Vector3i(2,22,0)
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("GOBLIN SPAWN FAIL: "+why);quit(1)
	return ok
func wait_for(f:Callable,seconds:float)->bool:
	for i in range(ceili(seconds*20)):
		if f.call():return true
		await create_timer(.05).timeout
	return f.call()
func flat(a:Vector3,b:Vector3)->float:
	return Vector2(a.x-b.x,a.z-b.z).length()
func natural_feet(g:Node,x:int,z:int)->Vector3:
	return Vector3(x+.5,g.height_at(x,z)+1.04,z+.5)
func valid_spawn(g:Node,players:Array[Vector3])->bool:
	var pos:Vector3=g.goblin.position
	if not check(pos.is_finite() and g.goblin_health==100 and g.goblin.visible and not g.goblin_waiting_spawn and g.goblin.collision_layer==2,"active safe goblin"):return false
	var nearest:=INF
	for p:Vector3 in players:
		var dist:=flat(p,pos)
		if not check(dist>=g.GOBLIN_SPAWN_MIN_DISTANCE,"at least 20 blocks from ALL players"):return false
		nearest=minf(nearest,dist)
	if not check(nearest<=g.GOBLIN_SPAWN_MAX_DISTANCE and g.chunks.has(g.sector_at(g.goblin_step_cell(pos))),"within 32 and loaded real chunk"):return false
	return true

func protect_fixture(g:Node)->bool:
	var pos:Vector3=g.goblin.position
	var cell:Vector3i=g.goblin_step_cell(pos)
	var players:Array[Vector3]=g.goblin_spawn_players()
	if not check(g.goblin_spawn_candidate(cell,players,g.goblin_spawn_safety()),"unprotected natural site is a real candidate"):return false
	var torch:=cell+Vector3i(1,1,0)
	g.changes[torch]=g.TORCH
	g.torch_cells[torch]=true
	if not check(g.goblin_spawn_near_torch(pos,g.goblin_spawn_safety().torches) and not g.goblin_spawn_candidate(cell,players,g.goblin_spawn_safety()),"any actual torch, even no rendered light, prevents spawn"):return false
	g.torch_cells.erase(torch)
	g.changes.erase(torch)
	var build:=cell+Vector3i(3,1,0)
	g.changes[build]=g.PLANKS
	if not check(not g.goblin_spawn_candidate(cell,players,g.goblin_spawn_safety()),"near house construction denied"):return false
	g.changes.erase(build)
	var roof:=cell+Vector3i.UP*4
	g.changes[roof]=g.PLANKS
	if not check(not g.goblin_spawn_candidate(cell,players,g.goblin_spawn_safety()),"under roof denied"):return false
	g.changes.erase(roof)
	var touched:Array[Vector3i]=[]
	for dx in range(-20,21):
		for dz in range(-20,21):
			if maxi(absi(dx),absi(dz))!=20:continue
			var p:=cell+Vector3i(dx,1,dz)
			if not g.changes.has(p):
				g.changes[p]=g.WOOD_FENCE
				touched.append(p)
	if not check(g.goblin_spawn_near_build(cell,g.goblin_spawn_safety().built) and not g.goblin_spawn_candidate(cell,players,g.goblin_spawn_safety()),"enclosed natural-ground yard denied without light"):return false
	for p in touched:g.changes.erase(p)
	return true

func cooldown_test(g:Node)->bool:
	var original:Vector3=g.goblin.position
	if not check(g.damage_goblin(100) and is_equal_approx(g.goblin_respawn_timer,g.GOBLIN_RESPAWN_SECONDS),"60-second death cooldown"):return false
	g.advance_goblin(59.0)
	if not check(g.goblin_health==0 and not g.goblin.visible and g.goblin.position==original,"no premature respawn at 59 seconds"):return false
	g.advance_goblin(1.0)
	if not check(valid_spawn(g,g.goblin_spawn_players()),"safe respawn after 60 seconds"):return false
	# Disappearing collision sector retires the live mob without a teleport.
	g.goblin.position=Vector3(5000,18,5000)
	var old:Vector3=g.goblin.position
	g.advance_goblin(.02)
	if not check(g.goblin_waiting_spawn and not g.goblin.visible and g.goblin.collision_layer==0 and g.goblin.position==old and g.goblin_spawn_retry==g.GOBLIN_RESPAWN_SECONDS,"unloaded live mob waits, never teleports near player"):return false
	g.advance_goblin(59.0)
	if not check(g.goblin_waiting_spawn and g.goblin.position==old,"unloaded respawn cooldown not shortened"):return false
	# No candidate when no loaded collision: no unsafe fallback.
	var loaded:Dictionary=g.chunks
	g.chunks={}
	var previous_sequence:int=g.goblin_spawn_sequence
	g.advance_goblin(1.0)
	if not check(g.goblin_waiting_spawn and g.goblin.position==old and g.goblin_spawn_retry==g.GOBLIN_SPAWN_RETRY_SECONDS and g.goblin_spawn_sequence==previous_sequence+1,"no fallback, bounded five-second retry"):return false
	g.advance_goblin(4.9)
	if not check(g.goblin_waiting_spawn and g.goblin_spawn_sequence==previous_sequence+1,"no repeated every-frame search"):return false
	g.chunks=loaded
	g.advance_goblin(.2)
	if not check(valid_spawn(g,g.goblin_spawn_players()),"loaded safe sector restores actor after cooldown"):return false
	return true

func announce(l:Node,g:Node,p:Vector3i)->void:
	l._apply_block(p,g.PLANKS,0,0,0)
	for id:int in l.participants:
		if id!=1:l._commit_block.rpc_id(id,p,g.PLANKS,0,0,0)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	if solo:
		if not valid_spawn(g,g.goblin_spawn_players()) or not protect_fixture(g):return
		var samples:Dictionary={}
		var start:=Time.get_ticks_usec()
		for i in range(16):
			var site:Vector3=g.goblin_spawn()
			if not check(site.is_finite() and flat(site,g.player.position)>=20.0 and flat(site,g.player.position)<=32.0,"varied safe sample"):return
			samples[site]=true
		if not check(samples.size()>=12,"successive lives choose varied locations"):return
		print("GOBLIN SPAWN sample unique=",samples.size()," average_ms=",float(Time.get_ticks_usec()-start)/16000.0)
		var previous:Vector3=g.goblin.position
		var sequence:int=g.goblin_spawn_sequence
		g.player.rotation.y+=PI
		g.camera.rotation.x=-.4
		g.advance_goblin(.016)
		if not check(g.goblin_spawn_sequence==sequence and g.goblin.position.distance_to(previous)<.2,"changing camera never relocates goblin"):return
		if not cooldown_test(g):return
		print("GOBLIN SPAWN SOLO OK")
		quit(0)
		return
	var l:Node=g.lan
	if host:
		l.set_physics_process(false)
		g.player.position=natural_feet(g,0,0)
		g.ensure_near(g.player.position)
		print("GOBLIN SPAWN HOST READY")
		if not check(await wait_for(func():return l.ready_for_play and l.participants.size()==3,30),"two real guests admitted"):return
		if not check(await wait_for(func():
			var good:=0
			for id:int in l.participants:
				if id!=1 and l.positions.has(id) and absf(absf(float(l.positions[id].x)-.5)-24.0)<.5:good+=1
			return good==2
		,15),"two accepted distinct player positions"):return
		var targets:Dictionary={1:g.player.position}
		for id:int in l.participants:
			if id!=1:targets[id]=l.positions[id]
		g.lan_advance_mobs(.02,targets)
		if not valid_spawn(g,g.goblin_spawn_players()) or not protect_fixture(g):return
		announce(l,g,MARK1)
		await create_timer(1.5).timeout
		var old:Vector3=g.goblin.position
		g.goblin.position=Vector3(5000,18,5000)
		g.lan_advance_mobs(.02,targets)
		if not check(g.goblin_waiting_spawn and not g.goblin.visible and g.goblin.position.x==5000,"authority retires unloaded mob without relocation"):return
		announce(l,g,MARK2)
		await create_timer(1.5).timeout
		g.advance_goblin(59.0)
		if not check(g.goblin_waiting_spawn and not g.goblin.visible,"host preserves cooldown"):return
		g.advance_goblin(1.0)
		if not valid_spawn(g,g.goblin_spawn_players()):return
		announce(l,g,MARK3)
		await create_timer(2.0).timeout
		if not check(await wait_for(func():return l.participants.size()==1,30),"guests completed observation"):return
		print("GOBLIN SPAWN HOST OK first=",old," second=",g.goblin.position," peers=3")
		quit(0)
		return
	var side:=-24 if "nome=SpawnB" in args else 24
	if not check(await wait_for(func():return l.ready_for_play,30),"real guest connected"):return
	g.player.position=natural_feet(g,side,0)
	g.ensure_near(g.player.position)
	if not check(await wait_for(func():return g.block_at(MARK1)==g.PLANKS and g.lan_goblin_remote.size()==9 and bool(g.lan_goblin_remote[3]),20),"remote authoritative first spawn"):return
	var first:Vector3=g.lan_goblin_to
	if not check(flat(first,g.player.position)>=20.0,"first spawn distant from real guest"):return
	if not check(await wait_for(func():return g.block_at(MARK2)==g.PLANKS and g.lan_goblin_remote.size()==9 and not bool(g.lan_goblin_remote[3]) and g.goblin.collision_layer==0,15),"remote hidden during lost-sector cooldown"):return
	if not check(await wait_for(func():return g.block_at(MARK3)==g.PLANKS and g.lan_goblin_remote.size()==9 and bool(g.lan_goblin_remote[3]),15),"remote safe new life"):return
	if not check(flat(g.lan_goblin_to,g.player.position)>=20.0 and g.lan_goblin_from.distance_to(g.lan_goblin_to)<.2,"distant respawn no interpolation dash from old unloaded location"):return
	if side<0:await create_timer(.6).timeout # stagger close for clean loopback logs
	l.begin_leave()
	if not check(await wait_for(func():return l.leave_finished,10) and l.leave_ok,"graceful saved leave"):return
	print("GOBLIN SPAWN GUEST OK side=",side)
	quit(0)
