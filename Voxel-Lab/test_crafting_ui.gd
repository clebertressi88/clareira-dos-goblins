extends SceneTree
var game: Node3D
var cases:=0
var errors:=0

func _initialize() -> void:
	call_deferred("_run")

func fail(message: String) -> void:
	errors+=1
	printerr("CRAFT AUDIT FAIL: "+message)

func snapshot() -> Dictionary:
	var result: Dictionary={}
	for kind: int in game.call("inventory_kinds"):
		result[kind]=int(game.call("stock",kind))
	return result

func check_equal(before: Dictionary,expected_delta: Dictionary,label: String) -> void:
	var now:=snapshot()
	for kind: int in before:
		if now[kind]!=int(before[kind])+int(expected_delta.get(kind,0)):
			fail("%s stock %s: %d -> %d expected %d" % [label,game.call("item_name",kind),before[kind],now[kind],int(before[kind])+int(expected_delta.get(kind,0))])

# Legacy fixture stocks every known kind. The one-page inventory exposes
# old excess via name search, without adding hidden gameplay capacity.
func show_inventory_kind(kind: int) -> void:
	var query:String=game.item_name(kind)
	if game.inventory_search.text==query:return
	game.inventory_search.text=query
	game.refresh_inventory()
	game.inventory_search.release_focus()

func visible_inventory(kind: int,quantity: int) -> bool:
	show_inventory_kind(kind)
	var total:=0
	for child in game.get("inventory_items").get_children():
		var icon: Control=child.get_child(0)
		if int(icon.get("inventory_id"))==kind:total+=int(icon.get("inventory_amount"))
	return total==quantity

func input_motion(pos: Vector2,rel: Vector2,held: bool) -> void:
	var e:=InputEventMouseMotion.new()
	e.position=pos
	e.global_position=pos
	e.relative=rel
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(e)

func input_button(pos: Vector2,held: bool) -> void:
	var e:=InputEventMouseButton.new()
	e.position=pos
	e.global_position=pos
	e.button_index=MOUSE_BUTTON_LEFT
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	e.pressed=held
	Input.parse_input_event(e)

func drag_inventory(kind: int,dest: Vector2) -> bool:
	show_inventory_kind(kind)
	var src: Control
	for child in game.get("inventory_items").get_children():
		if int(child.get_child(0).get("inventory_id"))==kind:
			src=child
			break
	if not is_instance_valid(src): return false
	var scroll: ScrollContainer=game.get("inventory_items").get_parent()
	await process_frame
	await process_frame
	scroll.ensure_control_visible(src)
	await process_frame
	await process_frame
	var p:=src.get_global_rect().get_center()
	input_motion(p,Vector2.ZERO,false)
	input_button(p,true)
	await process_frame
	var start_drag:=p+Vector2(18,0)
	input_motion(start_drag,Vector2(18,0),true)
	await process_frame
	var data: Variant=root.gui_get_drag_data()
	var ok: bool=data is Dictionary and int(data.get("inventory_item",-1))==kind
	if not ok: print("DRAG DEBUG",kind," src:",src.get_global_rect()," scroll:",scroll.get_global_rect()," hover:",root.gui_get_hovered_control()," data:",data)
	input_motion(dest,dest-start_drag,true)
	await process_frame
	input_button(dest,false)
	await process_frame
	return ok

func right_button(pos: Vector2,held: bool) -> void:
	var e:=InputEventMouseButton.new()
	e.position=pos
	e.global_position=pos
	e.button_index=MOUSE_BUTTON_RIGHT
	e.button_mask=MOUSE_BUTTON_MASK_RIGHT if held else 0
	e.pressed=held
	Input.parse_input_event(e)

