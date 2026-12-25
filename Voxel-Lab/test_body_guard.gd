extends SceneTree
const LAN=preload("res://lan_session.gd")
func _initialize() -> void: run.call_deferred()
func check(ok:bool,why:String) -> bool:
	if not ok: printerr("BODY GUARD FAIL: "+why); quit(1)
	return ok
func wait_for(test:Callable,seconds:=12.0) -> bool:
	for i in range(ceili(seconds*10.0)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func body_overlaps(pos:Vector3,cell:Vector3i) -> bool:
	return AABB(pos+Vector3(-.30,.025,-.30),Vector3(.60,1.60,.60)).intersects(AABB(Vector3(cell),Vector3.ONE))
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host"
	var mode:=args[2]
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var lan:Node=game.lan
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),25),"real LAN peer ready"): return
	var cell:=Vector3i(2,18,2)
	var victim:=Vector3(cell)+Vector3(.5,0,.5)
	var old_guest:=victim+Vector3(1.7,0,0)
	var placer:=victim+Vector3(0,0,2.2)
	if mode in ["baseline","guard","feet"]:
		if host:
			var guest_id:=0
			for id:int in lan.participants:
				if id!=1: guest_id=id
			game.player.position=victim-Vector3(2.5,0,0)
			lan._capture_host()
			# Simulate a real between-pose-tick race deterministically:
			# RPC handling continues while host's periodic pose capture is paused.
			lan.set_process(false)
			game.player.position=victim+Vector3(0,1.03,0) if mode=="feet" else victim
			var guest_identity:String=lan.participants[guest_id]
			lan._stock_add(guest_id,game.DIRT,1)
			lan._send_stock(guest_id)
			await create_timer(1.8).timeout
			if mode=="baseline":
				if not check(game.block_at(cell)==game.DIRT and body_overlaps(game.player.position,cell) and int(LAN.STORE.inventory_from_rows(lan.profiles[guest_identity]["inventory"]).get(game.DIRT,0))==0,"original reproduces body embedded by stale host pose"): return
			elif mode=="guard":
				if not check(game.block_at(cell)==game.AIR and int(LAN.STORE.inventory_from_rows(lan.profiles[guest_identity]["inventory"]).get(game.DIRT,0))==1,"actual host occupancy rejected and stock untouched"): return
			else:
				if not check(game.block_at(cell)==game.DIRT and not body_overlaps(game.player.position,cell),"place support below feet remains valid"): return
		else:
			if not check(await wait_for(func(): return game.stock(game.DIRT)==1),"placer fixture"): return
			game.player.position=placer
			await create_timer(.45).timeout
			lan.request_block(true,cell,game.DIRT)
			await create_timer(.6).timeout
			var expected:int=0 if mode=="guard" else game.DIRT
			if not check(game.block_at(cell)==expected and game.stock(game.DIRT)==(1 if mode=="guard" else 0),"guest host authority and stock consistent"): return
			await create_timer(.6).timeout
		print("BODY GUARD OK "+mode+" "+("host" if host else "guest"))
		quit(0); return
	if host:
		# For the no-exit case construct a sealed one-cell corridor before the guest enters.
		var guest_id:=0
		for id:int in lan.participants:
			if id!=1: guest_id=id
		if mode=="rollback":
			for direction:Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
				for dy in [0,1]:
					var c:Vector3i=cell+direction+Vector3i.UP*dy
					lan._apply_block(c,game.STONE,0,0,0)
					lan._commit_block.rpc_id(guest_id,c,game.STONE,0,0,0)
		game.player.position=placer
		lan._capture_host()
		lan._stock_add(1,game.DIRT,1)
		lan._send_stock(1)
		if not check(await wait_for(func(): return lan.positions[guest_id].distance_to(old_guest)<.05),"guest last reported outside cell"): return
		await create_timer(.75).timeout
		if not check(lan.positions[guest_id].distance_to(old_guest)<.05,"delayed remote pose simulated"): return
		lan.request_block(true,cell,game.DIRT)
		if not check(game.block_at(cell)==game.DIRT and game.stock(game.DIRT)==0,"host accepted a placement before distant delayed pose arrived"): return
		if mode=="rollback":
			lan._try_trapped_rollback(guest_id,cell,old_guest,old_guest,0.0)
			if not check(game.block_at(cell)==game.DIRT and game.stock(game.DIRT)==0,"forged non-overlap cannot roll back"): return
			if not check(await wait_for(func(): return game.block_at(cell)==game.AIR and game.stock(game.DIRT)==1),"authoritative rollback refunded placer once"): return
			lan._try_trapped_rollback(guest_id,cell,victim,victim,0.1)
			if not check(lan.ground_item_total==0 and game.stock(game.DIRT)==1,"duplicate report cannot refund twice or spawn loot"): return
		else:
			if not check(await wait_for(func(): return not body_overlaps(lan.positions[guest_id],cell) and lan.positions[guest_id].distance_to(victim)<1.26 and lan.positions[guest_id].distance_to(victim)>.3),"remote bounded horizontal correction reported"): return
			if not check(game.block_at(cell)==game.DIRT and game.stock(game.DIRT)==0,"escape retained block and no duplicate stock"): return
		await create_timer(2.0).timeout
	else:
		if mode=="rollback":
			if not check(await wait_for(func(): return game.block_at(cell+Vector3i.RIGHT)==game.STONE),"sealed fixture synchronized"): return
		game.player.position=old_guest
		await create_timer(.55).timeout
		lan.set_process(false)
		game.player.position=victim
		if not check(await wait_for(func(): return game.block_at(cell)==game.DIRT),"guest receives real placement while inside"): return
		if mode=="rollback":
			if not check(game.lan_blocked_placement==cell and game.player.position==victim,"no unsafe vertical or long teleport when sealed"): return
			lan.set_process(true)
			if not check(await wait_for(func(): return game.block_at(cell)==game.AIR),"guest receives host rollback"): return
			if not check(game.player.position==victim and game.stock(game.DIRT)==0,"rollback frees victim without teleport/duplicate stock"): return
		else:
			if not check(not body_overlaps(game.player.position,cell) and game.player.position.distance_to(victim)<=1.25 and is_equal_approx(game.player.position.y,victim.y),"short horizontal local escape only"): return
			lan.set_process(true)
		await create_timer(.8).timeout
	print("BODY GUARD OK "+mode+" "+("host" if host else "guest"))
	quit(0)
