extends SceneTree
var game:Node3D
var errors:=0
const BASE:=Vector3i(8,20,8)
const SECOND:=Vector3i(13,20,8)
const PITCH:=-.36
const YAW:=.42
func _initialize()->void: run.call_deferred()
func check(condition:bool,label:String)->bool:
	if not condition:
		errors+=1
		printerr("SLEEP VISUAL FAIL: "+label)
	return condition
func until(test:Callable,limit:=45.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func marker(step:String)->String: return "res://.godot/sleep-visual-"+game.lan.world_id+"-"+step
func mark(step:String)->void:
	var f:=FileAccess.open(marker(step),FileAccess.WRITE)
	f.store_string(step)
	f.close()
func seen(step:String)->bool: return FileAccess.file_exists(marker(step))
func pose()->void:
	game.look_pitch=PITCH
	game.camera.rotation.x=PITCH
	game.player.rotation.y=YAW
func animate(n:int)->void:
	for i in range(n): game._process(.1)
func sleeping_view(label:String)->void:
	var pose_before:Vector3=game.player.position
	animate(1)
	check(game.sleep_overlay.visible and game.sleep_overlay.color.a>0.0 and game.sleep_overlay.color.a<.72,label+" gradual veil")
	check(game.camera.rotation.x>PITCH and game.camera.rotation.x<1.52,label+" gradual upward view")
	animate(4)
	check(is_equal_approx(game.camera.rotation.x,1.52) and is_equal_approx(game.sleep_overlay.color.a,.72),label+" upward and partially dark")
	check(is_equal_approx(game.look_pitch,PITCH) and is_equal_approx(game.player.rotation.y,YAW) and game.player.position==pose_before,label+" canonical aim/body unchanged")
	check(game.sleep_overlay.mouse_filter==Control.MOUSE_FILTER_IGNORE and game.sleep_overlay.get_index()<game.hud.get_index(),label+" no UI/input obstruction")
	check(game.sleep_overlay.get_parent().get_children().filter(func(n):return n.name=="SleepView").size()==1,label+" one overlay")
func awake_view(label:String)->void:
	animate(5)
	check(not game.sleep_overlay.visible and is_zero_approx(game.sleep_overlay.color.a) and is_zero_approx(game.sleep_visual_blend),label+" veil cleared")
	check(is_equal_approx(game.camera.rotation.x,PITCH) and is_equal_approx(game.player.rotation.y,YAW),label+" original look restored")
func prepare_floor(p:Vector3i)->void:
	for x in range(-1,2):
		for z in range(-2,2):
			var cell:Vector3i=p+Vector3i(x,-1,z)
			if game.lan_mode: game.lan._commit_structure_rows([[cell,3,-1]],1,0,0)
			else:
				game.changes[cell]=3
				game.changes[cell+Vector3i.UP]=0
				game.changes[cell+Vector3i.UP*2]=0
func run()->void:
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		prepare_floor(BASE)
		game.change_stock(37,1)
		game.player.position=Vector3(BASE)+Vector3(.5,0,-1.5)
		game.player.rotation.y=0.0
		check(game.place_block(BASE,37),"solo bed")
		pose()
		game.day_clock=300
		check(game.set_bed_spawn(BASE) and game.day_clock==300 and not game.sleep_overlay.visible,"daytime checkpoint has no sleep veil")
		game.day_clock=1300
		check(game.set_bed_spawn(BASE) and game.day_clock==0.0 and not game.lan_sleeping,"solo dawn remains immediate")
		sleeping_view("solo night")
		animate(13)
		awake_view("solo recovered")
		game.day_clock=1300
		check(game.set_bed_spawn(BASE),"solo rest again")
		animate(2)
		var click:=InputEventKey.new()
		click.pressed=true
		click.keycode=KEY_E
		game._unhandled_input(click)
		check(game.inventory_open,"solo input still opens menu")
		awake_view("solo cancelled")
		game.set_inventory(false)
		game.day_clock=1300
		game.set_bed_spawn(BASE)
		animate(2)
		game.apply_damage(1,"Teste")
		awake_view("solo damage")
		check(game.bed_respawn==BASE,"solo checkpoint unchanged")
		print("SLEEP VISUAL SOLO errors=",errors)
		quit(0 if errors==0 else 1)
		return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if host:
		if not check(await until(func(): return lan.ready_for_play and lan.participants.size()==2),"actual two peers"): quit(1); return
		var id:int=lan.participants.keys().filter(func(k):return k!=1)[0]
		lan._stock_add(1,37,2)
		lan._send_stock(1)
		for p in [BASE,SECOND]:
			prepare_floor(p)
			game.player.position=Vector3(p)+Vector3(.5,0,-1.5)
			game.player.rotation.y=0.0
			lan._capture_host()
			lan.request_block(true,p,37)
			check(game.bed_base_for(p)==p,"LAN bed placement")
			await create_timer(.3).timeout
		game.player.position=Vector3(BASE)+Vector3(.5,0,-1.5)
		pose()
		lan._capture_host()
		game.day_clock=1300
		lan.request_bed(BASE)
		check(game.lan_sleeping and lan.sleep_votes.size()==1,"host alone waits")
		sleeping_view("host waiting")
		check(lan.profiles.host.pose[4]==PITCH,"host saved canonical pitch")
		# Mouse click wakes without also mining/placing.
		var click:=InputEventMouseButton.new()
		click.pressed=true
		click.button_index=MOUSE_BUTTON_LEFT
		game._unhandled_input(click)
		check(not game.lan_sleeping and lan.sleep_votes.is_empty(),"mouse wake vote")
		awake_view("host cancelled")
		mark("beds")
		if not check(await until(func():return seen("guest-sleep")),"guest waiting view"): quit(1); return
		check(lan.sleep_votes.size()==1 and lan.sleep_votes.has(id),"guest sleep vote")
		lan._apply_survival_damage(id,1,"Teste")
		if not check(await until(func():return seen("guest-damage")),"guest damage wake visual"): quit(1); return
		check(lan.sleep_votes.is_empty(),"damage removes vote")
		mark("guest-sleep-again")
		if not check(await until(func():return seen("guest-second-sleep")),"guest waits again"): quit(1);return
		lan.request_bed(BASE)
		check(game.day_clock==0.0 and lan.sleep_votes.is_empty() and not game.lan_sleeping,"unanimity remains immediate")
		awake_view("host dawn")
		if not check(await until(func():return seen("guest-dawn")),"guest dawn view cleared"):quit(1);return
		game.day_clock=1300
		mark("disconnect-night")
		if not check(await until(func():return seen("guest-third-sleep")),"guest sleeping before transport close"):quit(1);return
		mark("disconnect")
		lan.set_process(false)
		lan.multiplayer.multiplayer_peer.close()
		await create_timer(.2).timeout
	else:
		if not check(await until(func():return lan.ready_for_play and seen("beds") and game.bed_base_for(SECOND)==SECOND and game.day_clock>=1200),"bed and night sync"):quit(1);return
		game.player.position=Vector3(SECOND)+Vector3(.5,0,-1.5)
		pose()
		await create_timer(.5).timeout
		lan.request_bed(SECOND)
		if not check(await until(func():return game.lan_sleeping),"guest accepted sleep"):quit(1);return
		sleeping_view("guest waiting")
		mark("guest-sleep")
		check(await until(func():return not game.lan_sleeping),"guest wakes from damage")
		awake_view("guest damaged")
		mark("guest-damage")
		check(await until(func():return seen("guest-sleep-again")),"second night signal")
		lan.request_bed(SECOND)
		check(await until(func():return game.lan_sleeping),"guest second sleep")
		sleeping_view("guest second wait")
		mark("guest-second-sleep")
		check(await until(func():return not game.lan_sleeping and game.day_clock<1200),"guest dawn from host consensus")
		awake_view("guest morning")
		mark("guest-dawn")
		check(await until(func():return seen("disconnect-night") and game.day_clock>=1200),"third night signal")
		lan.request_bed(SECOND)
		check(await until(func():return game.lan_sleeping),"guest sleeping before disconnect")
		sleeping_view("guest third wait")
		mark("guest-third-sleep")
		check(await until(func():return game.lan_disconnected),"actual ENet disconnect")
		awake_view("guest disconnected")
		check(game.lan_disconnected and not game.lan_sleeping and game.menu_open,"disconnect lobby unobstructed")
	print("SLEEP VISUAL LAN ",("host" if host else "guest")," errors=",errors)
	quit(0 if errors==0 else 1)
