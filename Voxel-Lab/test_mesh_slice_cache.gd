extends SceneTree
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:errors+=1;printerr("MESH CACHE FAIL: "+msg)
func surface()->SurfaceTool:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);return st
func mesh_rows(g:Node,key:Vector2i,rows:int)->Array:
	var st:=surface();var glass:=surface();var torch:=surface();var counts:=Vector3i.ZERO
	for z in range(key.y*g.SIZE,(key.y+1)*g.SIZE,rows):
		counts+=g.append_sector_rows(key,st,glass,torch,z,mini(z+rows,(key.y+1)*g.SIZE))
	return [counts,st.commit_to_arrays() if counts.x>0 else [],glass.commit_to_arrays() if counts.y>0 else [],torch.commit_to_arrays() if counts.z>0 else []]
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate();root.add_child(g);g.set_physics_process(false);await process_frame
	var keys:Array[Vector2i]=[Vector2i(0,0),Vector2i(3,3),Vector2i(-4,-3),Vector2i(11,10)]
	for key:Vector2i in keys:
		g.ensure_dynamic_tree(key)
		var full:=mesh_rows(g,key,16)
		check(full==mesh_rows(g,key,1) and full==mesh_rows(g,key,2),"full/single/double row geometry identical "+str(key))
		print("MESH CACHE PARITY ",key," counts=",full[0]," array hashes=",[hash(full[1]),hash(full[2]),hash(full[3])])
	# Place mixed blocks along a sector boundary at a safe high altitude.
	# Cache must never survive a subsequent world mutation or fluid update.
	var left:=Vector2i(0,0);var right:=Vector2i(1,0)
	var seam:=Vector3i(15,18,7);var cells:Array[Vector3i]=[seam,seam+Vector3i.RIGHT,seam+Vector3i.UP,seam+Vector3i.BACK,seam+Vector3i(0,0,2),seam+Vector3i(0,0,3)]
	var edits:Dictionary=g.changes.duplicate(true);var flooded:Dictionary=g.flooded.duplicate(true)
	var initial_l:=mesh_rows(g,left,16);var initial_r:=mesh_rows(g,right,16)
	var mixed=[g.STONE,g.GLASS,g.TORCH,g.FARMLAND,g.WOOD_ROOF,g.AIR]
	for i in range(cells.size()):g.changes[cells[i]]=mixed[i]
	g.flooded[cells[-1]]=true
	var after_l:=mesh_rows(g,left,16);var after_r:=mesh_rows(g,right,16)
	check(after_l!=initial_l and after_r!=initial_r,"edits immediately affect adjacent-sector meshes")
	check(after_l[0].z>0 and after_r[0].y>0,"separate torch and glass surfaces retained")
	check(after_l==mesh_rows(g,left,1) and after_r==mesh_rows(g,right,2),"mixed glass/torch/farmland/roof and water face arrays equal per rows")
	print("MESH CACHE MIXED hashes=",[hash(after_l),hash(after_r)])
	g.changes=edits;g.flooded=flooded
	check(initial_l==mesh_rows(g,left,2) and initial_r==mesh_rows(g,right,1),"restoring edits and water restores exact arrays")
	# World endpoints need their padded outside-world neighbor cells too.
	for key:Vector2i in [Vector2i(g.MIN_X/g.SIZE,0),Vector2i(g.MAX_X/g.SIZE-1,0)]:
		check(mesh_rows(g,key,16)==mesh_rows(g,key,2),"bounds halo parity "+str(key))
	print("MESH CACHE TEST ERRORS ",errors)
	quit(1 if errors else 0)
