extends Node3D
# Finite prototype; each 16x16 sector is one mesh and one collision body.
# Procedural layers and edits are data, never a Node per block.
const WALK_SPEED := 5.7
const RUN_SPEED := 7.5
const SIZE := 16
const MIN_X := -32
const MAX_X := 32
const MIN_Z := -32
const MAX_Z := 32
const MIN_Y := -12
const MAX_Y := 8
const AIR := 0
const GRASS := 1
const DIRT := 2
const STONE := 3
const BEDROCK := 4
const FACE_DATA := [
	[Vector3i(0,0,1),Vector3.RIGHT,Vector3.UP],
	[Vector3i(0,0,-1),Vector3.LEFT,Vector3.UP],
	[Vector3i(1,0,0),Vector3.FORWARD,Vector3.UP],
	[Vector3i(-1,0,0),Vector3.BACK,Vector3.UP],
	[Vector3i(0,1,0),Vector3.RIGHT,Vector3.FORWARD],
	[Vector3i(0,-1,0),Vector3.RIGHT,Vector3.BACK]
]
const COLORS := [Color.TRANSPARENT,Color("#79984d"),Color("#94704c"),Color("#7f878b"),Color("#3f4447")]
var changes: Dictionary = {}
var chunks: Dictionary = {}
var material := StandardMaterial3D.new()
var player: CharacterBody3D
var camera: Camera3D
var hud: Label
var stone_count := 0
var dirt_count := 0
var grass_count := 0
var look_pitch := 0.0
var mesh_ms := 0.0
var hit_text := ""
var hud_timer := 0.0

func height_at(x: int,z: int) -> int:
	return 1+floori(sin(float(x)*.15)*1.8+cos(float(z)*.14)*1.8+sin(float(x+z)*.11)*.8)

func block_at(p: Vector3i) -> int:
	if p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or p.y<MIN_Y or p.y>MAX_Y:
		return AIR
	if changes.has(p):
		return int(changes[p])
	if p.y==MIN_Y:
		return BEDROCK
	var top := height_at(p.x,p.z)
	if p.y>top:
		return AIR
	if p.y==top:
		return GRASS
	if p.y>=top-3:
		return DIRT
	return STONE

func sector_at(p: Vector3i) -> Vector2i:
	return Vector2i(floori(float(p.x)/SIZE),floori(float(p.z)/SIZE))

func build_sector(key: Vector2i) -> void:
	var start := Time.get_ticks_usec()
	var body: StaticBody3D
	if chunks.has(key):
		body = chunks[key]
	else:
		body = StaticBody3D.new()
		body.name = "Chunk_%d_%d" % [key.x,key.y]
		add_child(body)
		var shape := CollisionShape3D.new()
		shape.name = "Collision"
		body.add_child(shape)
		var node := MeshInstance3D.new()
		node.name = "Mesh"
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(node)
		chunks[key] = body
	var visual := body.get_node("Mesh") as MeshInstance3D
	var collider := body.get_node("Collision") as CollisionShape3D
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := 0
	for z in range(key.y*SIZE,(key.y+1)*SIZE):
		for x in range(key.x*SIZE,(key.x+1)*SIZE):
			for y in range(MIN_Y,MAX_Y+1):
				var p := Vector3i(x,y,z)
				var kind := block_at(p)
				if kind==AIR:
					continue
				for face: Array in FACE_DATA:
					var n: Vector3i = face[0]
					if block_at(p+n)!=AIR:
						continue
					var normal := Vector3(n)
					var u: Vector3 = face[1]
					var v: Vector3 = face[2]
					var center := Vector3(p)+Vector3.ONE*.5+normal*.5
					var corners: Array[Vector3] = [center-u*.5-v*.5,center+u*.5-v*.5,center+u*.5+v*.5,center-u*.5+v*.5]
					var color: Color = COLORS[kind]
					if kind==GRASS and n.y<=0:
						color = COLORS[DIRT]
					var variation := 0.91+float(absi(hash(p))%19)*.01
					st.set_color(color*Color(variation,variation,variation,1.0))
					st.set_normal(normal)
					for index in [0,2,1,0,3,2]:
						st.add_vertex(corners[index])
					faces+=1
	if faces==0:
		visual.mesh=null
		collider.shape=null
	else:
		var mesh := st.commit()
		visual.mesh=mesh
		collider.shape=mesh.create_trimesh_shape()
	mesh_ms=float(Time.get_ticks_usec()-start)/1000.0
	body.set_meta("faces",faces)

