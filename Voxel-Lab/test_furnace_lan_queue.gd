extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const QUEUE=preload("res://furnace_queue.gd")
class FakeWorld:
	extends Node3D
	var player:=Node3D.new()
	var changes: Dictionary={}
	var chunks: Dictionary={}
	var inventory: Dictionary={}
	var tools: Dictionary={}
	var crop_growth: Dictionary={}
	var crop_kinds: Dictionary={}
	var torch_cells: Dictionary={}
	var hit_text: String=""
	var health:=100
	const DAY_SECONDS:=1200.0
	var sleep_dawn_committed:=false
	var day_clock:=0.0
	var slots: Array=[0,0,0,0,0,0]
	var slot_amounts:Array=[0,0,0,0,0,0]
	var selected:=1
	var craft_ok:=false
	func _ready() -> void: add_child(player)
	func sector_at(_cell: Vector3i) -> Vector2i: return Vector2i.ZERO
	func ensure_dynamic_tree(_sector: Vector2i) -> void: pass
	func recompute_water(_dirty: Dictionary,_instant: bool) -> void: pass
	func build_sector(_sector: Vector2i) -> void: pass
	func rebuild_around(_cell: Vector3i) -> void: pass
	func solid_at(cell: Vector3i) -> int: return int(changes.get(cell,2 if cell.y<0 else 0))
	func block_at(cell: Vector3i) -> int: return solid_at(cell)
	func change_stock(kind: int,delta: int) -> void: inventory[kind]=int(inventory.get(kind,0))+delta
	func item_name(_kind: int) -> String: return "Terra"
	func hud_update() -> void: pass
	func apply_damage(amount: int,_reason: String) -> void: health-=amount
	func apply_daylight() -> void: pass
	func safe_spawn() -> Vector3: return Vector3(.5,1,.5)
	func crop_water_near(_cell: Vector3i) -> bool: return false
	func lan_render_crops() -> void: pass
	func lan_update_torch_cell(cell: Vector3i, kind: int) -> void:
		if kind==32: torch_cells[cell]=true
		else: torch_cells.erase(cell)
	func lan_capture_profile() -> Dictionary:
		var p:=player.position
		return {"pose":[p.x,p.y,p.z,player.rotation.y,0.0],"health":health,"slots":slots.duplicate(),"hotbar_amounts":slot_amounts.duplicate(),"selected":selected,"inventory":STORE.inventory_rows(inventory)}
	func lan_restore_profile(record: Dictionary) -> void:
		var p: Array=record["pose"]
		player.position=Vector3(p[0],p[1],p[2])
		player.rotation.y=float(p[3])
		health=int(record["health"])
		slots=record["slots"].duplicate()
		selected=int(record["selected"])
		lan_apply_inventory(record["inventory"],record["slots"],record.get("hotbar_amounts",[]))
		lan_apply_tools(record.get("tools",[]))
	func lan_apply_inventory(rows:Array,layout_slots:Array=[],layout_amounts:Array=[]) -> void:
		inventory=STORE.inventory_from_rows(rows)
		var layout:=STORE.hotbar_reconcile(inventory,layout_slots if not layout_slots.is_empty() else slots,layout_amounts if not layout_amounts.is_empty() else slot_amounts)
		slots=layout["slots"]
		slot_amounts=layout["amounts"]
	func lan_craft_batch_result(ok:bool,_kind:int,_amount:int,_batches:int,rows:Array,layout_slots:Array=[],layout_amounts:Array=[],_debits:Array=[]) -> void:
		lan_apply_inventory(rows,layout_slots,layout_amounts)
		craft_ok=ok
	func lan_apply_tools(rows: Array) -> void: tools=STORE.tools_from_rows(rows)
	func lan_craft_result(ok: bool,_kind: int,_amount: int) -> void: craft_ok=ok
	func lan_set_health(hp: int) -> void: health=hp
	var furnace_states: Dictionary={}
	var acknowledgements: Dictionary={}
	func lan_apply_furnace_state(cell:Vector3i,state:Dictionary) -> void:
		if state.is_empty(): furnace_states.erase(cell)
		else: furnace_states[cell]=state
	func lan_furnace_transfer_result(_cell: Vector3i,serial: int,ok: bool) -> void:
		acknowledgements[serial]=ok

var test_prefix: String
var hosts_created:=0
var guests_created:=0

func _initialize() -> void: run.call_deferred()
func check(ok: bool,reason: String) -> bool:
	if ok: return true
	printerr("FURNACE ENET FAIL: "+reason)
	quit(1)
	return false

