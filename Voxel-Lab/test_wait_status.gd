extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await create_timer(.5).timeout
	var before:Vector3=game.player.position
	var e:=InputEventKey.new()
	e.physical_keycode=KEY_SPACE
	e.keycode=KEY_SPACE
	e.pressed=true
	Input.parse_input_event(e)
	await create_timer(.5).timeout
	if game.lan.ready_for_play or game.player.position!=before or not game.hud.text.contains("Movimento pausado") or not game.hud.text.contains("mesma versão"):
		printerr("WAIT STATUS FAIL "+game.hud.text)
		quit(1); return
	print("WAIT STATUS OK: paused preview reason and matching version/exit instruction explicit")
	quit(0)