func dig_block(p: Vector3i) -> int:
	var kind := block_at(p)
	if kind==AIR or kind==BEDROCK:
		return AIR
	changes[p]=AIR
	var keys: Dictionary = {sector_at(p):true}
	for offset in [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,0,1),Vector3i(0,0,-1)]:
		keys[sector_at(p+Vector3i(offset))]=true
	for key: Vector2i in keys:
		if chunks.has(key):
			build_sector(key)
	match kind:
		DIRT: dirt_count+=1
		STONE: stone_count+=1
		GRASS: grass_count+=1
	return kind

func _ready() -> void:
	get_window().title = "Clareira - Laboratorio Voxel 0.1.1"
	material.vertex_color_use_as_albedo=true
	material.roughness=1.0
	var environment := Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#9bbcc5")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#d6e5d9")
	environment.ambient_light_energy=.75
	var world := WorldEnvironment.new()
	world.environment=environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-50,-35,0)
	sun.shadow_enabled=false
	add_child(sun)
	for z in range(-2,2):
		for x in range(-2,2):
			build_sector(Vector2i(x,z))
	player=CharacterBody3D.new()
	player.name="Player"
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius=.30
	shape.height=1.65
	collision.shape=shape
	collision.position.y=.825
	player.add_child(collision)
	camera=Camera3D.new()
	camera.position.y=1.52
	camera.current=true
	camera.far=96.0
	player.add_child(camera)
	add_child(player)
	player.position=Vector3(.5,float(height_at(0,0))+1.05,.5)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud=Label.new()
	hud.position=Vector2(15,12)
	hud.add_theme_font_size_override("font_size",20)
	hud.add_theme_color_override("font_outline_color",Color.BLACK)
	hud.add_theme_constant_override("outline_size",6)
	canvas.add_child(hud)
	var cross := Label.new()
	cross.text="+"
	cross.add_theme_font_size_override("font_size",28)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	canvas.add_child(cross)
	if not OS.has_feature("headless"):
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	hud_update()

func movement_speed(running: bool) -> float:
	return RUN_SPEED if running else WALK_SPEED

func _physics_process(dt: float) -> void:
	if not is_instance_valid(player):
		return
	var move := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): move.z-=1.0
	if Input.is_physical_key_pressed(KEY_S): move.z+=1.0
	if Input.is_physical_key_pressed(KEY_A): move.x-=1.0
	if Input.is_physical_key_pressed(KEY_D): move.x+=1.0
	var speed := movement_speed(Input.is_physical_key_pressed(KEY_SHIFT))
	var direction := player.basis*move.normalized()
	player.velocity.x=direction.x*speed
	player.velocity.z=direction.z*speed
	if not player.is_on_floor():
		player.velocity.y-=12.0*dt
	elif Input.is_physical_key_pressed(KEY_SPACE):
		player.velocity.y=5.4
	else:
		player.velocity.y=-.05
	player.move_and_slide()
	if player.position.y<float(MIN_Y)-4.0:
		player.position=Vector3(.5,float(height_at(0,0))+2,.5)
	hud_timer+=dt
	if hud_timer>=.25:
		hud_timer=0.0
		hud_update()

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(camera):
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x*.0025)
		look_pitch=clampf(look_pitch-event.relative.y*.0025,-1.52,1.52)
		camera.rotation.x=look_pitch
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			return
		var from := camera.global_position
		var to := from-camera.global_transform.basis.z*5.0
		var query := PhysicsRayQueryParameters3D.create(from,to,1,[player.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var point: Vector3 = hit.position-hit.normal*.015
			var p := Vector3i(floori(point.x),floori(point.y),floori(point.z))
			var result := dig_block(p)
			hit_text="Coletou pedra!" if result==STONE else "Coletou terra/grama" if result!=AIR else "Camada de base não escavável"

func hud_update() -> void:
	if not is_instance_valid(hud):
		return
	hud.text="CLAREIRA • Protótipo de terreno voxel 0.1.1\n%d FPS | %d chamadas de desenho | %d setores\nÚltima atualização da malha: %.1f ms\nPedra: %d | Terra: %d | Grama: %d\nWASD: mover | Shift: correr | Espaço: pular | Clique: escavar | ESC: soltar mouse\n%s" % [Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),chunks.size(),mesh_ms,stone_count,dirt_count,grass_count,hit_text]
