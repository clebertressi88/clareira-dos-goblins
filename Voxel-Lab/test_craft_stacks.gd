extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var game:Node
var prefix:String
var world_count:=0
var point:=Vector2.ZERO
func _initialize() -> void: run.call_deferred()
func check(ok:bool,why:String) -> bool:
	if ok: return true
	printerr("CRAFT STACKS FAIL: "+why)
	quit(1)
	return false
func move(pos:Vector2,mask:int=0) -> void:
	var e:=InputEventMouseMotion.new()
	e.position=pos
	e.global_position=pos
	e.relative=pos-point
	e.button_mask=mask
	point=pos
	Input.parse_input_event(e)
	await process_frame
func button(index:MouseButton,down:bool,shift:bool=false) -> void:
	var e:=InputEventMouseButton.new()
	e.position=point
	e.global_position=point
	e.button_index=index
	e.pressed=down
	e.button_mask=(MOUSE_BUTTON_MASK_LEFT if index==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	e.shift_pressed=shift
	Input.parse_input_event(e)
	await process_frame
func click(pos:Vector2,index:MouseButton=MOUSE_BUTTON_LEFT,shift:bool=false) -> void:
	await move(pos)
	await button(index,true,shift)
	await button(index,false,shift)
func inventory_pos(kind:int) -> Vector2:
	for child:Control in game.inventory_items.get_children():
		if int(child.get_child(0).get("inventory_id"))==kind:
			game.inventory_items.get_parent().ensure_control_visible(child)
			await process_frame
			await process_frame
			return child.get_global_rect().get_center()
	return Vector2(-9999,-9999)
func slot_pos(i:int) -> Vector2: return game.craft_grid.get_child(i).get_global_rect().get_center()
func result_pos() -> Vector2: return game.craft_result_button.get_global_rect().get_center()
func set_stock(kind:int,amount:int) -> void: game.change_stock(kind,amount-game.stock(kind))
func grid(bench:bool) -> void:
	game.set_inventory(true,bench)
	await process_frame
	await process_frame
func drag_inventory(kind:int,dest:Vector2) -> bool:
	var from:=await inventory_pos(kind)
	await move(from)
	await button(MOUSE_BUTTON_LEFT,true)
	await move(from+Vector2(18,0),MOUSE_BUTTON_MASK_LEFT)
	var data:Variant=root.gui_get_drag_data()
	var ok:bool=data is Dictionary and int(data.get("inventory_item",0))==kind
	await move(dest,MOUSE_BUTTON_MASK_LEFT)
	await button(MOUSE_BUTTON_LEFT,false)
	return ok
func peer(hosting:bool) -> Node:
	world_count+=1
	var world:Node=load("res://lab.tscn").instantiate()
	world.name="CraftStackWorld"+str(world_count)
	root.add_child(world)
	world.set_physics_process(false)
	world.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),world.get_path())
	var lan:=LAN.new()
	lan.name="LAN"
	world.add_child(lan)
	world.lan=lan
	if not lan.start(world,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","CraftStack"): return null
	return lan
func close_peer(lan:Node) -> void:
	lan.set_process(false)
	if is_instance_valid(lan.discovery): lan.discovery.stop_advertising()
	lan.multiplayer.multiplayer_peer.close()
	lan.game.queue_free()
	await process_frame
func wait_ready(lan:Node) -> bool:
	for i in range(100):
		if lan.ready_for_play: return true
		await create_timer(.1).timeout
	return false
func run() -> void:
	root.size=Vector2i(1280,720)
	prefix="user://craft_stacks_ci_"+STORE.token()
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await grid(true)
	set_stock(10,60)
	game.refresh_inventory()
	await click(await inventory_pos(10))
	if not check(game.craft_cursor_count==60 and game.stock(10)==60 and game.craft_cursor_icon.visible,"left click carries actual full stack without spending"): return
	await move(slot_pos(0))
	await button(MOUSE_BUTTON_RIGHT,true)
	await move(slot_pos(0)+Vector2(10,0),MOUSE_BUTTON_MASK_RIGHT)
	if not check(game.craft_amounts[0]==60 and game.craft_cursor_count==0,"right-held first slot all 60"): return
	await move(slot_pos(1),MOUSE_BUTTON_MASK_RIGHT)
	if not check(game.craft_amounts.slice(0,2)==[30,30],"two slots 30+30"): return
	await move(slot_pos(2),MOUSE_BUTTON_MASK_RIGHT)
	if not check(game.craft_amounts.slice(0,3)==[20,20,20],"three slots 20+20+20"): return
	await move(slot_pos(0),MOUSE_BUTTON_MASK_RIGHT)
	if not check(game.craft_amounts.slice(0,3)==[20,20,20],"revisit does not redistribute or duplicate"): return
	await button(MOUSE_BUTTON_RIGHT,false)
	if not check(game.stock(10)==60 and game.craft_amounts.slice(0,3)==[20,20,20],"right release commits virtual split"): return
	# A held right stroke may also begin over the source after picking full.
	await grid(true)
	var source_pos:=await inventory_pos(10)
	await click(source_pos)
	await button(MOUSE_BUTTON_RIGHT,true)
	for i in range(3): await move(slot_pos(i),MOUSE_BUTTON_MASK_RIGHT)
	await button(MOUSE_BUTTON_RIGHT,false)
	if not check(game.craft_amounts.slice(0,3)==[20,20,20] and game.stock(10)==60,"source-start brush preserves all 60 carried"): return
	# Right pickup half of an existing slot, then simple right deposits one.
	await click(slot_pos(1),MOUSE_BUTTON_RIGHT)
	if not check(game.craft_cursor_count==10 and game.craft_amounts[1]==10,"right picks rounded half of slot"): return
	await click(slot_pos(1),MOUSE_BUTTON_RIGHT)
	if not check(game.craft_cursor_count==9 and game.craft_amounts[1]==11,"plain right click deposits one"): return
	await click(await inventory_pos(10))
	if not check(game.craft_cursor_count==0 and game.stock(10)==60,"left back to source releases reservation only"): return
	# Existing stacks and deterministic remainder are preserved even at cap.
	await grid(true)
	set_stock(10,130)
	game.refresh_inventory()
	game._craft_drop(Vector2.ZERO,{"inventory_item":10,"inventory_amount":63},0)
	if not check(game.craft_amounts[0]==63,"preexisting stack fixture"): return
	await click(await inventory_pos(10))
	if not check(game.craft_cursor_count==64,"inventory picks up to 64 from aggregate stock"): return
	await move(slot_pos(0))
	await button(MOUSE_BUTTON_RIGHT,true)
	await move(slot_pos(1),MOUSE_BUTTON_MASK_RIGHT)
	await move(slot_pos(2),MOUSE_BUTTON_MASK_RIGHT)
	await button(MOUSE_BUTTON_RIGHT,false)
	if not check(game.craft_amounts.slice(0,3)==[64,32,31] and game.stock(10)==130,"capacity redistribution preserves previous 63, remainder deterministic"): return
	# Native left inventory drag adds whole stack and normal result removes one recipe;
	# Shift takes exact maximum from the remaining cell.
	await grid(false)
	set_stock(5,130)
	set_stock(10,0)
	game.refresh_inventory()
	if not check(await drag_inventory(5,slot_pos(0)),"native drag payload"): return
	if not check(game.craft_amounts[0]==64 and game.stock(5)==130,"left drag reserves full 64"): return
	await click(result_pos())
	if not check(game.stock(5)==129 and game.stock(10)==4 and game.craft_amounts[0]==63,"single result spends one recipe and keeps stack"): return
	await click(result_pos(),MOUSE_BUTTON_LEFT,true)
	if not check(game.stock(5)==66 and game.stock(10)==256 and game.craft_cells[0]==0,"Shift result exact 63 remaining batches"): return
	# Multi-ingredient tool output durability and per-cell minimum.
	await grid(true)
	set_stock(10,40)
	set_stock(11,20)
	set_stock(17,0)
	game.refresh_inventory()
	for i:int in [0,1,2]: game._craft_drop(Vector2.ZERO,{"inventory_item":10,"inventory_amount":6},i)
	for i:int in [4,7]: game._craft_drop(Vector2.ZERO,{"inventory_item":11,"inventory_amount":4},i)
	if not check(game.craft_grid_result()==Vector2i(17,1),"tool preview with stacks"): return
	await click(result_pos(),MOUSE_BUTTON_LEFT,true)
	if not check(game.stock(17)==4 and game.stock(10)==28 and game.stock(11)==12 and game.equipment_items(17)==[30,30,30,30],"batch tool exact spend and durability"): return
	# Ordinary inventory Shift-right uses an empty hotbar slot, never overwrites
	# full slots; native left drag still targets a specific slot.
	await grid(false)
	game.slot_items.fill(0);game.slot_amounts.fill(0)
	for k:int in [1,3,5,6,8]: set_stock(k,1)
	set_stock(2,0)
	for i:int in [0,2,3,4,5]:game.assign_slot(i+1,[1,2,3,5,6,8][i])
	set_stock(10,12)
	set_stock(11,12)
	game.refresh_inventory()
	await click(await inventory_pos(10),MOUSE_BUTTON_RIGHT,true)
	if not check(game.slot_items[1]==10 and game.selected==2 and game.stock(10)==12 and game.craft_cursor_count==0,"Shift-right first empty hotbar slot, no item spent"): return
	var slots:Array=game.slot_items.duplicate()
	await click(await inventory_pos(11),MOUSE_BUTTON_RIGHT,true)
	if not check(game.slot_items==slots and game.craft_cursor_count==0,"Shift-right does not replace stocked hotbar"): return
	var hotbar_pos:Vector2=game.hotbar.get_global_rect().position+Vector2((game.hotbar.size.x-78.0*6.0)/2.0+39.0+4.0*78.0,96.0)
	if not check(await drag_inventory(11,hotbar_pos) and game.slot_items[4]==11 and game.stock(11)==12,"drag to explicit hotbar slot remains"): return
	set_stock(62,7)
	game.refresh_inventory()
	await click(await inventory_pos(62),MOUSE_BUTTON_RIGHT)
	if not check(game.craft_cursor_count==4 and game.craft_cursor_kind==62 and game.stock(62)==7,"right on ordinary noningredient takes ceil half"): return
	await click(slot_pos(0))
	if not check(game.craft_cells[0]==0 and game.craft_cursor_count==4,"noningredient cannot enter crafting cells"): return
	await click(hotbar_pos)
	if not check(game.slot_items[4]==62 and game.craft_cursor_count==0 and game.stock(62)==7,"held ordinary item maps to hotbar without spending"): return
	game.set_inventory(false)
	game.queue_free()
	await process_frame
	# Actual ENet peers + guest UI; direct invalid batch RPCs must not spend stock.
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"real LAN handshake"): return
	game=guest.game
	var id:int=guest.multiplayer.get_unique_id()
	var identity:String=host.participants[id]
	host._stock_add(id,5,130)
	host._send_stock(id)
	await create_timer(.25).timeout
	await grid(false)
	if not check(await drag_inventory(5,slot_pos(0)) and game.craft_amounts[0]==64,"remote full stack reserved"): return
	await click(result_pos(),MOUSE_BUTTON_LEFT,true)
	await create_timer(.3).timeout
	if not check(game.stock(5)==66 and game.stock(10)==256 and int(host.inventories[id][5])==66 and int(host.inventories[id][10])==256 and game.craft_cells[0]==0,"remote Shift batch authoritative exact"): return
	var prior:Dictionary=host.inventories[id].duplicate(true)
	guest.request_craft([5,0,0,0],65)
	await create_timer(.25).timeout
	if not check(host.inventories[id]==prior and game.stock(5)==66,"out-of-range batch denied"): return
	guest.request_craft([10,10,10,10,0,10,10,10,10],64)
	await create_timer(.25).timeout
	if not check(host.inventories[id]==prior,"batch with insufficient ingredients denied atomically"): return
	# Full tool batch is host bounded and tracks every new durability.
	host._stock_add(id,10,20)
	host._stock_add(id,11,20)
	host._send_stock(id)
	await create_timer(.2).timeout
	guest.request_craft([10,10,10,0,11,0,0,11,0],3)
	await create_timer(.3).timeout
	var tools:Dictionary=STORE.tools_from_rows(host.profiles[identity]["tools"])
	if not check(game.stock(17)==3 and tools.get(17,[])==[30,30,30] and int(host.inventories[id][10])==267 and int(host.inventories[id][11])==14,"remote multi-tool batch and durability exact"): return
	if not check(host.save_now(),"batch inventory save"): return
	await close_peer(guest)
	await close_peer(host)
	print("CRAFT STACKS OK: cursor full/half, 60/30/20 equal brush, cap/remainder, native drag, single/Shift recipe, tool durability, hotbar, real LAN authority, invalid batch/save")
	quit(0)
