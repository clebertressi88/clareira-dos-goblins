extends SceneTree

const QUEUE=preload("res://furnace_queue.gd")
const LAN=preload("res://lan_session.gd")
var errors:=0
var game: Node3D
var mouse_pos:=Vector2.ZERO

func _initialize() -> void: _run.call_deferred()

func check(value: bool,why: String) -> void:
	if not value:
		errors+=1
		printerr("FURNACE QUEUE FAIL: "+why)

func move(pos: Vector2,held: bool=false) -> void:
	var e:=InputEventMouseMotion.new()
	e.position=pos
	e.global_position=pos
	e.relative=pos-mouse_pos
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	mouse_pos=pos
	Input.parse_input_event(e)
	await process_frame

func mouse_button(index: MouseButton,down: bool,shift: bool=false) -> void:
	var e:=InputEventMouseButton.new()
	e.position=mouse_pos
	e.global_position=mouse_pos
	e.button_index=index
	e.pressed=down
	e.shift_pressed=shift
	e.button_mask=(MOUSE_BUTTON_MASK_LEFT if index==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	Input.parse_input_event(e)
	await process_frame

func click(control: Control,right: bool=false,shift: bool=false) -> void:
	await move(control.get_global_rect().get_center())
	var index:=MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	await mouse_button(index,true,shift)
	await mouse_button(index,false,shift)

func drag(source: Control,target: Control) -> void:
	var from:=source.get_global_rect().get_center()
	await move(from)
	await mouse_button(MOUSE_BUTTON_LEFT,true)
	await move(from+Vector2(18,0),true)
	var payload: Variant=root.gui_get_drag_data()
	check(payload is Dictionary and payload.has("furnace_item"),"actual furnace ingredient drag payload")
	await move(target.get_global_rect().get_center(),true)
	await mouse_button(MOUSE_BUTTON_LEFT,false)

func stock(kind: int) -> int: return int(game.call("stock",kind))
func set_stock(kind: int,amount: int) -> void: game.call("change_stock",kind,amount-stock(kind))
func state_at(cell: Vector3i) -> Dictionary: return game.get("furnace_states").get(cell,{})

func pure_checks() -> void:
	var state:=QUEUE.blank()
	check(QUEUE.deposit(state,QUEUE.RAW,41,100)==64,"raw cap 64")
	var before:=state.duplicate(true)
	check(QUEUE.deposit(state,QUEUE.RAW,5,1)==0 and state==before,"reject mixed inputs")
	check(QUEUE.deposit(state,QUEUE.FUEL,40,64)==64 and int(state.raw_count)==63 and int(state.fuel_count)==63 and state.remaining==5.0,"begins and pays for one")
	QUEUE.advance(state,4.9)
	check(int(state.output_count)==0 and state.remaining>0.0,"not instantaneous")
	QUEUE.advance(state,.2)
	check(int(state.output_count)==1 and int(state.raw_count)==62 and int(state.fuel_count)==63 and QUEUE.fuel_uses(state)==6 and state.remaining>0.0,"one completion and next job paid once")
	QUEUE.advance(state,321.0)
	check(int(state.output_count)==64 and int(state.raw_count)==0 and int(state.fuel_count)==56 and QUEUE.fuel_uses(state)==0 and state.remaining==0.0,"64 sequential outputs consume exactly 8 mineral coal")
	check(QUEUE.withdraw(state,QUEUE.FUEL,64)==Vector2i(40,56),"unburnt mineral coal refundable")
	check(QUEUE.deposit(state,QUEUE.RAW,41,4)==4 and QUEUE.deposit(state,QUEUE.FUEL,10,4)==4 and state.remaining==0.0,"full output pauses even with supplied ingredients")
	check(QUEUE.withdraw(state,QUEUE.RESULT,1)==Vector2i(43,1) and state.remaining==5.0 and int(state.output_count)==63 and int(state.raw_count)==3 and int(state.fuel_count)==3,"withdraw frees capacity and resumes")
	QUEUE.advance(state,100.0)
	check(int(state.output_count)==64 and state.remaining==0.0 and int(state.raw_count)==3 and int(state.fuel_count)==3,"one more job only while capacity permits")
	check(QUEUE.withdraw(state,QUEUE.RAW,64)==Vector2i(41,3),"withdraw unprocessed escrow")
	check(QUEUE.withdraw(state,QUEUE.FUEL,64)==Vector2i(10,3),"other fuel remains one item per use")
	check(QUEUE.withdraw(state,QUEUE.RESULT,64)==Vector2i(43,64) and QUEUE.empty(state),"all stack retrieval exact")
	var one:=QUEUE.blank()
	check(QUEUE.deposit(one,QUEUE.RAW,41,1)==1 and QUEUE.deposit(one,QUEUE.FUEL,40,1)==1 and QUEUE.fuel_uses(one)==7,"one coal pays eight jobs total")
	QUEUE.advance(one,5.0)
	check(QUEUE.withdraw(one,QUEUE.RESULT,1)==Vector2i(43,1) and not QUEUE.empty(one) and not QUEUE.has_contents(one),"unused heat remains after output removed, contains no items")
	QUEUE.advance(one,999.0)
	check(QUEUE.fuel_uses(one)==7 and QUEUE.withdraw(one,QUEUE.FUEL,64)==Vector2i.ZERO,"idle heat does not burn away or return coal")
	one=QUEUE.from_wire(QUEUE.wire(one))
	check(QUEUE.fuel_uses(one)==7,"idle paid heat persists")
	QUEUE.deposit(one,QUEUE.RAW,41,8)
	QUEUE.advance(one,999.0)
	check(int(one.output_count)==7 and int(one.raw_count)==1 and int(one.fuel_count)==0 and QUEUE.fuel_uses(one)==0 and one.remaining==0.0,"one coal never makes ninth output")
	var old:=QUEUE.from_wire([2.0,43,41,2,40,1,0])
	check(QUEUE.fuel_uses(old)==0 and old.queue_version==3 and int(old.raw_count)==2 and int(old.fuel_count)==1,"legacy v2 active job and stock migrated without free fuel")
	QUEUE.advance(old,2.0)
	check(int(old.output_count)==1 and int(old.fuel_count)==0 and QUEUE.fuel_uses(old)==7,"only subsequent real coal grants paid credit")
	var malformed:=QUEUE.wire(old)
	malformed[7]=8
	check(QUEUE.from_wire(malformed).is_empty(),"reject oversized credit")
	malformed=QUEUE.wire(old)
	malformed[7]=1.5
	check(QUEUE.from_wire(malformed).is_empty(),"reject fractional credit")
	var legacy:=QUEUE.from_wire([0.0,43])
	check(int(legacy.output_count)==1 and legacy.remaining==0.0,"migrate completed single job")
	legacy=QUEUE.from_save({"remaining":2.0,"output":36})
	check(legacy.remaining==2.0 and int(legacy.output_count)==0,"migrate paid active job")
	QUEUE.advance(legacy,2.0)
	check(int(legacy.output_count)==1 and legacy.remaining==0.0,"legacy job completes once")
	var wire:=QUEUE.wire(legacy)
	check(QUEUE.from_wire(wire)==legacy,"wire roundtrip")
	wire[6]=65
	check(QUEUE.from_wire(wire).is_empty(),"reject malformed stack")
	wire=QUEUE.wire(legacy)
	wire[0]=6.0
	check(QUEUE.from_wire(wire).is_empty(),"reject malformed timer")
	print("FURNACE ENGINE OK: sequential 64, caps, escrow, migration, malformed rejection")

func _run() -> void:
	pure_checks()
	root.size=Vector2i(1280,720)
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_physics_process(false)
	var player: CharacterBody3D=game.get("player")
	var cell:=Vector3i(floori(player.position.x)+2,ceili(player.position.y)+1,floori(player.position.z))
	game.get("changes")[cell]=31
	game.get("structure_orientation")[cell]=1
	game.call("rebuild_around",cell)
	set_stock(41,64)
	set_stock(40,8)
	set_stock(43,0)
	game.call("open_storage",cell,31)
	await process_frame
	await process_frame
	var source: Dictionary=game.get("furnace_available_buttons")
	var raw_slot: Button=game.get("furnace_input_slot")
	var fuel_slot: Button=game.get("furnace_fuel_slot")
	var output_slot: Button=game.get("furnace_output_slot")
	var raw_pos:=raw_slot.get_global_rect().get_center()
	var fuel_pos:=fuel_slot.get_global_rect().get_center()
	var result_pos:=output_slot.get_global_rect().get_center()
	check(raw_pos.y<result_pos.y and result_pos.y<fuel_pos.y and result_pos.x>raw_pos.x and absf(raw_pos.x-fuel_pos.x)<1.0,"triangular layout")
	check(game._half_stack(63)==32 and game._half_stack(1)==1 and game._half_stack(200)==32,"odd halves round up within 64")
	await click(source[41],true)
	check(stock(41)==32 and int(state_at(cell).raw_count)==32,"right source moves half")
	await click(raw_slot,true)
	check(stock(41)==48 and int(state_at(cell).raw_count)==16,"right slot returns half")
	await drag(source[41],raw_slot)
	check(stock(41)==0 and int(state_at(cell).get("raw_count",0))==64 and state_at(cell).remaining==0.0,"drag escrows raw without fuel")
	await click(source[40],true)
	check(stock(40)==4 and int(state_at(cell).fuel_count)==3 and state_at(cell).remaining==5.0 and int(state_at(cell).raw_count)==63,"right-click adds half fuel, auto begins and pays once")
	await click(source[40],true,true)
	check(stock(40)==0 and int(state_at(cell).fuel_count)==7,"Shift-right loads remaining full fuel stack")
	game.call("advance_furnaces",.36)
	var fire: Dictionary=game.get("furnace_fire_nodes")
	check(fire.has(cell) and fire[cell].get_node("GlowingFront").mesh is QuadMesh and fire[cell].get_node("WarmGlow").visible,"visible oriented fire and warm light")
	if fire.has(cell):
		check(absf(fire[cell].rotation.y-PI*.5)<.001 and fire[cell].get_node("GlowingFront").material_override.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"glow follows actual front")
	game.call("advance_furnaces",4.0)
	check(int(state_at(cell).output_count)==0 and output_slot.disabled,"premature take blocked")
	game.call("advance_furnaces",.8)
	check(int(state_at(cell).output_count)==1 and state_at(cell).remaining>0.0 and not output_slot.disabled,"first item ready while next processes")
	await click(output_slot)
	check(stock(43)==1 and int(state_at(cell).output_count)==0 and state_at(cell).remaining>0.0,"collect one without cancelling next job")
	game.call("set_inventory",false)
	var persisted: Dictionary=state_at(cell).duplicate(true)
	check(game.call("save_lab"),"solo queue save")
	var recovery: Dictionary=preload("res://solo_store.gd").recover(game.call("active_save_path"),false)
	var found:=false
	for row in recovery.get("data",{}).get("furnace_states",[]):
		if Vector3i(int(row[0]),int(row[1]),int(row[2]))==cell: found=QUEUE.from_save(row[3])==persisted
	check(found,"persistent escrow and paid running job roundtrip")
	game.call("advance_furnaces",330.0)
	game.call("advance_furnace_fire",.35)
	check(int(state_at(cell).output_count)==63 and not game.get("furnace_fire_nodes").has(cell),"offline menu close keeps queue, fire goes out on completion")
	game.call("open_storage",cell,31)
	await process_frame
	await process_frame
	await click(output_slot,true,true)
	check(stock(43)==64 and state_at(cell).is_empty(),"Shift-right withdraws all output, 64 conserved across menu reopen")
	game.call("set_inventory",false)

	# An idle paid remainder is persisted but never refunded as an item.
	set_stock(41,1)
	set_stock(40,1)
	check(game.call("furnace_start",cell,41,40),"start one mineral coal")
	game.call("advance_furnaces",5.0)
	check(game.call("furnace_take",cell) and QUEUE.fuel_uses(state_at(cell))==7 and stock(40)==0,"one item collected leaves paid heat only")
	check(game.call("save_lab"),"persist idle paid heat")
	recovery=preload("res://solo_store.gd").recover(game.call("active_save_path"),false)
	found=false
	for row in recovery.get("data",{}).get("furnace_states",[]):
		if Vector3i(int(row[0]),int(row[1]),int(row[2]))==cell: found=QUEUE.fuel_uses(QUEUE.from_save(row[3]))==7
	check(found,"idle paid heat survives actual solo save")
	check(game.call("dig_block",cell)==31 and state_at(cell).is_empty() and stock(40)==0,"break empty furnace discards paid heat without coal refund")
	game.get("changes")[cell]=31
	game.get("structure_orientation")[cell]=1
	game.call("rebuild_around",cell)

	# LAN local host path uses exact authority transfer, sync and ack, no socket.
	var host:=LAN.new()
	host.game=game
	host.hosting=true
	host.ready_for_play=true
	host.participants[1]="test"
	host.profiles["test"]={"inventory":[]}
	host.inventories[1]={41:70,40:8}
	host.positions[1]=player.position
	game.set("lan",host)
	game.set("lan_mode",true)
	game.call("lan_apply_inventory",LAN.STORE.inventory_rows(host.inventories[1]))
	game.call("open_storage",cell,31)
	await process_frame
	await process_frame
	await click(source[41])
	check(int(host.inventories[1].get(41,0))==6 and int(host.shared_furnaces[cell].raw_count)==64,"LAN authority escrows 64")
	await create_timer(.12).timeout
	await click(source[40])
	check(int(host.inventories[1].get(40,0))==0 and int(host.shared_furnaces[cell].fuel_count)==7 and int(host.shared_furnaces[cell].raw_count)==63,"LAN auto-start from two stack transfers")
	var last_serial:=int(host.furnace_request_seen[1]["serial"])
	var before: Dictionary=host.inventories[1].duplicate(true)
	await create_timer(.12).timeout
	host.call("_apply_furnace_transfer",1,cell,QUEUE.FUEL,true,40,1,last_serial)
	check(host.inventories[1]==before,"duplicate serial never spends twice")
	host.call("_advance_shared_furnaces",5.1)
	check(int(state_at(cell).output_count)==1 and state_at(cell).remaining>0.0,"authoritative completion with active next job")
	await create_timer(.12).timeout
	await click(output_slot)
	check(int(host.inventories[1].get(43,0))==1 and int(state_at(cell).output_count)==0,"shared output collection once")
	host.call("_advance_shared_furnaces",330.0)
	await create_timer(.12).timeout
	await click(output_slot)
	check(int(host.inventories[1].get(43,0))==64 and not host.shared_furnaces.has(cell) and state_at(cell).is_empty(),"shared 64 complete and collected")
	game.set("lan_mode",false)
	game.set("lan",null)
	host.free()
	game.call("set_inventory",false)
	if errors==0: print("FURNACE QUEUE UI OK: visual drag/click, triangle, timers, glow, solo save, LAN host serial/conservation")
	quit(0 if errors==0 else 1)
