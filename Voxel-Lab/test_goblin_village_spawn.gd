extends SceneTree
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("GOBLIN VILLAGE FAIL: "+why);quit(1)
	return ok
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.lan.set_physics_process(false)
	if not check(g.terrain_generation==4 and g.lan.ready_for_play,"actual profile4 host"):return
	var plan:Dictionary={}
	for z in range(-2,3):
		for x in range(-2,3):
			plan=g.village_plan(Vector2i(x,z))
			if not plan.is_empty():break
		if not plan.is_empty():break
	if not check(not plan.is_empty(),"generated village"):return
	var center:Vector2i=plan.center
	g.player.position=Vector3(center.x+.5,g.height_at(center.x,center.y)+1.04,center.y+.5)
	g.ensure_near(g.player.position)
	while not g.stream_queue.is_empty():
		var key:Vector2i=g.stream_queue.pop_front()
		g.build_sector(key)
	var safety:Dictionary=g.goblin_spawn_safety()
	var road:=Vector3i.ZERO
	var found:=false
	for p:Vector2i in plan.paths:
		if int(plan.paths[p])==g.height_at(p.x,p.y):
			road=Vector3i(p.x,plan.paths[p],p.y)
			found=true
			break
	if not check(found and g.block_at(road)==g.STONE and not g.changes.has(road) and g.goblin_spawn_near_build(road,safety.built),"generated unedited road protected as construction"):return
	for i in range(12):
		var pos:Vector3=g.goblin_spawn()
		if not check(pos.is_finite(),"safe outside-village spawn exists"):return
		var ground:Vector3i=g.goblin_step_cell(pos)
		if not check(not g.goblin_spawn_near_build(ground,safety.built),"all samples avoid generated village buffer"):return
	print("GOBLIN VILLAGE OK generated roads/houses safe, 12 samples outside")
	quit(0)
