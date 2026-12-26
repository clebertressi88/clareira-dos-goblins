extends Node3D
# Presentation only. The original eye Camera3D remains the authoritative
# origin for every movement, tool/weapon ray, survival and sleep calculation.
const LAN_SESSION=preload("res://lan_session.gd")
const EQUIP=preload("res://armor_equipment.gd")
const FIRST:=0
const BEHIND:=1
const FRONT:=2
const DISTANCE:=3.35
const RADIUS:=.19
const MIN_DISTANCE:=.72
var mode:=FIRST
var active:=false
var game:Node
var eye:Camera3D
var view:Camera3D
var body:MeshInstance3D
var held:MeshInstance3D
var label:Label3D
var cursor:Label
var model_source:Node
var mesh_slot:=-1
var mesh_mask:=-1
var item_kind:=-1
var solo_name:=""
var sphere:=SphereShape3D.new()
var sweep:=PhysicsShapeQueryParameters3D.new()
var ray:=PhysicsRayQueryParameters3D.new()
var distance:=DISTANCE
var initialized:=false

func bind(g:Node,first_eye:Camera3D,reticle:Label)->void:
	game=g
	eye=first_eye
	cursor=reticle
	view=Camera3D.new()
	view.name="ThirdPersonPresentation"
	add_child(view)
	# Adding a Camera3D must not transfer the first-person viewport.
	eye.make_current()
	sphere.radius=RADIUS
	sweep.shape=sphere
	sweep.margin=.018
	sweep.collision_mask=1
	sweep.collide_with_areas=false
	sweep.exclude=[game.player.get_rid()]
	ray.collision_mask=1
	ray.collide_with_areas=false
	ray.exclude=[game.player.get_rid()]
	ray.hit_back_faces=true
	initialized=true

func _prepare_body()->void:
	if is_instance_valid(body):return
	model_source=LAN_SESSION.new() # mesh builder only; never enters the tree or participates in networking
	solo_name=game.load_player_name()
	body=MeshInstance3D.new()
	body.name="LocalPlayerPresentation"
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=.9
	body.material_override=material
	game.player.add_child(body)
	body.hide()
	held=MeshInstance3D.new()
	held.name="LocalHeldItem"
	held.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(held)
	held.hide()
	label=Label3D.new()
	label.name="LocalPlayerName"
	label.position.y=2.08
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=32
	body.add_child(label)
	label.hide()

func cycle()->void:
	mode=posmod(mode+1,3)
	distance=DISTANCE
	if mode==FIRST:suspend()
	else:_prepare_body()

func suspend()->void:
	if not active:return
	if is_instance_valid(eye):eye.make_current()
	active=false
	if is_instance_valid(body):body.hide()
	if is_instance_valid(cursor):
		cursor.show()
		cursor.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

func clear_distance(origin:Vector3,offset:Vector3)->float:
	var span:=offset.length()
	if span<.001:return 0.0
	var space:=game.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	# A sphere wider than the near plane keeps corners out of thin walls,
	# even while rotating close to a player's shoulder.
	sweep.transform=Transform3D(Basis.IDENTITY,origin)
	sweep.motion=Vector3.ZERO
	if not space.intersect_shape(sweep,1).is_empty():return 0.0
	sweep.motion=offset
	var motion:=space.cast_motion(sweep)
	var clear:=span*(motion[0] if motion.size()>=1 else 0.0)
	# Supplement concave meshes/back faces with a direct center ray.
	ray.from=origin
	ray.to=origin+offset
	var hit:=space.intersect_ray(ray)
	if not hit.is_empty():clear=minf(clear,origin.distance_to(hit.position))
	clear=maxf(0.0,clear-.055)
	# Validate the stopped endpoint as well, covering an initial-overlap
	# or a new collider loaded between frames.
	sweep.motion=Vector3.ZERO
	sweep.transform.origin=origin+offset.normalized()*clear
	if not space.intersect_shape(sweep,1).is_empty():return 0.0
	return clear

func _refresh_body(dt:float)->void:
	var slot:=1
	var text:=solo_name
	if game.lan_mode and is_instance_valid(game.lan) and game.lan is LAN_SESSION:
		slot=maxi(1,int(game.lan.local_slot))
		text=str(game.lan.local_label)
	var armor:=EQUIP.mask(EQUIP.as_rows(game.worn_armor))
	if slot!=mesh_slot or armor!=mesh_mask:
		body.mesh=model_source._avatar_mesh(slot,armor)
		mesh_slot=slot
		mesh_mask=armor
	var kind:int=game.creative_held_kind()
	if kind!=item_kind:
		game.configure_held_visual(held,kind,true)
		item_kind=kind
	body.scale.y=move_toward(body.scale.y,LAN_SESSION.AVATAR_CROUCH_SCALE if game.lan_crouching else 1.0,dt*1.4)
	label.text=text
	label.visible=mode==FRONT and not text.is_empty()

func update_view(dt:float)->void:
	if not initialized:return
	if mode==FIRST or game.sleep_phase!=0 or game.lan_disconnected or game.lan_exit_pending:
		suspend()
		return
	_prepare_body()
	var origin:=eye.global_position
	var basis:=eye.global_transform.basis
	# Behind follows aim with a small shoulder offset. Front reverses only
	# the rendered view, never the player's look angles or input controls.
	var target_offset:Vector3
	if mode==BEHIND:target_offset=basis.z*DISTANCE+basis.x*.52+basis.y*.14
	else:target_offset=-basis.z*DISTANCE+basis.y*.32
	var clear:=clear_distance(origin,target_offset)
	distance=minf(clear,move_toward(distance,clear,maxf(0.0,dt)*7.5))
	# Close walls temporarily use the original camera (mode is retained).
	# Never draw an avatar or first-person ghost over the fallback view.
	if distance<MIN_DISTANCE:
		suspend()
		return
	view.far=eye.far
	view.fov=eye.fov
	view.near=eye.near
	view.global_position=origin+target_offset.normalized()*distance
	var look_at_point:Vector3
	if mode==BEHIND:look_at_point=origin-basis.z*5.0
	else:look_at_point=game.player.global_position+Vector3.UP*1.13
	if view.global_position.distance_squared_to(look_at_point)<.001:
		suspend()
		return
	var direction:Vector3=(look_at_point-view.global_position).normalized()
	var up:=Vector3.UP if absf(direction.dot(Vector3.UP))<.995 else basis.y
	view.look_at(look_at_point,up)
	if not active:view.make_current()
	active=true
	_refresh_body(dt)
	body.show()
	if is_instance_valid(game.mining_view):game.mining_view.hide()
	if is_instance_valid(cursor):
		if mode==FRONT:cursor.hide()
		else:
			# The reticle projects the ORIGINAL five-meter eye ray, rather
			# than granting an aim point from the displaced render camera.
			var hit:Dictionary=game.mining_ray()
			var aim:Vector3=hit.get("position",origin-basis.z*5.0)
			if view.is_position_behind(aim):cursor.hide()
			else:
				var spot:=view.unproject_position(aim)
				cursor.position=spot-cursor.size*.5
				cursor.show()

func _exit_tree()->void:
	if is_instance_valid(model_source):model_source.free()
