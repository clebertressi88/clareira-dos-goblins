extends RefCounted
const BUNDLE := preload("res://mobile_mesh_bundle.gd")
const PATHS := {
	"goblin":"res://modelos/otimizados/goblin_lite.res",
	"wolf":"res://modelos/otimizados/wolf_lite.res"
}
static var _cache: Dictionary = {}

static func get_bundle(kind: String) -> Resource:
	if _cache.has(kind):
		return _cache[kind]
	var path: String = str(PATHS.get(kind,""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var bundle := load(path) as BUNDLE
	if bundle!=null:
		_cache[kind] = bundle
	return bundle

static func signature(mesh: Mesh) -> PackedInt32Array:
	var result := PackedInt32Array()
	if not mesh is ArrayMesh:
		return result
	for s in range(mesh.get_surface_count()):
		result.append(mesh.surface_get_array_len(s))
		result.append(mesh.surface_get_array_index_len(s))
	return result

static func available(kind: String) -> bool:
	return get_bundle(kind)!=null

static func apply(actor: Node3D, kind: String, enabled: bool) -> bool:
	if not is_instance_valid(actor):
		return false
	var data := get_bundle(kind) as BUNDLE
	if enabled and data==null:
		return false
	var changed := false
	for node in actor.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		if part.mesh==null:
			continue
		var key := str(actor.get_path_to(part))
		if enabled:
			if part.has_meta("original_mobile_mesh") or not data.meshes.has(key):
				changed = changed or part.has_meta("original_mobile_mesh")
				continue
			if not data.source_signatures.has(key) or not data.source_signatures[key]==signature(part.mesh):
				continue
			var replacement: ArrayMesh = data.meshes[key]
			if replacement==null or replacement.get_surface_count()!=part.mesh.get_surface_count() or replacement.get_blend_shape_count()!=part.mesh.get_blend_shape_count():
				continue
			var compatible := true
			for b in range(part.get_blend_shape_count()):
				if replacement.get_blend_shape_name(b)!=part.mesh.get_blend_shape_name(b):
					compatible = false
					break
			if not compatible:
				continue
			var original := part.mesh
			var overrides: Array[Material] = []
			var materials: Array[Material] = []
			for s in range(original.get_surface_count()):
				var override := part.get_surface_override_material(s)
				overrides.append(override)
				materials.append(override if override!=null else original.surface_get_material(s))
			part.set_meta("original_mobile_mesh",original)
			part.set_meta("original_mobile_overrides",overrides)
			_swap(part,replacement,materials)
			changed = true
		elif part.has_meta("original_mobile_mesh"):
			var original: Mesh = part.get_meta("original_mobile_mesh")
			var overrides: Array = part.get_meta("original_mobile_overrides")
			_swap(part,original,overrides)
			part.remove_meta("original_mobile_mesh")
			part.remove_meta("original_mobile_overrides")
	return changed if enabled else true

static func _swap(part: MeshInstance3D,replacement: Mesh,materials: Array) -> void:
	var values: Dictionary = {}
	for b in range(part.get_blend_shape_count()):
		values[part.mesh.get_blend_shape_name(b)] = part.get_blend_shape_value(b)
	part.mesh = replacement
	for s in range(materials.size()):
		part.set_surface_override_material(s,materials[s])
	for b in range(part.get_blend_shape_count()):
		var name: StringName = part.mesh.get_blend_shape_name(b)
		if values.has(name):
			part.set_blend_shape_value(b,float(values[name]))

static func description(kind: String, enabled: bool) -> String:
	var bundle := get_bundle(kind) as BUNDLE
	if bundle==null:
		return "malha original (variante leve indisponível)"
	if not enabled:
		return "original: %d triângulos / %d vértices" % [bundle.original_triangles,bundle.original_vertices]
	return "leve: %d triângulos / %d vértices (-%.0f%% tri.)" % [bundle.reduced_triangles,bundle.reduced_vertices,100.0*(1.0-float(bundle.reduced_triangles)/maxf(1.0,bundle.original_triangles))]
