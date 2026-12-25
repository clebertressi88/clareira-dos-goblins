extends SceneTree
const LAN=preload("res://lan_session.gd")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,reason: String) -> bool:
	if ok: return true
	printerr("ROCK FAIL: "+reason)
	quit(1)
	return false
func settle() -> void:
	await physics_frame
	await physics_frame
	await process_frame
func ground_count(g: Node,kind: int) -> int:
	var amount:=0
	for id in g.apple_drops:
		if g.drop_kinds.get(id)==kind: amount+=g.drop_amount(id)
	return amount
func run() -> void:
	var g: Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await settle()
	var first:=Vector3i(2,19,2)
	var second:=Vector3i(2,19,1)
	var third:=Vector3i(2,19,0)
	for p in [first,second,third]: g.changes[p]=g.STONE
	g.build_sector(g.sector_at(first))
	g.player.position=Vector3(2.5,18,4.5)
	g.player.rotation=Vector3.ZERO
	g.camera.rotation=Vector3.ZERO
	g.grant_tool(g.ITEM_WOOD_PICK,1)
	g.assign_slot(1,g.ITEM_WOOD_PICK)
	g.selected=1
	await settle()
	var stock: int=g.stock(g.STONE)
	var drops:=ground_count(g,g.STONE)
	var debris: int=g.mining_debris_serial
	if not check(is_equal_approx(g.mining_seconds(g.STONE,g.ITEM_WOOD_PICK),.765) and is_equal_approx(LAN.mining_duration(g.STONE,g.ITEM_STONE_PICK),.408),"both pickaxes retain old durations"): return
	if not check(g.start_mining(first),"start actual ray mining"): return
	g.step_mining_hold(.78,true,g.mining_ray())
	if not check(g.block_at(first)==g.AIR and g.stock(g.STONE)==stock and ground_count(g,g.STONE)==drops+1 and g.stock(g.ITEM_WOOD_PICK)==0 and g.mining_debris_serial==debris+1,"last pick use gives exactly one material, wear and debris"): return
	await settle()
	g.step_mining_hold(.016,true,g.mining_ray())
	if not check(g.mining_cell==second and is_equal_approx(g.mining_seconds(g.STONE,g.ITEM_WOOD_PICK),5.1),"continuous hold falls back to hand and fresh slow timer"): return
	g.step_mining_hold(1.8,true,g.mining_ray())
	if not check(g.block_at(second)==g.STONE and ground_count(g,g.STONE)==drops+1,"previous hand duration no longer breaks"): return
	g.step_mining_hold(3.32,true,g.mining_ray())
	if not check(g.block_at(second)==g.AIR and ground_count(g,g.STONE)==drops+1 and g.stock(g.STONE)==stock and g.mining_debris_serial==debris+2 and g.hit_text.contains("Sem material"),"slow hand destroys rock with debris, zero loot or stock"): return
	g.cancel_mining()
	for kind: int in [g.COAL_ORE,g.IRON_ORE]:
		g.changes[third]=kind
		var prior:=ground_count(g,kind)
		var ore_stock: int=g.stock(kind)
		if not check(g.player_dig_block(third)==kind and ground_count(g,kind)==prior and g.stock(kind)==ore_stock,"bare-hand ore yields no material"): return
		g.changes[third]=kind
		g.grant_tool(g.ITEM_WOOD_PICK,1)
		if not check(g.assign_slot(1,g.ITEM_WOOD_PICK),"move fresh pick to physical slot"):return
		if not check(g.player_dig_block(third)==kind and ground_count(g,kind)==prior+1,"valid pick yields ore"): return
		g.wear_tool(g.ITEM_WOOD_PICK)
	print("ROCK MINING SOLO OK: unchanged pickaxe speeds, hand 5.1s, no loot with bare/broken tool, debris and ore rules")
	quit(0)
