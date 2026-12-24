extends Node3D
# Finite prototype; each 16x16 sector is one mesh and one collision body.
# Procedural layers and edits are data, never a Node per block.
const WALK_SPEED := 5.7
const RUN_SPEED := 7.5
const AIR_SPEED := 3.3
const SIZE := 16
const MIN_X := -100000
const MAX_X := 100000
const MIN_Z := -100000
const MAX_Z := 100000
const STREAM_RADIUS := 3
const MIN_Y := -12
const MAX_Y := 24
const AIR := 0
const GRASS := 1
const DIRT := 2
const STONE := 3
const BEDROCK := 4
const WOOD := 5
const LEAVES := 6
const WATER := 7
const ITEM_APPLE := 8
const ITEM_SAPLING := 9
const PLANKS := 10
const ITEM_STICK := 11
const ITEM_BUCKET := 12
const ITEM_WATER_BUCKET := 13
const ITEM_CLUB := 14
const WORKBENCH := 15
const ITEM_WOOD_SWORD := 16
var workbench_count := 0
var sword_durability: Array[int]=[]
var dropped_sword_mesh:=BoxMesh.new()
var dropped_sword_material:=StandardMaterial3D.new()
var craft_at_bench := false
var craft_cells: Array[int]=[]
var craft_icons: Array[Control]=[]
var craft_grid: GridContainer
var craft_result_icon: Control
var craft_result_button: Button
var craft_heading: Label
const CLUB_MAX_DURABILITY := 40
var club_durability: Array[int]=[]
var drop_club_durability: Dictionary={}
var dropped_club_mesh:=CylinderMesh.new()
var dropped_club_material:=StandardMaterial3D.new()
var bucket_count := 0
var water_bucket_count := 0
var craft_bucket_button: Button
var custom_water_sources: Dictionary={}
var renewable_water_sources: Dictionary={}
var removed_water_sources: Dictionary={}
var custom_water_columns: Dictionary={}
var dropped_bucket_mesh: ArrayMesh
var dropped_full_bucket_mesh: ArrayMesh
var empty_bucket_mat:=StandardMaterial3D.new()
var full_bucket_mat:=StandardMaterial3D.new()
var plank_count := 0
var stick_count := 0
var craft_plank_button: Button
var craft_stick_button: Button
var dropped_stick_mesh := BoxMesh.new()
var dropped_stick_material := StandardMaterial3D.new()
const POND := Vector2i(-10,-7)
const FACE_DATA := [
	[Vector3i(0,0,1),Vector3.RIGHT,Vector3.UP],
	[Vector3i(0,0,-1),Vector3.LEFT,Vector3.UP],
	[Vector3i(1,0,0),Vector3.FORWARD,Vector3.UP],
	[Vector3i(-1,0,0),Vector3.BACK,Vector3.UP],
	[Vector3i(0,1,0),Vector3.RIGHT,Vector3.FORWARD],
	[Vector3i(0,-1,0),Vector3.RIGHT,Vector3.BACK]
]
const COLORS := [Color.TRANSPARENT,Color("#79984d"),Color("#94704c"),Color("#7f878b"),Color("#3f4447"),Color("#916337"),Color("#63864d"),Color("#428fbc")]
var changes: Dictionary = {}
var chunks: Dictionary = {}
var feature_blocks: Dictionary = {}
var tree_records: Dictionary = {}
var leaf_tree_owner: Dictionary = {}
var trunk_tree_owner: Dictionary = {}
var suppressed_trees: Dictionary = {}
var dynamic_trees: Dictionary = {}
var decay_queue: Array[Vector3i] = []
var decay_marked: Dictionary = {}
var decay_timer := 0.0
var grass_timer := 0.0
var health := 100
var fall_tracking := false
var edge_anchor := false
var last_edge_safe := Vector3.ZERO
var edge_safe_valid := false
var fall_origin := 0.0
var hit_flash := 0.0
var grass_queue: Array[Vector3i] = []
var grass_marked: Dictionary = {}
var height_cache: Dictionary = {}
var stream_queue: Array[Vector2i] = []
var stream_center := Vector2i(999999,999999)
var stream_job: Dictionary = {}
var stream_slice_ms := 0.0
var water_overlay: ColorRect
var water_meshes: Dictionary = {}
var water_material := ShaderMaterial.new()
var flooded: Dictionary = {}
var flooded_by_sector: Dictionary = {}
var water_target: Dictionary = {}
var pending_fill: Array[Vector3i] = []
var draining: Dictionary = {}
var water_timer := 0.0
var void_overlay: ColorRect
var void_red := 0.0
const WATER_RANGE := 16
const FLOW_REACH := 6
var water_level: Dictionary = {}
var target_levels: Dictionary = {}
var material := StandardMaterial3D.new()
var player: CharacterBody3D
var camera: Camera3D
var hud: Label
var stone_count := 0
var dirt_count := 0
var grass_count := 0
var wood_count := 0
var leaf_count := 0
var apple_count := 0
var sapling_count := 0
var slot_items: Array[int]=[GRASS,DIRT,STONE,WOOD,LEAVES,ITEM_APPLE]
var inventory_open := false
var inventory_panel: PanelContainer
var inventory_items: GridContainer
var inventory_slot: OptionButton
var planted_origins: Dictionary = {}
var plantings: Dictionary = {}
var sapling_nodes: Dictionary = {}
var sprout_mesh: ArrayMesh
var sprout_material := StandardMaterial3D.new()
var drop_kinds: Dictionary = {}
var drop_pickup_delay: Dictionary = {}
var drop_lifetime: Dictionary = {}
var drop_amounts: Dictionary = {}
var drop_batches: Dictionary = {}
var dropped_block_mesh := BoxMesh.new()
var dropped_block_materials: Dictionary = {}
var last_place_tick := -1
var airborne_support_placed := false
var apple_drops: Dictionary = {}
var apple_nodes: Dictionary = {}
var next_apple_id := 1
var apple_mesh := SphereMesh.new()
var apple_material := StandardMaterial3D.new()
var swimming := false
var look_pitch := 0.0
var mesh_ms := 0.0
var hit_text := ""
var hud_timer := 0.0
const DAY_SECONDS := 1200.0
const NIGHT_SECONDS := 400.0
var day_clock := 0.0
var daylight_update_timer := 0.0
var day_environment: Environment
var day_sun: DirectionalLight3D
var selected := GRASS
var target_text := "—"
var goblin: CharacterBody3D
var goblin_model: Node3D
var goblin_target := Vector3.ZERO
var goblin_clock := 0.0
var goblin_health := 100
var goblin_hurt_timer := 0.0
var player_knockback_timer := 0.0
var player_knockback := Vector3.ZERO
var goblin_knockback := Vector3.ZERO
var goblin_palette: StandardMaterial3D
var goblin_attack_timer := 0.0
var goblin_player_hit_timer := 0.0
var goblin_attack_flash := 0.0
var goblin_respawn_timer := 0.0
var goblin_chasing := false
var goblin_swimming := false
var goblin_entry_timer := 0.0
var goblin_exit_target := Vector3.INF
var goblin_exit_refresh := 0.0
var goblin_rethink := 0.0
var goblin_head: Node3D
var goblin_arms: Array[Node3D] = []
var goblin_legs: Array[Node3D] = []
var goblin_elbows: Array[Node3D] = []
var goblin_knees: Array[Node3D] = []
const GOBLIN_MODEL = preload("res://goblin.glb")
var hotbar: Control
const HOTBAR = preload("res://hotbar.gd")
var pause_panel: PanelContainer
var update_label: Label
var install_button: Button
var updater: Node
var menu_open := false
var saved_player_position := Vector3.INF
var saved_player_yaw := 0.0
var saved_player_pitch := 0.0
var command_open := false
var command_history: Array[String]=[]
var history_index := 0
var history_draft := ""
var command_panel: PanelContainer
var command_entry: LineEdit
var command_hint: Label
const SAVE_PATH := "user://voxel_lab_save.json"
const UPDATER = preload("res://updater.gd")

func height_at(x: int,z: int) -> int:
	var p := Vector2i(x,z)
	if height_cache.has(p): return int(height_cache[p])
	var natural := 1+floori(sin(float(x)*.15)*1.8+cos(float(z)*.14)*1.8+sin(float(x+z)*.11)*.8)
	var d := Vector2(x-POND.x,z-POND.y).length()
	var result := natural
	if d<2.7: result=mini(natural,-3)
	elif d<4.8: result=mini(natural,-1)
	elif d<6.0: result=maxi(natural,0)
	if height_cache.size()>16000: height_cache.clear()
	height_cache[p]=result
	return result

func add_tree(pos: Vector2i,planted_base: int=-999,clear_old_air: bool=false) -> void:
	var planted := planted_base!=-999
	if tree_records.has(pos) or (not planted and (suppressed_trees.has(pos) or planted_origins.has(pos))): return
	var base := planted_base if planted else height_at(pos.x,pos.y)+1
	if not planted:
		for p: Vector3i in changes:
			if int(changes[p])>AIR and absi(p.x-pos.x)<=3 and absi(p.z-pos.y)<=3 and p.y>=base-1 and p.y<=base+8:
				suppressed_trees[pos]=true
				return
	var tall := 3+absi(hash(pos))%3
	var trunks: Array[Vector3i] = []
	var leaves: Array[Vector3i] = []
	for y in range(base,base+tall):
		var p := Vector3i(pos.x,y,pos.y)
		feature_blocks[p]=WOOD
		trunk_tree_owner[p]=pos
		leaf_tree_owner.erase(p)
		if clear_old_air and int(changes.get(p,-1))==AIR: changes.erase(p)
		trunks.append(p)
	for dy in range(-1,2):
		for dz in range(-2,3):
			for dx in range(-2,3):
				var edge := absi(dx)+absi(dz)+absi(dy)
				if edge>3: continue
				var p := Vector3i(pos.x+dx,base+tall-1+dy,pos.y+dz)
				if edge==3 and absi(hash(p))%5==0: continue
				if (not feature_blocks.has(p) or (planted and solid_at(p)==AIR)) and (planted or p.y>height_at(p.x,p.z)):
					feature_blocks[p]=LEAVES
					leaf_tree_owner[p]=pos
					trunk_tree_owner.erase(p)
					if clear_old_air and int(changes.get(p,-1))==AIR: changes.erase(p)
					leaves.append(p)
	tree_records[pos]={"trunks":trunks,"leaves":leaves}
	queue_tree_decay(pos)

func make_trees() -> void:
	for pos: Vector2i in [Vector2i(-6,5),Vector2i(8,6),Vector2i(16,0),Vector2i(-20,8),Vector2i(8,-15),Vector2i(-17,-14),Vector2i(18,15),Vector2i(-21,21)]:
		add_tree(pos)
	for pos: Vector2i in planted_origins: add_tree(pos,int(planted_origins[pos]))

func ensure_dynamic_tree(key: Vector2i) -> void:
	if key.x>=-2 and key.x<2 and key.y>=-2 and key.y<2: return
	if dynamic_trees.has(key): return
	var h := absi(hash(key))
	var pos := Vector2i(key.x*SIZE+4+h%8,key.y*SIZE+4+floori(float(h)/8.0)%8)
	if planted_origins.has(pos): return
	dynamic_trees[key]=pos
	add_tree(pos)

func tree_has_live_trunk(pos: Vector2i) -> bool:
	if not tree_records.has(pos): return false
	var record: Dictionary=tree_records[pos]
	for p: Vector3i in record["trunks"]:
		if trunk_tree_owner.get(p)==pos and block_at(p)==WOOD: return true
	return false

func remove_tree_record(pos: Vector2i) -> void:
	var record: Dictionary=tree_records.get(pos,{})
	for p: Vector3i in record.get("trunks",[]):
		if trunk_tree_owner.get(p)==pos:
			trunk_tree_owner.erase(p)
			feature_blocks.erase(p)
	for p: Vector3i in record.get("leaves",[]):
		if leaf_tree_owner.get(p)==pos:
			leaf_tree_owner.erase(p)
			feature_blocks.erase(p)
	tree_records.erase(pos)

func queue_tree_decay(pos: Vector2i) -> void:
	if not tree_records.has(pos) or tree_has_live_trunk(pos): return
	var record: Dictionary=tree_records[pos]
	for p: Vector3i in record["leaves"]:
		if leaf_tree_owner.get(p)==pos and not changes.has(p) and not decay_marked.has(p):
			decay_marked[p]=true
			decay_queue.append(p)

func maybe_drop_apple(p: Vector3i) -> void:
	if absi(hash(p))%18==0: drop_apple(p)
	if absi(hash(p+Vector3i(17,11,-5)))%8==0: drop_item(p,ITEM_SAPLING)

func sprout_triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func make_sprout_mesh() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem_color:=Color("#87613d")
	var stem_light:=Color("#a98250")
	# Two crossed narrow quads give the stem a visible profile from every side.
	sprout_triangle(st,Vector3(-.025,-.2,0),Vector3(.025,-.2,0),Vector3(.018,.22,0),stem_color)
	sprout_triangle(st,Vector3(-.025,-.2,0),Vector3(.018,.22,0),Vector3(-.018,.22,0),stem_light)
	sprout_triangle(st,Vector3(0,-.2,-.025),Vector3(0,-.2,.025),Vector3(0,.22,.018),stem_color)
	sprout_triangle(st,Vector3(0,-.2,-.025),Vector3(0,.22,.018),Vector3(0,.22,-.018),stem_light)
	for i in range(4):
		var ang:=float(i)*TAU/4.0+.4
		var dir:=Vector3(cos(ang),0,sin(ang))
		var cross:=Vector3(-dir.z,0,dir.x)
		var base:=Vector3(0,-.02+float(i%2)*.10,0)
		var tip:=base+dir*.26+Vector3.UP*.13
		var center:=base+dir*.12+Vector3.UP*.10
		var side_a:=base+dir*.105+cross*.095+Vector3.UP*.035
		var side_b:=base+dir*.105-cross*.095+Vector3.UP*.035
		sprout_triangle(st,base,side_a,center,Color("#579144"))
		sprout_triangle(st,side_a,tip,center,Color("#83b94e"))
		sprout_triangle(st,base,center,side_b,Color("#a1c96b"))
		sprout_triangle(st,center,tip,side_b,Color("#6fa550"))
	st.generate_normals()
	return st.commit()

func drop_apple(p: Vector3i) -> void:
	drop_item(p,ITEM_APPLE)

func drop_item(p: Vector3i,kind: int) -> void:
	apple_drops[next_apple_id]=Vector3(p)+Vector3(.5,.65,.5)
	drop_kinds[next_apple_id]=kind
	drop_lifetime[next_apple_id]=300.0
	next_apple_id+=1

func apple_rest_y(pos: Vector3) -> float:
	for y in range(floori(pos.y-.2),MIN_Y-1,-1):
		if solid_at(Vector3i(floori(pos.x),y,floori(pos.z)))!=AIR:
			return float(y)+1.2
	return float(MIN_Y)+1.2

func change_stock(kind: int,delta: int) -> void:
	match kind:
		GRASS: grass_count+=delta
		DIRT: dirt_count+=delta
		STONE: stone_count+=delta
		WOOD: wood_count+=delta
		LEAVES: leaf_count+=delta
		ITEM_APPLE: apple_count+=delta
		ITEM_SAPLING: sapling_count+=delta
		PLANKS: plank_count+=delta
		WORKBENCH: workbench_count+=delta
		ITEM_STICK: stick_count+=delta
		ITEM_BUCKET: bucket_count+=delta
		ITEM_WATER_BUCKET: water_bucket_count+=delta

