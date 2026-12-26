extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const FURNACE=preload("res://furnace_queue.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func check(value:bool,label:String)->bool:
	if not value:
		errors+=1
		printerr("HOTBAR PHYSICAL FAIL: "+label)
	return value
func until(test:Callable,seconds:=15.0)->bool:
	for i in range(ceili(seconds*20)):
		if test.call():return true
		await create_timer(.05).timeout
	return test.call()
func scene()->Node:
	var world:Node=load("res://lab.tscn").instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	return world
func peer(hosting:bool,prefix:String)->Node:
	var world:=scene()
	world.name="HotbarHost" if hosting else "HotbarGuest"
	world.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),world.get_path())
	var lan:=LAN.new()
	lan.name="LAN"
	world.add_child(lan)
	world.lan=lan
	if not lan.start(world,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Hotbar"):return null
	return lan
func run()->void:
	var g:=scene()
	await process_frame;await physics_frame
	var legacy:=STORE.hotbar_reconcile({5:130,3:64,14:2},[5,5,5,3,14,0],[])
	check(legacy["amounts"]==[64,64,2,64,1,0] and int(legacy["backpack"][14])==1,"legacy refs migrate without duplicating")
	check(not STORE.hotbar_counts_valid({5:4},[5,0,0,0,0,0],[5,0,0,0,0,0]),"forged allocation rejected")
	var full:=STORE.hotbar_reconcile({5:1664},[0,0,0,0,0,0],[0,0,0,0,0,0])
	check(STORE.inventory_occupied(full["backpack"])==20 and full["amounts"]==[64,64,64,64,64,64],"26 real stacks")
	check(STORE.inventory_room({5:1664},5,full["slots"],full["amounts"])==0 and STORE.hotbar_move({5:1664},full["slots"],full["amounts"],1,0,5,1).is_empty(),"full blocks return and pickup")
	g.change_stock(g.WOOD,130)
	g.set_inventory(true,false)
	check(g._move_hotbar(0,1,g.WOOD,64),"bag -> slot1")
	check(g.stock(g.WOOD)==130 and g.backpack_stock(g.WOOD)==66 and g.slot_amounts[0]==64,"partition no duplicated stock")
	check(g.inventory_visible_stacks()==[Vector2i(g.WOOD,64),Vector2i(g.WOOD,2)],"backpack-only view")
	check(g._move_hotbar(0,2,g.WOOD,20) and g.backpack_stock(g.WOOD)==46,"partial bag movement")
	check(g._move_hotbar(2,0,g.WOOD,7) and g.slot_amounts[1]==13 and g.backpack_stock(g.WOOD)==53,"partial hotbar return")
	check(not g._move_hotbar(2,1,g.WOOD,5),"max64")
	check(g.clear_hotbar_slot(2) and g.slot_items[1]==0 and g.slot_amounts[1]==0 and g.backpack_stock(g.WOOD)==66,"return blanks slot")
	g._craft_drop(Vector2.ZERO,{"hotbar_slot":1,"hotbar_kind":g.WOOD,"inventory_item":g.WOOD,"inventory_amount":1},0)
	check(g.craft_cells[0]==g.WOOD and g.craft_grid_result()==Vector2i(g.PLANKS,4) and g.stock(g.WOOD)==130,"hotbar->craft virtual")
	g.take_craft_result(false)
	check(g.stock(g.WOOD)==129 and g.stock(g.PLANKS)==4 and g.slot_amounts[0]==63 and g.backpack_stock(g.WOOD)==66,"craft debit exact source")
	g.set_inventory(false)
	var cell:=Vector3i(2,18,2)
	g.player.position=Vector3(cell)+Vector3(.5,.8,.5)
	g.ensure_near(g.player.position)
	var selected_before:int=g.selected
	g.drop_item(cell,g.WOOD)
	var drop_id:int=g.next_apple_id-1
	g.apple_drops[drop_id]=g.player.position
	g.drop_amounts[drop_id]=4
	g.drop_batches[drop_id]=[[4,100.0]]
	g.update_apples(0.0)
	check(g.stock(g.WOOD)==133 and g.slot_amounts[0]==64 and g.slot_items[1]==g.WOOD and g.slot_amounts[1]==3 and g.backpack_stock(g.WOOD)==66 and g.selected==selected_before,"pickup priority, selection unchanged")
	g.changes[cell]=g.CHEST
	check(g.chest_transfer(cell,g.WOOD,true,2,0,Vector3i(0,-999,0),2)==2 and g.slot_amounts[1]==1 and g.backpack_stock(g.WOOD)==66,"chest exact source")
	g.changes[cell]=g.FURNACE
	check(g.furnace_transfer(cell,FURNACE.RAW,true,g.WOOD,1,2) and g.slot_items[1]==0 and g.backpack_stock(g.WOOD)==66,"furnace exact source")
	g.grant_tool(g.ITEM_WOOD_PICK,12)
	g.grant_tool(g.ITEM_WOOD_PICK,25)
	g.set_inventory(true,false)
	check(g._move_hotbar(0,2,g.ITEM_WOOD_PICK,1,1) and g._move_hotbar(0,3,g.ITEM_WOOD_PICK,1,0),"two tools")
	check(g.equipment_items(g.ITEM_WOOD_PICK)==[25,12],"individual wear")
	check(g._move_hotbar(2,3,g.ITEM_WOOD_PICK,1) and g.equipment_items(g.ITEM_WOOD_PICK)==[12,25],"swap exact wear")
	g.selected=3
	g.wear_tool(g.ITEM_WOOD_PICK)
	check(g.equipment_items(g.ITEM_WOOD_PICK)==[12,24],"wear selected instance")
	g.set_inventory(false)
	var inv:Dictionary=g.inventory_snapshot()
	var slots:Array=g.slot_items.duplicate()
	var amounts:Array=g.slot_amounts.duplicate()
	check(g.save_lab(),"save physical layout")
	g.slot_items.fill(0);g.slot_amounts.fill(0)
	g.load_lab(true)
	check(inv==g.inventory_snapshot() and slots==g.slot_items and amounts==g.slot_amounts and g.equipment_items(g.ITEM_WOOD_PICK)==[12,24],"solo restart exact layout/durability")
	g.queue_free();await process_frame
	var prefix:="user://hotbar_physical_"+STORE.token()
	var host:=peer(true,prefix)
	var guest:=peer(false,prefix)
	if not check(host!=null and guest!=null and await until(func():return guest.ready_for_play),"ENet guest ready"):quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	host._stock_add(id,5,130)
	host._send_stock(id)
	await until(func():return guest.game.stock(5)==130)
	guest.game.set_inventory(true,false)
	check(guest.game._move_hotbar(0,1,5,64),"guest move request")
	check(await until(func():return not guest.hotbar_pending and guest.game.slot_amounts[0]==64),"guest ack")
	var rec:Dictionary=host.profiles[host.participants[id]]
	check(rec["hotbar_amounts"][0]==64 and host.inventories[id][5]==130 and guest.game.backpack_stock(5)==66,"authority layout")
	check(not host._apply_hotbar_move(id,0,2,5,99,999),"host refuses impossible allocation")
	guest.game._craft_drop(Vector2.ZERO,{"hotbar_slot":1,"inventory_item":5,"inventory_amount":1},0)
	check(guest.game.craft_grid_result()==Vector2i(10,4),"LAN hotbar craft grid")
	guest.game.take_craft_result(false)
	check(await until(func():return not guest.craft_pending and guest.game.stock(10)==4 and guest.game.stock(5)==129),"LAN craft returned")
	rec=host.profiles[host.participants[id]]
	check(int(rec["hotbar_amounts"][0])==63 and guest.game.slot_amounts[0]==63 and guest.game.backpack_stock(5)==66,"LAN exact debit")
	guest.game.set_inventory(false)
	host.inventories[id]={1:1600,2:63}
	rec=host.profiles[host.participants[id]]
	rec["slots"]=[0,0,0,0,0,0];rec["hotbar_amounts"]=[0,0,0,0,0,0];rec["backpack_slots"]=[]
	rec["inventory"]=STORE.inventory_rows(host.inventories[id])
	host._send_stock(id)
	await until(func():return guest.game.stock(2)==63)
	check(guest.game.inventory_occupied()==20 and guest.game.slot_amounts==[64,64,64,64,64,64],"26 real LAN stacks")
	host.game.player.position=Vector3(cell)+Vector3(20,1,0)
	guest.game.player.position=Vector3(cell)+Vector3(.5,1,.5)
	host.positions[id]=guest.game.player.position
	var ground:int=host.next_ground_drop_id
	host.next_ground_drop_id+=1
	host.ground_drops[ground]={"pos":guest.game.player.position,"kind":2,"amount":5,"delay":0.0,"batches":[[3,100.0],[2,200.0]]}
	host.ground_item_total+=5
	host._advance_ground_drops(0.0)
	check(int(host.inventories[id][2])==64 and int(host.ground_drops[ground]["amount"])==4 and host.ground_drops[ground]["batches"]==[[2,100.0],[2,200.0]],"LAN full pickup preserves exact remainder")
	check(host.save_now(),"LAN layout save")
	print("HOTBAR PHYSICAL errors=",errors)
	quit(0 if errors==0 else 1)
