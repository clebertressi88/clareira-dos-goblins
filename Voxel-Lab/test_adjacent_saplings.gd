extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const LOOT=preload("res://tree_loot.gd")
const CELLS:Array[Vector3i]=[Vector3i(2,15,2),Vector3i(3,15,2),Vector3i(4,15,2),Vector3i(5,15,2)]
const WALL:=Vector3i(8,15,2)
const INVALID:=Vector3i(7,15,2)
const BAD_SOIL:=Vector3i(8,15,7)
const STEPPED:=Vector3i(9,16,5)
const CLIPPED:=Vector3i(3,18,3)
var count:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("ADJACENT TREE FAIL: "+why);quit(1)
	return ok
func fixture(game:Node)->void:
	for i in range(CELLS.size()):
		game.changes[CELLS[i]+Vector3i.DOWN]=game.DIRT if i%2==0 else game.GRASS
	game.changes[WALL]=game.STONE
	game.changes[INVALID+Vector3i.DOWN]=game.DIRT
	game.changes[BAD_SOIL+Vector3i.DOWN]=game.STONE
	game.changes[STEPPED+Vector3i.DOWN]=game.DIRT
	game.changes[STEPPED+Vector3i.LEFT+Vector3i.DOWN]=game.GRASS
	game.changes[CLIPPED]=game.PLANKS
	game.rebuild_around(CELLS[0])
func owned_trunks(game:Node)->bool:
	for p:Vector3i in CELLS:
		var origin:=Vector2i(p.x,p.z)
		if not game.tree_records.has(origin):return false
		var record:Dictionary=game.tree_records[origin]
		if record["trunks"].size()!=3+absi(hash(origin))%3:return false
		for cell:Vector3i in record["trunks"]:
			if game.block_at(cell)!=game.WOOD or game.trunk_tree_owner.get(cell)!=origin:return false
	return true
func fingerprint(game:Node)->int:
	var rows:Array=[]
	for x in range(0,8):
		for z in range(0,6):
			for y in range(15,22):
				var p:=Vector3i(x,y,z)
				rows.append([p,game.block_at(p),game.leaf_tree_owner.get(p),game.trunk_tree_owner.get(p)])
	return hash(rows)
func shared_leaf(game:Node)->Vector3i:
	var a:=Vector2i(CELLS[0].x,CELLS[0].z)
	var b:=Vector2i(CELLS[1].x,CELLS[1].z)
	for p:Vector3i in game.planted_canopies[a]:
		if game.leaf_tree_owner.get(p)==a and game.block_at(p)==game.LEAVES and p in game.planted_canopies[b]:return p
	return Vector3i(0,-999,0)
func initial()->Node:
	root.set_meta("reino_world_boot_args",PackedStringArray(["--classico"]))
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	current_scene.set_physics_process(false)
	return current_scene
