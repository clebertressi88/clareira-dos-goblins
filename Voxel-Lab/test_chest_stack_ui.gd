extends SceneTree
const STORE=preload("res://lan_store.gd")
var errors:=0
var game: Node3D
var mouse_pos:=Vector2.ZERO
var cell:=Vector3i(2,18,2)
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok:
		errors+=1
		printerr("CHEST STACK FAIL: "+why)
	return ok
func wait_for(test: Callable,seconds:=10.0) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func move(pos: Vector2,held: bool=false) -> void:
	var event:=InputEventMouseMotion.new()
	event.position=pos
	event.global_position=pos
	event.relative=pos-mouse_pos
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	mouse_pos=pos
	Input.parse_input_event(event)
	await process_frame
func mouse(index: MouseButton,down: bool,shift:=false) -> void:
	var event:=InputEventMouseButton.new()
	event.position=mouse_pos
	event.global_position=mouse_pos
	event.button_index=index
	event.pressed=down
	event.shift_pressed=shift
	event.button_mask=(MOUSE_BUTTON_MASK_LEFT if index==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	Input.parse_input_event(event)
	await process_frame
func right_click(button: Control,shift:=false) -> void:
	await move(button.get_global_rect().get_center())
	await mouse(MOUSE_BUTTON_RIGHT,true,shift)
	await mouse(MOUSE_BUTTON_RIGHT,false,shift)
func drag(source: Control,target: Control) -> void:
	var from:=source.get_global_rect().get_center()
	await move(from)
	await mouse(MOUSE_BUTTON_LEFT,true)
	await move(from+Vector2(18,0),true)
	var data: Variant=root.gui_get_drag_data()
	check(data is Dictionary and data.has("chest_item"),"real drag payload")
	await move(target.get_global_rect().get_center(),true)
	await mouse(MOUSE_BUTTON_LEFT,false)
func stock(kind: int) -> int: return game.stock(kind)
func amount(kind: int) -> int:
	return int(game.chest_contents.get(cell,{}).get(kind,[0,[]])[0])
func chest_tile(kind: int,offset:=0) -> Button:
	for button: Button in game.chest_item_buttons:
		if int(button.get_meta("chest_kind",0))==kind and int(button.get_meta("chest_offset",0))==offset: return button
	return null
func settle() -> void:
	await process_frame
	await process_frame
func solo() -> void:
	game.changes[cell]=game.CHEST
	game.rebuild_around(cell)
	for kind: int in game.inventory_kinds():
		if not game.durable_item(kind): game.change_stock(kind,-stock(kind))
		else: game.equipment_items(kind).clear()
	game.change_stock(game.WOOD,71)
	game.open_storage(cell,game.CHEST)
	await settle()
	check(game.chest_grid_panel.visible and not game.storage_select.visible and game.chest_item_buttons.size()==28 and game.chest_item_buttons[0].get_parent().columns==7,"7 columns × 4 rows graphic UI")
	var source: Button=game.chest_inventory_buttons[game.WOOD]
	await right_click(source)
	check(stock(game.WOOD)==39 and amount(game.WOOD)==32,"ordinary right takes half capped stack rounded up")
	await right_click(source,true)
	check(stock(game.WOOD)==7 and amount(game.WOOD)==64,"Shift right transfers only selected partial pile")
	await right_click(game.chest_inventory_buttons[game.WOOD],true)
	check(stock(game.WOOD)==0 and amount(game.WOOD)==71 and chest_tile(game.WOOD,64)!=null,"third transfer moves separate second bag pile")
	await right_click(chest_tile(game.WOOD))
	check(stock(game.WOOD)==32 and amount(game.WOOD)==39,"ordinary right withdraws half selected stack")
	await drag(chest_tile(game.WOOD),game.chest_inventory_buttons[game.WOOD])
	check(stock(game.WOOD)==64 and amount(game.WOOD)==7,"actual drag merges into exact 32 bag cell; second remains")
	await drag(chest_tile(game.WOOD),game.station_inventory_views[game.CHEST]["blanks"][0])
	check(stock(game.WOOD)==71 and amount(game.WOOD)==0,"actual full drag second stack")
	await drag(game.chest_inventory_buttons[game.WOOD],chest_tile(game.AIR))
	check(stock(game.WOOD)==7 and amount(game.WOOD)==64,"actual full drag to empty chest slot")
	await right_click(game.chest_inventory_buttons[game.WOOD],true)
	check(stock(game.WOOD)==0 and amount(game.WOOD)==71,"second same-kind stack accepted")
	await right_click(chest_tile(game.WOOD,64))
	check(stock(game.WOOD)==4 and amount(game.WOOD)==67,"half partial second stack rounds upward")
	await drag(chest_tile(game.WOOD,64),game.chest_inventory_buttons[game.WOOD])
	check(stock(game.WOOD)==7 and amount(game.WOOD)==64,"drag only selected partial stack, not whole kind")
	await right_click(chest_tile(game.WOOD),true)
	check(stock(game.WOOD)==71 and amount(game.WOOD)==0,"Shift right withdraw full selected stack")
	var capacity: Dictionary={game.WOOD:28*64}
	check(STORE.chest_occupied_slots(capacity)==28 and STORE.chest_room(capacity,game.WOOD)==0 and STORE.chest_room(capacity,game.STONE)==0,"physical limit even one kind")
	game.chest_contents[cell]={game.WOOD:[28*64-1,[]]}
	check(game.chest_transfer(cell,game.WOOD,true,64)==1 and amount(game.WOOD)==28*64,"last remaining space holds one")
	check(game.chest_transfer(cell,game.WOOD,true,1)==0,"29th physical stack blocked")
	check(game.save_lab(),"physical full chest save")
	game.chest_contents.erase(cell)
	game.load_lab(true)
	check(amount(game.WOOD)==28*64,"physical full chest reload, no 64 truncation")
	game.chest_contents.erase(cell)
	game.change_stock(game.WOOD,1)
	game.refresh_storage_panel()
	await settle()
	game.grant_tool(game.ITEM_WOOD_PICK,12)
	game.grant_tool(game.ITEM_WOOD_PICK,7)
	game.grant_tool(game.ITEM_WOOD_PICK,22)
	game.refresh_storage_panel()
	await settle()
	await right_click(game.chest_inventory_buttons[game.ITEM_WOOD_PICK])
	check(game.equipment_items(game.ITEM_WOOD_PICK)==[7,22] and game.chest_contents[cell][game.ITEM_WOOD_PICK]==[1,[12]],"one durable per slot preserves individual wear")
	await right_click(chest_tile(game.ITEM_WOOD_PICK),true)
	check(game.equipment_items(game.ITEM_WOOD_PICK)==[7,22,12],"withdraw durable item exact")
	game.equipment_items(game.ITEM_WOOD_PICK).clear()
	# New durable tools occupy individual physical chest cells, including
	# when the old aggregate format had grouped them in piles of 64.
	for i in range(18):game.grant_tool(game.ITEM_WOOD_PICK,12)
	check(game.chest_transfer(cell,game.ITEM_WOOD_PICK,true,18)==18,"first legal tool batch")
	for i in range(9):game.grant_tool(game.ITEM_WOOD_PICK,12)
	game.grant_tool(game.ITEM_WOOD_PICK,3)
	check(game.chest_transfer(cell,game.ITEM_WOOD_PICK,true,10)==10 and game._chest_group_used(cell)==28,"28 individual physical tools")
	game.grant_tool(game.ITEM_WOOD_PICK,7)
	check(game.chest_transfer(cell,game.ITEM_WOOD_PICK,true,1)==0 and amount(game.ITEM_WOOD_PICK)==28,"29th tool denied")
	game.equipment_items(game.ITEM_WOOD_PICK).clear()
	game.refresh_storage_panel()
	await settle()
	await right_click(chest_tile(game.ITEM_WOOD_PICK,27),true)
	check(game.equipment_items(game.ITEM_WOOD_PICK)==[3] and amount(game.ITEM_WOOD_PICK)==27 and game.chest_contents[cell][game.ITEM_WOOD_PICK][1].count(12)==27,"last individual tool keeps selected wear")
	# Recover an authentic old aggregate chest that held 65 tools.
	var old_uses:Array=[]
	for i in range(64):old_uses.append(12)
	old_uses.append(3)
	game.chest_contents[cell]={game.ITEM_WOOD_PICK:[65,old_uses]}
	game.equipment_items(game.ITEM_WOOD_PICK).clear()
	game.refresh_storage_panel()
	await settle()
	check(game._chest_group_used(cell)==65 and game.chest_page_controls.visible,"legacy tools retained for recovery")
	game.chest_next_page.pressed.emit()
	game.chest_next_page.pressed.emit()
	await settle()
	await right_click(chest_tile(game.ITEM_WOOD_PICK,64),true)
	check(game.equipment_items(game.ITEM_WOOD_PICK)==[3] and amount(game.ITEM_WOOD_PICK)==64,"legacy overflow last tool exact wear")
	# Reset synthetic fixture for existing chest overflow test.
	game.equipment_items(game.ITEM_WOOD_PICK).clear()
	game.chest_contents.erase(cell)
	# Simulate a recovered overflow save, no deposit allowed until withdrawn.
	var stored: Dictionary={}
	for kind: int in game.inventory_kinds():
		if not game.durable_item(kind) and stored.size()<29: stored[kind]=[1,[]]
	check(stored.size()==29,"overflow fixture")
	game.chest_contents[cell]=stored
	check(game.save_lab(),"save recovered overflow fixture")
	var recovery: Dictionary=preload("res://solo_store.gd").recover(game.active_save_path(),false)
	var recovered_count:=0
	for row in recovery.get("data",{}).get("chest_contents",[]):
		if Vector3i(int(row[0]),int(row[1]),int(row[2]))==cell: recovered_count=row[3].size()
	check(recovered_count==29,"overflow persisted without loss")
	game.refresh_storage_panel()
	await settle()
	check(game.chest_page_controls.visible and not game._chest_possible(game.WOOD,true),"overflow visible, deposits disabled")
	game.chest_next_page.pressed.emit()
	await settle()
	var overflow_kind:=int(game.chest_item_buttons[0].get_meta("chest_kind",0))
	check(overflow_kind>0,"29th kind available on next page")
	await right_click(chest_tile(overflow_kind),true)
	check(game.chest_contents[cell].size()==28 and not game.chest_page_controls.visible,"overflow retained then withdrawn and page clamped")
	check(game.chest_transfer(cell,overflow_kind,true,1)==0 and game.chest_contents[cell].size()==28,"29th distinct stack rejected at capacity")
	var existing_kind:=int(game.chest_contents[cell].keys()[0])
	game.change_stock(existing_kind,1)
	check(game.chest_transfer(cell,existing_kind,true,1)==1 and game.chest_contents[cell].size()==28,"existing stack can fill at type cap")
	game.set_inventory(false)
	if errors==0: print("CHEST STACK SOLO OK: 28 circular slots, actual drag, half, Shift-right, durable wear, overflow")
	quit(0 if errors==0 else 1)
func marker(world_id: String,step: String) -> String:
	return "res://.godot/chest-stack-"+world_id+"-"+step
func mark(world_id: String,step: String) -> bool:
	var file:=FileAccess.open(marker(world_id,step),FileAccess.WRITE)
	if file==null: return false
	file.store_string(step)
	file.close()
	return true
func observed(world_id: String,step: String) -> bool:
	return FileAccess.file_exists(marker(world_id,step)) and FileAccess.get_file_as_string(marker(world_id,step))==step
func lan_run(host: bool) -> void:
	var lan: Node=game.lan
	var steps:=["loaded","half_withdrawn","guest_drag","race_ready","guest_armed","race_go","guest_done"]
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),20),"actual LAN ready"): quit(1); return
	var world_id: String=lan.world_id
	var guest_id:=0
	if host:
		for peer: int in lan.participants:
			if peer!=1: guest_id=peer
		for step: String in steps:
			var path:=marker(world_id,step)
			if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.player.position=Vector3(cell)+Vector3(.5,0,2.5 if host else -1.5)
	await create_timer(.4).timeout
	if host:
		if not check(await wait_for(func(): return lan._within_reach(guest_id,cell)), "guest pose synced"): quit(1); return
		lan._stock_add(1,game.CHEST,1)
		lan._stock_add(1,game.WOOD,71-stock(game.WOOD))
		lan._stock_add(guest_id,game.WOOD,-int(lan.inventories[guest_id].get(game.WOOD,0)))
		lan._send_stock(1)
		lan._send_stock(guest_id)
		lan.request_block(true,cell,game.CHEST)
		if not check(game.block_at(cell)==game.CHEST,"host placed chest"): quit(1); return
		await create_timer(.2).timeout
		game.open_storage(cell,game.CHEST)
		await settle()
		var source: Button=game.chest_inventory_buttons[game.WOOD]
		await right_click(source)
		check(stock(game.WOOD)==39 and amount(game.WOOD)==32,"host actual right half")
		await create_timer(.15).timeout
		await right_click(source,true)
		check(stock(game.WOOD)==7 and amount(game.WOOD)==64,"host Shift transfers only first partial bag pile")
		await create_timer(.15).timeout
		await right_click(game.chest_inventory_buttons[game.WOOD],true)
		check(stock(game.WOOD)==0 and amount(game.WOOD)==71 and chest_tile(game.WOOD,64)!=null,"host actual shift-right creates second physical stack")
		check(mark(world_id,"loaded"),"loaded marker")
		if not check(await wait_for(func(): return observed(world_id,"half_withdrawn") and amount(game.WOOD)==39,15),"guest actual right withdrawal observed"): quit(1); return
		if not check(await wait_for(func(): return observed(world_id,"guest_drag") and amount(game.WOOD)==0,15),"guest actual drag withdrawal observed"): quit(1); return
		check(int(lan.inventories[guest_id].get(game.WOOD,0))==71 and stock(game.WOOD)==0,"guest took exactly 71 from two stacks")
		lan._stock_add(1,game.WOOD,7)
		lan._send_stock(1)
		await settle()
		await create_timer(.15).timeout
		await drag(game.chest_inventory_buttons[game.WOOD],chest_tile(game.AIR))
		check(stock(game.WOOD)==0 and amount(game.WOOD)==7,"host drag remainder deposited")
		check(mark(world_id,"race_ready"),"race ready")
		if not check(await wait_for(func(): return observed(world_id,"guest_armed"),15),"guest ready competitor"): quit(1); return
		check(mark(world_id,"race_go"),"start competing withdrawal")
		await right_click(chest_tile(game.WOOD),true)
		if not check(await wait_for(func(): return observed(world_id,"guest_done") and amount(game.WOOD)==0,15),"race completed"): quit(1); return
		check(stock(game.WOOD)+int(lan.inventories[guest_id].get(game.WOOD,0))==78,"race conserved exact items")
		check(not game._chest_item_allowed(game.ITEM_WOOD_PICK),"LAN tools unavailable in count-only chest")
		# Actual host rejects a new 29th kind, but recovery permits old
		# overflow. Every transfer below uses the normal server authority.
		var kinds: Array[int]=[]
		for kind: int in STORE.ITEMS:
			if kind not in STORE.TOOL_IDS and kinds.size()<29: kinds.append(kind)
		check(kinds.size()==29,"29 storable LAN kinds")
		for kind: int in kinds:
			lan._stock_add(1,kind,1)
			await create_timer(.12).timeout
			lan.request_chest_transfer(cell,kind,true,1)
		check(lan.shared_chests[cell].size()==28 and not lan.shared_chests[cell].has(kinds[28]),"authority new types capped at 28")
		# Simulate a valid migrated overflow snapshot with one excess kind.
		var physical_full: Dictionary={game.WOOD:28*64}
		lan._chest_sync(cell,STORE.inventory_rows(physical_full))
		lan._stock_add(1,game.WOOD,1)
		var wood_before:=int(lan.inventories[1].get(game.WOOD,0))
		await create_timer(.12).timeout
		lan.request_chest_transfer(cell,game.WOOD,true,1)
		check(lan.shared_chests[cell][game.WOOD]==28*64 and int(lan.inventories[1].get(game.WOOD,0))==wood_before,"authority rejects 29th same-kind physical stack")
		lan._chest_sync(cell,STORE.inventory_rows(physical_full)) # ensure aggregate snapshot accepts 1792
		check(lan.save_now(),"authority persists physical full chest")
		var recovered: Dictionary=STORE.load_recovery(lan.world_path,false)
		var loaded_amount:=0
		for row in recovered.get("data",{}).get("chests",[]):
			if Vector3i(int(row[0]),int(row[1]),int(row[2]))==cell:
				loaded_amount=int(STORE.inventory_from_rows(row[3]).get(game.WOOD,0))
		check(loaded_amount==28*64,"LAN full aggregate save decodes all 1792")
		var overflow: Dictionary={}
		for kind: int in kinds: overflow[kind]=1
		overflow[kinds[28]]=1
		lan._chest_sync(cell,STORE.inventory_rows(overflow))
		check(lan.save_now(),"authority accepts recovered overflow for save")
		var before:=int(lan.inventories[1].get(kinds[0],0))
		await create_timer(.12).timeout
		lan.request_chest_transfer(cell,kinds[0],true,1)
		check(lan.shared_chests[cell].size()==29 and int(lan.inventories[1].get(kinds[0],0))==before,"authority forbids new deposit during overflow")
		await create_timer(.12).timeout
		lan.request_chest_transfer(cell,kinds[28],false,1)
		check(lan.shared_chests[cell].size()==28,"authority safely drains overflow")
		for step: String in steps: DirAccess.remove_absolute(ProjectSettings.globalize_path(marker(world_id,step)))
	else:
		if not check(await wait_for(func(): return observed(world_id,"loaded") and amount(game.WOOD)==71,15),"guest received chest contents"): quit(1); return
		game.open_storage(cell,game.CHEST)
		await settle()
		await right_click(chest_tile(game.WOOD))
		if not check(await wait_for(func(): return stock(game.WOOD)==32 and amount(game.WOOD)==39),"guest right half 32"): quit(1); return
		check(mark(world_id,"half_withdrawn"),"half withdrawal marker")
		await create_timer(.3).timeout
		await drag(chest_tile(game.WOOD),game.chest_inventory_buttons[game.WOOD])
		if not check(await wait_for(func(): return stock(game.WOOD)==64 and amount(game.WOOD)==7),"guest drag first physical pile only"):quit(1);return
		await create_timer(.15).timeout
		await drag(chest_tile(game.WOOD),game.station_inventory_views[game.CHEST]["blanks"][0])
		if not check(await wait_for(func(): return stock(game.WOOD)==71 and amount(game.WOOD)==0),"guest actual drag second pile"):quit(1);return
		check(mark(world_id,"guest_drag"),"drag marker")
		if not check(await wait_for(func(): return observed(world_id,"race_ready") and amount(game.WOOD)==7,15),"race ready replicated"): quit(1); return
		var tile:=chest_tile(game.WOOD)
		await move(tile.get_global_rect().get_center())
		check(mark(world_id,"guest_armed"),"guest armed marker")
		if not check(await wait_for(func(): return observed(world_id,"race_go"),15),"race start"): quit(1); return
		# Use the already positioned mouse in case the host wins before this
		# request arrives: either outcome must conserve the seven items.
		await mouse(MOUSE_BUTTON_RIGHT,true,true)
		await mouse(MOUSE_BUTTON_RIGHT,false,true)
		check(await wait_for(func(): return amount(game.WOOD)==0),"race clears chest")
		check(stock(game.WOOD) in [71,78],"race loser/winner stock")
		check(mark(world_id,"guest_done"),"guest done marker")
		await create_timer(.4).timeout
	if errors==0: print("CHEST STACK LAN OK: "+("host" if host else "guest")+" real clicks/drag, cap, race conservation")
	quit(0 if errors==0 else 1)
func run() -> void:
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty(): await solo()
	else: await lan_run(args[0]=="--lan-host")
