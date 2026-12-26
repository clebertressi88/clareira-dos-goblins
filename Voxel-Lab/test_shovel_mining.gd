extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const CELLS: Array[Vector3i]=[Vector3i(2,19,2),Vector3i(2,19,1),Vector3i(2,19,0),Vector3i(2,19,-1)]
func _initialize() -> void: run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok: printerr("SHOVEL FAIL: "+why); quit(1)
	return ok
func wait_for(f:Callable,seconds:float)->bool:
	for i in range(ceili(seconds*40)):
		if f.call(): return true
		await create_timer(.025).timeout
	return f.call()
func fixture(g:Node)->void:
	for i in range(CELLS.size()): g.changes[CELLS[i]]=g.DIRT if i%2==0 else g.GRASS
	for p in [CELLS[0],CELLS[3]]: g.build_sector(g.sector_at(p))
func settle()->void:
	await physics_frame
	await physics_frame
	await process_frame
func hit_cell(hit:Dictionary)->Vector3i:
	if hit.is_empty(): return Vector3i(999,-999,999)
	var p:Vector3=hit.position-hit.normal*.015
	return Vector3i(floori(p.x),floori(p.y),floori(p.z))
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for material:int in [g.DIRT,g.GRASS]:
		if not check(is_equal_approx(LAN.mining_duration(material,g.ITEM_WOOD_SHOVEL),.28) and is_equal_approx(LAN.mining_duration(material,g.ITEM_STONE_SHOVEL),.16) and is_equal_approx(LAN.mining_duration(material,0),.5),"new shovel and unchanged hand duration"):return
	for item:int in [0,g.ITEM_WOOD_SHOVEL,g.ITEM_STONE_SHOVEL]:
		if not check(is_equal_approx(LAN.mining_duration(g.SAND,item),.5) and is_equal_approx(LAN.mining_duration(g.STONE,item),5.1),"sand/rock unchanged"):return
	if solo or host: fixture(g)
	if host:
		g.player.position=Vector3(8.5,20,8.5)
		print("SHOVEL HOST READY")
		if not check(await wait_for(func():return g.lan.ready_for_play and g.lan.participants.size()==2,30),"guest admitted"):return
		var id:=0
		for peer:int in g.lan.participants:
			if peer!=1: id=peer
		if not check(g.lan._give_ground_tool(id,g.ITEM_WOOD_SHOVEL,30,1) and g.lan._give_ground_tool(id,g.ITEM_STONE_SHOVEL,90,1),"host grants valid separate tools"):return
		g.lan._send_stock(id)
		g.lan._send_tools(id)
		var seen:Dictionary={}
		for i in range(2000):
			if g.lan.mine_tickets.has(id):
				var ticket:Dictionary=g.lan.mine_tickets[id]
				var expected:=280 if int(ticket.tool)==g.ITEM_WOOD_SHOVEL else 160
				if not check(absi(int(ticket.duration)-expected)<=1,"authoritative ticket duration"):return
				seen[int(ticket.tool)]=true
			if g.lan.participants.size()==1: break
			await create_timer(.02).timeout
		if not check(seen.size()==2,"host observed both real tickets"):return
		for cell in CELLS:
			if not check(g.block_at(cell)==g.AIR,"host confirmed all four excavations"):return
		print("SHOVEL LAN HOST OK")
		quit(0)
		return
	if solo:
		g.grant_tool(g.ITEM_WOOD_SHOVEL,30)
		g.grant_tool(g.ITEM_STONE_SHOVEL,90)
	else:
		if not check(await wait_for(func():return g.lan.ready_for_play and g.tool_remaining(g.ITEM_WOOD_SHOVEL)==30 and g.tool_remaining(g.ITEM_STONE_SHOVEL)==90,30),"authoritative tools and blocks delivered"):return
	g.player.position=Vector3(2.5,18,4.5)
	g.player.rotation=Vector3.ZERO
	g.camera.rotation=Vector3.ZERO
	g.selected=1
	await settle()
	if not solo: await create_timer(.35).timeout
	for group in range(2):
		await settle()
		var tool:int=g.ITEM_WOOD_SHOVEL if group==0 else g.ITEM_STONE_SHOVEL
		var old:float=.21 if group==0 else .12
		var duration:float=.28 if group==0 else .16
		var uses:int=g.tool_remaining(tool)
		if not check(g.assign_slot(1,tool),"assign physical shovel"):return
		if not solo and not check(await wait_for(func():return not g.lan.hotbar_pending and g.selected_material()==tool,5),"authoritative shovel assigned"):return
		if not check(is_equal_approx(g.mining_seconds(g.DIRT,tool),duration),"actual local duration"):return
		var first:Vector3i=CELLS[group*2]
		if not check(hit_cell(g.mining_ray())==first,"real camera ray targets dirt"):return
		if not solo:
			g.lan.request_mining_begin(first,tool)
			await create_timer(.04).timeout
			g.lan.request_mining_finish(first,tool)
			await create_timer(.20).timeout
			if not check(g.block_at(first)==g.DIRT and g.tool_remaining(tool)==uses,"early host finish rejected, no wear"):return
		if not check(g.start_mining(first),"start continuous click gesture"):return
		for offset in range(2):
			var cell:Vector3i=CELLS[group*2+offset]
			if offset>0:
				await settle()
				g.step_mining_hold(.001,true,g.mining_ray())
				if not check(g.mining_cell==cell and g.mining_elapsed==0.0,"next block fresh held timer, no additional click"):return
			if solo:
				g.step_mining_hold(old,true,g.mining_ray())
				if not check(g.block_at(cell)!=g.AIR and g.tool_remaining(tool)==uses-offset,"old fast duration no longer breaks block"):return
				g.step_mining_hold(duration-old+.005,true,g.mining_ray())
			else:
				var elapsed:=0.0
				while g.mining_kind!=g.AIR and elapsed<duration+.12+.025:
					await create_timer(.02).timeout
					g.step_mining_hold(.02,true,g.mining_ray())
					elapsed+=.02
				if not check(await wait_for(func():return g.block_at(cell)==g.AIR and g.tool_remaining(tool)==uses-offset-1,2),"host accepted elapsed, exactly one wear"):return
				g.confirm_mining_finish(.01)
			if not check(g.block_at(cell)==g.AIR and g.tool_remaining(tool)==uses-offset-1,"new duration breaks once, wear once"):return
		g.cancel_mining()
	if not solo:
		g.lan.begin_leave()
		if not check(await wait_for(func():return g.lan.leave_finished,10) and g.lan.leave_ok,"saved graceful leave"):return
	print("SHOVEL SOLO OK" if solo else "SHOVEL LAN GUEST OK")
	quit(0)
