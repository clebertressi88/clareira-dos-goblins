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

func _initialize() -> void: run.call_deferred()

func check(good: bool,reason: String) -> bool:
	if good: return true
	printerr("LAN FAIL: "+reason)
	quit(1)
	return false

# Test fixture walks to the actual grounded loot, then returns to its prior
# position so the rest of the original construction/PvP assertions stay valid.
func collect_near(guest: Node,cell: Vector3i) -> void:
	var prior: Vector3=guest.game.player.position
	guest.game.player.position=Vector3(cell)+Vector3(.5,.2,.5)
	await create_timer(1.0).timeout
	guest.game.player.position=prior
	await create_timer(.25).timeout

func run() -> void:
	var smooth:=LAN.new()
	root.add_child(smooth)
	smooth._update_avatar(99,Vector3.ZERO,3.10,2,"Teste")
	var avatar: StaticBody3D=smooth.avatars[99]
	smooth._update_avatar(99,Vector3(1,0,0),-3.10,2,"Teste")
	if not check(avatar.global_position.is_equal_approx(Vector3.ZERO),"avatar does not snap between nearby poses"): return
	smooth._advance_avatars(.05)
	if not check(avatar.global_position.is_equal_approx(Vector3(.5,0,0)) and absf(absf(avatar.rotation.y)-PI)<.06,"50 ms interpolation and shortest yaw path"): return
	smooth._advance_avatars(.05)
	if not check(avatar.global_position.is_equal_approx(Vector3(1,0,0)),"avatar reaches target"): return
	smooth._update_avatar(99,Vector3(20,0,0),0.0,2,"Teste")
	if not check(avatar.global_position.is_equal_approx(Vector3(20,0,0)),"large teleport snaps instead of crossing terrain"): return
	smooth.queue_free()
	var test_prefix:="user://lan_ci_"+STORE.token()
	var host_save:=test_prefix+"_host.json"
	var guest_save:=test_prefix+"_guest.json"
	if not check(not LAN.private_address("8.8.8.8") and LAN.private_address("192.168.0.8") and LAN.private_address("127.0.0.1"),"private address validation"): return
	var host:=FakeWorld.new()
	host.name="TestHost"
	root.add_child(host)
	host.player.position=Vector3(.5,1,.5)
	host.changes[Vector3i(1,0,0)]=3
	var wood:=Vector3i(2,0,-1)
	host.changes[wood]=5
	var grass:=Vector3i.ZERO
	for x in range(0,5):
		for z in range(-2,3):
			var candidate:=Vector3i(x,0,z)
			if not host.changes.has(candidate) and absi(hash(candidate))%5==0:
				grass=candidate
				break
		if grass!=Vector3i.ZERO: break
	host.changes[grass]=1
	# Dedicated agricultural tests cover the hoe and tuft acquisition. The network
	# transport fixture starts with prepared farmland for its three crop species.
	for soil in [Vector3i(4,-1,1),Vector3i(3,-1,1),Vector3i(3,-1,0)]:host.changes[soil]=75
	var client:=FakeWorld.new()
	client.name="TestClient"
	root.add_child(client)
	set_multiplayer(SceneMultiplayer.new(),host.get_path())
	set_multiplayer(SceneMultiplayer.new(),client.get_path())
	var host_lan:=LAN.new()
	host_lan.name="LAN"
	host.add_child(host_lan)
	var client_lan:=LAN.new()
	client_lan.name="LAN"
	client.add_child(client_lan)
	if not check(host_lan.start(host,true,"127.0.0.1",false,host_save,guest_save),"bind explicit loopback and save"): return
	if not check(client_lan.start(client,false,"127.0.0.1",false,host_save,guest_save),"client connect and device identity"): return
	for i in range(60):
		await create_timer(.1).timeout
		if client_lan.ready_for_play and host_lan.positions.size()==2 and client_lan.avatars.has(1): break
	if not check(client_lan.ready_for_play and host_lan.positions.size()==2 and client_lan.avatars.has(1),"real ENet peers and avatar snapshots"): return
	if not check(client.changes.get(Vector3i(1,0,0))==3,"initial edited world snapshot"): return
	client.player.position=Vector3(2.5,1,.5)
	await create_timer(.25).timeout
	var mine:=Vector3i(1,-1,0)
	client_lan.request_block(false,mine,2)
	await create_timer(.25).timeout
	if not check(host.changes.get(mine)==0 and client.changes.get(mine)==0 and not client.inventory.has(2) and host_lan.ground_item_total==1,"confirmed mining creates uncollected material"): return
	await collect_near(client_lan,mine)
	if not check(client.inventory.get(2)==1 and not host.inventory.has(2),"walking pickup and private stock"): return
	var place:=Vector3i(2,0,2)
	client_lan.request_block(true,place,2)
	await create_timer(.25).timeout
	if not check(host.changes.get(place)==2 and client.changes.get(place)==2 and int(client.inventory.get(2,0))==0,"replicated block placement"): return
	var extra:=Vector3i(3,0,2)
	client_lan.request_block(true,extra,2)
	await create_timer(.25).timeout
	if not check(not host.changes.has(extra) and not client.changes.has(extra),"no stock duplication"): return
	client_lan.request_block(false,wood,5)
	await create_timer(.2).timeout
	if not check(host.changes.get(wood)==5,"untimed trunk break rejected"): return
	client_lan.request_mining_begin(wood,0)
	await create_timer(1.1).timeout
	client_lan.request_mining_finish(wood,0)
	await create_timer(.2).timeout
	if not check(host.changes.get(wood)==5,"old hand trunk speed rejected"): return
	if not check(is_equal_approx(LAN.mining_duration(5,19),.42) and is_equal_approx(LAN.mining_duration(5,20),.24) and is_equal_approx(LAN.mining_duration(5,17),3.0),"axe normal and wrong pick slow"): return
	client_lan.request_mining_begin(wood,0)
	await create_timer(LAN.mining_duration(5,0)+.2).timeout
	client_lan.request_mining_finish(wood,0)
	await create_timer(.25).timeout
	await collect_near(client_lan,wood)
	client_lan.request_craft([5,0,0,0])
	await create_timer(.25).timeout
	if not check(client.craft_ok and int(client.inventory.get(5,0))==0 and int(client.inventory.get(10,0))==4 and not host.inventory.has(10),"authoritative planks recipe"): return
	client_lan.request_craft([10,10,10,10])
	await create_timer(.25).timeout
	if not check(client.craft_ok and int(client.inventory.get(10,0))==0 and int(client.inventory.get(15,0))==1,"authoritative workbench recipe"): return
	client_lan.request_craft([5,0,0,0])
	await create_timer(.25).timeout
	if not check(not client.craft_ok and int(client.inventory.get(10,0))==0,"reject recipe without ingredients"): return
	client_lan.request_block(false,grass,1)
	await create_timer(.25).timeout
	await collect_near(client_lan,grass)
	if not check(int(client.inventory.get(44,0))==0 and int(client.inventory.get(2,0))==1,"grass block yields dirt, no free network seed"): return
	var farmer_id: int=client_lan.multiplayer.get_unique_id()
	if not check(host_lan._stock_add(farmer_id,44,1),"grant starting crop seed on host"):return
	host_lan._send_stock(farmer_id)
	await create_timer(.25).timeout
	var crop:=Vector3i(4,0,1)
	client_lan.request_crop(true,crop)
	await create_timer(.25).timeout
	if not check(host.crop_growth.has(crop) and client.crop_growth.has(crop) and int(client.inventory.get(44,0))==0,"shared planting"): return
	host_lan._advance_crops(40.0)
	await create_timer(.25).timeout
	if not check(float(client.crop_growth.get(crop,0.0))>=40.0,"host-authoritative crop growth"): return
	client_lan.request_crop(false,crop)
	await create_timer(.25).timeout
	if not check(not host.crop_growth.has(crop) and not client.crop_growth.has(crop) and int(client.inventory.get(44,0))==2 and int(client.inventory.get(45,0))==1,"shared harvest and stock"): return
	# Fixture grants initial seeds on the authority, never via client messages.
	if not check(host_lan._stock_add(farmer_id,58,2) and host_lan._stock_add(farmer_id,60,2),"crop seed fixture"): return
	host_lan._send_stock(farmer_id)
	await create_timer(.25).timeout
	var wheat:=Vector3i(3,0,1)
	var potatoes:=Vector3i(3,0,0)
	client_lan.request_crop(true,wheat,58)
	await create_timer(.25).timeout
	client_lan.request_crop(true,potatoes,60)
	await create_timer(.25).timeout
	if not check(host.crop_kinds.get(wheat)==58 and client.crop_kinds.get(wheat)==58 and host.crop_kinds.get(potatoes)==60 and client.crop_kinds.get(potatoes)==60,"two crop species authoritative replication"): return
	host_lan._advance_crops(40.0)
	await create_timer(.25).timeout
	# Send spoofed species in harvest request; authority must ignore it.
	client_lan.request_crop(false,wheat,60)
	await create_timer(.25).timeout
	client_lan.request_crop(false,potatoes,58)
	await create_timer(.25).timeout
	if not check(int(client.inventory.get(58,0)) in [2,3] and int(client.inventory.get(59,0))==1 and int(client.inventory.get(60,0))==3 and int(client.inventory.get(61,0))==1,"new crop yields, no species spoof"): return
	if not check(host_lan._stock_add(farmer_id,59,2),"wheat fixture"): return
	host_lan._send_stock(farmer_id)
	await create_timer(.25).timeout
	client_lan.request_craft([59,59,59,0,0,0,0,0,0])
	await create_timer(.25).timeout
	if not check(client.craft_ok and int(client.inventory.get(62,0))==1 and int(client.inventory.get(59,0))==0,"server bread recipe"): return
	client_lan.request_crop(true,wheat,58)
	await create_timer(.25).timeout
	client_lan.request_crop(true,potatoes,60)
	await create_timer(.25).timeout
	if not check(host.crop_kinds.get(wheat)==58 and host.crop_kinds.get(potatoes)==60,"persisted crops setup"): return
	client_lan.request_attack(1)
	await create_timer(.25).timeout
	if not check(host.health==100,"PvP off by default"): return
	host_lan.pvp=true
	client_lan.pvp=true
	client_lan.request_attack(1)
	await create_timer(.25).timeout
	if not check(host.health==80,"optional client to host PvP"): return
	var client_id: int=client_lan.multiplayer.get_unique_id()
	host_lan.request_attack(client_id)
	await create_timer(.25).timeout
	if not check(client.health==80,"optional host to client PvP"): return
	host_lan.profiles[host_lan.participants[client_id]]["hunger"]=60.0
	client_lan.request_eat()
	await create_timer(.25).timeout
	if not check(client.health==80 and int(client.inventory.get(45,0))==0,"authoritative carrot feeds without instant HP"): return
	var tool_recipes: Array=[
		[[10,10,10,0,11,0,0,11,0],17],
		[[3,3,3,0,11,0,0,11,0],18],
		[[10,10,0,10,11,0,0,11,0],19],
		[[0,3,3,0,11,3,0,11,0],20],
		[[0,10,0,0,11,0,0,11,0],21],
		[[0,0,3,0,0,11,0,0,11],22]
	]
	for recipe in tool_recipes:
		if not check(LAN.craft_preview(recipe[0])==Vector2i(recipe[1],1),"tool recipe matches solo grid"): return
	if not check(LAN.mining_duration(3,18)<LAN.mining_duration(3,17) and LAN.mining_duration(3,17)<LAN.mining_duration(3,0),"tool speeds match solo"): return
	host_lan._stock_add(client_id,10,10)
	host_lan._stock_add(client_id,11,10)
	host_lan._stock_add(client_id,3,10)
	host_lan._send_stock(client_id)
	await create_timer(.1).timeout
	client_lan.request_craft(tool_recipes[0][0])
	await create_timer(.2).timeout
	if not check(client.craft_ok and client.tools.get(17)==[30] and int(client.inventory.get(17,0))==1 and int(client.inventory.get(10,0))==7 and int(client.inventory.get(11,0))==8,"authoritative craft and full durability"): return
	client_lan.request_craft(tool_recipes[0][0])
	await create_timer(.2).timeout
	if not check(client.tools.get(17)==[30,30] and int(client.inventory.get(17,0))==2,"second tool stored independently"): return
	var tool_cell:=Vector3i(1,0,0)
	client_lan.request_mining_begin(tool_cell,17)
	await create_timer(.1).timeout
	client_lan.request_mining_finish(tool_cell,17)
	await create_timer(.1).timeout
	if not check(host.changes[tool_cell]==3 and client.tools[17]==[30,30],"early finish rejected without wear"): return
	client_lan.request_mining_begin(tool_cell,17)
	await create_timer(.12).timeout
	client_lan.request_mining_cancel()
	await create_timer(.8).timeout
	client_lan.request_mining_finish(tool_cell,17)
	await create_timer(.12).timeout
	if not check(host.changes[tool_cell]==3 and client.tools[17]==[30,30],"cancelled mining rejected without wear"): return
	client_lan.request_mining_begin(tool_cell,17)
	await create_timer(.9).timeout
	client_lan.request_mining_finish(tool_cell,17)
	await create_timer(.15).timeout
	if not check(host.changes[tool_cell]==0 and client.changes[tool_cell]==0 and client.tools[17]==[29,30],"one valid finished mining wears one use"): return
	client_lan.request_mining_finish(tool_cell,17)
	await create_timer(.12).timeout
	if not check(client.tools[17]==[29,30],"duplicate finish cannot wear or collect"): return
	var chest_cell:=Vector3i(2,0,1)
	host.changes[chest_cell]=30
	client_lan.request_chest_transfer(chest_cell,17,true,1)
	await create_timer(.15).timeout
	if not check(not host_lan.shared_chests.has(chest_cell) and client.tools[17]==[29,30],"LAN chest rejects durable items without resetting wear"): return
	# Simulate a malicious client stating repaired tools; trusted server rows override.
	var forged:=client.lan_capture_profile()
	forged["tools"]=[[17,[30,30]]]
	host_lan._accept_profile(client_id,forged)
	var tool_record: Dictionary=host_lan.profiles[host_lan.participants[client_id]]
	if not check(tool_record["tools"]==[[17,[29,30]]],"server ignores reported durability"): return
	# Test the final hit on the first item, retaining the second independently.
	tool_record["tools"]=[[17,[1,30]]]
	host_lan._send_tools(client_id)
	var final_cell:=Vector3i(4,-1,2)
	client_lan.request_mining_begin(final_cell,17)
	await create_timer(.65).timeout
	client_lan.request_mining_finish(final_cell,17)
	await create_timer(.15).timeout
	if not check(client.tools[17]==[30] and int(host_lan.inventories[client_id].get(17,0))==1,"broken tool removed without consuming another"): return
	print("LAN TOOLS OK: six recipes, host time, cancellation, durability, no duplicate, chest blocking")
	client.selected=4
	client_lan.begin_leave()
	for i in range(20):
		await create_timer(.1).timeout
		if client_lan.leave_finished: break
	if not check(client_lan.leave_finished and client_lan.leave_ok,"host acknowledged guest save"): return
	if not check(host_lan.save_now(),"host checkpoint"): return
	var persisted:=STORE.load_recovery(host_save)
	var device:=STORE.load_recovery(guest_save,true)
	var guest_id: String=device.get("data",{}).get("id","")
	var guest: Dictionary=persisted.get("data",{}).get("profiles",{}).get(guest_id,{})
	if not check(STORE.valid_profile(guest) and guest["selected"]==4 and STORE.inventory_from_rows(guest["inventory"]).get(15)==1 and guest["pose"][0]==2.5,"persisted guest identity, pose, selection and inventory"): return
	var persisted_rows:Array=persisted.get("data",{}).get("crops",[])
	var persisted_kinds:Array=[]
	for row in persisted_rows:
		if row.size()==5: persisted_kinds.append(int(row[4]))
	if not check(58 in persisted_kinds and 60 in persisted_kinds and STORE.inventory_from_rows(guest["inventory"]).get(62)==1 and STORE.inventory_from_rows(guest["inventory"]).get(61)==1,"new crop kinds and food save"): return
	print("LAN CULTIVATION VARIETIES OK: wheat/potato replication and persisted kinds, bread recipe and stock")
	if not check(STORE.tools_from_rows(guest.get("tools",[])).get(17)==[30],"tool durability persisted"): return
	var malformed:=guest.duplicate(true)
	malformed["tools"]=[[17,[91]]]
	if not check(not STORE.valid_profile(malformed),"reject invalid uses in save"): return
	var legacy:=guest.duplicate(true)
	legacy.erase("tools")
	legacy["inventory"]=legacy["inventory"].filter(func(row): return int(row[0]) not in STORE.TOOL_IDS)
	if not check(STORE.valid_profile(legacy),"legacy profile without tools remains valid"): return
	if not check(FileAccess.file_exists(host_save+".bak"),"host backup exists"): return
	var corrupt:=FileAccess.open(host_save,FileAccess.WRITE)
	corrupt.store_string("deliberate test corruption")
	corrupt.close()
	var restored:=STORE.load_recovery(host_save)
	if not check(restored.get("ok",false) and restored.get("source","")==".bak","backup recovery"): return
	if not check(host_lan.save_now(),"save after corrupt primary, preserve backup"): return
	host_lan.multiplayer.multiplayer_peer.close()
	client_lan.multiplayer.multiplayer_peer.close()
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(test_prefix.trim_prefix("user://")): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://"+name))
	print("LAN OK: real two ENet peers, authoritative stock, basic crafting, cultivation, PvP, persistent profiles and backup recovery")
	quit(0)
