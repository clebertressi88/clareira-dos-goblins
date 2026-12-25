extends SceneTree
var game: Node3D
var errors:=0
var preview_cases:=0

func _initialize() -> void:
	call_deferred("_run")

func check(test: bool,description: String) -> void:
	if not test:
		errors+=1
		printerr("INVENTORY FAIL: "+description)

func visible_ids() -> Array:
	var ids: Array=[]
	for child in game.get("inventory_items").get_children():
		var kind:=int(child.get_child(0).get("inventory_id"))
		if kind!=0: ids.append(kind)
	return ids

func stock_snapshot() -> Dictionary:
	var result: Dictionary={}
	for kind: int in game.call("inventory_kinds"): result[kind]=int(game.call("stock",kind))
	return result

func type_keys(value: String) -> void:
	for index in range(value.length()):
		var letter:=value[index]
		var event:=InputEventKey.new()
		event.keycode=letter.to_upper().unicode_at(0)
		event.unicode=letter.unicode_at(0)
		event.pressed=true
		Input.parse_input_event(event)
		await process_frame
		event.pressed=false
		Input.parse_input_event(event)
		await process_frame

func send_key(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	Input.parse_input_event(event)
	await process_frame
	event.pressed=false
	Input.parse_input_event(event)
	await process_frame

func recipe_index(kind: int) -> int:
	var patterns: Array=game.get("recipe_patterns")
	for i in range(patterns.size()):
		if int(patterns[i][0])==kind: return i+1
	return 0

func clear_stock() -> void:
	for kind: int in game.call("inventory_kinds"):
		var held := int(game.call("stock",kind))
		if held>0: game.call("change_stock",kind,-held)

func preview_all(bench: bool) -> void:
	game.call("set_inventory",true,bench)
	await process_frame
	var picker: OptionButton=game.get("recipe_picker")
	var patterns: Array=game.get("recipe_patterns")
	check(picker.item_count==patterns.size()+1,"recipe options and patterns align")
	for i in range(patterns.size()):
		clear_stock()
		var needs: Dictionary=game.call("recipe_ingredients",patterns[i][1])
		for kind: int in needs:
			game.call("change_stock",kind,int(needs[kind]))
		game.call("refresh_inventory")
		var before:=stock_snapshot()
		check(int(game.call("inventory_occupied"))<=20,"legal recipe fixture")
		picker.select(i+1)
		picker.item_selected.emit(i+1)
		var expected: int=patterns[i][0]
		var result: Vector2i=game.call("craft_grid_result")
		check(result.x==expected,"catalog recipe "+str(game.call("item_name",expected)))
		check(not game.get("craft_result_button").disabled,"preview actionable")
		check(game.get("recipe_feedback").text.contains(str(game.call("item_name",expected))),"result named")
		check(stock_snapshot()==before,"each preview choice preserves stock")
		preview_cases+=1
	game.call("set_inventory",false)

func _run() -> void:
	game=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	clear_stock()
	for kind: int in [3,5,6,10,11,36,40,43,59,65,66]: game.call("change_stock",kind,10)
	game.call("set_inventory",true,false)
	await process_frame
	var search: LineEdit=game.get("inventory_search")
	check(search.is_visible_in_tree(),"search is displayed")
	search.grab_focus()
	await process_frame
	await type_keys("tabuas")
	check(search.text=="tabuas" and visible_ids()==[10],"accent-insensitive search via keyboard")
	var counter: Label=game.get("inventory_count_label")
	check(counter.text=="11/20","capacity counter independent of search")
	search.select_all()
	await type_keys("pedra")
	check(search.text=="pedra" and bool(game.get("inventory_open")) and visible_ids()==[3],"letter E types rather than closing")
	var before:=stock_snapshot()
	game.call("change_stock",3,1)
	game.call("refresh_inventory")
	check(visible_ids()==[3] and search.text=="pedra","stock refresh preserves filter")
	game.call("change_stock",3,-1)
	search.select_all()
	await send_key(KEY_BACKSPACE)
	check(search.text.is_empty() and visible_ids().has(5) and visible_ids().has(10),"clear search restores all items")
	check(stock_snapshot()==before,"search does not change stock")
	await send_key(KEY_ESCAPE)
	check(not bool(game.get("inventory_open")),"Escape closes even with filter focus")
	game.call("set_inventory",true,false)
	check(search.text.is_empty(),"fresh inventory starts unfiltered")
	var picker: OptionButton=game.get("recipe_picker")
	var plank_choice:=recipe_index(10)
	check(plank_choice>0,"planks recipe available")
	picker.select(plank_choice)
	picker.item_selected.emit(plank_choice)
	var prior_pattern: Array=game.get("craft_cells").duplicate()
	var stone_count:=int(game.call("stock",3))
	game.call("change_stock",3,-stone_count)
	var before_missing:=stock_snapshot()
	var sand_choice:=recipe_index(46)
	picker.select(sand_choice)
	picker.item_selected.emit(sand_choice)
	check(game.get("craft_cells")==prior_pattern and stock_snapshot()==before_missing,"missing ingredients do not replace preview or spend stock")
	check(game.get("recipe_feedback").text.contains("Faltam:") and game.get("recipe_feedback").text.contains("Pedra"),"missing ingredient named")
	# The visible cookbook, unlike the hidden quick picker, shows a
	# ghost preview even when prerequisites are missing.
	game.call("_select_book_recipe",sand_choice)
	check(int(game.get("recipe_preview_index"))==sand_choice,"visible recipe book previews missing recipe")
	check(game.call("craft_grid_result")==Vector2i.ZERO and game.get("craft_result_button").disabled,"ghost ingredient cannot be crafted")
	check(stock_snapshot()==before_missing,"ghost ingredient does not change stock")
	game.call("change_stock",3,stone_count)
	picker.select(plank_choice)
	picker.item_selected.emit(plank_choice)
	var wood_before:=int(game.call("stock",5))
	var plank_before:=int(game.call("stock",10))
	game.get("craft_result_button").pressed.emit()
	check(int(game.call("stock",5))==wood_before-1 and int(game.call("stock",10))==plank_before+4,"actual result uses existing crafting transaction")
	game.call("set_inventory",false)
	await preview_all(false)
	await preview_all(true)
	# A real LAN profile connects in the separate existing ENet suite. Here
	# verify the LAN menu catalog is exactly gated by server recipe support.
	game.set("lan_mode",true)
	for bench: bool in [false,true]:
		game.call("set_inventory",true,bench)
		var options: Array=game.get("recipe_patterns")
		var all_options: Array=game.call("quick_recipe_catalog",bench)
		var expected:=0
		for entry: Array in all_options:
			var accepted:=preload("res://lan_session.gd").craft_preview(entry[1]).x==int(entry[0])
			if accepted: expected+=1
			check(options.has(entry)==accepted,"LAN cookbook omits unsupported recipes")
		check(options.size()==expected,"LAN cookbook authoritative recipe count")
		game.call("set_inventory",false)
	game.set("lan_mode",false)
	print("INVENTORY AUDIT: search, preserved stock, missing ingredients, %d solo recipe previews, authoritative LAN catalog, %d errors" % [preview_cases,errors])
	quit(0 if errors==0 else 1)
