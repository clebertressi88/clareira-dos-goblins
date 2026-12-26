extends SceneTree

const LAN = preload("res://lan_session.gd")
const STORE = preload("res://lan_store.gd")

class FakeWorld:
	extends Node3D
	var player:=Node3D.new()
	var changes: Dictionary={}
	var chunks: Dictionary={}
	var inventory: Dictionary={}
	var tools: Dictionary={}
	var crop_growth: Dictionary={}
	var crop_kinds: Dictionary={}
	var hit_text: String=""
	var health:=100
	const DAY_SECONDS:=1200.0
	var sleep_dawn_committed:=false
	var day_clock:=0.0
	var slots: Array=[0,0,0,0,0,0]
	var slot_amounts:Array=[0,0,0,0,0,0]
	var selected:=1
	var craft_ok:=false
	var visual_drops: Dictionary={}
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
	func lan_sync_ground_drops(rows: Array,removed: Array) -> void:
		for id in removed: visual_drops.erase(int(id))
		for row in rows: visual_drops[int(row[0])]=row.duplicate()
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

var test_prefix: String
var worlds: Array=[]
func _initialize() -> void: run.call_deferred()
func check(good: bool,reason: String) -> bool:
	if good: return true
	printerr("LAN GROUND FAIL: "+reason)
	quit(1)
	return false

func new_world(name: String,host: bool,id_path: String) -> Node:
	var g:=FakeWorld.new()
	g.name=name
	root.add_child(g)
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var l:=LAN.new()
	l.name="LAN"
	g.add_child(l)
	worlds.append(g)
	if host and name=="Host":
		g.changes[Vector3i(4,0,0)]=3
		g.changes[Vector3i(4,1,1)]=5
		g.changes[Vector3i(4,0,1)]=5
		g.changes[Vector3i(4,0,2)]=3
		g.changes[Vector3i(4,0,3)]=3
		g.player.position=Vector3(.5,1,.5)
	if not l.start(g,host,"127.0.0.1",false,test_prefix+"_world.json",id_path,name):
		return null
	return l

func wait_for(predicate: Callable,seconds: float) -> bool:
	for i in range(ceili(seconds*10.0)):
		if predicate.call(): return true
		await create_timer(.1).timeout
	return predicate.call()