func solo()->bool:
	var g:Node=await initial()
	fixture(g)
	g.sapling_count=12
	if not check(not g.plant_sapling(INVALID) and not g.plant_sapling(BAD_SOIL) and g.sapling_count==12,"solid wall and non-grass/dirt soil reject without seed charge"):return false
	g.changes[WALL]=g.GRASS
	if not check(not g.plant_sapling(INVALID),"grass wall at same height also rejected"):return false
	if not check(g.plant_sapling(STEPPED),"one-block lower neighbour allowed"):return false
	g.break_sapling(STEPPED)
	for p:Vector3i in CELLS:
		if not check(g.plant_sapling(p),"adjacent seed accepted "+str(p)):return false
	if not check(g.sapling_count==8 and g.plantings.size()==4,"exactly four seeds consumed"):return false
	g.player.position=g.safe_spawn()+Vector3(0,0,10)
	g.advance_plantings(25.1)
	if not check(g.plantings.is_empty() and owned_trunks(g),"four touching trunks at deterministic heights"):return false
	var shared:=shared_leaf(g)
	if not check(shared.y!=-999 and g.block_at(CLIPPED)==g.PLANKS,"visible shared canopy and placed plank intact"):return false
	var shape_rows:Array=g.lan_sapling_rows()[1]
	if not check(shape_rows.size()==4 and STORE.valid_sapling_rows([],shape_rows) and STORE.valid_sapling_rows([],[[99,15,99]]),"new and legacy shape rows valid"):return false
	var invalid:=shape_rows.duplicate(true)
	invalid[0][3].append([999,20,999])
	if not check(not STORE.valid_sapling_rows([],invalid),"invalid canopy outside geometry rejected"):return false
	var before:=fingerprint(g)
	if not check(g.save_lab(),"solo save"):return false
	g=await initial()
	if not check(owned_trunks(g) and fingerprint(g)==before and g.lan_sapling_rows()[1]==shape_rows,"solo reload identical tree masks, leaf ownership and trunk geometry"):return false
	var a:=Vector2i(CELLS[0].x,CELLS[0].z)
	g.player_dig_block(CELLS[0])
	if not check(not g.tree_has_live_trunk(a) and g.block_at(shared)==g.LEAVES,"cut first tree while shared leaves remain"):return false
	for i in range(1,4):
		var o:=Vector2i(CELLS[i].x,CELLS[i].z)
		for stem:Vector3i in g.tree_records[o]["trunks"]:
			if not check(g.block_at(stem)==g.WOOD and g.trunk_tree_owner.get(stem)==o,"adjacent trunk not cut"):return false
	for i in range(120):g.advance_decay(1.31)
	if not check(g.block_at(shared)==g.LEAVES and g.block_at(CLIPPED)==g.PLANKS,"living neighbour protects shared leaf; placed block intact"):return false
	for i in range(1,4):g.player_dig_block(CELLS[i])
	for i in range(300):g.advance_decay(1.31)
	if not check(g.block_at(shared)==g.AIR and g.block_at(CLIPPED)==g.PLANKS,"last supporting stem removed, shared leaf decays without altering placed block"):return false
	print("ADJACENT TREE SOLO OK")
	# Remove solo scene before creating custom local multiplayer paths.
	var old:Node=current_scene
	current_scene=null
	root.remove_child(old);old.queue_free()
	await process_frame
	return true
func peer(hosting:bool)->Node:
	count+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="DenseTreeWorld"+str(count)
	root.add_child(game)
	game.set_physics_process(false)
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Dense"):return null
	return session
func close_peer(session:Node)->void:
	session.set_process(false)
	if is_instance_valid(session.discovery):session.discovery.stop_advertising()
	# Transport shutdown is idempotent, but gameplay assertions below must
	# prove both peers were connected before teardown.
	var transport:MultiplayerPeer=session.multiplayer.multiplayer_peer
	if is_instance_valid(transport):transport.close()
	session.game.queue_free()
	await process_frame
# Simulate accelerated decay in bounded frames. A tight loop of hundreds
# of terrain rebuilds prevented ENet heartbeats on slow CI machines.
func decay_steps(host:Node,guest:Node,count_steps:int)->bool:
	for i in range(count_steps):
		host._advance_leaf_decay(1.31)
		if OS.get_environment("ADJ_TREE_STRESS")=="1":OS.delay_msec(50)
		await process_frame
		if host.multiplayer.multiplayer_peer==null or guest.multiplayer.multiplayer_peer==null or guest.disconnection_seen or not guest.ready_for_play:return false
	return true

func peers_live(host:Node,guest:Node)->bool:
	return host.ready_for_play and guest.ready_for_play and not guest.disconnection_seen and host.multiplayer.multiplayer_peer!=null and guest.multiplayer.multiplayer_peer!=null

