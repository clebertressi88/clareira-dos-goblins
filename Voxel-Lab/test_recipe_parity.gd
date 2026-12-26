extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var n:=0
var errors:=0
var prefix:String
var views:Array[SubViewport]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("RECIPE PARITY FAIL: "+msg)
	else:print("RECIPE PARITY OK: "+msg)
	return ok
func scene()->Node:
	n+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="RecipeParity"+str(n)
	var view:=SubViewport.new()
	view.name="RecipeParityView"+str(n)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	views.append(view)
	view.add_child(g)
	g.set_physics_process(false)
	g.goblin_health=0
	g.mob_manager.population_tick=-100.0
	for id:int in g.mob_manager.creatures.keys():g.mob_manager.remove_creature(id)
	return g
func peer(host:bool)->Node:
	var g:=scene()
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest"+str(n)+".json","RecipeParity"):return null
	return s
func wait_for(pred:Callable)->bool:
	for i in range(180):
		if pred.call():return true
		await create_timer(.1).timeout
	return false
func flat(g:Node)->Vector3:
	for x in range(-12,12):
		for z in range(-12,12):
			var p:Vector3=g.dry_spawn_column(x,z)
			var q:Vector3=g.dry_spawn_column(x+3,z)
			if p.is_finite() and q.is_finite() and absf(p.y-q.y)<.1 and g.lan_mob_clear_path(p+Vector3.UP,q+Vector3.UP*.5):return p
	return Vector3.INF
func expected_amount(kind:int)->int:
	return int({85:4,89:4,10:4,11:4,46:2,32:4,26:3,48:6,49:3,57:3,29:3,35:4,56:4}.get(kind,1))
func solo_stock(g:Node,needs:Dictionary)->void:
	for k:int in g.inventory_kinds():
		if g.durable_item(k):g.equipment_items(k).clear()
		else:g.change_stock(k,-g.stock(k))
	g.slot_items.assign([0,0,0,0,0,0]);g.slot_amounts.assign([0,0,0,0,0,0]);g.backpack_slots=[]
	for k:int in needs:g.change_stock(k,needs[k])
	g.refresh_inventory()
func lan_stock(host:Node,id:int,needs:Dictionary)->void:
	var rec:Dictionary=host.profiles[host.participants[id]]
	host.inventories[id]=needs.duplicate()
	rec["inventory"]=STORE.inventory_rows(needs)
	rec["slots"]=[0,0,0,0,0,0];rec["hotbar_amounts"]=[0,0,0,0,0,0]
	rec["backpack_slots"]=[];rec["tools"]=[]
	host._send_stock(id);host._send_tools(id)
func check_result(g:Node,kind:int,amount:int)->bool:
	if g.stock(kind)!=amount:return false
	for k:int in g.inventory_kinds():
		if k!=kind and g.stock(k)!=0:return false
	if g.durable_item(kind):return g.tool_remaining(kind)==g.tool_max(kind)
	return true
func run()->void:
	Engine.max_fps=60
	prefix="user://recipe_parity_"+STORE.token()
	var solo:=scene()
	var catalog:Array=[]
	for bench:bool in [false,true]:
		var entries:Array=solo.quick_recipe_catalog(bench)
		solo.lan_mode=true
		check(entries==solo.quick_recipe_catalog(bench),"catalog exactly identical "+str(bench))
		solo.lan_mode=false
		for i in range(entries.size()):
			var entry:Array=entries[i]
			var kind:int=entry[0];var amount:=expected_amount(kind)
			var needs:Dictionary=solo.recipe_ingredients(entry[1])
			catalog.append([bench,i+1,kind,amount,needs,entry[1]])
			check(LAN.craft_preview(entry[1])==Vector2i(kind,amount),"canonical "+str(kind)+" amount "+str(amount))
			solo.set_inventory(false);solo_stock(solo,needs);solo.set_inventory(true,bench)
			check(solo.recipe_patterns==entries,"book entries "+str(kind))
			solo._pick_recipe(i+1)
			check(solo.craft_grid_result()==Vector2i(kind,amount),"solo book preview "+str(kind))
			solo.take_craft_result()
			check(check_result(solo,kind,amount),"solo craft "+str(kind))
	solo.queue_free();await process_frame
	var host:=peer(true);var guest:=peer(false);var other:=peer(false)
	if host==null or guest==null or other==null:check(false,"LAN start");quit(1);return
	if not check(await wait_for(func():return guest.ready_for_play and other.ready_for_play and host.participants.size()==3),"three real ENet peers"):quit(1);return
	host.set_physics_process(false)
	var hg:Node=host.game;var gg:Node=guest.game;var og:Node=other.game
	var gid:int=guest.multiplayer.get_unique_id();var oid:int=other.multiplayer.get_unique_id()
	var bench_cell:=Vector3i(0,20,0);hg.changes[bench_cell]=15;gg.changes[bench_cell]=15;og.changes[bench_cell]=15
	hg.player.position=Vector3(2.5,20,.5);gg.player.position=Vector3(.5,20,2.5);og.player.position=Vector3(-2.5,20,.5)
	if not check(await wait_for(func():return host.positions.has(gid) and host.positions.has(oid) and host.positions[gid].distance_to(gg.player.position)<.1 and host.positions[oid].distance_to(og.player.position)<.1),"authoritative workbench reach"):quit(1);return
	var count:=0
	for row:Array in catalog:
		var use_guest:bool=count%2==0
		var g:Node=gg if use_guest else og;var s:Node=guest if use_guest else other;var id:=gid if use_guest else oid
		count+=1
		g.set_inventory(false);lan_stock(host,id,row[4])
		await create_timer(.15).timeout
		g.set_inventory(true,row[0],bench_cell)
		g._pick_recipe(row[1])
		check(g.craft_grid_result()==Vector2i(row[2],row[3]),"LAN guest book preview "+str(row[2]))
		g.take_craft_result()
		check(await wait_for(func():return not s.craft_pending and check_result(g,row[2],row[3])),"actual guest craft "+str(row[2]))
		check(int(host.inventories[id].get(row[2],0))==row[3],"host stock agrees "+str(row[2]))
		await create_timer(.10).timeout
	print("RECIPE PARITY total catalog entries ",count,", errors ",errors)
	guest.set_process(false);other.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();other.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	for view:SubViewport in views:view.queue_free()
	await process_frame
	quit(1 if errors else 0)
