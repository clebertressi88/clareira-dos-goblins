extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
var game:Node3D
var errors:=0
var base:=Vector3i(8,20,8)
var second:=Vector3i(13,20,8)
var third:=Vector3i(18,20,8)
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		printerr("BED LAN FAIL: "+label)
		errors+=1
	return ok
func until(test:Callable,limit:=60.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func delay()->void: await create_timer(.25).timeout
func marker(step:String)->String: return "res://.godot/bed-"+game.lan.world_id+"-"+step
func mark(step:String)->void:
	var f:=FileAccess.open(marker(step),FileAccess.WRITE)
	f.store_string(step)
	f.close()
func seen(step:String)->bool: return FileAccess.file_exists(marker(step))
func run()->void:
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		game.craft_at_bench=true
		game.change_stock(59,27)
		game.change_stock(10,3)
		game.craft_cells.assign([59,59,59,59,59,59,59,59,59])
		check(game.craft_grid_result()==Vector2i(65,1),"solo hay preview")
		for i in range(3): check(game.craft_recipe(65),"solo hay craft")
		check(game.stock(59)==0 and game.stock(65)==3,"solo nine wheat per hay")
		game.craft_cells.assign([65,65,65,10,10,10,0,0,0])
		check(game.craft_grid_result()==Vector2i(37,1),"solo bed preview")
		check(game.craft_recipe(37) and game.stock(65)==0 and game.stock(37)==1,"solo bed consumes exact hay")
		game.change_stock(65,1)
		var hay_pos:=Vector3i(8,20,8)
		check(game.place_block(hay_pos,65) and game.stock(65)==0 and game.block_at(hay_pos)==65,"hay block placed and debited")
		check(game.dig_block(hay_pos)==65 and game.stock(65)==1,"hay recovered by mining")
		print("BED HAY SOLO ",errors)
		quit(0 if errors==0 else 1)
		return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if OS.get_environment("BED_RESTART")=="1":
		if not check(await until(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"reconnected saved world"): quit(1); return
		var expected:=base if host else second
		check(game.bed_respawn==expected and game.bed_base_for(expected)==expected,"individual spawn restored on fresh process")
		check(game.block_at(second)==77 and game.block_at(second+STORE.bed_direction(int(lan.orientations.get(second,2))))==78,"leather pair restored")
		check(game.day_clock<1200 and not game.lan_sleeping,"saved dawn and no persisted sleep vote")
		if host:
			var id:int=lan.participants.keys().filter(func(k): return k!=1)[0]
			lan._apply_survival_damage(id,100,"Fome")
			lan._apply_survival_damage(1,100,"Fome")
			check(game.player.position.distance_to(Vector3(expected))<4,"host bed after restart")
			mark("restart-death")
			check(await until(func(): return seen("restart-guest")),"guest checkpoint respawn after restart")
			var head:=expected+STORE.bed_direction(int(lan.orientations[expected]))
			var drops_before:int=lan.ground_item_total
			lan._apply_request(1,false,head,0)
			check(game.block_at(expected)==0 and game.block_at(head)==0 and lan.ground_item_total==drops_before+1,"break from head removes pair and drops one bed")
			check(game.bed_respawn==game.NO_BED_SPAWN and lan.profiles.host.bed_spawn==[],"broken checkpoint clears host")
			lan._apply_survival_damage(1,100,"Fome")
			check(game.player.position.distance_to(game.safe_spawn())<.5,"safe world fallback after destroyed bed")
		else:
			check(await until(func(): return seen("restart-death")),"death synced")
			check(game.player.position.distance_to(Vector3(second))<4,"guest bed after restart")
			mark("restart-guest")
		print("BED RESTART ",("host" if host else "guest")," errors=",errors)
		quit(0 if errors==0 else 1)
		return
	if host:
		if not check(await until(func(): return lan.ready_for_play and lan.participants.size()==3),"3 peers"): quit(1); return
		var peers:Array=[]
		for id in lan.participants:
			if id!=1: peers.append(id)
		for p in [base,second,third]:
			for x in range(-1,2):
				for z in range(-2,2):
					for y in [-1]:
						var cell:Vector3i=p+Vector3i(x,y,z)
						lan._commit_structure_rows([[cell,3 if y==-1 else 0,-1]],1,0,0)
		game.player.position=Vector3(base)+Vector3(.5,0,-1.5)
		lan._capture_host()
		lan._stock_add(1,59,54)
		lan._stock_add(1,66,3)
		lan._stock_add(1,10,9)
		lan._send_stock(1)
		lan.request_craft([59,59,59,59,59,59,59,59,59],6)
		await delay()
		check(game.stock(65)==6 and game.stock(59)==0,"nine wheat per hay")
		lan.request_craft([65,65,65,10,10,10,0,0,0],2)
		await delay()
		check(game.stock(37)==2 and game.stock(65)==0,"three hay and three planks per bed")
		lan.request_craft([66,66,66,10,10,10,0,0,0],1)
		await delay()
		check(game.stock(77)==1 and game.stock(66)==0,"rabbit hide bed recipe distinct")
		for p in [base,second,third]:
			game.player.position=Vector3(p)+Vector3(.5,0,-1.5)
			game.player.rotation.y=0
			lan._capture_host()
			lan.request_block(true,p,77 if p==second else 37)
			await delay()
			check(game.bed_base_for(p)==p and game.block_at(p)==(77 if p==second else 37),"paired bed placed correct variety")
		game.player.position=Vector3(base)+Vector3(.5,0,-1.5)
		lan._capture_host()
		game.day_clock=1300
		lan.request_bed(base)
		check(lan.sleep_votes.size()==1 and game.day_clock>=1200 and game.lan_sleeping,"host sleeps without dawn")
		mark("beds")
		if not check(await until(func(): return seen("a") and seen("b")),"guests ready"): quit(1); return
		# A local marker does not prove a pose packet has reached authority.
		# Observe both exact ENet positions before allowing either bed click.
		if not check(await until(func():
			var at_second:=false
			var at_third:=false
			for id:int in peers:
				if not lan.positions.has(id):continue
				var pos:Vector3=lan.positions[id]
				at_second=at_second or pos.distance_to(Vector3(second)+Vector3(.5,0,-1.5))<.2
				at_third=at_third or pos.distance_to(Vector3(third)+Vector3(.5,0,-1.5))<.2
			return at_second and at_third
		),"authority received both guest poses before bed requests"):quit(1);return
		mark("sleep-a")
		if not check(await until(func(): return lan.sleep_votes.size()==2),"second sleeper"): quit(1); return
		check(game.day_clock>=1200,"two of three cannot skip")
		mark("sleep-b")
		check(await until(func(): return game.day_clock<1200 and lan.sleep_votes.is_empty()),"three sleepers skip")
		check(not game.lan_sleeping,"host woke")
		check(lan.save_now(),"save")
		var save:Dictionary=STORE.load_recovery(lan.world_path,false).get("data",{})
		check(save.get("profiles",{}).get("host",{}).get("bed_spawn",[])==[8.0,20.0,8.0],"host saved checkpoint")
		check(save.get("day_clock",1300)<1200,"day saved")
		for id in peers:
			var profile:Dictionary=save.get("profiles",{}).get(lan.participants[id],{})
			check(profile.get("bed_spawn",[]).size()==3,"guest checkpoint persisted")
		# Host authoritative remote death at bed, and one-bed-only removal.
		for id in peers:
			lan._apply_survival_damage(id,100,"Fome")
		await delay()
		for id in peers:
			var row:Array=lan.profiles[lan.participants[id]].bed_spawn
			var pos:Vector3=lan.positions[id]
			check(pos.distance_to(Vector3(row[0],row[1],row[2]))<4.0,"guest respawn by bed")
		mark("death")
		check(await until(func(): return seen("dead-a") and seen("dead-b")),"guest actual death position")
		# New night: host and A sleep; B disconnects and remaining unanimity advances dawn.
		game.day_clock=1300
		lan.request_bed(base)
		mark("second-night")
		check(await until(func(): return lan.sleep_votes.size()==2),"two waiting")
		# Do not release B until A has observed the actual sleeping state
		# locally; otherwise B can leave and dawn can wake A between polls.
		if not check(await until(func(): return seen("second-sleep-a")),"guest observed waiting asleep"): quit(1); return
		mark("leave-b")
		check(await until(func(): return lan.participants.size()==2 and game.day_clock<1200),"remaining sleepers after disconnect")
		mark("done")
		# Keep the host connected until A observes the real replicated wake.
		if not check(await until(func(): return seen("second-wake-a")),"guest observed wake and dawn"): quit(1); return
		await delay()
	else:
		var label:=OS.get_environment("BED_GUEST")
		var p:=second if label=="a" else third
		if not check(await until(func(): return lan.ready_for_play and seen("beds") and game.bed_base_for(p)==p),"synced bed"): quit(1); return
		check(game.block_at(p)==(77 if label=="a" else 37),"guest sees correct bed variety")
		# Intentionally delay one guest's first outbound pose during the
		# test. RPC reach/safety remains untouched; host waits for the packet.
		if label=="a":
			lan.set_process(false)
			create_timer(1.0).timeout.connect(func():lan.set_process(true))
		game.player.position=Vector3(p)+Vector3(.5,0,-1.5)
		await delay()
		mark(label)
		if not check(await until(func(): return seen("sleep-"+label)),"sleep order"): quit(1); return
		lan.request_bed(p)
		check(await until(func(): return game.bed_respawn==p),"guest checkpoint")
		check(await until(func(): return game.day_clock<1200 and not game.lan_sleeping),"guest dawn synced")
		check(await until(func(): return seen("death")),"death stage")
		check(game.player.position.distance_to(Vector3(p))<4,"guest received death spawn")
		mark("dead-"+label)
		check(await until(func(): return seen("second-night")),"second night")
		if label=="a":
			lan.request_bed(p)
			if not check(await until(func(): return game.lan_sleeping),"waiting asleep"): quit(1); return
			mark("second-sleep-a")
			if not check(await until(func(): return seen("done") and lan.ready_for_play and not game.lan_sleeping and game.day_clock<1200),"wake after other disconnect"): quit(1); return
			mark("second-wake-a")
		else:
			check(await until(func(): return seen("leave-b")),"leave stage")
			lan.multiplayer.multiplayer_peer.close()
		await delay()
	print("BED LAN ",("host" if host else "guest")," errors=",errors)
	quit(0 if errors==0 else 1)

