extends RefCounted
## Isolated experimental reducer. Never modifies source meshes/animations or production scenes.
## Keep all retained bone rests and hierarchy; only prune terminal joints, remapping skin weights to a retained ancestor.
const MAX_LEAF_WEIGHT := 0.035

static func meshes(root: Node) -> Array[Node]:
	return root.find_children("*","MeshInstance3D",true,false)

static func stats(root: Node) -> Dictionary:
	var result := {"bones":0,"triangles":0,"vertices":0,"surfaces":0,"tracks":0,"meshes":0}
	for node in root.find_children("*","Skeleton3D",true,false):
		result.bones += (node as Skeleton3D).get_bone_count()
	for node in meshes(root):
		var part := node as MeshInstance3D
		if part.mesh==null:
			continue
		result.meshes += 1
		for i in range(part.mesh.get_surface_count()):
			var a: Array = part.mesh.surface_get_arrays(i)
			if a[Mesh.ARRAY_VERTEX]==null:
				continue
			result.vertices += a[Mesh.ARRAY_VERTEX].size()
			var ix: Variant = a[Mesh.ARRAY_INDEX]
			result.triangles += int((ix.size() if ix!=null and not ix.is_empty() else a[Mesh.ARRAY_VERTEX].size())/3)
			result.surfaces += 1
	for node in root.find_children("*","AnimationPlayer",true,false):
		var player := node as AnimationPlayer
		for clip in player.get_animation_list():
			result.tracks += player.get_animation(clip).get_track_count()
	return result

static func bound_bone(skin: Skin, slot: int, rig: Skeleton3D) -> int:
	if slot<0 or slot>=skin.get_bind_count():
		return -1
	var n := skin.get_bind_name(slot)
	if not n.is_empty():
		return rig.find_bone(n)
	return skin.get_bind_bone(slot)

static func protected_name(n: String) -> bool:
	var lower := n.to_lower()
	for word in ["head","jaw","mouth","neck","spine","pelvis","hip","hand","foot","paw","wrist","ankle","elbow","knee","shoulder","root","weapon","socket"]:
		if lower.contains(word):
			return true
	return false

static func select_bones(root: Node, rig: Skeleton3D, target: int) -> Dictionary:
	var count := rig.get_bone_count()
	var parents := PackedInt32Array()
	var names := PackedStringArray()
	var rests: Array[Transform3D] = []
	var totals := PackedFloat32Array()
	totals.resize(count)
	var protected := {}
	var keep := {}
	for i in range(count):
		parents.append(rig.get_bone_parent(i))
		names.append(rig.get_bone_name(i))
		rests.append(rig.get_bone_rest(i))
		keep[i]=true
		if parents[i]<0 or protected_name(names[i]):
			protected[i]=true
	for node in rig.find_children("*","BoneAttachment3D",true,false):
		var attachment := node as BoneAttachment3D
		var idx := rig.find_bone(attachment.bone_name)
		if idx<0:
			idx=attachment.bone_idx
		if idx>=0:
			protected[idx]=true
	var total := 0.0
	for node in meshes(root):
		var part := node as MeshInstance3D
		if part.mesh==null or part.skin==null or part.get_node_or_null(part.skeleton)!=rig:
			continue
		for surface in range(part.mesh.get_surface_count()):
			var a: Array = part.mesh.surface_get_arrays(surface)
			if a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_WEIGHTS]==null:
				continue
			var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			for k in range(ids.size()):
				var bone := bound_bone(part.skin,ids[k],rig)
				if bone>=0 and bone<count:
					totals[bone]+=weights[k]
					total+=weights[k]
	var removed := PackedStringArray()
	var removed_weight := 0.0
	while keep.size()>target:
		var candidate := -1
		for i in range(count):
			if not keep.has(i) or protected.has(i) or parents[i]<0:
				continue
			var leaf := true
			for child in range(count):
				if keep.has(child) and parents[child]==i:
					leaf=false
					break
			if not leaf or totals[i]>maxf(1.0,total*MAX_LEAF_WEIGHT):
				continue
			if candidate<0 or totals[i]<totals[candidate]:
				candidate=i
		if candidate<0 or removed_weight+totals[candidate]>maxf(1.0,total*0.08):
			break
		removed_weight+=totals[candidate]
		keep.erase(candidate)
		removed.append(names[candidate])
	var map := PackedInt32Array()
	var new_indices := {}
	for i in range(count):
		if keep.has(i):
			new_indices[i]=new_indices.size()
	for i in range(count):
		var ancestor := i
		while not keep.has(ancestor):
			ancestor=parents[ancestor]
		map.append(ancestor)
	return {"keep":keep,"parents":parents,"names":names,"rests":rests,"map":map,"new_indices":new_indices,"removed":removed,"weight_fraction":removed_weight/maxf(total,1.0)}

