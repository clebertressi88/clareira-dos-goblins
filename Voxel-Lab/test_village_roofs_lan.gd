extends SceneTree
const V=preload("res://village_generator.gd")
const SEEDS=preload("res://world_seeds.gd")
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const SEED:=324553
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("VILLAGE ROOF LAN FAIL: "+msg);quit(1)
	return ok
func wait_for(test:Callable,seconds:float=45.0)->bool:
	for i in range(ceili(seconds*10)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func find_village(g:Node)->Dictionary:
	for x in range(-5,6):
		for z in range(-5,6):
			var plan:Dictionary=g.village_plan(Vector2i(x,z))
			if not plan.is_empty():return plan
	return {}
func marker(name:String)->String:return "res://.godot/village-roof-"+name
func mark(name:String)->void:
	var f:=FileAccess.open(marker(name),FileAccess.WRITE)
	f.store_string("ready");f.close()
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	var host:bool=args[0]=="--lan-host-seed-v4"
	var resume:bool="resume" in args
	var tag:="resume" if resume else "fresh"
	root.set_meta("reino_return_solo_args",PackedStringArray(["--world-seed-v4","178248"]))
	change_scene_to_file("res://lab.tscn");await scene_changed
	var g:Node=current_scene
	g.set_physics_process(false)
	var l:Node=g.lan
	if not host:
		if not check(g.terrain_generation==0 and await wait_for(func():return l.ready_for_play),"guest waits for real descriptor"):return
	if not check(g.terrain_generation==8 and g.terrain_seed==SEED and l.terrain_generation==8 and l.terrain_seed==SEED and l.ready_for_play,"profile8 and seed are authoritative"):return
	var plan:=find_village(g)
	if not check(not plan.is_empty() and plan.roof_turns.size()>0,"same natural roofs"):return
	var h:Dictionary=plan.houses[0]
	var a:=V.cell(h.center,int(h.roof[h.center][0]))
	var neighbor:Vector2i=h.center-h.right
	var b:=V.cell(neighbor,int(h.roof[neighbor][0]))
	var turn_a:int=plan.roof_turns[a];var turn_b:int=plan.roof_turns[b]
	if not check(posmod(turn_a+2,4)==turn_b and g.block_at(b)==49 and g.village_roof_turn(b)==turn_b,"roof geometry deterministic, opposite slopes"):return
	if not check((g.block_at(a)==0 and g.changes.has(a)) if resume else (g.block_at(a)==49 and g.village_roof_turn(a)==turn_a and not g.changes.has(a)),"fresh generated roof or exact persisted removal"):return
	print("VILLAGE ROOF LAN FINGERPRINT ",hash(plan.blocks)," ",hash(plan.roof_turns)," ",a," ",b," world=",l.world_id)
	if host:
		var path:=SEEDS.path_for(SEED,true,8)
		if not check(l.world_path==path and l.save_now(),"host dedicated profile8 save"):return
		g.player.position=Vector3(a)+Vector3(.5,1.05,.5)
		g.ensure_near(g.player.position)
		g.selected=1
		mark(tag+"-ready")
		if not check(await wait_for(func():return FileAccess.file_exists(marker(tag+"-guest-seen")) and l.participants.size()==2),"guest sees fresh/loaded roofs"):return
		if not resume:
			var serial:int=l.request_mining_begin(a,0)
			await create_timer(.65).timeout
			l.request_mining_finish(a,0,serial)
			if not check(await wait_for(func():return g.block_at(a)==0) and g.block_at(b)==49,"host timed break removes only target roof"):return
			var count:=0
			for drop:Dictionary in l.ground_drops.values():
				if int(drop.kind)==49:count+=int(drop.amount)
			if not check(count==1,"one roof loot") :return
		if not check(l.save_now(),"host saves removal"):return
		var data:Dictionary=STORE.read_valid(path,false,8,SEED)
		if not check(not data.is_empty() and STORE.read_valid(path,false,7,SEED).is_empty() and STORE.read_valid(path,false,8,SEED+1).is_empty(),"profile8 save locked to version/seed"):return
		mark(tag+"-broken")
		if not check(await wait_for(func():return l.participants.size()==1),"guest saw exact edit and left"):return
		g.leave_lan_session(true);await scene_changed
		if not check(not FileAccess.file_exists(SEEDS.path_for(SEED,true,7)) and not FileAccess.file_exists(LAN.HOST_SAVE),"legacy host saves untouched"):return
		print("VILLAGE ROOF LAN HOST OK")
	else:
		mark(tag+"-guest-seen")
		if not check(await wait_for(func():return FileAccess.file_exists(marker(tag+"-broken")) and g.block_at(a)==0 and g.changes.has(a)) and g.block_at(b)==49 and g.village_roof_turn(b)==turn_b,"guest sees exact authoritative roof removal"):return
		g.leave_lan_session(true);await scene_changed
		if not check(not FileAccess.file_exists(SEEDS.path_for(SEED,true,8)),"guest never saves host world"):return
		print("VILLAGE ROOF LAN GUEST OK")
	quit(0)
