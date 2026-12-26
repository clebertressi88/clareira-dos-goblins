extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const CHESTS=preload("res://chest_slots.gd")
const A:=Vector3i(2,18,2)
const B:=Vector3i(3,18,2)
var errors:=0
var mouse_pos:=Vector2.ZERO
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:errors+=1;printerr("CHEST HOTBAR FAIL: "+label)
	return ok
func until(f:Callable,seconds:=12.0)->bool:
	for i in range(ceili(seconds*20)):
		if f.call():return true
		await create_timer(.05).timeout
	return f.call()
func scene()->Node:
	var g:Node=load("res://lab.tscn").instantiate();root.add_child(g);g.set_physics_process(false);return g
func peer(hosting:bool,prefix:String)->Node:
	var g:=scene();g.name="ChestHotHost" if hosting else "ChestHotGuest";g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var l:=LAN.new();l.name="LAN";g.add_child(l);g.lan=l
	if not l.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","ChestHotbar"):return null
	return l
func close_peer(l:Node)->void:
	l.set_process(false)
	if is_instance_valid(l.discovery):l.discovery.stop_advertising()
	l.multiplayer.multiplayer_peer.close();l.game.queue_free()
	await process_frame;await process_frame
func hot_pos(g:Node,slot:int)->Vector2:
	return Vector2((g.hotbar.size.x-78.0*6.0)/2.0+39.0+78.0*(slot-1),96.0)
func hot_global(g:Node,slot:int)->Vector2:return g.hotbar.get_global_rect().position+hot_pos(g,slot)
func move_mouse(pos:Vector2,held:bool=false)->void:
	var e:=InputEventMouseMotion.new();e.position=pos;e.global_position=pos;e.relative=pos-mouse_pos;e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0;mouse_pos=pos
	Input.parse_input_event(e);await process_frame
func mouse(pressed:bool)->void:
	var e:=InputEventMouseButton.new();e.position=mouse_pos;e.global_position=mouse_pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed;e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(e);await process_frame
func drag(from:Vector2,to:Vector2,source_hot:bool)->void:
	await move_mouse(from);await mouse(true);await move_mouse(from+Vector2(18,0),true)
	var data:Variant=root.gui_get_drag_data()
	check(data is Dictionary and data.has("hotbar_expected" if source_hot else "chest_expected"),"native drag includes exact physical source")
	await move_mouse(to,true);await mouse(false);await process_frame
func chest_payload(g:Node,cell:Vector3i,index:int)->Dictionary:
	var row:Array=g.chest_slots_at(cell)[index]
	return {"chest_expected":row.duplicate(),"chest_item":row[0],"amount":row[1],"from_inventory":false,"cell":A,"source":cell,"source_slot":index,"offset":0}
func hot_payload(g:Node,slot:int)->Dictionary:
	var row:Array=g._chest_hotbar_row(slot)
	return {"hotbar_expected":row.duplicate(),"hotbar_slot":slot,"hotbar_kind":row[0],"hotbar_amount":row[1],"chest_item":row[0],"from_inventory":true,"cell":A,"source":Vector3i(0,-999,0),"amount":row[1],"offset":0}
