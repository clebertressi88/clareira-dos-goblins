extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const LAYOUT=preload("res://chest_slots.gd")
const A:=Vector3i(2,18,2)
const B:=Vector3i(3,18,2)
const SENTINEL:=Vector3i(0,-999,0)
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("CHEST PHYSICAL FAIL: "+msg)
	return ok
func until(f:Callable,seconds:=12.0)->bool:
	for i in range(ceili(seconds*20)):
		if f.call():return true
		await create_timer(.05).timeout
	return f.call()
func scene()->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	return g
func peer(hosting:bool,prefix:String)->Node:
	var g:=scene();g.name="ChestPhysicalHost" if hosting else "ChestPhysicalGuest"
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var l:=LAN.new();l.name="LAN";g.add_child(l);g.lan=l
	if not l.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","ChestSlots"):return null
	return l
func close_peer(l:Node)->void:
	l.set_process(false)
	if is_instance_valid(l.discovery):l.discovery.stop_advertising()
	l.multiplayer.multiplayer_peer.close();l.game.queue_free()
	await process_frame
	await process_frame
func drag(kind:int,count:int,deposit:bool,source:Vector3i=SENTINEL,index:int=-1)->Dictionary:
	return {"chest_item":kind,"from_inventory":deposit,"cell":A,"amount":count,"offset":0,"source":source,"source_slot":index}
func right(tile:Button)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true;e.shift_pressed=true
	tile.gui_input.emit(e)
