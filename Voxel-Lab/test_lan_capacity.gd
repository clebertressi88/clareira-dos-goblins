extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const DISCOVERY=preload("res://lan_discovery.gd")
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


var worlds: Array=[]
var guests: Array=[]
var test_prefix: String=""
var host: FakeWorld
var host_lan: Node
var listener: Node

func _initialize() -> void: run.call_deferred()
func check(good: bool,reason: String) -> bool:
	if good: return true
	printerr("LAN CAPACITY FAIL: "+reason)
	quit(1)
	return false

func create_guest(index: int,nickname: String="",suffix: String="") -> Node:
	var game:=FakeWorld.new()
	game.name="Guest%d%s" % [index,suffix]
	root.add_child(game)
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var manager:=LAN.new()
	manager.name="LAN"
	game.add_child(manager)
	if not manager.start(game,false,"127.0.0.1",false,test_prefix+"_host.json",test_prefix+"_guest%d.json" % index,nickname):
		return null
	worlds.append(game)
	return manager

# Test fixture walks to the actual grounded loot, then returns to its prior
# position so the rest of the original construction/PvP assertions stay valid.
func collect_near(guest: Node,cell: Vector3i) -> void:
	var prior: Vector3=guest.game.player.position
	guest.game.player.position=Vector3(cell)+Vector3(.5,.2,.5)
	await create_timer(1.0).timeout
	guest.game.player.position=prior
	await create_timer(.25).timeout

