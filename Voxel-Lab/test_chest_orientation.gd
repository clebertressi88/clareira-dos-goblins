extends SceneTree
const STORE=preload("res://lan_store.gd")
const SOLO=preload("res://solo_store.gd")
const SIDES=[Vector3.FORWARD,Vector3.LEFT,Vector3.BACK,Vector3.RIGHT]
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("CHEST ORIENTATION FAIL: "+why); quit(1)
	return ok
func wait_for(test: Callable,seconds:=8.0) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var restart:=not solo and args.has("phase2")
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var cells:Array[Vector3i]=[]
	for i in range(4): cells.append(Vector3i(i*3,18,0))
	for i in range(4):
		var p:=cells[i]
		var toward:Vector3=SIDES[i]
		if not check(STORE.chest_turn_toward(p,Vector3(p)+Vector3(.5,0,.5)+toward*2.0,float(i)*PI*.5-PI)==i,"four sides"): return
		if not check(STORE.chest_turn_toward(p,Vector3(p)+Vector3(.5,2,.5),float(i)*PI*.5-PI)==i,"yaw fallback"): return
	if solo:
		game.change_stock(game.CHEST,4)
		for i in range(4):
			game.player.position=Vector3(cells[i])+Vector3(.5,0,.5)+SIDES[i]*2.0
			game.player.rotation.y=float(i)*PI*.5-PI
			if not check(game.place_block(cells[i],game.CHEST) and game.structure_orientation[cells[i]]==i,"solo placement "+str(i)): return
		if not check(game.stock(game.CHEST)==0 and game.save_lab(),"solo stock and save"): return
		await process_frame
		var old: Node=game
		root.remove_child(old)
		old.queue_free()
		game=load("res://lab.tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.load_lab(true)
		for i in range(4):
			if not check(game.block_at(cells[i])==game.CHEST and game.structure_orientation[cells[i]]==i,"solo loaded cardinal "+str(i)): return
		game.player.position=Vector3(cells[3])+Vector3(.5,0,.5)+SIDES[3]*2.0
		game.open_storage(cells[3],game.CHEST)
		await create_timer(.35).timeout
		if not check(game.chest_lids.has(cells[3]) and game.chest_lids[cells[3]]["hinge"].rotation.x>1.2 and is_equal_approx(game.chest_lids[cells[3]]["body"].rotation.y,PI*1.5),"hinged visual orientation/open"): return
		game.set_inventory(false)
		await create_timer(.3).timeout
		if not check(not game.chest_lids.has(cells[3]) and game.block_at(cells[3])==game.CHEST,"hinge closed, body intact"): return
		print("CHEST SOLO OK: 4 sides, yaw fallback, exact stock, reload, real hinge open/close")
		quit(0); return
	var lan: Node=game.lan
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),20),"real LAN join"): return
	if not restart:
		if host:
			var guest_id:=0
			for id: int in lan.participants:
				if id!=1: guest_id=id
			lan._stock_add(guest_id,game.CHEST,4)
			lan._stock_add(guest_id,game.WOOD,2)
			lan._send_stock(guest_id)
		else:
			if not check(await wait_for(func(): return game.stock(game.CHEST)==4),"guest fixture stock"): return
			for i in range(4):
				game.player.position=Vector3(cells[i])+Vector3(.5,0,.5)+SIDES[i]*2.0
				game.player.rotation.y=float(i)*PI*.5-PI
				await create_timer(.3).timeout
				lan.request_block(true,cells[i],game.CHEST)
				if not check(await wait_for(func(): return game.block_at(cells[i])==game.CHEST),"guest placement"): return
				if not check(game.structure_orientation[cells[i]]==i,"guest received correct cardinal"): return
			lan.request_chest_transfer(cells[3],game.WOOD,true,2)
			if not check(await wait_for(func(): return game.chest_contents.get(cells[3],{}).get(game.WOOD,[0,[]])[0]==2),"guest deposit"): return
			game.open_storage(cells[3],game.CHEST)
			await create_timer(.35).timeout
			if not check(game.chest_lids.has(cells[3]) and game.chest_lids[cells[3]]["hinge"].rotation.x>1.2,"guest local lid opens"): return
			game.set_inventory(false)
			await create_timer(.35).timeout
			if not check(not game.chest_lids.has(cells[3]),"guest local lid closes"): return
			# Preserve this particular chest for the orientation/save restart test.
			# Filled-chest removal and ground conservation use the spill audit.
			if not check(game.block_at(cells[3])==game.CHEST and game.chest_contents.get(cells[3],{}).get(game.WOOD,[0,[]])[0]==2,"nonempty chest contents persist when closed"): return
		if not check(await wait_for(func(): return game.chest_contents.get(cells[3],{}).get(game.WOOD,[0,[]])[0]==2),"LAN synchronized chest stock"): return
	else:
		if not check(game.chest_contents.get(cells[3],{}).get(game.WOOD,[0,[]])[0]==2,"LAN persisted chest contents"): return
	for i in range(4):
		if not check(game.block_at(cells[i])==game.CHEST and game.structure_orientation[cells[i]]==i,"LAN synchronized cardinal "+str(i)): return
	if host:
		if not check(lan.save_now(),"save host with orientations"): return
		var data:Dictionary=STORE.load_recovery("user://voxel_lan_host_v1.json",false).get("data",{})
		if not check(STORE.valid_world(data),"valid new host save"): return
		var legacy:=data.duplicate(true)
		legacy["format"]=STORE.LEGACY_FORMAT
		legacy.erase("ground_drops")
		legacy["orientations"]=[]
		if not check(STORE.valid_world(legacy),"legacy world accepts missing chest rows"): return
		if restart:
			if not check(await wait_for(func(): return game.block_at(cells[3])==game.AIR),"empty chest removed by guest"): return
			await create_timer(.4).timeout
			if not check(not game.structure_orientation.has(cells[3]) and not lan.orientations.has(cells[3]) and lan.ground_item_total==1,"one chest drop and no stale orientation after duplicate request"): return
			if not check(lan.save_now(),"save after chest removal"): return
		await create_timer(2.5).timeout
	else:
		if restart:
			game.player.position=Vector3(cells[3])+Vector3(.5,0,.5)+SIDES[3]*2.0
			await create_timer(.3).timeout
			lan.request_chest_transfer(cells[3],game.WOOD,false,2)
			if not check(await wait_for(func(): return not game.chest_contents.has(cells[3])),"withdraw stored items"): return
			await create_timer(.12).timeout
			lan.request_block(false,cells[3],0)
			if not check(await wait_for(func(): return game.block_at(cells[3])==game.AIR),"empty chest mined"): return
			await create_timer(.12).timeout
			lan.request_block(false,cells[3],0)
			if not check(not game.structure_orientation.has(cells[3]) and game.stock(game.CHEST)==0 and game.stock(game.WOOD)==2,"guest removed orientation, no instant chest credit, saved contents once"): return
		await create_timer(.8).timeout
	print("CHEST LAN OK: "+("host" if host else "guest")+" "+("restart" if restart else "placement")+" four sides, contents preserved")
	quit(0)
