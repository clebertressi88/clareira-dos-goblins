extends Node3D
const INFERNO_MOBS=preload("res://inferno_mobs.gd")
const EMBER_CAP:=2

# Lightweight runtime population. Dynamic mobs are derived, never written into terrain saves.
const MAX_CREATURES := 6
const WILD_CAP:=4
const MAX_FAMILY:=12
const GROW_SECONDS:=120.0
const FED_SECONDS:=45.0
const BREED_COOLDOWN:=90.0
const FEED_REACH:=2.0
const MAX_RABBITS := 3 # leave one place for a wolf even before sunset
const MAX_CORPSES := 8
const CORPSE_SECONDS := 3.0
const DESPAWN_RANGE := 38.0
const SPAWN_COOLDOWN := 30.0
var game: Node3D
var creatures: Dictionary={}
var corpses: Dictionary={}
var sector_members: Dictionary={}
var respawn_at: Dictionary={}
var meshes: Dictionary={}
var palette:=StandardMaterial3D.new()
var next_id:=1
var clock:=0.0
var population_tick:=0.0
var player_hit_timer:=0.0
var parked_rabbits:Dictionary={}
var family_tick:=0.0

func bind_world(world: Node3D) -> void:
	game=world
	palette.vertex_color_use_as_albedo=true
	palette.roughness=.92
	palette.cull_mode=BaseMaterial3D.CULL_DISABLED
	meshes["rabbit"]=make_creature_mesh("rabbit")
	meshes["wolf"]=make_creature_mesh("wolf")

func inferno_active()->bool:
	return is_instance_valid(game) and game.has_method("inferno_active") and bool(game.call("inferno_active"))

func species_name(species:String)->String:
	return "Brasa rastejante" if species==INFERNO_MOBS.EMBER_SPECIES else ("Coelho" if species=="rabbit" else "Lobo")

func species_hp(species:String)->int:
	return INFERNO_MOBS.EMBER_HP if species==INFERNO_MOBS.EMBER_SPECIES else (30 if species=="rabbit" else 70)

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

# A single shared mesh with faceted ellipsoids; no skeleton, texture or additional draws.
func append_round(st:SurfaceTool,c:Vector3,size:Vector3,color:Color,tilt:float=0.0,sides:int=8)->void:
	var rings:Array[Vector3]=[]
	for y in [-PI*.5,-PI/6.0,PI/6.0,PI*.5]:
		for j in range(sides):
			var a:=TAU*float(j)/float(sides)
			var v:=Vector3(cos(a)*cos(y),sin(y),sin(a)*cos(y))*size*.5
			rings.append(c+v.rotated(Vector3.RIGHT,tilt))
	for r in range(3):
		for j in range(sides):
			var a:=r*sides+j
			var b:=r*sides+(j+1)%sides
			var d:=a+sides
			var e:=b+sides
			for face:Array in [[a,b,d],[b,e,d]]:
				var n:Vector3=(rings[face[1]]-rings[face[0]]).cross(rings[face[2]]-rings[face[0]])
				if n.length_squared()<.000000001:continue
				st.set_color(color)
				st.set_normal(-n.normalized())
				for i:int in face:st.add_vertex(rings[i])

# Low-poly tapered fur profile. A ring encodes (z, centerY, radiusX,
# radiusY). Dorsal, flank and belly tones share the same vertex surface.
func append_wolf_profile(st:SurfaceTool,rings:Array[Vector4],back:Color,flank:Color,belly:Color)->void:
	var vertices:Array[Vector3]=[]
	for r:Vector4 in rings:
		for i in range(8):
			var a:=TAU*float(i)/8.0+PI/8.0
			vertices.append(Vector3(cos(a)*r.z,r.y+sin(a)*r.w,r.x))
	for k in range(rings.size()-1):
		for i in range(8):
			var a:=k*8+i
			var b:=k*8+(i+1)%8
			var c:=a+8
			var d:=b+8
			var level:=sin(TAU*(float(i)+.5)/8.0+PI/8.0)
			var shade:=back if level>.40 else (belly if level<-.40 else flank)
			for face:Array in [[a,b,c],[b,d,c]]:
				var normal:Vector3=(vertices[face[1]]-vertices[face[0]]).cross(vertices[face[2]]-vertices[face[0]]).normalized()
				st.set_normal(normal)
				st.set_color(shade)
				for v:int in [face[0],face[2],face[1]]:st.add_vertex(vertices[v])
	for end:int in [0,rings.size()-1]:
		var r:Vector4=rings[end]
		for i in range(8):
			st.set_normal(Vector3.FORWARD if end==0 else Vector3.BACK)
			st.set_color(flank)
			st.add_vertex(Vector3(0,r.y,r.x))
			st.add_vertex(vertices[end*8+((i+1)%8 if end!=0 else i)])
			st.add_vertex(vertices[end*8+(i if end!=0 else (i+1)%8)])

# Pointed upright ear silhouette with a contrasting inset.
func append_wolf_ear(st:SurfaceTool,side:float,fur:Color,inner:Color)->void:
	var front:Array[Vector3]=[Vector3(side*.077,.84,.47),Vector3(side*.215,.84,.45),Vector3(side*.163,1.07,.416)]
	var rear:Array[Vector3]=[front[0]+Vector3(0,0,-.10),front[1]+Vector3(0,0,-.10),front[2]+Vector3(0,-.015,-.065)]
	var points:Array[Vector3]=front+rear
	var center:Vector3=(front[0]+front[1]+front[2])/3.0
	for face:Array in [[0,1,2],[3,5,4],[0,3,4],[0,4,1],[1,4,5],[1,5,2],[0,2,5],[0,5,3]]:
		var n:Vector3=(points[face[1]]-points[face[0]]).cross(points[face[2]]-points[face[0]]).normalized()
		var outside:=((points[face[0]]+points[face[1]]+points[face[2]])/3.0-(center+Vector3(0,0,-.045))).dot(n)
		if outside>0.0:face.reverse();n=-n
		st.set_normal(-n)
		st.set_color(fur)
		for i:int in face:st.add_vertex(points[i])
	st.set_normal(Vector3.BACK)
	st.set_color(inner)
	for p:Vector3 in front:st.add_vertex(center.lerp(p,.63)+Vector3(0,0,.007))