func run() -> void:
	test_prefix="user://lan_capacity_ci_"+STORE.token()
	host=FakeWorld.new()
	host.name="TestHost"
	root.add_child(host)
	host.player.position=Vector3(.5,1,.5)
	host.changes[Vector3i(3,0,2)]=3 # Torch fixture now requires its floor support.
	set_multiplayer(SceneMultiplayer.new(),host.get_path())
	host_lan=LAN.new()
	host_lan.name="LAN"
	host.add_child(host_lan)
	if not check(host_lan.start(host,true,"127.0.0.1",false,test_prefix+"_host.json",test_prefix+"_unused.json"),"host bind"): return
	listener=DISCOVERY.new()
	root.add_child(listener)
	if not check(listener.start_listening(),"UDP listener bind"): return
	if not check(host_lan.discovery.start_advertising("127.0.0.1",false,"127.0.0.1"),"UDP loopback advertising"): return
	host_lan._refresh_capacity()
	for i in range(40):
		await create_timer(.1).timeout
		if listener.list_hosts().size()==1: break
	if not check(listener.list_hosts().size()==1 and int(listener.list_hosts()[0]["players"])==1,"initial available host advertised"): return
	var first:=create_guest(0,"Zico")
	if not check(first!=null,"Zico guest start"): return
	guests.append(first)
	for i in range(50):
		await create_timer(.1).timeout
		if first.ready_for_play and listener.list_hosts().size()==1 and int(listener.list_hosts()[0]["players"])==2: break
	if not check(first.ready_for_play and listener.list_hosts().size()==1 and int(listener.list_hosts()[0]["players"])==2,"advertise seats with two players"): return
	for i in range(1,7):
		var manager:=create_guest(i,"Jogador"+str(i+2))
		if not check(manager!=null,"guest start "+str(i)): return
		guests.append(manager)
	for tick in range(100):
		await create_timer(.1).timeout
		var ready_count:=0
		for guest in guests:
			if guest.ready_for_play and guest.avatars.size()==7: ready_count+=1
		if ready_count==7 and host_lan.participants.size()==8 and host_lan.avatars.size()==7: break
	if not check(host_lan.participants.size()==8 and host_lan.avatars.size()==7,"eight actual ENet participants"): return
	var slots: Dictionary={}
	var labels: Dictionary={}
	var colors: Dictionary={}
	for id in host_lan.participant_slots:
		slots[host_lan.participant_slots[id]]=true
	for avatar in host_lan.avatars.values():
		labels[avatar.get_meta("lan_label")]=true
		var mesh: MeshInstance3D=avatar.get_child(1)
		var slot_color: Color=LAN.SLOT_COLORS[int(avatar.get_meta("lan_slot"))-1]
		var surface_arrays: Array=mesh.mesh.surface_get_arrays(0)
		var mesh_colors: PackedColorArray=surface_arrays[Mesh.ARRAY_COLOR]
		var bounds: AABB=mesh.mesh.get_aabb()
		if not check(mesh.mesh is ArrayMesh and mesh.mesh.get_surface_count()==1 and mesh.material_override.vertex_color_use_as_albedo and slot_color in mesh_colors and mesh_colors.size()>300 and bounds.size.y>1.6 and bounds.size.x>.6 and avatar.get_child(0).shape is CapsuleShape3D,"humanoid mesh, slot color, original collider"): return
		colors[slot_color]=true
	if not check(slots.size()==8 and labels.size()==7 and colors.size()==7,"unique slots, avatar labels and colors"): return
	var zico_id: int=first.multiplayer.get_unique_id()
	var zico_slot: int=host_lan.participant_slots[zico_id]
	if not check(host_lan.participant_names[zico_id]=="Zico" and str(host_lan.avatars[zico_id].get_meta("lan_label")).begins_with("Zico"),"named identity Zico"): return
	for guest in guests:
		if not check(guest.ready_for_play and guest.avatars.size()==7,"all guests see seven remote avatars"): return
	if not check(not host_lan.discovery.advert_ready,"full host stops advertising"): return
	for i in range(70):
		await create_timer(.1).timeout
		if listener.list_hosts().is_empty(): break
	if not check(listener.list_hosts().is_empty(),"full host expires from discovery"): return
	var ninth:=create_guest(7,"Excedente")
	if not check(ninth!=null,"ninth attempted network connection"): return
	await create_timer(2.0).timeout
	if not check(not ninth.ready_for_play and host_lan.participants.size()==8 and host_lan.multiplayer.get_peers().size()==7,"ninth not admitted and ENet limit seven"): return
	ninth.set_process(false)
	ninth.multiplayer.multiplayer_peer.close()
	ninth.game.queue_free()
	var mine:=Vector3i(2,-1,0)
	first.request_block(false,mine,2)
	guests[1].request_block(false,mine,2)
	await create_timer(.4).timeout
	var total:=0
	for guest in guests:
		var inv: Dictionary=guest.game.inventory
		total+=int(inv.get(2,0))
	if not check(total==0 and host.changes.get(mine)==0 and host_lan.ground_item_total==1,"two requests same block create one uncollected material"): return
	var prior_first: Vector3=first.game.player.position
	var prior_second: Vector3=guests[1].game.player.position
	first.game.player.position=Vector3(mine)+Vector3(.5,.2,.5)
	guests[1].game.player.position=first.game.player.position
	await create_timer(1.0).timeout
	first.game.player.position=prior_first
	guests[1].game.player.position=prior_second
	await create_timer(.25).timeout
	total=0
	for guest in guests: total+=int(guest.game.inventory.get(2,0))
	if not check(total==1 and host_lan.ground_item_total==0 and not host.inventory.has(2),"concurrent walk pickup grants one item only"): return
	for guest in guests:
		if not check(guest.game.changes.get(mine)==0,"edit synchronized to all eight peers"): return
	# Shared construction: resource use is validated by the host for all peers.
	if not check(host_lan._stock_add(zico_id,10,5) and host_lan._stock_add(zico_id,11,4) and host_lan._stock_add(zico_id,36,1) and host_lan._stock_add(zico_id,40,1),"fixture resources"): return
	host_lan._send_stock(zico_id)
	await create_timer(.15).timeout
	first.request_craft([10,11,10,10,11,10,0,0,0])
	await create_timer(.25).timeout
	if not check(int(first.game.inventory.get(26,0))==3,"fence craft host accepted"): return
	var old_torch_inventory: Dictionary=host_lan.inventories[zico_id].duplicate(true)
	first.request_craft([10,11,0,0])
	await create_timer(.25).timeout
	if not check(host_lan.inventories[zico_id]==old_torch_inventory and int(first.game.inventory.get(32,0))==0,"plank torch recipe rejected without stock change"): return
	first.request_craft([36,11,0,0])
	await create_timer(.25).timeout
	if not check(int(first.game.inventory.get(32,0))==4 and not first.game.inventory.has(36),"charcoal torch craft host accepted"): return
	first.request_craft([40,11,0,0])
	await create_timer(.25).timeout
	if not check(int(first.game.inventory.get(32,0))==8 and not first.game.inventory.has(40),"mineral coal torch craft host accepted"): return
	var fence:=Vector3i(2,1,2)
	var torch:=Vector3i(3,1,2)
	first.request_block(true,fence,26)
	await create_timer(.25).timeout
	first.request_block(true,torch,32)
	await create_timer(.25).timeout
	if not check(first.game.inventory.get(26)==2 and first.game.inventory.get(32)==7,"construction deducts exact stock"): return
	for guest in guests:
		if not check(guest.game.changes.get(fence)==26 and guest.game.changes.get(torch)==32 and guest.game.torch_cells.has(torch),"fence and torch synchronized to all"): return
	if not check(host.torch_cells.has(torch),"shared torch host registered"): return
	first.request_block(false,torch,32)
	await create_timer(.25).timeout
	await collect_near(first,torch)
	if not check(first.game.inventory.get(32)==8 and not host.torch_cells.has(torch),"torch removes and returns exactly one"): return
	for guest in guests:
		if not check(not guest.game.torch_cells.has(torch) and guest.game.changes.get(torch)==0,"shared extinguish synchronized"): return
	first.request_block(true,torch,32)
	await create_timer(.25).timeout
	# Door and gate use real reliable RPCs and one authoritative stock delta.
	if not check(host_lan._stock_add(zico_id,10,8) and host_lan._stock_add(zico_id,11,4),"door/gate fixture materials"): return
	host_lan._send_stock(zico_id)
	await create_timer(.15).timeout
	first.request_craft([10,10,0,10,10,0,10,10,0])
	await create_timer(.25).timeout
	first.request_craft([11,10,11,11,10,11,0,0,0])
	await create_timer(.25).timeout
	if not check(first.game.inventory.get(24)==1 and first.game.inventory.get(27)==1,"door and gate crafted by host"): return
	var door:=Vector3i(3,0,0)
	var top:=door+Vector3i.UP
	var gate:=Vector3i(2,0,1)
	first.game.player.rotation.y=PI*.5
	await create_timer(.25).timeout
	first.request_block(true,door,24)
	await create_timer(.25).timeout
	first.request_block(true,gate,27)
	await create_timer(.25).timeout
	if not check(not first.game.inventory.has(24) and not first.game.inventory.has(27),"each structure consumed once"): return
	var turn:=int(host_lan.orientations.get(door,-1))
	if not check(turn>=0 and turn!=0 and host_lan.orientations.get(top)==turn,"paired door orientation"): return
	for guest in guests:
		if not check(guest.game.changes.get(door)==24 and guest.game.changes.get(top)==33 and guest.game.changes.get(gate)==27 and guest.orientations.get(top)==turn,"door/gate and orientation replicate"): return
	guests[1].request_toggle(top)
	await create_timer(.25).timeout
	guests[1].request_toggle(gate)
	await create_timer(.25).timeout
	for guest in guests:
		if not check(guest.game.changes.get(door)==25 and guest.game.changes.get(top)==34 and guest.game.changes.get(gate)==28,"guest opens both structures for all"): return
	# Closing must not trap another player.
	var intruder: Node=guests[2]
	var prior_pos:Vector3=intruder.game.player.position
	intruder.game.player.position=Vector3(door)+Vector3(.5,0,.5)
	await create_timer(.25).timeout
	first.request_toggle(door)
	await create_timer(.25).timeout
	if not check(host.changes.get(door)==25,"cannot close door on another player"): return
	intruder.game.player.position=prior_pos
	await create_timer(.25).timeout
	first.request_toggle(door)
	await create_timer(.25).timeout
	if not check(host.changes.get(door)==24 and host.changes.get(top)==33,"safe closing works"): return
	first.request_block(false,top,33)
	guests[1].request_block(false,door,24)
	await create_timer(.4).timeout
	await collect_near(first,door)
	var returned:=0
	for guest in guests: returned+=int(guest.game.inventory.get(24,0))
	if not check(returned==1 and host.changes.get(top)==0 and host.changes.get(door)==0,"breaking either half returns one item only"): return
	if not check(host_lan._stock_add(zico_id,24,1),"fixture replacement"): return
	host_lan._send_stock(zico_id)
	await create_timer(.15).timeout
	first.request_block(true,door,24)
	await create_timer(.25).timeout
	# Shared chest transfers, bounded capacity and simultaneous withdrawal.
	if not check(host_lan._stock_add(zico_id,10,8) and host_lan._stock_add(zico_id,5,70),"shared chest fixture resources"): return
	host_lan._send_stock(zico_id)
	await create_timer(.15).timeout
	first.request_craft([10,10,10,10,0,10,10,10,10])
	await create_timer(.25).timeout
	if not check(first.game.inventory.get(30)==1,"shared chest crafted by host"): return
	var chest:=Vector3i(1,0,3)
	first.request_block(true,chest,30)
	await create_timer(.25).timeout
	if not check(host.changes.get(chest)==30 and int(first.game.inventory.get(30,0))==0,"shared chest placed once"): return
	first.request_chest_transfer(chest,5,true,64)
	await create_timer(.25).timeout
	first.request_chest_transfer(chest,5,true,6)
	await create_timer(.25).timeout
	if not check(int(first.game.inventory.get(5,0))==0 and host_lan.shared_chests[chest][5]==70 and STORE.chest_occupied_slots(host_lan.shared_chests[chest])==2,"chest two physical stacks"): return
	var saved_ground:int=host_lan.ground_item_total
	host_lan.ground_item_total=STORE.MAX_GROUND_ITEMS
	first.request_block(false,chest,30)
	await create_timer(.25).timeout
	if not check(host.changes.get(chest)==30 and host_lan.shared_chests[chest][5]==70,"cannot spill nonempty chest when ground is full"): return
	host_lan.ground_item_total=saved_ground
	guests[1].request_chest_transfer(chest,5,false,64)
	guests[2].request_chest_transfer(chest,5,false,64)
	await create_timer(.4).timeout
	var withdrawn:=int(guests[1].game.inventory.get(5,0))+int(guests[2].game.inventory.get(5,0))
	if not check(withdrawn==70 and not host_lan.shared_chests.has(chest),"concurrent withdrawals conserve exact inventory"): return
	if not check(host_lan._stock_add(zico_id,5,6),"shared chest refill fixture"): return
	host_lan._send_stock(zico_id)
	first.request_chest_transfer(chest,5,true,6)
	await create_timer(.25).timeout
	for guest in guests:
		if not check(guest.shared_chests[chest][5]==6,"all clients see shared chest balance"): return
	# Natural ore ids are accepted by host excavation and smelted by a shared timer.
	var ore:=Vector3i(4,-1,1)
	var coal:=Vector3i(4,-1,2)
	host.changes[ore]=41
	host.changes[coal]=40
	# Give a two-use test pickaxe that is exhausted before the subsequent crafting test.
	host_lan.inventories[zico_id][17]=1
	host_lan.profiles[host_lan.participants[zico_id]]["inventory"]=STORE.inventory_rows(host_lan.inventories[zico_id])
	host_lan.profiles[host_lan.participants[zico_id]]["tools"]=[[17,[2]]]
	host_lan._send_stock(zico_id)
	host_lan._send_tools(zico_id)
	await create_timer(.15).timeout
	first.request_mining_begin(ore,17)
	await create_timer(.92).timeout
	first.request_mining_finish(ore,17)
	await create_timer(.25).timeout
	await collect_near(first,ore)
	first.request_mining_begin(coal,17)
	await create_timer(.92).timeout
	first.request_mining_finish(coal,17)
	await create_timer(.25).timeout
	await collect_near(first,coal)
	if not check(first.game.inventory.get(41)==1 and first.game.inventory.get(40)==1,"ore mining exact inventory"): return
	if not check(host_lan._stock_add(zico_id,3,8),"furnace fixture stone"): return
	host_lan._send_stock(zico_id)
	await create_timer(.15).timeout
	first.request_craft([3,3,3,3,0,3,3,3,3])
	await create_timer(.25).timeout
	if not check(first.game.inventory.get(31)==1,"furnace crafted"): return
	var furnace:=Vector3i(2,0,3)
	first.request_block(true,furnace,31)
	await create_timer(.25).timeout
	if not check(host.changes.get(furnace)==31 and int(first.game.inventory.get(31,0))==0,"furnace placed once"): return
	first.request_furnace(furnace,true,41,40)
	await create_timer(.25).timeout
	if not check(int(first.game.inventory.get(41,0))==0 and int(first.game.inventory.get(40,0))==0 and host_lan.shared_furnaces[furnace]["output"]==43,"host consumes ore and fuel once"): return
	guests[1].request_furnace(furnace,false)
	await create_timer(.25).timeout
	if not check(not guests[1].game.inventory.has(43) and host_lan.shared_furnaces.has(furnace),"premature pickup denied"): return
	first.request_block(false,furnace,31)
	await create_timer(.25).timeout
	if not check(host.changes.get(furnace)==31,"busy furnace not breakable"): return
	await create_timer(5.0).timeout
	for guest in guests:
		if not check(float(guest.shared_furnaces[furnace]["remaining"])==0.0,"furnace completion synchronized"): return
	guests[1].request_furnace(furnace,false)
	guests[2].request_furnace(furnace,false)
	await create_timer(.4).timeout
	var ingots:=int(guests[1].game.inventory.get(43,0))+int(guests[2].game.inventory.get(43,0))
	if not check(ingots==1 and host_lan.shared_furnaces.has(furnace) and int(host_lan.shared_furnaces[furnace].fuel_uses)==7,"concurrent collection conserves one ingot"): return
	# Glass progression: crushed stone to sand, a real shared furnace and placed transparent block.
	if not check(host_lan._stock_add(zico_id,3,1) and host_lan._stock_add(zico_id,10,1),"glass fixture"): return
	host_lan._send_stock(zico_id)
	await create_timer(.15).timeout
	first.request_craft([3,0,0,0])
	await create_timer(.25).timeout
	if not check(first.game.inventory.get(46)==2,"stone to sand recipe"): return
	first.request_furnace(furnace,true,46,10)
	await create_timer(.25).timeout
	if not check(host_lan.shared_furnaces[furnace]["output"]==47 and first.game.inventory.get(46)==1,"sand smelting consumes one"): return
	await create_timer(5.3).timeout
	first.request_furnace(furnace,false)
	await create_timer(.25).timeout
	if not check(first.game.inventory.get(47)==1,"glass collected exactly once"): return
	var glass:=Vector3i(4,0,3)
	first.request_block(true,glass,47)
	await create_timer(.25).timeout
	for guest in guests:
		if not check(guest.game.changes.get(glass)==47,"glass placement synchronized"): return
	if not check(host_lan._stock_add(zico_id,5,1) and host_lan._stock_add(zico_id,10,1),"charcoal fixture"): return
	host_lan._send_stock(zico_id)
	await create_timer(.15).timeout
	first.request_furnace(furnace,true,5,10)
	await create_timer(.25).timeout
	if not check(host_lan._stock_add(zico_id,10,6),"building fixtures"): return
	host_lan._send_stock(zico_id)
	await create_timer(.15).timeout
	first.request_craft([10,10,10,0,0,0,0,0,0])
	await create_timer(.25).timeout
	first.request_craft([10,0,0,0,10,0,0,0,10])
	await create_timer(.25).timeout
	if not check(first.game.inventory.get(48)==6 and first.game.inventory.get(49)==3,"slab and roof recipe results"): return
	var slab:=Vector3i(-2,0,2)
	var roof:=Vector3i(-2,0,3)
	first.request_block(true,slab,48)
	await create_timer(.25).timeout
	first.request_block(true,roof,49)
	await create_timer(.25).timeout
	first.request_toggle(roof)
	await create_timer(.25).timeout
	for guest in guests:
		if not check(guest.game.changes.get(slab)==48 and guest.game.changes.get(roof)==49 and guest.orientations.get(roof)==host_lan.orientations.get(roof),"slab and roof, including orientation, synced"): return
	first.request_block(false,roof,49)
	await create_timer(.25).timeout
	await collect_near(first,roof)
	if not check(first.game.inventory.get(49)==3 and not host_lan.orientations.has(roof),"roof break returns correct item"): return
	first.request_block(true,roof,49)
	await create_timer(.25).timeout
	if not check(host_lan._stock_add(zico_id,10,6) and host_lan._stock_add(zico_id,11,1),"sign crafting fixtures"): return
	host_lan._send_stock(zico_id)
	await create_timer(.25).timeout
	first.request_craft([10,10,10,10,10,10,0,11,0])
	await create_timer(.25).timeout
	if not check(first.game.inventory.get(57)==3,"sign crafted"): return
	var sign_cell:=Vector3i(-3,0,2)
	first.request_block(true,sign_cell,57)
	await create_timer(.25).timeout
	first.request_sign(sign_cell,"Casa do Davi\n")
	await create_timer(.25).timeout
	for guest in guests:
		if not check(guest.game.changes.get(sign_cell)==57 and guest.shared_signs.get(sign_cell)=="Casa do Davi","sign edit synced"): return
	first.request_block(false,sign_cell,57)
	await create_timer(.25).timeout
	await collect_near(first,sign_cell)
	if not check(first.game.inventory.get(57)==3 and not host_lan.shared_signs.has(sign_cell),"break clears sign text, returns stock"): return
	first.request_block(true,sign_cell,57)
	await create_timer(.25).timeout
	first.request_sign(sign_cell,"Base do Davi")
	await create_timer(.25).timeout
	# Make Zico own a known additional stock item before graceful departure.
	first.request_block(false,Vector3i(3,-1,0),2)
	await create_timer(.3).timeout
	await collect_near(first,Vector3i(3,-1,0))
	var first_key: int=first.multiplayer.get_unique_id()
	host_lan._stock_add(first_key,10,3)
	host_lan._stock_add(first_key,11,2)
	host_lan._send_stock(first_key)
	await create_timer(.15).timeout
	first.request_craft([10,10,10,0,11,0,0,11,0])
	await create_timer(.25).timeout
	if not check(first.game.tools.get(17)==[30],"tool craft with eight players"): return
	var tool_cell:=Vector3i(1,-1,1)
	first.request_mining_begin(tool_cell,17)
	await create_timer(.65).timeout
	first.request_mining_finish(tool_cell,17)
	await create_timer(.25).timeout
	if not check(first.game.tools.get(17)==[29] and host.changes.get(tool_cell)==0,"valid tool use with eight players"): return
	for observer in guests:
		if observer==first: continue
		if not check(not observer.game.tools.has(17) and observer.game.changes.get(tool_cell)==0,"tool inventory private and terrain shared"): return
	var stock_before:=int(first.game.inventory.get(2,0))
	if not check(stock_before>=1,"Zico inventory for reconnect"): return
	first.begin_leave()
	for i in range(30):
		await create_timer(.1).timeout
		if first.leave_finished: break
	if not check(first.leave_finished and first.leave_ok,"host saved named player before exit"): return
	var identity: String=first.device_identity
	first.set_process(false)
	first.multiplayer.multiplayer_peer.close()
	first.game.queue_free()
	for i in range(80):
		await create_timer(.1).timeout
		if host_lan.participants.size()==7 and listener.list_hosts().size()==1 and int(listener.list_hosts()[0]["players"])==7: break
	if not check(host_lan.participants.size()==7 and listener.list_hosts().size()==1 and int(listener.list_hosts()[0]["players"])==7,"slot released and advertisement restored"): return
	var restored:=create_guest(0,"","R")
	if not check(restored!=null,"reconnecting profile start"): return
	for i in range(80):
		await create_timer(.1).timeout
		if restored.ready_for_play and restored.avatars.size()==7 and host_lan.participants.size()==8: break
	var restored_id: int=restored.multiplayer.get_unique_id()
	if not check(restored.ready_for_play and restored.device_identity==identity and int(restored.game.inventory.get(2,0))==stock_before and host_lan.participant_names.get(restored_id)=="Zico" and int(host_lan.participant_slots.get(restored_id))==zico_slot,"stable identity, stock, nickname and preferred color/slot after reconnect"): return
	if not check(restored.game.tools.get(17)==[29] and int(restored.game.inventory.get(17,0))==1,"reconnect preserves tool wear"): return
	if not check(host_lan.save_now(),"save eight-player map"): return
	if not check(restored.game.changes.get(fence)==26 and restored.game.torch_cells.has(torch),"reconnect receives construction and light"): return
	if not check(restored.game.changes.get(door)==24 and restored.game.changes.get(top)==33 and restored.game.changes.get(gate)==28 and restored.orientations.get(top)==host_lan.orientations.get(top),"reconnect receives both structures and orientation"): return
	if not check(restored.shared_chests[chest][5]==6,"reconnecting client receives shared chest"): return
	if not check(restored.shared_furnaces[furnace]["output"]==36,"reconnecting client receives active/ready furnace"): return
	if not check(restored.game.changes.get(glass)==47,"glass persists to rejoining player"): return
	if not check(restored.game.changes.get(slab)==48 and restored.game.changes.get(roof)==49 and restored.orientations.get(roof)==host_lan.orientations.get(roof),"reconnect sees roof orientation and slab"): return
	if not check(restored.shared_signs.get(sign_cell)=="Base do Davi","sign persists to rejoining player"): return
	var data: Dictionary=STORE.load_recovery(test_prefix+"_host.json").get("data",{})
	if not check(STORE.valid_world(data) and data["profiles"].size()==8 and data["profiles"][identity]["display_name"]=="Zico","saved all eight profiles"): return
	for guest in guests:
		if is_instance_valid(guest): guest.multiplayer.multiplayer_peer.close()
	restored.multiplayer.multiplayer_peer.close()
	host_lan.multiplayer.multiplayer_peer.close()
	listener.stop_listening()
	host_lan.discovery.stop_advertising()
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(test_prefix.trim_prefix("user://")): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://"+name))
	var malformed:Dictionary=data.duplicate(true)
	malformed["orientations"]=[]
	if not check(not STORE.valid_world(malformed),"save rejects unpaired or unoriented structure"): return
	var bad_chest:Dictionary=data.duplicate(true)
	bad_chest["chests"][0][3][0][1]=STORE.CHEST_SAVE_MAX_SLOTS*STORE.CHEST_STACK+1
	if not check(not STORE.valid_world(bad_chest),"save rejects invalid chest balances"): return
	var bad_furnace:Dictionary=data.duplicate(true)
	bad_furnace["furnaces"][0][3]=6.0
	if not check(not STORE.valid_world(bad_furnace),"save rejects invalid furnace timer"): return
	var bad_sign:Dictionary=data.duplicate(true)
	bad_sign["signs"][0][3]="X".repeat(41)
	if not check(not STORE.valid_world(bad_sign),"reject oversized sign in save"): return
	print("LAN TOOLS CAPACITY OK: private tool inventory, timed mining, wear and reconnect")
	print("LAN SIGN OK: crafting, text sync, removal, reconnect, validation")
	print("LAN ROOF SLAB OK: crafting, stock, oriented placement, break and reconnect")
	print("LAN GLASS OK: sand crafting, shared furnace, glass stock, placement and reconnect")
	print("LAN FURNACE ORE OK: ore, recipes, fuel, timer, busy protection, one ingot, reconnect and save validation")
	print("LAN CHEST OK: recipe, shared storage, stack bound, protection, race conserved, reconnect and validation")
	print("LAN DOOR GATE OK: recipes, paired edits, opening, occupancy, no duplicate, persistent orientations")
	print("LAN CONSTRUCTION OK: recipes, stock, fence and torch synchronize, recover after reconnect")
	print("LAN CAPACITY OK: eight real ENet players; ninth excluded; distinct labels/colors; Zico reconnect; authority and discovery capacity/expiry")
	quit(0)
