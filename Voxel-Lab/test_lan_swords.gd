extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const WOOD_SWORD:=16
const STONE_SWORD:=23
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:
		errors+=1
		printerr("LAN SWORD FAIL: "+msg)
	return ok
func until(test:Callable,seconds:float=8.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if test.call():return true
		await create_timer(.05).timeout
	return test.call()
func empty(g:Node)->void:
	for k:int in g.inventory_kinds():
		if g.durable_item(k):g.equipment_items(k).clear()
		else:g.change_stock(k,-g.stock(k))
func peer(hosting:bool)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="SwordHost" if hosting else "SwordGuest"
	root.add_child(g)
	g.set_physics_process(false)
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s)
	g.lan=s
	if not s.start(g,hosting,"127.0.0.1",true,prefix+"_host.json",prefix+"_guest.json","Sword"):return null
	return s
func close_pair(host:Node,guest:Node)->void:
	host.set_process(false);guest.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	guest.game.queue_free();host.game.queue_free()
	await process_frame
	await process_frame
func book_index(g:Node,kind:int)->int:
	for i in range(g.recipe_patterns.size()):
		if int(g.recipe_patterns[i][0])==kind:return i+1
	return 0
func craft_book(g:Node,kind:int,bench:Vector3i)->bool:
	g.set_inventory(true,true,bench)
	g._set_recipe_book(true)
	await process_frame
	var index:=book_index(g,kind)
	if not check(index>0,"book entry "+str(kind)):return false
	var button:Button=g.recipe_book_grid.get_child(index-1)
	g.recipe_only_available=true
	g._refresh_recipe_book_availability(true)
	check(button.visible and bool(button.get_meta("recipe_available")),"available filter and border "+str(kind))
	g._select_book_recipe(index)
	check(g.craft_grid_result()==Vector2i(kind,1) and not g.craft_result_button.disabled,"real grid "+str(kind))
	var before:int=g.stock(kind)
	g.take_craft_result(false)
	var ok:=await until(func():return g.stock(kind)==before+1 and g.tool_remaining(kind)>0)
	check(ok,"craft result + wear "+str(kind))
	g.set_inventory(false)
	return ok