func append_wolf_round(st:SurfaceTool,c:Vector3,size:Vector3,color:Color,tilt:float=0.0,sides:int=6)->void:
	append_round(st,c,size,color,tilt,sides)

func make_creature_mesh(species: String) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if species=="rabbit":
		var fur:=Color("#b3a38d")
		append_round(st,Vector3(0,.27,-.10),Vector3(.42,.45,.56),fur)
		append_round(st,Vector3(0,.40,.20),Vector3(.35,.35,.36),fur.lightened(.12))
		append_round(st,Vector3(0,.31,.34),Vector3(.23,.19,.20),Color("#e4d6c2"))
		append_round(st,Vector3(0,.36,.432),Vector3(.075,.055,.042),Color("#915b64"))
		for side:float in [-1.,1.]:
			append_round(st,Vector3(side*.095,.70,.145),Vector3(.104,.34,.125),fur.darkened(.08),-.14)
			append_round(st,Vector3(side*.095,.70,.210),Vector3(.058,.24,.020),Color("#c88e88"),-.14)
			append_round(st,Vector3(side*.151,.46,.30),Vector3(.065,.083,.085),Color("#242020"))
			append_round(st,Vector3(side*.169,.481,.332),Vector3(.024,.023,.027),Color("#fff4df"))
			# Forelegs overlap both torso and paws: no floating/disconnected feet.
			append_round(st,Vector3(side*.107,.19,.135),Vector3(.15,.25,.16),fur.darkened(.04))
			append_round(st,Vector3(side*.122,.075,.16),Vector3(.125,.15,.24),fur.darkened(.04))
			append_round(st,Vector3(side*.15,.19,-.18),Vector3(.215,.30,.33),fur)
			append_round(st,Vector3(side*.155,.07,-.18),Vector3(.17,.14,.34),fur.lightened(.05))
		append_round(st,Vector3(0,.28,-.39),Vector3(.18,.18,.19),Color("#f0e7d7"))
	elif species==INFERNO_MOBS.EMBER_SPECIES:
		var crust:=Color("#322932")
		var basalt:=Color("#5b3b36")
		var core:=Color("#ff963c")
		var hot:=Color("#ffc45c")
		append_round(st,Vector3(0,.30,-.06),Vector3(.64,.49,.71),crust,0.0,7)
		append_round(st,Vector3(0,.29,.22),Vector3(.44,.38,.42),basalt,0.0,6)
		append_box(st,Vector3(0,.29,.41),Vector3(.21,.08,.032),core)
		for side:float in [-1.,1.]:
			append_box(st,Vector3(side*.13,.35,.40),Vector3(.085,.055,.035),hot)
			for z:float in [-.21,.17]:
				append_round(st,Vector3(side*.245,.16,z),Vector3(.22,.25,.24),basalt,0.0,6)
				append_box(st,Vector3(side*.29,.06,z+.035),Vector3(.16,.12,.21),crust)
			append_round(st,Vector3(side*.23,.36,-.16),Vector3(.15,.073,.28),core,0.0,6)
		append_box(st,Vector3(0,.52,-.08),Vector3(.09,.018,.38),core)
	else:
		var back:=Color("#4c5357")
		var fur:=Color("#798185")
		var light:=Color("#b5b3a8")
		var paw:=Color("#41494c")
		# Long wolf torso, dark saddle, pale belly, narrower waist and ruff.
		append_wolf_profile(st,[Vector4(-.54,.51,.165,.17),Vector4(-.36,.52,.255,.225),Vector4(-.08,.52,.23,.22),Vector4(.21,.55,.26,.23),Vector4(.37,.59,.17,.17)],back,fur,light)
		append_wolf_round(st,Vector3(0,.61,.26),Vector3(.49,.54,.47),fur.darkened(.06),-.28)
		append_wolf_round(st,Vector3(0,.49,.40),Vector3(.35,.38,.24),light.lightened(.06),-.22)
		append_wolf_round(st,Vector3(0,.73,.44),Vector3(.40,.34,.40),fur)
		append_wolf_profile(st,[Vector4(.51,.66,.178,.12),Vector4(.65,.643,.15,.095),Vector4(.84,.625,.092,.065)],back.lightened(.10),light,light.lightened(.13))
		append_wolf_round(st,Vector3(0,.628,.854),Vector3(.173,.102,.09),Color("#242a2c"))
		for side:float in [-1.,1.]:
			append_wolf_ear(st,side,back.darkened(.05),Color("#b3a4a0"))
			append_wolf_round(st,Vector3(side*.151,.691,.54),Vector3(.116,.16,.22),light)
			append_wolf_round(st,Vector3(side*.134,.757,.568),Vector3(.073,.066,.064),back.darkened(.18))
			append_wolf_round(st,Vector3(side*.147,.757,.593),Vector3(.043,.036,.030),Color("#dfbd77"),0.0,4)
			append_wolf_round(st,Vector3(side*.151,.756,.607),Vector3(.020,.022,.016),Color("#202628"),0.0,4)
			# Front legs straight; rear thighs and bent hocks.
			append_wolf_round(st,Vector3(side*.168,.33,.20),Vector3(.16,.34,.18),fur.darkened(.05))
			append_wolf_round(st,Vector3(side*.168,.17,.25),Vector3(.105,.27,.12),fur.darkened(.20),.12)
			append_wolf_round(st,Vector3(side*.168,.064,.29),Vector3(.146,.128,.235),paw)
			append_wolf_round(st,Vector3(side*.173,.32,-.37),Vector3(.21,.35,.305),fur.darkened(.07),-.20)
			append_wolf_round(st,Vector3(side*.173,.16,-.42),Vector3(.113,.278,.13),fur.darkened(.18),-.18)
			append_wolf_round(st,Vector3(side*.173,.061,-.345),Vector3(.15,.122,.22),paw)
		# A low bushy tail, not a curled domestic dog tail.
		append_wolf_profile(st,[Vector4(-.94,.28,.045,.055),Vector4(-.81,.36,.113,.105),Vector4(-.66,.43,.12,.115),Vector4(-.46,.49,.075,.08)],back.darkened(.14),fur.darkened(.18),light.darkened(.16))
	return st.commit()