static func remap_skin(part: MeshInstance3D, rig: Skeleton3D, plan: Dictionary) -> Dictionary:
	var old := part.skin
	var output := Skin.new()
	var map := PackedInt32Array()
	var slots := {}
	for i in range(old.get_bind_count()):
		var bone := bound_bone(old,i,rig)
		if bone<0 or bone>=rig.get_bone_count():
			return {}
		var ancestor: int = plan.map[bone]
		if not slots.has(ancestor):
			slots[ancestor]=output.get_bind_count()
			# Transform original inverse bind to the ancestor's coordinate system.
			var pose := rig.get_bone_global_rest(ancestor).affine_inverse()*rig.get_bone_global_rest(bone)*old.get_bind_pose(i)
			output.add_bind(int(plan.new_indices[ancestor]),pose)
		map.append(int(slots[ancestor]))
	return {"skin":output,"slots":map}

static func remap_weights(a: Array, slots: PackedInt32Array) -> bool:
	if a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_WEIGHTS]==null:
		return true
	var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	if n==0 or ids.size()!=weights.size() or ids.size()%n!=0:
		return false
	var stride := int(ids.size()/n)
	if stride!=4 and stride!=8:
		return false
	for v in range(n):
		var sums := {}
		for k in range(stride):
			var at := v*stride+k
			if weights[at]<=0.0:
				continue
			if ids[at]<0 or ids[at]>=slots.size():
				return false
			var slot := slots[ids[at]]
			sums[slot]=float(sums.get(slot,0.0))+weights[at]
		var keys: Array = sums.keys()
		keys.sort_custom(func(x,y): return sums[x]>sums[y])
		var total := 0.0
		for k in range(mini(stride,keys.size())):
			total+=float(sums[keys[k]])
		for k in range(stride):
			var at := v*stride+k
			ids[at]=int(keys[k]) if k<keys.size() else 0
			weights[at]=float(sums[keys[k]])/maxf(total,0.000001) if k<keys.size() else 0.0
	a[Mesh.ARRAY_BONES]=ids
	a[Mesh.ARRAY_WEIGHTS]=weights
	return true

static func compact(a: Array, order: PackedInt32Array, count: int) -> Array:
	var result := a.duplicate()
	for slot in range(Mesh.ARRAY_MAX):
		if slot==Mesh.ARRAY_INDEX or a[slot]==null or a[slot].is_empty():
			continue
		var source: Variant = a[slot]
		if source.size()%count!=0:
			return []
		var stride := int(source.size()/count)
		var dest: Variant = source.slice(0,0)
		dest.resize(order.size()*stride)
		for i in range(order.size()):
			for j in range(stride):
				dest[i*stride+j]=source[order[i]*stride+j]
		result[slot]=dest
	return result

static func reduce_mesh(source: Mesh, ratio: float, slots: PackedInt32Array) -> ArrayMesh:
	if not source is ArrayMesh:
		return null
	var importer := ImporterMesh.from_mesh(source)
	if importer==null:
		return null
	importer.generate_lods(25.0,0.0,[])
	var output := ArrayMesh.new()
	for blend in range(importer.get_blend_shape_count()):
		output.add_blend_shape(importer.get_blend_shape_name(blend))
	output.blend_shape_mode=importer.get_blend_shape_mode()
	for i in range(importer.get_surface_count()):
		var a := importer.get_surface_arrays(i)
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		if n==0 or importer.get_surface_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:
			return null
		var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty():
			indices.resize(n)
			for j in range(n):
				indices[j]=j
		var best := indices
		var distance := absf(1.0-ratio)
		for lod in range(importer.get_surface_lod_count(i)):
			var alternative := importer.get_surface_lod_indices(i,lod)
			var fraction := float(alternative.size())/float(indices.size())
			if fraction>=ratio*0.65 and fraction<1.0 and absf(fraction-ratio)<distance:
				best=alternative
				distance=absf(fraction-ratio)
		if not slots.is_empty() and not remap_weights(a,slots):
			return null
		var order := PackedInt32Array()
		var mapped := PackedInt32Array()
		var seen := {}
		for old in best:
			if old<0 or old>=n:
				return null
			if not seen.has(old):
				seen[old]=order.size()
				order.append(old)
			mapped.append(int(seen[old]))
		var reduced := compact(a,order,n)
		if reduced.is_empty():
			return null
		reduced[Mesh.ARRAY_INDEX]=mapped
		var blends: Array[Array] = []
		for blend in range(importer.get_blend_shape_count()):
			var shape := compact(importer.get_surface_blend_shape_arrays(i,blend),order,n)
			if shape.is_empty():
				return null
			blends.append(shape)
		# Keep custom vertex formats and 8-weight flag, not compression/layout flags.
		var flags: int = importer.get_surface_format(i) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (0xfff << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,reduced,blends,{},flags)
		if output.get_surface_count()!=i+1:
			return null
		output.surface_set_material(i,importer.get_surface_material(i))
		output.surface_set_name(i,importer.get_surface_name(i))
	return output

