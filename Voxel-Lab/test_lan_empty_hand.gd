extends SceneTree
# Actual game camera/collision and panels, recorded network calls. Headless Godot
# cannot capture the mouse, so invoke the same right-click router as the event.
class RecordingLan:
	extends Node
	var ready_for_play:=true
	var local_mining_allowed:=true
	var hosting:=false
	var craft_pending:=false
	var eats:Array=[]
	var places:Array=[]
	var toggles:Array=[]
	var views:Array=[]
	var crops:Array=[]
	func request_eat(kind: int) -> void: eats.append(kind)
	func request_block(placing: bool,cell: Vector3i,kind: int,mount: int) -> void: places.append([placing,cell,kind,mount])
	func request_toggle(cell: Vector3i) -> void: toggles.append(cell)
	func request_chest_view(cell: Vector3i,opened: bool) -> void: views.append([cell,opened])
	func request_crop(placing: bool,cell:Vector3i,kind:int) -> void: crops.append([placing,cell,kind])
func _initialize() -> void: run.call_deferred()
func check(ok: bool,reason: String) -> bool:
	if ok: return true
	printerr("EMPTY HAND FAIL: "+reason)
	quit(1)
	return false
func settle() -> void:
	await physics_frame
	await physics_frame
	await process_frame
func aim(g: Node,cell: Vector3i,kind: int) -> void:
	g.changes[cell]=kind
	g.structure_orientation[cell]=0
	g.rebuild_around(cell)
	g.player.position=Vector3(cell)+Vector3(.5,-1,2.5)
	g.player.rotation=Vector3.ZERO
	g.camera.rotation=Vector3.ZERO
	await settle()
func run() -> void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await settle()
	var l:=RecordingLan.new()
	g.add_child(l)
	g.lan=l
	g.lan_mode=true
	var cell:=Vector3i(2,19,2)
	g.selected=6
	g.slot_items[5]=g.AIR
	g.slot_amounts[5]=0
	g.change_stock(g.ITEM_APPLE,-g.stock(g.ITEM_APPLE))
	await aim(g,cell,g.FURNACE)
	g.lan_right_click(false)
	if not check(g.inventory_open and g.active_storage_kind==g.FURNACE and g.active_storage_cell==cell and g.storage_panel.visible and l.eats.is_empty(),"empty assigned apple slot opens actual furnace panel; no eat RPC"): return
	g.set_inventory(false)
	g.grant_tool(g.ITEM_WOOD_PICK,2)
	g.slot_items[5]=g.ITEM_WOOD_PICK
	g.slot_amounts[5]=1
	g.lan_right_click(false)
	if not check(g.active_storage_kind==g.FURNACE and g.storage_panel.visible and g.tool_remaining(g.ITEM_WOOD_PICK)==2,"held tool opens furnace without wear"): return
	g.set_inventory(false)
	g.slot_items[5]=g.ITEM_APPLE
	g.slot_amounts[5]=1
	g.change_stock(g.ITEM_APPLE,1)
	g.lan_right_click(false)
	if not check(g.active_storage_kind==g.FURNACE and g.stock(g.ITEM_APPLE)==1 and l.eats.is_empty(),"held real food opens targeted furnace instead of eating"): return
	g.set_inventory(false)
	g.lan_right_click(true)
	if not check(not g.inventory_open and l.eats.is_empty() and l.places.is_empty(),"Shift with food neither opens nor consumes"): return
	g.slot_items[5]=g.DIRT
	g.slot_amounts[5]=1
	g.change_stock(g.DIRT,1)
	g.lan_right_click(true)
	if not check(not g.inventory_open and l.places.size()==1 and l.places[0]==[true,cell+Vector3i.BACK,g.DIRT,4],"Shift with placeable block requests neighboring placement"): return
	g.slot_items[5]=g.AIR
	g.slot_amounts[5]=0
	g.change_stock(g.ITEM_APPLE,-g.stock(g.ITEM_APPLE))
	await aim(g,cell,g.CHEST)
	# Lower chest hit: the camera is aimed at the body rather than over its lid.
	g.player.position.y-=.25
	await settle()
	g.lan_right_click(false)
	if not check(g.active_storage_kind==g.CHEST and g.storage_panel.visible and l.views==[[cell,true]],"empty hand chest panel + view request"): return
	g.set_inventory(false)
	if not check(l.views==[[cell,true],[cell,false]],"close chest view unchanged"): return
	await aim(g,cell,g.WORKBENCH)
	g.lan_right_click(false)
	if not check(g.inventory_open and g.inventory_panel.visible and g.craft_cells.size()==9,"empty hand workbench opens crafting"): return
	g.set_inventory(false)
	await aim(g,cell,g.WOOD_GATE)
	g.lan_right_click(false)
	if not check(l.toggles==[cell] and l.eats.is_empty(),"empty hand opens gate through authoritative toggle"): return
	await aim(g,cell,g.DOOR)
	g.lan_right_click(false)
	if not check(l.toggles==[cell,cell],"empty hand door sends authoritative toggle"): return
	await aim(g,cell,g.STONE)
	g.lan_right_click(false)
	if not check(l.eats.is_empty() and l.places.size()==1,"empty slot against plain stone emits nothing"): return
	g.change_stock(g.ITEM_APPLE,1)
	g.slot_items[5]=g.ITEM_APPLE
	g.slot_amounts[5]=1
	g.lan_right_click(false)
	if not check(l.eats==[g.ITEM_APPLE],"real food still eats away from interactive target"): return
	print("LAN EMPTY HAND OK: actual camera targets and panels, empty/food/tool slots, chest view, workbench, gate, Shift placement, food preserved")
	g.lan_mode=false
	g.lan=null
	quit(0)
