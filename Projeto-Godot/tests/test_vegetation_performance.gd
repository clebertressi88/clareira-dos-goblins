extends SceneTree
const FOLIAGE := preload("res://forest_tree_visual.gd")
const STAGES := preload("res://tree_growth_stages.gd")
const WOOD := preload("res://forest_wood_geometry.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var bark := StandardMaterial3D.new()
	var adult := Node3D.new()
	holder.add_child(adult)
	FOLIAGE.decorate(adult,bark,"perf-test-tree")
	var names := ["FolhagemLOD0","FolhagemLOD1","FolhagemLOD2"]
	var counts := [44,24,8]
	var previous_end := 0.0
	for i in range(names.size()):
		var node := adult.get_node_or_null(names[i]) as MultiMeshInstance3D
		if node==null or node.multimesh==null or node.multimesh.instance_count!=counts[i] or node.multimesh.mesh!=FOLIAGE._leaf_mesh():
			printerr("TREE PERF FAIL: missing shared LOD ",names[i])
			quit(1)
			return
		if not is_equal_approx(node.visibility_range_begin,previous_end):
			printerr("TREE PERF FAIL: gap in LOD ranges")
			quit(1)
			return
		previous_end = node.visibility_range_end
	if previous_end!=0.0:
		printerr("TREE PERF FAIL: final LOD should have no end")
		quit(1)
		return
	for stage in range(3):
		var plant := Node3D.new()
		holder.add_child(plant)
		if stage==0:
			STAGES.make_bud(plant,"perf-bud")
		else:
			STAGES.make_stage(plant,bark,"perf-stage",stage==2)
		var batch := plant.get_node_or_null("FolhasAgrupadas") as MultiMeshInstance3D
		if batch==null or batch.multimesh==null or batch.multimesh.instance_count!=[6,12,24][stage]:
			printerr("TREE PERF FAIL: growth stage ",stage)
			quit(1)
			return
	var trunk := WOOD.make_trunk(holder,bark,true)
	var cylinder := trunk.mesh as CylinderMesh
	if cylinder==null or cylinder.rings!=0 or cylinder.radial_segments!=10:
		printerr("TREE PERF FAIL: redundant trunk subdivisions")
		quit(1)
		return
	print("TREE PERF OK: LOD 44/24/8, growth stages 6/12/24, shared quad and trunk")
	quit(0)
