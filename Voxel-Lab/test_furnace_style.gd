extends SceneTree
const QUEUE=preload("res://furnace_queue.gd")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("FURNACE STYLE FAIL: "+why); quit(1)
	return ok
func to_world(v: Vector3,cell: Vector3i,turn: int) -> Vector3:
	var center:=Vector3(.5,0,.5)
	return (v-center).rotated(Vector3.UP,float(turn)*PI*.5)+center+Vector3(cell)
func nearest_depth(mesh: Mesh,cell: Vector3i,turn: int,x:float,y:float) -> float:
	var from:=to_world(Vector3(x,y,-.5),cell,turn)
	var to:=to_world(Vector3(x,y,1.5),cell,turn)
	var vertices:=mesh.get_faces()
	var dist:=INF
	var depth:=INF
	for i in range(0,vertices.size(),3):
		var hit:Variant=Geometry3D.segment_intersects_triangle(from,to,vertices[i],vertices[i+1],vertices[i+2])
		if hit is Vector3 and from.distance_squared_to(hit)<dist:
			dist=from.distance_squared_to(hit)
			depth=(Vector3(hit)-Vector3(cell)-Vector3(.5,0,.5)).rotated(Vector3.UP,-float(turn)*PI*.5).z+.5
	return depth
func run() -> void:
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var cell:=Vector3i(2,18,2)
	game.player.position=Vector3(cell)+Vector3(.5,0,-2)
	game.ensure_near(game.player.position)
	for turn in range(4):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		game.append_structure_mesh(st,cell,game.FURNACE,turn,true)
		var mesh:=st.commit()
		var box:=mesh.get_aabb()
		if not check(mesh.get_surface_count()==1 and box.position.x>=cell.x and box.position.z>=cell.z and box.end.x<=cell.x+1.001 and box.end.z<=cell.z+1.001 and is_equal_approx(box.size.y,1.0),"one batched surface within the existing block footprint "+str(turn)): return
		if not check(is_equal_approx(nearest_depth(mesh,cell,turn,.5,.49),.023),"dark upper arch sits behind trim "+str(turn)): return
		if not check(is_equal_approx(nearest_depth(mesh,cell,turn,.2,.3),.008),"raised stone jamb "+str(turn)): return
		if not check(is_equal_approx(nearest_depth(mesh,cell,turn,.5,.62),.008),"arched keystone "+str(turn)): return
		if not check(is_equal_approx(nearest_depth(mesh,cell,turn,.5,.93),.024),"top masonry band "+str(turn)): return
	game.changes[cell]=game.FURNACE
	game.structure_orientation[cell]=3
	game.rebuild_around(cell)
	game.advance_furnace_fire(.35)
	if not check(not game.furnace_fire_nodes.has(cell),"unlit furnace has no glow node"): return
	var state:=QUEUE.blank()
	QUEUE.deposit(state,QUEUE.RAW,41,1)
	QUEUE.deposit(state,QUEUE.FUEL,40,1)
	game.furnace_states[cell]=state
	game.advance_furnace_fire(.36)
	if not check(game.furnace_fire_nodes.has(cell),"active furnace creates visible fire"): return
	var fire:Node=game.furnace_fire_nodes[cell]
	var glow:MeshInstance3D=fire.get_node("GlowingFront")
	if not check(is_equal_approx(fire.rotation.y,PI*1.5) and glow.mesh is QuadMesh and glow.mesh.size==Vector2(.44,.21) and glow.position.z+.5>.008 and glow.position.z+.5<.023 and glow.material_override.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED and fire.get_node("WarmGlow").visible,"fire aligned inside arch, warm light preserved"): return
	game.advance_furnaces(5.2)
	game.advance_furnace_fire(.35)
	if not check(not game.furnace_fire_nodes.has(cell) and game.furnace_states[cell]["output_count"]==1 and game.furnace_states[cell]["fuel_uses"]==7,"glow removed on completion, paid heat conserved"): return
	print("FURNACE STYLE OK: four cardinal arches, stone masonry, visually recessed firebox, fixed block footprint, warm glow only while processing")
	quit(0)
