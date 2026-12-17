extends Node3D
const DIR := "res://experimentos/modelos_leves/gerados/"
var actors := Node3D.new()
var model_kind := "goblin"
var variant := "leve"
var motion := "idle"
var amount := 1
var split := true
var camera: Camera3D
var info: Label
var perf: Label
var report: Dictionary = {}
var models := {}
var players: Array[AnimationPlayer] = []
var peak := 0.0
var window := 0.0
var frame_start := 0
var frames_window := 0
var results: Dictionary = {}
var warmup := 0.0

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var file := FileAccess.open(DIR+"report.json",FileAccess.READ)
	if file!=null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			report=parsed
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#77857e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=0.65
	world.environment=env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-50,-35,0)
	sun.light_energy=1.0
	add_child(sun)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size=Vector2(80,80)
	floor.mesh=plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("#58634e")
	floor.material_override=mat
	add_child(floor)
	add_child(actors)
	camera=Camera3D.new()
	camera.current=true
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position=Vector2(12,12)
	layer.add_child(panel)
	var controls := VBoxContainer.new()
	panel.add_child(controls)
	var title := Label.new()
	title.text="LABORATORIO DE MODELOS LEVES"
	title.add_theme_font_size_override("font_size",18)
	controls.add_child(title)
	make_button(controls,"Goblin",func(): model_kind="goblin"; rebuild())
	make_button(controls,"Lobo",func(): model_kind="wolf"; rebuild())
	make_button(controls,"Comparar lado a lado (1+1)",func(): split=true; amount=1; rebuild())
	make_button(controls,"Somente original",func(): split=false; variant="original"; rebuild())
	make_button(controls,"Somente leve",func(): split=false; variant="leve"; rebuild())
	for count in [1,10,30]:
		make_button(controls,"Instancias: "+str(count),func(): amount=count; split=false; rebuild())
	for action in ["idle","walk","run","attack"]:
		make_button(controls,{"idle":"Parado","walk":"Andar","run":"Correr","attack":"Atacar"}[action],func(): motion=action; play_motion(); reset_stats())
	info=Label.new()
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x=320
	controls.add_child(info)
	perf=Label.new()
	controls.add_child(perf)
	rebuild()

func make_button(parent: Node, title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text=title
	button.pressed.connect(callback)
	parent.add_child(button)

func get_model(kind: String, form: String) -> PackedScene:
	var key := kind+"_"+form
	if not models.has(key):
		models[key]=load(DIR+key+".scn")
	return models[key] as PackedScene

func add_actor(form: String, position_at: Vector3) -> void:
	var scene := get_model(model_kind,form)
	if scene==null:
		return
	var model := scene.instantiate() as Node3D
	actors.add_child(model)
	model.position=position_at
	if not split:
		for node in model.find_children("*","AnimationPlayer",true,false):
			players.append(node as AnimationPlayer)
		return
	var label := Label3D.new()
	label.text="ORIGINAL" if form=="original" else "LEVE"
	label.position=Vector3(0,2.1,0)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=36
	label.pixel_size=0.006
	model.add_child(label)
	for node in model.find_children("*","AnimationPlayer",true,false):
		players.append(node as AnimationPlayer)

func rebuild() -> void:
	for child in actors.get_children():
		actors.remove_child(child)
		child.queue_free()
	players.clear()
	if split:
		add_actor("original",Vector3(-1.5,0,0))
		add_actor("leve",Vector3(1.5,0,0))
	else:
		var columns := ceili(sqrt(float(amount)))
		for i in range(amount):
			add_actor(variant,Vector3((float(i%columns)-float(columns-1)*0.5)*2.8,0,float(i/columns)*2.8))
	var span := 5.0 if split else maxf(4.0,sqrt(float(amount))*2.8)
	camera.position=Vector3(0,span*0.65,span*1.25)
	camera.look_at(Vector3(0,0.8,span*0.25 if not split and amount>1 else 0))
	var data: Dictionary = report.get(model_kind,{})
	var before: Dictionary = data.get("before",{})
	var after: Dictionary = data.get("after",{})
	info.text="%s\nOriginal: %s ossos / %s triangulos\nLeve: %s ossos / %s triangulos\nVertices: %s -> %s\n%s" % [model_kind,before.get("bones","?"),before.get("triangles","?"),after.get("bones","?"),after.get("triangles","?"),before.get("vertices","?"),after.get("vertices","?"),"Comparacao visual" if split else "%s x %d" % [variant,amount]]
	play_motion()
	reset_stats()

func reset_stats() -> void:
	warmup=2.0
	peak=0.0
	window=0.0
	frames_window=0
	frame_start=0

func play_motion() -> void:
	var wanted: String
	if model_kind=="goblin":
		wanted={"idle":"A000_Idle","walk":"A-02_Walking","run":"A-01_Running","attack":"A219_Right_hand_Sword_Slash"}[motion]
	else:
		wanted="bite" if motion=="attack" else motion
	for player in players:
		for clip in player.get_animation_list():
			if clip.get_file().to_lower().trim_suffix("_loop")==wanted.to_lower():
				player.stop()
				player.speed_scale=1.0
				# Every action loops in the benchmark; gameplay animation settings are untouched.
				player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
				player.play(clip)
				break

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := float(now-frame_start)/1000.0 if frame_start>0 else 0.0
	frame_start=now
	if warmup>0.0:
		warmup-=delta
		perf.text="Estabilizando..."
		return
	peak=maxf(peak,ms)
	window+=ms/1000.0
	frames_window+=1
	if window>=3.0:
		var avg := window*1000.0/maxi(frames_window,1)
		var fps := frames_window/window
		var key := "%s/%s/%d" % [model_kind,motion,amount]
		var extra := ""
		if not split:
			if not results.has(key):
				results[key]={}
			results[key][variant]=avg
			var pair: Dictionary=results[key]
			if pair.has("original") and pair.has("leve"):
				extra="\nOriginal %.2f ms | Leve %.2f ms" % [pair.original,pair.leve]
		perf.text="%.1f FPS | medio %.2f ms | pior %.1f ms\nDraw calls: %d%s" % [fps,avg,peak,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),extra]
		peak=0.0
		window=0.0
		frames_window=0

