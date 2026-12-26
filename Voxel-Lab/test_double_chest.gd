extends SceneTree
const STORE=preload("res://lan_store.gd")
var game:Node3D
var errors:=0
var a:=Vector3i(8,20,8)
var b:=Vector3i(9,20,8)
var c:=Vector3i(10,20,8)
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		printerr("DOUBLE CHEST FAIL: "+label)
		errors+=1
	return ok
func until(test:Callable,limit:=30.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func mark(step:String)->void:
	var file:=FileAccess.open("res://.godot/dchest-"+game.lan.world_id+"-"+step,FileAccess.WRITE)
	file.store_string(step)
	file.close()
func seen(step:String)->bool: return FileAccess.file_exists("res://.godot/dchest-"+game.lan.world_id+"-"+step)
func total()->int: return STORE.chest_count(game.chest_contents.get(a,{}),5)+STORE.chest_count(game.chest_contents.get(b,{}),5)
func run()->void:
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		game.change_stock(30,3)
		for p in [a,b,c]:
			game.player.position=Vector3(p)+Vector3(.5,0,-1.5)
			check(game.place_block(p,30,12 if p==c else 4),"solo chest placement")
		check(game.chest_pair_for(a)==b and game.chest_pair_for(b)==a and game.chest_pair_for(c)==c,"solo pair + Shift independent")
		for i in range(56):
			game.change_stock(5,64)
			check(game.chest_transfer(a,5,true,64)==64,"fill 56×64 with real backpack batches")
		game.change_stock(5,1)
		check(total()==3584 and game.chest_transfer(b,5,true,1)==0,"exact 56 stack cap")
		game.open_storage(b,30)
		await process_frame
		await process_frame
		check(game.chest_item_buttons.size()==56,"56 visual slots")
		check(game.open_chest_cells.has(a) and game.open_chest_cells.has(b),"both lids open")
		# A ground-capacity refusal must preserve both full halves, then normal
		# withdrawals remain possible. The separate spill audit tests successful break.
		var cap_ids:Array[int]=[]
		for i in range(64):
			var id:int=game.next_apple_id
			game.drop_item(Vector3i(100,20,100),3)
			game.drop_amounts[id]=64
			game.drop_batches[id]=[[64,300.0]]
			cap_ids.append(id)
		check(game.dig_structure(a,30)==0 and game.dig_structure(b,30)==0 and total()==3584,"ground full protects both halves")
		for id in cap_ids:game.remove_drop(id)
		var room:int=game.inventory_room(5)
		for i in range(ceili(float(room)/64.0)):
			check(game.chest_transfer(b,5,false,64)>0,"withdraw from either half")
		check(game.chest_transfer(b,5,false,64)==0 and total()+game.stock(5)==3585 and game.inventory_occupied()==20 and game.inventory_room(5)==0,"backpack cap and exact conservation")
		# Reset the test fixture only, after conserving all 3585 items.
		game.chest_contents.erase(a);game.chest_contents.erase(b)
		game.change_stock(5,-game.stock(5))
		game.set_inventory(false)
		game.open_storage(c,30)
		await process_frame
		check(game.chest_item_buttons.size()==28,"Shift single UI")
		check(game.save_lab(),"solo persistence")
		var disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://voxel_lab_save.json"))
		var separate:=false
		for row in disk.structure_orientation:
			if Vector3i(int(row[0]),int(row[1]),int(row[2]))==c: separate=int(row[3])>=12
		check(separate,"Shift flag saved")
		game.set_inventory(false)
		check(game.dig_structure(a,30)==30 and game.chest_pair_for(b)==b,"empty break leaves single")
		print("DOUBLE CHEST SOLO errors=",errors)
		quit(0 if errors==0 else 1)
		return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if not check(await until(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"actual ENet"): quit(1);return
	if OS.get_environment("CHEST_RESTART")=="1":
		check(game.chest_pair_for(a)==b and game.chest_pair_for(b)==a and game.chest_pair_for(c)==c,"restored pair + flag")
		check(total()==71,"both halves combined stock persisted")
		print("DOUBLE CHEST RESTART errors=",errors)
		if host: await create_timer(2.0).timeout
		quit(0 if errors==0 else 1)
		return
	if host:
		var guest_id:int=lan.participants.keys().filter(func(id):return id!=1)[0]
		lan._stock_add(1,30,4)
		for p in [a,b,c]:
			game.player.position=Vector3(p)+Vector3(.5,0,-1.5)
			lan._capture_host()
			lan.request_block(true,p,30,4)
			await create_timer(.15).timeout
			if p==c:
				check(game.block_at(c)!=30,"third auto-merge rejected")
				lan.request_block(true,c,30,12)
				await create_timer(.15).timeout
			check(game.block_at(p)==30,"chest placed")
		check(game.chest_pair_for(a)==b and game.chest_pair_for(c)==c,"LAN pair separate")
		game.player.position=Vector3(a)+Vector3(.5,0,-1.5)
		lan._capture_host()
		game.open_storage(a,30)
		await create_timer(.2).timeout
		check(game.chest_item_buttons.size()==56 and game.open_chest_cells.has(a) and game.open_chest_cells.has(b),"LAN 56 / both lids")
		for i in range(56):
			check(lan._stock_add(1,5,64),"legal backpack stock batch")
			lan._send_stock(1)
			lan.request_chest_transfer(b,5,true,64)
			await create_timer(.10).timeout
		lan._stock_add(1,5,1);lan._send_stock(1)
		check(total()==3584,"LAN 56×64")
		lan.request_chest_transfer(a,5,true,1)
		await create_timer(.15).timeout
		check(total()==3584 and game.stock(5)==1,"LAN cap exact")
		var saved_ground:int=lan.ground_item_total
		lan.ground_item_total=STORE.MAX_GROUND_ITEMS
		lan._apply_request(1,false,a,0)
		check(game.block_at(a)==30 and total()==3584,"filled pair stays intact if ground is at capacity")
		lan.ground_item_total=saved_ground
		# Drain with one authoritative request per stack, then place 71 and race a 64 stack.
		var room:int=game.inventory_room(5)
		for i in range(ceili(float(room)/64.0)):
			await create_timer(.09).timeout
			lan.request_chest_transfer(a,5,false,64)
		check(total()+game.stock(5)==3585 and game.inventory_occupied()==20,"partial drain conserves; fixed backpack cap")
		# Reset only this synthetic fixture after conservation assertion.
		lan._chest_sync(a,[]);lan._chest_sync(b,[])
		for peer:int in lan.participants:
			if peer!=1:
				lan._chest_sync.rpc_id(peer,a,[])
				lan._chest_sync.rpc_id(peer,b,[])
		lan._stock_add(1,5,-game.stock(5));lan._send_stock(1)
		lan._stock_add(1,5,71);lan._send_stock(1)
		await create_timer(.14).timeout
		lan.request_chest_transfer(b,5,true,64)
		await create_timer(.14).timeout
		lan.request_chest_transfer(b,5,true,7)
		check(total()==71,"race stock")
		mark("race")
		check(await until(func(): return seen("guest-ready")),"guest peer ready")
		mark("go")
		lan.request_chest_transfer(a,5,false,64)
		check(await until(func(): return seen("guest-done")),"guest withdrew")
		var sum:int=total()+game.stock(5)+int(lan.inventories[guest_id].get(5,0))
		check(sum==71,"race total conservation")
		# Prepare a mixed save across physical halves directly through authoritative state sync.
		lan._chest_sync(a,[[5,64]])
		lan._chest_sync(b,[[5,7]])
		check(lan.save_now(),"mixed pair persisted")
		check(STORE.load_recovery(lan.world_path,false).get("ok",false),"validated save")
		mark("done")
		await create_timer(.5).timeout
	else:
		check(await until(func(): return seen("race") and game.chest_pair_for(a)==b),"guest pair synced")
		game.player.position=Vector3(b)+Vector3(.5,0,-1.5)
		await create_timer(.3).timeout
		game.open_storage(b,30)
		await create_timer(.2).timeout
		check(game.chest_item_buttons.size()==56 and game.chest_pair_for(c)==c,"guest shared UI")
		mark("guest-ready")
		check(await until(func():return seen("go")),"race starts")
		lan.request_chest_transfer(b,5,false,64)
		await create_timer(.4).timeout
		mark("guest-done")
		check(await until(func(): return seen("done")),"host saved")
		await create_timer(.3).timeout
	print("DOUBLE CHEST LAN ",("host" if host else "guest")," errors=",errors)
	quit(0 if errors==0 else 1)