func mob_sector(pos: Vector3) -> Vector2i:
	return game.call("sector_at",Vector3i(floori(pos.x),0,floori(pos.z)))

func create_creature(species: String,pos: Vector3,remote_id: int=0,visual_corpse:bool=false,family:bool=false) -> CharacterBody3D:
	if (species==INFERNO_MOBS.EMBER_SPECIES)!=inferno_active():return null
	if species==INFERNO_MOBS.EMBER_SPECIES and not meshes.has(species):meshes[species]=make_creature_mesh(species)
	if not meshes.has(species) or (not visual_corpse and creatures.size()>=(MAX_CREATURES if family or remote_id!=0 else WILD_CAP)): return null
	var key:=mob_sector(pos)
	if remote_id==0 and sector_members.has(key) and not family: return null
	var id:=next_id if remote_id==0 else remote_id
	var body:=CharacterBody3D.new()
	body.name=species_name(species)+str(id)
	body.collision_layer=2
	body.collision_mask=3 if remote_id==0 else 0
	var shape:=CapsuleShape3D.new()
	shape.radius=.28 if species==INFERNO_MOBS.EMBER_SPECIES else (.23 if species=="rabbit" else .32)
	shape.height=.60 if species==INFERNO_MOBS.EMBER_SPECIES else (.65 if species=="rabbit" else .92)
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
	body.set_meta("creature_id",id)
	var hp:int=species_hp(species)
	var entry:Dictionary={"body":body,"model":model,"species":species,"hp":hp,"max_hp":hp,"sector":key,"attack":0.0,"think":0.0,"direction":Vector3.ZERO,"phase":float(id),"hurt":0.0}
	if visual_corpse:
		_make_corpse(id,entry,true)
	else:
		creatures[id]=entry
		if not sector_members.has(key) and (remote_id==0 or family): sector_members[key]=id
	next_id=maxi(next_id,id+1)
	return body

func remove_creature(id: int,defeated: bool=false) -> void:
	if not creatures.has(id): return
	var entry: Dictionary=creatures[id]
	var body: CharacterBody3D=entry["body"]
	var key: Vector2i=entry["sector"]
	if sector_members.get(key)==id: sector_members.erase(key)
	creatures.erase(id)
	if defeated:
		parked_rabbits.erase(id)
		respawn_at[key]=clock+SPAWN_COOLDOWN
		_make_corpse(id,entry,false)
	elif is_instance_valid(body):
		body.collision_layer=0
		body.queue_free()

# Defeat immediately removes AI, hit targets and occupancy. Only the visual
# body remains for three seconds; its terrain mask is one-way and never
# collides with players or causes damage. There is no extra loot or wear.
func _make_corpse(id:int,entry:Dictionary,remote:bool) -> void:
	if corpses.size()>=MAX_CORPSES: _remove_corpse(int(corpses.keys()[0]))
	var body:CharacterBody3D=entry["body"]
	body.collision_layer=0
	body.collision_mask=0 if remote else 1
	body.velocity=Vector3.ZERO
	entry["hp"]=0
	entry["dead_elapsed"]=0.0
	corpses[id]=entry

func _remove_corpse(id:int) -> void:
	if not corpses.has(id): return
	var body:CharacterBody3D=corpses[id]["body"]
	if is_instance_valid(body): body.queue_free()
	corpses.erase(id)

func _pose_corpse(entry:Dictionary) -> void:
	var model:MeshInstance3D=entry["model"]
	var elapsed:=float(entry["dead_elapsed"])
	var fall:=smoothstep(0.0,.45,elapsed)
	model.rotation=Vector3(0,0,PI*.5*fall)
	var box:=model.mesh.get_aabb()
	var min_y:=INF
	for i in range(8): min_y=minf(min_y,(model.basis*box.get_endpoint(i)).y)
	model.position=Vector3(0,.02-min_y,0)
	if elapsed>.22:
		var mat:StandardMaterial3D=model.material_override
		mat.emission_enabled=false

func _advance_corpses(dt:float) -> void:
	for id:int in corpses.keys():
		var entry:Dictionary=corpses[id]
		var body:CharacterBody3D=entry["body"]
		entry["dead_elapsed"]=float(entry["dead_elapsed"])+dt
		if float(entry["dead_elapsed"])>=CORPSE_SECONDS or body.position.y<-28.0 or not game.get("chunks").has(mob_sector(body.position)):
			_remove_corpse(id)
			continue
		# Sweep against actual terrain (not a heightmap; ledges and caves
		# remain correct). Death cannot retain jump/upward velocity.
		body.velocity=Vector3(0,maxf(-24.0,body.velocity.y-18.0*dt),0)
		if body.move_and_collide(body.velocity*dt)!=null: body.velocity=Vector3.ZERO
		_pose_corpse(entry)

func target_name(body: Node3D) -> String:
	var id:=int(body.get_meta("creature_id",-1))
	if not creatures.has(id): return "—"
	var entry: Dictionary=creatures[id]
	return "%s %d/%d" % [species_name(entry["species"]),entry["hp"],entry["max_hp"]]+ (" • filhote" if entry.get("age",GROW_SECONDS)<GROW_SECONDS else (" • alimentado" if entry.get("fed",0.0)>0.0 else ""))

func occupies(cell: Vector3i) -> bool:
	for entry: Dictionary in creatures.values():
		var body: CharacterBody3D=entry["body"]
		var radius:=.24*rabbit_scale(entry) if entry["species"]=="rabbit" else .34
		var height:=.60 if entry["species"]==INFERNO_MOBS.EMBER_SPECIES else (.68*rabbit_scale(entry) if entry["species"]=="rabbit" else .94)
		if AABB(body.position+Vector3(-radius,0,-radius),Vector3(radius*2.0,height,radius*2.0)).intersects(AABB(Vector3(cell),Vector3.ONE)): return true
	return false