func drop_selected() -> bool:
	var kind:=selected_material()
	if stock(kind)<=0: return false
	var forward: Vector3=-player.global_transform.basis.z
	var pos: Vector3=player.position+Vector3.UP*.8+forward*1.75
	var cell:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	if solid_at(cell)!=AIR: pos=player.position+Vector3.UP*.8
	if kind==ITEM_CLUB:
		drop_club_durability[next_apple_id]=club_durability.pop_front()
	elif kind==ITEM_WOOD_SWORD:
		drop_club_durability[next_apple_id]=sword_durability.pop_front()
	else: change_stock(kind,-1)
	apple_drops[next_apple_id]=pos
	drop_kinds[next_apple_id]=kind
	drop_pickup_delay[next_apple_id]=2.0
	drop_lifetime[next_apple_id]=300.0
	next_apple_id+=1
	hit_text="Soltou "+item_name(kind)
	hud_update()
	return true

func bucket_ring(angle: float,radius: float,y: float) -> Vector3:
	return Vector3(cos(angle)*radius,y,sin(angle)*radius)

func bucket_quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	sprout_triangle(st,a,b,c,color)
	sprout_triangle(st,a,c,d,color)

func make_bucket_mesh(full: bool) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var a:=float(i)*TAU/12.0
		var b:=float(i+1)*TAU/12.0
		var wood:=Color("#bd9161").darkened(float(i%3)*.055)
		var bottom_a:=bucket_ring(a,.115,-.13)
		var bottom_b:=bucket_ring(b,.115,-.13)
		var top_a:=bucket_ring(a,.165,.125)
		var top_b:=bucket_ring(b,.165,.125)
		bucket_quad(st,bottom_a,bottom_b,top_b,top_a,wood)
		# Two slim bindings and a thick upper rim.
		for ring in [-.085,.065]:
			var y:=float(ring)
			var radius:=lerpf(.115,.165,(y+.13)/.255)+.004
			bucket_quad(st,bucket_ring(a,radius,y),bucket_ring(b,radius,y),bucket_ring(b,radius+.004,y+.018),bucket_ring(a,radius+.004,y+.018),Color("#594536"))
		var inner_a:=bucket_ring(a,.143,.125)
		var inner_b:=bucket_ring(b,.143,.125)
		bucket_quad(st,top_a,top_b,inner_b,inner_a,Color("#775737"))
		var inside_a:=bucket_ring(a,.096,-.104)
		var inside_b:=bucket_ring(b,.096,-.104)
		bucket_quad(st,inner_a,inner_b,inside_b,inside_a,Color("#745436"))
		sprout_triangle(st,Vector3(0,-.104,0),inside_b,inside_a,Color("#8d6845"))
		sprout_triangle(st,Vector3(0,-.13,0),bottom_a,bottom_b,Color("#765236"))
		if full:
			sprout_triangle(st,Vector3(0,.102,0),bucket_ring(a,.138,.102),bucket_ring(b,.138,.102),Color("#4ba8d3").lightened(float(i%2)*.08))
	# Rounded metal handle, single grouped mesh.
	for i in range(12):
		var a:=float(i)*PI/12.0
		var b:=float(i+1)*PI/12.0
		var pa:=Vector3(cos(a)*.17,.105+sin(a)*.17,0)
		var pb:=Vector3(cos(b)*.17,.105+sin(b)*.17,0)
		var na:=Vector3(cos(a),sin(a),0)*.011
		var nb:=Vector3(cos(b),sin(b),0)*.011
		var z:=Vector3(0,0,.01)
		bucket_quad(st,pa-na-z,pb-nb-z,pb+nb-z,pa+na-z,Color("#6b7273"))
		bucket_quad(st,pa-na+z,pa+na+z,pb+nb+z,pb-nb+z,Color("#a6a7a0"))
		bucket_quad(st,pa+na-z,pb+nb-z,pb+nb+z,pa+na+z,Color("#858784"))
		bucket_quad(st,pa-na-z,pa-na+z,pb-nb+z,pb-nb-z,Color("#565e60"))
	st.generate_normals()
	return st.commit()

func prepare_dropped_blocks() -> void:
	dropped_block_mesh.size=Vector3(.32,.32,.32)
	dropped_stick_mesh.size=Vector3(.075,.39,.075)
	dropped_stick_material.albedo_color=Color("#9a6f43")
	dropped_bucket_mesh=make_bucket_mesh(false)
	dropped_full_bucket_mesh=make_bucket_mesh(true)
	for mat in [empty_bucket_mat,full_bucket_mat]:
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.85
	dropped_club_mesh.top_radius=.095
	dropped_club_mesh.bottom_radius=.035
	dropped_club_mesh.height=.54
	dropped_club_mesh.radial_segments=8
	dropped_club_material.albedo_color=Color("#795332")
	dropped_sword_mesh.size=Vector3(.11,.62,.055)
	dropped_sword_material.albedo_color=Color("#c39d67")
	var atlas:=material.albedo_texture.get_image()
	for kind: int in [GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,WORKBENCH]:
		var tile: int=8 if kind==WORKBENCH else (7 if kind==PLANKS else (kind-1 if kind<=STONE else kind))
		var image:=atlas.get_region(Rect2i(tile*32,0,32,32))
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=ImageTexture.create_from_image(image)
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.roughness=1.0
		dropped_block_materials[kind]=mat

func drop_amount(id: int) -> int:
	return int(drop_amounts.get(id,1))

func remove_drop(id: int) -> void:
	apple_drops.erase(id)
	drop_kinds.erase(id)
	drop_lifetime.erase(id)
	drop_pickup_delay.erase(id)
	drop_amounts.erase(id)
	drop_batches.erase(id)
	drop_club_durability.erase(id)
	if apple_nodes.has(id):
		apple_nodes[id].queue_free()
		apple_nodes.erase(id)

func age_drop(id: int,dt: float) -> bool:
	if not drop_batches.has(id):
		var remaining:=float(drop_lifetime.get(id,300.0))-dt
		drop_lifetime[id]=remaining
		return remaining>0.0
	var live: Array=[]
	var amount:=0
	var remaining:=0.0
	for batch: Array in drop_batches[id]:
		var left:=float(batch[1])-dt
		if left<=0.0: continue
		var count:=int(batch[0])
		live.append([count,left])
		amount+=count
		remaining=maxf(remaining,left)
	if amount<=0: return false
	drop_batches[id]=live
	drop_amounts[id]=amount
	drop_lifetime[id]=remaining
	return true

func merge_drops(keep: int,other: int) -> void:
	if keep==other or not apple_drops.has(keep) or not apple_drops.has(other): return
	var batches: Array=drop_batches.get(keep,[[drop_amount(keep),float(drop_lifetime.get(keep,300.0))]])
	var extra: Array=drop_batches.get(other,[[drop_amount(other),float(drop_lifetime.get(other,300.0))]])
	batches.append_array(extra)
	drop_batches[keep]=batches
	drop_amounts[keep]=drop_amount(keep)+drop_amount(other)
	drop_lifetime[keep]=maxf(float(drop_lifetime.get(keep,300.0)),float(drop_lifetime.get(other,300.0)))
	var delay:=maxf(float(drop_pickup_delay.get(keep,0.0)),float(drop_pickup_delay.get(other,0.0)))
	if delay>0.0: drop_pickup_delay[keep]=delay
	remove_drop(other)

func update_apples(dt: float) -> void:
	var stacks: Dictionary={}
	for id: int in apple_drops.keys():
		if not age_drop(id,dt):
			remove_drop(id)
			continue
		var delay:=maxf(0.0,float(drop_pickup_delay.get(id,0.0))-dt)
		if delay>0: drop_pickup_delay[id]=delay
		else: drop_pickup_delay.erase(id)
		var pos: Vector3=apple_drops[id]
		var key:=sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))
		if not chunks.has(key):
			if apple_nodes.has(id):
				apple_nodes[id].queue_free()
				apple_nodes.erase(id)
			continue
		var rest:=apple_rest_y(pos)
		pos.y=move_toward(pos.y,rest,dt*4.5)
		apple_drops[id]=pos
		if absf(pos.y-rest)<.01:
			var stack_key:=Vector4i(floori(pos.x),floori(pos.y),floori(pos.z),int(drop_kinds.get(id,ITEM_APPLE))*64+int(drop_club_durability.get(id,0)))
			if stacks.has(stack_key):
				merge_drops(int(stacks[stack_key]),id)
			else:
				stacks[stack_key]=id
	for id: int in apple_drops.keys():
		var pos: Vector3=apple_drops[id]
		if not chunks.has(sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))): continue
		var delay:=float(drop_pickup_delay.get(id,0.0))
		if delay<=0.0 and (player.position.distance_to(pos)<1.35 or (player.position+Vector3(0,.8,0)).distance_to(pos)<1.2):
			var kind:=int(drop_kinds.get(id,ITEM_APPLE))
			var amount:=drop_amount(id)
			if kind==ITEM_CLUB:
				for k in range(amount): club_durability.append(clampi(int(drop_club_durability.get(id,20)),1,CLUB_MAX_DURABILITY))
			elif kind==ITEM_WOOD_SWORD:
				for k in range(amount): sword_durability.append(clampi(int(drop_club_durability.get(id,30)),1,30))
			else: change_stock(kind,amount)
			hit_text="Coletou %s × %d!" % [item_name(kind),amount]
			remove_drop(id)
			continue
		var node: MeshInstance3D
		if apple_nodes.has(id): node=apple_nodes[id]
		else:
			node=MeshInstance3D.new()
			var kind:=int(drop_kinds.get(id,ITEM_APPLE))
			if kind==ITEM_SAPLING:
				node.mesh=sprout_mesh
				node.material_override=sprout_material
				node.rotation.z=PI/2.0
			elif kind==ITEM_APPLE:
				node.mesh=apple_mesh
				node.material_override=apple_material
			elif kind==ITEM_STICK:
				node.mesh=dropped_stick_mesh
				node.material_override=dropped_stick_material
				node.rotation.z=PI/2.0
			elif kind==ITEM_WOOD_SWORD:
				node.mesh=dropped_sword_mesh
				node.material_override=dropped_sword_material
				node.rotation.z=PI/2.0
			elif kind==ITEM_CLUB:
				node.mesh=dropped_club_mesh
				node.material_override=dropped_club_material
				node.rotation.z=PI/2.0
			elif kind in [ITEM_BUCKET,ITEM_WATER_BUCKET]:
				node.mesh=dropped_full_bucket_mesh if kind==ITEM_WATER_BUCKET else dropped_bucket_mesh
				node.material_override=full_bucket_mat if kind==ITEM_WATER_BUCKET else empty_bucket_mat
			else:
				node.mesh=dropped_block_mesh
				node.material_override=dropped_block_materials[kind]
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			apple_nodes[id]=node
		node.position=pos

func tree_space_clear(p: Vector3i) -> bool:
	if p.y>=MAX_Y-6 or solid_at(p+Vector3i.DOWN) not in [GRASS,DIRT]: return false
	for y in range(p.y,p.y+7):
		for dx in range(-2,3):
			for dz in range(-2,3):
				if block_at(Vector3i(p.x+dx,y,p.z+dz))!=AIR: return false
	return true

func plant_sapling(p: Vector3i) -> bool:
	if sapling_count<=0 or plantings.has(p) or not tree_space_clear(p):
		hit_text="A muda precisa de terra/grama e espaço livre."
		return false
	var pos:=Vector2i(p.x,p.z)
	if planted_origins.has(pos) or tree_records.has(pos):
		var record: Dictionary=tree_records.get(pos,{})
		for trunk: Vector3i in record.get("trunks",[]):
			if solid_at(trunk)==WOOD: return false
		for leaf: Vector3i in record.get("leaves",[]):
			if solid_at(leaf)==LEAVES: return false
	plantings[p]=25.0
	sapling_count-=1
	hit_text="Muda plantada!"
	return true

func break_sapling(p: Vector3i) -> bool:
	if not plantings.has(p): return false
	plantings.erase(p)
	if sapling_nodes.has(p):
		sapling_nodes[p].queue_free()
		sapling_nodes.erase(p)
	sapling_count+=1
	hit_text="Coletou muda!"
	hud_update()
	return true

func advance_plantings(dt: float) -> void:
	for p: Vector3i in plantings.keys():
		if not chunks.has(sector_at(p)):
			if sapling_nodes.has(p):
				sapling_nodes[p].queue_free()
				sapling_nodes.erase(p)
			continue
		if solid_at(p+Vector3i.DOWN) not in [GRASS,DIRT] or block_at(p)!=AIR:
			plantings.erase(p)
			drop_item(p,ITEM_SAPLING)
			if sapling_nodes.has(p):
				sapling_nodes[p].queue_free()
				sapling_nodes.erase(p)
			continue
		if not sapling_nodes.has(p):
			var node:=MeshInstance3D.new()
			node.mesh=sprout_mesh
			node.material_override=sprout_material
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			node.position=Vector3(p)+Vector3(.5,.22,.5)
			var click_body:=StaticBody3D.new()
			click_body.collision_layer=4
			click_body.collision_mask=0
			click_body.set_meta("sapling_cell",p)
			var hitbox:=CollisionShape3D.new()
			var selection_shape:=BoxShape3D.new()
			selection_shape.size=Vector3(.50,.46,.50)
			hitbox.shape=selection_shape
			click_body.add_child(hitbox)
			node.add_child(click_body)
			sapling_nodes[p]=node
		plantings[p]=maxf(0,float(plantings[p])-dt)
		if float(plantings[p])>0.0 or not tree_space_clear(p): continue
		var pos:=Vector2i(p.x,p.z)
		if tree_records.has(pos):
			remove_tree_record(pos)
		planted_origins[pos]=p.y
		add_tree(pos,p.y,true)
		var dirty: Dictionary={}
		var grown: Dictionary=tree_records[pos]
		for b: Vector3i in grown["trunks"]: dirty[sector_at(b)]=true
		for b: Vector3i in grown["leaves"]: dirty[sector_at(b)]=true
		for key: Vector2i in dirty:
			if chunks.has(key): build_sector(key)
		plantings.erase(p)
		sapling_nodes[p].queue_free()
		sapling_nodes.erase(p)
		hit_text="Uma árvore cresceu!"

func eat_apple() -> bool:
	if apple_count<=0:
		hit_text="Sem maçãs."
		return false
	if health>=100:
		hit_text="Vida cheia."
		return false
	apple_count-=1
	health=mini(100,health+20)
	hit_text="Comeu uma maçã."
	update_health()
	return true

func advance_decay(dt: float) -> void:
	if decay_queue.is_empty(): return
	decay_timer+=dt
	if decay_timer<1.3: return
	decay_timer=0
	var p: Vector3i=decay_queue.pop_front()
	decay_marked.erase(p)
	if not leaf_tree_owner.has(p): return
	var owner: Vector2i=leaf_tree_owner[p]
	if tree_has_live_trunk(owner): return
	if not changes.has(p) and int(feature_blocks.get(p,AIR))==LEAVES:
		changes[p]=AIR
		maybe_drop_apple(p)
		rebuild_around(p)

func selected_material() -> int:
	return slot_items[selected-1]

func in_water(pos: Vector3) -> bool:
	var p := Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	return block_at(p)==WATER and (block_at(p+Vector3i.UP)==WATER or pos.y-float(p.y)<=surface_height(p))

func solid_at(p: Vector3i) -> int:
	if p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or p.y<MIN_Y or p.y>MAX_Y:
		return AIR
	if changes.has(p):
		return int(changes[p])
	if feature_blocks.has(p):
		return int(feature_blocks[p])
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

func block_at(p: Vector3i) -> int:
	var solid := solid_at(p)
	if solid==AIR and flooded.has(p): return WATER
	return solid

func surface_height(p: Vector3i) -> float:
	return maxf(.02,maxf(.26,.9-float(water_level.get(p,0))*.09)*float(draining.get(p,1.0)))

func is_natural_water_source(p: Vector3i) -> bool:
	return p.y==0 and Vector2(p.x-POND.x,p.z-POND.y).length()<4.8 and height_at(p.x,p.z)<0 and not removed_water_sources.has(p)

