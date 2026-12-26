extends SceneTree
const A:=Vector3i(2,19,2)
const U:=Vector3i(5,19,1)
func _initialize()->void:run.call_deferred()
func wait_for(f:Callable,seconds:float)->bool:
	for i in range(ceili(seconds*50)):
		if f.call():return true
		await create_timer(.02).timeout
	return f.call()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("MINING ACK DELAY FAIL: "+why);quit(1)
	return ok
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host"
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var l:Node=g.lan
	if host:
		g.changes[A]=g.STONE
		g.build_sector(g.sector_at(A))
		g.player.position=Vector3(5.5,18,2.5)
		print("MINING ACK DELAY HOST READY")
		if not check(await wait_for(func():return l.ready_for_play and l.participants.size()==2,30),"peer joined"):return
		var id:=0
		for peer:int in l.participants:
			if peer!=1:id=peer
		l._give_ground_tool(id,g.ITEM_STONE_PICK,4,1)
		l._send_stock(id)
		l._send_tools(id)
		if not check(await wait_for(func():return l.positions.has(id) and l.positions[id].distance_to(Vector3(2.5,18,4.5))<.25,10),"real pose reached"):return
		# Signal real authoritative chunk update, then deliberately withhold
		# host receive polling so BEGIN/FINISH arrive in the same batch.
		l._apply_block(U,g.DIRT,0,0,0)
		l._commit_block.rpc_id(id,U,g.DIRT,0,0,0)
		multiplayer_poll=false
		await create_timer(1.05).timeout
		root.multiplayer.poll()
		var live:bool=l.mine_tickets.has(id) and g.block_at(A)==g.STONE
		multiplayer_poll=true
		if not check(live,"delayed host still has unelapsed ticket, no premature finish"):return
		if not check(await wait_for(func():return l.participants.size()==1,15),"guest completed and disconnected"):return
		if not check(g.block_at(A)==g.AIR,"authoritative block committed"):return
		print("MINING ACK DELAY HOST OK")
		quit(0)
		return
	if not check(await wait_for(func():return l.ready_for_play and g.tool_remaining(g.ITEM_STONE_PICK)==4,30),"fixture received"):return
	g.player.position=Vector3(2.5,18,4.5)
	g.player.rotation=Vector3.ZERO
	g.camera.rotation=Vector3.ZERO
	if not check(g.assign_slot(1,g.ITEM_STONE_PICK),"request physical pickaxe slot"):return
	if not check(await wait_for(func():return not l.hotbar_pending and g.selected_material()==g.ITEM_STONE_PICK,5),"authoritative pickaxe assigned"):return
	g.selected=1
	if not check(await wait_for(func():return g.block_at(U)==g.DIRT,15),"host chunk update"):return
	await physics_frame
	if not check(g.start_mining(A),"held click armed"):return
	var original_token:int=g.mining_network_token
	var start:=Time.get_ticks_msec()
	var deadline:=start+6000
	var premature:=false
	while Time.get_ticks_msec()<deadline:
		await create_timer(.02).timeout
		g.step_mining_hold(.02,true,g.mining_ray())
		if g.mining_retry_count>0:
			premature=true
			break
		if g.block_at(A)==g.AIR and g.tool_remaining(g.ITEM_STONE_PICK)==3 and g.mining_finish_pending.is_empty():break
	if not check(not premature and g.block_at(A)==g.AIR and g.tool_remaining(g.ITEM_STONE_PICK)==3 and g.mining_network_token==original_token,"full held input waits for host clock then commits once, same token"):return
	print("MINING ACK DELAY GUEST OK elapsed_ms=",Time.get_ticks_msec()-start)
	g.cancel_mining()
	l.begin_leave()
	await wait_for(func():return l.leave_finished,10)
	quit(0)
