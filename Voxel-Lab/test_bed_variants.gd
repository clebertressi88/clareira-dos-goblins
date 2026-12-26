extends SceneTree
const STORE=preload("res://lan_store.gd")
const SOLO=preload("res://solo_store.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	if not ok:errors+=1;printerr("BED VARIANT FAIL: "+label)
	else:print("BED VARIANT OK: "+label)
func part(g:Node,p:Vector3i,kind:int,turn:int)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	g.append_structure_mesh(st,p,kind,turn,true)
	return st.commit()
func join_edges(mesh:ArrayMesh,p:Vector3i,q:Vector3i,tile:int,atlas_width:int)->Dictionary:
	var arrays:=mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var norms:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var result:Dictionary={}
	var xaxis:=p.x!=q.x
	var seam:=float(maxi(p.x,q.x) if xaxis else maxi(p.z,q.z))
	for i in range(verts.size()):
		var pt:=verts[i]
		var n:=norms[i]
		if floori(uv[i].x*float(atlas_width)/32.0)!=tile-1:continue
		if absf((pt.x if xaxis else pt.z)-seam)>.002:continue
		check(absf(n.x if xaxis else n.z)<.01,"no internal mattress face")
		var key:=str(Vector3i(roundi(pt.x*100),roundi(pt.y*100),roundi(pt.z*100)))+str(Vector3i(roundi(n.x),roundi(n.y),roundi(n.z)))
		result[key]=Vector2i(roundi(uv[i].x*100000),roundi(uv[i].y*100000))
	return result
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	await physics_frame
	for kind:int in [37,77]:
		for turn in range(4):
			var p:=Vector3i(15,20,15)
			var q:=p+STORE.bed_direction(turn)
			for cell:Vector3i in [p,q]:
				g.changes[cell]=0
				g.changes[cell+Vector3i.DOWN]=3
				g.structure_orientation.erase(cell)
			g.player.position=Vector3(p)+Vector3(.5,0,-3.5)
			g.player.rotation.y=PI+float(turn)*PI*.5
			g.change_stock(kind,1)
			if not g.place_block(p,kind):
				check(false,"actual solo placement "+str([kind,turn]));continue
			check(g.stock(kind)==0 and g.block_at(q)==STORE.bed_head(kind) and g.bed_base_for(q)==p,"actual oriented pair "+str([kind,turn]))
			var tile:=14 if kind==37 else 15
			var a:=join_edges(part(g,p,kind,turn),p,q,tile,g.ATLAS_WIDTH)
			var b:=join_edges(part(g,q,STORE.bed_head(kind),turn),p,q,tile,g.ATLAS_WIDTH)
			check(a.size()>=8 and a==b,"shared mattress seam vertices, normals, UV "+str([kind,turn]))
			check(g.dig_structure(q,STORE.bed_head(kind))==kind and g.block_at(p)==0 and g.block_at(q)==0 and g.stock(kind)==1,"break head returns one variant "+str([kind,turn]))
			g.change_stock(kind,-1)
	# New bed save validation without invalidating legacy-only worlds.
	var data:Dictionary={"counts":[0,0,0],"edits":[[15,20,15,77],[16,20,15,78]],"structure_orientation":[[15,20,15,1],[16,20,15,1]]}
	check(SOLO.valid_data(data,false),"valid leather pair on solo reload")
	var corrupt:=data.duplicate(true)
	corrupt.edits[1][3]=38
	check(not SOLO.valid_data(corrupt,false),"reject mismatched legacy/new pair")
	corrupt=data.duplicate(true)
	corrupt.edits.append([16,20,15,0])
	check(not SOLO.valid_data(corrupt,false),"reject duplicate edit over leather head")
	corrupt=data.duplicate(true)
	corrupt.structure_orientation[1][3]=2
	check(not SOLO.valid_data(corrupt,false),"reject wrong orientation")
	print("BED VARIANTS errors=",errors)
	quit(0 if errors==0 else 1)