func water_region(p: Vector3i) -> bool:
	if p.y<=MIN_Y or p.y>MAX_Y: return false
	if p.y<=0 and maxi(absi(p.x-POND.x),absi(p.z-POND.y))<=WATER_RANGE: return true
	return p.y<=int(custom_water_columns.get(Vector2i(p.x,p.z),MIN_Y))

func prepare_water_columns() -> void:
	custom_water_columns.clear()
	for p: Vector3i in custom_water_sources:
		for z in range(p.z-FLOW_REACH,p.z+FLOW_REACH+1):
			for x in range(p.x-FLOW_REACH,p.x+FLOW_REACH+1):
				var key:=Vector2i(x,z)
				custom_water_columns[key]=maxi(int(custom_water_columns.get(key,MIN_Y)),p.y)

func collect_water(p: Vector3i) -> bool:
	if bucket_count<=0 or block_at(p)!=WATER: return false
	if custom_water_sources.has(p):
		custom_water_sources.erase(p)
	elif is_natural_water_source(p):
		removed_water_sources[p]=true
	elif not renewable_water_sources.has(p):
		hit_text="Mire numa fonte de água, não na corrente."
		return false
	bucket_count-=1
	water_bucket_count+=1
	assign_slot(selected,ITEM_WATER_BUCKET)
	var dirty: Dictionary={}
	recompute_water(dirty)
	for key: Vector2i in dirty:
		if chunks.has(key): build_water_sector(key)
	hit_text="Balde cheio!"
	return true

func empty_water_bucket() -> void:
	water_bucket_count-=1
	bucket_count+=1
	assign_slot(selected,ITEM_BUCKET)
	hit_text="Balde esvaziado!"

func place_water(p: Vector3i) -> bool:
	if water_bucket_count<=0 or solid_at(p)!=AIR or p.y<=MIN_Y or p.y>MAX_Y or p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z:
		return false
	# Pouring into a source already full is valid; it consumes the carried water.
	if custom_water_sources.has(p) or is_natural_water_source(p) or renewable_water_sources.has(p):
		empty_water_bucket()
		return true
	if custom_water_sources.size()>=32:
		if block_at(p)==WATER:
			empty_water_bucket()
			return true
		hit_text="Limite de 32 fontes de teste. Recolha uma antes."
		return false
	custom_water_sources[p]=true
	empty_water_bucket()
	var dirty: Dictionary={}
	recompute_water(dirty)
	for key: Vector2i in dirty:
		if chunks.has(key): build_water_sector(key)
	hit_text="Água colocada!"
	return true

func pour_water_in_view() -> bool:
	var origin:=camera.global_position
	var direction: Vector3=-camera.global_transform.basis.z
	for i in range(1,101):
		var pos:=origin+direction*(float(i)*.05)
		var p:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
		if solid_at(p)!=AIR: break
		if block_at(p)==WATER and in_water(pos):
			return place_water(p)
	return false

func pick_water_in_view() -> bool:
	var origin:=camera.global_position
	var direction: Vector3=-camera.global_transform.basis.z
	for i in range(1,101):
		var pos:=origin+direction*(float(i)*.05)
		var p:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
		if solid_at(p)!=AIR: break
		if block_at(p)==WATER and (custom_water_sources.has(p) or is_natural_water_source(p) or renewable_water_sources.has(p)):
			return collect_water(p)
	hit_text="Mire numa fonte de água próxima."
	return false


func recompute_water(dirty: Dictionary, instant: bool=false) -> void:
	prepare_water_columns()
	var next_water: Dictionary = {}
	var levels: Dictionary = {}
	var queue: Array[Vector3i] = []
	# Fixed sources are the original lake; solids can displace sources.
	for z in range(POND.y-4,POND.y+5):
		for x in range(POND.x-4,POND.x+5):
			var p:=Vector3i(x,0,z)
			if is_natural_water_source(p) and solid_at(p)==AIR:
				next_water[p]=true
				levels[p]=0
				queue.append(p)
	for p: Vector3i in custom_water_sources:
		if solid_at(p)==AIR:
			next_water[p]=true
			levels[p]=0
			queue.append(p)
	# Generate only from two original sources at the same height, never from flowing water.
	renewable_water_sources.clear()
	var primary:=next_water.duplicate()
	var candidates: Dictionary={}
	var horizontal: Array[Vector3i]=[Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]
	for source: Vector3i in primary:
		for direction in horizontal:
			var q:=source+direction
			if not primary.has(q) and solid_at(q)==AIR and solid_at(q+Vector3i.DOWN)!=AIR and water_region(q):
				candidates[q]=true
	for q: Vector3i in candidates:
		var adjacent:=0
		for direction in horizontal:
			if primary.has(q+direction): adjacent+=1
		if adjacent>=2:
			renewable_water_sources[q]=true
			next_water[q]=true
			levels[q]=0
			queue.append(q)
	var i := 0
	while i<queue.size():
		var p: Vector3i=queue[i]
		i+=1
		for direction: Vector3i in [Vector3i.DOWN,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			var q := p+direction
			var cost: int=int(levels[p])+(0 if direction.y<0 else 1)
			if cost<=FLOW_REACH and water_region(q) and cost<int(levels.get(q,999)) and solid_at(q)==AIR:
				next_water[q]=true
				levels[q]=cost
				queue.append(q)
	water_target=next_water
	target_levels=levels
	pending_fill.clear()
	if instant:
		draining.clear()
		flooded=next_water.duplicate()
		rebuild_flooded_index()
		water_level=levels.duplicate()
		for p: Vector3i in flooded:
			var below:=p+Vector3i.DOWN
			if solid_at(below)==GRASS: changes[below]=DIRT
		return
	var retained: Dictionary={}
	for p: Vector3i in flooded:
		if next_water.has(p):
			retained[p]=true
			if int(water_level.get(p,0))!=int(levels[p]) or draining.has(p): dirty[sector_at(p)]=true
			draining.erase(p)
			water_level[p]=levels[p]
		elif solid_at(p)==AIR:
			# Disconnected water recedes from its exposed top instead of vanishing.
			retained[p]=true
			if not draining.has(p): draining[p]=1.0
		else:
			dirty[sector_at(p)]=true
			draining.erase(p)
			water_level.erase(p)
	flooded=retained
	rebuild_flooded_index()
	var queued: Dictionary={}
	# Breadth-first order creates an advancing water front instead of a sudden fill.
	for p: Vector3i in queue:
		if not flooded.has(p) and not queued.has(p):
			queued[p]=true
			pending_fill.append(p)
	water_timer=0.0

func advance_water(dt: float) -> void:
	if pending_fill.is_empty() and draining.is_empty(): return
	water_timer+=dt
	if water_timer<.18: return
	water_timer=0.0
	var dirty: Dictionary={}
	var terrain_dirty: Dictionary={}
	for i in range(3):
		if pending_fill.is_empty(): break
		var p: Vector3i=pending_fill.pop_front()
		if water_target.has(p) and solid_at(p)==AIR:
			flooded[p]=true
			index_flooded_cell(p)
			water_level[p]=target_levels.get(p,0)
			var below:=p+Vector3i.DOWN
			if solid_at(below)==GRASS:
				changes[below]=DIRT
				terrain_dirty[sector_at(below)]=true
			dirty[sector_at(p)]=true
			for n: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
				dirty[sector_at(p+n)]=true
	var exposed_drains: Array[Vector3i]=[]
	for p: Vector3i in draining.keys():
		if block_at(p+Vector3i.UP)!=WATER: exposed_drains.append(p)
	for p: Vector3i in exposed_drains:
		var progress := float(draining[p])-.075
		if progress<=0.0:
			draining.erase(p)
			flooded.erase(p)
			unindex_flooded_cell(p)
			water_level.erase(p)
			grass_after_edit(p)
		else: draining[p]=progress
		dirty[sector_at(p)]=true
		for n: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			dirty[sector_at(p+n)]=true
	for key: Vector2i in dirty:
		if chunks.has(key):
			if terrain_dirty.has(key): build_sector(key)
			else: build_water_sector(key)

func sector_at(p: Vector3i) -> Vector2i:
	return Vector2i(floori(float(p.x)/SIZE),floori(float(p.z)/SIZE))

func sector_body(key: Vector2i) -> StaticBody3D:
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
	return body

func append_sector_rows(key: Vector2i, st: SurfaceTool, z_start: int, z_end: int) -> int:
	var faces := 0
	for z in range(z_start,z_end):
		for x in range(key.x*SIZE,(key.x+1)*SIZE):
			for y in range(MIN_Y,MAX_Y+1):
				var p := Vector3i(x,y,z)
				var kind := block_at(p)
				if kind in [AIR,WATER]:
					continue
				var variation := 0.91+float(absi(hash(p))%19)*.01
				for face: Array in FACE_DATA:
					var n: Vector3i = face[0]
					if block_at(p+n) not in [AIR,WATER]:
						continue
					var normal := Vector3(n)
					var u: Vector3 = face[1]
					var v: Vector3 = face[2]
					var center := Vector3(p)+Vector3.ONE*.5+normal*.5
					var corners: Array[Vector3] = [center-u*.5-v*.5,center+u*.5-v*.5,center+u*.5+v*.5,center-u*.5+v*.5]
					var texture_kind := kind
					if kind==WOOD: texture_kind=6
					elif kind==LEAVES: texture_kind=7
					elif kind==PLANKS: texture_kind=8
					elif kind==WORKBENCH: texture_kind=10 if n.y>0 else (8 if n.y<0 else 9)
					if kind==GRASS:
						if n.y<0: texture_kind=DIRT
						elif n.y==0: texture_kind=5
					st.set_color(Color(variation,variation,variation,1.0))
					st.set_normal(normal)
					var uv: Array[Vector2] = [Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
					var orientation := absi(hash(p+n*31)) % 4
					for index in [0,2,1,0,3,2]:
						var coord := uv[index]
						if orientation%2==1: coord.x=1.0-coord.x
						if n.y!=0 and orientation>=2: coord.y=1.0-coord.y
						var tex_u := (float(texture_kind-1)*32.0+0.5+coord.x*31.0)/320.0
						var tex_v := (0.5+coord.y*31.0)/32.0
						st.set_uv(Vector2(tex_u,tex_v))
						st.add_vertex(corners[index])
					faces+=1
	return faces

func finish_sector(key: Vector2i,st: SurfaceTool,faces: int,elapsed_usec: int) -> void:
	var final_start := Time.get_ticks_usec()
	var body := sector_body(key)
	var visual := body.get_node("Mesh") as MeshInstance3D
	var collider := body.get_node("Collision") as CollisionShape3D
	if faces==0:
		visual.mesh=null
		collider.shape=null
	else:
		var mesh := st.commit()
		visual.mesh=mesh
		collider.shape=mesh.create_trimesh_shape()
	build_water_sector(key)
	mesh_ms=float(elapsed_usec+Time.get_ticks_usec()-final_start)/1000.0
	body.set_meta("faces",faces)


func build_sector(key: Vector2i) -> void:
	if not stream_job.is_empty() and stream_job.get("key")==key:
		stream_job.clear()
	stream_queue.erase(key)
	ensure_dynamic_tree(key)
	var start := Time.get_ticks_usec()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := append_sector_rows(key,st,key.y*SIZE,(key.y+1)*SIZE)
	finish_sector(key,st,faces,Time.get_ticks_usec()-start)

func index_flooded_cell(p: Vector3i) -> void:
	var key:=sector_at(p)
	var cells: Dictionary=flooded_by_sector.get(key,{})
	cells[p]=true
	flooded_by_sector[key]=cells

func unindex_flooded_cell(p: Vector3i) -> void:
	var key:=sector_at(p)
	if not flooded_by_sector.has(key): return
	var cells: Dictionary=flooded_by_sector[key]
	cells.erase(p)
	if cells.is_empty(): flooded_by_sector.erase(key)

func rebuild_flooded_index() -> void:
	flooded_by_sector.clear()
	for p: Vector3i in flooded:
		index_flooded_cell(p)

func build_water_sector(key: Vector2i) -> void:
	var wt := SurfaceTool.new()
	wt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var water_faces := 0
	var cells: Dictionary=flooded_by_sector.get(key,{})
	for p: Vector3i in cells:
		var top_exposed := block_at(p+Vector3i.UP)==AIR
		for face: Array in FACE_DATA:
			var n: Vector3i=face[0]
			var neighbor := block_at(p+n)
			var low_water := neighbor==WATER and n.y==0 and top_exposed and block_at(p+n+Vector3i.UP)==AIR and surface_height(p+n)<surface_height(p)
			if neighbor!=AIR and not low_water: continue
			var normal := Vector3(n)
			var u: Vector3=face[1]
			var v: Vector3=face[2]
			var center := Vector3(p)+Vector3.ONE*.5+normal*.5
			var corners: Array[Vector3]=[center-u*.5-v*.5,center+u*.5-v*.5,center+u*.5+v*.5,center-u*.5+v*.5]
			for index in [0,2,1,0,3,2]:
				var vertex: Vector3=corners[index]
				if top_exposed and vertex.y>float(p.y)+.99: vertex.y=float(p.y)+surface_height(p)
				elif low_water and vertex.y<float(p.y)+.01: vertex.y=float(p.y)+surface_height(p+n)
				wt.set_normal(normal)
				wt.add_vertex(vertex)
			water_faces+=1
	if water_faces>0:
		var water_node: MeshInstance3D
		if water_meshes.has(key): water_node=water_meshes[key]
		else:
			water_node=MeshInstance3D.new()
			water_node.material_override=water_material
			water_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(water_node)
			water_meshes[key]=water_node
		water_node.mesh=wt.commit()
	elif water_meshes.has(key):
		water_meshes[key].mesh=null

func unload_sector(key: Vector2i) -> void:
	if chunks.has(key):
		chunks[key].queue_free()
		chunks.erase(key)
	if water_meshes.has(key):
		water_meshes[key].queue_free()
		water_meshes.erase(key)
	if dynamic_trees.has(key):
		var pos: Vector2i=dynamic_trees[key]
		if not planted_origins.has(pos): remove_tree_record(pos)
		dynamic_trees.erase(key)

func refresh_stream(center: Vector2i) -> void:
	if center==stream_center: return
	stream_center=center
	stream_queue.clear()
	for key: Vector2i in chunks.keys():
		if maxi(absi(key.x-center.x),absi(key.y-center.y))>STREAM_RADIUS:
			unload_sector(key)
	for z in range(center.y-STREAM_RADIUS,center.y+STREAM_RADIUS+1):
		for x in range(center.x-STREAM_RADIUS,center.x+STREAM_RADIUS+1):
			var key:=Vector2i(x,z)
			if x*SIZE<MIN_X or x*SIZE>=MAX_X or z*SIZE<MIN_Z or z*SIZE>=MAX_Z: continue
			if not chunks.has(key): stream_queue.append(key)
	stream_queue.sort_custom(func(a: Vector2i,b: Vector2i): return a.distance_squared_to(center)<b.distance_squared_to(center))
	if not stream_job.is_empty():
		var key: Vector2i=stream_job["key"]
		if maxi(absi(key.x-center.x),absi(key.y-center.y))>STREAM_RADIUS:
			stream_job.clear()
			unload_sector(key)
		else: stream_queue.erase(key)

func ensure_near(pos: Vector3) -> void:
	var center := sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))
	refresh_stream(center)
	for z in range(center.y-1,center.y+2):
		for x in range(center.x-1,center.x+2):
			var key:=Vector2i(x,z)
			if not chunks.has(key): build_sector(key)
			stream_queue.erase(key)