func create_peer(hosting: bool,identity: String) -> Node:
	var world:=FakeWorld.new()
	world.name=("Host"+str(hosts_created)) if hosting else ("Guest"+str(guests_created))
	if hosting: hosts_created+=1
	else: guests_created+=1
	root.add_child(world)
	world.player.position=Vector3(.5,1,.5)
	set_multiplayer(SceneMultiplayer.new(),world.get_path())
	var manager:=LAN.new()
	manager.name="LAN"
	world.add_child(manager)
	if not manager.start(world,hosting,"127.0.0.1",false,test_prefix+"_host.json",test_prefix+"_"+identity+".json",identity): return null
	return manager

func close_peer(manager: Node) -> void:
	manager.set_process(false)
	if is_instance_valid(manager.discovery): manager.discovery.stop_advertising()
	manager.multiplayer.multiplayer_peer.close()
	manager.game.queue_free()
	await process_frame

func wait_ready(manager: Node) -> bool:
	for _i in range(100):
		if manager.ready_for_play: return true
		await create_timer(.1).timeout
	return false

func run() -> void:
	test_prefix="user://furnace_queue_ci_"+STORE.token()
	var host:=create_peer(true,"host")
	if not check(host!=null,"host bind"): return
	var first:=create_peer(false,"one")
	var second:=create_peer(false,"two")
	if not check(first!=null and second!=null,"guest start"): return
	var first_ready:=await wait_ready(first)
	var second_ready:=await wait_ready(second)
	if not check(first_ready and second_ready,"real ENet peers ready"): return
	var first_id:int=first.multiplayer.get_unique_id()
	var second_id:int=second.multiplayer.get_unique_id()
	if not check(host._stock_add(first_id,31,1) and host._stock_add(first_id,41,70) and host._stock_add(first_id,40,8),"fixture inventory"): return
	host._send_stock(first_id)
	await create_timer(.15).timeout
	var furnace:=Vector3i(2,0,1)
	first.request_block(true,furnace,31)
	await create_timer(.25).timeout
	if not check(host.game.changes.get(furnace)==31,"actual placement"): return
	first.request_furnace_transfer(furnace,QUEUE.RAW,true,41,64,1)
	await create_timer(.25).timeout
	if not check(first.game.acknowledgements.get(1,false) and int(first.game.inventory.get(41,0))==6 and int(host.shared_furnaces[furnace]["raw_count"])==64 and int(second.game.furnace_states[furnace]["raw_count"])==64,"remote escrow and replicated input"): return
	first.request_furnace_transfer(furnace,QUEUE.FUEL,true,40,64,2)
	await create_timer(.25).timeout
	if not check(first.game.acknowledgements.get(2,false) and int(first.game.inventory.get(40,0))==0 and int(host.shared_furnaces[furnace]["raw_count"])==63 and int(second.game.furnace_states[furnace]["fuel_count"])==7 and QUEUE.fuel_uses(second.game.furnace_states[furnace])==7 and float(second.game.furnace_states[furnace]["remaining"])>0.0,"remote auto-start and exact consumption"): return
	first.request_furnace_transfer(furnace,QUEUE.FUEL,true,40,1,2)
	await create_timer(.25).timeout
	if not check(int(first.game.inventory.get(40,0))==0,"replayed serial didn't spend again"): return
	# Fast forward authority clock (still one job per five seconds).
	host._advance_shared_furnaces(5.0)
	await create_timer(.2).timeout
	if not check(int(first.game.furnace_states[furnace]["output_count"])==1 and float(first.game.furnace_states[furnace]["remaining"])>0.0,"remote completion and next burn replicate"): return
	first.request_furnace_transfer(furnace,QUEUE.RESULT,false,0,64,3)
	second.request_furnace_transfer(furnace,QUEUE.RESULT,false,0,64,1)
	await create_timer(.25).timeout
	var got_first:=int(first.game.inventory.get(43,0))
	var got_second:=int(second.game.inventory.get(43,0))
	if not check(got_first+got_second==1 and int(host.shared_furnaces[furnace]["output_count"])==0 and float(host.shared_furnaces[furnace]["remaining"])>0.0,"concurrent pickup conserves one during burn"): return
	first.begin_leave()
	await create_timer(.25).timeout
	if not check(first.leave_finished and first.leave_ok,"guest persisted before leaving"): return
	await close_peer(first)
	await create_timer(.25).timeout
	first=create_peer(false,"one")
	var rejoined:=await wait_ready(first)
	if not check(rejoined and int(first.game.inventory.get(43,0))==got_first and int(first.game.inventory.get(41,0))==6 and int(first.game.furnace_states[furnace]["raw_count"])==62,"same guest reclaims inventory and shared queue"): return
	# Stop the host tick before save/closing so the CPU clock cannot change it.
	host.set_process(false)
	var saved_state:Dictionary=host.shared_furnaces[furnace].duplicate(true)
	if not check(host.save_now(),"persist extended furnace save"): return
	var recovery:=STORE.load_recovery(test_prefix+"_host.json")
	if not check(bool(recovery.get("ok",false)),"queue save recovered"): return
	var loaded:=QUEUE.from_wire(recovery["data"]["furnaces"][0].slice(3))
	if not check(not loaded.is_empty() and absf(float(loaded["remaining"])-float(saved_state["remaining"]))<.0001 and QUEUE.wire(loaded).slice(1)==QUEUE.wire(saved_state).slice(1),"actual save contains all paid/pending stacks"): return
	await close_peer(first)
	await close_peer(second)
	await close_peer(host)
	await create_timer(.3).timeout
	host=create_peer(true,"host")
	if not check(host!=null,"host restart bind"): return
	first=create_peer(false,"one")
	second=create_peer(false,"two")
	first_ready=await wait_ready(first)
	second_ready=await wait_ready(second)
	if not check(first_ready and second_ready and int(first.game.furnace_states[furnace]["raw_count"])==62 and int(second.game.furnace_states[furnace]["fuel_count"])==7 and QUEUE.fuel_uses(second.game.furnace_states[furnace])==6,"host restart restored queued ingredients for all"): return
	host._advance_shared_furnaces(330.0)
	await create_timer(.25).timeout
	if not check(int(first.game.furnace_states[furnace]["output_count"])==63 and float(second.game.furnace_states[furnace]["remaining"])==0.0,"resume queued jobs after host restart"): return
	second.request_furnace_transfer(furnace,QUEUE.RESULT,false,0,64,1)
	first.request_furnace_transfer(furnace,QUEUE.RESULT,false,0,64,1)
	await create_timer(.35).timeout
	var total:=int(first.game.inventory.get(43,0))+int(second.game.inventory.get(43,0))
	if not check(total==64 and not host.shared_furnaces.has(furnace) and not first.game.furnace_states.has(furnace) and not second.game.furnace_states.has(furnace),"all 64 outputs collected, no duplicates after restart"): return
	if not check(int(first.game.inventory.get(41,0))==6 and int(first.game.inventory.get(40,0))==0,"no repeated deduction on restart"): return
	# With one fresh mineral coal, a single job leaves seven paid uses.
	first_id=first.multiplayer.get_unique_id()
	if not check(host._stock_add(first_id,40,1),"one additional mineral coal fixture"): return
	host._send_stock(first_id)
	await create_timer(.15).timeout
	first.request_furnace_transfer(furnace,QUEUE.RAW,true,41,1,2)
	await create_timer(.2).timeout
	first.request_furnace_transfer(furnace,QUEUE.FUEL,true,40,1,3)
	await create_timer(.2).timeout
	host._advance_shared_furnaces(5.1)
	await create_timer(.2).timeout
	first.request_furnace_transfer(furnace,QUEUE.RESULT,false,0,64,4)
	second.request_furnace_transfer(furnace,QUEUE.RESULT,false,0,64,2)
	await create_timer(.25).timeout
	if not check(int(first.game.inventory.get(43,0))+int(second.game.inventory.get(43,0))==65 and QUEUE.fuel_uses(host.shared_furnaces[furnace])==7 and not QUEUE.has_contents(host.shared_furnaces[furnace]) and QUEUE.fuel_uses(second.game.furnace_states[furnace])==7,"real peers see idle heat after exactly one additional output"): return
	if not check(host.save_now(),"actual idle heat save"): return
	var idle_save:=STORE.load_recovery(test_prefix+"_host.json")["data"] as Dictionary
	if not check(QUEUE.fuel_uses(QUEUE.from_wire(idle_save["furnaces"][0].slice(3)))==7,"actual save preserves all seven unused units"): return
	var v2:=idle_save.duplicate(true)
	v2["furnaces"][0]=[furnace.x,furnace.y,furnace.z,2.0,43,41,2,40,1,0]
	if not check(STORE.valid_world(v2) and QUEUE.fuel_uses(QUEUE.from_wire(v2["furnaces"][0].slice(3)))==0,"old v2 row accepted without free credit"): return
	first.request_block(false,furnace,31)
	await create_timer(.3).timeout
	if not check(host.game.block_at(furnace)==0 and not host.shared_furnaces.has(furnace) and not first.game.furnace_states.has(furnace) and not second.game.furnace_states.has(furnace) and int(first.game.inventory.get(40,0))==0,"break idle furnace clears heat on all peers and no coal refunded"): return
	await close_peer(first)
	await close_peer(second)
	await close_peer(host)
	print("FURNACE ENET QUEUE OK: remote escrow, ack replay, synchronized jobs, concurrent pickup, guest/host restart, exact 64")
	quit(0)