func hurt_creature(body: Node3D,power: int,authority: bool=false) -> bool:
	if not authority and player_hit_timer>0.0:return false
	return _apply_creature_damage(body,power,true)

# Host/solo NPC attack; not a player hit, and not callable as an RPC.
# The same lethal transition allocates the hide once before removal.
func hurt_creature_by_mob(id:int,power:int) -> bool:
	if bool(game.get("lan_mode")):
		var session:Node=game.get("lan")
		if not is_instance_valid(session) or not bool(session.get("hosting")):return false
	if not creatures.has(id):return false
	return _apply_creature_damage(creatures[id]["body"],power,false)

func _apply_creature_damage(body:Node3D,power:int,player_feedback:bool) -> bool:
	if not is_instance_valid(body):return false
	var id:=int(body.get_meta("creature_id",-1))
	if not creatures.has(id) or power<=0: return false
	var entry: Dictionary=creatures[id]
	# A rabbit yields exactly one hide. Allocate before the lethal state
	# transition so a full authoritative drop pool never loses loot.
	if entry["species"]=="rabbit" and int(entry["hp"])<=power and game.has_method("drop_rabbit_hide"):
		if not game.call("drop_rabbit_hide",body.position): return false
	if entry["species"]=="wolf" and int(entry["hp"])<=power and game.has_method("drop_wolf_hide"):
		if not game.call("drop_wolf_hide",body.position): return false
	if entry["species"]==INFERNO_MOBS.EMBER_SPECIES and int(entry["hp"])<=power:
		if not game.has_method("drop_ember_charcoal") or not game.call("drop_ember_charcoal",body.position):return false
	entry["hp"]=maxi(0,int(entry["hp"])-power)
	if player_feedback:player_hit_timer=.45
	entry["hurt"]=.22
	var model: MeshInstance3D=entry["model"]
	var mat:=model.material_override as StandardMaterial3D
	mat.emission_enabled=true
	mat.emission=Color("#de4e47")
	mat.emission_energy_multiplier=.65
	if player_feedback:game.set("hit_text",target_name(body))
	if int(entry["hp"])==0:
		if player_feedback:game.set("hit_text","Brasa derrotada!" if entry["species"]==INFERNO_MOBS.EMBER_SPECIES else ("Coelho derrotado!" if entry["species"]=="rabbit" else "Lobo derrotado!"))
		remove_creature(id,true)
	return true

func dry_spawn(key: Vector2i) -> Vector3:
	var salt:=absi(hash(key))
	for attempt in range(6):
		var x:=key.x*16+3+(salt+attempt*5)%10
		var z:=key.y*16+3+(floori(float(salt)/16.0)+attempt*7)%10
		var top: int=game.call("height_at",x,z)
		var cell:=Vector3i(x,top+1,z)
		var floor_kind:int=game.call("block_at",cell+Vector3i.DOWN)
		if floor_kind not in ([1,2,3,46,40,41] if inferno_active() else [1]) or game.call("block_at",cell)!=0 or game.call("block_at",cell+Vector3i.UP)!=0: continue
		return Vector3(cell)+Vector3(.5,.03,.5)
	return Vector3.INF

func fill_population(player: CharacterBody3D) -> void:
	fill_population_at(player.position)

func fill_inferno_population(origin:Vector3,targets:Dictionary)->void:
	if creatures.size()>=EMBER_CAP:return
	var loaded:Dictionary=game.get("chunks")
	var current:=mob_sector(origin)
	var safety:Dictionary=game.goblin_spawn_safety()
	var candidates:Array[Vector2i]=[]
	for dx in range(-2,3):
		for dz in range(-2,3):
			var key:=current+Vector2i(dx,dz)
			if key!=current and loaded.has(key) and not sector_members.has(key) and not respawn_at.has(key):candidates.append(key)
	candidates.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(current)<b.distance_squared_to(current))
	for key:Vector2i in candidates:
		var pos:=dry_spawn(key)
		if not pos.is_finite() or pos.distance_to(origin)<10.0 or pos.distance_to(origin)>30.0:continue
		var floor_cell:=Vector3i(floori(pos.x),floori(pos.y)-1,floori(pos.z))
		if game.changes.has(floor_cell) or game.goblin_spawn_near_build(floor_cell,safety["built"]) or game.goblin_spawn_near_torch(pos,safety["torches"]):continue
		var safe:=true
		for p:Vector3 in targets.values():
			if p.distance_to(pos)<8.0:safe=false
		if safe:
			create_creature(INFERNO_MOBS.EMBER_SPECIES,pos)
			return

func fill_population_at(origin: Vector3,targets: Dictionary={}) -> void:
	var current:=mob_sector(origin)
	for key: Vector2i in respawn_at.keys():
		if float(respawn_at[key])<=clock or key.distance_to(current)>8.0: respawn_at.erase(key)
	if inferno_active():
		fill_inferno_population(origin,targets)
		return
	if creatures.size()>=WILD_CAP: return
	var loaded: Dictionary=game.get("chunks")
	var night:=float(game.get("day_clock"))>=1200.0
	var rabbits:=0
	var wolves:=0
	for entry:Dictionary in creatures.values():
		if entry["species"]=="wolf": wolves+=1
		else: rabbits+=1
	var candidates: Array[Vector2i]=[]
	for dx in range(-2,3):
		for dz in range(-2,3):
			var key:=current+Vector2i(dx,dz)
			if key==current or not loaded.has(key) or sector_members.has(key) or respawn_at.has(key): continue
			candidates.append(key)
	candidates.sort_custom(func(a: Vector2i,b: Vector2i): return a.distance_squared_to(current)<b.distance_squared_to(current))
	var rabbit_site:=Vector3.INF
	var wolf_site:=Vector3.INF
	var wolf_priority:=-1
	for key: Vector2i in candidates:
		var pos:=dry_spawn(key)
		if not pos.is_finite(): continue
		var distance:=pos.distance_to(origin)
		if distance<8.0 or distance>30.0: continue
		var occupied:=false
		for target: Vector3 in targets.values():
			if target.distance_to(pos)<6.0: occupied=true
		if occupied: continue
		var biome:int=game.call("biome_at",floori(pos.x),floori(pos.z))
		# A region isn't permanently locked into one species by its initial
		# hash. Change the deterministic roll slowly so a wolf can eventually
		# occupy nearby valid terrain during daylight as well as at night.
		var salt:=absi(hash(Vector3i(key.x,key.y,floori(clock/10.0))))
		var species:=habitat_species(biome,salt,night)
		if species=="rabbit" and rabbits<MAX_RABBITS and not rabbit_site.is_finite(): rabbit_site=pos
		if species=="wolf" and wolves<(2 if night else 1):
			var habitat_priority:=2 if biome in [1,2,4] else 1
			if habitat_priority>wolf_priority:
				wolf_priority=habitat_priority
				wolf_site=pos
	# Once an eligible roll exists, prefer a missing wolf rather than
	# letting rabbits monopolize every suitable sector. Existing animals
	# are never removed merely to change species at dusk or dawn.
	if wolf_site.is_finite() and (wolves==0 or not rabbit_site.is_finite()):
		create_creature("wolf",wolf_site)
	elif rabbit_site.is_finite():
		create_creature("rabbit",rabbit_site)

