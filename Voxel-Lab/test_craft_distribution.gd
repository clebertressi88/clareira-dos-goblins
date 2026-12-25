extends SceneTree

const LAN=preload("res://lan_session.gd")
var game: Node3D
var errors:=0
var point:=Vector2.ZERO

func _initialize() -> void: _run.call_deferred()

func check(value: bool,message: String) -> void:
	if not value:
		errors+=1
		printerr("CRAFT DISTRIBUTION FAIL: "+message)

func move(pos: Vector2,mask: int=0) -> void:
	var e:=InputEventMouseMotion.new()
	e.position=pos
	e.global_position=pos
	e.relative=pos-point
	e.button_mask=mask
	point=pos
	Input.parse_input_event(e)
	await process_frame

func button(index: MouseButton,down: bool,shift: bool=false) -> void:
	var e:=InputEventMouseButton.new()
	e.position=point
	e.global_position=point
	e.button_index=index
	e.pressed=down
	e.button_mask=(MOUSE_BUTTON_MASK_LEFT if index==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	e.shift_pressed=shift
	Input.parse_input_event(e)
	await process_frame

func inventory_pos(kind: int) -> Vector2:
	for child: Control in game.get("inventory_items").get_children():
		if int(child.get_child(0).get("inventory_id"))==kind:
			var scroll: ScrollContainer=game.get("inventory_items").get_parent()
			scroll.ensure_control_visible(child)
			await process_frame
			await process_frame
			return child.get_global_rect().get_center()
	check(false,"inventory item not visible: "+str(kind))
	return Vector2(-9999,-9999)

func cell_pos(slot: int) -> Vector2:
	return game.get("craft_grid").get_child(slot).get_global_rect().get_center()

func stock(kind: int) -> int: return int(game.call("stock",kind))
func cells() -> Array: return game.get("craft_cells").duplicate()

func set_stock(kind: int,amount: int) -> void:
	game.call("change_stock",kind,amount-stock(kind))

func open_grid(bench: bool) -> void:
	game.call("set_inventory",true,bench)
	await process_frame
	await process_frame

func right_paint(kind: int,slots: Array) -> void:
	await move(await inventory_pos(kind))
	await button(MOUSE_BUTTON_RIGHT,true)
	for slot: int in slots: await move(cell_pos(slot),MOUSE_BUTTON_MASK_RIGHT)
	await button(MOUSE_BUTTON_RIGHT,false)

func take_result() -> void:
	var result: Button=game.get("craft_result_button")
	await move(result.get_global_rect().get_center())
	await button(MOUSE_BUTTON_LEFT,true)
	await button(MOUSE_BUTTON_LEFT,false)

func _run() -> void:
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	# Actual right-button input into all four cells; repeat visits do not duplicate.
	set_stock(10,8)
	set_stock(15,0)
	await open_grid(false)
	await right_paint(10,[0,1,3,1,2,0])
	check(cells()==[10,10,10,10],"right drag one each, repeated cells ignored")
	check(stock(10)==8 and stock(15)==0,"reservations did not consume stock")
	check(game.call("craft_grid_result")==Vector2i(15,1),"valid 2x2 workbench preview")
	await take_result()
	check(stock(10)==4 and stock(15)==1 and cells()==[0,0,0,0],"normal craft consumes exactly four once")

	# Shift+click fills empty slots only, bounded by actual inventory.
	set_stock(3,1)
	set_stock(10,2)
	await open_grid(true)
	await right_paint(3,[0,0,1,2])
	check(cells()==[3,0,0,0,0,0,0,0,0],"limited stock prevents overreservation")
	await move(await inventory_pos(10))
	await button(MOUSE_BUTTON_LEFT,true,true)
	await button(MOUSE_BUTTON_LEFT,false,true)
	check(cells()==[3,10,10,0,0,0,0,0,0],"Shift-click exhausted stock after two free cells")
	check(stock(3)==1 and stock(10)==2,"Shift-click does not consume")
	await right_paint(10,[0,3,4])
	check(cells()==[3,10,10,0,0,0,0,0,0],"occupied slots preserved and stock still bounded")
	# Existing left click clears a cell; right-drag can resume from a populated cell.
	await move(cell_pos(2))
	await button(MOUSE_BUTTON_LEFT,true)
	await button(MOUSE_BUTTON_LEFT,false)
	check(cells()==[3,10,0,0,0,0,0,0,0] and int(game.get("craft_cursor_count"))==1,"left click picks the cell stack")
	await move(await inventory_pos(10))
	await button(MOUSE_BUTTON_LEFT,true)
	await button(MOUSE_BUTTON_LEFT,false)
	await move(cell_pos(1))
	await button(MOUSE_BUTTON_RIGHT,true)
	await move(cell_pos(4),MOUSE_BUTTON_MASK_RIGHT)
	await button(MOUSE_BUTTON_RIGHT,false)
	check(cells()==[3,0,0,0,10,0,0,0,0],"right drag moves half of occupied grid cell")
	# Mouse release ends paint; closing cancels any active stroke and reservations.
	await move(cell_pos(6))
	check(cells()==[3,0,0,0,10,0,0,0,0],"moving after release paints nothing")
	await move(await inventory_pos(10))
	await button(MOUSE_BUTTON_RIGHT,true)
	game.call("set_inventory",false)
	await open_grid(true)
	await move(cell_pos(0),MOUSE_BUTTON_MASK_RIGHT)
	await button(MOUSE_BUTTON_RIGHT,false)
	check(cells()==[0,0,0,0,0,0,0,0,0],"close/reopen cancels active stroke")
	check(stock(3)==1 and stock(10)==2,"close returned all reservations")

	# Exercise the exact LAN host craft request/response with actual UI and no socket.
	# The same craft handler validates remote RPCs; this test intentionally avoids a port.
	var host:=LAN.new()
	host.game=game
	host.hosting=true
	host.ready_for_play=true
	host.participants[1]="test"
	host.profiles["test"]={"inventory":[]}
	host.inventories[1]={10:4}
	game.set("lan",host)
	game.set("lan_mode",true)
	set_stock(10,4)
	set_stock(15,0)
	await open_grid(false)
	host.craft_pending=true
	await right_paint(10,[0,1,2,3])
	check(cells()==[0,0,0,0],"pending LAN craft rejects brush")
	host.craft_pending=false
	await move(await inventory_pos(10))
	await button(MOUSE_BUTTON_LEFT,true,true)
	await button(MOUSE_BUTTON_LEFT,false,true)
	check(cells()==[10,10,10,10] and stock(10)==4,"LAN Shift preview reserves correct pattern")
	check(game.call("craft_grid_result")==Vector2i(15,1),"LAN host recipe preview")
	await take_result()
	check(int(host.inventories[1].get(10,-1))==0 and int(host.inventories[1].get(15,0))==1,"LAN authority consumed inventory once")
	check(stock(10)==0 and stock(15)==1 and cells()==[0,0,0,0],"LAN authoritative UI response")
	game.set("lan_mode",false)
	game.set("lan",null)
	host.free()
	game.call("set_inventory",false)
	if errors==0: print("CRAFT DISTRIBUTION OK: right drag, Shift fill, reservation, actual UI, LAN authority")
	quit(0 if errors==0 else 1)
