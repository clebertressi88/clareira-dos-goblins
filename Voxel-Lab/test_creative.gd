extends SceneTree
var game:Node3D
var errors:=0
const CELL:=Vector3i(8,20,8)
func _initialize()->void:run.call_deferred()
func check(value:bool,label:String)->bool:
	if not value:errors+=1;printerr("CREATIVE FAIL ",label)
	return value
func wait_for(test:Callable)->bool:
	for i in range(450):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func marker(step:String)->String:return "res://.godot/creative-"+game.lan.world_id+"-"+step
func mark(step:String)->void:
	var f:=FileAccess.open(marker(step),FileAccess.WRITE)
	f.store_string(step);f.close()
func seen(step:String)->bool:return FileAccess.file_exists(marker(step))
func run()->void:
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		game.player.position=Vector3(8.5,20,5.5)
		var stock:int=game.stock(3)
		var slots:Array=Array(game.slot_items).duplicate()
		check(not game.creative_solo_edit(CELL,true,3),"survival denies")
		check(game.execute_command("/gamemode creative")=="" and game.creative_mode,"solo command")
		check(game.creative_solo_edit(CELL,true,3) and game.block_at(CELL)==3 and game.stock(3)==stock,"free placement")
		check(game.creative_solo_edit(CELL,false,3) and game.block_at(CELL)==0 and game.stock(3)==stock,"instant no stock")
		var hp:int=game.health
		game.apply_damage(50)
		check(game.health==hp,"damage denied")
		game.creative_palette_show(true)
		check(game.creative_palette.visible,"palette")
		game.creative_palette_show(false)
		await create_timer(.5).timeout
		var event:=InputEventKey.new()
		event.keycode=KEY_SPACE
		event.physical_keycode=KEY_SPACE
		event.pressed=true
		game._unhandled_input(event)
		game._unhandled_input(event)
		check(game.creative_flying,"double space toggles fly")
		check(game.creative_flight_velocity(Vector3.FORWARD,true,false).y==6.0,"space ascends")
		check(game.creative_flight_velocity(Vector3.FORWARD,false,true).y==-6.0,"shift descends")
		check(game.execute_command("/gamemode survival")=="" and not game.creative_mode and not game.creative_flying,"return to survival")
		check(Array(game.slot_items)==slots and game.stock(3)==stock,"slots preserved")
		check(game.position_is_clear(game.player.position) and game.has_support(game.player.position),"safe landing")
		print("CREATIVE SOLO errors=",errors);quit(0 if errors==0 else 1);return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if host:
		if not check(await wait_for(func():return lan.ready_for_play and lan.participants.size()==2),"two peers"):quit(1);return
		var id:int=lan.participants.keys().filter(func(k):return k!=1)[0]
		if not check(await wait_for(func():return seen("guest-ready") and lan.positions[id].distance_to(Vector3(8.5,20,5.5))<.2),"guest position"):quit(1);return
		check(not lan._apply_creative_edit(id,CELL,true,3),"unauthorized edit denied")
		check(lan.admin_creative_mode(true,"id:"+str(id))=="" and lan.is_creative(id),"host grants")
		check(not lan._apply_creative_edit(id,CELL,true,game.ITEM_IRON_PICK),"host rejects non-block catalog item")
		check(await wait_for(func():return seen("guest-placed") and game.block_at(CELL)==3),"guest free placement synced")
		check(await wait_for(func():return seen("guest-broke") and game.block_at(CELL)==0),"guest instant break synced")
		check(lan.admin_creative_mode(false,"id:"+str(id))=="" and not lan.is_creative(id),"host revokes")
		check(await wait_for(func():return seen("guest-revoked")),"guest returned")
		check(not lan._apply_creative_edit(id,CELL,true,3),"revoked denies")
	else:
		if not check(await wait_for(func():return lan.ready_for_play),"synced"):quit(1);return
		game.player.position=Vector3(8.5,20,5.5)
		var stock:int=game.stock(3)
		check(game.execute_command("/gamemode creative")!="" and not game.creative_mode,"guest cannot grant")
		mark("guest-ready")
		if not check(await wait_for(func():return game.creative_mode),"granted via host"):quit(1);return
		game.creative_palette_show(true)
		check(game.creative_assign_item(game.STONE,4) and game.hotbar.item_ids[3]==game.STONE,"guest catalog slot")
		game.creative_palette_show(false)
		await create_timer(.5).timeout
		lan.request_creative_edit(CELL,true,game.creative_kind)
		check(await wait_for(func():return game.block_at(CELL)==3),"place confirmed")
		check(game.stock(3)==stock,"no stock change")
		mark("guest-placed")
		await create_timer(.4).timeout
		lan.request_creative_edit(CELL,false,3)
		check(await wait_for(func():return game.block_at(CELL)==0),"break confirmed")
		check(game.stock(3)==stock,"no stock from break")
		mark("guest-broke")
		check(await wait_for(func():return not game.creative_mode),"revoke received")
		check(game.position_is_clear(game.player.position) and game.has_support(game.player.position),"safe guest landing")
		check(not game.hotbar.creative_display and game.stock(3)==stock,"guest inventory restored")
		mark("guest-revoked")
	print("CREATIVE LAN ",("host" if host else "guest")," errors=",errors)
	quit(0 if errors==0 else 1)