func wait_for(test:Callable,seconds:=15.0)->bool:
	for i in range(ceili(seconds*10)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func run()->void:
	if not await solo():return
	prefix="user://dense_tree_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_for(func():return guest.ready_for_play),"real ENet ready"):return
	var id:int=guest.multiplayer.get_unique_id()
	fixture(host.game)
	for p:Vector3i in host.game.changes:
		host._commit_block.rpc_id(id,p,host.game.changes[p],0,0,0)
	if not check(host._stock_add(id,9,8),"guest eight seeds"):return
	host._send_stock(id)
	guest.game.player.position=Vector3(4.5,15,5.5)
	if not check(await wait_for(func():return host.positions.get(id,Vector3.INF).distance_to(guest.game.player.position)<.15 and guest.game.stock(9)==8),"host received actual guest pose and guest sees seed stock"):return
	guest.request_sapling(true,INVALID)
	await create_timer(.25).timeout
	if not check(not host.game.plantings.has(INVALID) and guest.game.stock(9)==8,"host rejects solid wall, stock intact"):return
	for p:Vector3i in CELLS:
		guest.request_sapling(true,p)
		if not check(await wait_for(func():return host.game.plantings.has(p) and guest.game.plantings.has(p)),"adjacent guest sapling accepted"):return
		await create_timer(.15).timeout
	if not check(guest.game.stock(9)==4,"guest seeds debited once per tree"):return
	guest.game.player.position=guest.game.safe_spawn()
	host.game.player.position=host.game.safe_spawn()
	if not check(await wait_for(func():return host.positions.get(id,Vector3.INF).distance_to(guest.game.player.position)<.15),"host received safe growth position"):return
	host._advance_saplings(26.0)
	host._advance_saplings(1.0)
	if not check(await wait_for(func():return host.game.plantings.is_empty() and guest.game.plantings.is_empty() and host.game.planted_canopies.size()==4 and guest.game.planted_canopies.size()==4),"host grows and syncs four touching trees"):return
	if not check(owned_trunks(host.game) and owned_trunks(guest.game) and fingerprint(host.game)==fingerprint(guest.game),"real LAN same wood and canopy owners"):return
	var shared:=shared_leaf(host.game)
	if not check(shared.y!=-999 and host.save_now(),"shared leaf and saved tree geometry"):return
	var before:=fingerprint(host.game)
	if not check(peers_live(host,guest),"live peers before saved-world reconnect"):return
	await close_peer(guest);await close_peer(host);await create_timer(.2).timeout
	host=peer(true);guest=peer(false)
	if not check(host!=null and guest!=null and await wait_for(func():return guest.ready_for_play),"real LAN reopen"):return
	id=guest.multiplayer.get_unique_id()
	if not check(owned_trunks(host.game) and owned_trunks(guest.game) and fingerprint(host.game)==before and fingerprint(guest.game)==before,"LAN reopen same planted mask, geometry and ownership"):return
	var origin:=Vector2i(CELLS[0].x,CELLS[0].z)
	for stem:Vector3i in host.game.tree_records[origin]["trunks"]:
		host._apply_block(stem,0,0,0,0)
		host._commit_block.rpc_id(id,stem,0,0,0,0)
	if not check(await decay_steps(host,guest,150),"heartbeat stays live during partial accelerated decay"):return
	await create_timer(.3).timeout
	if not check(host.game.block_at(shared)==host.game.LEAVES and guest.game.block_at(shared)==guest.game.LEAVES,"LAN shared leaf survives first tree cut"):return
	for i in range(1,4):
		var o:=Vector2i(CELLS[i].x,CELLS[i].z)
		for stem:Vector3i in host.game.tree_records[o]["trunks"]:
			if not check(host.game.block_at(stem)==host.game.WOOD and guest.game.block_at(stem)==guest.game.WOOD,"LAN neighbour trunk intact"):return
			host._apply_block(stem,0,0,0,0)
			host._commit_block.rpc_id(id,stem,0,0,0,0)
	if not check(await decay_steps(host,guest,300),"heartbeat stays live during full accelerated decay"):return
	if not check(await wait_for(func():return host.game.block_at(shared)==host.game.AIR and guest.game.block_at(shared)==guest.game.AIR),"LAN final unsupported shared leaf decays"):return
	if not check(host.game.block_at(CLIPPED)==host.game.PLANKS and guest.game.block_at(CLIPPED)==guest.game.PLANKS,"LAN placed block never overwritten"):return
	if not check(peers_live(host,guest),"live peers verified before final teardown"):return
	await close_peer(guest);await close_peer(host)
	print("ADJACENT TREE LAN OK")
	quit(0)
