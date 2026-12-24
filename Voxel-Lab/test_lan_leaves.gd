extends SceneTree
const LAN=preload("res://lan_session.gd")

func _initialize() -> void: run.call_deferred()
func fail(reason: String) -> void:
	printerr("LAN LEAVES FAIL: "+reason)
	quit(1)
func wait_for(predicate: Callable,seconds: float) -> bool:
	for i in range(ceili(seconds*10.0)):
		if predicate.call(): return true
		await create_timer(.1).timeout
	return predicate.call()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host"
	var restart: bool="restart" in args
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	# Hold players still while exercising actual ENet and authoritative changes.
	game.set_physics_process(false)
	var lan: Node=game.get("lan")
	if not is_instance_valid(lan) or not bool(game.get("lan_mode")):
		fail("CLI LAN not running")
		return
	var connected:=await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),20.0)
	if not connected:
		fail("connection never became ready: "+str(lan.status))
		return
	var record: Dictionary=game.tree_records[Vector2i(-6,5)]
	var trunks: Array=record["trunks"]
	var leaves: Array=record["leaves"]
	var first: Vector3i=leaves[0]
	var next: Vector3i=leaves[1]
	var resumed: Vector3i=leaves[4]
	if restart:
		if game.block_at(first)!=0:
			fail("saved leaf edit absent on restart/snapshot")
			return
		var checked:=await wait_for(func(): return game.block_at(resumed)==0,8.0)
		if not checked:
			fail("interrupted decay did not resume after restart")
			return
		var living: Dictionary=game.tree_records[Vector2i(8,6)]
		if game.block_at(living["leaves"][0])!=6:
			fail("nearby living tree damaged")
			return
		print("LAN LEAVES RESTART OK: "+("host" if host else "guest")+" snapshot and resumed decay")
		if host:
			await create_timer(2.5).timeout
			if not lan.save_now(): fail("restart save failed"); return
		quit(0)
		return
	if host:
		var chopped:=await wait_for(func(): return not game.tree_has_live_trunk(Vector2i(-6,5)),25.0)
		if not chopped:
			fail("host did not receive timed guest cuts")
			return
		if game.block_at(first)!=6:
			fail("leaf vanished immediately after last cut")
			return
		await create_timer(.6).timeout
		if game.block_at(first)!=6:
			fail("leaf decay faster than preserved 1.3 seconds")
			return
		var decayed:=await wait_for(func(): return game.block_at(first)==0,3.0)
		if not decayed:
			fail("host leaf did not decay")
			return
		if game.block_at(next)!=6:
			fail("entire canopy vanished at once")
			return
		if not lan.save_now():
			fail("could not save partial decay")
			return
		print("LAN LEAVES OK: host timed decay, partial canopy saved")
		await create_timer(2.5).timeout
		if game.block_at(resumed)!=6: fail("no pending canopy remained before restart"); return
		if not lan.save_now(): fail("host save after guest collection"); return
		quit(0)
	else:
		game.player.position=Vector3(trunks[0])+Vector3(2.8,.05,.5)
		await create_timer(.4).timeout
		var old_wood: int=game.stock(5)
		var old_leaves: int=game.stock(6)
		for p: Vector3i in trunks:
			lan.request_mining_begin(p,0)
			await create_timer(LAN.mining_duration(5,0)+.22).timeout
			lan.request_mining_finish(p,0)
			var mined:=await wait_for(func(): return game.block_at(p)==0,3.0)
			if not mined:
				fail("timed remote cut not committed: "+str(p))
				return
			if game.block_at(first)!=6:
				fail("leaf disappeared too early")
				return
		var decayed:=await wait_for(func(): return game.block_at(first)==0,3.0)
		if not decayed:
			fail("guest never received leaf disappearance")
			return
		if game.block_at(next)!=6 or game.stock(6)!=old_leaves or game.stock(5)!=old_wood:
			fail("decay timing or no-instant-credit inventory invariant")
			return
		game.player.position=Vector3(trunks[0])+Vector3(.5,.2,.5)
		var picked:=await wait_for(func(): return game.stock(5)==old_wood+trunks.size(),2.0)
		if not picked or game.stock(6)!=old_leaves:
			fail("walking pickup of timber or passive leaf inventory invariant")
			return
		print("LAN LEAVES OK: guest timed mining, synchronized decay, timber pickup, no passive leaf stock")
		quit(0)
