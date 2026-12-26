extends SceneTree
const BAR=preload("res://hotbar.gd")
func _initialize()->void: run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok: printerr("CROP ROOTS STYLE FAIL: "+why); quit(1)
	return ok
func run()->void:
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var seeds:Array=[game.ITEM_SEED,game.ITEM_POTATO_SEED]
	for seed:int in seeds:
		var meshes:Array=game.carrot_stage_meshes if seed==game.ITEM_SEED else game.potato_stage_meshes
		if not check(meshes.size()==4,"four stage caches"): return
		var last_faces:=0
		var last_height:=0.0
		for stage in range(4):
			var mesh:ArrayMesh=meshes[stage]
			var count:=mesh.get_faces().size()/3
			var box:=mesh.get_aabb()
			print("CROP GEO: ",seed," ",stage," triangles ",count," aabb ",box)
			if not check(mesh.get_surface_count()==1 and count>last_faces and count<=240 and box.size.y>last_height and box.size.x<=.56 and box.size.z<=.56 and box.size.y<=.38,"bounded growth mesh "+str(seed)+" stage "+str(stage)): return
			last_faces=count
			last_height=box.size.y
		var colors:PackedColorArray=meshes[3].surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if seed==game.ITEM_SEED and not check(colors.has(Color("#f2983f")) and not (meshes[2].surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray).has(Color("#f2983f")),"mature exposed root shoulder"): return
		if seed==game.ITEM_POTATO_SEED and not check(not colors.has(Color("#bd9acb")) and meshes[3].get_aabb().size.x>meshes[3].get_aabb().size.y,"broad leaves, no flower"): return
		var cell:=Vector3i(12 if seed==game.ITEM_SEED else 13,12,12)
		game.changes[cell+Vector3i.DOWN]=game.FARMLAND
		game.player.position=Vector3(cell)+Vector3(.5,0,-3.0)
		game.ensure_near(game.player.position)
		game.rebuild_around(cell)
		game.change_stock(seed,1)
		var food:int=game.CROP_FOOD[seed]
		var before:int=game.stock(food)
		if not check(game.plant_seed(cell,seed),"planting rule"): return
		game.advance_crops(1)
		var node:MeshInstance3D=game.crop_nodes[cell]
		if not check(node.mesh==meshes[0],"seedling initial stage"): return
		for i in range(3):
			var progress:float=[11.0,27.0,39.0][i]
			game.crop_growth[cell]=progress
			game.advance_crops(1)
			if not check(game.crop_nodes[cell]==node and node.mesh==meshes[i+1] and float(game.crop_growth[cell])==progress+1,"solo same height/time, cached visual"): return
		if not check(node.get_child(0).get_child(0).shape.size==Vector3(.56,.38,.56) and game.harvest_crop(cell) and game.stock(food)==before+1,"unchanged harvest and selection bounds"): return
		game.crop_kinds[cell]=seed
		game.crop_growth[cell]=0.0
		game.lan_render_crops()
		node=game.crop_nodes[cell]
		for i in range(4):
			game.crop_growth[cell]=[2.0,13.0,30.0,40.0][i]
			game.lan_render_crops()
			if not check(node==game.crop_nodes[cell] and node.mesh==meshes[i],"LAN cached visual stage "+str(i)): return
		game.crop_growth.erase(cell); game.crop_kinds.erase(cell); game.remove_crop_node(cell)
		var id:=int(game.next_apple_id)
		game.drop_item(cell,food)
		game.render_drop(id,Vector3(cell)+Vector3(.5,.20,.5))
		if not check(game.apple_nodes[id].mesh==(game.carrot_drop_mesh if seed==game.ITEM_SEED else game.farm_drop_meshes[food]),"real harvested drop reused"): return
		var icon:Control=BAR.new()
		root.add_child(icon); icon.size=Vector2(76,76); icon.set_inventory_icon(food,1)
	await process_frame
	await process_frame
	print("CROP ROOTS STYLE OK: 8 small cached distinct meshes, same growth/harvest, LAN stage rendering, drops/icons")
	quit(0)
