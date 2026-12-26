extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var prefix:String
var views:Array[SubViewport]=[]
var sequence:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:errors+=1;printerr("STEP FAIL: "+msg)
	else:print("STEP OK: "+msg)
func settle(g:Node)->void:
	for i in range(8):
		await physics_frame
		g.player.velocity=Vector3(0,-.3,0)
		g.move_player_with_step(1.0/60.0,false)
func field(g:Node,z:int,kind:int,ceiling:bool=false)->void:
	for x in range(-2,9):
		for dz in range(-1,2):
			g.changes[Vector3i(x,19,z+dz)]=3
			for y in [20,21,22,23]:g.changes[Vector3i(x,y,z+dz)]=0
	var p:=Vector3i(2,20,z)
	g.changes[p]=kind
	if ceiling:g.changes[p+Vector3i.UP*2]=3
	g.rebuild_around(p,5)
func walk(g:Node,frames:int,allow:bool=true)->Dictionary:
	var count:=0
	var high:float=g.player.position.y
	var max_rise:=0.0
	for i in range(frames):
		await physics_frame
		var grounded:bool=g.player.is_on_floor()
		var dir:Vector3=-g.player.basis.z
		g.player.velocity.x=dir.x*5.7
		g.player.velocity.z=dir.z*5.7
		g.player.velocity.y=-.05 if grounded else maxf(-10.0,g.player.velocity.y-12.0/60.0)
		var previous:Vector3=g.player.position
		if g.move_player_with_step(1.0/60.0,allow and grounded):count+=1
		high=maxf(high,g.player.position.y)
		max_rise=maxf(max_rise,g.player.position.y-previous.y)
	return {"steps":count,"high":high,"max_rise":max_rise}
func start_at(g:Node,z:int,x:float=.5,y:float=20.02)->void:
	g.player.position=Vector3(x,y,z+.5)
	g.player.rotation.y=-PI*.5
	g.player.velocity=Vector3.ZERO
	await settle(g)
func peer(hosting:bool)->Node:
	sequence+=1
	var view:=SubViewport.new()
	view.name="StepView"+str(sequence);view.own_world_3d=true;view.size=Vector2i(640,360)
	root.add_child(view);views.append(view)
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="StepWorld"+str(sequence);view.add_child(g)
	g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest_"+str(sequence)+".json","StepTest"):return null
	s.set_physics_process(false)
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame;await physics_frame
	field(g,0,g.WOOD_SLAB)
	await start_at(g,0)
	var r:=await walk(g,21)
	print("slab route ",g.player.position," ",r)
	check(int(r.steps)>=1 and float(r.high)>=20.48 and g.player.position.x>2.05,"grounded movement climbs half slab")
	check(float(r.max_rise)<=.526 and g.position_is_clear(g.player.position),"no excessive rise and slab position valid")
	var descent:=await walk(g,35)
	check(g.player.position.x>4.0 and g.player.position.y<20.1,"walk down from slab without jumping")
	field(g,0,g.WOOD_STAIRS)
	g.structure_orientation[Vector3i(2,20,0)]=1
	g.rebuild_around(Vector3i(2,20,0))
	await start_at(g,0)
	r=await walk(g,35)
	print("stairs route ",g.player.position," ",r)
	check(float(r.high)>.97+20.0 and g.player.position.x>2.7 and float(r.max_rise)<=.526,"stairs ascend two half steps, not one full jump")
	field(g,0,3)
	await start_at(g,0)
	r=await walk(g,35)
	check(int(r.steps)==0 and g.player.position.x<1.74 and float(r.high)<20.06,"full block remains blocked")
	field(g,0,g.WOOD_SLAB,true)
	await start_at(g,0)
	r=await walk(g,35)
	check(int(r.steps)==0 and g.player.position.x<1.75,"insufficient headroom blocks step")
	field(g,0,g.WOOD_FENCE)
	await start_at(g,0)
	r=await walk(g,35)
	check(int(r.steps)==0,"no step on fence")
	field(g,0,g.WOOD_SLAB)
	await start_at(g,0)
	r=await walk(g,35,false)
	check(int(r.steps)==0 and g.player.position.x<1.75,"step assist disabled preserves cautious/air/swim control")
	g.queue_free();await process_frame
	prefix="user://auto_step_"+STORE.token()
	var h:=peer(true);var j:=peer(false)
	if h==null or j==null:check(false,"LAN start");quit(1);return
	check(await wait_ready(j),"real ENet host and guest")
	var id:int=j.multiplayer.get_unique_id()
	var a:Node=h.game;var b:Node=j.game
	for w:Node in [a,b]:
		field(w,0,w.WOOD_SLAB)
		field(w,4,w.WOOD_SLAB)
	await start_at(a,0);await start_at(b,4)
	var high_a:float=a.player.position.y;var high_b:float=b.player.position.y
	var steps_a:=0;var steps_b:=0
	for i in range(26):
		await physics_frame
		for w:Node in [a,b]:
			var grounded:bool=w.player.is_on_floor()
			w.player.velocity=Vector3(5.7,-.05 if grounded else w.player.velocity.y-.2,0)
			if w.move_player_with_step(1.0/60.0,grounded):
				if w==a:steps_a+=1
				else:steps_b+=1
		high_a=maxf(high_a,a.player.position.y);high_b=maxf(high_b,b.player.position.y)
	check(steps_a>=1 and steps_b>=1 and high_a>20.48 and high_b>20.48,"both LAN local players ascend physically")
	await create_timer(.4).timeout
	check(absf(h.positions[id].y-b.player.position.y)<.20,"guest stepped pose synchronized")
	# Guest body directly ahead on flat terrain, no step around/over it.
	for w:Node in [a,b]:field(w,0,0)
	await start_at(a,0,.5);await start_at(b,0,1.5)
	await create_timer(.4).timeout
	r=await walk(a,30)
	check(int(r.steps)==0 and a.player.position.x<=b.player.position.x-.52 and a.player.position.y<20.06,"player capsule never used as auto-step")
	h.set_process(false);j.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	for view:SubViewport in views:view.queue_free()
	await process_frame
	print("STEP TEST ERRORS ",errors)
	quit(1 if errors else 0)
