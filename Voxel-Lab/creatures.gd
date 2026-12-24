extends Node3D

# Lightweight runtime population. Dynamic mobs are derived, never written into terrain saves.
const MAX_CREATURES := 4
const DESPAWN_RANGE := 38.0
const SPAWN_COOLDOWN := 30.0
var game: Node3D
var creatures: Dictionary={}
var sector_members: Dictionary={}
var respawn_at: Dictionary={}
var meshes: Dictionary={}
var palette:=StandardMaterial3D.new()
var next_id:=1
var clock:=0.0
var population_tick:=0.0
var player_hit_timer:=0.0

func bind_world(world: Node3D) -> void:
	game=world
	palette.vertex_color_use_as_albedo=true
	palette.roughness=.92
	palette.cull_mode=BaseMaterial3D.CULL_DISABLED
	meshes["rabbit"]=make_creature_mesh("rabbit")
	meshes["wolf"]=make_creature_mesh("wolf")

func append_box(st: SurfaceTool,c: Vector3,s: Vector3,color: Color) -> void:
	var half:=s*.5
	var corners: Array[Vector3]=[
		c+Vector3(-half.x,-half.y,-half.z),c+Vector3(half.x,-half.y,-half.z),
		c+Vector3(half.x,half.y,-half.z),c+Vector3(-half.x,half.y,-half.z),
		c+Vector3(-half.x,-half.y,half.z),c+Vector3(half.x,-half.y,half.z),
		c+Vector3(half.x,half.y,half.z),c+Vector3(-half.x,half.y,half.z)]
	var faces: Array[Array]=[[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[0,1,5,4],[3,7,6,2]]
	for face: Array in faces:
		var normal: Vector3=(corners[face[1]]-corners[face[0]]).cross(corners[face[2]]-corners[face[0]]).normalized()
		st.set_normal(-normal)
		st.set_color(color)
		for i in [0,2,1,0,3,2]: st.add_vertex(corners[face[i]])

func make_creature_mesh(species: String) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if species=="rabbit":
		var fur:=Color("#b3a38d")
		append_box(st,Vector3(0,.27,-.07),Vector3(.38,.39,.49),fur)
		append_box(st,Vector3(0,.42,.20),Vector3(.33,.34,.32),fur.lightened(.1))
		append_box(st,Vector3(0,.31,.34),Vector3(.20,.16,.14),Color("#d4c8b2"))
		append_box(st,Vector3(0,.37,.42),Vector3(.075,.05,.038),Color("#915b64"))
		for side: float in [-1.,1.]:
			append_box(st,Vector3(side*.105,.71,.16),Vector3(.085,.31,.11),fur.darkened(.08))
			append_box(st,Vector3(side*.105,.72,.222),Vector3(.046,.23,.014),Color("#bb8580"))
			append_box(st,Vector3(side*.105,.48,.365),Vector3(.062,.077,.023),Color("#272d2f"))
			append_box(st,Vector3(side*.13,.08,.11),Vector3(.115,.14,.25),fur.darkened(.08))
			append_box(st,Vector3(side*.155,.09,-.22),Vector3(.16,.17,.31),fur)
		append_box(st,Vector3(0,.31,-.39),Vector3(.15,.16,.17),Color("#e4dcc8"))
	else:
		var fur:=Color("#747d80")
		append_box(st,Vector3(0,.52,-.10),Vector3(.52,.46,.86),fur)
		append_box(st,Vector3(0,.49,.23),Vector3(.45,.48,.37),fur.darkened(.08))
		append_box(st,Vector3(0,.70,.43),Vector3(.41,.38,.40),fur)
		append_box(st,Vector3(0,.57,.70),Vector3(.29,.20,.34),Color("#a4a5a0"))
		append_box(st,Vector3(0,.62,.883),Vector3(.19,.10,.06),Color("#262c30"))
		for side: float in [-1.,1.]:
			append_box(st,Vector3(side*.147,.95,.40),Vector3(.10,.24,.13),fur.darkened(.2))
			append_box(st,Vector3(side*.128,.75,.644),Vector3(.08,.062,.02),Color("#d8b56a"))
			append_box(st,Vector3(side*.17,.17,.23),Vector3(.14,.34,.16),fur.darkened(.22))
			append_box(st,Vector3(side*.17,.17,-.40),Vector3(.15,.34,.19),fur.darkened(.15))
			append_box(st,Vector3(side*.17,.065,.29),Vector3(.14,.13,.24),Color("#50585a"))
			append_box(st,Vector3(side*.17,.065,-.34),Vector3(.15,.13,.24),Color("#50585a"))
		append_box(st,Vector3(0,.47,-.64),Vector3(.13,.17,.43),fur.darkened(.13))
		append_box(st,Vector3(0,.42,-.86),Vector3(.13,.16,.16),fur.darkened(.28))
	return st.commit()

func mob_sector(pos: Vector3) -> Vector2i:
	return game.call("sector_at",Vector3i(floori(pos.x),0,floori(pos.z)))

func create_creature(species: String,pos: Vector3) -> CharacterBody3D:
	if not meshes.has(species) or creatures.size()>=MAX_CREATURES: return null
	var key:=mob_sector(pos)
	if sector_members.has(key): return null
	var body:=CharacterBody3D.new()
	body.name=("Coelho" if species=="rabbit" else "Lobo")+str(next_id)
	body.collision_layer=2
	body.collision_mask=1
	var shape:=CapsuleShape3D.new()
	shape.radius=.23 if species=="rabbit" else .32
	shape.height=.65 if species=="rabbit" else .92
	var hitbox:=CollisionShape3D.new()
	hitbox.shape=shape
	hitbox.position.y=shape.height*.5
	body.add_child(hitbox)
	var model:=MeshInstance3D.new()
	model.mesh=meshes[species]
	model.material_override=palette.duplicate()
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(model)
	add_child(body)
	body.position=pos
	body.set_meta("creature_id",next_id)
	var hp: int=30 if species=="rabbit" else 70
	creatures[next_id]={"body":body,"model":model,"species":species,"hp":hp,"max_hp":hp,"sector":key,"attack":0.0,"think":0.0,"direction":Vector3.ZERO,"phase":float(next_id),"hurt":0.0}
	sector_members[key]=next_id
	next_id+=1
	return body

func remove_creature(id: int,defeated: bool=false) -> void:
	if not creatures.has(id): return
	var entry: Dictionary=creatures[id]
	var body: CharacterBody3D=entry["body"]
	var key: Vector2i=entry["sector"]
	if sector_members.get(key)==id: sector_members.erase(key)
	if defeated:
		respawn_at[key]=clock+SPAWN_COOLDOWN
		body.collision_layer=0
	if is_instance_valid(body): body.queue_free()
	creatures.erase(id)

func target_name(body: Node3D) -> String:
	var id:=int(body.get_meta("creature_id",-1))
	if not creatures.has(id): return "—"
	var entry: Dictionary=creatures[id]
	return "%s %d/%d" % ["Coelho" if entry["species"]=="rabbit" else "Lobo",entry["hp"],entry["max_hp"]]

func occupies(cell: Vector3i) -> bool:
	for entry: Dictionary in creatures.values():
		var body: CharacterBody3D=entry["body"]
		var radius:=.24 if entry["species"]=="rabbit" else .34
		var height:=.68 if entry["species"]=="rabbit" else .94
		if AABB(body.position+Vector3(-radius,0,-radius),Vector3(radius*2.0,height,radius*2.0)).intersects(AABB(Vector3(cell),Vector3.ONE)): return true
	return false

func hurt_creature(body: Node3D,power: int) -> bool:
	var id:=int(body.get_meta("creature_id",-1))
	if player_hit_timer>0.0 or not creatures.has(id) or power<=0: return false
	var entry: Dictionary=creatures[id]
	entry["hp"]=maxi(0,int(entry["hp"])-power)
	player_hit_timer=.45
	entry["hurt"]=.22
	var model: MeshInstance3D=entry["model"]
	var mat:=model.material_override as StandardMaterial3D
	mat.emission_enabled=true
	mat.emission=Color("#de4e47")
	mat.emission_energy_multiplier=.65
	game.set("hit_text",target_name(body))
	if int(entry["hp"])==0:
		game.set("hit_text","Coelho derrotado!" if entry["species"]=="rabbit" else "Lobo derrotado!")
		remove_creature(id,true)
	return true

func dry_spawn(key: Vector2i) -> Vector3:
	var salt:=absi(hash(key))
	for attempt in range(6):
		var x:=key.x*16+3+(salt+attempt*5)%10
		var z:=key.y*16+3+(floori(float(salt)/16.0)+attempt*7)%10
		var top: int=game.call("height_at",x,z)
		var cell:=Vector3i(x,top+1,z)
		if game.call("block_at",cell+Vector3i.DOWN)!=1 or game.call("block_at",cell)!=0 or game.call("block_at",cell+Vector3i.UP)!=0: continue
		return Vector3(cell)+Vector3(.5,.03,.5)
	return Vector3.INF

func fill_population(player: CharacterBody3D) -> void:
	var current:=mob_sector(player.position)
	for key: Vector2i in respawn_at.keys():
		if float(respawn_at[key])<=clock or key.distance_to(current)>8.0: respawn_at.erase(key)
	if creatures.size()>=MAX_CREATURES: return
	var loaded: Dictionary=game.get("chunks")
	var night:=float(game.get("day_clock"))>=1200.0
	var candidates: Array[Vector2i]=[]
	for dx in range(-2,3):
		for dz in range(-2,3):
			var key:=current+Vector2i(dx,dz)
			if key==current or not loaded.has(key) or sector_members.has(key) or respawn_at.has(key): continue
			candidates.append(key)
	candidates.sort_custom(func(a: Vector2i,b: Vector2i): return a.distance_squared_to(current)<b.distance_squared_to(current))
	for key: Vector2i in candidates:
		var pos:=dry_spawn(key)
		if not pos.is_finite(): continue
		var distance:=pos.distance_to(player.position)
		if distance<8.0 or distance>30.0: continue
		var species: String="wolf" if night and absi(hash(key))%3==0 else "rabbit"
		if create_creature(species,pos)!=null: break

func clear_attack(body: CharacterBody3D,player: CharacterBody3D) -> bool:
	var ray:=PhysicsRayQueryParameters3D.create(body.position+Vector3.UP*.45,player.position+Vector3.UP*.70,1,[body.get_rid(),player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func advance(dt: float) -> void:
	if not is_instance_valid(game): return
	var player: CharacterBody3D=game.get("player")
	if not is_instance_valid(player): return
	clock+=dt
	player_hit_timer=maxf(0.0,player_hit_timer-dt)
	population_tick+=dt
	if population_tick>=2.0:
		population_tick=0.0
		fill_population(player)
	var loaded: Dictionary=game.get("chunks")
	for id: int in creatures.keys():
		var entry: Dictionary=creatures[id]
		var body: CharacterBody3D=entry["body"]
		var model: MeshInstance3D=entry["model"]
		var distance:=body.position.distance_to(player.position)
		if distance>DESPAWN_RANGE or not loaded.has(mob_sector(body.position)) or body.position.y<-16.0:
			remove_creature(id)
			continue
		entry["attack"]=maxf(0.0,float(entry["attack"])-dt)
		entry["think"]=float(entry["think"])-dt
		entry["hurt"]=maxf(0.0,float(entry["hurt"])-dt)
		if float(entry["hurt"])<=0.0:
			var mat:=model.material_override as StandardMaterial3D
			mat.emission_enabled=false
		var to_player:=player.position-body.position
		to_player.y=0.0
		var species: String=entry["species"]
		var hostile:=species=="wolf" and distance<12.0
		var fleeing:=species=="rabbit" and distance<5.0
		var direction: Vector3=entry["direction"]
		if hostile: direction=to_player.normalized()
		elif fleeing: direction=-to_player.normalized()
		elif float(entry["think"])<=0.0:
			var heading:=clock*1.7+float(id)*2.399
			direction=Vector3(sin(heading),0,cos(heading))
			entry["direction"]=direction
			entry["think"]=2.4
		if hostile and distance<1.55:
			direction=Vector3.ZERO
			if float(entry["attack"])<=0.0 and clear_attack(body,player):
				entry["attack"]=1.35
				game.call("apply_combat_damage",8,body.position,"Ataque de lobo")
		var ahead:=body.position+direction*.45
		var foot:=Vector3i(floori(ahead.x),floori(ahead.y+.05),floori(ahead.z))
		var next_kind: int=game.call("block_at",foot)
		var support_kind: int=game.call("block_at",foot+Vector3i.DOWN)
		if next_kind==7 or (next_kind==0 and support_kind in [0,7]):
			direction=Vector3.ZERO
			entry["think"]=0.0
		var speed:=2.4 if hostile or fleeing else (1.05 if species=="rabbit" else 1.30)
		body.velocity.x=direction.x*speed
		body.velocity.z=direction.z*speed
		if body.is_on_floor():
			body.velocity.y=4.2 if next_kind not in [0,7] and direction.length_squared()>.01 and int(game.call("block_at",foot+Vector3i.UP))==0 else -.05
		else: body.velocity.y-=12.0*dt
		if game.call("in_water",body.position+Vector3.UP*.2): body.velocity.y=1.2
		if direction.length_squared()>.001: body.rotation.y=lerp_angle(body.rotation.y,atan2(direction.x,direction.z),minf(1.,dt*8.0))
		body.move_and_slide()
		entry["phase"]=float(entry["phase"])+dt*(12.0 if direction.length_squared()>.01 else 2.0)
		var bob:=absf(sin(float(entry["phase"]))) * (.07 if species=="rabbit" else .025)
		model.position.y=lerpf(model.position.y,bob,dt*9.0)
		model.rotation.z=lerpf(model.rotation.z,sin(float(entry["phase"]))*.035 if direction.length_squared()>.01 else 0.0,dt*9.0)

