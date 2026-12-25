extends SceneTree
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("CHEST VIEW FAIL: "+why); quit(1)
	return ok
func wait_for(test: Callable,seconds:=10.0) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func open_visible(game: Node,cell: Vector3i) -> bool:
	return game.chest_lids.has(cell) and game.chest_lids[cell]["hinge"].rotation.x>1.2
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host"
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var lan:Node=game.lan
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),20),"LAN ready"): return
	var cell:=Vector3i(2,18,2)
	var cell2:=cell+Vector3i.RIGHT
	var near:=Vector3(cell)+Vector3(.5,0,2.5 if host else -1.5)
	game.player.position=near
	game.refresh_chest_lids()
	await create_timer(.3).timeout
	if host:
		lan._stock_add(1,game.CHEST,2)
		lan._send_stock(1)
		lan.request_block(true,cell,game.CHEST)
		if not check(game.block_at(cell)==game.CHEST,"host placed chest"): return
		await create_timer(.15).timeout
		lan.request_block(true,cell2,game.CHEST)
		if not check(game.block_at(cell2)==game.CHEST,"host placed second chest"): return
		await create_timer(.3).timeout
		game.open_storage(cell,game.CHEST)
		if not check(await wait_for(func(): return open_visible(game,cell)),"host local opened"): return
		if not check(await wait_for(func(): return lan.chest_viewers.size()==2),"two viewers tracked"): return
		game.set_inventory(false)
		await create_timer(.4).timeout
		if not check(lan.chest_viewers.size()==1 and open_visible(game,cell),"one viewer closing must not close shared lid"): return
		if not check(await wait_for(func(): return lan.chest_viewers.is_empty(),15),"out-of-range cleanup"): return
		if not check(await wait_for(func(): return not game.chest_lids.has(cell)),"host remote closing"): return
		if not check(await wait_for(func(): return lan.chest_viewers.size()==1),"guest reopened after returning"): return
		if not check(await wait_for(func(): return open_visible(game,cell)),"host remote open"): return
		lan.request_block(false,cell,0)
		if not check(game.block_at(cell)==game.AIR and lan.chest_viewers.is_empty() and not game.chest_lids.has(cell),"breaking viewed empty chest clears viewers and visual"): return
		if not check(await wait_for(func(): return open_visible(game,cell2)),"host sees second chest opened"): return
		if not check(await wait_for(func(): return lan.participants.size()==1 and lan.chest_viewers.is_empty(),15),"disconnect cleanup"): return
		if not check(await wait_for(func(): return not game.chest_lids.has(cell2)),"host close after disconnect"): return
		if not check(game.block_at(cell2)==game.CHEST and game.stock(game.CHEST)==0 and lan.shared_chests.is_empty() and lan.ground_item_total==1,"no stock edits"): return
	else:
		if not await wait_for(func(): game.refresh_chest_lids(); return game.open_chest_cells.has(cell) and open_visible(game,cell),15):
			print("DEBUG guest ",game.open_chest_cells," lid ",game.chest_lids," kind ",game.block_at(cell)," pos ",game.player.position," chunks ",game.chunks.has(game.sector_at(cell)))
			check(false,"remote host open visible on guest"); return
		game.open_storage(cell,game.CHEST)
		await create_timer(1.2).timeout
		game.refresh_chest_lids()
		if not check(open_visible(game,cell),"guest continues viewing after host closes"): return
		game.player.position=near+Vector3(15,0,0)
		await create_timer(.5).timeout
		game.refresh_chest_lids()
		if not check(await wait_for(func(): return not game.open_chest_cells.has(cell) and not game.chest_lids.has(cell)),"range removes state and visual"): return
		await create_timer(.5).timeout
		game.set_inventory(false)
		game.player.position=near
		game.refresh_chest_lids()
		await create_timer(.4).timeout
		game.open_storage(cell,game.CHEST)
		if not check(await wait_for(func(): return open_visible(game,cell)),"guest reopened"): return
		if not check(await wait_for(func(): return game.block_at(cell)==game.AIR and not game.chest_lids.has(cell)),"guest sees removal and close"): return
		if not check(not game.inventory_open and not game.open_chest_cells.has(cell),"guest storage closes on break"): return
		game.open_storage(cell2,game.CHEST)
		if not check(await wait_for(func(): return open_visible(game,cell2)),"second chest open"): return
		await create_timer(1.5).timeout
	print("CHEST VIEW OK: "+("host remote, multiple viewers, range, disconnect, no stock changes" if host else "guest remote visibility, continued viewing, range, reopen"))
	quit(0)