# Plains still favour rabbits. Wolves occur by day at lower probability
# than by night (particularly in forests, hills and snowy regions).
func habitat_species(biome:int,salt:int,night:bool)->String:
	if biome==3: return ""
	var wolf_divisor:=3 if biome in [1,2,4] else 6
	if not night: wolf_divisor=9 if biome in [1,2,4] else 17
	if salt%wolf_divisor==0: return "wolf"
	if biome==0 or (biome==1 and salt%2==0) or (biome in [2,4] and salt%5==0): return "rabbit"
	return ""

func clear_attack(body: CharacterBody3D,player: CharacterBody3D) -> bool:
	var ray:=PhysicsRayQueryParameters3D.create(body.position+Vector3.UP*.45,player.position+Vector3.UP*.70,1,[body.get_rid(),player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# A carrot is an invitation, not tame ownership. Runtime only; no save data.
const LURE_REACH:=5.0
const LURE_LOST_RANGE:=14.0
const LURE_STOP_RANGE:=1.4

func invite_rabbit(id:int,peer:int,pos:Vector3)->bool:
	if not creatures.has(id) or not pos.is_finite() or peer<=0:return false
	var e:Dictionary=creatures[id]
	var body:CharacterBody3D=e["body"]
	if e["species"]!="rabbit" or not is_instance_valid(body) or pos.distance_to(body.position)>LURE_REACH:return false
	if not game.lan_mob_clear_path(pos+Vector3.UP*1.0,body.position+Vector3.UP*.35):return false
	# Do not steal a rabbit from another valid current follower.
	var owner:=int(e.get("lure_peer",0))
	if owner!=0 and owner!=peer and _holds_carrot(owner):return false
	e["lure_peer"]=peer
	return true

# Feeding is explicit, only in short reach. At lure range no stock changes.
func carrot_action(id:int,peer:int,pos:Vector3)->String:
	if not invite_rabbit(id,peer,pos):return ""
	var e:Dictionary=creatures[id]
	if pos.distance_to(e["body"].position)>FEED_REACH:return "lure"
	if float(e.get("age",GROW_SECONDS))<GROW_SECONDS:return "baby"
	if float(e.get("fed",0.0))>0.0 or float(e.get("cooldown",0.0))>0.0:return "rest"
	if not e.get("family",false) and family_count()>=MAX_FAMILY:return "full"
	return "feed"

func mark_fed(id:int)->void:
	var e:Dictionary=creatures[id]
	e["family"]=true
	e["fed"]=FED_SECONDS

func rabbit_scale(e:Dictionary)->float:
	return lerpf(.48,1.0,clampf(float(e.get("age",GROW_SECONDS))/GROW_SECONDS,0.0,1.0))

func apply_rabbit_scale(e:Dictionary)->void:
	if e["species"]!="rabbit":return
	var size:=rabbit_scale(e)
	if is_equal_approx(e["model"].scale.x,size):return
	e["model"].scale=Vector3.ONE*size
	var hitbox:CollisionShape3D=e["body"].get_child(0)
	var shape:CapsuleShape3D=hitbox.shape
	if size<shape.height/.65:
		shape.radius=.23*size
		shape.height=.65*size
	else:
		shape.height=.65*size
		shape.radius=.23*size
	hitbox.position.y=shape.height*.5

func family_count()->int:
	var n:=parked_rabbits.size()
	for e:Dictionary in creatures.values():
		if e.get("family",false):n+=1
	return n

func rabbit_row(id:int,e:Dictionary)->Array:
	var body:CharacterBody3D=e["body"]
	return [id,body.position.x,body.position.y,body.position.z,body.rotation.y,int(e["hp"]),float(e.get("age",GROW_SECONDS)),float(e.get("fed",0.0)),float(e.get("cooldown",0.0))]

func family_rows()->Array:
	var rows:Array=parked_rabbits.values()
	for id:int in creatures:
		var e:Dictionary=creatures[id]
		if e.get("family",false):rows.append(rabbit_row(id,e))
	return rows

func load_family(rows:Array)->void:
	for id:int in creatures.keys():remove_creature(id)
	parked_rabbits.clear()
	for row:Array in rows:
		next_id=maxi(next_id,int(row[0])+1)
		parked_rabbits[int(row[0])]=row.duplicate()

func _safe_birth(pos:Vector3,targets:Dictionary)->Vector3:
	# A voxel-centered dry location at parent's height, empty clearance,
	# physically separate from nearby animals and players.
	var cell:=Vector3i(floori(pos.x),floori(pos.y+.08),floori(pos.z))
	for d:Vector3i in [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,0,1),Vector3i(0,0,-1),Vector3i(1,0,1),Vector3i(-1,0,-1)]:
		var at:=cell+d
		if not game.get("chunks").has(game.sector_at(at)) or game.block_at(at)!=0 or game.block_at(at+Vector3i.UP)!=0 or game.block_at(at+Vector3i.DOWN) not in [1,2,3,4,6,10,46,65,75]:continue
		var p:=Vector3(at)+Vector3(.5,.03,.5)
		if not game.lan_mob_clear_path(pos+Vector3.UP*.35,p+Vector3.UP*.35):continue
		var bad:=false
		for e:Dictionary in creatures.values():
			if e["body"].position.distance_to(p)<.75:bad=true
		for peer:Vector3 in targets.values():
			if peer.distance_to(p)<1.0:bad=true
		if not bad:return p
	return Vector3.INF

func _advance_family(dt:float,targets:Dictionary)->void:
	for row:Array in parked_rabbits.values():
		row[6]=minf(GROW_SECONDS,float(row[6])+dt)
		row[7]=maxf(0.0,float(row[7])-dt)
		row[8]=maxf(0.0,float(row[8])-dt)
	for e:Dictionary in creatures.values():
		if not e.get("family",false):continue
		e["fed"]=maxf(0.0,float(e.get("fed",0.0))-dt)
		e["cooldown"]=maxf(0.0,float(e.get("cooldown",0.0))-dt)
		if float(e.get("age",GROW_SECONDS))<GROW_SECONDS:
			e["age"]=minf(GROW_SECONDS,float(e["age"])+dt)
			apply_rabbit_scale(e)
	family_tick+=dt
	if family_tick<.25:return
	family_tick=0.0
	for id:int in parked_rabbits.keys():
		if creatures.size()>=MAX_CREATURES:break
		var row:Array=parked_rabbits[id]
		var pos:=Vector3(float(row[1]),float(row[2]),float(row[3]))
		if not game.get("chunks").has(mob_sector(pos)):continue
		var near:=nearest_target(pos,targets)
		if not targets.has(near) or pos.distance_to(targets[near])>DESPAWN_RANGE-3.0:continue
		var cell:=Vector3i(floori(pos.x),floori(pos.y+.08),floori(pos.z))
		if game.block_at(cell)!=0:
			pos=_safe_birth(pos,targets)
			if not pos.is_finite():continue
		var b:=create_creature("rabbit",pos,id,false,true)
		if b==null:continue
		b.collision_mask=3
		b.rotation.y=float(row[4])
		var e:Dictionary=creatures[id]
		e["family"]=true
		e["hp"]=int(row[5])
		e["age"]=float(row[6])
		e["fed"]=float(row[7])
		e["cooldown"]=float(row[8])
		apply_rabbit_scale(e)
		parked_rabbits.erase(id)
	if creatures.size()>=MAX_CREATURES or family_count()>=MAX_FAMILY:return
	for id:int in creatures.keys():
		var e:Dictionary=creatures[id]
		if float(e.get("fed",0.0))<=0.0:continue
		var pos:Vector3=e["body"].position
		var count:=0
		for a:Dictionary in creatures.values():
			if a["species"]=="rabbit" and a["body"].position.distance_to(pos)<=12.0:count+=1
		if count>=5:continue
		for other:int in creatures.keys():
			if other<=id:continue
			var mate:Dictionary=creatures[other]
			if float(mate.get("fed",0.0))<=0.0 or pos.distance_to(mate["body"].position)>3.0:continue
			if not game.lan_mob_clear_path(pos+Vector3.UP*.35,mate["body"].position+Vector3.UP*.35):continue
			var site:=_safe_birth(pos,targets)
			if not site.is_finite():continue
			var child:=create_creature("rabbit",site,0,false,true)
			if child==null:continue
			var kid:Dictionary=creatures[int(child.get_meta("creature_id"))]
			kid["family"]=true
			kid["age"]=0.0
			kid["cooldown"]=BREED_COOLDOWN
			apply_rabbit_scale(kid)
			for parent:Dictionary in [e,mate]:
				parent["fed"]=0.0
				parent["cooldown"]=BREED_COOLDOWN
			return

func _holds_carrot(peer:int)->bool:
	if not is_instance_valid(game):return false
	if not bool(game.get("lan_mode")):
		return peer==1 and int(game.selected_material())==45 and int(game.stock(45))>0
	var session:Node=game.get("lan")
	if not is_instance_valid(session) or not session.hosting or not session.participants.has(peer):return false
	if peer==1:return int(game.selected_material())==45 and int(session.inventories.get(1,{}).get(45,0))>0
	return session._held_item_kind(peer)==45

func nearest_target(pos: Vector3,targets: Dictionary) -> int:
	var nearest:=0
	var best:=INF
	for peer: int in targets:
		var distance:=pos.distance_squared_to(Vector3(targets[peer]))
		if distance<best:
			best=distance
			nearest=peer
	return nearest

func advance(dt: float,targets: Dictionary={}) -> void:
	if not is_instance_valid(game): return
	var player: CharacterBody3D=game.get("player")
	if not is_instance_valid(player): return
	var authority: bool=bool(game.get("lan_mode"))
	if authority and targets.is_empty(): return
	if not authority: targets={1:player.position}
	clock+=dt
	if not inferno_active():_advance_family(dt,targets)
	_advance_corpses(dt)
	player_hit_timer=maxf(0.0,player_hit_timer-dt)
	population_tick+=dt
	if population_tick>=2.0:
		population_tick=0.0
		var peers:=targets.keys()
		var pick:=int(floorf(clock/2.0))%peers.size()
		fill_population_at(targets[peers[pick]],targets if authority else {})
	var loaded: Dictionary=game.get("chunks")
	for id: int in creatures.keys():
		var entry: Dictionary=creatures[id]
		var body: CharacterBody3D=entry["body"]
		var model: MeshInstance3D=entry["model"]
		var target_id:=nearest_target(body.position,targets)
		var target: Vector3=targets.get(target_id,player.position)
		var distance:=body.position.distance_to(target)
		if distance>DESPAWN_RANGE or not loaded.has(mob_sector(body.position)) or body.position.y<-16.0:
			if entry.get("family",false) and body.position.y>=-16.0:parked_rabbits[id]=rabbit_row(id,entry)
			remove_creature(id)
			continue
		entry["attack"]=maxf(0.0,float(entry["attack"])-dt)
		entry["think"]=float(entry["think"])-dt
		entry["hurt"]=maxf(0.0,float(entry["hurt"])-dt)
		if float(entry["hurt"])<=0.0:
			var mat:=model.material_override as StandardMaterial3D
			mat.emission_enabled=false
		var to_player:=target-body.position
		to_player.y=0.0
		var species: String=entry["species"]
		var ember:=species==INFERNO_MOBS.EMBER_SPECIES
		var hostile:=(ember and distance<9.0) or (species=="wolf" and distance<12.0)
		var lure_peer:=int(entry.get("lure_peer",0))
		var lured:=false
		if species=="rabbit" and lure_peer!=0:
			if targets.has(lure_peer) and _holds_carrot(lure_peer):
				var lure_pos:Vector3=targets[lure_peer]
				if body.position.distance_to(lure_pos)<=LURE_LOST_RANGE:
					lured=true
					target_id=lure_peer
					target=lure_pos
					distance=body.position.distance_to(target)
					to_player=target-body.position
					to_player.y=0.0
			if not lured:entry.erase("lure_peer")
		var partner:=Vector3.INF
		if float(entry.get("fed",0.0))>0.0:
			for other:int in creatures:
				if other==id or float(creatures[other].get("fed",0.0))<=0.0:continue
				var p:Vector3=creatures[other]["body"].position
				if p.distance_to(body.position)<6.0 and (not partner.is_finite() or p.distance_to(body.position)<partner.distance_to(body.position)):partner=p
		var fleeing:=species=="rabbit" and distance<5.0 and not lured and not partner.is_finite()
		var predator:Vector3=game.call("goblin_predator_position",id) if species=="rabbit" else Vector3.INF
		if predator.is_finite() and predator.distance_to(body.position)<5.0 and (lured or predator.distance_to(body.position)<distance):
			fleeing=true
			to_player=predator-body.position
			to_player.y=0.0
		var direction: Vector3=entry["direction"]
		if hostile: direction=to_player.normalized()
		elif fleeing: direction=-to_player.normalized()
		elif partner.is_finite():
			var offset:=partner-body.position
			offset.y=0.0
			direction=offset.normalized() if offset.length()>1.3 else Vector3.ZERO
		elif lured:direction=to_player.normalized() if distance>LURE_STOP_RANGE else Vector3.ZERO
		elif float(entry["think"])<=0.0:
			var heading:=clock*1.7+float(id)*2.399
			direction=Vector3(sin(heading),0,cos(heading))
			entry["direction"]=direction
			entry["think"]=2.4
		if hostile and distance<1.55:
			direction=Vector3.ZERO
			if float(entry["attack"])<=0.0 and (bool(game.call("lan_mob_clear_path",body.position+Vector3.UP*.45,target+Vector3.UP*.70)) if authority else clear_attack(body,player)):
				entry["attack"]=1.8 if ember else 1.35
				var amount:=6 if ember else 8
				var reason:="Ataque da brasa" if ember else "Ataque de lobo"
				if authority: game.call("lan_mob_damage_player",target_id,amount,body.position,reason)
				else: game.call("apply_combat_damage",amount,body.position,reason)
		var ahead:=body.position+direction*.55
		var foot:=Vector3i(floori(ahead.x),floori(ahead.y+.08),floori(ahead.z))
		var next_kind: int=game.call("block_at",foot)
		var support_kind: int=game.call("block_at",foot+Vector3i.DOWN)
		var lower_kind: int=game.call("block_at",foot+Vector3i.DOWN*2)
		if next_kind==83:next_kind=7 if game.call("in_water",Vector3(foot)+Vector3(.5,.1,.5)) else 0
		if support_kind==83:support_kind=0
		if lower_kind==83:lower_kind=0
		var grounded:=body.is_on_floor()
		var step_up:=false
		if grounded and direction.length_squared()>.01:
			# A one-block descent is safe. Refuse deep holes and water.
			var safe_down:=support_kind==0 and lower_kind not in [0,7,INFERNO_MOBS.LAVA]
			var clear_above:=int(game.call("block_at",foot+Vector3i.UP))==0 and int(game.call("block_at",foot+Vector3i.UP*2))==0
			# Do not turn fences, closed gates, or doors into parkour steps.
			step_up=next_kind in [1,2,3,4,5,6,10,46,65] and clear_above
			if next_kind in [7,INFERNO_MOBS.LAVA] or (next_kind==0 and support_kind in [0,7,INFERNO_MOBS.LAVA] and not safe_down) or (next_kind not in [0,7] and not step_up):
				direction=Vector3.ZERO
				entry["think"]=0.0
		var speed:=(1.85 if ember else 2.4) if hostile or fleeing else (2.75 if lured else (1.05 if species=="rabbit" else 1.30))
		# Catch up to an ordinary walking player across flat ground, but keep
		# the existing step speed on jumps so the rabbit cannot launch over cliffs.
		if lured and not fleeing and grounded and not step_up:
			speed=clampf((distance-LURE_STOP_RANGE)*2.0,1.4,5.7)
		body.velocity.x=direction.x*speed
		body.velocity.z=direction.z*speed
		if grounded:
			# 5.8 m/s under 12 m/s² gravity clears a full voxel, not just .7 m.
			body.velocity.y=5.8 if step_up and direction.length_squared()>.01 else -.05
		else: body.velocity.y=maxf(-18.0,body.velocity.y-12.0*dt)
		if game.call("in_water",body.position+Vector3.UP*.2): body.velocity.y=1.2
		if direction.length_squared()>.001: body.rotation.y=lerp_angle(body.rotation.y,atan2(direction.x,direction.z),minf(1.,dt*8.0))
		body.move_and_slide()
		entry["phase"]=float(entry["phase"])+dt*(12.0 if direction.length_squared()>.01 else 2.0)
		var bob:=absf(sin(float(entry["phase"]))) * (.07 if species=="rabbit" else .025)
		if species=="rabbit":
			# No whole-body cosmetic lift while idle. The physical step jump stays intact.
			var moving:=Vector2(body.velocity.x,body.velocity.z).length()>.12
			model.position.y=lerpf(model.position.y,bob*rabbit_scale(entry),minf(1.0,dt*9.0)) if moving else 0.0
		else: model.position.y=lerpf(model.position.y,bob,dt*9.0)
		model.rotation.z=lerpf(model.rotation.z,sin(float(entry["phase"]))*.035 if direction.length_squared()>.01 else 0.0,dt*9.0)
		if species=="rabbit" and Vector2(body.velocity.x,body.velocity.z).length()<=.12:model.rotation.z=0.0


# Only the authority creates these state rows. A guest creates a visual body
# with no movement/collision mask and interpolates it, never simulating AI.
func network_rows() -> Array:
	var rows: Array=[]
	for id: int in creatures:
		var e: Dictionary=creatures[id]
		var body: CharacterBody3D=e["body"]
		var row:Array=[id,e["species"],body.position,body.rotation.y,int(e["hp"]),float(e["hurt"])>0.0,Vector2(body.velocity.x,body.velocity.z).length()>.12]
		if e.get("family",false):row.append_array([-1.0,float(e.get("age",GROW_SECONDS))])
		rows.append(row)
	for id:int in corpses:
		var e:Dictionary=corpses[id]
		var body:CharacterBody3D=e["body"]
		var row:Array=[id,e["species"],body.position,body.rotation.y,0,float(e["dead_elapsed"])<.22,false,float(e["dead_elapsed"])]
		if e.get("family",false):row.append(float(e.get("age",GROW_SECONDS)))
		rows.append(row)
	return rows

func sync_remote_rows(rows: Array) -> void:
	var seen: Dictionary={}
	var seen_dead:Dictionary={}
	var accepted: Array=[]
	for row in rows:
		if not row is Array or row.size() not in [7,8,9] or not row[0] is int or row[0]<=0 or row[0]>2000000000 or str(row[1]) not in (["ember"] if inferno_active() else ["rabbit","wolf"]) or not row[2] is Vector3 or not row[2].is_finite() or not is_finite(float(row[3])): continue
		if row.size()==9 and (row[1]!="rabbit" or not row[7] is float or not is_finite(float(row[7])) or not row[8] is float or not is_finite(float(row[8])) or float(row[8])<0.0 or float(row[8])>GROW_SECONDS):continue
		var id:=int(row[0])
		var maxhp:=species_hp(str(row[1]))
		if seen.has(id) or seen_dead.has(id): continue
		var dead:bool=row.size()==8 or (row.size()==9 and float(row[7])>=0.0)
		if dead:
			if int(row[4])!=0 or not row[7] is float or not is_finite(float(row[7])) or float(row[7])<0.0 or float(row[7])>=CORPSE_SECONDS or seen_dead.size()>=MAX_CORPSES: continue
			seen_dead[id]=true
		else:
			if int(row[4])<=0 or int(row[4])>maxhp or seen.size()>=MAX_CREATURES: continue
			seen[id]=true
		accepted.append(row)
		if creatures.has(id) and creatures[id]["species"]!=row[1]: remove_creature(id)
		if corpses.has(id) and corpses[id]["species"]!=row[1]: _remove_corpse(id)
	for id: int in creatures.keys():
		if not seen.has(id):
			if seen_dead.has(id):
				var old:Dictionary=creatures[id]
				creatures.erase(id)
				_make_corpse(id,old,true)
			else: remove_creature(id)
	for id:int in corpses.keys():
		if not seen_dead.has(id): _remove_corpse(id)
	for row in accepted:
		var id:=int(row[0])
		var dead:bool=row.size()==8 or (row.size()==9 and float(row[7])>=0.0)
		var records:Dictionary=corpses if dead else creatures
		if not records.has(id):
			if create_creature(str(row[1]),row[2],id,dead)==null: continue
			records[id]["body"].rotation.y=float(row[3])
		var e: Dictionary=records[id]
		var body: CharacterBody3D=e["body"]
		e["pose_from"]=body.position
		e["pose_to"]=row[2]
		e["yaw_from"]=body.rotation.y
		e["yaw_to"]=float(row[3])
		e["pose_dt"]=0.0
		e["hp"]=int(row[4])
		e["moving"]=bool(row[6])
		if row.size()==9:
			e["age"]=float(row[8])
			apply_rabbit_scale(e)
		if dead:e["dead_elapsed"]=float(row[7])
		var mat: StandardMaterial3D=e["model"].material_override
		mat.emission_enabled=bool(row[5])
		mat.emission=Color("#de4e47")
		mat.emission_energy_multiplier=.65

func advance_remote(dt: float,observer: Vector3) -> void:
	for e: Dictionary in creatures.values():
		var body: CharacterBody3D=e["body"]
		if not e.has("pose_to"): continue
		e["pose_dt"]=minf(.10,float(e["pose_dt"])+dt)
		var weight:=float(e["pose_dt"])/.10
		body.position=Vector3(e["pose_from"]).lerp(e["pose_to"],weight)
		body.rotation.y=lerp_angle(float(e["yaw_from"]),float(e["yaw_to"]),weight)
		body.visible=body.position.distance_to(observer)<DESPAWN_RANGE
		body.collision_layer=2 if body.visible else 0
		var model: MeshInstance3D=e["model"]
		e["phase"]=float(e["phase"])+dt*(12.0 if e["moving"] else 2.0)
		model.position.y=(absf(sin(float(e["phase"])))*.07*rabbit_scale(e) if e["moving"] else 0.0) if e["species"]=="rabbit" else absf(sin(float(e["phase"])))*.025
		model.rotation.z=sin(float(e["phase"]))*.035 if e["moving"] else 0.0

	for e:Dictionary in corpses.values():
		var body:CharacterBody3D=e["body"]
		if not e.has("pose_to"):continue
		e["pose_dt"]=minf(.10,float(e["pose_dt"])+dt)
		var weight:=float(e["pose_dt"])/.10
		body.position=Vector3(e["pose_from"]).lerp(e["pose_to"],weight)
		body.rotation.y=lerp_angle(float(e["yaw_from"]),float(e["yaw_to"]),weight)
		body.visible=body.position.distance_to(observer)<DESPAWN_RANGE
		body.collision_layer=0
		_pose_corpse(e)
