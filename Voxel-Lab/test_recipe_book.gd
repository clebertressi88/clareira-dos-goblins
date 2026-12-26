extends SceneTree

var game: Node3D
var errors:=0
var cursor:=Vector2.ZERO

func _initialize() -> void: _run.call_deferred()

func check(ok: bool,message: String) -> void:
	if not ok:
		errors+=1
		printerr("RECIPE BOOK FAIL: "+message)

func click(control: Control) -> void:
	var pos:=control.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=pos
	motion.global_position=pos
	motion.relative=pos-cursor
	cursor=pos
	Input.parse_input_event(motion)
	await process_frame
	for down: bool in [true,false]:
		var button:=InputEventMouseButton.new()
		button.position=pos
		button.global_position=pos
		button.button_index=MOUSE_BUTTON_LEFT
		button.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		button.pressed=down
		Input.parse_input_event(button)
		await process_frame
	# The separate book animates neither geometry nor stock, but the
	# Container minimum and centered bounds settle via deferred layout.
	for i in range(4):await process_frame

func stock(kind: int) -> int: return int(game.call("stock",kind))
func snapshot() -> Dictionary:
	var result: Dictionary={}
	for kind: int in game.call("inventory_kinds"): result[kind]=stock(kind)
	return result

func _run() -> void:
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.call("change_stock",5,10)
	game.call("set_inventory",true,true)
	await process_frame
	await process_frame
	var panel: Control=game.get("inventory_panel")
	var button: Button=game.get("recipe_book_button")
	var book: ScrollContainer=game.get("recipe_book_panel")
	var grid: GridContainer=game.get("recipe_book_grid")
	var row: HBoxContainer=game.get("recipe_crafting_row")
	check(panel.size.x>=850 and panel.size.y>=450,"inventory modestly enlarged")
	check(button.icon!=null and button.icon.get_size()==Vector2(28,26) and button.is_visible_in_tree(),"book icon visible")
	check(not book.visible and row.visible,"closed by default")
	var before:=snapshot()
	await click(button)
	check(book.visible and button.button_pressed and row.visible and not row.get_global_rect().intersects(book.get_global_rect()),"actual click opens image book beside visible crafting")
	var entries: Array=game.get("recipe_patterns")
	check(grid.get_child_count()==entries.size() and entries.size()>30,"visual gallery includes full catalog")
	for i in range(entries.size()):
		var entry: Array=entries[i]
		var item_button: Button=grid.get_child(i)
		var icon: Control=item_button.get_child(0)
		check(int(icon.get("inventory_id"))==int(entry[0]) and int(icon.get("inventory_amount"))>0 and item_button.text.is_empty() and item_button.tooltip_text.contains(game.call("item_name",int(entry[0]))) and not item_button.accessibility_name.is_empty(),"recipe item image and name")
	await click(button)
	check(not book.visible and row.visible,"second actual click closes image book")
	await click(button)
	# Catalog order is presentation, not a recipe ID. New tools may appear
	# before planks; explicitly choose the recipe the stock fixture can make.
	var plank_index:=-1
	var hoe_index:=-1
	for i in range(entries.size()):
		var entry:Array=entries[i]
		if int(entry[0])==10 and entry[1].count(5)==1:plank_index=i
		if int(entry[0])==76:hoe_index=i
	check(plank_index>=0,"plank recipe present regardless of catalog order")
	if plank_index<0:quit(1);return
	# The new hoe can be selected even with missing ingredients, but only
	# previews its ghost pattern; it may never grant a different recipe.
	if hoe_index>=0:
		var hoe:Control=grid.get_child(hoe_index)
		book.ensure_control_visible(hoe)
		await process_frame;await process_frame
		await click(hoe)
		check(book.visible and row.visible and game.recipe_preview_index==hoe_index+1 and game.call("craft_grid_result")==Vector2i.ZERO and game.craft_result_button.disabled and snapshot()==before,"missing hoe renders ghost without consuming or creating stock")
	var plank:Control=grid.get_child(plank_index)
	book.ensure_control_visible(plank)
	await process_frame;await process_frame
	await click(plank)
	check(book.visible and row.visible,"selecting item previews in adjacent crafting")
	check(game.call("craft_grid_result")==Vector2i(10,4) and snapshot()==before,"image selection previews without spending")
	await click(game.get("craft_result_button"))
	check(stock(5)==int(before[5])-1 and stock(10)==int(before[10])+4,"recipe crafted with existing transaction")

	await click(button)
	# Smaller viewport: scale about center, and verify the icon book remains usable.
	root.size=Vector2i(800,600)
	await process_frame
	await process_frame
	game.call("_fit_inventory_panel")
	await process_frame
	check(panel.scale.x<1.0 and panel.scale.x==panel.scale.y,"uniform small viewport scale")
	var extent:=panel.get_global_rect()
	check(extent.size.x<=float(root.size.x)+1.0 and extent.size.y<=float(root.size.y)+1.0,"scaled inventory fits viewport")
	await click(button)
	check(book.visible,"recipe book opens on scaled small viewport")
	var last: Control=grid.get_child(grid.get_child_count()-1)
	book.ensure_control_visible(last)
	await process_frame
	await process_frame
	check(book.scroll_vertical>0,"gallery scrolls to last recipe")
	await click(button)
	check(not book.visible and row.visible,"small viewport closes recipe book")
	game.call("set_inventory",false)
	if errors==0: print("RECIPE BOOK OK: book icon, full pictorial catalog, toggle/preview/craft, scaled layout and scroll")
	quit(0 if errors==0 else 1)