static func prune_tracks(root: Node, rig: Skeleton3D, removed: PackedStringArray) -> void:
	for node in root.find_children("*","AnimationPlayer",true,false):
		var player := node as AnimationPlayer
		var origin := player.get_node_or_null(player.root_node)
		if origin==null:
			continue
		player.stop()
		for library_name in player.get_animation_library_list():
			var original := player.get_animation_library(library_name)
			var library := AnimationLibrary.new()
			for clip in original.get_animation_list():
				var animation := original.get_animation(clip).duplicate(true) as Animation
				for t in range(animation.get_track_count()-1,-1,-1):
					var path := animation.track_get_path(t)
					if path.get_subname_count()==1 and removed.has(str(path.get_subname(0))) and origin.get_node_or_null(NodePath(path.get_concatenated_names()))==rig:
						animation.remove_track(t)
				library.add_animation(clip,animation)
			player.remove_animation_library(library_name)
			player.add_animation_library(library_name,library)

static func optimize(root: Node3D, ratio: float, target_bones: int) -> Dictionary:
	var rigs := root.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1:
		return {"ok":false,"reason":"expected one skeleton"}
	var rig := rigs[0] as Skeleton3D
	var plan := select_bones(root,rig,target_bones)
	var prepared := []
	for node in meshes(root):
		var part := node as MeshInstance3D
		if part.mesh==null or not part.mesh is ArrayMesh:
			continue
		var skin_data := {}
		var slots := PackedInt32Array()
		if part.skin!=null:
			if part.get_node_or_null(part.skeleton)!=rig:
				return {"ok":false,"reason":"unexpected skin skeleton"}
			skin_data=remap_skin(part,rig,plan)
			if skin_data.is_empty():
				return {"ok":false,"reason":"invalid skin binds"}
			slots=skin_data.slots
		var mesh := reduce_mesh(part.mesh,ratio,slots)
		if mesh==null:
			return {"ok":false,"reason":"mesh reduction failed: "+str(part.name)}
		prepared.append({"part":part,"mesh":mesh,"skin":skin_data.get("skin")})
	var attachments := {}
	for node in rig.find_children("*","BoneAttachment3D",true,false):
		var attachment := node as BoneAttachment3D
		var name := attachment.bone_name
		if name.is_empty() and attachment.bone_idx>=0:
			name=rig.get_bone_name(attachment.bone_idx)
		attachments[attachment]=name
	prune_tracks(root,rig,plan.removed)
	rig.clear_bones()
	for i in range(plan.names.size()):
		if plan.keep.has(i):
			rig.add_bone(plan.names[i])
	for i in range(plan.names.size()):
		if not plan.keep.has(i):
			continue
		var idx: int = plan.new_indices[i]
		var parent: int = plan.parents[i]
		if parent>=0:
			rig.set_bone_parent(idx,int(plan.new_indices[parent]))
		rig.set_bone_rest(idx,plan.rests[i])
	rig.reset_bone_poses()
	for node in attachments:
		var attachment := node as BoneAttachment3D
		attachment.bone_name=attachments[node]
		attachment.bone_idx=rig.find_bone(attachments[node])
	for row in prepared:
		var part: MeshInstance3D = row.part
		part.mesh=row.mesh
		if row.skin!=null:
			part.skin=row.skin
	return {"ok":true,"removed":plan.removed,"weight_fraction":plan.weight_fraction,"stats":stats(root)}
