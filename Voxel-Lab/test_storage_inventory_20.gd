extends SceneTree
const STORE=preload("res://lan_store.gd")
var game:Node3D
var errors:=0
var cursor:=Vector2.ZERO
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1
		printerr("STORAGE INVENTORY 20 FAIL: "+label)
	return ok
func wait_for(test:Callable,limit:=20.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func settle()->void:
	await process_frame;await process_frame;await process_frame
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
func stock_snapshot()->Dictionary:
	var result:Dictionary={}
	for kind:int in game.inventory_kinds():
		if game.stock(kind)>0: result[kind]=game.stock(kind)
	return result
func visible_grid(view:Dictionary)->Array:
	var items:Array=[]
	for child:Control in view["grid"].get_children():
		if child.is_visible_in_tree(): items.append(child)
	return items
func visible_kinds(view:Dictionary)->Array:
	var kinds:Array=[]
	for cell:Control in visible_grid(view):
		var id:int=cell.get_child(0).inventory_id
		if id>0:kinds.append(id)
	return kinds
func geometry(kind:int,dimensions:Vector2i,capacity:int)->void:
	root.size=dimensions
	await settle()
	game._fit_storage_panel()
	await settle()
	var view:Dictionary=game.station_inventory_views[kind]
	var items:=visible_grid(view)
	var panel:Rect2=game.storage_panel.get_global_rect()
	check(view["grid"].columns==5 and items.size()==20,"5 columns and 4 rows "+str(dimensions))
	check(panel.position.x>=-1 and panel.position.y>=-1 and panel.end.x<=float(dimensions.x)+1 and panel.end.y<=float(dimensions.y)+1,"panel visible "+str(panel)+" "+str(dimensions))
	for i in range(items.size()):
		var r:Rect2=items[i].get_global_rect()
		check(panel.grow(1).encloses(r),"inventory slot visible "+str(i)+" "+str(dimensions))
		if i>=5 and i%5==0: check(r.position.y>items[i-5].get_global_rect().position.y,"row geometry")
	if kind==game.CHEST:
		check(game.chest_item_buttons.size()==capacity and game.chest_slot_grid.columns==7,"chest capacity")
		for button:Button in game.chest_item_buttons:
			var r:=button.get_global_rect()
			check(panel.grow(1).encloses(r) and r.position.x>items[4].get_global_rect().position.x,"chest to right and visible")
	else:
		for button:Button in [game.furnace_input_slot,game.furnace_output_slot,game.furnace_fuel_slot]:
			var r:=button.get_global_rect()
			check(panel.grow(1).encloses(r) and r.position.x>items[4].get_global_rect().position.x,"furnace to right and visible")
func page_test(kind:int,capacity:int)->void:
	await settle()
	var view:Dictionary=game.station_inventory_views[kind]
	var before:=stock_snapshot()
	check(before.size()>20,"overflow fixture")
	await geometry(kind,Vector2i(1280,720),capacity)
	var union:Array=visible_kinds(view)
	while not view["next"].disabled:
		await click(view["next"])
		for id:int in visible_kinds(view): check(id not in union,"no duplicate across pages")
		union.append_array(visible_kinds(view))
	check(union.size()==before.size(),"all stocked kinds accessible")
	for id:int in before.keys(): check(id in union,"kind "+str(id))
	var last:int=union[-1]
	view["search"].text=game.item_name(last)
	game._station_inventory_search(view["search"].text,kind)
	await settle()
	check(last in visible_kinds(view) and game.station_inventory_page==0,"search all pages resets page")
	view["search"].text=""
	game._station_inventory_search("",kind)
	await settle()
	await geometry(kind,Vector2i(640,480),capacity)
	await geometry(kind,Vector2i(1920,1080),capacity)
	check(before==stock_snapshot(),"paging and sizing do not move stock")
func run()->void:
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate()
	root.add_child(game);await settle()
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var cell:=Vector3i(2,18,2)
	var second:=cell+Vector3i.RIGHT
	var stove:=cell+Vector3i.BACK
	if solo:
		for kind:int in game.inventory_kinds():
			if not game.durable_item(kind): game.change_stock(kind,10)
		game.changes[cell]=game.CHEST
		game.changes[second]=game.CHEST
		game.changes[stove]=game.FURNACE
		game.structure_orientation[cell]=0
		game.structure_orientation[second]=0
		game.rebuild_around(cell)
	else:
		var lan:Node=game.lan
		if not check(await wait_for(func():return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"real ENet peers"):quit(1);return
		game.player.position=Vector3(cell)+Vector3(.5,0,2.5 if host else -1.5)
		if host:
			for peer:int in lan.participants:
				for kind:int in STORE.ITEMS:
					if kind not in STORE.TOOL_IDS: lan._stock_add(peer,kind,10)
				lan._send_stock(peer)
			for c:Vector3i in [cell,second,stove]:
				lan._apply_block(c,game.FURNACE if c==stove else game.CHEST,0,0,0)
				for peer:int in lan.participants:
					if peer!=1:lan._commit_block.rpc_id(peer,c,game.FURNACE if c==stove else game.CHEST,0,0,0)
		if not check(await wait_for(func():return game.block_at(cell)==game.CHEST and game.block_at(second)==game.CHEST and game.block_at(stove)==game.FURNACE and stock_snapshot().size()>20),"fixture stocks and blocks"):quit(1);return
	game.open_storage(cell,game.CHEST)
	await page_test(game.CHEST,56)
	game.set_inventory(false)
	if solo:
		game.changes[second]=game.AIR
		game.rebuild_around(cell)
		game.open_storage(cell,game.CHEST)
		await page_test(game.CHEST,28)
		game.set_inventory(false)
	game.open_storage(stove,game.FURNACE)
	await page_test(game.FURNACE,0)
	game.set_inventory(false)
	if not solo: await create_timer(1.0).timeout
	print("STORAGE INVENTORY 20 "+("SOLO" if solo else "HOST" if host else "GUEST")+" errors=",errors)
	quit(0 if errors==0 else 1)
