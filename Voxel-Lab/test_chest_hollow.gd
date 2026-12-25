extends SceneTree
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("CHEST HOLLOW FAIL: "+why); quit(1)
	return ok
func highest_hit(mesh: Mesh,from: Vector3,to: Vector3) -> float:
	var result:float=-INF
	var vertices:=mesh.get_faces()
	for i in range(0,vertices.size(),3):
		var hit:Variant=Geometry3D.segment_intersects_triangle(from,to,vertices[i],vertices[i+1],vertices[i+2])
		if hit is Vector3: result=maxf(result,hit.y)
	return result
func cell_mesh(game: Node,cell: Vector3i,world: bool) -> ArrayMesh:
	var surf:=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	game.append_structure_mesh(surf,cell,game.CHEST,int(game.structure_orientation.get(cell,0)),world)
	return surf.commit()
func run() -> void:
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var cell:=Vector3i(2,18,2)
	var center:=Vector3(cell)+Vector3(.5,0,.5)
	game.player.position=center+Vector3(0,0,-2)
	game.ensure_near(game.player.position)
	game.change_stock(game.CHEST,1)
	if not check(game.place_block(cell,game.CHEST),"place chest"): return
	var closed:=cell_mesh(game,cell,true)
	if not check(closed.get_surface_count()==1 and is_equal_approx(highest_hit(closed,center+Vector3.UP*1.2,center),18.76),"closed lid covers box in batched mesh"): return
	game.open_storage(cell,game.CHEST)
	await create_timer(.4).timeout
	if not check(game.chest_lids.has(cell) and game.chest_lids[cell]["hinge"].rotation.x>1.2,"real hinged lid opens"): return
	var entry:Dictionary=game.chest_lids[cell]
	if not check(entry["body"].get_child(0).shape==game.chest_lid_shape and entry["body"].get_child(0).position==Vector3(-.5,0,-.5),"fixed collision retained on lid"): return
	for turn in range(4):
		game.structure_orientation[cell]=turn
		var open_mesh:=cell_mesh(game,cell,true)
		if not check(open_mesh.get_surface_count()==1 and open_mesh.get_faces().size()==14*6,"14 batched shell quads"): return
		var rim_point:=center+Vector3(-.38,0,0)
		if not check(is_equal_approx(highest_hit(open_mesh,center+Vector3.UP*1.2,center),18.12),"center visibly recessed to floor "+str(turn)): return
		if not check(is_equal_approx(highest_hit(open_mesh,rim_point+Vector3.UP*1.2,rim_point),18.58),"rim at unchanged exterior height "+str(turn)): return
		var side_from:=center+Vector3(0,.3,0)
		if not check(is_equal_approx(highest_hit(open_mesh,side_from,side_from+Vector3(-1,0,0)),18.3),"internal wall exists "+str(turn)): return
	var sector:Node=game.chunks[game.sector_at(cell)]
	var visual:Mesh=sector.get_node("Mesh").mesh
	if not check(is_equal_approx(highest_hit(visual,center+Vector3.UP*1.2,center+Vector3.UP*.02),18.12),"actual visible sector has no top cap"): return
	game.set_inventory(false)
	await create_timer(.35).timeout
	if not check(not game.chest_lids.has(cell) and game.block_at(cell)==game.CHEST and is_equal_approx(highest_hit(cell_mesh(game,cell,true),center+Vector3.UP*1.2,center),18.76),"closed lid restored, chest preserved"): return
	print("CHEST HOLLOW OK: recessed floor and walls, rim, no top cap, one batched surface, fixed collision and lid animation")
	quit(0)
