extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const SOURCE:=Vector3i(3,18,3)
const DEST:=Vector3i(6,18,3)
const SECOND:=Vector3i(16,18,3)
const POS_A:=Vector3(3.5,18.0,5.5)
const POS_B:=Vector3(16.5,18.0,5.5)
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if ok: return true
	printerr("BUCKET LAN FAIL: "+why)
	quit(1)
	return false
func wait_for(predicate: Callable,seconds: float=20.0) -> bool:
	for i in range(ceili(seconds*10.0)):
		if predicate.call(): return true
		await create_timer(.1).timeout
	return predicate.call()
func request(l: Node,cell: Vector3i,kind: int) -> bool:
	l.request_bucket(cell,kind)
	return await wait_for(func(): return not l.bucket_pending,8.0)
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host"
	var resume: bool="resume" in args
	var g: Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var l: Node=g.lan
	if not check(is_instance_valid(l) and g.lan_mode,"actual game entry LAN"): return
	if host:
		if not resume:
			for p in [SOURCE,DEST,SECOND]: g.changes[p+Vector3i.DOWN]=g.STONE
			g.custom_water_sources[SOURCE]=true
			g.custom_water_sources[SECOND]=true
			g.recompute_water({},true)
		else:
			if not check(g.custom_water_sources.has(DEST) and not g.custom_water_sources.has(SOURCE) and not g.custom_water_sources.has(SECOND),"host actual source save restored"): return
		if not check(l.save_now(),"host actual save"): return
		print("BUCKET HOST READY")
		if not check(await wait_for(func(): return l.participants.size()==2),"real peer joined"): return
		var id:=0
		for peer: int in l.participants:
			if peer!=1: id=peer
		if not resume:
			if not check(l._stock_add(id,10,9) and l._stock_add(id,43,9),"fixture materials host grants"): return
			l._send_stock(id)
		if not check(await wait_for(func(): return l.participants.size()==1,50.0),"guest completed and disconnected"): return
		if not check(l.save_now() and g.custom_water_sources.has(DEST) and not g.custom_water_sources.has(SOURCE) and not g.custom_water_sources.has(SECOND),"authoritative water state persisted"): return
		var saved: Dictionary=STORE.load_recovery(l.world_path)["data"]
		for identity in saved["profiles"]:
			if identity=="host": continue
			var inv:=STORE.inventory_from_rows(saved["profiles"][identity]["inventory"])
			var tools:=STORE.tools_from_rows(saved["profiles"][identity].get("tools",[]))
			if not check(int(inv.get(12,0))==3 and int(inv.get(63,0))==2 and int(inv.get(64,0))==1 and tools.get(12)==[3,4,4] and tools.get(63)==[20,20] and tools.get(64)==[19],"guest inventory and wear in actual host save"): return
		print("BUCKET HOST OK: persistent moved source and exact wear")
		quit(0)
		return
	if not check(await wait_for(func(): return l.ready_for_play),"guest ready after real snapshot"): return
	if resume:
		if not check(g.custom_water_sources.has(DEST) and not g.custom_water_sources.has(SOURCE) and not g.custom_water_sources.has(SECOND) and g.stock(12)==3 and g.tool_remaining(12)==3 and g.stock(63)==2 and g.tool_remaining(63)==20 and g.stock(64)==1 and g.tool_remaining(64)==19,"rejoin restores moved source and full/empty wear"): return
	else:
		if not check(g.custom_water_sources.has(SOURCE) and g.custom_water_sources.has(SECOND),"initial water source snapshot before playing"): return
		if not check(await wait_for(func(): return g.stock(10)==9 and g.stock(43)==9),"fixture materials received"): return
		l.request_craft([10,0,10,0,10,0,0,0,0])
		if not check(await wait_for(func(): return not l.craft_pending and g.stock(12)==1 and g.tool_remaining(12)==4),"real LAN wood V craft"): return
		await create_timer(.15).timeout
		l.request_craft([43,0,43,0,43,0,0,0,0])
		if not check(await wait_for(func(): return not l.craft_pending and g.stock(63)==1 and g.tool_remaining(63)==20),"real LAN iron V craft"): return
		g.player.position=POS_A
		g.ensure_near(POS_A)
		await create_timer(.5).timeout
		if not check(g.assign_slot(1,12),"assign wooden bucket to physical hotbar"):return
		if not check(await wait_for(func():return not l.hotbar_pending and g.selected_material()==12),"host confirms bucket in hotbar"):return
		g.camera.look_at(Vector3(SOURCE)+Vector3.ONE*.5)
		g.lan_right_click(false)
		if not check(await wait_for(func(): return not l.bucket_pending and g.stock(13)==1 and g.tool_remaining(13)==4 and not g.custom_water_sources.has(SOURCE),8.0),"actual camera right-click pickup, source removed, no wear"): return
		await create_timer(.15).timeout
		if not check(await request(l,DEST+Vector3i.DOWN,13) and g.stock(13)==1 and g.tool_remaining(13)==4,"solid placement denied without wear"): return
		await create_timer(.15).timeout
		if not check(await request(l,DEST,13) and g.stock(12)==1 and g.tool_remaining(12)==3 and g.custom_water_sources.has(DEST),"actual LAN source placed, wood loses exactly one"): return
		var old_serial: int=l.bucket_serial
		l._bucket_request.rpc_id(1,DEST,13,old_serial)
		await create_timer(.25).timeout
		if not check(g.stock(12)==1 and g.tool_remaining(12)==3,"old serial replay cannot spend another bucket use"): return
		if not check(await request(l,SECOND,63) and g.stock(63)==1 and g.tool_remaining(63)==20,"out-of-reach request denied"): return
		g.player.position=POS_B
		g.ensure_near(POS_B)
		await create_timer(.5).timeout
		if not check(await request(l,SECOND,63) and g.stock(64)==1 and g.tool_remaining(64)==20,"iron pickup exact full type"): return
		await create_timer(.15).timeout
		if not check(await request(l,SECOND,64) and g.stock(63)==1 and g.tool_remaining(63)==19,"iron pour exact one use"): return
		await create_timer(.15).timeout
		if not check(await request(l,SECOND,63) and g.stock(64)==1 and g.tool_remaining(64)==19 and not g.custom_water_sources.has(SECOND),"iron filled again remains wear19; custom source removed"): return
		await create_timer(.15).timeout
		l.request_craft([10,0,10,0,10,0,0,0,0],2)
		if not check(await wait_for(func(): return not l.craft_pending and g.stock(12)==3 and g.equipment_items(12)==[3,4,4]),"LAN batch wood adds two fresh buckets without resetting worn one"): return
		await create_timer(.15).timeout
		l.request_craft([43,0,43,0,43,0,0,0,0],2)
		if not check(await wait_for(func(): return not l.craft_pending and g.stock(63)==2 and g.equipment_items(63)==[20,20] and g.equipment_items(64)==[19]),"LAN batch iron exact separate full and empty wear"): return
	l.begin_leave()
	if not check(await wait_for(func(): return l.leave_finished,8.0) and l.leave_ok,"guest change persistence confirmed"): return
	print("BUCKET GUEST OK: "+("resume" if resume else "V craft, camera pickup, server place/reach/replay and exact wear"))
	quit(0)