func stream_step(_dt: float) -> void:
	var center := sector_at(Vector3i(floori(player.position.x),0,floori(player.position.z)))
	refresh_stream(center)
	if stream_job.is_empty():
		if stream_queue.is_empty(): return
		var key: Vector2i=stream_queue.pop_front()
		if chunks.has(key): return
		ensure_dynamic_tree(key)
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		stream_job={"key":key,"tool":tool,"row":key.y*SIZE,"faces":0,"usec":0}
	var key: Vector2i=stream_job["key"]
	var tool: SurfaceTool=stream_job["tool"]
	var row: int=stream_job["row"]
	# Adapt the row count to the previous slice to avoid expensive two-row frames.
	var row_count:=1 if stream_slice_ms>4.0 else 2
	var end_row:=mini(row+row_count,(key.y+1)*SIZE)
	var start:=Time.get_ticks_usec()
	var faces:=append_sector_rows(key,tool,row,end_row)
	var elapsed:=Time.get_ticks_usec()-start
	stream_slice_ms=float(elapsed)/1000.0
	stream_job["row"]=end_row
	stream_job["faces"]=int(stream_job["faces"])+faces
	stream_job["usec"]=int(stream_job["usec"])+elapsed
	if end_row==(key.y+1)*SIZE:
		finish_sector(key,tool,int(stream_job["faces"]),int(stream_job["usec"]))
		stream_job.clear()

func can_spread_grass(p: Vector3i) -> bool:
	if solid_at(p)!=DIRT or block_at(p+Vector3i.UP)!=AIR: return false
	for n: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		var q := p+n
		if solid_at(q)==GRASS and block_at(q+Vector3i.UP)==AIR: return true
	return false

func consider_grass(p: Vector3i) -> void:
	if can_spread_grass(p) and not grass_marked.has(p):
		grass_marked[p]=true
		grass_queue.append(p)

func grass_after_edit(p: Vector3i) -> void:
	# Covering grass with any solid makes it plain soil.
	var below := p+Vector3i.DOWN
	if solid_at(p)==GRASS and block_at(p+Vector3i.UP)==WATER: changes[p]=DIRT
	if solid_at(below)==GRASS and block_at(p)!=AIR:
		changes[below]=DIRT
	# Consider newly exposed dirt, new dirt placements and nearby grass.
	for center: Vector3i in [p,below]:
		consider_grass(center)
		for n: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			consider_grass(center+n)

func advance_grass(dt: float) -> void:
	if grass_queue.is_empty(): return
	grass_timer+=dt
	if grass_timer<3.0: return
	grass_timer=0.0
	var p: Vector3i=grass_queue.pop_front()
	grass_marked.erase(p)
	if can_spread_grass(p):
		changes[p]=GRASS
		rebuild_around(p)
		grass_after_edit(p)

func rebuild_around(p: Vector3i) -> void:
	var keys: Dictionary = {sector_at(p):true}
	for offset in [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,0,1),Vector3i(0,0,-1)]:
		keys[sector_at(p+Vector3i(offset))]=true
	if water_region(p): recompute_water(keys)
	if not stream_job.is_empty() and keys.has(stream_job["key"]):
		var key: Vector2i=stream_job["key"]
		stream_job.clear()
		stream_queue.push_front(key)
	for key: Vector2i in keys:
		if chunks.has(key):
			build_sector(key)
func dig_block(p: Vector3i) -> int:
	var kind := block_at(p)
	if kind in [AIR,BEDROCK,WATER]:
		return AIR
	var natural_leaf:=kind==LEAVES and not changes.has(p) and int(feature_blocks.get(p,AIR))==LEAVES
	changes[p]=AIR
	if natural_leaf: maybe_drop_apple(p)
	grass_after_edit(p)
	rebuild_around(p)
	match kind:
		DIRT: dirt_count+=1
		STONE: stone_count+=1
		GRASS: grass_count+=1
		WOOD:
			wood_count+=1
			if trunk_tree_owner.has(p): queue_tree_decay(trunk_tree_owner[p])
		LEAVES: leaf_count+=1
		PLANKS: plank_count+=1
		WORKBENCH: workbench_count+=1
	return kind

func stock(kind: int) -> int:
	match kind:
		GRASS: return grass_count
		DIRT: return dirt_count
		STONE: return stone_count
		WOOD: return wood_count
		LEAVES: return leaf_count
		ITEM_APPLE: return apple_count
		ITEM_SAPLING: return sapling_count
		PLANKS: return plank_count
		ITEM_STICK: return stick_count
		ITEM_BUCKET: return bucket_count
		ITEM_WATER_BUCKET: return water_bucket_count
		ITEM_CLUB: return club_durability.size()
		WORKBENCH: return workbench_count
		ITEM_WOOD_SWORD: return sword_durability.size()
	return 0

func place_block(p: Vector3i, kind: int) -> bool:
	if kind not in [GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,WORKBENCH] or stock(kind)<=0 or block_at(p) not in [AIR,WATER]:
		return false
	if p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or p.y<=MIN_Y or p.y>MAX_Y:
		return false
	var airborne_foot_block:=false
	if is_instance_valid(player):
		var top:=float(p.y)+1.0
		# Permit a tiny safe standing tolerance, never a block substantially inside the feet.
		var bridge_at_feet:=top<=player.position.y+.05
		var bounds:=AABB(player.position+Vector3(-.32,0,-.32),Vector3(.64,1.67,.64))
		if not bridge_at_feet and bounds.intersects(AABB(Vector3(p),Vector3.ONE)):
			return false
		var near_footprint:=absf(player.position.x-float(p.x)-.5)<.82 and absf(player.position.z-float(p.z)-.5)<.82
		airborne_foot_block=bridge_at_feet and top>=player.position.y-.25 and near_footprint and not player.is_on_floor() and not edge_anchor and not swimming
		if airborne_foot_block and airborne_support_placed: return false
	if is_instance_valid(goblin) and goblin_health>0:
		var npc_bounds:=AABB(goblin.position+Vector3(-.29,.02,-.29),Vector3(.58,1.58,.58))
		if npc_bounds.intersects(AABB(Vector3(p),Vector3.ONE)): return false
	if custom_water_sources.has(p): custom_water_sources.erase(p)
	elif is_natural_water_source(p): removed_water_sources[p]=true
	changes[p]=kind
	if airborne_foot_block: airborne_support_placed=true
	grass_after_edit(p)
	match kind:
		GRASS: grass_count-=1
		DIRT: dirt_count-=1
		STONE: stone_count-=1
		WOOD: wood_count-=1
		LEAVES: leaf_count-=1
		PLANKS: plank_count-=1
		WORKBENCH: workbench_count-=1
	rebuild_around(p)
	return true

func make_texture() -> ImageTexture:
	var atlas := Image.create(320,32,false,Image.FORMAT_RGB8)
	var tiles: Array[Image] = []
	var organic := FastNoiseLite.new()
	organic.seed=7919
	organic.frequency=.18
	var soil := FastNoiseLite.new()
	soil.seed=1927
	soil.frequency=.10
	for k in range(4):
		var tile := Image.create(32,32,false,Image.FORMAT_RGB8)
		for y in range(32):
			for x in range(32):
				var f := float(absi(hash(Vector3i(x,y,k)))%19)/18.0
				var v := 0.82+f*.18
				var base: Color = COLORS[k+1]
				if k==0:
					# Fine, irregular natural-looking flecks, no repeated grass symbols.
					base=Color("#91b36a")
					v=.9+organic.get_noise_2d(x,y*1.55)*.17+(f-.5)*.13
					if organic.get_noise_2d(x*2.7,y*1.1)>.4: v-=.09
				elif k==1:
					# Broader earth clusters, with subtle specks rather than aligned dots.
					base=Color("#8b6248")
					v=.89+soil.get_noise_2d(x,y)*.22+(f-.5)*.12
					if organic.get_noise_2d(x+43,y+19)>.48: v+=.07
				tile.set_pixel(x,y,base*Color(v,v,v,1))
		tiles.append(tile)
		atlas.blit_rect(tile,Rect2i(0,0,32,32),Vector2i(k*32,0))
	atlas.blit_rect(tiles[1],Rect2i(0,0,32,32),Vector2i(128,0))
	for x in range(32):
		for y in range(5+(x%3)):
			atlas.set_pixel(128+x,y,tiles[0].get_pixel(x,y))
	for k in range(5,7):
		for y in range(32):
			for x in range(32):
				var base:=Color("#916337") if k==5 else Color("#63864d")
				var r := float(absi(hash(Vector3i(x,y,k)))%21)/20.0
				var v:=.82+r*.18
				if k==5 and organic.get_noise_2d(x*1.1,y*.18)>.15: v*=.75
				if k==6:
					v+=organic.get_noise_2d(x*1.7,y*1.7)*.22
				atlas.set_pixel(k*32+x,y,base*Color(v,v,v,1))
	# Continuous horizontal wood grain, not masonry joints.
	for y in range(32):
		for x in range(32):
			var grain:=.94+organic.get_noise_2d(x*.16,y*2.9)*.17
			grain+=.035*sin(float(y)*2.3+sin(float(x)*.23)*1.5)
			if y==10 or y==21: grain*=.69
			elif y==11 or y==22: grain*=1.05
			atlas.set_pixel(224+x,y,Color("#c4a271")*Color(grain,grain,grain,1))
	# Bench sides with dark legs and thicker worktop; top has a worn timber surface.
	for y in range(32):
		for x in range(32):
			var wood:=atlas.get_pixel(224+x,y)
			var side:=wood.darkened(.15)
			if y<6: side=wood.lightened(.08)
			elif x<4 or x>27: side=wood.darkened(.40)
			elif y>=26: side=wood.darkened(.30)
			atlas.set_pixel(256+x,y,side)
			var top:=wood.lightened(.06)
			if x==3 or x==28 or y==3 or y==28: top=wood.darkened(.30)
			atlas.set_pixel(288+x,y,top)
	# One-pixel perimeter and a subtle inner highlight; no extra mesh geometry.
	for k in range(10):
		for y in range(32):
			for x in range(32):
				var px := k*32+x
				var color := atlas.get_pixel(px,y)
				if x==0 or y==0 or x==31 or y==31:
					color=color.darkened(.20)
				elif x==1 or y==1:
					color=color.lightened(.045)
				else:
					continue
				atlas.set_pixel(px,y,color)
	return ImageTexture.create_from_image(atlas)

func update_target() -> void:
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,7,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	target_text="—"
	if not hit.is_empty():
		if hit.collider==goblin:
			target_text="Goblin %d/100" % goblin_health
			return
		if hit.collider.has_meta("sapling_cell"):
			target_text="Muda plantada"
			return
		var point: Vector3=hit.position-hit.normal*.015
		var kind := block_at(Vector3i(floori(point.x),floori(point.y),floori(point.z)))
		target_text=item_name(kind)

func safe_spawn() -> Vector3:
	var fallback := Vector3(.5,float(MAX_Y)+1.05,.5)
	for radius in range(9):
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius: continue
				for y in range(MAX_Y,MIN_Y-1,-1):
					if block_at(Vector3i(x,y,z)) not in [AIR,WATER]:
						var candidate := Vector3(x+.5,y+1.05,z+.5)
						if radius==0: fallback=candidate
						if absi(y-height_at(x,z))<=2 and block_at(Vector3i(x,y+1,z))==AIR:
							return candidate
						break
	return fallback

func fall_damage(distance: float) -> int:
	return maxi(0,roundi(distance)-3)*10

func apply_damage(amount: int, reason: String="Dano de queda") -> void:
	if amount<=0: return
	health=maxi(0,health-amount)
	hit_flash=.55
	if is_instance_valid(hotbar): hotbar.call("flash_damage",amount)
	hit_text="%s: %d" % [reason,amount]
	if health==0:
		player_knockback_timer=0.0
		player_knockback=Vector3.ZERO
		health=100
		player.position=safe_spawn()
		ensure_near(player.position)
		player.velocity=Vector3.ZERO
		fall_tracking=false
		edge_anchor=false
		hit_text="Você morreu e voltou ao nascimento."
	update_health()

func update_health() -> void:
	if is_instance_valid(hotbar): hotbar.call("set_health",health)

func recover_player() -> void:
	player.position=safe_spawn()
	ensure_near(player.position)
	player.velocity=Vector3.ZERO
	fall_tracking=false
	edge_anchor=false
	set_menu(false)
	hit_text="Você voltou a um local seguro."

func make_menu(canvas: CanvasLayer) -> void:
	var root := Control.new()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hotbar=HOTBAR.new()
	root.add_child(hotbar)
	hotbar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hotbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.offset_left=-250
	hotbar.offset_right=250
	hotbar.offset_top=-140
	hotbar.offset_bottom=-12
	hotbar.call("set_atlas",material.albedo_texture)
	hotbar.set_drag_forwarding(Callable(),_hotbar_accept_drop,_hotbar_receive_drop)
	update_health()
	pause_panel=PanelContainer.new()
	root.add_child(pause_panel)
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left=-215
	pause_panel.offset_right=215
	pause_panel.offset_top=-145
	pause_panel.offset_bottom=145
	var box := VBoxContainer.new()
	pause_panel.add_child(box)
	var title := Label.new()
	title.text="Clareira Voxel 0.1.57"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var resume := Button.new()
	resume.text="Voltar ao jogo"
	resume.pressed.connect(func(): set_menu(false))
	box.add_child(resume)
	var recover := Button.new()
	recover.text="Voltar a um local seguro"
	recover.pressed.connect(recover_player)
	box.add_child(recover)
	var check := Button.new()
	check.text="Verificar atualizações"
	check.pressed.connect(func(): updater.call("check_updates"))
	box.add_child(check)
	install_button=Button.new()
	install_button.text="Baixar e instalar"
	install_button.disabled=true
	install_button.pressed.connect(func(): updater.call("download_and_install"))
	box.add_child(install_button)
	update_label=Label.new()
	update_label.custom_minimum_size.x=380
	update_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	update_label.text="Atualizações do laboratório"
	box.add_child(update_label)
	var quit_button := Button.new()
	quit_button.text="Salvar e sair"
	quit_button.pressed.connect(_save_and_quit)
	box.add_child(quit_button)
	pause_panel.hide()
	make_command_panel(root)
	make_inventory(root)

func item_name(kind: int) -> String:
	return ["—","Grama","Terra","Pedra","Base resistente","Madeira","Folhas","Água","Maçã","Muda","Tábuas","Gravetos","Balde vazio","Balde de água","Porrete","Bancada","Espada de madeira"][kind]

func make_inventory(root: Control) -> void:
	inventory_panel=PanelContainer.new()
	root.add_child(inventory_panel)
	inventory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	inventory_panel.offset_left=-385
	inventory_panel.offset_right=385
	inventory_panel.offset_top=-190
	inventory_panel.offset_bottom=190
	var box:=VBoxContainer.new()
	inventory_panel.add_child(box)
	var title:=Label.new()
	title.text="Inventário · arraste os itens"
	box.add_child(title)
	var layout:=HBoxContainer.new()
	layout.add_theme_constant_override("separation",18)
	box.add_child(layout)
	var left:=VBoxContainer.new()
	layout.add_child(left)
	inventory_slot=OptionButton.new()
	for i in range(1,7): inventory_slot.add_item("Espaço %d" % i,i)
	left.add_child(inventory_slot)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(390,252)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	inventory_items=GridContainer.new()
	inventory_items.columns=4
	inventory_items.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	inventory_items.add_theme_constant_override("h_separation",8)
	inventory_items.add_theme_constant_override("v_separation",6)
	scroll.add_child(inventory_items)
	var right:=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	layout.add_child(right)
	craft_heading=Label.new()
	right.add_child(craft_heading)
	var crafting:=HBoxContainer.new()
	crafting.alignment=BoxContainer.ALIGNMENT_CENTER
	crafting.add_theme_constant_override("separation",3)
	right.add_child(crafting)
	craft_grid=GridContainer.new()
	craft_grid.add_theme_constant_override("h_separation",0)
	craft_grid.add_theme_constant_override("v_separation",0)
	crafting.add_child(craft_grid)
	var arrow:=Label.new()
	arrow.text="→"
	arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	arrow.add_theme_font_size_override("font_size",26)
	crafting.add_child(arrow)
	craft_result_button=Button.new()
	craft_result_button.custom_minimum_size=Vector2(78,78)
	craft_result_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	craft_result_button.flat=true
	craft_result_button.tooltip_text="Clique para recolher o resultado"
	craft_result_button.pressed.connect(take_craft_result)
	crafting.add_child(craft_result_button)
	craft_result_icon=HOTBAR.new()
	craft_result_button.add_child(craft_result_icon)
	craft_result_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	craft_result_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	craft_result_icon.call("set_atlas",material.albedo_texture)
	var hint:=Label.new()
	hint.text="Arraste os itens para os círculos.\nClique no resultado para fabricar.\nClique num círculo ocupado para limpar."
	hint.add_theme_font_size_override("font_size",14)
	right.add_child(hint)
	var close:=Button.new()
	close.text="Voltar (E)"
	close.pressed.connect(func(): set_inventory(false))
	box.add_child(close)
	build_craft_grid(false)
	inventory_panel.hide()

