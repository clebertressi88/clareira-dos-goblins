extends SceneTree
const STORE=preload("res://lan_store.gd")
const A:=Vector3i(2,19,2)
const B:=Vector3i(2,19,1)
const C:=Vector3i(2,19,0)
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("MINING BREAK LAN FAIL: "+msg);quit(1)
	return ok
func wait_for(predicate:Callable,seconds:=20.0)->bool:
	for i in range(ceili(seconds*20)):
		if predicate.call():return true
		await create_timer(.05).timeout
	return predicate.call()
func settle()->void:
	await physics_frame;await physics_frame;await process_frame
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host"
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var l:Node=g.lan
	if host:
		for cell in [A,B,C]:g.changes[cell]=g.STONE
		g.build_sector(g.sector_at(A))
		g.player.position=Vector3(8.5,18,2.5)
		print("MINING BREAK HOST READY")
		if not check(await wait_for(func():return l.participants.size()==2),"guest connected"):return
		var id:=0
		for peer:int in l.participants:
			if peer!=1:id=peer
		if not check(l._give_ground_tool(id,g.ITEM_STONE_PICK,1,1),"one-use pickaxe fixture"):return
		l._send_stock(id);l._send_tools(id)
		if not check(await wait_for(func():return l.participants.size()==1,30.0),"guest completes and exits"):return
		var total:=0
		for row:Dictionary in l.ground_drops.values():
			if int(row.kind)==g.STONE:total+=int(row.amount)
		if not check(g.block_at(A)==g.AIR and g.block_at(B)==g.AIR and g.block_at(C)==g.STONE and total==1,"one tool drop, no bare-hand loot, third intact"):return
		if not check(l.save_now(),"save without duplicate materials"):return
		print("MINING BREAK LAN HOST OK")
		quit(0);return
	if not check(await wait_for(func():return l.ready_for_play and g.stock(g.ITEM_STONE_PICK)==1 and g.tool_remaining(g.ITEM_STONE_PICK)==1),"last use arrives"):return
	g.player.position=Vector3(2.5,18,4.5)
	g.player.rotation=Vector3.ZERO;g.camera.rotation=Vector3.ZERO
	if not check(g.assign_slot(1,g.ITEM_STONE_PICK),"request physical allocation"):return
	if not check(await wait_for(func():return not l.hotbar_pending and g.selected_material()==g.ITEM_STONE_PICK),"slot confirmed"):return
	await settle();await create_timer(.5).timeout
	if not check(g.start_mining(A),"start actual held mining"):return
	var saw_break:=false
	var saw_hand:=false
	var token:int=g.mining_network_token
	var deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
		await create_timer(.02).timeout
		g.step_mining_hold(.02,true,g.mining_ray())
		if g.block_at(A)==g.AIR and g.stock(g.ITEM_STONE_PICK)==0:
			saw_break=true
			if not check(g.selected_material()==g.AIR and g.mining_hold_active,"server confirmed final use; hold retained"):return
		if g.mining_cell==B and g.mining_kind==g.STONE:
			saw_hand=true
			if not check(g.mining_network_tool==0 and g.mining_network_token!=token,"fresh hand mining ticket"):return
		if g.block_at(B)==g.AIR and g.mining_finish_pending.is_empty():break
	if not check(saw_break and saw_hand and g.block_at(B)==g.AIR and g.stock(g.ITEM_STONE_PICK)==0,"successive hand operation without extra click"):return
	# Switching to another empty slot ends a held action, even though item kind is AIR in both slots.
	g.selected=2
	g.step_mining_hold(.02,true,g.mining_ray())
	if not check(not g.mining_hold_active and g.block_at(C)==g.STONE,"intentional different slot cancels hold"):return
	l.begin_leave()
	if not check(await wait_for(func():return l.leave_finished and l.leave_ok,10.0),"saved exit"):return
	print("MINING BREAK LAN GUEST OK")
	quit(0)
