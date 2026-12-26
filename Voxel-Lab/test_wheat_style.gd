extends SceneTree
const BAR=preload("res://hotbar.gd")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("WHEAT STYLE FAIL: "+why); quit(1)
	return ok
func run() -> void:
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var meshes:Array[ArrayMesh]=game.wheat_stage_meshes
	if not check(meshes.size()==4,"four stage meshes cached"): return
	var faces:=0
	var height:=0.0
	for stage in range(4):
		var mesh:=meshes[stage]
		var triangles:=mesh.get_faces().size()/3
		if not check(mesh.get_surface_count()==1 and triangles>faces and triangles<=150 and mesh.get_aabb().size.y>height and mesh.get_aabb().size.y<=.68,"increasing distinct lightweight geometry stage "+str(stage)): return
		height=mesh.get_aabb().size.y
		faces=triangles
	var colors:PackedColorArray=meshes[3].surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var lo:=1.0
	var hi:=0.0
	for color:Color in colors:
		var brightness:=color.r*.2126+color.g*.7152+color.b*.0722
		lo=minf(lo,brightness)
		hi=maxf(hi,brightness)
	if not check(hi-lo>.30,"ripe stalk and kernels retain contrast"): return
	var cell:=Vector3i(12,12,12)
	game.changes[cell+Vector3i.DOWN]=game.FARMLAND
	game.player.position=Vector3(cell)+Vector3(.5,0,-3.0)
	game.ensure_near(game.player.position)
	game.rebuild_around(cell)
	game.change_stock(game.ITEM_WHEAT_SEED,1)
	if not check(game.plant_seed(cell,game.ITEM_WHEAT_SEED),"unchanged planting recipe"): return
	game.advance_crops(1.0)
	var node:MeshInstance3D=game.crop_nodes[cell]
	if not check(node.mesh==meshes[0],"new wheat is a small seedling without an ear"): return
	for progress:float in [11.0,27.0,39.0]:
		game.crop_growth[cell]=progress
		game.advance_crops(1.0)
		var stage:int=game.wheat_stage_index(float(game.crop_growth[cell]))
		if not check(game.crop_nodes[cell]==node and node.mesh==meshes[stage] and is_equal_approx(float(game.crop_growth[cell]),progress+1.0),"solo stage swaps mesh without changing growth or selection"): return
	if not check(node.mesh==meshes[3],"ripe wheat full ear only at 40 seconds"): return
	if not check(node.get_child(0).get_child(0).shape.size==Vector3(.56,.68,.56) and game.harvest_crop(cell) and game.stock(game.ITEM_WHEAT)==1 and game.stock(game.ITEM_WHEAT_SEED)>=1,"selection bounds and harvest preserved"): return
	# Guest receives authoritative progress; only its visual stage changes.
	game.crop_kinds[cell]=game.ITEM_WHEAT_SEED
	game.crop_growth[cell]=0.0
	game.lan_render_crops()
	node=game.crop_nodes[cell]
	for i in range(4):
		game.crop_growth[cell]=[2.0,13.0,30.0,40.0][i]
		game.lan_render_crops()
		if not check(game.crop_nodes[cell]==node and node.mesh==meshes[i],"LAN progress stage "+str(i)): return
	# Existing harvested item remains a shared horizontal drop.
	var id:=int(game.next_apple_id)
	game.drop_item(cell,game.ITEM_WHEAT)
	game.render_drop(id,Vector3(cell)+Vector3(.5,.20,.5))
	if not check(game.apple_nodes[id].mesh==game.farm_drop_meshes[game.ITEM_WHEAT] and is_equal_approx(game.apple_nodes[id].rotation.z,PI*.5),"harvested wheat is still a sideways item"): return
	var icon:Control=BAR.new()
	root.add_child(icon)
	icon.size=Vector2(76,76)
	icon.set_inventory_icon(game.ITEM_WHEAT,1)
	await process_frame
	await process_frame
	print("WHEAT STYLE OK: four cached visual stages, same growth/selection/harvest, LAN stage rendering, recognizable kernels and drop")
	quit(0)