func build_craft_grid(bench: bool) -> void:
	craft_at_bench=bench
	craft_heading.text="Bancada · fabricação 3×3" if bench else "Fabricação 2×2"
	for child in craft_grid.get_children():
		craft_grid.remove_child(child)
		child.queue_free()
	craft_icons.clear()
	craft_cells.clear()
	craft_cells.resize(9 if bench else 4)
	craft_cells.fill(0)
	craft_grid.columns=3 if bench else 2
	for i in range(craft_cells.size()):
		var slot:=Button.new()
		slot.flat=true
		slot.custom_minimum_size=Vector2(70,70)
		slot.tooltip_text="Arraste um ingrediente; clique para limpar"
		slot.pressed.connect(_clear_craft_slot.bind(i))
		slot.set_drag_forwarding(Callable(),_craft_accept.bind(i),_craft_drop.bind(i))
		craft_grid.add_child(slot)
		var icon: Control=HOTBAR.new()
		slot.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		icon.call("set_atlas",material.albedo_texture)
		craft_icons.append(icon)
	refresh_craft_grid()

func _craft_accept(_pos: Vector2,data: Variant,slot: int) -> bool:
	if not inventory_open or not data is Dictionary or not data.has("inventory_item") or slot<0 or slot>=craft_cells.size(): return false
	var kind:=int(data["inventory_item"])
	if kind not in [WOOD,PLANKS,ITEM_STICK]: return false
	var used:=0
	for i in range(craft_cells.size()):
		if i!=slot and craft_cells[i]==kind: used+=1
	return stock(kind)>used

func _craft_drop(pos: Vector2,data: Variant,slot: int) -> void:
	if not _craft_accept(pos,data,slot): return
	craft_cells[slot]=int(data["inventory_item"])
	refresh_craft_grid()

func _clear_craft_slot(slot: int) -> void:
	craft_cells[slot]=0
	refresh_craft_grid()

func craft_grid_result() -> Vector2i:
	var counts: Dictionary={}
	var filled:=0
	for item: int in craft_cells:
		if item==0: continue
		counts[item]=int(counts.get(item,0))+1
		filled+=1
	for item: int in counts:
		if stock(item)<int(counts[item]): return Vector2i.ZERO
	if craft_at_bench:
		if filled==3:
			if int(counts.get(PLANKS,0))==3:
				for row in range(2):
					var start: int=row*3
					if craft_cells[start]==PLANKS and craft_cells[start+2]==PLANKS and craft_cells[start+4]==PLANKS: return Vector2i(ITEM_BUCKET,1)
			for col in range(3):
				if craft_cells[col]==PLANKS and craft_cells[col+3]==PLANKS and craft_cells[col+6]==ITEM_STICK: return Vector2i(ITEM_WOOD_SWORD,1)
		return Vector2i.ZERO
	if filled==1 and int(counts.get(WOOD,0))==1: return Vector2i(PLANKS,4)
	if filled==2 and int(counts.get(PLANKS,0))==2:
		if (craft_cells[0]==PLANKS and craft_cells[2]==PLANKS) or (craft_cells[1]==PLANKS and craft_cells[3]==PLANKS): return Vector2i(ITEM_STICK,4)
	if filled==3 and int(counts.get(PLANKS,0))==3: return Vector2i(ITEM_BUCKET,1)
	if filled==4 and int(counts.get(PLANKS,0))==4: return Vector2i(WORKBENCH,1)
	return Vector2i.ZERO

func refresh_craft_grid() -> void:
	for i in range(craft_icons.size()):
		craft_icons[i].call("set_inventory_icon",craft_cells[i],1 if craft_cells[i]>0 else 0)
	var result:=craft_grid_result()
	craft_result_icon.call("set_inventory_icon",result.x,result.y)
	craft_result_button.disabled=result.x==0
	craft_result_button.tooltip_text=item_name(result.x)+" × "+str(result.y) if result.x!=0 else "Nenhuma receita"

func take_craft_result() -> void:
	var result:=craft_grid_result()
	if result.x==0: return
	if craft_recipe(result.x):
		craft_cells.fill(0)
		refresh_inventory()

func refresh_inventory() -> void:
	for child in inventory_items.get_children():
		inventory_items.remove_child(child)
		child.queue_free()
	for item: int in [GRASS,DIRT,STONE,WOOD,LEAVES,ITEM_APPLE,ITEM_SAPLING,PLANKS,ITEM_STICK,ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_CLUB,WORKBENCH,ITEM_WOOD_SWORD]:
		if stock(item)<=0: continue
		add_inventory_circle(item,stock(item))
	while inventory_items.get_child_count()<12:
		add_inventory_circle(0,0)
	refresh_craft_grid()

func craft_recipe(item: int) -> bool:
	var amount:=4
	if item==PLANKS and wood_count>=1:
		wood_count-=1
		plank_count+=4
	elif item==ITEM_STICK and plank_count>=2:
		plank_count-=2
		stick_count+=4
	elif item==ITEM_BUCKET and plank_count>=3:
		plank_count-=3
		bucket_count+=1
		amount=1
	elif item==WORKBENCH and plank_count>=4:
		plank_count-=4
		workbench_count+=1
		amount=1
	elif item==ITEM_WOOD_SWORD and craft_at_bench and plank_count>=2 and stick_count>=1:
		plank_count-=2
		stick_count-=1
		sword_durability.append(30)
		amount=1
	else:
		return false
	hit_text="Fabricou %s × %d!" % [item_name(item),amount]
	hud_update()
	return true

func add_inventory_circle(item: int, amount: int) -> void:
	var button:=Button.new()
	button.custom_minimum_size=Vector2(86,78)
	button.flat=true
	button.focus_mode=Control.FOCUS_NONE
	if item>0:
		button.tooltip_text="%s × %d" % [item_name(item),amount]
		if item==ITEM_CLUB and not club_durability.is_empty(): button.tooltip_text+=" | Durabilidade %d/40" % club_durability[0]
		button.pressed.connect(_assign_inventory_item.bind(item))
		button.set_drag_forwarding(_inventory_drag.bind(item,button),Callable(),Callable())
	else:
		button.mouse_filter=Control.MOUSE_FILTER_IGNORE
	inventory_items.add_child(button)
	var icon: Control=HOTBAR.new()
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.call("set_atlas",material.albedo_texture)
	icon.call("set_inventory_icon",item,amount)

func _inventory_drag(_at: Vector2,item: int,source: Control) -> Variant:
	if stock(item)<=0: return null
	var preview: Control=HOTBAR.new()
	preview.size=Vector2(76,76)
	preview.call("set_atlas",material.albedo_texture)
	preview.call("set_inventory_icon",item,stock(item))
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	source.set_drag_preview(preview)
	return {"inventory_item":item}

func hotbar_slot_at(pos: Vector2) -> int:
	var start: float=(hotbar.size.x-78.0*6.0)/2.0
	var slot:=floori((pos.x-start)/78.0)
	if slot<0 or slot>=6: return 0
	var center:=Vector2(start+39.0+78.0*slot,72.0)
	if center.distance_to(pos)>38.0: return 0
	return slot+1

func _hotbar_accept_drop(pos: Vector2,data: Variant) -> bool:
	return inventory_open and data is Dictionary and data.has("inventory_item") and stock(int(data["inventory_item"]))>0 and hotbar_slot_at(pos)>0

func _hotbar_receive_drop(pos: Vector2,data: Variant) -> void:
	if not _hotbar_accept_drop(pos,data): return
	var slot:=hotbar_slot_at(pos)
	if assign_slot(slot,int(data["inventory_item"])):
		inventory_slot.select(slot-1)
		refresh_inventory()

func _assign_inventory_item(item: int) -> void:
	assign_slot(inventory_slot.get_selected_id(),item)
	refresh_inventory()

func assign_slot(slot: int,item: int) -> bool:
	if slot<1 or slot>6 or item not in [GRASS,DIRT,STONE,WOOD,LEAVES,ITEM_APPLE,ITEM_SAPLING,PLANKS,ITEM_STICK,ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_CLUB,WORKBENCH,ITEM_WOOD_SWORD] or stock(item)<=0: return false
	var index:=slot_items.find(item)
	if index>=0 and index!=slot-1: slot_items[index]=slot_items[slot-1]
	slot_items[slot-1]=item
	selected=slot
	hud_update()
	return true

func set_inventory(open: bool,bench: bool=false) -> void:
	inventory_open=open
	inventory_panel.visible=open
	hotbar.mouse_filter=Control.MOUSE_FILTER_STOP if open else Control.MOUSE_FILTER_IGNORE
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		build_craft_grid(bench)
		inventory_slot.select(selected-1)
		refresh_inventory()
	else:
		craft_cells.fill(0)

func make_command_panel(root: Control) -> void:
	command_panel=PanelContainer.new()
	root.add_child(command_panel)
	command_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	command_panel.offset_left=-420
	command_panel.offset_right=420
	command_panel.offset_top=-200
	command_panel.offset_bottom=-110
	var box := VBoxContainer.new()
	command_panel.add_child(box)
	command_hint=Label.new()
	command_hint.text="/tp X Y Z | /tp goblin player | /tp goblin X Y Z | /spawn"
	box.add_child(command_hint)
	command_entry=LineEdit.new()
	command_entry.placeholder_text="/tp 5 3 10"
	command_entry.text_submitted.connect(submit_command)
	box.add_child(command_entry)
	command_panel.hide()

func set_command(open: bool) -> void:
	command_open=open
	command_panel.visible=open
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		command_entry.clear()
		history_index=command_history.size()
		history_draft=""
		command_hint.text="/tp X Y Z | /tp goblin player | /tp goblin X Y Z | /spawn"
		command_entry.call_deferred("grab_focus")
	else:
		command_entry.release_focus()

func goblin_teleport(p: Vector3i) -> String:
	if p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or p.y<=MIN_Y or p.y>MAX_Y+1:
		return "Destino fora do mapa."
	ensure_dynamic_tree(sector_at(p))
	if block_at(p)!=AIR or block_at(p+Vector3i.UP)!=AIR:
		return "Destino ocupado. Escolha um espaço livre."
	var target:=Vector3(p)+Vector3(.5,.05,.5)
	if target.distance_to(player.position)<.8:
		return "Escolha um lugar ao lado do jogador."
	if goblin_health<=0: goblin_reset()
	goblin.position=target
	goblin_swimming=false
	goblin_entry_timer=0.0
	goblin_exit_target=Vector3.INF
	goblin_target=target
	goblin.velocity=Vector3.ZERO
	goblin_rethink=0.0
	goblin_attack_timer=1.5
	goblin.visible=target.distance_to(player.position)<36.0
	return ""

func goblin_teleport_to_player() -> String:
	var base:=Vector3i(floori(player.position.x),floori(player.position.y),floori(player.position.z))
	for radius in range(1,4):
		for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,-1,1]:
				var p:=base+d*radius+Vector3i.UP*int(dy)
				if goblin_ground(p+Vector3i.DOWN):
					var result:=goblin_teleport(p)
					if result.is_empty(): return ""
	return "Não há espaço seguro ao lado do jogador."

func execute_command(raw: String) -> String:
	var parts := raw.strip_edges().split(" ",false)
	if parts.is_empty(): return "Digite /tp X Y Z ou /spawn"
	if parts[0].to_lower()=="/spawn" and parts.size()==1:
		player.position=safe_spawn()
		ensure_near(player.position)
		player.velocity=Vector3.ZERO
		fall_tracking=false
		edge_anchor=false
		return ""
	if parts[0].to_lower()=="/tp" and parts.size()>=2 and parts[1].to_lower()=="goblin":
		if parts.size()==3 and parts[2].to_lower()=="player": return goblin_teleport_to_player()
		if parts.size()!=5: return "Use /tp goblin X Y Z ou /tp goblin player"
		for i in range(2,5):
			if not parts[i].is_valid_int(): return "As coordenadas precisam ser inteiras."
		return goblin_teleport(Vector3i(int(parts[2]),int(parts[3]),int(parts[4])))
	if parts[0].to_lower()!="/tp" or parts.size()!=4:
		return "Use /tp X Y Z (números inteiros) ou /spawn"
	for i in range(1,4):
		if not parts[i].is_valid_int(): return "As coordenadas precisam ser inteiras."
	var x:=int(parts[1])
	var y:=int(parts[2])
	var z:=int(parts[3])
	if x<MIN_X or x>=MAX_X or z<MIN_Z or z>=MAX_Z or y<=MIN_Y or y>MAX_Y+1:
		return "Destino fora do mapa."
	var p := Vector3i(x,y,z)
	ensure_dynamic_tree(sector_at(p))
	if block_at(p)!=AIR or block_at(p+Vector3i.UP)!=AIR:
		return "Destino ocupado por blocos. Escolha outro Y ou use /spawn."
	player.position=Vector3(x+.5,y+.05,z+.5)
	ensure_near(player.position)
	player.velocity=Vector3.ZERO
	fall_tracking=false
	edge_anchor=false
	return ""

func remember_command(raw: String) -> void:
	var line:=raw.strip_edges()
	if line.is_empty(): return
	if command_history.is_empty() or command_history.back()!=line:
		command_history.append(line)
		while command_history.size()>50: command_history.pop_front()
	history_index=command_history.size()
	history_draft=""

func command_history_step(direction: int) -> void:
	if command_history.is_empty(): return
	if direction<0 and history_index==command_history.size():
		history_draft=command_entry.text
	history_index=clampi(history_index+direction,0,command_history.size())
	command_entry.text=history_draft if history_index==command_history.size() else command_history[history_index]
	command_entry.caret_column=command_entry.text.length()

func submit_command(raw: String) -> void:
	remember_command(raw)
	var error := execute_command(raw)
	if error.is_empty():
		hit_text="Comando executado!"
		set_command(false)
	else:
		command_hint.text=error

func _input(event: InputEvent) -> void:
	if inventory_open and event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_E]:
		set_inventory(false)
		get_viewport().set_input_as_handled()
		return
	if command_open and event is InputEventKey and event.pressed and event.keycode in [KEY_UP,KEY_DOWN]:
		command_history_step(-1 if event.keycode==KEY_UP else 1)
		get_viewport().set_input_as_handled()
		return
	if command_open and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		set_command(false)
		get_viewport().set_input_as_handled()

func set_menu(open: bool) -> void:
	menu_open=open
	pause_panel.visible=open
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED

func on_update_state(state: Dictionary) -> void:
	update_label.text=str(state.get("message",""))
	install_button.disabled=str(state.get("phase",""))!="ready"

func _save_and_quit() -> void:
	if save_lab(): get_tree().quit()
	else: update_label.text="Não foi possível salvar o laboratório."