func reserve_one(kind: int,dest: Vector2) -> bool:
	show_inventory_kind(kind)
	var src: Control
	for child in game.get("inventory_items").get_children():
		if int(child.get_child(0).get("inventory_id"))==kind: src=child; break
	if not is_instance_valid(src): return false
	var scroll: ScrollContainer=game.get("inventory_items").get_parent()
	scroll.ensure_control_visible(src)
	await process_frame
	await process_frame
	var pos:=src.get_global_rect().get_center()
	# Existing held cursor can be returned via left click on its item.
	var held:=int(game.get("craft_cursor_kind"))
	if held!=0 and held!=kind:
		input_motion(pos,Vector2.ZERO,false)
		input_button(pos,true)
		await process_frame
		input_button(pos,false)
		await process_frame
	if int(game.get("craft_cursor_kind"))==0:
		input_motion(pos,Vector2.ZERO,false)
		right_button(pos,true)
		await process_frame
		right_button(pos,false)
		await process_frame
	if int(game.get("craft_cursor_kind"))!=kind: return false
	input_motion(dest,Vector2.ZERO,false)
	right_button(dest,true)
	await process_frame
	right_button(dest,false)
	await process_frame
	return true

func check_recipe(label: String,pattern: Array,result_kind: int,amount: int,durable: int=0) -> void:
	cases+=1
	var error_before:=errors
	# Independent recipes: replenish a legal backpack, instead of accumulating
	# hundreds of each material and every product from previous cases.
	for kind:int in game.inventory_kinds():
		if game.durable_item(kind):game.equipment_items(kind).clear()
		else:game.change_stock(kind,-game.stock(kind))
	for kind:int in [3,5,6,10,11,36,40,43,59,65,66]:game.change_stock(kind,32)
	for ingredient:int in pattern:
		if ingredient!=0 and game.stock(ingredient)==0:game.change_stock(ingredient,32)
	game.call("set_inventory",true,pattern.size()==9)
	await process_frame
	var before:=snapshot()
	var expected: Dictionary={result_kind:amount}
	for i in range(pattern.size()):
		var kind: int=pattern[i]
		if kind==0: continue
		var data={"inventory_item":kind}
		if game._craft_available(kind)>0 and not game.call("_craft_accept",Vector2.ZERO,data,i): fail(label+" valid ingredient rejected")
		# When a held cursor already reserves the remaining stock, its own
		# right-click deposit is validated separately by reserve_one.
		var slot: Control=game.get("craft_grid").get_child(i)
		if not await reserve_one(kind,slot.get_global_rect().get_center()): fail(label+" right-pick/one deposit did not succeed")
		if int(game.get("craft_cells")[i])!=kind: fail(label+" drag callback did not set cell")
		var icon: Control=game.get("craft_icons")[i]
		if int(icon.get("inventory_id"))!=kind or int(icon.get("inventory_amount"))!=1: fail(label+" ingredient icon mismatch")
		expected[kind]=int(expected.get(kind,0))-1
	check_equal(before,{},label+" preview")
	var result: Vector2i=game.call("craft_grid_result")
	var result_icon: Control=game.get("craft_result_icon")
	var button: Button=game.get("craft_result_button")
	if result!=Vector2i(result_kind,amount) or button.disabled or int(result_icon.get("inventory_id"))!=result_kind or int(result_icon.get("inventory_amount"))!=amount:
		fail(label+" wrong result preview: "+str(result))
		game.call("set_inventory",false)
		return
	var result_pos:=button.get_global_rect().get_center()
	input_motion(result_pos,Vector2.ZERO,false)
	input_button(result_pos,true)
	await process_frame
	input_button(result_pos,false)
	await process_frame
	check_equal(before,expected,label+" craft")
	if game.get("craft_cells").count(0)!=pattern.size() or not button.disabled or int(result_icon.get("inventory_amount"))!=0: fail(label+" result did not clear")
	var after:=snapshot()
	button.pressed.emit()
	check_equal(after,{},label+" repeated result")
	if not visible_inventory(result_kind,int(after[result_kind])): fail(label+" product missing from visible inventory")
	if durable>0:
		var uses: Array=game.call("equipment_items",result_kind)
		if uses.is_empty() or int(uses.back())!=durable: fail(label+" durability incorrect")
	if errors==error_before: print("CRAFT ITEM OK: "+label+" -> "+str(amount))
	game.call("set_inventory",false)

