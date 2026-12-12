extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func fail(reason: String) -> void:
	printerr("CREATURE LAB FAIL: "+reason)
	quit(1)

func _run() -> void:
	var scene := load("res://experimentos/goblin_skin_teste.tscn") as PackedScene
	if scene==null:
		fail("Cena atual ausente")
		return
	var lab := scene.instantiate() as Node3D
	root.add_child(lab)
	await process_frame
	var characters: Array = lab.get("characters")
	if characters.size()!=2:
		fail("Esperados dois goblins atuais")
		return
	lab.call("_set_view","goblins")
	lab.call("_set_motion","run")
	lab.call("_process",0.17)
	lab.call("_rotate")
	lab.call("_sword")
	lab.call("_shield")
	for character in characters:
		if not bool(character.get_meta("modelo_skirmisher",false)):
			fail("Laboratorio nao usa o modelo atual")
			return
		var skeleton := character.call("get_skeleton") as Skeleton3D
		var animator := character.call("get_animation_player") as AnimationPlayer
		if skeleton==null or skeleton.get_bone_count()!=24 or animator==null:
			fail("Rig atual incompleto")
			return
		var swords: Array = character.get("sword_parts")
		var shields: Array = character.get("shield_parts")
		if swords.is_empty() or shields.is_empty() or not swords[0].visible or not shields[0].visible:
			fail("Equipamentos atuais ausentes")
			return
	print("CREATURE LAB OK: dois Skirmishers atuais, rig, animacao, camera e equipamentos")
	quit(0)
