extends SceneTree
const BAR=preload("res://hotbar.gd")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("SAPLING VISUAL FAIL: "+why); quit(1)
	return ok
func world_bottom(node: MeshInstance3D) -> float:
	var bottom:=INF
	var box:=node.mesh.get_aabb()
	for i in range(8): bottom=minf(bottom,(node.transform*box.get_endpoint(i)).y)
	return bottom
func run() -> void:
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var mesh:ArrayMesh=game.sprout_mesh
	var box:=mesh.get_aabb()
	if not check(mesh.get_surface_count()==1 and mesh.get_faces().size()/3<=80 and mesh.get_faces().size()/3>=60,"one inexpensive mesh with pronounced leaves"): return
	if not check(box.size.x>.4 and box.size.z>.4 and box.size.y>.45 and box.size.y<.55,"distinct leafy shape, small world footprint"): return
	var min_light:=1.0
	var max_light:=0.0
	var colors:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for color:Color in colors:
		var brightness:=color.r*.2126+color.g*.7152+color.b*.0722
		min_light=minf(min_light,brightness)
		max_light=maxf(max_light,brightness)
	if not check(max_light-min_light>.45,"light/dark facet and midrib contrast"): return
	var cell:=Vector3i(12,12,12)
	game.changes[cell+Vector3i.DOWN]=game.DIRT
	game.player.position=Vector3(cell)+Vector3(.5,0,-3.0)
	game.ensure_near(game.player.position)
	game.rebuild_around(cell)
	game.change_stock(game.ITEM_SAPLING,1)
	if not check(game.plant_sapling(cell),"plant with existing rules"): return
	game.advance_plantings(.01)
	if not check(game.sapling_nodes.has(cell),"planted visual exists"): return
	var standing:MeshInstance3D=game.sapling_nodes[cell]
	if not check(standing.mesh==mesh and standing.rotation.length()<.001 and is_equal_approx(world_bottom(standing),float(cell.y)+.02) and standing.get_child_count()==1,"planted seedling upright, selection unchanged"): return
	var logical:=Vector3(cell)+Vector3(.5,.20,.5)
	var id:=int(game.next_apple_id)
	game.drop_item(cell,game.ITEM_SAPLING)
	game.apple_drops[id]=logical
	game.render_drop(id,logical)
	var lying:MeshInstance3D=game.apple_nodes[id]
	if not check(lying.mesh==mesh and is_equal_approx(lying.rotation.z,PI*.5) and is_equal_approx(world_bottom(lying),float(cell.y)+.02),"drop lies sideways and rests above ground"): return
	var network_id:=90000
	game.lan_sync_ground_drops([[network_id,logical,game.ITEM_SAPLING,1]],[])
	if not check(game.apple_nodes.has(network_id) and game.apple_nodes[network_id].mesh==mesh and is_equal_approx(game.apple_nodes[network_id].rotation.z,PI*.5),"LAN replica reuses sideways seedling mesh"): return
	var icon:Control=BAR.new()
	root.add_child(icon)
	icon.size=Vector2(76,76)
	icon.set_inventory_icon(game.ITEM_SAPLING,1)
	await process_frame
	await process_frame
	if not check(icon.inventory_id==game.ITEM_SAPLING and game.break_sapling(cell) and game.stock(game.ITEM_SAPLING)==1,"icon renders and planted stock recovered unchanged"): return
	print("SAPLING VISUAL OK: ridged broad leaves, contrast, shared one-surface mesh, upright planting, horizontal drop/replica, unchanged stock")
	quit(0)
