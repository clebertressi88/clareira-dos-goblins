extends SceneTree
const STORE=preload("res://lan_store.gd")
var game:Node3D
var errors:=0
var cursor:=Vector2.ZERO
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1;printerr("HOTBAR CLEAR FAIL: "+label)
	return ok
func until(test:Callable,limit:=25.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func move(pos:Vector2,held:=false)->void:
	var event:=InputEventMouseMotion.new()
	event.position=pos;event.global_position=pos;event.relative=pos-cursor;cursor=pos
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(event);await process_frame
func mouse(button:MouseButton,down:bool)->void:
	var event:=InputEventMouseButton.new()
	event.position=cursor;event.global_position=cursor;event.button_index=button;event.pressed=down
	event.button_mask=(MOUSE_BUTTON_MASK_LEFT if button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	Input.parse_input_event(event);await process_frame
func hotpos(slot:int)->Vector2:
	var start:float=(game.hotbar.size.x-78.0*6.0)/2.0
	return game.hotbar.get_global_rect().position+Vector2(start+39.0+78.0*(slot-1),96.0)
func stock_snapshot()->Dictionary:
	var out:Dictionary={}
	for kind:int in game.inventory_kinds():out[kind]=game.stock(kind)
	return out
func edit_test()->void:
	var kinds:=[1,2,3,5,6,10]
	for i in range(6):
		check(game.assign_slot(i+1,kinds[i]),"assign actual stack "+str(i))
		if game.lan_mode:check(await until(func():return not game.lan.hotbar_pending),"host acknowledges stack")
	game.selected=6;game.hud_update()
	var before:=stock_snapshot()
	check(game.slot_items.count(0)==0,"all six assigned")
	game.set_inventory(true)
	await process_frame;await process_frame
	await move(hotpos(6));await mouse(MOUSE_BUTTON_RIGHT,true);await mouse(MOUSE_BUTTON_RIGHT,false)
	if game.lan_mode:check(await until(func():return not game.lan.hotbar_pending),"clear acknowledged")
	check(game.slot_items[5]==0 and game.selected==6 and game.selected_material()==0,"right click selected empty hand")
	check(stock_snapshot()==before and not game.drop_selected(),"clear does not debit or drop")
	check(game._hotbar_quick_assign(10),"reassign cleared slot")
	if game.lan_mode:check(await until(func():return not game.lan.hotbar_pending),"reassign acknowledged")
	check(game.slot_items[5]==10,"physical stack returned")
	# Real hotbar-origin drag to occupied player inventory tile.
	game.selected=4;game.hud_update()
	var from:=hotpos(4)
	await move(from);await mouse(MOUSE_BUTTON_LEFT,true);await move(from+Vector2(20,0),true)
	var data:Variant=root.gui_get_drag_data()
	check(data is Dictionary and data.get("hotbar_slot")==4,"actual hotbar drag starts")
	var target:Control=game.inventory_items.get_child(0)
	await move(target.get_global_rect().get_center(),true);await mouse(MOUSE_BUTTON_LEFT,false)
	if game.lan_mode:check(await until(func():return not game.lan.hotbar_pending),"drag acknowledged")
	check(game.slot_items[3]==0 and game.selected_material()==0,"drop back clears fourth slot")
	check(stock_snapshot()==before,"hotbar drag preserves inventory")
	game.set_inventory(false)
	check(not game.clear_hotbar_slot(1) and game.slot_items[0]==1,"outside inventory cannot clear")
func mark(step:String)->void:
	var f:=FileAccess.open("res://.godot/hotclear-"+game.lan.world_id+"-"+step,FileAccess.WRITE);f.store_string(step);f.close()
func seen(step:String)->bool:return FileAccess.file_exists("res://.godot/hotclear-"+game.lan.world_id+"-"+step)
func run()->void:
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate();root.add_child(game);await process_frame;await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		for kind:int in [1,2,3,5,6,10]:game.change_stock(kind,10)
		await edit_test()
		var tools:Array=game.equipment_items(17);tools.append(7)
		game.assign_slot(4,17);game.set_inventory(true)
		await process_frame;await process_frame
		await move(hotpos(4));await mouse(MOUSE_BUTTON_RIGHT,true);await mouse(MOUSE_BUTTON_RIGHT,false)
		check(game.stock(17)==1 and tools[0]==7 and game.selected_material()==0,"used tool keeps wear")
		game.set_inventory(false)
		check(game.save_lab(),"solo save")
		var save:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://voxel_lab_save.json"))
		check(int(save.slots[3])==0,"slot zero saved")
		game.slot_items[3]=5
		game.load_lab(true)
		check(game.slot_items[3]==0 and game.selected_material()==0,"slot zero restored solo")
		print("HOTBAR CLEAR SOLO errors=",errors);quit(0 if errors==0 else 1);return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if not check(await until(func():return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"actual ENet"):quit(1);return
	if OS.get_environment("HOTBAR_RESTART")=="1":
		check(game.slot_items[3]==0 and game.selected_material()==0,"restored empty hotbar slot")
		check(game.stock(5)==10,"restored held stock")
		if host:await create_timer(2).timeout
		print("HOTBAR CLEAR RESTART errors=",errors);quit(0 if errors==0 else 1);return
	if host:
		var id:int=lan.participants.keys().filter(func(x):return x!=1)[0]
		for peer:int in lan.participants:
			for kind:int in [1,2,3,5,6,10]:lan._stock_add(peer,kind,10)
			lan._send_stock(peer)
		await edit_test()
		mark("ready")
		check(await until(func():return seen("guest") and int(lan.profiles[lan.participants[id]].slots[3])==0),"guest empty slot accepted in authority")
		check(lan.save_now(),"LAN save")
		var disk:Dictionary=STORE.load_recovery(lan.world_path,false).get("data",{})
		check(int(disk.profiles.host.slots[3])==0 and int(disk.profiles[lan.participants[id]].slots[3])==0,"both slots persist")
		check(int(lan.inventories[id][5])==10,"host guest stock intact")
		mark("done");await create_timer(.5).timeout
	else:
		check(await until(func():return seen("ready") and game.stock(5)==10),"guest stock sync")
		await edit_test();mark("guest")
		check(await until(func():return seen("done")),"host saved")
	print("HOTBAR CLEAR LAN ",("host" if host else "guest")," errors=",errors);quit(0 if errors==0 else 1)
