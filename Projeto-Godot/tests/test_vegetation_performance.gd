extends SceneTree
const FOLIAGE := preload("res://forest_tree_visual.gd")
const STAGES := preload("res://tree_growth_stages.gd")
const WOOD := preload("res://forest_wood_geometry.gd")
const MOBILE := preload("res://mobile_graphics_profile.gd")
const UNDERSTORY := preload("res://forest_understory.gd")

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
	if not _test_mobile(holder):
		printerr("MOBILE GRAPHICS FAIL")
		quit(1)
		return
	print("MOBILE GRAPHICS OK: presets, sustained FPS, recovery, decorative density")
	quit(0)

func _test_mobile(holder: Node3D) -> bool:
	if MOBILE.normalize("invalid")!="auto":
		return false
	var light := MOBILE.preset("light")
	var balanced := MOBILE.preset("balanced")
	var high := MOBILE.preset("high")
	if light["fps"]!=30 or light["radius"]!=1 or light["shadows"] or not is_equal_approx(light["scale"],0.65):
		return false
	if balanced["fps"]!=60 or balanced["radius"]!=1 or not balanced["shadows"]:
		return false
	if high["radius"]!=2 or not is_equal_approx(high["density"],1.0):
		return false
	var auto := MOBILE.new()
	for i in range(8):
		if auto.sample(20.0):
			return false
	for i in range(3):
		if auto.sample(20.0):
			return false
	if not auto.sample(20.0) or auto.level!=1 or MOBILE.preset("auto",auto.level)["fps"]!=60:
		return false
	for i in range(13):
		if auto.sample(20.0):
			return false
	if not auto.sample(20.0) or auto.level!=0 or MOBILE.preset("auto",auto.level)["fps"]!=30:
		return false
	for i in range(34):
		if auto.sample(29.0):
			return false
	if not auto.sample(29.0) or auto.level!=1:
		return false
	for i in range(24):
		if auto.sample(60.0):
			return false
	if not auto.sample(60.0) or auto.level!=2:
		return false
	var ground_cover := MultiMeshInstance3D.new()
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.mesh = BoxMesh.new()
	mesh.instance_count = 10
	ground_cover.name = "Cobertura_teste"
	ground_cover.multimesh = mesh
	holder.add_child(ground_cover)
	var resource := MultiMeshInstance3D.new()
	resource.name = "RecursoColetavel"
	var resource_mesh := mesh.duplicate() as MultiMesh
	resource.multimesh = resource_mesh
	holder.add_child(resource)
	UNDERSTORY.apply_density(holder,0.4)
	if mesh.visible_instance_count!=4 or mesh.instance_count!=10 or resource_mesh.visible_instance_count==4:
		return false
	UNDERSTORY.apply_density(holder,0.0)
	if mesh.visible_instance_count!=0:
		return false
	UNDERSTORY.apply_density(holder,1.0)
	return mesh.visible_instance_count==10 and mesh.instance_count==10
