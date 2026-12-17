extends RefCounted
## Gera recursos derivados da malha, sem alterar a cena, skin ou animacoes originais.
## Usado SOMENTE na compilacao. A execucao do jogo nao simplifica geometria.
const TARGET_RATIO := 0.55
const MIN_TRIANGLES := 180

static func triangle_count(mesh: Mesh) -> int:
	var total := 0
	for surface in range(mesh.get_surface_count()):
		var a := mesh.surface_get_arrays(surface)
		if a.size()!=Mesh.ARRAY_MAX:
			continue
		if mesh is ArrayMesh and mesh.surface_get_primitive_type(surface)!=Mesh.PRIMITIVE_TRIANGLES:
			continue
		var indices: Variant = a[Mesh.ARRAY_INDEX]
		var vertices: Variant = a[Mesh.ARRAY_VERTEX]
		if indices!=null and not indices.is_empty():
			total += int(indices.size()/3.0)
		elif vertices!=null:
			total += int(vertices.size()/3.0)
	return total

static func vertex_count(mesh: Mesh) -> int:
	var total := 0
	for surface in range(mesh.get_surface_count()):
		var a := mesh.surface_get_arrays(surface)
		if a.size()==Mesh.ARRAY_MAX and a[Mesh.ARRAY_VERTEX]!=null:
			total += a[Mesh.ARRAY_VERTEX].size()
	return total

static func _compact(source: Array, old_count: int, used: PackedInt32Array) -> Array:
	# Cada canal pode ter 1, 4 ou 8 elementos por vertice, ou bytes customizados.
	var result: Array = []
	result.resize(Mesh.ARRAY_MAX)
	for channel in range(Mesh.ARRAY_MAX):
		if channel==Mesh.ARRAY_INDEX:
			continue
		var value: Variant = source[channel]
		if value==null or value.is_empty():
			continue
		if value.size()%old_count!=0:
			return []
		var stride := int(value.size()/float(old_count))
		var dst: Variant = value.slice(0,0)
		dst.resize(used.size()*stride)
		for i in range(used.size()):
			for n in range(stride):
				dst[i*stride+n] = value[used[i]*stride+n]
		result[channel] = dst
	return result

static func simplify(original: ArrayMesh) -> ArrayMesh:
	if original==null or triangle_count(original)<MIN_TRIANGLES:
		return original
	var imp := ImporterMesh.from_mesh(original)
	if imp==null:
		return original
	var missing_lods := false
	for s in range(imp.get_surface_count()):
		if imp.get_surface_primitive_type(s)==Mesh.PRIMITIVE_TRIANGLES and imp.get_surface_lod_count(s)==0:
			missing_lods = true
			break
	if missing_lods:
		imp.generate_lods(25.0,25.0,[])
	var result := ArrayMesh.new()
	result.resource_name = original.resource_name+"_MobileLite"
	result.blend_shape_mode = original.blend_shape_mode
	for b in range(original.get_blend_shape_count()):
		result.add_blend_shape(original.get_blend_shape_name(b))
	var reduced := false
	for s in range(original.get_surface_count()):
		var arrays := imp.get_surface_arrays(s)
		var count: int = arrays[Mesh.ARRAY_VERTEX].size()
		var original_indices: Variant = arrays[Mesh.ARRAY_INDEX]
		var shapes: Array[Array] = []
		for b in range(imp.get_blend_shape_count()):
			shapes.append(imp.get_surface_blend_shape_arrays(s,b))
		var original_size: int = count if original_indices==null else original_indices.size()
		if original_size==0:
			original_size = count
		var lods: Dictionary = {}
		var selected := PackedInt32Array()
		var best := 10.0
		if imp.get_surface_primitive_type(s)==Mesh.PRIMITIVE_TRIANGLES and original_size>=MIN_TRIANGLES*3:
			for l in range(imp.get_surface_lod_count(s)):
				var candidate := imp.get_surface_lod_indices(s,l)
				var ratio := float(candidate.size())/float(original_size)
				# Nao aceita reducoes extremas nem LODs quase identicos.
				if ratio<0.32 or ratio>0.85 or candidate.size()%3!=0:
					continue
				if absf(ratio-TARGET_RATIO)<best:
					best = absf(ratio-TARGET_RATIO)
					selected = candidate
		if not selected.is_empty():
			var remap := PackedInt32Array()
			remap.resize(count)
			remap.fill(-1)
			var used := PackedInt32Array()
			var new_indices := PackedInt32Array()
			new_indices.resize(selected.size())
			var valid := true
			for i in range(selected.size()):
				var old := selected[i]
				if old<0 or old>=count:
					valid = false
					break
				if remap[old]<0:
					remap[old] = used.size()
					used.append(old)
				new_indices[i] = remap[old]
			if valid and used.size()>=3:
				var compacted := _compact(arrays,count,used)
				var new_shapes: Array[Array] = []
				if not compacted.is_empty():
					for shape in shapes:
						var compact_shape := _compact(shape,count,used)
						if compact_shape.is_empty():
							valid = false
							break
						new_shapes.append(compact_shape)
					if valid:
						compacted[Mesh.ARRAY_INDEX] = new_indices
						arrays = compacted
						shapes = new_shapes
						reduced = true
						# Preserva LODs menores quando todos os indices estao no novo buffer.
						for l in range(imp.get_surface_lod_count(s)):
							var lower := imp.get_surface_lod_indices(s,l)
							if lower.size()>=selected.size() or lower.is_empty():
								continue
							var mapped := PackedInt32Array()
							for old in lower:
								if old<0 or old>=count or remap[old]<0:
									mapped.clear()
									break
								mapped.append(remap[old])
							if not mapped.is_empty():
								lods[imp.get_surface_lod_size(s,l)] = mapped
		if arrays[Mesh.ARRAY_VERTEX].size()==count and lods.is_empty() and selected.is_empty():
			for l in range(imp.get_surface_lod_count(s)):
				lods[imp.get_surface_lod_size(s,l)] = imp.get_surface_lod_indices(s,l)
		# Marcadores de formato, incluindo oito pesos e canais customizados.
		var flags := imp.get_surface_format(s) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (4095 << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		var before := result.get_surface_count()
		result.add_surface_from_arrays(imp.get_surface_primitive_type(s),arrays,shapes,lods,flags)
		if result.get_surface_count()!=before+1:
			return original
		result.surface_set_material(s,original.surface_get_material(s))
		result.surface_set_name(s,original.surface_get_name(s))
	if not reduced or triangle_count(result)>=triangle_count(original) or vertex_count(result)>vertex_count(original):
		return original
	result.custom_aabb = original.custom_aabb
	return result
