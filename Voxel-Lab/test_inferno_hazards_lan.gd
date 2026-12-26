extends SceneTree
const SEEDS=preload("res://world_seeds.gd")
const SEED:=1705441059
var checks:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,s:String)->bool:
	if not ok:printerr("INFERNO HAZARDS LAN FAIL: "+s);quit(1)
	else:checks+=1;print("INFERNO HAZARDS LAN PASS: "+s)
	return ok
func until(c:Callable,seconds:float=30.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if c.call():return true
		await create_timer(.1).timeout
	return c.call()
func charcoal(l:Node)->int:
	var result:=0
	for r:Dictionary in l.ground_drops.values():
		if int(r["kind"])==36:result+=int(r["amount"])
	return result
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host-inferno"
	var resume:=args.has("resume")
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	var g:Node=current_scene
	g.set_physics_process(false)
	var l:Node=g.lan
	l.set_physics_process(false)
	if not host:
		if not ck(await until(func():return l.ready_for_play),"native ENet descriptor received"):return
	if not ck(g.terrain_generation==11 and g.terrain_seed==SEED,"same real profile and seed"):return
	var cell:=Vector3i.ZERO
	for x:int in range(-70,71):
		for z:int in range(-70,71):
			if g.inferno_lava_cell(Vector3i(x,-3,z)) and (cell==Vector3i.ZERO or Vector2(x,z).length()<Vector2(cell.x,cell.z).length()):cell=Vector3i(x,-3,z)
	if not ck(cell!=Vector3i.ZERO,"agreed natural lava") :return
	var pos:=Vector3(cell)+Vector3(.5,.2,.5)
	var dry:Vector3=g.safe_spawn()
	if host:
		var m:Node=g.mob_manager
		g.goblin.position=dry+Vector3.RIGHT*4
		g.goblin.visible=true
		for id:int in m.creatures.keys():m.remove_creature(id)
		var brasa:Node=m.create_creature("ember",dry+Vector3.RIGHT*6)
		var id:=int(brasa.get_meta("creature_id"))
		if resume and not ck(charcoal(l)==1,"one saved charcoal restored after restart"):return
		var ready:=FileAccess.open("res://.godot/inferno-hazard-lan-ready-"+("resume" if resume else "fresh"),FileAccess.WRITE)
		ready.store_string(l.world_id);ready.close()
		if not ck(await until(func():return l.participants.size()==2),"authenticated remote guest"):return
		var guest:=0
		for pid:int in l.participants:
			if pid!=1:guest=pid
		if not resume:
			if not ck(await until(func():return l.positions[guest].distance_to(pos)<.4),"accepted guest pose in lava"):return
			if not ck(await until(func():return int(l.profiles[l.participants[guest]]["health"])<100),"host applies guest lava damage"):return
			if not ck(g.lan_mob_hit(id,20,dry) and g.lan_mob_hit(id,20,dry) and not g.lan_mob_hit(id,20,dry) and charcoal(l)==1,"host lethal transition creates one charcoal"):return
		if not ck(l.save_now(),"authoritative Inferno save"):return
		if not ck(await until(func():return l.participants.size()==1),"guest disconnect"):return
		if not ck(l.save_now(),"authoritative disconnect save"):return
		print("INFERNO HAZARDS LAN HOST OK: ",checks," checks")
	else:
		if not ck(await until(func():return is_instance_valid(g.goblin) and g.goblin.name=="GoblinEsqueleto" and g.mob_manager.creatures.size()>0),"both Inferno mob models synchronized"):return
		if not resume:
			g.player.position=pos;g.player.velocity=Vector3.ZERO;g.ensure_near(pos)
			if not ck(await until(func():return g.health<100),"real remote damage event updates guest HP"):return
			if not ck(await until(func():return g.mob_manager.creatures.is_empty()),"host defeat synchronized"):return
			g.player.position=dry+Vector3.LEFT*2
		if not ck(not FileAccess.file_exists(SEEDS.path_for(SEED,true,11)),"guest does not write authority save"):return
		await create_timer(.6).timeout
		print("INFERNO HAZARDS LAN GUEST OK: ",checks," checks")
		g.set_process(false)
		for audio in g.game_sfx.local_players+g.game_sfx.world_players:
			audio.stop()
		await create_timer(.2).timeout
		g.leave_lan_session(false)
		await create_timer(1.0).timeout
	quit(0)
