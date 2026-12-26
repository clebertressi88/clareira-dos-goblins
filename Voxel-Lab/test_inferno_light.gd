extends SceneTree
var errors:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,why:String)->void:
	if not ok: errors+=1; printerr("INFERNO LIGHT FAIL: "+why)
func until(fn:Callable)->bool:
	for i in range(300):
		if fn.call():return true
		await create_timer(.1).timeout
	return fn.call()
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	var normal:=args.has("--classico")
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	if g.lan_mode:
		if g.lan.hosting:
			var ready:=FileAccess.open("res://.godot/inferno-light-host-ready",FileAccess.WRITE)
			ready.store_string("ready");ready.close()
		ck(await until(func():return g.lan.ready_for_play and (g.lan.participants.size()==2 if g.lan.hosting else g.lan.avatars.has(1))),"real LAN admission")
	g.apply_daylight()
	var e:Environment=g.day_environment
	var lava=g.lava_material
	var orig_seed:int=g.terrain_seed
	var orig_changes:Dictionary=g.changes.duplicate(true)
	if normal:
		ck(g.terrain_generation==1,"classic profile")
		g.day_clock=0.0
		g._render_daylight(0.0)
		ck(is_equal_approx(e.ambient_light_energy,.045) and is_zero_approx(g.day_sun.light_energy),"normal cavern dark unchanged")
		g.day_clock=g.DAY_SECONDS*.45
		g._render_daylight(1.0)
		ck(is_equal_approx(e.ambient_light_energy,lerpf(.18,.75,g.daylight_factor(g.day_clock))),"normal sky unchanged")
	else:
		ck(g.terrain_generation==11 and g.terrain_seed==987654,"Inferno actual profile and seed")
		for exposure in [0.0,.5,1.0]:
			g._render_daylight(exposure)
			ck(is_equal_approx(e.ambient_light_energy,.24),"ambient .24")
			ck(e.ambient_light_color==Color("#b66a4f") and e.background_color==Color("#261011") and e.fog_light_color==Color("#321824"),"warm ambient and dark fog unchanged")
			ck(is_zero_approx(g.day_sun.light_energy),"no sun")
	ck(g.lava_material==lava and g.terrain_seed==orig_seed and g.changes==orig_changes,"no shader, map or save change")
	var started:=Time.get_ticks_usec()
	for i in range(20000):g._render_daylight(0.0)
	print("INFERNO LIGHT render 20000 calls us=",Time.get_ticks_usec()-started," errors=",errors," role=",("normal" if normal else ("host" if g.lan_mode and g.lan.hosting else ("guest" if g.lan_mode else "solo"))))
	if g.lan_mode:
		if g.lan.hosting:await create_timer(2.0).timeout
		else:await create_timer(.6).timeout
		g.leave_lan_session(false)
		await create_timer(.5).timeout
	quit(0 if errors==0 else 1)
