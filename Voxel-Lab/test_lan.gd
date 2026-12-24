extends SceneTree

const LAN = preload("res://lan_session.gd")

class FakeWorld:
	extends Node3D
	var player:=Node3D.new()
	var changes: Dictionary={}
	var chunks: Dictionary={}
	var inventory: Dictionary={}
	var hit_text: String=""
	var health:=100
	func _ready() -> void:
		add_child(player)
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

func _initialize() -> void:
	run.call_deferred()

func check(good: bool,reason: String) -> bool:
	if good: return true
	printerr("LAN FAIL: "+reason)
	quit(1)
	return false

func run() -> void:
	if not check(not LAN.private_address("8.8.8.8") and LAN.private_address("192.168.0.8") and LAN.private_address("127.0.0.1"),"private address validation"): return
	var host:=FakeWorld.new()
	host.name="TestHost"
	root.add_child(host)
	host.player.position=Vector3(.5,1,.5)
	host.changes[Vector3i(1,0,0)]=3
	var client:=FakeWorld.new()
	client.name="TestClient"
	root.add_child(client)
	client.player.position=Vector3(2.5,1,.5)
	set_multiplayer(SceneMultiplayer.new(),host.get_path())
	set_multiplayer(SceneMultiplayer.new(),client.get_path())
	var host_lan:=LAN.new()
	host_lan.name="LAN"
	host.add_child(host_lan)
	var client_lan:=LAN.new()
	client_lan.name="LAN"
	client.add_child(client_lan)
	if not check(host_lan.start(host,true,"127.0.0.1"),"bind explicit loopback"): return
	if not check(client_lan.start(client,false,"127.0.0.1"),"client connect"): return
	for i in range(60):
		await create_timer(.1).timeout
		if client_lan.ready_for_play and host_lan.positions.size()==2 and client_lan.avatars.has(1): break
	if not check(client_lan.ready_for_play and host_lan.positions.size()==2 and client_lan.avatars.has(1),"real ENet peers and avatar snapshots"): return
	if not check(client.changes.get(Vector3i(1,0,0))==3,"initial edited world snapshot"): return
	var mine:=Vector3i(1,-1,0)
	client_lan.request_block(false,mine,2)
	await create_timer(.25).timeout
	if not check(host.changes.get(mine)==0 and client.changes.get(mine)==0 and client.inventory.get(2)==1 and not host.inventory.has(2),"confirmed mining and private stock"): return
	var place:=Vector3i(2,0,2)
	client_lan.request_block(true,place,2)
	await create_timer(.25).timeout
	if not check(host.changes.get(place)==2 and client.changes.get(place)==2 and client.inventory.get(2)==0,"replicated block placement"): return
	var extra:=Vector3i(3,0,2)
	client_lan.request_block(true,extra,2)
	await create_timer(.25).timeout
	if not check(not host.changes.has(extra) and not client.changes.has(extra),"no stock duplication"): return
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
	host_lan.multiplayer.multiplayer_peer.close()
	client_lan.multiplayer.multiplayer_peer.close()
	print("LAN OK: actual two ENet peers, initial world, mining, placement, stock and optional PvP")
	quit(0)
