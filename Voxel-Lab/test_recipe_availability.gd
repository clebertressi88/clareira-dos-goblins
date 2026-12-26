extends SceneTree
const STORE=preload("res://lan_store.gd")
var game:Node3D
var errors:=0
var cursor:=Vector2.ZERO
var bench:=Vector3i(8,20,8)
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1;printerr("RECIPE AVAIL FAIL: "+label)
	return ok
func until(test:Callable,limit:=25.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func click(control:Control,shift:=false)->void:
	await process_frame;await process_frame
	var pos:=control.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=pos;motion.global_position=pos;motion.relative=pos-cursor;cursor=pos
	Input.parse_input_event(motion);await process_frame
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=pos;event.global_position=pos;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.shift_pressed=shift
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(event);await process_frame
func recipe(kind:int,ingredient:int=0)->Button:
	for i in range(game.recipe_patterns.size()):
		var row:Array=game.recipe_patterns[i]
		if row[0]==kind and (ingredient==0 or ingredient in row[1]):return game.recipe_book_grid.get_child(i)
	return null
func assert_status(button:Button,ready:bool,label:String)->void:
	if not check(button!=null,label+" exists"):return
	check(bool(button.get_meta("recipe_available"))==ready,label+" status")
	check(not button.has_node("AvailabilityBadge"),label+" no obstructing X/check badge")
	check(button.get_node("AvailabilityFrame").visible==ready,label+" frame")
	check((button.get_child(0).material==null)==ready,label+" desaturated shader")
	check(not button.disabled,label+" clickable tooltip")
	check(button.tooltip_text.contains("Disponível" if ready else "Indisponível") and button.tooltip_text.contains("no estoque"),label+" tooltip")
func mark(step:String)->void:
	var f:=FileAccess.open("res://.godot/recipe-avail-"+game.lan.world_id+"-"+step,FileAccess.WRITE);f.store_string(step);f.close()
func seen(step:String)->bool:return FileAccess.file_exists("res://.godot/recipe-avail-"+game.lan.world_id+"-"+step)
func initial()->void:
	game.set_inventory(true,true,bench)
	await process_frame;await process_frame
	await click(game.recipe_book_button)
	assert_status(recipe(18),false,"stone pickaxe")
	assert_status(recipe(57),false,"sign")
	assert_status(recipe(12),false,"wood bucket")
	assert_status(recipe(62),false,"bread")
	check(recipe(18).tooltip_text.contains("Pedra: 3") and recipe(18).tooltip_text.contains("Gravetos: 2") and recipe(18).tooltip_text.contains("faltam 2"),"precise missing recipe")
	var b:=recipe(18)
	await click(game.recipe_filter_button)
	check(game.recipe_only_available and not b.visible and recipe(46).visible,"filter hides missing; retains craftable sand")
	for button:Button in game.recipe_book_grid.get_children():
		check(button.visible==bool(button.get_meta("recipe_available")),"filter tracks current availability")
	await click(game.recipe_filter_button)
	check(not game.recipe_only_available and b.visible,"second toggle shows all")
	await process_frame;await process_frame
	game.recipe_book_panel.scroll_vertical=roundi(b.position.y)
	await process_frame;await process_frame
	var stone_before:int=game.stock(3)
	var sand_before:int=game.stock(46)
	await click(b)
	check(not game.recipe_book_panel.visible and game.recipe_crafting_row.visible,"unavailable click opens real grid")
	check(game.recipe_preview_pattern==[3,3,3,0,11,0,0,11,0],"full expected recipe")
	check(game.craft_cells==[3,0,0,0,0,0,0,0,0],"only owned stone reserved, no missing item in real grid")
	var ghost_count:=0
	for i in range(game.craft_icons.size()):
		var icon:Control=game.craft_icons[i]
		if bool(icon.get_meta("recipe_ghost",false)):
			ghost_count+=1
			check(icon.material!=null and icon.modulate.a<1.0 and int(icon.get("inventory_id"))==int(game.recipe_preview_pattern[i]),"missing cell visible, grey and translucent")
	check(ghost_count==4 and game.craft_grid.get_child(0).get_node("PreviewAvailableFrame").visible and game.craft_icons[0].material==null,"four ghosts; real stone clear and outlined")
	check(game.craft_result_button.disabled and game.craft_grid_result()==Vector2i.ZERO and game.craft_result_icon.get("inventory_id")==18 and game.recipe_feedback.text.contains("Faltam"),"grey expected result; incomplete pick cannot become sand")
	game.take_craft_result(false)
	check(game.stock(3)==stone_before and game.stock(46)==sand_before and game.stock(18)==0 and not (game.lan_mode and game.lan.craft_pending),"incomplete preview never crafts/spends or sends LAN request")
	await click(game.recipe_book_button)
	await process_frame;await process_frame
	game.recipe_book_panel.scroll_vertical=roundi(b.position.y)
	await process_frame;await process_frame
	await click(b,true)
	check(game.stock(18)==0 and game.recipe_book_panel.visible,"Shift unavailable no craft")
func gained()->void:
	var b:=recipe(18);var scroll:int=game.recipe_book_panel.scroll_vertical
	await process_frame;await process_frame
	assert_status(b,true,"stone pickaxe after stock")
	assert_status(recipe(57),true,"sign after stock")
	assert_status(recipe(12),true,"bucket after stock")
	assert_status(recipe(62),true,"bread after stock")
	check(recipe(18)==b and game.recipe_book_panel.scroll_vertical==scroll,"same icon and scroll on live stock update")
	check(game.recipe_feedback.text.contains("Disponível") and game.recipe_feedback.text.contains("no estoque"),"clicked details update live")
	check(recipe(18).tooltip_text.contains("Pedra: 3 necessário(s), 3 no estoque"),"accurate new quantity")
func run()->void:
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate();root.add_child(game);await process_frame;await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		for kind:int in [3,10,11,59,36,40]:game.change_stock(kind,-game.stock(kind))
		game.change_stock(3,1)
		game.changes[bench]=15
		await initial()
		game.change_stock(3,2);game.change_stock(10,9);game.change_stock(11,2);game.change_stock(59,3);game.change_stock(36,1)
		await gained()
		assert_status(recipe(32,36),true,"charcoal alternative")
		assert_status(recipe(32,40),false,"coal alternative")
		var b:=recipe(12)
		var fill:int=game.INVENTORY_PAGE_SIZE+6-game.inventory_occupied()-(6-game.slot_items.count(0))
		for i in range(fill):game.equipment_items(12).append(1)
		check(game.inventory_occupied()==game.INVENTORY_PAGE_SIZE and game.slot_items.count(0)==0,"full backpack and hotbar with individually durable buckets")
		game.refresh_inventory()
		assert_status(b,false,"full output limit")
		check(b.tooltip_text.contains("Sem espaço"),"capacity reason")
		game.equipment_items(12).pop_back()
		game.refresh_inventory();assert_status(b,true,"capacity reopens")
		await process_frame;await process_frame
		game.recipe_book_panel.scroll_vertical=roundi(b.position.y);await process_frame;await process_frame
		await click(b,true)
		check(game.stock(12)==fill and game.stock(10)==6 and game.inventory_occupied()==game.INVENTORY_PAGE_SIZE,"max respects cap and ingredients")
		check(game.equipment_items(12).size()==fill and game.equipment_items(12)[0]==1 and game.equipment_items(12)[fill-1]==4,"old wear conserved")
		if not game.recipe_book_panel.visible: await click(game.recipe_book_button)
		var pick:=recipe(18);game.recipe_book_panel.scroll_vertical=roundi(pick.position.y);await process_frame;await process_frame
		await click(pick)
		check(game.recipe_preview_pattern.is_empty() and game.craft_grid_result()==Vector2i(18,1),"available recipe fills conventional real grid")
		game.take_craft_result(false)
		check(game.stock(18)==1 and game.stock(3)==0 and game.stock(11)==0,"one valid pick crafted")
		game.set_inventory(false)
		check(game.recipe_preview_pattern.is_empty(),"closing bag clears ghosts")
		print("RECIPE AVAIL SOLO errors=",errors);quit(0 if errors==0 else 1);return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if not check(await until(func():return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"actual ENet"):quit(1);return
	if host:
		var id:int=lan.participants.keys().filter(func(x):return x!=1)[0]
		game.player.position=Vector3(bench)+Vector3(.5,0,-1.5);lan._capture_host()
		lan._stock_add(1,15,1);lan._send_stock(1);lan.request_block(true,bench,15)
		for peer:int in lan.participants:
			lan._stock_add(peer,3,1)
			lan._send_stock(peer)
		await create_timer(.2).timeout
		await initial();mark("initial")
		check(await until(func():return seen("guest-initial")),"guest missing observed")
		for peer:int in lan.participants:
			for row in [[3,2],[10,9],[11,2],[59,3],[36,1]]:
				lan._stock_add(peer,row[0],row[1])
			lan._send_stock(peer)
		await gained();mark("gained")
		check(await until(func():return seen("guest-gained")),"guest live update observed")
		check(lan.save_now(),"stock saved")
		check(await until(func():return seen("guest-crafted")),"guest valid recipe crafted")
		check(lan.inventories[id].get(18,0)==1 and lan.inventories[id].get(3,0)==0 and lan.inventories[id].get(11,0)==0,"authority granted correct item and debited only real ingredients")
	else:
		check(await until(func():return seen("initial") and game.block_at(bench)==15),"bench synced")
		game.player.position=Vector3(bench)+Vector3(.5,0,-2.5);await create_timer(.3).timeout
		await initial();mark("guest-initial")
		check(await until(func():return seen("gained") and game.stock(3)==3),"inventory sync")
		await gained();mark("guest-gained")
		var pick:=recipe(18);game.recipe_book_panel.scroll_vertical=roundi(pick.position.y);await process_frame;await process_frame
		await click(pick)
		check(game.recipe_preview_pattern.is_empty() and game.craft_grid_result()==Vector2i(18,1),"guest valid recipe grid")
		game.take_craft_result(false)
		check(await until(func():return game.stock(18)==1 and game.stock(3)==0 and game.stock(11)==0),"guest receives authoritative result")
		mark("guest-crafted")
		await create_timer(.3).timeout
	print("RECIPE AVAIL LAN ",("host" if host else "guest")," errors=",errors);quit(0 if errors==0 else 1)
