extends SceneTree
const STORE=preload("res://lan_store.gd")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("TORCH MOUNT FAIL: "+why); quit(1)
	return ok
func wait_for(test: Callable,seconds:=10.0) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func verify(game: Node,cells: Array[Vector3i]) -> bool:
	for i in range(5):
		var p:=cells[i]
		if not check(game.block_at(p)==game.TORCH and game.structure_orientation.get(p,0)==i+4,"mounted block "+str(i)): return false
		var tip:Vector3=STORE.torch_transform(i+4)*Vector3(.5,.76,.5)
		if i>0 and not check((tip-Vector3(.5,.13,.5)).dot(Vector3(STORE.torch_normal(i+4)))>-.15,"wall flame displaced away from wall"): return false
		var base:Vector3=STORE.torch_transform(i+4)*Vector3(.5,0,.5)
		if i>0 and not check(is_equal_approx(base.dot(Vector3(STORE.torch_normal(i+4))),Vector3(.5,.13,.5).dot(Vector3(STORE.torch_normal(i+4)))-.46),"mounted base near support"): return false
	return true
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var restart:=args.has("phase2")
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var cells: Array[Vector3i]=[]
	var supports: Array[Vector3i]=[]
	for i in range(5):
		var p:=Vector3i(i*3,18,2)
		cells.append(p)
		supports.append(p-STORE.torch_normal(i+4))
		if not check(STORE.torch_mount_for(Vector3(STORE.torch_normal(i+4)))==i+4,"face mount "+str(i)): return
	if not check(STORE.torch_mount_for(Vector3.DOWN)==-1,"ceiling rejected"): return
	for legacy in range(4):
		if not check(STORE.torch_transform(legacy)==Transform3D.IDENTITY,"legacy torch stays upright"): return
	if solo:
		game.change_stock(game.TORCH,6)
		for i in range(5):
			game.changes[supports[i]]=game.STONE
			game.player.position=Vector3(cells[i])+Vector3(.5,0,.5)
			if not check(game.place_block(cells[i],game.TORCH,i+4),"solo actual placement "+str(i)): return
		if not check(not game.place_block(Vector3i(1,20,6),game.TORCH,4) and game.stock(game.TORCH)==1,"floating rejected with stock unchanged"): return
		if not verify(game,cells): return
		game.player.position=Vector3(cells[0])+Vector3(-.4,.05,.5)
		await physics_frame
		await physics_frame
		var ray_from:=Vector3(cells[0])+Vector3(.2,.35,.5)
		var ray_to:=Vector3(cells[0])+Vector3(.8,.35,.5)
		var space:PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
		var solid:=space.intersect_ray(PhysicsRayQueryParameters3D.create(ray_from,ray_to,1,[game.player.get_rid()]))
		var selected:=space.intersect_ray(PhysicsRayQueryParameters3D.create(ray_from,ray_to,9,[game.player.get_rid()]))
		if not check(solid.is_empty() and not selected.is_empty() and selected.collider.collision_layer==8,"torch is selection ray only"): return
		if not check(game.player.move_and_collide(Vector3(1.8,0,0))==null,"actual player capsule passes torch"): return
		game.advance_torches(.8)
		if not check(game.torch_lights.has(cells[1]) and game.torch_lights[cells[1]].position.is_equal_approx(Vector3(cells[1])+STORE.torch_transform(5)*Vector3(.5,.76,.5)),"wall light aligned"): return
		if not check(game.save_lab(),"solo save"): return
		await process_frame
		root.remove_child(game); game.queue_free()
		game=load("res://lab.tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.load_lab(true)
		if not verify(game,cells): return
		var id:int=game.next_apple_id
		var before:int=game.stock(game.TORCH)
		if not check(game.player_dig_block(supports[1])==game.STONE and game.block_at(cells[1])==game.AIR and game.drop_kinds.get(id)==game.TORCH and game.stock(game.TORCH)==before,"detached torch drops once and no instant stock"): return
		id=game.next_apple_id
		if not check(game.player_dig_block(cells[0])==game.TORCH and game.drop_kinds.get(id)==game.TORCH and not game.structure_orientation.has(cells[0]),"direct torch break drop"): return
		print("TORCH SOLO OK: five mounts, unsupported rejected, ray selection, physical passthrough, flame alignment, save, detachment and mining")
		quit(0); return
	var lan:Node=game.lan
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),20),"LAN ready"): return
	if not restart:
		if host:
			var guest_id:=0
			for id: int in lan.participants:
				if id!=1: guest_id=id
			for i in range(5):
				lan._apply_block(supports[i],game.STONE,0,0,0)
				lan._commit_block.rpc_id(guest_id,supports[i],game.STONE,0,0,0)
			lan._stock_add(guest_id,game.TORCH,6)
			lan.inventories[guest_id][17]=1
			lan.profiles[lan.participants[guest_id]]["inventory"]=STORE.inventory_rows(lan.inventories[guest_id])
			lan.profiles[lan.participants[guest_id]]["tools"]=[[17,[30]]]
			lan._send_stock(guest_id)
			lan._send_tools(guest_id)
		else:
			if not check(await wait_for(func(): return game.stock(game.TORCH)==6),"fixture stock"): return
			for i in range(5):
				game.player.position=Vector3(cells[i])+Vector3(.5,0,2.5)
				await create_timer(.3).timeout
				lan.request_block(true,cells[i],game.TORCH,i+4)
				if not check(await wait_for(func(): return game.block_at(cells[i])==game.TORCH),"remote mount "+str(i)): return
			lan.request_block(true,cells[4]+Vector3i(0,2,1),game.TORCH,4)
			await create_timer(.3).timeout
			if not check(game.stock(game.TORCH)==1,"exact stock/unsupported remote rejected"): return
		if not check(await wait_for(func(): return game.block_at(cells[4])==game.TORCH),"all mounts committed"): return
	if not verify(game,cells): return
	if host:
		if not check(lan.save_now(),"LAN save"): return
		var stored:Dictionary=STORE.load_recovery("user://voxel_lan_host_v1.json",false).get("data",{})
		if not check(STORE.valid_world(stored),"new torch orientations valid in host save"): return
		var legacy:=stored.duplicate(true)
		legacy["orientations"]=[]
		if not check(STORE.valid_world(legacy),"legacy host without torch mounts remains readable"): return
		if restart:
			if not check(await wait_for(func(): return game.block_at(cells[1])==game.AIR,15),"hand rock support removal detached torch"): return
			if not check(lan.ground_item_total==1 and not lan.orientations.has(cells[1]),"hand rock yields only torch"): return
			if not check(await wait_for(func(): return game.block_at(cells[2])==game.AIR,15),"pick rock support removal detached torch"): return
			if not check(lan.ground_item_total==3 and not lan.orientations.has(cells[2]),"pick rock yields stone and torch, exact total"): return
			var stone_drops:=0
			for record in lan.ground_drops.values():
				if int(record["kind"])==game.STONE: stone_drops+=int(record["amount"])
			if not check(stone_drops==1,"rock hand no-loot and pick loot preserved"): return
		await create_timer(2.5).timeout
	elif restart:
		game.player.position=Vector3(cells[1])+Vector3(.5,0,2.5)
		await create_timer(.4).timeout
		lan.request_block(false,supports[1],0)
		await create_timer(.3).timeout
		if not check(game.block_at(supports[1])==game.STONE,"direct RPC cannot bypass rock timer"): return
		lan.request_mining_begin(supports[1],0)
		await create_timer(5.4).timeout
		lan.request_mining_finish(supports[1],0)
		if not check(await wait_for(func(): return game.block_at(cells[1])==game.AIR),"host detached remote torch"): return
		if not check(not game.structure_orientation.has(cells[1]) and not game.torch_cells.has(cells[1]) and game.stock(game.TORCH)==1,"guest mount light erased and no instant stock"): return
		game.player.position=Vector3(cells[2])+Vector3(.5,0,2.5)
		await create_timer(.4).timeout
		lan.request_mining_begin(supports[2],17)
		await create_timer(1.1).timeout
		lan.request_mining_finish(supports[2],17)
		if not check(await wait_for(func(): return game.block_at(cells[2])==game.AIR),"pick detached remote torch"): return
		if not check(await wait_for(func(): return game.tool_remaining(17)==29),"pick worn exactly once"): return
		await create_timer(.6).timeout
	else: await create_timer(.8).timeout
	print("TORCH LAN OK: "+("host" if host else "guest")+" "+("restart + detachment" if restart else "five mounts"))
	quit(0)
