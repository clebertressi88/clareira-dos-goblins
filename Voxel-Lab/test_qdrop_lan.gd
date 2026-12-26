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
	test_prefix="user://qdrop_ci_"+STORE.token()
	var host: Node=new_world("Host",true,test_prefix+"_a.json")
	var a: Node=new_world("A",false,test_prefix+"_a.json")
	var b: Node=new_world("B",false,test_prefix+"_b.json")
	if not check(host!=null and a!=null and b!=null,"start"): return
	if not check(await wait_for(func(): return host.participants.size()==3 and a.ready_for_play and b.ready_for_play,8.0),"ENet ready"): return
	var id: int=a.multiplayer.get_unique_id()
	var bid: int=b.multiplayer.get_unique_id()
	a.game.player.position=Vector3(10.5,1,10.5)
	b.game.player.position=Vector3(20.5,1,20.5)
	host.game.player.position=Vector3(25.5,1,25.5)
	host.inventories[id][17]=3
	host.inventories[id][63]=1
	host.inventories[id][2]=3
	host.profiles[host.participants[id]]["inventory"]=STORE.inventory_rows(host.inventories[id])
	host.profiles[host.participants[id]]["tools"]=[[17,[7,7,11]],[63,[13]]]
	host._send_stock(id)
	host._send_tools(id)
	await create_timer(.5).timeout
	for kind in [17,17,17,63,2,2,2,2]:
		a.request_drop(kind)
		await create_timer(.15).timeout
	if not check(host.ground_item_total==7 and a.game.inventory.get(17,0)==0 and a.game.inventory.get(63,0)==0 and a.game.inventory.get(2,0)==0,"Q single debit and empty rejection"): return
	# Move owner away before two-second delay elapses.
	a.game.player.position=Vector3(30.5,1,30.5)
	await create_timer(.65).timeout
	var amounts: Dictionary={}
	for drop in host.ground_drops.values():
		var key:=Vector2i(drop.kind,drop.get("uses",0))
		amounts[key]=int(amounts.get(key,0))+int(drop.amount)
		if int(drop.kind) in STORE.TOOL_IDS and not check(int(drop.amount)==1,"durable drop remains a single item even at equal wear"):return
	if not check(amounts=={Vector2i(17,7):2,Vector2i(17,11):1,Vector2i(63,13):1,Vector2i(2,0):3} and host.ground_drops.size()==5,"exact material grouping, individual tools and wear"): return
	if not check(host.save_now() and STORE.valid_world(STORE.read_valid(test_prefix+"_world.json",false)),"persist durable rows"): return
	var rows: Array=host._ground_save_rows()
	host._restore_ground_drops(rows)
	if not check(host.ground_item_total==7 and host.ground_drops.size()==5,"restore individual durable ground stock"): return
	# Old worlds saved equal-wear tools in one ground pile. Reconstruct
	# precisely that legacy representation; collection must make separate
	# physical cells without losing either tool or its durability.
	var legacy:=rows.duplicate(true)
	var first:=-1;var second:=-1
	for i in range(legacy.size()):
		if int(legacy[i][4])==17 and legacy[i].size()==8 and int(legacy[i][7])==7:
			if first<0:first=i
			else:second=i
	if not check(first>=0 and second>first,"legacy equal wear fixture"):return
	legacy[first][6].append_array(legacy[second][6]);legacy.remove_at(second)
	host._restore_ground_drops(legacy)
	if not check(host.ground_item_total==7 and host.ground_drops.size()==4,"old grouped tools preserved on load"):return
	b.game.player.position=Vector3(10.5,.2,8.75)
	await create_timer(2.4).timeout
	if not check(host.ground_item_total==0 and b.game.inventory.get(17,0)==3 and b.game.inventory.get(63,0)==1 and b.game.inventory.get(2,0)==3,"peer collection no duplicate"): return
	var wear: Array=b.game.tools.get(17,[])
	wear.sort()
	if not check(wear==[7,7,11] and b.game.tools.get(63,[])==[13],"exact wear transferred"): return
	var rec:Dictionary=host.profiles[host.participants[bid]]
	var physical:int=0
	for i in range(rec["slots"].size()):
		if int(rec["slots"][i])==17:
			if not check(int(rec["hotbar_amounts"][i])==1,"legacy pickup splits hotbar cells"):return
			physical+=1
	for row:Array in rec["backpack_slots"]:
		if int(row[0])==17:
			if not check(int(row[1])==1,"legacy pickup splits bag cells"):return
			physical+=1
	if not check(physical==3,"all three pickaxes occupy unique cells"):return
	print("QDROP LAN OK")
	quit()
