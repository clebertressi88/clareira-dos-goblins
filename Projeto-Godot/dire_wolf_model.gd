extends Node3D
## Dire Wolf por Literock Studios. Somente visual; IA e colisoes ficam no main.
## O asset licenciado nao e redistribuido no repositorio publico.
const MESH_VARIANTS := preload("res://mobile_mesh_variants.gd")
var use_optimized_meshes := OS.has_feature("android")
var _mesh_actor: Node3D
static var cached_scene: PackedScene
var animation_player: AnimationPlayer
static var selected_asset := ""
var attack_clip := ""
var current_clip := ""

static func _find_asset() -> String:
	if not selected_asset.is_empty() and FileAccess.file_exists(selected_asset):
		return selected_asset
	var config := ConfigFile.new()
	if config.load("user://dire_wolf_lab.cfg") == OK:
		var path := str(config.get_value("asset", "path", ""))
		if FileAccess.file_exists(path):
			return path
	for folder in [OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), OS.get_executable_path().get_base_dir(), "user://"]:
		if str(folder).is_empty():
			continue
		for filename in ["Dire_Wolf_Lite_v1.0.0.zip", "Dire_Wolf_Lite.glb"]:
			var path := str(folder).path_join(filename)
			if FileAccess.file_exists(path):
				return path
	return ""

static func _assign_owners(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		_assign_owners(child, root)

static func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null

static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

static func _cache_asset() -> bool:
	if cached_scene != null:
		return true
	var bundled := "res://modelos/dire_wolf/Dire_Wolf_Lite.glb"
	if selected_asset.is_empty() and ResourceLoader.exists(bundled, "PackedScene"):
		cached_scene = load(bundled) as PackedScene
		return cached_scene != null
	var path := _find_asset()
	if path.is_empty():
		return false
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var result: Error = ERR_INVALID_PARAMETER
	if path.get_extension().to_lower() == "zip":
		var zip := ZIPReader.new()
		if zip.open(path) != OK:
			return false
		var entry := ""
		for candidate in zip.get_files():
			if candidate.get_file().to_lower() == "dire_wolf_lite.glb":
				entry = candidate
				break
		if entry.is_empty():
			zip.close()
			return false
		var data := zip.read_file(entry)
		zip.close()
		result = document.append_from_buffer(data, "", state)
	elif path.get_extension().to_lower() == "glb":
		result = document.append_from_file(path, state)
	if result != OK:
		return false
	var imported := document.generate_scene(state)
	if not (imported is Node3D):
		if imported != null:
			imported.free()
		return false
	var skeleton := _find_skeleton(imported)
	if skeleton == null or skeleton.get_bone_count() != 35 or _find_player(imported) == null:
		imported.free()
		return false
	_assign_owners(imported, imported)
	var packed := PackedScene.new()
	var pack_error := packed.pack(imported)
	imported.free()
	if pack_error != OK:
		return false
	cached_scene = packed
	return true

static func select_asset(path: String) -> bool:
	var previous := selected_asset
	var old_scene := cached_scene
	selected_asset = path
	cached_scene = null
	if not _cache_asset():
		selected_asset = previous
		cached_scene = old_scene
		return false
	var config := ConfigFile.new()
	config.set_value("asset","path",path)
	config.save("user://dire_wolf_lab.cfg")
	return true

func install() -> bool:
	if not _cache_asset():
		return false
	var instance := cached_scene.instantiate() as Node3D
	if instance == null:
		return false
	animation_player = _find_player(instance)
	var skeleton := _find_skeleton(instance)
	if animation_player == null or skeleton == null or skeleton.get_bone_count() != 35:
		push_warning("DIRE WOLF: rig mismatch; bones=%d, animation_player=%s" % [skeleton.get_bone_count() if skeleton != null else -1, str(animation_player != null)])
		instance.free()
		animation_player = null
		return false
	for action in ["idle_loop", "walk_loop", "run_loop", "bite"]:
		if _clip(action).is_empty():
			push_warning("DIRE WOLF: missing animation %s; imported clips=%s" % [action, str(animation_player.get_animation_list())])
			instance.free()
			animation_player = null
			return false
	# Orientacao fora da arvore animada: o root do GLB nunca pode sobrescrever
	# a rotacao do controlador. O focinho original aponta +Z (mouth_socket),
	# enquanto a IA e o collider usam -Z.
	var orientation := Node3D.new()
	orientation.name = "OrientacaoFocinho"
	orientation.rotation.y = PI
	orientation.scale = Vector3.ONE * 0.70
	add_child(orientation)
	orientation.add_child(instance)
	_mesh_actor = instance
	if use_optimized_meshes:
		set_optimized_meshes(true)
	attack_clip = _clip("bite")
	_play("idle_loop", true)
	return true

func set_optimized_meshes(enabled: bool) -> bool:
	use_optimized_meshes = enabled
	return MESH_VARIANTS.apply(_mesh_actor,"wolf",enabled)

func _clip(action: String) -> String:
	if not is_instance_valid(animation_player):
		return ""
	# O importador de cenas Godot pode retirar o sufixo _loop dos clips.
	# Aceitar somente os nomes equivalentes, sem substituir uma acao por outra.
	var expected := action.to_lower()
	var base := expected.trim_suffix("_loop")
	var clips := animation_player.get_animation_list()
	for clip in clips:
		if clip.get_file().to_lower() == expected:
			return clip
	if expected.ends_with("_loop"):
		for clip in clips:
			var name_key := clip.get_file().to_lower().replace("-", "_").replace(" ", "_")
			if name_key == base or name_key == expected:
				return clip
	return ""

func _play(action: String, loop: bool, speed: float = 1.0) -> void:
	var clip := _clip(action)
	if clip.is_empty():
		return
	var anim := animation_player.get_animation(clip)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	if current_clip != clip or not animation_player.is_playing():
		animation_player.speed_scale = speed
		animation_player.play(clip, 0.12)
		current_clip = clip
	else:
		animation_player.speed_scale = speed

func bite() -> void:
	if not is_instance_valid(animation_player):
		return
	animation_player.speed_scale = 1.0
	animation_player.stop()
	current_clip = ""
	_play("bite", false)

func animate(velocity: Vector3) -> void:
	if not is_instance_valid(animation_player):
		return
	if current_clip == attack_clip and animation_player.is_playing():
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.15:
		_play("idle_loop", true)
	elif speed < 1.7:
		_play("walk_loop", true, clampf(speed / 1.15, 0.65, 1.35))
	else:
		_play("run_loop", true, clampf(speed / 2.25, 0.75, 1.35))
