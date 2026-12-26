extends SceneTree
const STORE=preload("res://lan_store.gd")
var game:Node3D
var errors:=0
var cursor:=Vector2.ZERO
var bench:=Vector3i(8,20,8)
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		printerr("RECIPE MAX FAIL: "+label)
		errors+=1
	return ok
func until(test:Callable,limit:=25.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func click(control:Control,shift:=false)->void:
	var pos:=control.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=pos;motion.global_position=pos;motion.relative=pos-cursor;cursor=pos
	Input.parse_input_event(motion)
	await process_frame
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=pos;event.global_position=pos;event.button_index=MOUSE_BUTTON_LEFT
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed=down;event.shift_pressed=shift
		Input.parse_input_event(event)
		await process_frame
func select_recipe(kind:int)->void:
	for i in range(game.recipe_patterns.size()):
		if game.recipe_patterns[i][0]==kind:
			var button:Control=game.recipe_book_grid.get_child(i)
			game.recipe_book_panel.ensure_control_visible(button)
			await process_frame
			await process_frame
			await click(button,true)
			return
	check(false,"recipe not found "+str(kind))
func mark(step:String)->void:
	var f:=FileAccess.open("res://.godot/bookmax-"+game.lan.world_id+"-"+step,FileAccess.WRITE)
	f.store_string(step);f.close()
func seen(step:String)->bool: return FileAccess.file_exists("res://.godot/bookmax-"+game.lan.world_id+"-"+step)
func set_stock(kind:int,qty:int)->void: game.change_stock(kind,qty-game.stock(kind))
func run()->void:
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame;await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		game.changes[bench]=15
		set_stock(5,100);set_stock(10,0)
		game.set_inventory(true,true,bench)
		# Existing reserved wood is virtual; bulk returns/consumes only once.
		game._craft_set_slot(0,5,12)
		await process_frame;await process_frame
		await click(game.recipe_book_button)
		await select_recipe(10)
		check(game.stock(5)==0 and game.stock(10)==400,"all 100 logs at once, not capped at 64")
		check(game.craft_cells.count(0)==9 and game.craft_cursor_count==0,"no orphan reservations")
		check(game.recipe_book_panel.visible,"book stays open")
		set_stock(5,40);set_stock(10,60);set_stock(1,1536)
		await select_recipe(10)
		check(game.stock(5)==39 and game.stock(10)==64,"physical 20 backpack + 6 hotbar slots, maximum one batch with exact debit")
		set_stock(1,0);set_stock(5,0)
		set_stock(10,100);set_stock(11,100)
		var picks:Array=game.equipment_items(17)
		for i in range(21): picks.append(1)
		await select_recipe(17)
		check(game.stock(17)==22 and picks.count(1)==21 and picks.count(30)==1 and game.stock(10)==97 and game.stock(11)==98,"durable cap and prior wear")
		await select_recipe(17)
		check(game.stock(17)==22 and game.stock(10)==97 and game.stock(11)==98,"full durable inventory has no charge")
		print("RECIPE MAX SOLO errors=",errors);quit(0 if errors==0 else 1);return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if not check(await until(func():return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"actual ENet"):quit(1);return
	if host:
		var id:int=lan.participants.keys().filter(func(x):return x!=1)[0]
		game.player.position=Vector3(bench)+Vector3(.5,0,-1.5)
		lan._capture_host()
		lan._stock_add(1,15,1);lan._send_stock(1)
		lan.request_block(true,bench,15)
		await create_timer(.2).timeout
		lan._stock_add(1,5,100);lan._send_stock(1)
		game.set_inventory(true,true,bench)
		await process_frame;await process_frame;await click(game.recipe_book_button)
		await select_recipe(10)
		check(game.stock(5)==0 and game.stock(10)==400,"host actual bulk UI")
		lan._stock_add(id,5,110);lan._send_stock(id)
		mark("ready")
		check(await until(func():return seen("invalid")),"guest invalid request")
		check(int(lan.inventories[id].get(5,0))==110 and int(lan.inventories[id].get(10,0))==0,"host rejects nonexistent bench")
		mark("valid")
		check(await until(func():return seen("crafted")),"guest bulk response")
		check(int(lan.inventories[id].get(5,0))==0 and int(lan.inventories[id].get(10,0))==440,"guest exact authority >64")
		check(lan.save_now(),"persistent accounting")
		mark("done")
		await create_timer(.5).timeout
	else:
		check(await until(func():return seen("ready") and game.block_at(bench)==15 and game.stock(5)==110),"guest receives bench and stock")
		game.player.position=Vector3(bench)+Vector3(.5,0,-2.5)
		await create_timer(.3).timeout
		lan.request_book_craft([5,0,0,0,0,0,0,0,0],bench+Vector3i.UP)
		check(await until(func():return not lan.craft_pending),"invalid reply")
		check(game.stock(5)==110 and game.stock(10)==0,"invalid bench no spend")
		mark("invalid")
		check(await until(func():return seen("valid")),"valid stage")
		game.set_inventory(true,true,bench)
		game._craft_set_slot(0,5,11)
		await process_frame;await process_frame;await click(game.recipe_book_button)
		await select_recipe(10)
		check(await until(func():return not lan.craft_pending and game.stock(10)==440),"guest actual shift book")
		check(game.stock(5)==0 and game.craft_cells.count(0)==9,"guest no duplicate reserve")
		mark("crafted")
		check(await until(func():return seen("done")),"host saved")
	print("RECIPE MAX LAN ",("host" if host else "guest")," errors=",errors)
	quit(0 if errors==0 else 1)