func run() -> void:
	test_prefix="user://ground_ci_"+STORE.token()
	var host: Node=new_world("Host",true,test_prefix+"_guestA.json")
	var a: Node=new_world("A",false,test_prefix+"_guestA.json")
	var b: Node=new_world("B",false,test_prefix+"_guestB.json")
	if not check(host!=null and a!=null and b!=null,"host and two clients start"): return
	if not check(await wait_for(func(): return host.participants.size()==3 and a.ready_for_play and b.ready_for_play,8.0),"real three-participant ENet"): return
	var a_id: int=a.multiplayer.get_unique_id()
	var b_id: int=b.multiplayer.get_unique_id()
	a.game.player.position=Vector3(2.5,1.0,.5)
	b.game.player.position=Vector3(2.5,1.0,.5)
	for peer: int in [a_id,b_id]:
		# Authority fixture equips one wood pick, preserving real wear protocol.
		host.inventories[peer][17]=1
		host.profiles[host.participants[peer]]["inventory"]=STORE.inventory_rows(host.inventories[peer])
		host.profiles[host.participants[peer]]["tools"]=[[17,[30]]]
		host._send_stock(peer)
		host._send_tools(peer)
	await create_timer(.4).timeout
	var cell:=Vector3i(4,0,0)
	a.request_mining_begin(cell,17)
	b.request_mining_begin(cell,17)
	await create_timer(.92).timeout
	a.request_mining_finish(cell,17)
	b.request_mining_finish(cell,17)
	await create_timer(.2).timeout
	if not check(host.game.changes[cell]==0 and a.game.changes[cell]==0 and b.game.changes[cell]==0 and host.ground_item_total==1 and host.ground_drops.size()==1,"two timed mining attempts spawn one drop and one edit"): return
	if not check(a.game.inventory.get(3,0)==0 and b.game.inventory.get(3,0)==0 and host.game.inventory.get(3,0)==0 and a.game.visual_drops.size()==1 and b.game.visual_drops.size()==1,"no instant mining credit and replicated visible drop"): return
	if not check(int(a.game.tools[17][0])+int(b.game.tools[17][0])==59,"only successful miner spends one durability"): return
	a.request_mining_finish(cell,17)
	b.request_mining_finish(cell,17)
	a.game.player.position=Vector3(4.5,.2,.5)
	b.game.player.position=Vector3(4.5,.2,.5)
	if not check(await wait_for(func(): return host.ground_drops.is_empty(),3.0),"walk near drop collects"): return
	await create_timer(.2).timeout
	if not check(int(a.game.inventory.get(3,0))+int(b.game.inventory.get(3,0))==1 and host.ground_item_total==0 and a.game.visual_drops.is_empty() and b.game.visual_drops.is_empty(),"concurrent pickup and repeated finish conserve one material"): return
	# Two vertically adjacent wood blocks fall to one cell and group without
	# resetting the first item's 300-second lifetime.
	a.game.player.position=Vector3(2.5,1.0,.5)
	b.game.player.position=Vector3(2.5,1.0,.5)
	await create_timer(.3).timeout
	a.request_mining_begin(Vector3i(4,0,1),0)
	await create_timer(LAN.mining_duration(5,0)+.2).timeout
	a.request_mining_finish(Vector3i(4,0,1),0)
	await create_timer(.3).timeout
	a.request_mining_begin(Vector3i(4,1,1),0)
	await create_timer(LAN.mining_duration(5,0)+.2).timeout
	a.request_mining_finish(Vector3i(4,1,1),0)
	if not check(await wait_for(func(): return host.ground_item_total==2 and host.ground_drops.size()==1,2.0),"same-cell fallen wood grouped"): return
	var grouped: Dictionary=host.ground_drops.values()[0]
	var batches: Array=grouped["batches"]
	if not check(int(grouped["amount"])==2 and batches.size()==2 and float(batches[0][1])!=float(batches[1][1]),"group keeps separate expiry clocks"): return
	var min_life:=minf(float(batches[0][1]),float(batches[1][1]))
	host._advance_ground_drops(min_life+.01)
	if not check(host.ground_item_total==1 and host.ground_drops.size()==1,"old item expires without erasing newer one"): return
	host._advance_ground_drops(301.0)
	if not check(host.ground_item_total==0 and host.ground_drops.is_empty(),"remaining item expires after five minutes, no stock"): return
	# A capacity rejection must leave the block and tool integrity untouched.
	host.ground_item_total=STORE.MAX_GROUND_ITEMS
	var full_cell:=Vector3i(4,0,2)
	a.request_mining_begin(full_cell,17)
	await create_timer(.92).timeout
	var wear_before: int=a.game.tools[17][0]
	a.request_mining_finish(full_cell,17)
	await create_timer(.2).timeout
	if not check(host.game.block_at(full_cell)==3 and a.game.tools[17][0]==wear_before,"drop cap refuses break before editing or wear"): return
	# No material needs no capacity, but even an old direct request cannot skip the timer.
	var hand_cell:=Vector3i(4,0,3)
	a.request_block(false,hand_cell,3)
	await create_timer(.2).timeout
	if not check(host.game.block_at(hand_cell)==3,"untimed direct rock request denied"): return
	a.request_mining_begin(hand_cell,0)
	await create_timer(1.8).timeout
	a.request_mining_finish(hand_cell,0)
	await create_timer(.2).timeout
	if not check(host.game.block_at(hand_cell)==3,"old hand speed is rejected"): return
	a.request_mining_begin(hand_cell,0)
	await create_timer(LAN.mining_duration(3,0)+.2).timeout
	a.request_mining_finish(hand_cell,0)
	await create_timer(.2).timeout
	if not check(host.game.block_at(hand_cell)==0 and a.game.block_at(hand_cell)==0 and b.game.block_at(hand_cell)==0 and host.ground_item_total==STORE.MAX_GROUND_ITEMS and host.ground_drops.is_empty() and a.game.tools[17][0]==wear_before,"slow hand finishes rock at full capacity, no loot/wear"): return
	host.ground_item_total=0
	# Persist an uncollected material, then actually close/recreate ENet and
	# reconnect the same guest identity. No old-world inventory is lost.
	a.request_mining_begin(full_cell,17)
	await create_timer(.92).timeout
	a.request_mining_finish(full_cell,17)
	await create_timer(.3).timeout
	if not check(host.ground_item_total==1 and host.save_now(),"save uncollected material"): return
	var saved: Dictionary=STORE.load_recovery(test_prefix+"_world.json")["data"]
	if not check(saved["format"]==STORE.FORMAT and saved["drops"].size()==1,"v2 save includes live drop"): return
	var previous:=saved.duplicate(true)
	previous["format"]=STORE.PREVIOUS_FORMAT
	if not check(STORE.valid_world(previous),"previous .77 v2 save accepted by .78"): return
	var legacy:=saved.duplicate(true)
	legacy["format"]=STORE.LEGACY_FORMAT
	legacy.erase("drops")
	if not check(STORE.valid_world(legacy),"v1 save still accepted"): return
	var invalid:=saved.duplicate(true)
	invalid["drops"].append(invalid["drops"][0])
	if not check(not STORE.valid_world(invalid),"duplicate drop ID rejected by save validation"): return
	for l: Node in [a,b,host]:
		l.set_process(false)
		l.multiplayer.multiplayer_peer.close()
	for g in worlds: g.queue_free()
	worlds.clear()
	await process_frame
	await create_timer(.3).timeout
	host=new_world("RestoredHost",true,test_prefix+"_guestA.json")
	a=new_world("A",false,test_prefix+"_guestA.json")
	if not check(host!=null and a!=null and await wait_for(func(): return host.participants.size()==2 and a.ready_for_play,8.0),"host restart and real guest reconnect"): return
	if not check(host.ground_item_total==1 and a.game.visual_drops.size()==1 and a.game.changes.get(full_cell)==0,"persisted drop replicated in restored world"): return
	var old_stock: int=a.game.inventory.get(3,0)
	a.game.player.position=Vector3(4.5,.2,2.5)
	if not check(await wait_for(func(): return host.ground_drops.is_empty(),3.0),"restored ground material collectable"): return
	await create_timer(.2).timeout
	if not check(int(a.game.inventory.get(3,0))==old_stock+1 and host.save_now() and STORE.load_recovery(test_prefix+"_world.json")["data"]["drops"].is_empty(),"restored drop credits once and removal persists"): return
	print("LAN GROUND OK: authoritative timed race, no instant stock, real pickup race, grouping + independent despawn, capacity/wear, legacy save, restart/snapshot and exact collection")
	quit(0)
