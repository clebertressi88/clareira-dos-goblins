extends SceneTree
func _initialize()->void: run.call_deferred()
func count(manager:Node3D,kind:String)->int:
	var c:=0
	for e:Dictionary in manager.creatures.values():
		if e["species"]==kind:c+=1
	return c
func check(ok:bool,why:String)->bool:
	if not ok: printerr("WOLF POPULATION FAIL: "+why);quit(1)
	return ok
func run()->void:
	var g:Node3D=load("res://lab.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await physics_frame
	g.set_physics_process(false)
	var manager:Node3D=g.mob_manager
	# Search real spawn sites using the game terrain. Day and night should each
	# produce wolves without ever exceeding the global cap or reaping rabbits.
	for id:int in manager.creatures.keys():manager.remove_creature(id)
	await process_frame
	g.day_clock=200.0
	var origin:Vector3=g.player.position
	var day_wolf:=false
	for i in range(60):
		manager.clock=float(i*10)
		manager.fill_population_at(origin)
		if not check(manager.creatures.size()<=4 and count(manager,"rabbit")<=3 and count(manager,"wolf")<=1,"day cap and reserved slot"):return
		if count(manager,"wolf")==1:day_wolf=true
		if manager.creatures.size()==4:break
	if not check(day_wolf,"spawn a real wolf in daylight"):return
	for id:int in manager.creatures.keys():manager.remove_creature(id)
	await process_frame
	g.day_clock=1300.0
	var night_wolf:=false
	for i in range(60):
		manager.clock=float(i*10)
		manager.fill_population_at(origin)
		if not check(manager.creatures.size()<=4 and count(manager,"rabbit")<=3 and count(manager,"wolf")<=2,"night cap and reserved slot"):return
		if count(manager,"wolf")>0:night_wolf=true
		if manager.creatures.size()==4:break
	if not check(night_wolf,"spawn a real wolf at night"):return
	# No culling a visible/near rabbit merely because time changed.
	var before:Array=manager.creatures.keys()
	g.day_clock=200.0
	manager.fill_population_at(origin)
	for id:int in before:
		if not check(manager.creatures.has(id),"dawn preserves existing creatures"):return
	print("WOLF POPULATION OK: actual daylight and night wolf spawn; global cap four; no time-based reaping")
	quit(0)
