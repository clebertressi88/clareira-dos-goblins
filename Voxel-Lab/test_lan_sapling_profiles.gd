extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if ok: return true
	printerr("SAPLING PROFILE FAIL: "+msg); quit(1); return false
func wait_for(f:Callable,seconds:=25.0)->bool:
	for i in range(ceili(seconds*10)):
		if f.call(): return true
		await create_timer(.1).timeout
	return f.call()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]!="--lan-join"
	var terrain:=int(args[2])
	var restart:=args.has("phase2")
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game); game.set_physics_process(false)
	var lan:Node=game.lan
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),35),"real profile peers ready"): return
	if not check(game.terrain_generation==terrain,"authoritative terrain descriptor"): return
	var p:=Vector3i(7,15,4)
	var origin:=Vector2i(p.x,p.z)
	if not restart:
		if host:
			var guest_id:=0
			for id:int in lan.participants:
				if id!=1: guest_id=id
			lan._apply_block(p+Vector3i.DOWN,2,0,0,0)
			lan._commit_block.rpc_id(guest_id,p+Vector3i.DOWN,2,0,0,0)
			lan._stock_add(guest_id,9,1)
			lan._send_stock(guest_id)
			if not check(await wait_for(func(): return game.plantings.has(p)),"guest planted in profile"): return
			if not check(await wait_for(func(): return lan.positions[guest_id].distance_to(Vector3(p))>5.0),"guest moved out of canopy"): return
			lan._advance_saplings(26.0)
			if not check(game.planted_origins.has(origin) and lan.save_now(),"host grown tree saved in separate profile"): return
		else:
			if not check(await wait_for(func(): return game.stock(9)==1),"guest seed available"): return
			game.player.position=Vector3(p)+Vector3(.5,0,2.4)
			await create_timer(.4).timeout
			lan.request_sapling(true,p)
			if not check(await wait_for(func(): return game.plantings.has(p) and game.stock(9)==0),"guest planted and stock spent"): return
			game.player.position=game.safe_spawn()
			await create_timer(.4).timeout
			if not check(await wait_for(func(): return game.planted_origins.has(origin)),"host-grown tree synced"): return
	if not check(game.planted_origins.has(origin) and not game.plantings.has(p),"profile planted tree present"): return
	var record:Dictionary=game.tree_records[origin]
	for stem:Vector3i in record["trunks"]:
		if not check(game.block_at(stem)==5 and game.trunk_tree_owner[stem]==origin,"profile wood ownership"): return
	for leaf:Vector3i in record["leaves"]:
		if not check(game.block_at(leaf)==6 and game.leaf_tree_owner[leaf]==origin,"profile leaf ownership"): return
	if host:
		if not check(lan.save_now(),"profile save accepted"): return
		await create_timer(2.0).timeout
	else: await create_timer(.7).timeout
	print("LAN SAPLING PROFILE OK terrain=",terrain," ",("host" if host else "guest")," ",("restart" if restart else "plant"))
	quit(0)