func run()->void:
	var g:=scene();await process_frame;await physics_frame
	g.player.position=Vector3(2.5,18,4.5)
	g.changes[A]=g.CHEST;g.changes[B]=g.CHEST
	g.structure_orientation[A]=0;g.structure_orientation[B]=0
	g.change_stock(g.WOOD,70);g.change_stock(g.STONE,2)
	g.open_storage(A,g.CHEST)
	check(g.chest_group(A)==[A,B] and g.chest_item_buttons.size()==56,"real double chest")
	g._chest_drop(Vector2.ZERO,drag(g.WOOD,40,true),false,g.chest_item_buttons[23])
	check(g.chest_slots_at(A)[23]==[g.WOOD,40,0] and g.chest_slots_at(A)[0]==LAYOUT.EMPTY and g.stock(g.WOOD)==30,"drag exact slot23 no compaction")
	g._chest_drop(Vector2.ZERO,drag(g.WOOD,30,true),false,g.chest_item_buttons[30])
	check(g.chest_slots_at(B)[2]==[g.WOOD,30,0] and g.stock(g.WOOD)==0,"other half exact slot2")
	g._chest_drop(Vector2.ZERO,drag(g.WOOD,30,false,B,2),false,g.chest_item_buttons[23])
	check(g.chest_slots_at(A)[23]==[g.WOOD,64,0] and g.chest_slots_at(B)[2]==[g.WOOD,6,0],"same item merges cap64, retains remainder")
	g._chest_drop(Vector2.ZERO,drag(g.STONE,2,true),false,g.chest_item_buttons[50])
	check(g.chest_slots_at(B)[22]==[g.STONE,2,0],"stone positioned")
	g._chest_drop(Vector2.ZERO,drag(g.WOOD,64,false,A,23),false,g.chest_item_buttons[50])
	check(g.chest_slots_at(A)[23]==[g.STONE,2,0] and g.chest_slots_at(B)[22]==[g.WOOD,64,0],"swap across halves")
	right(g.chest_item_buttons[23])
	check(g.stock(g.STONE)==2 and g.chest_slots_at(A)[23]==LAYOUT.EMPTY and g.chest_slots_at(B)[22]==[g.WOOD,64,0],"shift+right exact withdrawal")
	var bag_tile:Button=g.chest_inventory_buttons[g.STONE]
	right(bag_tile)
	check(g.stock(g.STONE)==0 and g.chest_slots_at(A)[0]==[g.STONE,2,0],"shift+right full stack to first free chest cell")
	g.grant_tool(g.ITEM_IRON_PICK,77)
	check(g.chest_transfer(A,g.ITEM_IRON_PICK,true,1,0,SENTINEL,0,A,19)==1 and g.chest_slots_at(A)[19]==[g.ITEM_IRON_PICK,1,77],"solo durable exact row")
	check(g.chest_reposition(A,A,19,B,25,g.ITEM_IRON_PICK,1) and g.chest_slots_at(B)[25]==[g.ITEM_IRON_PICK,1,77],"tool moved without wear loss")
	check(g.save_lab(),"solo save")
	g.chest_slot_layouts.clear();g.chest_contents.clear()
	g.load_lab(true)
	check(g.chest_slots_at(A)[0]==[g.STONE,2,0] and g.chest_slots_at(A)[23]==LAYOUT.EMPTY and g.chest_slots_at(B)[22]==[g.WOOD,64,0] and g.chest_slots_at(B)[25]==[g.ITEM_IRON_PICK,1,77],"save reload exact gaps/rows/durability")
	check(g.chest_transfer(A,g.ITEM_IRON_PICK,false,1,0,B,0,SENTINEL,-1,25)==1 and g.tool_remaining(g.ITEM_IRON_PICK)==77,"withdraw exact wear")
	var huge:=LAYOUT.reconcile({g.WOOD:[1856,[]]})
	check(huge.size()==29 and LAYOUT.room(huge,g.WOOD)==0,"legacy 29 piles not truncated and no deposit")
	var recovered:=LAYOUT.withdraw(huge,g.WOOD,64,0,28)
	check(recovered["moved"]==64 and recovered["rows"].size()==28 and LAYOUT.counts(recovered["rows"])[g.WOOD]==1792,"legacy overflow recovered")
	g.queue_free();await process_frame
	var prefix:="user://chest_physical_"+STORE.token()
	var h:=peer(true,prefix);var guest:=peer(false,prefix)
	if not check(h!=null and guest!=null and await until(func():return guest.ready_for_play),"real ENet connected"):quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	h.game.player.position=Vector3(2.5,18,4.5)
	guest.game.player.position=h.game.player.position
	h.positions[id]=h.game.player.position
	for cell in [A,B]:
		h._apply_block(cell,30,0,0,0)
		h._commit_block.rpc_id(id,cell,30,0,0,0)
	if not check(await until(func():return guest.game.chest_group(A).size()==2),"same pair acknowledged"):quit(1);return
	h._stock_add(id,5,70);h._stock_add(id,3,2);h._send_stock(id)
	await until(func():return guest.game.stock(5)==70)
	guest.game.open_storage(A,30)
	await create_timer(.2).timeout
	guest.game._chest_drop(Vector2.ZERO,drag(5,40,true),false,guest.game.chest_item_buttons[23])
	check(await until(func():return guest.game.chest_slots_at(A)[23]==[5,40,0] and guest.game.stock(5)==30),"LAN exact deposit authority")
	await create_timer(.15).timeout
	guest.game._chest_drop(Vector2.ZERO,drag(5,30,true),false,guest.game.chest_item_buttons[30])
	check(await until(func():return guest.game.chest_slots_at(B)[2]==[5,30,0] and guest.game.stock(5)==0),"LAN other half")
	await create_timer(.15).timeout
	guest.game._chest_drop(Vector2.ZERO,drag(5,30,false,B,2),false,guest.game.chest_item_buttons[23])
	check(await until(func():return h._chest_slots_at(A)[23]==[5,64,0] and guest.game.chest_slots_at(B)[2]==[5,6,0]),"LAN merge no duplication")
	await create_timer(.15).timeout
	guest.game._chest_drop(Vector2.ZERO,drag(3,2,true),false,guest.game.chest_item_buttons[50])
	check(await until(func():return h._chest_slots_at(B)[22]==[3,2,0]),"LAN second item")
	await create_timer(.15).timeout
	guest.game._chest_drop(Vector2.ZERO,drag(5,64,false,A,23),false,guest.game.chest_item_buttons[50])
	check(await until(func():return h._chest_slots_at(A)[23]==[3,2,0] and guest.game.chest_slots_at(B)[22]==[5,64,0]),"LAN swap exact pair")
	await create_timer(.15).timeout
	check(not h._apply_chest_reposition(id,A,A,23,B,2,5,64),"stale/cross-client drag denied")
	await create_timer(.15).timeout
	right(guest.game.chest_item_buttons[23])
	check(await until(func():return guest.game.stock(3)==2 and h._chest_slots_at(A)[23]==LAYOUT.EMPTY),"LAN shift-right exact withdraw")
	await create_timer(.15).timeout
	right(guest.game.chest_inventory_buttons[3])
	check(await until(func():return guest.game.stock(3)==0 and h._chest_slots_at(A)[0]==[3,2,0]),"LAN shift-right full deposit")
	check(h.save_now(),"host save layout")
	await close_peer(guest);await close_peer(h)
	h=peer(true,prefix);guest=peer(false,prefix)
	if not check(h!=null and guest!=null and await until(func():return guest.ready_for_play),"real reconnect"):quit(1);return
	check(h._chest_slots_at(A)[0]==[3,2,0] and guest.game.chest_slots_at(A)[23]==LAYOUT.EMPTY and guest.game.chest_slots_at(B)[22]==[5,64,0] and guest.game.chest_slots_at(B)[2]==[5,6,0],"host/guest reconnect gaps preserved")
	check(int(h.shared_chests[A][3])==2 and int(h.shared_chests[B][5])==70,"aggregate exact compatible")
	await close_peer(guest);await close_peer(h)
	print("CHEST PHYSICAL errors=",errors)
	quit(0 if errors==0 else 1)
