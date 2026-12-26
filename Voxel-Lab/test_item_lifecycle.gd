extends SceneTree
var game: Node3D
var errors:=0

func _initialize() -> void:
	call_deferred("_run")
func fail(message: String) -> void:
	errors+=1
	printerr("ITEM LIFECYCLE FAIL: "+message)

func clear_fixture_stock() -> void:
	# Each independent lifecycle case begins with an empty backpack.
	for kind: int in game.call("inventory_kinds"):
		var count:=int(game.call("stock",kind))
		if game.call("durable_item",kind):game.call("equipment_items",kind).clear()
		elif count>0: game.call("change_stock",kind,-count)

func _run() -> void:
	root.size=Vector2i(1280,720)
	game=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	var player: CharacterBody3D=game.get("player")
	var hotbar: Control=game.get("hotbar")
	var original_pos:=player.position
	var chest:=Vector3i(28,20,28)
	var furnace:=chest+Vector3i.RIGHT
	var edits: Dictionary=game.get("changes")
	edits[chest]=30
	edits[furnace]=31
	var item_kinds: Array=game.call("inventory_kinds")
	var checked:=0
	for kind: int in item_kinds:
		clear_fixture_stock()
		var label: String=game.call("item_name",kind)
		var durable: bool=game.call("durable_item",kind)
		var max_uses:=0
		var durability:=0
		if durable:
			max_uses=40 if kind==14 else (30 if kind==16 else int(game.call("tool_max",kind)))
			durability=maxi(1,max_uses/2)
			var uses: Array=game.call("equipment_items",kind)
			uses.clear()
			uses.append(durability)
		else:
			var initial: int=game.call("stock",kind)
			game.call("change_stock",kind,1-initial)
		if int(game.call("stock",kind))!=1 or not game.call("assign_slot",1,kind): fail(label+" stock/assignment")
		if durable:
			var fraction: float=hotbar.get("durability_fraction")[0]
			if absf(fraction-float(durability)/float(max_uses))>.002: fail(label+" HUD durability")
		for id: int in game.get("apple_drops").keys(): game.call("remove_drop",id)
		player.position=original_pos
		var next_id: int=game.get("next_apple_id")
		if not game.call("drop_selected") or int(game.call("stock",kind))!=0 or int(game.get("drop_kinds").get(next_id,0))!=kind:
			fail(label+" real Q drop")
			continue
		if durable and int(game.get("drop_club_durability").get(next_id,0))!=durability: fail(label+" dropped durability")
		game.call("update_apples",.01)
		if not game.get("apple_nodes").has(next_id): fail(label+" missing drop mesh")
		var pos: Vector3=game.get("apple_drops")[next_id]
		player.position=pos
		game.get("drop_pickup_delay").erase(next_id)
		game.call("update_apples",0.0)
		if int(game.call("stock",kind))!=1 or game.get("apple_drops").has(next_id): fail(label+" pickup or duplication")
		if durable and int(game.call("equipment_items",kind)[0])!=durability: fail(label+" pickup durability")
		player.position=original_pos
		var source_slot:int=game.slot_items.find(kind)+1
		if source_slot<1:fail(label+" pickup did not fill hotbar")
		if int(game.call("chest_transfer",chest,kind,true,1,0,Vector3i(0,-999,0),source_slot))!=1 or int(game.call("stock",kind))!=0 or int(game.call("chest_transfer",chest,kind,true,1))!=0:
			fail(label+" chest deposit")
		if int(game.call("chest_transfer",chest,kind,false,1))!=1 or int(game.call("stock",kind))!=1 or int(game.call("chest_transfer",chest,kind,false,1))!=0:
			fail(label+" chest withdrawal")
		if durable and int(game.call("equipment_items",kind)[0])!=durability: fail(label+" chest durability")
		checked+=1
		print("ITEM LIFECYCLE OK: "+label)
	for raw: int in [5,41,46]:
		for fuel: int in [10,36,40]:
			clear_fixture_stock()
			var output:=36 if raw==5 else 43 if raw==41 else 47
			game.call("change_stock",raw,2-int(game.call("stock",raw)))
			game.call("change_stock",fuel,2-int(game.call("stock",fuel)))
			var raw_before: int=game.call("stock",raw)
			var fuel_before: int=game.call("stock",fuel)
			var output_before: int=game.call("stock",output)
			game.call("open_storage",furnace,31)
			var sources: Dictionary=game.get("furnace_available_buttons")
			var take_button: Button=game.get("furnace_output_slot")
			# Right click takes half of each fresh two-item test stack.
			var right:=InputEventMouseButton.new()
			right.pressed=true
			right.button_index=MOUSE_BUTTON_RIGHT
			sources[raw].gui_input.emit(right)
			sources[fuel].gui_input.emit(right)
			game.call("refresh_storage_panel")
			game.call("refresh_storage_panel")
			take_button.pressed.emit()
			if not game.get("furnace_states").has(furnace) or int(game.call("stock",raw))!=raw_before-1 or int(game.call("stock",fuel))!=fuel_before-1 or int(game.call("stock",output))!=output_before-(1 if output==fuel else 0): fail("furnace input/fuel/repeat "+str([raw,fuel]))
			game.call("advance_furnaces",5.1)
			take_button.pressed.emit()
			take_button.pressed.emit()
			var paid: Dictionary=game.get("furnace_states").get(furnace,{})
			var uses_expected:=7 if fuel==40 else 0
			if (not paid.is_empty())!=(uses_expected>0) or int(paid.get("fuel_uses",0))!=uses_expected or float(paid.get("remaining",0.0))!=0.0 or int(paid.get("raw_count",0))!=0 or int(paid.get("fuel_count",0))!=0 or int(paid.get("output_count",0))!=0 or int(game.call("stock",output))!=output_before+1-(1 if output==fuel else 0): fail("furnace output/duplicate/paid credit "+str([raw,fuel]))
			game.call("set_inventory",false)
			# Each of the nine recipe/fuel combinations has an independent, fresh
			# furnace fixture; retained mineral credit is verified above.
			game.get("furnace_states").erase(furnace)
			print("FURNACE RECIPE OK: %s + %s -> %s" % [game.call("item_name",raw),game.call("item_name",fuel),game.call("item_name",output)])
	print("ITEM LIFECYCLE AUDIT: %d types, nine furnace recipes, %d errors" % [checked,errors])
	quit(0 if errors==0 else 1)

