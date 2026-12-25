extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	if g.terrain_generation not in [1,2,3]: printerr("OLD PROFILE FINGERPRINT FAIL not legacy"); quit(1); return
	var keys:Array[Vector2i]=[Vector2i.ZERO,Vector2i(-1,-1),Vector2i(5,-11),Vector2i(8,0),Vector2i(0,2),Vector2i(-13,0),Vector2i(4,2)]
	var rows:=PackedInt32Array()
	var mesh_rows:Array=[]
	for key:Vector2i in keys:
		g.ensure_dynamic_tree(key)
		for z in range(key.y*16,(key.y+1)*16):
			for x in range(key.x*16,(key.x+1)*16):
				rows.append(g.height_at(x,z));rows.append(g.biome_at(x,z))
				for y in range(-12,25): rows.append(g.solid_at(Vector3i(x,y,z)))
		g.build_sector(key)
		var mesh:Mesh=g.chunks[key].get_node("Mesh").mesh
		var vertices:=PackedVector3Array()
		var colors:=PackedColorArray()
		if mesh!=null:
			for index in range(mesh.get_surface_count()):
				var arr:Array=mesh.surface_get_arrays(index)
				vertices.append_array(arr[Mesh.ARRAY_VERTEX]); colors.append_array(arr[Mesh.ARRAY_COLOR])
		mesh_rows.append([key,vertices.size(),hash(vertices),hash(colors)])
	g.recompute_water({},true)
	var expected_vertices:Dictionary={1:[4482,4290,4452,5688,4164,4422,4746],2:[4482,4290,6252,5808,4692,4932,4644],3:[4482,4290,5850,5724,6102,4704,4878]}
	for i in range(mesh_rows.size()):
		if int(mesh_rows[i][1])!=int(expected_vertices[g.terrain_generation][i]): printerr("OLD PROFILE FINGERPRINT FAIL changed mesh vertex count"); quit(1); return
	var flooded:Array=g.flooded.keys()
	if flooded.size()!=int({1:121,2:121,3:2547}[g.terrain_generation]): printerr("OLD PROFILE FINGERPRINT FAIL changed water count"); quit(1); return
	flooded.sort_custom(func(a:Vector3i,b:Vector3i):return a.x<b.x if a.x!=b.x else a.y<b.y if a.y!=b.y else a.z<b.z)
	print("OLD PROFILE FINGERPRINT ",g.terrain_generation," ",hash(rows)," ",mesh_rows," water=",flooded.size(),"/",hash(flooded))
	quit(0)
