extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const BAG=preload("res://bag_slots.gd")
const FURNACE=preload("res://furnace_queue.gd")
const CHEST:=Vector3i(2,18,2)
const OVEN:=Vector3i(3,18,2)
const NO_CELL:=Vector3i(0,-999,0)
var errors:=0
var mouse_pos:=Vector2.ZERO
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("BAG PHYSICAL FAIL: "+msg)
	return ok
func until(f:Callable,seconds:=12.0)->bool:
	for i in range(ceili(seconds*20)):
		if f.call():return true
		await create_timer(.05).timeout
	return f.call()
func scene()->Node:
	var g:Node=load("res://lab.tscn").instantiate();root.add_child(g);g.set_physics_process(false);return g
func peer(hosting:bool,prefix:String)->Node:
	var g:=scene();g.name="BagHost" if hosting else "BagGuest";g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var l:=LAN.new();l.name="LAN";g.add_child(l);g.lan=l
	if not l.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","BagSlots"):return null
	return l
func close_peer(l:Node)->void:
	l.set_process(false)
	if is_instance_valid(l.discovery):l.discovery.stop_advertising()
	l.multiplayer.multiplayer_peer.close();l.game.queue_free()
	await process_frame;await process_frame
func slot(g:Node,kind:int,amount:int=-1)->int:
	for i in range(g.backpack_slots.size()):
		if int(g.backpack_slots[i][0])==kind and (amount<0 or int(g.backpack_slots[i][1])==amount):return i
	return -1
func move_mouse(pos:Vector2,held:bool=false)->void:
	var e:=InputEventMouseMotion.new();e.position=pos;e.global_position=pos;e.relative=pos-mouse_pos;e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0;mouse_pos=pos
	Input.parse_input_event(e);await process_frame
func mouse(pressed:bool)->void:
	var e:=InputEventMouseButton.new();e.position=mouse_pos;e.global_position=mouse_pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed;e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(e);await process_frame
func drag(source:Control,target:Control)->void:
	var from:=source.get_global_rect().get_center()
	await move_mouse(from);await mouse(true);await move_mouse(from+Vector2(18,0),true)
	var data:Variant=root.gui_get_drag_data()
	check(data is Dictionary,"native drag payload")
	await move_mouse(target.get_global_rect().get_center(),true);await mouse(false)