func _run() -> void:
	root.size=Vector2i(1280,720)
	var scene:=load("res://lab.tscn") as PackedScene
	game=scene.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	for kind in [3,5,6,10,11,36,40,43,59,66]: game.call("change_stock",kind,32)
	await check_recipe("Areia de pedra",[3,0,0,0],46,2)
	await check_recipe("Tábuas 2x2",[5,0,0,0],10,4)
	game.change_stock(84,8);game.change_stock(88,8);game.change_stock(85,20);game.change_stock(89,20)
	await check_recipe("Tábuas ipê 2x2",[84,0,0,0],85,4)
	await check_recipe("Tábuas pinheiro 2x2",[88,0,0,0],89,4)
	await check_recipe("Tábuas ipê 3x3",[84,0,0,0,0,0,0,0,0],85,4)
	await check_recipe("Tábuas pinheiro 3x3",[88,0,0,0,0,0,0,0,0],89,4)
	await check_recipe("Porta ipê",[85,85,0,85,85,0,85,85,0],92,1)
	await check_recipe("Porta pinheiro",[89,89,0,89,89,0,89,89,0],96,1)
	await check_recipe("Gravetos 2x2 esquerda",[10,0,10,0],11,4)
	await check_recipe("Gravetos 2x2 direita",[0,10,0,10],11,4)
	await check_recipe("Balde 2x2",[10,10,10,0],12,1,4)
	await check_recipe("Bancada 2x2",[10,10,10,10],15,1)
	await check_recipe("Tábuas 3x3",[0,0,0,0,0,5,0,0,0],10,4)
	await check_recipe("Gravetos 3x3 cima",[0,10,0,0,10,0,0,0,0],11,4)
	await check_recipe("Gravetos 3x3 baixo",[0,0,0,0,0,10,0,0,10],11,4)
	await check_recipe("Bancada 3x3 canto",[0,0,0,0,10,10,0,10,10],15,1)
	await check_recipe("Enxada de madeira",[10,10,0,0,11,0,0,11,0],76,1,30)
	# Old plank+stick recipe is deliberately invalid, without changing stock.
	game.call("set_inventory",true,false)
	var obsolete_before:=snapshot()
	game.call("_craft_drop",Vector2.ZERO,{"inventory_item":10},0)
	game.call("_craft_drop",Vector2.ZERO,{"inventory_item":11},2)
	if game.call("craft_grid_result")!=Vector2i.ZERO or bool(game.call("craft_recipe",32)): fail("obsolete plank torch recipe accepted")
	game.get("craft_result_button").pressed.emit()
	check_equal(obsolete_before,{},"obsolete plank torch rejection")
	game.call("set_inventory",false)
	await check_recipe("Tocha carvão mineral 2x2",[40,0,11,0],32,4)
	await check_recipe("Tocha carvão vegetal 2x2",[36,0,11,0],32,4)
	await check_recipe("Tocha carvão vegetal 3x3",[36,0,0,11,0,0,0,0,0],32,4)
	await check_recipe("Tocha minério de carvão 3x3",[0,40,0,0,11,0,0,0,0],32,4)
	await check_recipe("Balde V superior",[10,0,10,0,10,0,0,0,0],12,1,4)
	await check_recipe("Balde V inferior",[0,0,0,10,0,10,0,10,0],12,1,4)
	await check_recipe("Balde ferro V superior",[43,0,43,0,43,0,0,0,0],63,1,20)
	await check_recipe("Balde ferro V inferior",[0,0,0,43,0,43,0,43,0],63,1,20)
	await check_recipe("Porta esquerda",[10,10,0,10,10,0,10,10,0],24,1)
	await check_recipe("Porta direita",[0,10,10,0,10,10,0,10,10],24,1)
	await check_recipe("Porta com janela esquerda",[47,47,0,10,10,0,10,10,0],79,1)
	await check_recipe("Porta com janela direita",[0,47,47,0,10,10,0,10,10],79,1)
	await check_recipe("Cerca superior",[10,11,10,10,11,10,0,0,0],26,3)
	await check_recipe("Cerca inferior",[0,0,0,10,11,10,10,11,10],26,3)
	await check_recipe("Portão superior",[11,10,11,11,10,11,0,0,0],27,1)
	await check_recipe("Portão inferior",[0,0,0,11,10,11,11,10,11],27,1)
	await check_recipe("Escada",[11,0,11,11,11,11,11,0,11],29,3)
	await check_recipe("Degraus esquerda",[10,0,0,10,10,0,10,10,10],35,4)
	await check_recipe("Degraus direita",[0,0,10,0,10,10,10,10,10],35,4)
	await check_recipe("Baú",[10,10,10,10,0,10,10,10,10],30,1)
	await check_recipe("Fornalha",[3,3,3,3,0,3,3,3,3],31,1)
	await check_recipe("Cama superior",[6,6,6,10,10,10,0,0,0],37,1)
	await check_recipe("Cama inferior",[0,0,0,6,6,6,10,10,10],37,1)
	await check_recipe("Bloco de palha",[59,59,59,59,59,59,59,59,59],65,1)
	game.call("change_stock",65,2)
	await check_recipe("Cama de palha",[65,65,65,10,10,10,0,0,0],37,1)
	await check_recipe("Cama de couro superior",[66,66,66,10,10,10,0,0,0],77,1)
	await check_recipe("Cama de couro inferior",[0,0,0,66,66,66,10,10,10],77,1)
	await check_recipe("Tapete de coelho",[66,66,0,0,0,0,0,0,0],83,1)
	for mat: int in [10,3]:
		var suffix: String="madeira" if mat==10 else "pedra"
		var pick:=17 if mat==10 else 18
		var axe:=19 if mat==10 else 20
		var shovel:=21 if mat==10 else 22
		var sword:=16 if mat==10 else 23
		var wear:=30 if mat==10 else 90
		await check_recipe("Picareta "+suffix,[mat,mat,mat,0,11,0,0,11,0],pick,1,wear)
		await check_recipe("Machado "+suffix+" esquerda",[mat,mat,0,mat,11,0,0,11,0],axe,1,wear)
		await check_recipe("Machado "+suffix+" direita",[0,mat,mat,0,11,mat,0,11,0],axe,1,wear)
		await check_recipe("Pá "+suffix,[0,mat,0,0,11,0,0,11,0],shovel,1,wear)
		await check_recipe("Espada "+suffix,[0,mat,0,0,mat,0,0,11,0],sword,1,wear)
	await check_recipe("Gamela de madeira",[0,10,0,0,10,0,0,10,0],73,1)
	await check_recipe("Ensopado 2x2",[45,61,73,0],74,1)
	await check_recipe("Ensopado 3x3",[45,61,0,73,0,0,0,0,0],74,1)
	await check_recipe("Picareta de ferro",[43,43,43,0,11,0,0,11,0],72,1,180)
	await check_recipe("Capacete",[43,43,43,43,0,43,0,0,0],50,1,80)
	await check_recipe("Peitoral",[43,0,43,43,43,43,43,43,43],51,1,120)
	await check_recipe("Calças",[43,43,43,43,0,43,43,0,43],52,1,100)
	await check_recipe("Botas",[43,0,43,43,0,43,0,0,0],53,1,70)
	await check_recipe("Escudo",[10,43,10,10,10,10,0,10,0],54,1,55)
	await check_recipe("Arco",[0,11,6,11,0,6,0,11,6],55,1,45)
	await check_recipe("Flechas",[0,3,0,0,11,0,0,6,0],56,4)
	await check_recipe("Placa de madeira",[10,10,10,10,10,10,0,11,0],57,3)
	await check_recipe("Laje superior",[10,10,10,0,0,0,0,0,0],48,6)
	await check_recipe("Laje inferior",[0,0,0,0,0,0,10,10,10],48,6)
	await check_recipe("Telhado diagonal",[10,0,0,0,10,0,0,0,10],49,3)
	await check_recipe("Telhado diagonal inverso",[0,0,10,0,10,0,10,0,0],49,3)
	await check_recipe("Pão de trigo",[59,59,59,0,0,0,0,0,0],62,1)
	# Reserve only 1, then reject reuse, bad data and out-of-range slot.
	game.set("wood_count",1)
	game.call("set_inventory",true,false)
	var before:=snapshot()
	game.call("_craft_drop",Vector2.ZERO,{"inventory_item":5},0)
	game.call("_craft_drop",Vector2.ZERO,{"inventory_item":5},1)
	game.call("_craft_drop",Vector2.ZERO,{"bad":5},2)
	game.call("_craft_drop",Vector2.ZERO,{"inventory_item":5},9)
	if game.get("craft_cells")!=[5,0,0,0]: fail("reservation/invalid drag")
	game.call("_clear_craft_slot",0)
	check_equal(before,{},"clear reservation")
	game.call("_craft_drop",Vector2.ZERO,{"inventory_item":5},1)
	game.call("set_inventory",false)
	check_equal(before,{},"close reservation")
	game.call("set_inventory",true,true)
	for i in [0,1,4]: game.call("_craft_drop",Vector2.ZERO,{"inventory_item":10},i)
	if game.call("craft_grid_result")!=Vector2i.ZERO: fail("nonrecipe planks invalid pattern accepted")
	game.get("craft_result_button").pressed.emit()
	check_equal(before,{},"invalid recipe")
	game.call("set_inventory",false)
	# All inventory kinds, including those found/collected rather than crafted.
	for kind: int in game.call("inventory_kinds"):
		if int(game.call("stock",kind))==0:
			if game.call("durable_item",kind): game.call("equipment_items",kind).append(12)
			else: game.call("change_stock",kind,1)
	game.call("set_inventory",true,false)
	await process_frame
	var hotbar: Control=game.get("hotbar")
	var spot:=Vector2((hotbar.size.x-78.0*6.0)/2.0+39.0+78.0*2.0,96.0)
	# Legacy visibility covers every backpack kind even when over capacity.
	for kind:int in game.call("inventory_kinds"):
		if not visible_inventory(kind,int(game.call("backpack_stock",kind))):fail("inventory visibility "+str(kind))
	# Physical drag must be tested with legal capacity, not a 62-kind legacy bag.
	for kind:int in game.call("inventory_kinds"):
		if game.call("durable_item",kind):game.call("equipment_items",kind).clear()
		else:game.call("change_stock",kind,-int(game.call("stock",kind)))
	game.slot_items.fill(0)
	game.slot_amounts.fill(0)
	for kind: int in game.call("inventory_kinds"):
		if game.call("durable_item",kind):game.call("equipment_items",kind).append(12)
		else:game.call("change_stock",kind,1)
		game.refresh_inventory()
		var select_before:=snapshot()
		if not visible_inventory(kind,1):fail("physical backpack visibility "+str(kind))
		if not game.call("_hotbar_accept_drop",spot,{"inventory_item":kind}): fail("hotbar drag rejected "+str(kind))
		if not await drag_inventory(kind,hotbar.get_global_rect().position+spot): fail("hotbar mouse drag did not start "+str(kind))
		if game.get("slot_items")[2]!=kind or int(game.get("selected"))!=3 or int(hotbar.get("amounts")[2])!=1:fail("hotbar drag mapping "+str(kind))
		if game.backpack_stock(kind)!=0:fail("hotbar duplicates backpack "+str(kind))
		check_equal(select_before,{},"hotbar assignments")
		if not game.clear_hotbar_slot(3):fail("return physical stack "+str(kind))
		if game.backpack_stock(kind)!=1:fail("return exact quantity "+str(kind))
		if game.call("durable_item",kind):game.call("equipment_items",kind).clear()
		else:game.call("change_stock",kind,-1)
		game.refresh_inventory()
	if game.call("_hotbar_accept_drop",Vector2(0,0),{"inventory_item":5}): fail("invalid hotbar click")
	game.call("set_inventory",false)
	print("CRAFT AUDIT: %d recipe cases, %d inventory items, %d errors" % [cases,game.call("inventory_kinds").size(),errors])
	quit(0 if errors==0 else 1)