func run()->void:
	root.size=Vector2i(1280,720)
	var g:=scene();await process_frame;await physics_frame
	g.player.position=Vector3(2.5,18,4.5)
	for cell in [A,B]:g.changes[cell]=g.CHEST;g.structure_orientation[cell]=0
	g.change_stock(g.DIRT,1280);g.change_stock(g.WOOD,50);g.grant_tool(g.ITEM_IRON_PICK,41)
	g.slot_items.assign([g.WOOD,g.ITEM_IRON_PICK,0,0,0,0]);g.slot_amounts.assign([50,1,0,0,0,0]);g.backpack_slots=STORE.BAG.reconcile({g.DIRT:1280})
	var a:=CHESTS.reconcile({});a[7]=[g.WOOD,40,0];a[8]=[g.STONE,2,0]
	var b:=CHESTS.reconcile({});b[17]=[g.ITEM_IRON_PICK,1,77]
	g.chest_set_slots(A,a);g.chest_set_slots(B,b)
	g.open_storage(A,g.CHEST);await process_frame;await process_frame
	var bag:Array=g.backpack_slots.duplicate(true)
	check(g.inventory_open and g.storage_panel.visible and g.chest_group(A)==[A,B],"double chest UI open")
	await drag(g.chest_item_buttons[7].get_global_rect().get_center(),hot_global(g,1),false)
	check(g.slot_amounts[0]==64 and g.chest_slots_at(A)[7]==[g.WOOD,26,0] and g.stock(g.WOOD)==64 and g.backpack_slots==bag,"native chest to occupied compatible hotbar portion, full bag unchanged")
	await drag(hot_global(g,1),g.chest_item_buttons[7].get_global_rect().get_center(),true)
	check(g.slot_amounts[0]==26 and g.chest_slots_at(A)[7]==[g.WOOD,64,0] and g.stock(g.WOOD)==26 and g.backpack_slots==bag,"native hotbar to chest cap64 retains remainder")
	check(not g._chest_can_drop(Vector2.ZERO,hot_payload(g,1),false,g.chest_item_buttons[7]),"full matching chest target refuses whole transfer")
	check(g.slot_amounts[0]==26 and g.chest_slots_at(A)[7]==[g.WOOD,64,0],"full target leaves both rows unchanged")
	await drag(g.chest_item_buttons[8].get_global_rect().get_center(),hot_global(g,1),false)
	check(g.slot_items[0]==g.STONE and g.slot_amounts[0]==2 and g.chest_slots_at(A)[8]==[g.WOOD,26,0] and g.stock(g.WOOD)==0 and g.backpack_slots==bag,"occupied different kind swaps without bag")
	await drag(hot_global(g,1),g.chest_item_buttons[28+5].get_global_rect().get_center(),true)
	check(g.slot_items[0]==0 and g.chest_slots_at(B)[5]==[g.STONE,2,0] and g.backpack_slots==bag,"empty target other half")
	await drag(g.chest_item_buttons[28+5].get_global_rect().get_center(),hot_global(g,4),false)
	check(g.slot_items[3]==g.STONE and g.slot_amounts[3]==2 and g.chest_slots_at(B)[5]==CHESTS.EMPTY and g.backpack_slots==bag,"empty hotbar exact slot4")
	await drag(g.chest_item_buttons[28+17].get_global_rect().get_center(),hot_global(g,2),false)
	check(g._chest_hotbar_row(2)==[g.ITEM_IRON_PICK,1,77] and g.chest_slots_at(B)[17]==[g.ITEM_IRON_PICK,1,41],"same tool kind swaps exact distinct wear")
	await drag(hot_global(g,2),g.chest_item_buttons[28+18].get_global_rect().get_center(),true)
	check(g.slot_items[1]==0 and g.chest_slots_at(B)[18]==[g.ITEM_IRON_PICK,1,77] and g.stock(g.ITEM_IRON_PICK)==0,"durable exact deposit")
	await drag(g.chest_item_buttons[28+18].get_global_rect().get_center(),hot_global(g,5),false)
	check(g._chest_hotbar_row(5)==[g.ITEM_IRON_PICK,1,77] and g.chest_slots_at(B)[18]==CHESTS.EMPTY and g.backpack_slots==bag,"withdraw exact wear without bag")
	check(g.inventory_open and g.storage_panel.visible and g.save_lab(),"UI remains open and save")
	g.load_lab(true)
	check(g._chest_hotbar_row(5)==[g.ITEM_IRON_PICK,1,77] and g.chest_slots_at(B)[17]==[g.ITEM_IRON_PICK,1,41] and g.backpack_slots==bag,"solo reload slots and wear")
	g.queue_free();await process_frame
	var prefix:="user://chest_hotbar_"+STORE.token()
	var h:=peer(true,prefix);var guest:=peer(false,prefix)
	if not check(h!=null and guest!=null and await until(func():return guest.ready_for_play),"real ENet"):quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	g=guest.game;h.game.player.position=Vector3(2.5,18,4.5);g.player.position=h.game.player.position;h.positions[id]=g.player.position
	for cell in [A,B]:h._apply_block(cell,30,0,0,0);h._commit_block.rpc_id(id,cell,30,0,0,0)
	if not check(await until(func():return g.chest_group(A).size()==2),"remote double chest"):quit(1);return
	# Full physical backpack, with a nearly-full hotbar material pile.
	h.inventories[id]={2:1280,5:50}
	var rec:Dictionary=h.profiles[h.participants[id]];rec["inventory"]=STORE.inventory_rows(h.inventories[id]);rec["slots"]=[5,0,0,0,0,0];rec["hotbar_amounts"]=[50,0,0,0,0,0];rec["backpack_slots"]=STORE.BAG.reconcile({2:1280});h._send_stock(id)
	a=CHESTS.reconcile({});a[7]=[5,40,0];a[8]=[3,2,0];b=CHESTS.reconcile({});b[5]=[6,4,0];h._publish_chest_slots(A,a);h._publish_chest_slots(B,b)
	if not check(await until(func():return g.stock(5)==50 and g.chest_slots_at(A)[7]==[5,40,0]),"authoritative fixture received"):quit(1);return
	g.open_storage(A,30);await process_frame;await process_frame
	bag=g.backpack_slots.duplicate(true)
	var stale:=chest_payload(g,A,7)
	g._hotbar_receive_drop(hot_pos(g,1),stale)
	check(await until(func():return g.slot_amounts[0]==64 and h._chest_slots_at(A)[7]==[5,26,0]),"remote exact partial chest withdrawal")
	await create_timer(.2).timeout
	check(not h._apply_chest_hotbar_exchange(id,A,A,7,2,false,[5,40,0],[0,0,0]),"stale source rejected by authority")
	check(not h._apply_chest_hotbar_exchange(id,A,A,7,1,false,[5,26,0],[5,50,0]),"stale destination rejected by authority")
	check(not h._apply_chest_hotbar_exchange(id,A,Vector3i(150,18,150),0,1,true,[0,0,0],[5,64,0]),"unrelated remote chest rejected")
	await create_timer(.2).timeout
	g._chest_drop(Vector2.ZERO,hot_payload(g,1),false,g.chest_item_buttons[7])
	check(await until(func():return g.slot_amounts[0]==26 and h._chest_slots_at(A)[7]==[5,64,0]),"remote partial deposit exact")
	await create_timer(.2).timeout
	g._hotbar_receive_drop(hot_pos(g,1),chest_payload(g,A,8))
	check(await until(func():return g.slot_items[0]==3 and h._chest_slots_at(A)[8]==[5,26,0]),"remote occupied swap full bag")
	await create_timer(.2).timeout
	g._chest_drop(Vector2.ZERO,hot_payload(g,1),false,g.chest_item_buttons[28+5])
	check(await until(func():return g.slot_items[0]==6 and h._chest_slots_at(B)[5]==[3,2,0]),"remote swap from hotbar to other half")
	await create_timer(.2).timeout
	g._hotbar_receive_drop(hot_pos(g,4),chest_payload(g,B,5))
	check(await until(func():return g.slot_items[3]==3 and h._chest_slots_at(B)[5]==CHESTS.EMPTY),"remote direct to empty hotbar")
	check(g.backpack_slots==bag and g.inventory_open and g.storage_panel.visible,"no bag intermediate, UI stays open")
	var durable:Array=[72,1,77]
	check(STORE.chest_hotbar_exchange({72:1},{"slots":[72,0,0,0,0,0],"amounts":[1,0,0,0,0,0],"bag_rows":STORE.BAG.reconcile({})},{72:[77]},CHESTS.reconcile({}),0,1,true,[0,0,0],durable,false).is_empty(),"LAN count-only durable policy unchanged")
	# Host uses the same GUI callback and authority path, not a guest shortcut.
	h.game.open_storage(A,30);await process_frame;await process_frame
	h.game._hotbar_receive_drop(hot_pos(h.game,2),chest_payload(h.game,A,8))
	check(h.game.slot_items[1]==5 and h.game.slot_amounts[1]==26 and h._chest_slots_at(A)[8]==CHESTS.EMPTY,"host direct chest to hotbar")
	await create_timer(.2).timeout
	h.game._chest_drop(Vector2.ZERO,hot_payload(h.game,2),false,h.game.chest_item_buttons[8])
	check(h.game.slot_items[1]==0 and h._chest_slots_at(A)[8]==[5,26,0],"host direct hotbar to chest")
	check(h.save_now(),"host saves both records")
	await close_peer(guest);await close_peer(h)
	h=peer(true,prefix);guest=peer(false,prefix)
	if not check(h!=null and guest!=null and await until(func():return guest.ready_for_play),"real reconnect"):quit(1);return
	g=guest.game
	check(g.slot_items[0]==6 and g.slot_amounts[0]==4 and g.slot_items[3]==3 and g.slot_amounts[3]==2 and g.backpack_slots==bag and g.chest_slots_at(A)[7]==[5,64,0] and g.chest_slots_at(A)[8]==[5,26,0] and g.chest_slots_at(B)[5]==CHESTS.EMPTY,"guest rejoin exact slots and no duplicate")
	await close_peer(guest);await close_peer(h)
	print("CHEST HOTBAR errors=",errors);quit(0 if errors==0 else 1)
