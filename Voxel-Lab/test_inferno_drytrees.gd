extends SceneTree
const I=preload("res://inferno_generator.gd")
const SEEDS=preload("res://world_seeds.gd")
const SOLO=preload("res://solo_store.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,why:String)->void:
	if not ok:errors+=1;printerr("DRY TREES FAIL: "+why)
func until(fn:Callable)->bool:
	for i in range(350):
		if fn.call():return true
		await create_timer(.1).timeout
	return fn.call()
func connected(cells:Array[Vector3i])->bool:
	if cells.is_empty():return false
	var seen:Dictionary={cells[0]:true}
	for i in range(cells.size()):
		for p:Vector3i in cells:
			if seen.has(p):continue
			for n:Vector3i in [Vector3i.UP,Vector3i.DOWN,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
				if seen.has(p+n):seen[p]=true;break
	return seen.size()==cells.size()
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		var begun:=Time.get_ticks_usec()
		var found:=0
		for seed:int in [1,987654,2147483647]:
			for x in range(-192,193,3):
				for z in range(-192,193,3):
					var c:=I.describe_column(x,z,seed)
					if not I.tree_site(x,z,seed,c):continue
					var cells:=I.dry_tree_cells(Vector2i(x,z),c.x+1,seed)
					ck(cells==I.dry_tree_cells(Vector2i(x,z),c.x+1,seed),"pure deterministic")
					if cells.is_empty():continue
					found+=1;ck(connected(cells) and cells.size()<=13 and cells.size()>=3,"face-connected wood, bounded shape")
					for p:Vector3i in cells:ck(I.block_at(p.x,p.y,p.z,seed)==I.AIR,"no overwritten rock or fluid")
		ck(found>30,"sampled natural tree sites")
		print("DRY TREES PURE count=",found," elapsed_us=",Time.get_ticks_usec()-begun," errors=",errors);quit(0 if errors==0 else 1);return
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	if g.lan_mode:
		if g.lan.hosting:
			var f:=FileAccess.open("res://.godot/drytree-ready-"+("resume" if args.has("resume") else "fresh"),FileAccess.WRITE)
			f.store_string("ready");f.close()
		ck(await until(func():return g.lan.ready_for_play and (g.lan.participants.size()==2 if g.lan.hosting else g.lan.avatars.has(1))),"real LAN")
	var profile:int=g.terrain_generation
	var shapes:Array=[]
	g.ensure_dynamic_tree(Vector2i(0,0))
	g.ensure_dynamic_tree(Vector2i(-1,0))
	var origins:Array=g.tree_records.keys();origins.sort()
	for origin:Vector2i in origins:
		if g.planted_origins.has(origin):continue
		var rec:Dictionary=g.tree_records[origin]
		shapes.append([origin,rec["trunks"],rec["leaves"]])
		if profile==12:
			ck(rec["leaves"].is_empty() and connected(rec["trunks"]),"dry tree no leaves")
			for p:Vector3i in rec["trunks"]:ck(g.feature_blocks[p]==g.WOOD and g.trunk_tree_owner[p]==origin,"ordinary wood yield and ownership")
		else:ck(not rec["leaves"].is_empty(),"legacy keeps leaves")
	ck(not shapes.is_empty(),"loaded natural trees")
	print("DRY TREES FINGERPRINT profile=",profile," trees=",shapes.size()," hash=",hash(shapes))
	var starter:Array=[]
	for origin:Vector2i in [Vector2i(-6,5),Vector2i(8,6)]:
		ck(g.tree_records.has(origin),"starter wood present")
		if g.tree_records.has(origin):
			var r:Dictionary=g.tree_records[origin]
			starter.append([origin,r["trunks"],r["leaves"]])
	print("DRY TREES STARTER ",hash(starter))
	var original:=SEEDS.path_for(g.terrain_seed,g.lan_mode,11)
	var candidate:=SEEDS.path_for(g.terrain_seed,g.lan_mode,12)
	ck(original!=candidate,"separate world save paths")
	if profile==12:
		ck(g.inferno_active() and g.day_environment.ambient_light_energy>=.23,"Inferno hazards/light unchanged")
		if not g.lan_mode:ck(g.active_save_path()==candidate and g.save_lab(),"solo profile 12 save")
		elif g.lan.hosting:ck(g.lan.world_path==candidate and g.lan.save_now(),"host profile 12 save")
		else:ck(not SEEDS.exists(candidate),"guest never saves world")
	print("DRY TREES WORLD profile=",profile," errors=",errors," role=",("host" if g.lan_mode and g.lan.hosting else ("guest" if g.lan_mode else "solo")))
	if g.lan_mode:
		if g.lan.hosting:await create_timer(2.0).timeout
		else:await create_timer(.6).timeout
		g.leave_lan_session(false);await create_timer(.5).timeout
	quit(0 if errors==0 else 1)