func run()->void:
	root.size=Vector2i(1280,720)
	var fragmented:Array=[]
	for i in range(20):fragmented.append([5,2])
	var full_hot:Array=[1,1,1,1,1,1];var full_amounts:Array=[64,64,64,64,64,64]
	check(STORE.inventory_room({1:384,5:40},3,full_hot,full_amounts,fragmented)==0,"twenty partial physical stacks still block 21st")
	check(not STORE.inventory_recipe_fits({1:384,5:40},{5:1},10,4,1,full_hot,full_amounts,fragmented),"no crafting overflow through compact aggregate")
	check(STORE.inventory_recipe_fits({1:384,5:40},{5:1},10,4,2,full_hot,full_amounts,fragmented),"consume full physical stack frees one cell")
	var durable_rows:Array=[]
	var wears:Array=[]
	for i in range(20):durable_rows.append([72,1]);wears.append(i+1)
	wears.append(77)
	var old_layout:=STORE.physical_layout({72:21},[0,0,0,0,0,0],[0,0,0,0,0,0],durable_rows,false)
	var next_layout:=STORE.physical_layout({72:21},[0,0,0,0,0,0],[0,0,0,0,0,0],durable_rows,true)
	var ordered:=STORE.physical_spill_tool_order({72:wears},old_layout,next_layout,false)
	check(next_layout["slots"][0]==72 and next_layout["bag_rows"].size()==20 and ordered[72][0]==77 and ordered[72][1]==1,"physical spill puts newly acquired worn tool in hotbar")
	var g:=scene();await process_frame;await physics_frame
	g.change_stock(g.WOOD,70);g.change_stock(g.STONE,4);g.grant_tool(g.ITEM_IRON_PICK,40);g.grant_tool(g.ITEM_IRON_PICK,77)
	g.set_inventory(true,false);await process_frame;await process_frame
	var small:=slot(g,g.WOOD,6);var stone:=slot(g,g.STONE);var large:=slot(g,g.WOOD,64)
	check(small>=0 and stone>=0 and large>=0,"initial discrete rows")
	await drag(g.inventory_items.get_child(small),g.inventory_items.get_child(19))
	check(g.backpack_slots[19]==[g.WOOD,6] and g.backpack_slots[small]==BAG.EMPTY and g.stock(g.WOOD)==70,"native drag stays slot19 and leaves gap")
	g.refresh_inventory();check(int(g.inventory_items.get_child(19).get_child(0).inventory_amount)==6,"physical visual unchanged")
	check(g._move_hotbar(0,0,g.STONE,4,0,stone,large) and g.backpack_slots[large]==[g.STONE,4] and g.backpack_slots[stone]==[g.WOOD,64],"swap physical bag cells")
	check(g._move_hotbar(0,1,g.WOOD,64,0,stone) and g._move_hotbar(1,0,g.WOOD,64,0,-1,17) and g.backpack_slots[17]==[g.WOOD,64] and g.slot_items[0]==0,"hotbar exact source then exact destination")
	var tool_a:=slot(g,g.ITEM_IRON_PICK);var tool_b:=tool_a+1
	check(g._move_hotbar(0,0,g.ITEM_IRON_PICK,1,0,tool_a,tool_b) and g.equipment_items(g.ITEM_IRON_PICK)==[77,40],"swap same-kind tools exact wear")
	check(g._move_hotbar(0,2,g.ITEM_IRON_PICK,1,0,tool_a) and g._move_hotbar(2,0,g.ITEM_IRON_PICK,1,0,-1,18) and g.equipment_items(g.ITEM_IRON_PICK)==[40,77],"tool hotbar return to later bag slot keeps wear order")
	check(g._move_hotbar(0,0,g.ITEM_IRON_PICK,1,0,18,tool_a) and g.equipment_items(g.ITEM_IRON_PICK)==[77,40],"restore tool to original gap")
	check(g._move_hotbar(0,2,g.ITEM_IRON_PICK,1,0,tool_a) and g._move_hotbar(2,0,g.ITEM_IRON_PICK,1,0,-1,large) and g.slot_items[1]==g.STONE and g.backpack_slots[large]==[g.ITEM_IRON_PICK,1],"occupied hotbar-to-bag swap")
	check(g._move_hotbar(0,2,g.ITEM_IRON_PICK,1,0,large) and g._move_hotbar(2,0,g.ITEM_IRON_PICK,1,0,-1,tool_a) and g.backpack_slots[large]==[g.STONE,4] and g.equipment_items(g.ITEM_IRON_PICK)==[77,40],"reverse hotbar bag swap exact worn tool")
	check(g.save_lab(),"solo save")
	var before:Array=g.backpack_slots.duplicate(true)
	g.backpack_slots.clear();g.load_lab(true)
	check(g.backpack_slots==before and g.equipment_items(g.ITEM_IRON_PICK)==[77,40],"save reload exact gaps/tools")
	g.set_inventory(false);g.player.position=Vector3(2.5,18,4.5);g.changes[CHEST]=g.CHEST;g.changes[OVEN]=g.FURNACE
	g.open_storage(CHEST,g.CHEST)
	check(g.chest_transfer(CHEST,g.WOOD,true,6,0,NO_CELL,0,CHEST,13,-1,19)==6 and g.backpack_slots[19]==BAG.EMPTY and g.chest_slots_at(CHEST)[13]==[g.WOOD,6,0],"chest deposit exact bag row")
	check(g.chest_transfer(CHEST,g.WOOD,false,6,0,CHEST,0,NO_CELL,-1,13,-1,12)==6 and g.backpack_slots[12]==[g.WOOD,6],"chest withdrawal exact bag destination")
	check(g.chest_transfer(CHEST,g.WOOD,true,6,0,NO_CELL,0,CHEST,13,-1,12)==6,"swap fixture")
	check(g.chest_bag_swap(CHEST,CHEST,13,large,false,g.WOOD,6) and g.backpack_slots[large]==[g.WOOD,6] and g.chest_slots_at(CHEST)[13]==[g.STONE,4,0],"cross bag/chest swap")
	g.open_storage(OVEN,g.FURNACE)
	check(g.furnace_transfer(OVEN,FURNACE.RAW,true,g.WOOD,2,0,large) and g.backpack_slots[large]==[g.WOOD,4] and g.backpack_slots[17]==[g.WOOD,64],"furnace exact debit")
	var fs:=FURNACE.blank();fs["output"]=g.ITEM_CHARCOAL;fs["output_count"]=3;g.furnace_states[OVEN]=fs
	check(g.furnace_transfer(OVEN,FURNACE.RESULT,false,0,3,0,-1,18) and g.backpack_slots[18]==[g.ITEM_CHARCOAL,3],"furnace exact return")
	g.set_inventory(true,false)
	g._craft_drop(Vector2.ZERO,{"inventory_item":g.WOOD,"inventory_amount":1,"bag_source":large},0)
	check(g.stock(g.WOOD)==68 and g.backpack_slots[large]==[g.WOOD,4],"craft reservation not stock")
	g.take_craft_result(false)
	check(g.backpack_slots[large]==[g.WOOD,3] and g.backpack_slots[17]==[g.WOOD,64] and g.stock(g.PLANKS)==4,"craft debits exact chosen bag cell")
	g.queue_free();await process_frame
	var prefix:="user://bag_physical_"+STORE.token()
	var h:=peer(true,prefix);var p:=peer(false,prefix)
	if not check(h!=null and p!=null and await until(func():return p.ready_for_play),"ENet ready"):quit(1);return
	var id:int=p.multiplayer.get_unique_id()
	h.game.player.position=Vector3(2.5,18,4.5);p.game.player.position=h.game.player.position;h.positions[id]=h.game.player.position
	for cell in [CHEST,OVEN]:
		var kind:=30 if cell==CHEST else 31
		h._apply_block(cell,kind,0,0,0);h._commit_block.rpc_id(id,cell,kind,0,0,0)
	h._stock_add(id,5,70);h._stock_add(id,3,4);h._give_ground_tool(id,72,40,1);h._give_ground_tool(id,72,77,1);h._send_stock(id);h._send_tools(id)
	await until(func():return p.game.stock(5)==70 and p.game.stock(72)==2)
	# Existing pickup prioritizes hotbar; move the ordinary backpack wood pile.
	p.game.set_inventory(true,false)
	var small_id:=slot(p.game,5,6);var big_id:=slot(p.game,5,64)
	check(small_id>=0 and big_id>=0,"guest actual backpack piles")
	check(p.game._move_hotbar(0,0,5,6,0,small_id,19),"guest move request")
	check(await until(func():return not p.hotbar_pending and p.game.backpack_slots[19]==[5,6]),"host approved exact bag cell")
	check(h.profiles[h.participants[id]]["backpack_slots"][19]==[5,6],"host owns layout")
	check(not h._apply_hotbar_move(id,0,0,5,7,999,0,19,18),"forged quantity rejected")
	p.game.open_storage(CHEST,30);await create_timer(.2).timeout
	p.request_chest_transfer(CHEST,5,true,6,NO_CELL,0,CHEST,13,-1,19,-1)
	check(await until(func():return p.game.chest_slots_at(CHEST)[13]==[5,6,0] and p.game.backpack_slots[19]==BAG.EMPTY),"LAN exact chest deposit")
	await create_timer(.15).timeout
	p.request_chest_transfer(CHEST,5,false,6,CHEST,0,NO_CELL,-1,13,-1,12)
	check(await until(func():return p.game.backpack_slots[12]==[5,6]),"LAN exact chest withdrawal")
	var stone_slot:=slot(p.game,3,4)
	await create_timer(.15).timeout
	p.request_chest_transfer(CHEST,3,true,4,NO_CELL,0,CHEST,21,-1,stone_slot,-1)
	check(await until(func():return p.game.chest_slots_at(CHEST)[21]==[3,4,0]),"LAN chest swap fixture")
	await create_timer(.15).timeout
	p.request_chest_bag_swap(CHEST,CHEST,21,12,true,5,6)
	check(await until(func():return p.game.backpack_slots[12]==[3,4] and p.game.chest_slots_at(CHEST)[21]==[5,6,0]),"LAN atomic chest bag swap")
	await create_timer(.15).timeout
	p.request_chest_bag_swap(CHEST,CHEST,21,12,false,5,6)
	check(await until(func():return p.game.backpack_slots[12]==[5,6] and p.game.chest_slots_at(CHEST)[21]==[3,4,0]),"LAN swap reverse exact")
	p.game.open_storage(OVEN,31);await create_timer(.15).timeout
	p.request_furnace_transfer(OVEN,FURNACE.RAW,true,5,2,1,0,12)
	check(await until(func():return p.game.backpack_slots[12]==[5,4]),"LAN exact furnace debit")
	var output:=FURNACE.blank();output["output"]=36;output["output_count"]=3
	h._broadcast_furnace(OVEN,output)
	await create_timer(.15).timeout
	p.request_furnace_transfer(OVEN,FURNACE.RESULT,false,0,3,2,0,-1,18)
	check(await until(func():return p.game.backpack_slots[18]==[36,3]),"LAN furnace exact return")
	p.game.set_inventory(true,false)
	p.game._craft_drop(Vector2.ZERO,{"inventory_item":5,"inventory_amount":1,"bag_source":12},0)
	await create_timer(.15).timeout
	p.game.take_craft_result(false)
	check(await until(func():return not p.craft_pending and p.game.backpack_slots[12]==[5,3] and p.game.stock(10)==4),"LAN exact craft debit")
	var saved_layout:Array=p.game.backpack_slots.duplicate(true)
	check(h.save_now(),"authority save")
	await close_peer(p);await close_peer(h)
	h=peer(true,prefix);p=peer(false,prefix)
	if not check(h!=null and p!=null and await until(func():return p.ready_for_play),"ENet reconnect"):quit(1);return
	check(p.game.backpack_slots==saved_layout and p.game.stock(5)==67,"reconnect exact layout")
	await close_peer(p);await close_peer(h)
	print("BAG PHYSICAL errors=",errors);quit(0 if errors==0 else 1)