func install_update() -> void:
	if not save_lab():
		updater.call("abort_install","Não foi possível salvar o laboratório. Atualização cancelada.")
		return
	if updater.call("launch_installer"):
		get_tree().quit()

func player_pose_for_save() -> Array:
	if not is_instance_valid(player): return []
	var pos:=player.position
	if not pos.is_finite() or pos.y<=MIN_Y or pos.y>MAX_Y+8: return []
	return [pos.x,pos.y,pos.z,player.rotation.y,look_pitch]

func position_is_clear(pos: Vector3) -> bool:
	if not pos.is_finite() or pos.x<MIN_X+.3 or pos.x>MAX_X-.3 or pos.z<MIN_Z+.3 or pos.z>MAX_Z-.3 or pos.y<=MIN_Y or pos.y>MAX_Y+8: return false
	for x in range(floori(pos.x-.29),floori(pos.x+.29)+1):
		for z in range(floori(pos.z-.29),floori(pos.z+.29)+1):
			for y in range(floori(pos.y+.06),floori(pos.y+1.60)+1):
				if solid_at(Vector3i(x,y,z))!=AIR: return false
	return true

func restored_player_position() -> Vector3:
	if not saved_player_position.is_finite(): return safe_spawn()
	if position_is_clear(saved_player_position): return saved_player_position
	for radius in range(3):
		for dy in range(4):
			for x in range(-radius,radius+1):
				for z in range(-radius,radius+1):
					var candidate:=saved_player_position+Vector3(x,dy,z)
					if position_is_clear(candidate): return candidate
	return safe_spawn()

func save_lab() -> bool:
	var entries: Array = []
	for p: Vector3i in changes:
		entries.append([p.x,p.y,p.z,changes[p]])
	var suppressed: Array = []
	for pos: Vector2i in suppressed_trees:
		suppressed.append([pos.x,pos.y])
	var fruits: Array=[]
	for id: int in apple_drops:
		var pos: Vector3=apple_drops[id]
		fruits.append([id,pos.x,pos.y,pos.z,drop_kinds.get(id,ITEM_APPLE),drop_lifetime.get(id,300.0),drop_amount(id),drop_batches.get(id,[]),drop_club_durability.get(id,0)])
	var plants:Array=[]
	for p: Vector3i in plantings: plants.append([p.x,p.y,p.z,plantings[p]])
	var planted:Array=[]
	for pos: Vector2i in planted_origins: planted.append([pos.x,planted_origins[pos],pos.y])
	var water_sources: Array=[]
	for p: Vector3i in custom_water_sources: water_sources.append([p.x,p.y,p.z])
	var removed_sources: Array=[]
	for p: Vector3i in removed_water_sources: removed_sources.append([p.x,p.y,p.z])
	var file := FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify({"edits":entries,"suppressed_trees":suppressed,"counts":[grass_count,dirt_count,stone_count,wood_count,leaf_count,apple_count,sapling_count,plank_count,stick_count,bucket_count,water_bucket_count,workbench_count],"health":health,"apples":fruits,"slots":slot_items,"plantings":plants,"planted":planted,"day_clock":day_clock,"command_history":command_history,"player_pose":player_pose_for_save(),"water_sources":water_sources,"removed_water_sources":removed_sources,"club_durability":club_durability,"sword_durability":sword_durability}))
	file.flush()
	return file.get_error()==OK

func load_lab() -> void:
	if DisplayServer.get_name()=="headless" or not FileAccess.file_exists(SAVE_PATH): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary: return
	day_clock=fposmod(float(data.get("day_clock",0.0)),DAY_SECONDS+NIGHT_SECONDS)
	var pose: Variant=data.get("player_pose",[])
	if pose is Array and pose.size()==5:
		var pos:=Vector3(float(pose[0]),float(pose[1]),float(pose[2]))
		if pos.is_finite() and absf(pos.x)<MAX_X and absf(pos.z)<MAX_Z and pos.y>MIN_Y and pos.y<=MAX_Y+8:
			saved_player_position=pos
			saved_player_yaw=float(pose[3]) if is_finite(float(pose[3])) else 0.0
			saved_player_pitch=clampf(float(pose[4]),-1.52,1.52) if is_finite(float(pose[4])) else 0.0
	for durability in data.get("sword_durability",[]):
		if int(durability)>0: sword_durability.append(clampi(int(durability),1,30))
	for durability in data.get("club_durability",[]):
		if int(durability)>0: club_durability.append(clampi(int(durability),1,CLUB_MAX_DURABILITY))
	var stored_commands: Variant=data.get("command_history",[])
	if stored_commands is Array:
		for line in stored_commands:
			if line is String: remember_command(line)
	var entries: Variant = data.get("edits",[])
	if entries is Array:
		for row in entries:
			if not row is Array or row.size()!=4: continue
			var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
			var kind := int(row[3])
			if p.x>=MIN_X and p.x<MAX_X and p.z>=MIN_Z and p.z<MAX_Z and p.y>MIN_Y and p.y<=MAX_Y and kind in [AIR,GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,WORKBENCH]:
				changes[p]=kind
	for row in data.get("water_sources",[]):
		if row is Array and row.size()==3:
			var p:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if p.y>MIN_Y and p.y<=MAX_Y and p.x>=MIN_X and p.x<MAX_X and p.z>=MIN_Z and p.z<MAX_Z and custom_water_sources.size()<32: custom_water_sources[p]=true
	for row in data.get("removed_water_sources",[]):
		if row is Array and row.size()==3:
			var p:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if p.y==0 and Vector2(p.x-POND.x,p.z-POND.y).length()<4.8: removed_water_sources[p]=true
	var excluded: Variant = data.get("suppressed_trees",[])
	if excluded is Array:
		for row in excluded:
			if row is Array and row.size()==2:
				suppressed_trees[Vector2i(int(row[0]),int(row[1]))]=true
	health=clampi(int(data.get("health",100)),1,100)
	var counts: Variant = data.get("counts",[])
	if counts is Array and counts.size()>=3:
		grass_count=maxi(0,int(counts[0]))
		dirt_count=maxi(0,int(counts[1]))
		stone_count=maxi(0,int(counts[2]))
		if counts.size()>=5:
			wood_count=maxi(0,int(counts[3]))
			leaf_count=maxi(0,int(counts[4]))
		if counts.size()>=6: apple_count=maxi(0,int(counts[5]))
		if counts.size()>=7: sapling_count=maxi(0,int(counts[6]))
		if counts.size()>=8: plank_count=maxi(0,int(counts[7]))
		if counts.size()>=9: stick_count=maxi(0,int(counts[8]))
		if counts.size()>=10: bucket_count=maxi(0,int(counts[9]))
		if counts.size()>=11: water_bucket_count=maxi(0,int(counts[10]))
		if counts.size()>=12: workbench_count=maxi(0,int(counts[11]))
	var saved_slots: Variant=data.get("slots",[])
	if saved_slots is Array and saved_slots.size()==6:
		for i in range(6):
			var kind:=int(saved_slots[i])
			if kind in [GRASS,DIRT,STONE,WOOD,LEAVES,ITEM_APPLE,ITEM_SAPLING,PLANKS,ITEM_STICK,ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_CLUB,WORKBENCH,ITEM_WOOD_SWORD]: slot_items[i]=kind
	var plants: Variant=data.get("plantings",[])
	if plants is Array:
		for row in plants:
			if row is Array and row.size()==4:
				plantings[Vector3i(int(row[0]),int(row[1]),int(row[2]))]=maxf(0,float(row[3]))
	var planted: Variant=data.get("planted",[])
	if planted is Array:
		for row in planted:
			if row is Array and row.size()==3:
				planted_origins[Vector2i(int(row[0]),int(row[2]))]=int(row[1])
	var fruits: Variant=data.get("apples",[])
	if fruits is Array:
		for row in fruits:
			if row is Array and row.size()>=4:
				var id:=int(row[0])
				var pos:=Vector3(float(row[1]),float(row[2]),float(row[3]))
				if id>0 and pos.is_finite():
					apple_drops[id]=pos
					drop_kinds[id]=int(row[4]) if row.size()>=5 and int(row[4]) in [GRASS,DIRT,STONE,WOOD,LEAVES,ITEM_APPLE,ITEM_SAPLING,PLANKS,ITEM_STICK,ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_CLUB,WORKBENCH,ITEM_WOOD_SWORD] else ITEM_APPLE
					drop_lifetime[id]=clampf(float(row[5]),0.0,300.0) if row.size()>=6 else 300.0
					drop_amounts[id]=maxi(1,int(row[6])) if row.size()>=7 else 1
					if row.size()>=8 and row[7] is Array and not row[7].is_empty(): drop_batches[id]=row[7]
					if int(drop_kinds[id]) in [ITEM_CLUB,ITEM_WOOD_SWORD]: drop_club_durability[id]=clampi(int(row[8]),1,30 if int(drop_kinds[id])==ITEM_WOOD_SWORD else CLUB_MAX_DURABILITY) if row.size()>=9 else 20
					next_apple_id=maxi(next_apple_id,id+1)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(player):
		save_lab()

func _ready() -> void:
	get_window().title = "Clareira - Laboratorio Voxel 0.1.57"
	material.vertex_color_use_as_albedo=true
	material.albedo_texture=make_texture()
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	prepare_dropped_blocks()
	load_lab()
	apple_mesh.radius=.18
	apple_mesh.height=.34
	apple_mesh.radial_segments=10
	apple_mesh.rings=5
	apple_material.albedo_color=Color("#c7362b")
	apple_material.roughness=.7
	sprout_mesh=make_sprout_mesh()
	sprout_material.vertex_color_use_as_albedo=true
	sprout_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sprout_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	make_trees()
	recompute_water({},true)
	for p: Vector3i in changes.keys(): grass_after_edit(p)
	var water_shader := Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
