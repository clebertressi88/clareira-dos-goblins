extends SceneTree

var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	if not ok:
		errors+=1
		printerr("ROOF SEAM FAIL: "+why)

# Independent reference rotations; do not call the implementation helper.
func rotate_local(v:Vector3,turn:int)->Vector3:
	match posmod(turn,4):
		1:return Vector3(v.z,v.y,-v.x)
		2:return Vector3(-v.x,v.y,-v.z)
		3:return Vector3(-v.z,v.y,v.x)
	return v
func point(cell:Vector3i,turn:int,v:Vector3)->Vector3:
	return Vector3(cell)+Vector3(.5,0,.5)+rotate_local(v-Vector3(.5,0,.5),turn)
func mesh(g:Node,cell:Vector3i,turn:int)->Array:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	g.append_roof_mesh(st,cell,turn)
	return st.commit().surface_get_arrays(0)
func edge(arrays:Array,normal:Vector3,along:Vector3,high:bool)->Array[Vector3]:
	var selected:Array[Vector3]=[]
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var limit:=-INF if high else INF
	for i:int in range(verts.size()):
		if normals[i].dot(normal)<.98:continue
		var k:=verts[i].dot(along)
		if (high and k>limit+.00001) or (not high and k<limit-.00001):
			limit=k;selected.clear()
		if absf(k-limit)<.00001 and verts[i] not in selected:selected.append(verts[i])
	return selected
func identical_edges(a:Array[Vector3],b:Array[Vector3])->bool:
	if a.size()!=2 or b.size()!=2:return false
	return a.all(func(v):return b.any(func(w):return v.distance_to(w)<.00001))
func ray_height(g:Node,cell:Vector3i,turn:int,z:float)->float:
	var p:=point(cell,turn,Vector3(.5,0,z))
	var start:=p+Vector3.UP*1.5 if turn<4 else p-Vector3.UP*.4
	var finish:=p-Vector3.UP*.4 if turn<4 else p+Vector3.UP*1.5
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,finish,1,[g.player.get_rid()]))
	return float(hit.position.y) if not hit.is_empty() else INF
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	# Exercise all eight orientations, including negative coordinates and
	# a seam across a chunk boundary; exact orientation data is unchanged.
	for turn:int in range(8):
		var p:=Vector3i(-16+turn*6,20,8)
		var along:=rotate_local(Vector3.BACK,turn)
		var q:=p+Vector3i(along)+(Vector3i.UP if turn<4 else Vector3i.DOWN)
		var normal:=rotate_local(Vector3(0,1 if turn<4 else -1,-1).normalized(),turn)
		var a:=mesh(g,p,turn);var b:=mesh(g,q,turn)
		var hi:=edge(a,normal,along,true);var lo:=edge(b,normal,along,false)
		check(identical_edges(hi,lo),"exact shared slope edge turn %d: %s vs %s"%[turn,hi,lo])
		var side:=Vector3i(rotate_local(Vector3.RIGHT,turn))
		var side_mesh:=mesh(g,p+side,turn)
		check(identical_edges(edge(a,normal,Vector3(side),true),edge(side_mesh,normal,Vector3(side),false)),"same-height side strip turn %d"%turn)
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var norms:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var uvs:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		for i:int in range(0,vertices.size(),3):
			var cross:Vector3=(vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i])
			check(cross.length_squared()>.00001 and cross.dot(norms[i])<0,"nondegenerate outward faces turn %d"%turn)
		for uv:Vector2 in uvs:
			check(uv.x>=224.5/float(g.ATLAS_WIDTH)-.00001 and uv.x<=255.5/float(g.ATLAS_WIDTH)+.00001,"wood UV untouched")
		for c:Vector3i in [p,q]:
			g.changes[c]=g.WOOD_ROOF
			g.structure_orientation[c]=turn
			for n:Vector3i in [c+Vector3i.UP,c+Vector3i.DOWN]:
				if n!=p and n!=q:g.changes[n]=g.AIR
			g.build_sector(g.sector_at(c))
		await physics_frame;await physics_frame
		var first:=ray_height(g,p,turn,.97)
		var second:=ray_height(g,q,turn,.03)
		var want_a:=float(p.y)+(.97 if turn<4 else .03)
		var want_b:=float(q.y)+(.03 if turn<4 else .97)
		check(absf(first-want_a)<.005 and absf(second-want_b)<.005,"physical seam both sides turn %d: %s -> %s"%[turn,first,second])
		var solid_y:=.15 if turn<4 else .85
		var open_y:=.35 if turn<4 else .65
		check(g.suffocation_solid_point(point(p,turn,Vector3(.5,solid_y,.25))) and not g.suffocation_solid_point(point(p,turn,Vector3(.5,open_y,.25))),"solid/head volume matches slope turn %d"%turn)
		for c:Vector3i in [p,q]:
			g.changes[c]=g.AIR;g.structure_orientation.erase(c)
			g.build_sector(g.sector_at(c))
	print("ROOF CONTINUITY errors=",errors)
	quit(0 if errors==0 else 1)