func run()->void:
	for mat:int in [10,3]:
		for c:int in range(3):
			var p:Array=[0,0,0,0,0,0,0,0,0];p[c]=mat;p[c+3]=mat;p[c+6]=11
			check(LAN.craft_preview(p)==Vector2i(WOOD_SWORD if mat==10 else STONE_SWORD,1),"valid shifted sword")
	check(LAN.craft_preview([10,10,11,0])==Vector2i.ZERO and LAN.craft_preview([10,0,0,3,0,0,11,0,0])==Vector2i.ZERO,"no 2x2 or mixed recipe")
	check(WOOD_SWORD in STORE.ITEMS and STONE_SWORD in STORE.ITEMS and STORE.inventory_stack_size(WOOD_SWORD)==1 and STORE.inventory_stack_size(STONE_SWORD)==1,"durable physical item kind")
	check(STORE.tool_max(WOOD_SWORD)==30 and STORE.tool_max(STONE_SWORD)==90,"durability maxima")
	var g:Node=load("res://lab.tscn").instantiate();root.add_child(g);g.set_physics_process(false)
	await process_frame;await physics_frame
	empty(g)
	g.change_stock(10,2);g.change_stock(3,2);g.change_stock(11,2)
	var bench:=Vector3i(3,23,3)
	g.changes[bench]=15
	await craft_book(g,WOOD_SWORD,bench)
	await craft_book(g,STONE_SWORD,bench)
	check(g.stock(10)==0 and g.stock(3)==0 and g.stock(11)==0,"solo exact ingredients")
	check(g.assign_slot(1,WOOD_SWORD) and not g.start_mining(bench),"solo sword cannot mine")
	g.queue_free();await process_frame
	prefix="user://lan_swords_"+STORE.token()
	var host:=peer(true);var guest:=peer(false)
	if host==null or guest==null or not await until(func():return guest.ready_for_play and host.participants.size()==2,20.0):
		check(false,"actual ENet");quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	# Place two real peers and a reachable bench above terrain in a controlled space.
	host.game.player.position=Vector3(3.5,23,5.0)
	guest.game.player.position=Vector3(5.5,23,5.0)
	host._capture_host()
	check(await until(func():return host.positions[id].distance_to(guest.game.player.position)<.2),"guest pose sync")
	bench=Vector3i(4,23,4)
	host.game.changes[bench]=15;guest.game.changes[bench]=15
	for peer_id:int in [1,id]:
		check(host._stock_add(peer_id,10,2) and host._stock_add(peer_id,3,2) and host._stock_add(peer_id,11,2),"authority material")
		host._send_stock(peer_id)
	check(await until(func():return guest.game.stock(10)==2 and guest.game.stock(3)==2 and guest.game.stock(11)==2),"guest receives ingredients")
	# Wrong bench doesn't spend anything.
	guest.request_craft([10,0,0,10,0,0,11,0,0],1,Vector3i(100,100,100))
	check(await until(func():return not guest.craft_pending),"invalid craft response")
	check(guest.game.stock(WOOD_SWORD)==0 and guest.game.stock(10)==2,"invalid bench no craft")
	await create_timer(.2).timeout
	for session:Node in [host,guest]:
		await craft_book(session.game,WOOD_SWORD,bench)
		await create_timer(.2).timeout
		await craft_book(session.game,STONE_SWORD,bench)
		await create_timer(.2).timeout
		check(session.game.stock(10)==0 and session.game.stock(3)==0 and session.game.stock(11)==0,"LAN exact material debit")
		check(session.game.stock(WOOD_SWORD)==1 and session.game.stock(STONE_SWORD)==1 and session.game.equipment_items(WOOD_SWORD)==[30] and session.game.equipment_items(STONE_SWORD)==[90],"LAN local wear synced")
	for peer_id:int in [1,id]:
		check(int(host.inventories[peer_id].get(WOOD_SWORD,0))==1 and int(host.inventories[peer_id].get(STONE_SWORD,0))==1 and STORE.valid_profile(host.profiles[host.participants[peer_id]]),"one each valid authority profile")
	check(host.game.assign_slot(1,WOOD_SWORD) and guest.game.assign_slot(1,STONE_SWORD),"selected physical swords")
	check(await until(func():return host._held_item_kind(1)==WOOD_SWORD and host._held_item_kind(id)==STONE_SWORD),"authoritative held sword IDs")
	check(host.request_mining_begin(bench,WOOD_SWORD)==0 and guest.request_mining_begin(bench,STONE_SWORD)==0,"swords not mining tools")
	check(host._mining_sword_equipped(1) and host._mining_sword_equipped(id) and not host._valid_mining_tool(id,0),"authority rejects empty-hand mining bypass")
	# Actual game goblin hit then player hit, HP and wear from authority.
	host.game.goblin.position=Vector3(4.5,23,6.0)
	host.game.goblin_health=100;host.game.goblin_waiting_spawn=false;host.game.goblin.show()
	host.request_mob_attack(0)
	check(host.game.goblin_health==75 and host.game.equipment_items(WOOD_SWORD)==[29],"host wooden sword mob 25 and one wear")
	guest.request_mob_attack(0)
	check(await until(func():return host.game.goblin_health==40 and guest.game.equipment_items(STONE_SWORD)==[89]),"guest stone sword mob 35 and one wear")
	guest.request_mob_attack(0)
	await create_timer(.12).timeout
	check(host.game.goblin_health==40 and guest.game.equipment_items(STONE_SWORD)==[89],"cooldown no duplicate wear")
	await create_timer(.5).timeout
	var guest_hp:int=guest.game.health
	host.request_attack(id)
	check(await until(func():return guest.game.health==guest_hp-25 and host.game.equipment_items(WOOD_SWORD)==[28]),"real PvP wood damage/wear")
	await create_timer(.5).timeout
	var host_hp:int=host.game.health
	guest.request_attack(1)
	check(await until(func():return host.game.health==host_hp-35 and guest.game.equipment_items(STONE_SWORD)==[88]),"real PvP stone damage/wear")
	check(host.save_now(),"save actual LAN profiles")
	await close_pair(host,guest)
	host=peer(true);guest=peer(false)
	if host==null or guest==null or not await until(func():return guest.ready_for_play,20.0):
		check(false,"LAN reconnect");quit(1);return
	check(host.game.equipment_items(WOOD_SWORD)==[28] and host.game.equipment_items(STONE_SWORD)==[90] and guest.game.equipment_items(WOOD_SWORD)==[30] and guest.game.equipment_items(STONE_SWORD)==[88],"rejoin exact wear")
	check(host.game.stock(WOOD_SWORD)==1 and guest.game.stock(STONE_SWORD)==1 and host.game.slot_items[0]==WOOD_SWORD and guest.game.slot_items[0]==STONE_SWORD,"rejoin slots and no duplicate")
	await close_pair(host,guest)
	print("LAN SWORDS TEST errors=",errors)
	quit(1 if errors else 0)