varying vec3 water_pos;
void vertex() { water_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
    float w=sin(water_pos.x*2.8+water_pos.z*1.7+TIME*1.1)+sin(water_pos.z*3.1-water_pos.x*1.4-TIME*.8);
    float ripple=smoothstep(.4,1.8,w);
    ALBEDO=mix(vec3(.13,.40,.65),vec3(.32,.67,.80),ripple*.55);
    ALPHA=.66+ripple*.08;
    ROUGHNESS=.35;
}
"""
	water_material.shader=water_shader
	material.roughness=1.0
	var environment := Environment.new()
	day_environment=environment
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#9bbcc5")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#d6e5d9")
	environment.ambient_light_energy=.75
	environment.fog_enabled=true
	environment.fog_light_color=environment.background_color
	environment.fog_mode=Environment.FOG_MODE_DEPTH
	environment.fog_density=1.0
	environment.fog_depth_begin=36.0
	environment.fog_depth_end=48.0
	environment.fog_depth_curve=1.0
	var world := WorldEnvironment.new()
	world.environment=environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	day_sun=sun
	sun.rotation_degrees=Vector3(-50,-35,0)
	sun.shadow_enabled=false
	add_child(sun)
	apply_daylight()
	var initial_sector:=sector_at(Vector3i(floori(saved_player_position.x),0,floori(saved_player_position.z))) if saved_player_position.is_finite() else Vector2i.ZERO
	refresh_stream(initial_sector)
	while not stream_queue.is_empty():
		var key: Vector2i=stream_queue.pop_front()
		build_sector(key)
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
	player.position=restored_player_position()
	ensure_near(player.position)
	player.rotation.y=saved_player_yaw
	look_pitch=saved_player_pitch
	camera.rotation.x=look_pitch
	setup_goblin()
	var canvas := CanvasLayer.new()
	add_child(canvas)
	water_overlay=ColorRect.new()
	canvas.add_child(water_overlay)
	water_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	water_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	water_overlay.color=Color(.04,.24,.45,0)
	void_overlay=ColorRect.new()
	canvas.add_child(void_overlay)
	void_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	void_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	void_overlay.color=Color(.55,.04,.04,0)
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
	make_menu(canvas)
	updater=UPDATER.new()
	add_child(updater)
	updater.connect("status_changed",on_update_state)
	updater.connect("install_ready",install_update)
	if not OS.has_feature("headless"):
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	hud_update()

func movement_speed(running: bool) -> float:
	return RUN_SPEED if running else WALK_SPEED

func has_support(pos: Vector3) -> bool:
	var p := Vector3i(floori(pos.x),floori(pos.y-.08),floori(pos.z))
	return solid_at(p)!=AIR

func has_edge_support(pos: Vector3) -> bool:
	if has_support(pos): return true
	for n: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3(-1,0,-1),Vector3(-1,0,1),Vector3(1,0,-1),Vector3(1,0,1)]:
		if has_support(pos+n.normalized()*.17): return true
	return false

func edge_lean_for(pos: Vector3,preferred: Vector3) -> Vector3:
	var dir := Vector3(preferred.x,0,preferred.z).normalized()
	if dir.length_squared()>.001 and not has_support(pos+dir*.32):
		return dir*.32
	var best:=Vector3.ZERO
	var best_dot:=-2.0
	for n: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		if not has_support(pos+n*.32) and n.dot(dir)>best_dot:
			best=n
			best_dot=n.dot(dir)
	return best*.32

func safe_edge_velocity(pos: Vector3,velocity: Vector3,dt: float) -> Vector3:
	var horizontal := Vector3(velocity.x,0,velocity.z)
	if has_edge_support(pos+horizontal*dt): return velocity
	if has_edge_support(pos+Vector3(velocity.x*dt,0,0)):
		return Vector3(velocity.x,velocity.y,0)
	if has_edge_support(pos+Vector3(0,0,velocity.z*dt)):
		return Vector3(0,velocity.y,velocity.z)
	return Vector3(0,velocity.y,0)

func crossed_water(from: Vector3,to: Vector3) -> bool:
	if to.y>=from.y: return false
	var steps := clampi(ceili(from.distance_to(to)*4.0),1,128)
	for i in range(steps+1):
		var p := from.lerp(to,float(i)/float(steps))+Vector3(0,.035,0)
		if in_water(p): return true
	return false

func swim_vertical_target(rising: bool,fast_dive: bool) -> float:
	if rising: return 2.8
	return -4.0 if fast_dive else -2.0

func goblin_ground(cell: Vector3i) -> bool:
	return solid_at(cell)!=AIR and block_at(cell+Vector3i.UP)==AIR and block_at(cell+Vector3i.UP*2)==AIR

func goblin_spawn() -> Vector3:
	for radius in range(5,15):
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius: continue
				var y:=height_at(x,z)
				var cell:=Vector3i(x,y,z)
				if not goblin_ground(cell): continue
				for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
					if goblin_ground(cell+d):
						return Vector3(cell)+Vector3(.5,1.04,.5)
	return safe_spawn()+Vector3(2,0,0)

func setup_goblin() -> void:
	goblin=CharacterBody3D.new()
	goblin.name="GoblinTeste"
	goblin.collision_layer=2
	goblin.collision_mask=1
	var collider:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.29
	capsule.height=1.62
	collider.shape=capsule
	collider.position.y=.81
	goblin.add_child(collider)
	var model: Node3D=GOBLIN_MODEL.instantiate()
	goblin_model=model
	goblin.add_child(model)
	var palette:=StandardMaterial3D.new()
	goblin_palette=palette
	palette.vertex_color_use_as_albedo=true
	palette.albedo_color=Color.WHITE
	palette.roughness=.85
	palette.cull_mode=BaseMaterial3D.CULL_DISABLED
	for child in model.find_children("*","MeshInstance3D",true,false):
		var mesh_node:=child as MeshInstance3D
		mesh_node.material_override=palette
	goblin_head=model.find_child("Cabeca_girar",true,false) as Node3D
	for suffix in ["E","D"]:
		goblin_arms.append(model.find_child("Braco_"+suffix,true,false) as Node3D)
		goblin_legs.append(model.find_child("Perna_"+suffix,true,false) as Node3D)
		goblin_elbows.append(model.find_child("Cotovelo_"+suffix,true,false) as Node3D)
		goblin_knees.append(model.find_child("Joelho_"+suffix,true,false) as Node3D)
	if is_instance_valid(goblin_elbows[1]):
		var club:=MeshInstance3D.new()
		club.name="Porrete" # Model visual attached to the right forearm.
		var wood_mesh:=CylinderMesh.new()
		wood_mesh.top_radius=.10
		wood_mesh.bottom_radius=.034
		wood_mesh.height=.64
		wood_mesh.radial_segments=7
		wood_mesh.rings=1
		club.mesh=wood_mesh
		var wood_mat:=StandardMaterial3D.new()
		wood_mat.albedo_color=Color("#795332")
		wood_mat.roughness=1.0
		club.material_override=wood_mat
		club.position=Vector3(.03,-.25,.26)
		club.rotation.x=PI/2.0
		goblin_elbows[1].add_child(club)
		var rounded_tip:=MeshInstance3D.new()
		rounded_tip.name="PorretePonta"
		var tip_mesh:=SphereMesh.new()
		tip_mesh.radius=.109
		tip_mesh.height=.21
		tip_mesh.radial_segments=10
		tip_mesh.rings=4
		rounded_tip.mesh=tip_mesh
		rounded_tip.material_override=wood_mat
		rounded_tip.position.y=.30
		club.add_child(rounded_tip)
	add_child(goblin)
	goblin.position=goblin_spawn()
	goblin_target=goblin.position
	goblin_rethink=0

func goblin_reset() -> void:
	goblin.position=goblin_spawn()
	goblin_target=goblin.position
	goblin.velocity=Vector3.ZERO
	goblin_rethink=0.0
	goblin_health=100
	goblin_swimming=false
	goblin_entry_timer=0.0
	goblin_exit_target=Vector3.INF
	goblin_hurt_timer=0.0
	goblin_knockback=Vector3.ZERO
	if is_instance_valid(goblin_palette): goblin_palette.emission_enabled=false
	goblin_respawn_timer=0.0
	goblin_attack_timer=1.0
	goblin.collision_layer=2
	if is_instance_valid(goblin_model):
		goblin_model.rotation=Vector3.ZERO
		goblin_model.position=Vector3.ZERO
	goblin.visible=true

func drop_goblin_club(roll: float) -> bool:
	if roll>=.20: return false
	var p:=Vector3i(floori(goblin.position.x),floori(goblin.position.y),floori(goblin.position.z))
	var id:=next_apple_id
	drop_item(p,ITEM_CLUB)
	drop_club_durability[id]=randi_range(10,35)
	return true

func player_attack_goblin() -> bool:
	if selected_material()==ITEM_CLUB and not club_durability.is_empty():
		if not damage_goblin(30): return false
		club_durability[0]-=1
		if club_durability[0]<=0:
			club_durability.pop_front()
			hit_text="Porrete quebrou!"
		return true
	if selected_material()==ITEM_WOOD_SWORD and not sword_durability.is_empty():
		if not damage_goblin(25): return false
		sword_durability[0]-=1
		if sword_durability[0]<=0:
			sword_durability.pop_front()
			hit_text="Espada quebrou!"
		return true
	return damage_goblin(20)

func damage_goblin(amount: int) -> bool:
	if goblin_health<=0 or amount<=0: return false
	goblin_health=maxi(0,goblin_health-amount)
	goblin_hurt_timer=.22
	var away:=goblin.position-player.position
	away.y=0.0
	goblin_knockback=away.normalized()*2.8 if away.length_squared()>.001 else -goblin.basis.z*2.8
	if is_instance_valid(goblin_palette):
		goblin_palette.emission_enabled=true
		goblin_palette.emission=Color("#e2352f")
		goblin_palette.emission_energy_multiplier=.7
	hit_text="Goblin: %d/100" % goblin_health
	if goblin_health==0:
		goblin.visible=true
		goblin.collision_layer=0
		goblin.velocity=Vector3.ZERO
		goblin_respawn_timer=15.0
		drop_goblin_club(randf())
		hit_text="Goblin derrotado!"
	return true

func goblin_attack_player() -> void:
	var damage:=10
	if health>damage:
		var away:=player.position-goblin.position
		away.y=0.0
		player_knockback=away.normalized()*3.1 if away.length_squared()>.001 else goblin.basis.z*3.1
		player_knockback_timer=.22
	apply_damage(damage,"Ataque do goblin")

func goblin_clear_attack() -> bool:
	if goblin.position.distance_to(player.position)>1.8: return false
	var origin:=goblin.position+Vector3.UP*.9
	var end:=player.position+Vector3.UP*.9
	var q:=PhysicsRayQueryParameters3D.create(origin,end,1,[player.get_rid(),goblin.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func goblin_next_steps(base: Vector3i) -> Array[Vector3i]:
	var result: Array[Vector3i]=[]
	for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
		for height in [0,1,-1]:
			var q:=base+d+Vector3i.UP*int(height)
			if not chunks.has(sector_at(q)) or not goblin_ground(q): continue
			if height==1 and block_at(base+Vector3i.UP*3)!=AIR: continue
			result.append(q)
			break
	return result

func goblin_water_entry(base: Vector3i,target: Vector3) -> Vector3:
	var best:=Vector3.INF
	var best_score:=INF
	for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
		var cell:=base+d
		for dy in [0,-1,-2,-3,1]:
			var p:=cell+Vector3i.UP*int(dy)
			if block_at(p)!=WATER or solid_at(p+Vector3i.UP)!=AIR: continue
			var entry:=Vector3(p)+Vector3(.5,surface_height(p)*.5,.5)
			var score:=entry.distance_squared_to(target)
			if score<best_score:
				best=entry
				best_score=score
	return best

func goblin_player_wet() -> bool:
	var p:=Vector3i(floori(player.position.x),floori(player.position.y),floori(player.position.z))
	return swimming or in_water(player.position+Vector3.UP*.15) or in_water(camera.global_position) or block_at(p)==WATER

func goblin_choose_destination() -> void:
	var base:=Vector3i(floori(goblin.position.x),floori(goblin.position.y-.08),floori(goblin.position.z))
	if goblin_chasing:
		var water_pursuit:=goblin_player_wet()
		if water_pursuit:
			var entry:=goblin_water_entry(base,player.position)
			if entry.is_finite():
				goblin_target=entry
				goblin_entry_timer=3.0
				goblin_rethink=3.0
				return
		var target:=Vector3i(floori(player.position.x),floori(player.position.y-.08),floori(player.position.z))
		var queue: Array[Vector3i]=[base]
		var first: Dictionary={}
		first[base]=base
		var best:=base
		var best_dist:=Vector3(base-target).length_squared()
		var water_best:=base
		var water_score:=INF
		var cursor:=0
		while cursor<queue.size() and cursor<100:
			var current:=queue[cursor]
			cursor+=1
			var dist:=Vector3(current-target).length_squared()
			if dist<best_dist:
				best=current
				best_dist=dist
			if water_pursuit and current!=base:
				var water_entry:=goblin_water_entry(current,player.position)
				if water_entry.is_finite():
					var score:=water_entry.distance_squared_to(player.position)+Vector3(current-base).length_squared()*.35
					if score<water_score:
						water_score=score
						water_best=current
			if dist<=1.0 and not water_pursuit: break
			for q in goblin_next_steps(current):
				if first.has(q) or maxi(absi(q.x-base.x),absi(q.z-base.z))>6: continue
				first[q]=q if current==base else first[current]
				queue.append(q)
		if water_pursuit and water_best!=base: best=water_best
		if best!=base:
			var step: Vector3i=first[best]
			goblin_target=Vector3(step)+Vector3(.5,1.04,.5)
			goblin_rethink=1.0
			return
		# No reachable improvement: stay rather than pace between stairs.
		goblin_target=goblin.position
		goblin_rethink=.6
		return
	var nearby_steps:=goblin_next_steps(base)
	nearby_steps.shuffle()
	if not nearby_steps.is_empty():
		goblin_target=Vector3(nearby_steps[0])+Vector3(.5,1.04,.5)
		goblin_rethink=1.4
	else:
		goblin_target=goblin.position
		goblin_rethink=.6

func animate_goblin(dt: float,walking: bool) -> void:
	if not is_instance_valid(goblin_head): return
	if walking: goblin_clock+=dt*9.0
	for i in range(2):
		var stride:=sin(goblin_clock+float(i)*PI) if walking else 0.0
		if is_instance_valid(goblin_arms[i]): goblin_arms[i].rotation.x=lerpf(goblin_arms[i].rotation.x,-stride*.42,minf(1.,dt*15.))
		if is_instance_valid(goblin_legs[i]): goblin_legs[i].rotation.x=lerpf(goblin_legs[i].rotation.x,stride*.48,minf(1.,dt*15.))
		if is_instance_valid(goblin_elbows[i]): goblin_elbows[i].rotation.x=-.15-.13*maxf(0.,-stride)
		if is_instance_valid(goblin_knees[i]): goblin_knees[i].rotation.x=-.15*maxf(0.,stride)
	var to_player:=player.position-goblin.position
	var yaw:=clampf(wrapf(atan2(to_player.x,to_player.z)-goblin.rotation.y,-PI,PI),-.65,.65)
	goblin_head.rotation.y=lerp_angle(goblin_head.rotation.y,yaw,minf(1.,dt*4.))

func find_goblin_shore(origin: Vector3) -> Vector3:
	var cx:=floori(origin.x)
	var cz:=floori(origin.z)
	var best:=Vector3.INF
	var best_score:=INF
	# Search near the actual height of water, including player-built elevated pools.
	var highest:=mini(MAX_Y-1,floori(origin.y)+6)
	var lowest:=maxi(MIN_Y,floori(origin.y)-4)
	for z in range(cz-10,cz+11):
		for x in range(cx-10,cx+11):
			for y in range(highest,lowest-1,-1):
				var floor_cell:=Vector3i(x,y,z)
				if not goblin_ground(floor_cell) or not chunks.has(sector_at(floor_cell)): continue
				var water_neighbor:=false
				for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
					if block_at(floor_cell+d)==WATER or block_at(floor_cell+d+Vector3i.DOWN)==WATER or block_at(floor_cell+d+Vector3i.UP)==WATER:
						water_neighbor=true
						break
				if not water_neighbor: continue
				var target:=Vector3(floor_cell)+Vector3(.5,1.04,.5)
				var score:=Vector2(target.x-origin.x,target.z-origin.z).length_squared()+absf(target.y-origin.y)*.3
				if score<best_score:
					best_score=score
					best=target
	return best

func advance_goblin_swim(dt: float,chase_water: bool=false) -> bool:
	var wet:=in_water(goblin.position+Vector3.UP*.15) or in_water(goblin.position+Vector3.UP*.65)
	if not wet and not goblin_swimming: return false
	if wet and chase_water:
		goblin_swimming=true
		goblin_exit_refresh=0.0
		goblin_exit_target=Vector3.INF
		var pursuit:=player.position-goblin.position
		var flat:=Vector3(pursuit.x,0,pursuit.z)
		var direction:=flat.normalized() if flat.length()>.15 else Vector3.ZERO
		goblin.velocity.x=direction.x*1.05
		goblin.velocity.z=direction.z*1.05
		goblin.velocity.y=clampf(pursuit.y*2.0,-1.35,1.65)
		if direction.length_squared()>.01:
			goblin.rotation.y=lerp_angle(goblin.rotation.y,atan2(direction.x,direction.z),minf(1.,dt*7.))
		goblin.move_and_slide()
		animate_goblin(dt,true)
		return true
	if not goblin_swimming:
		goblin_swimming=true
		goblin_exit_refresh=0.0
	goblin_exit_refresh-=dt
	if goblin_exit_refresh<=0.0:
		if wet:
			var valid_target:=goblin_exit_target.is_finite()
			if valid_target:
				var floor_cell:=Vector3i(floori(goblin_exit_target.x),floori(goblin_exit_target.y-.08),floori(goblin_exit_target.z))
				valid_target=goblin_ground(floor_cell)
			if not valid_target: goblin_exit_target=find_goblin_shore(goblin.position)
		goblin_exit_refresh=1.0
	if not goblin_exit_target.is_finite():
		if wet:
			goblin.velocity=Vector3(0,1.6,0)
			goblin.move_and_slide()
			animate_goblin(dt,true)
			return true
		goblin_swimming=false
		return false
	var toward:=goblin_exit_target-goblin.position
	var flat:=Vector3(toward.x,0,toward.z)
	if not wet and flat.length()<.27:
		goblin_swimming=false
		goblin_exit_target=Vector3.INF
		goblin_target=goblin.position
		goblin_rethink=0.0
		return false
	var dir:=flat.normalized() if flat.length()>.09 else Vector3.ZERO
	# Rise first in deep water, then move into the shore without pressing against its wall.
	var shore_speed:=.5 if wet and toward.y>.35 else 1.5
	goblin.velocity.x=dir.x*shore_speed
	goblin.velocity.z=dir.z*shore_speed
	if wet:
		goblin.velocity.y=clampf(toward.y*3.0,-.75,2.5)
	elif toward.y>.12 and flat.length()<.8:
		goblin.velocity.y=clampf(toward.y*3.0,0.0,2.5)
	else:
		goblin.velocity.y=-.05 if goblin.is_on_floor() else goblin.velocity.y-12.0*dt
	if dir.length_squared()>.01:
		goblin.rotation.y=lerp_angle(goblin.rotation.y,atan2(dir.x,dir.z),minf(1.,dt*8.0))
	goblin.move_and_slide()
	animate_goblin(dt,true)
	return true

func pose_goblin_defeat(fall: float) -> void:
	if not is_instance_valid(goblin_model): return
	# Neutral limbs before laying the model flat, rather than retaining a walking stride.
	for i in range(2):
		for joint in [goblin_arms[i],goblin_legs[i],goblin_elbows[i],goblin_knees[i]]:
			if is_instance_valid(joint): joint.rotation.x=lerpf(joint.rotation.x,0.0,fall)
	if is_instance_valid(goblin_head): goblin_head.rotation.y=lerpf(goblin_head.rotation.y,0.0,fall)
	goblin_model.rotation.x=-PI*.5*fall
	goblin_model.position=Vector3.ZERO
	# Rest the body bounding box on the foot plane. Do not let the held club lift the body.
	var min_y:=INF
	for child in goblin_model.find_children("*","MeshInstance3D",true,false):
		var part:=child as MeshInstance3D
		if String(part.name).begins_with("Porrete"): continue
		var box:=part.get_aabb()
		for corner in range(8):
			var local_corner:=goblin.to_local(part.to_global(box.get_endpoint(corner)))
			min_y=minf(min_y,local_corner.y)
	if is_finite(min_y): goblin_model.position.y=.02-min_y

func advance_goblin(dt: float) -> void:
	if not is_instance_valid(goblin): return
	goblin_player_hit_timer=maxf(0.0,goblin_player_hit_timer-dt)
	goblin_attack_timer=maxf(0.0,goblin_attack_timer-dt)
	goblin_attack_flash=maxf(0.0,goblin_attack_flash-dt)
	var was_hurt:=goblin_hurt_timer>0.0
	goblin_hurt_timer=maxf(0.0,goblin_hurt_timer-dt)
	if was_hurt and goblin_hurt_timer<=0.0 and is_instance_valid(goblin_palette): goblin_palette.emission_enabled=false
	if goblin_health<=0:
		goblin_respawn_timer-=dt
		var elapsed:=15.0-goblin_respawn_timer
		var fall:=smoothstep(0.0,.65,elapsed)
		if elapsed<=3.0 and is_instance_valid(goblin_model) and (fall<1.0 or absf(goblin_model.rotation.x+PI*.5)>.001): pose_goblin_defeat(fall)
		goblin.visible=elapsed<3.0 and goblin.position.distance_to(player.position)<36.0
		if goblin_respawn_timer<=0.0: goblin_reset()
		return
	var nearby:=goblin.position.distance_to(player.position)<36.0
	goblin.visible=nearby
	if not nearby: return
	if goblin_hurt_timer>0.0:
		goblin.velocity.x=goblin_knockback.x
		goblin.velocity.z=goblin_knockback.z
		goblin.velocity.y=-.05 if goblin.is_on_floor() else goblin.velocity.y-12.0*dt
		goblin.move_and_slide()
		animate_goblin(dt,false)
		goblin_target=goblin.position
		goblin_rethink=0.0
		return
	if goblin.position.y<MIN_Y-8:
		goblin_reset()
		return
	var distance:=goblin.position.distance_to(player.position)
	goblin_chasing=distance<20.0
	var player_wet:=goblin_player_wet()
	var npc_wet:=in_water(goblin.position+Vector3.UP*.15)
	if goblin_chasing and goblin_clear_attack() and (not npc_wet or player_wet):
		var facing:=player.position-goblin.position
		goblin.rotation.y=lerp_angle(goblin.rotation.y,atan2(facing.x,facing.z),minf(1.,dt*12.))
		goblin.velocity.x=0
		goblin.velocity.z=0
		goblin.velocity.y=clampf((player.position.y-goblin.position.y)*2.0,-1.0,1.2) if npc_wet else (-.05 if goblin.is_on_floor() else goblin.velocity.y-12.0*dt)
		goblin.move_and_slide()
		animate_goblin(dt,false)
		if goblin_attack_timer<=0.0:
			goblin_attack_timer=1.4
			goblin_attack_flash=.32
			goblin_attack_player()
		if goblin_attack_flash>0 and is_instance_valid(goblin_arms[1]):
			goblin_arms[1].rotation.x=-1.15*sin(PI*goblin_attack_flash/.32)
		return
	if advance_goblin_swim(dt,goblin_chasing and player_wet):
		goblin_entry_timer=0.0
		return
	goblin_entry_timer=maxf(0.0,goblin_entry_timer-dt)
	if not player_wet: goblin_entry_timer=0.0
	goblin_rethink-=dt
	var reached_step:=Vector2(goblin.position.x-goblin_target.x,goblin.position.z-goblin_target.z).length()<.12 and absf(goblin.position.y-goblin_target.y)<.25
	# Commit to a chosen jump until landing, instead of reconsidering the staircase in midair.
	if goblin_entry_timer<=0.0 and goblin.is_on_floor() and (goblin_rethink<=0.0 or reached_step):
		goblin_choose_destination()
	var delta:=goblin_target-goblin.position
	var target_height:=delta.y
	delta.y=0.0
	var moving:=delta.length()>.12
	var dir:=delta.normalized() if moving else Vector3.ZERO
	var speed:=.85 if goblin_entry_timer>0.0 else (1.75 if goblin_chasing else 1.2)
	goblin.velocity.x=dir.x*speed
	goblin.velocity.z=dir.z*speed
	if moving and target_height>.45 and goblin.is_on_floor():
		goblin.velocity.y=5.4
	else:
		goblin.velocity.y=-.05 if goblin.is_on_floor() else goblin.velocity.y-12.0*dt
	if moving: goblin.rotation.y=lerp_angle(goblin.rotation.y,atan2(dir.x,dir.z),minf(1.,dt*8.))
	goblin.move_and_slide()
	animate_goblin(dt,moving and goblin.get_real_velocity().length()>.15)

func daylight_factor(t: float) -> float:
	t=fposmod(t,DAY_SECONDS+NIGHT_SECONDS)
	if t<DAY_SECONDS-90.0: return 1.0
	if t<DAY_SECONDS: return lerpf(1.0,.05,smoothstep(DAY_SECONDS-90.0,DAY_SECONDS,t))
	if t<DAY_SECONDS+NIGHT_SECONDS-60.0: return .05
	return lerpf(.05,1.0,smoothstep(DAY_SECONDS+NIGHT_SECONDS-60.0,DAY_SECONDS+NIGHT_SECONDS,t))

func apply_daylight() -> void:
	if not is_instance_valid(day_environment) or not is_instance_valid(day_sun): return
	var light:=daylight_factor(day_clock)
	var sky:=Color("#14243d").lerp(Color("#9bbcc5"),light)
	day_environment.background_color=sky
	day_environment.fog_light_color=sky
	day_environment.ambient_light_color=Color("#7c98c8").lerp(Color("#d6e5d9"),light)
	day_environment.ambient_light_energy=lerpf(.18,.75,light)
	day_sun.light_energy=lerpf(.045,1.0,light)
	day_sun.light_color=Color("#a0b8ec").lerp(Color.WHITE,light)

func advance_daylight(dt: float) -> void:
	day_clock=fposmod(day_clock+dt,DAY_SECONDS+NIGHT_SECONDS)
	daylight_update_timer+=dt
	if daylight_update_timer>=.25:
		daylight_update_timer=0.0
		apply_daylight()

func day_label() -> String:
	var minutes:=0
	var label:="Dia"
	if day_clock<DAY_SECONDS:
		minutes=360+floori(day_clock/DAY_SECONDS*720.0)
	else:
		label="Noite"
		minutes=1080+floori((day_clock-DAY_SECONDS)/NIGHT_SECONDS*720.0)
	minutes=posmod(minutes,1440)
	return "%s %02d:%02d" % [label,floori(float(minutes)/60.0),minutes%60]

func _physics_process(dt: float) -> void:
	if not is_instance_valid(player) or menu_open or command_open or inventory_open:
		return
	advance_daylight(dt)
	var move := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): move.z-=1.0
	if Input.is_physical_key_pressed(KEY_S): move.z+=1.0
	if Input.is_physical_key_pressed(KEY_A): move.x-=1.0
	if Input.is_physical_key_pressed(KEY_D): move.x+=1.0
	var grounded := player.is_on_floor() or edge_anchor
	if grounded: airborne_support_placed=false
	var jumping := not grounded or Input.is_physical_key_pressed(KEY_SPACE)
	swimming=in_water(player.position+Vector3(.0,.15,.0))
	var cautious := not swimming and grounded and Input.is_physical_key_pressed(KEY_SHIFT) and not Input.is_physical_key_pressed(KEY_SPACE)
	var speed := 2.7 if swimming else (AIR_SPEED if jumping else (2.0 if cautious else movement_speed(Input.is_physical_key_pressed(KEY_CTRL))))
	var direction := player.basis*move.normalized()
	player.velocity.x=direction.x*speed
	player.velocity.z=direction.z*speed
	if player_knockback_timer>0.0:
		player_knockback_timer=maxf(0.,player_knockback_timer-dt)
		player.velocity.x=player_knockback.x
		player.velocity.z=player_knockback.z
	if cautious: player.velocity=safe_edge_velocity(player.position,player.velocity,dt)
	if swimming:
		var target_y:=swim_vertical_target(Input.is_physical_key_pressed(KEY_SPACE),Input.is_physical_key_pressed(KEY_SHIFT))
		player.velocity.y=move_toward(clampf(player.velocity.y,-5.5,4.5),target_y,dt*8.0)
	elif not grounded:
		player.velocity.y-=12.0*dt
	elif Input.is_physical_key_pressed(KEY_SPACE):
		player.velocity.y=5.4
	else:
		player.velocity.y=-.05
	var previous_pos := player.position
	var previous_y := previous_pos.y
	player.move_and_slide()
	if cautious:
		var anchor_y:=float(floori(previous_y-.08))+1.015
		if absf(anchor_y-previous_y)>.35: anchor_y=previous_y
		var anchored_pos := Vector3(player.position.x,anchor_y,player.position.z)
		if has_edge_support(anchored_pos):
			edge_anchor=true
			edge_safe_valid=true
			last_edge_safe=anchored_pos
			player.position=anchored_pos
			player.velocity.y=0.0
		else:
			if edge_safe_valid and has_edge_support(last_edge_safe):
				player.position=last_edge_safe
				edge_anchor=true
			else:
				player.position=previous_pos
				edge_anchor=has_edge_support(previous_pos)
			player.velocity=Vector3.ZERO
	else:
		edge_anchor=false
		edge_safe_valid=false
	var lean := Vector3.ZERO
	if cautious:
		var preferred := direction if direction.length_squared()>.001 else player.basis.z
		lean=player.basis.inverse()*edge_lean_for(player.position,preferred)
	var camera_target := Vector3(lean.x,1.35 if cautious else 1.52,lean.z)
	camera.position=camera.position.lerp(camera_target,minf(1.0,dt*14.0))
	if in_water(player.position+Vector3(0,.15,0)) or crossed_water(previous_pos,player.position):
		fall_tracking=false
	elif player.is_on_floor() or edge_anchor:
		if fall_tracking:
			var distance := fall_origin-player.position.y
			fall_tracking=false
			apply_damage(fall_damage(distance))
	else:
		if not fall_tracking:
			fall_tracking=true
			fall_origin=previous_y
	var head_under := in_water(camera.global_position)
	if is_instance_valid(water_overlay):
		water_overlay.color=Color(.05,.27,.45,.22) if head_under else Color(.05,.27,.45,0)
	var red_target := clampf((float(MIN_Y)-player.position.y)/14.0,0.0,1.0)*.7
	void_red=move_toward(void_red,red_target,dt*1.2)
	hit_flash=move_toward(hit_flash,0.0,dt*.8)
	if is_instance_valid(void_overlay): void_overlay.color=Color(.55,.04,.04,maxf(void_red,hit_flash))
	stream_step(dt)
	advance_decay(dt)
	advance_grass(dt)
	advance_water(dt)
	update_apples(dt)
	advance_plantings(dt)
	advance_goblin(dt)
	if player.position.y<=float(MIN_Y)-14.0:
		player.position=safe_spawn()
		ensure_near(player.position)
		player.velocity=Vector3.ZERO
		fall_tracking=false
		edge_anchor=false
		health=100
		update_health()
		hit_text="Você voltou do vazio."
	hud_timer+=dt
	if hud_timer>=.25:
		hud_timer=0.0
		update_target()
		hud_update()

func select_block_kind(kind: int) -> bool:
	if kind not in [GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,WORKBENCH] or stock(kind)<=0:
		hit_text="Você não tem esse bloco no inventário."
		return false
	var slot:=slot_items.find(kind)
	if slot>=0:
		selected=slot+1
		hud_update()
		return true
	return assign_slot(selected,kind)

func try_open_bench() -> bool:
	if Input.is_physical_key_pressed(KEY_SHIFT): return false
	var origin:=camera.global_position
	var q:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return false
	var point: Vector3=hit.position-hit.normal*.015
	if block_at(Vector3i(floori(point.x),floori(point.y),floori(point.z)))!=WORKBENCH: return false
	set_inventory(true,true)
	return true

func pick_aimed_block() -> void:
	var origin:=camera.global_position
	var q:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return
	var point: Vector3=hit.position-hit.normal*.015
	select_block_kind(block_at(Vector3i(floori(point.x),floori(point.y),floori(point.z))))

func scroll_slot(slot: int, direction: int) -> int:
	return posmod(slot-1+direction,6)+1

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(camera):
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		set_menu(not menu_open)
		get_viewport().set_input_as_handled()
		return
	if menu_open or command_open or inventory_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E:
		set_inventory(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_T:
		set_command(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Q:
		drop_selected()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1: selected=GRASS
			KEY_2: selected=DIRT
			KEY_3: selected=STONE
			KEY_4: selected=4
			KEY_5: selected=5
			KEY_6: selected=6
		hud_update()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_MIDDLE and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			pick_aimed_block()
			return
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			selected=scroll_slot(selected,-1)
			hud_update()
			return
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			selected=scroll_slot(selected,1)
			hud_update()
			return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x*.0025)
		look_pitch=clampf(look_pitch-event.relative.y*.0025,-1.52,1.52)
		camera.rotation.x=look_pitch
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index==MOUSE_BUTTON_RIGHT and try_open_bench(): return
		if event.button_index==MOUSE_BUTTON_RIGHT and selected_material()==ITEM_BUCKET:
			pick_water_in_view()
			return
		if event.button_index==MOUSE_BUTTON_RIGHT and selected_material()==ITEM_WATER_BUCKET:
			var tick:=Engine.get_physics_frames()
			if tick==last_place_tick: return
			if pour_water_in_view():
				last_place_tick=tick
				return
		if event.button_index==MOUSE_BUTTON_RIGHT and selected_material()==ITEM_APPLE:
			eat_apple()
			return
		var from := camera.global_position
		var to := from-camera.global_transform.basis.z*5.0
		var query := PhysicsRayQueryParameters3D.create(from,to,7 if event.button_index==MOUSE_BUTTON_LEFT else 1,[player.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			if event.button_index==MOUSE_BUTTON_LEFT and hit.collider==goblin:
				if from.distance_to(hit.position)<=3.0 and goblin_player_hit_timer<=0.0:
					if player_attack_goblin(): goblin_player_hit_timer=.45
				return
			if event.button_index==MOUSE_BUTTON_LEFT and hit.collider.has_meta("sapling_cell"):
				break_sapling(hit.collider.get_meta("sapling_cell"))
				return
			var placing: bool = event.button_index==MOUSE_BUTTON_RIGHT
			var point: Vector3 = hit.position+hit.normal*(.015 if placing else -.015)
			var p := Vector3i(floori(point.x),floori(point.y),floori(point.z))
			if placing:
				var tick:=Engine.get_physics_frames()
				if tick==last_place_tick: return
				var kind:=selected_material()
				if kind==ITEM_WATER_BUCKET:
					if place_water(p): last_place_tick=tick
				elif kind==ITEM_SAPLING:
					if plant_sapling(p): last_place_tick=tick
				else:
					if place_block(p,kind):
						last_place_tick=tick
						hit_text="Bloco colocado!"
					else: hit_text="Sem material ou espaço para colocar"
				return
			var result := dig_block(p)
			hit_text="Coletou "+item_name(result).to_lower() if result!=AIR else "Não escavável"

func hud_update() -> void:
	if not is_instance_valid(hud):
		return
	var pos := player.position
	var layer := floori(pos.y+0.001)
	var ground := height_at(floori(pos.x),floori(pos.z))+1
	var depth := maxi(0,ground-layer)
	hud.text="CLAREIRA • Protótipo de terreno voxel 0.1.57 | %s\n%d FPS | %d chamadas de desenho | %d setores\nÚltima malha: %.1f ms | etapa: %.1f ms | fila: %d\nPedra: %d | Terra: %d | Grama: %d\nWASD: mover | Ctrl: correr | Shift: borda/mergulho | Espaço: pular | Esq: escavar | Dir: colocar | E: inventário | Meio: selecionar | Q: soltar | T: comandos | ESC: menu\nX: %d | Y: %d | Z: %d | Profundidade: %d m\nAlvo: %s\n%s" % [day_label(),Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),chunks.size(),mesh_ms,stream_slice_ms,stream_queue.size()+(0 if stream_job.is_empty() else 1),stone_count,dirt_count,grass_count,floori(pos.x),layer,floori(pos.z),depth,target_text+(" | Nadando: Espaço sobe, Shift mergulha" if swimming else ""),hit_text]

	if selected_material()==ITEM_CLUB and not club_durability.is_empty(): hud.text+="\nPorrete: %d/%d" % [club_durability[0],CLUB_MAX_DURABILITY]
	if selected_material()==ITEM_WOOD_SWORD and not sword_durability.is_empty(): hud.text+="\nEspada: %d/30" % sword_durability[0]
	if is_instance_valid(hotbar):
		var slot_counts:=PackedInt32Array()
		for item: int in slot_items: slot_counts.append(stock(item))
		hotbar.call("refresh",selected,slot_counts,PackedInt32Array(slot_items))

# 0.1.57: validação no runner alternativo, sem mudar o jogo.
