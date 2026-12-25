extends SceneTree
const STORE=preload("res://lan_store.gd")
var game:Node3D
var errors:=0
var cursor:=Vector2.ZERO
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1
		printerr("INVENTORY 20 FAIL: "+label)
	return ok
func until(test:Callable,limit:=25.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func click(control:Control,button_index:MouseButton=MOUSE_BUTTON_LEFT,shift:=false)->void:
	var pos:=control.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=pos;motion.global_position=pos;motion.relative=pos-cursor;cursor=pos
	Input.parse_input_event(motion);await process_frame
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=pos;event.global_position=pos;event.button_index=button_index
		event.button_mask=(MOUSE_BUTTON_MASK_LEFT if button_index==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
		event.pressed=down;event.shift_pressed=shift
		Input.parse_input_event(event);await process_frame
func visible_kinds()->Array[int]:
	var kinds:Array[int]=[]
	for button:Control in game.inventory_items.get_children():
		var kind:int=button.get_child(0).inventory_id
		if kind>0:kinds.append(kind)
	return kinds
func stock_snapshot()->Dictionary:
	var result:Dictionary={}
	for kind:int in game.inventory_kinds():
		if game.stock(kind)>0: result[kind]=game.stock(kind)
	return result
func geometry(size:Vector2i)->void:
	root.size=size
	await process_frame;await process_frame
	game._fit_inventory_panel()
	await process_frame
	var grid:GridContainer=game.inventory_items
	var panel:Rect2=game.inventory_panel.get_global_rect()
	var scroll:Rect2=grid.get_parent().get_global_rect()
	check(grid.columns==5 and grid.get_child_count()==20,"five columns, four full rows")
	check(grid.get_parent().vertical_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED and grid.get_parent().scroll_vertical==0,"no scrollbar")
	check(panel.position.x>=-1 and panel.position.y>=-1 and panel.end.x<=float(size.x)+1 and panel.end.y<=float(size.y)+1,"panel fit "+str(size))
	check(not panel.intersects(game.hotbar.get_global_rect()),"hotbar unobstructed "+str(size))
	for i in range(20):
		var r:Rect2=grid.get_child(i).get_global_rect()
		check(scroll.grow(1.0).encloses(r) and panel.grow(1.0).encloses(r),"cell visible "+str(i)+" at "+str(size))
		if i>=5 and i%5==0: check(r.position.y>grid.get_child(i-5).get_global_rect().position.y,"row "+str(i/5))
func layout_test()->void:
	game.set_inventory(true,false)
	await process_frame;await process_frame
	var before:=stock_snapshot()
	check(before.size()>20,"overflow inventory fixture")
	await geometry(Vector2i(1280,720))
	var first:=visible_kinds()
	check(first.size()==20 and not game.inventory_next_page.disabled and game.inventory_prev_page.disabled,"first page exact 20")
	await click(game.inventory_next_page)
	var second:=visible_kinds()
	check(not second.is_empty() and not game.inventory_prev_page.disabled,"actual next button")
	for kind:int in second: check(kind not in first,"no duplicate visible across pages")
	var expected:=before.keys()
	var union:Array=first+second
	while not game.inventory_next_page.disabled:
		await click(game.inventory_next_page)
		union.append_array(visible_kinds())
	check(union.size()==expected.size(),"all types paginated")
	for kind:int in expected:check(kind in union,"every stock type accessible")
	var last_kind:int=union[-1]
	game.inventory_search.text=game.item_name(last_kind)
	game._inventory_search_changed(game.inventory_search.text)
	await process_frame;await process_frame
	check(game.inventory_page==0 and last_kind in visible_kinds(),"search scans whole inventory and resets page")
	game.inventory_search.text=""
	game._inventory_search_changed("")
	await process_frame;await process_frame
	await click(game.inventory_next_page)
	var target:Control=game.inventory_items.get_child(0)
	var target_kind:int=target.get_child(0).inventory_id
	game.slot_items[0]=game.ITEM_IRON_WATER_BUCKET # zero stock, valid LAN slot id
	await click(target,MOUSE_BUTTON_RIGHT,true)
	check(game.slot_items[0]==target_kind,"Shift+right on page 2 goes to hotbar")
	check(game.stock(target_kind)==before[target_kind],"shortcut does not consume stock")
	await geometry(Vector2i(800,600))
	await geometry(Vector2i(640,480))
	await geometry(Vector2i(1920,1080))
	check(stock_snapshot()==before,"paging/search/scaling preserve every item")
	game.set_inventory(false)
func run()->void:
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate()
	root.add_child(game);await process_frame;await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		for kind:int in game.inventory_kinds():
			if game.durable_item(kind):continue
			game.change_stock(kind,10)
		await layout_test()
		print("INVENTORY 20 SOLO errors=",errors);quit(0 if errors==0 else 1);return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if not check(await until(func():return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"actual ENet"):quit(1);return
	if host:
		for id:int in lan.participants:
			for kind:int in STORE.ITEMS:
				if kind not in STORE.TOOL_IDS:lan._stock_add(id,kind,10)
			lan._send_stock(id)
		await layout_test()
		check(await until(func():return FileAccess.file_exists("res://.godot/inv20-"+lan.world_id)),"guest complete")
		check(lan.save_now(),"host saves same stock after UI")
	else:
		check(await until(func():return stock_snapshot().size()>20),"replicated >20 types")
		await layout_test()
		var f:=FileAccess.open("res://.godot/inv20-"+lan.world_id,FileAccess.WRITE);f.store_string("done");f.close()
		await create_timer(.3).timeout
	print("INVENTORY 20 LAN ",("host" if host else "guest")," errors=",errors);quit(0 if errors==0 else 1)
