extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const LOOT=preload("res://tree_loot.gd")
func _initialize()->void: run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok: printerr("BIOME SAPLING FAIL: "+why); quit(1)
	return ok
func wait_for(pred:Callable,seconds:=25.0)->bool:
	for i in range(ceili(seconds*10)):
		if pred.call(): return true
		await create_timer(.1).timeout
	return pred.call()
func count_kind(lan:Node,kind:int)->int:
	var n:=0
	for record:Dictionary in lan.ground_drops.values():
		if int(record["kind"])==kind: n+=int(record["amount"])
	return n
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host-biomas"
	var restart:=args.has("phase2")
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var lan:Node=game.lan
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),35),"real profile3 ENet ready"): return
	if not check(game.terrain_generation==3 and game.world_biomes,"actual cold biome world, not substituted classic"): return
	var origin:=Vector2i(99999,99999)
	for key:Vector2i in [Vector2i(-6,13),Vector2i(-5,14),Vector2i(-4,15),Vector2i(-3,16),Vector2i(-2,17)]:
		game.ensure_dynamic_tree(key)
		for candidate:Vector2i in game.dynamic_trees.get(key,[]):
			if game.tree_records.has(candidate) and game.tree_records[candidate]["trunks"].size()>=5: origin=candidate; break
		if origin.x!=99999: break
	if not check(origin.x!=99999,"natural conifer fixture"): return
	var record:Dictionary=game.tree_records[origin]
	var leaves:Array=record["leaves"]
	var base:int=record["trunks"][0].y
	if not check(leaves.any(func(p): return p.y<record["trunks"].back().y-1),"tapered conifer canopy"): return
	if not restart and host:
		var quota:int=game.tree_sapling_selection(origin)["sites"].size()
		var apples:=0
		for p:Vector3i in leaves:
			if absi(hash(p))%18==0: apples+=1
		if not check(quota>=1 and quota<=3,"conifer quota 1..3"): return
		var guest_id:=0
		for id:int in lan.participants:
			if id!=1: guest_id=id
		for stem:Vector3i in record["trunks"]:
			lan._apply_block(stem,0,0,0,0)
			lan._commit_block.rpc_id(guest_id,stem,0,0,0,0)
		for i in range(leaves.size()+10): lan._advance_leaf_decay(1.31)
		if not check(count_kind(lan,9)==quota and count_kind(lan,8)==apples,"conifer full canopy exact quota and identical apple rule"): return
		if not check(lan.save_now(),"conifer metadata save valid"): return
		var data:Dictionary=STORE.load_recovery(LAN.HOST_BIOMES_SAVE,false,3).get("data",{})
		if not check(LOOT.valid_rows(data.get("sapling_sites",[])) and LOOT.decode(data["sapling_sites"])[origin]==game.tree_sapling_selection(origin),"profile3 selected sites persisted"): return
	elif restart and host:
		var selection:Dictionary=game.tree_sapling_selection(origin)
		if not check(selection["sites"].size()>=1 and selection["sites"].size()<=3 and count_kind(lan,9)==selection["sites"].size(),"profile3 restart exact persisted quota and item"): return
	if not check(await wait_for(func(): return leaves.all(func(p): return game.block_at(p)==0),25),"all conifer leaves removed on authoritative peers"): return
	if host: await create_timer(2.0).timeout
	else: await create_timer(.7).timeout
	print("BIOME SAPLING OK "+("host" if host else "guest")+" "+("restart" if restart else "harvest"))
	quit(0)
