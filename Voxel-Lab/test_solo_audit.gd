extends SceneTree
const SCENE=preload("res://lab.tscn")
const STORE=preload("res://solo_store.gd")
const CLASSIC="user://voxel_lab_save.json"
const BIOMES="user://voxel_lab_biomas_save.json"

func _initialize() -> void:
	call_deferred("_run")
func fail(msg: String) -> void:
	printerr("SOLO AUDIT FAIL: "+msg)
	quit(1)
func raw_write(path: String,text: String) -> void:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _run() -> void:
	# The caller MUST use new isolated XDG_DATA_HOME; do not run against player saves.
	if FileAccess.file_exists(CLASSIC) or FileAccess.file_exists(BIOMES):
		fail("test requires empty isolated profile")
		return
	raw_write(CLASSIC,JSON.stringify({"edits":[[4,20,4,3]],"counts":[2,3,4]}))
	var game: Node3D=SCENE.instantiate()
	game.call("load_lab",true)
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	if int(game.get("stone_count"))!=4 or int(game.call("block_at",Vector3i(4,20,4)))!=3:
		fail("actual legacy reload")
		return
	var player: CharacterBody3D=game.get("player")
	var edits: Dictionary=game.get("changes")
	var bed:=Vector3i(8,20,8)
	for dx in range(-2,3):
		for dz in range(-2,3):
			edits[bed+Vector3i(dx,-1,dz)]=3
			edits[bed+Vector3i(dx,0,dz)]=0
			edits[bed+Vector3i(dx,1,dz)]=0
	game.call("change_stock",37,1)
	if not game.call("place_block",bed,37) or not game.call("set_bed_spawn",bed):
		fail("bed setup")
		return
	var chest:=Vector3i(12,20,8)
	game.call("change_stock",30,1)
	game.call("grant_tool",19,7)
	game.call("grant_tool",19,12)
	game.call("change_stock",56,8)
	if not game.call("place_block",chest,30) or int(game.call("chest_transfer",chest,19,true,2))!=2 or int(game.call("chest_transfer",chest,56,true,3))!=3:
		fail("chest deposit actual entry")
		return
	var furnace:=Vector3i(13,20,8)
	game.call("change_stock",31,1)
	game.set("iron_ore_count",2)
	game.set("coal_ore_count",1)
	if not game.call("place_block",furnace,31) or not game.call("furnace_start",furnace,41,40):
		fail("furnace start")
		return
	game.call("advance_furnaces",2.0)
	var crop:=Vector3i(4,20,8)
	edits[crop+Vector3i.DOWN]=75
	game.set("seed_count",2)
	if not game.call("plant_seed",crop):
		fail("crop planting")
		return
	var wheat_cell:=crop+Vector3i.RIGHT
	var potato_cell:=crop+Vector3i.LEFT
	edits[wheat_cell+Vector3i.DOWN]=75
	edits[potato_cell+Vector3i.DOWN]=75
	game.call("change_stock",58,2)
	game.call("change_stock",60,2)
	game.call("change_stock",62,1)
	if not game.call("plant_seed",wheat_cell,58) or not game.call("plant_seed",potato_cell,60):
		fail("new crop save setup")
		return
	game.call("advance_crops",7.0)
	var growth: float=game.get("crop_growth")[crop]
	game.call("grant_tool",18,17)
	if not game.call("assign_slot",4,18):
		fail("assign tool")
		return
	var dropped_id: int=game.get("next_apple_id")
	if not game.call("drop_selected") or int(game.call("stock",18))!=0:
		fail("drop depleted stock")
		return
	var first_stack: int=game.get("next_apple_id")
	game.call("drop_item",Vector3i(20,20,20),3)
	var second_stack: int=game.get("next_apple_id")
	game.call("drop_item",Vector3i(20,20,20),3)
	game.get("drop_lifetime")[first_stack]=4.0
	game.get("drop_lifetime")[second_stack]=9.0
	game.call("merge_drops",first_stack,second_stack)
	game.call("grant_tool",50,43)
	if not game.call("toggle_armor",50):
		fail("equip armor")
		return
	game.set("health",78)
	game.set("hunger",33.5)
	game.set("oxygen",12.5)
	game.set("drown_timer",.4)
	game.set("starving_timer",4.2)
	game.set("day_clock",777.0)
	game.set("stone_count",91)
	game.call("remember_command","/tp 5 6 7")
	if not game.call("save_lab"):
		fail("full classic save "+str(game.get("solo_save_notice")))
		return
	var payload:=STORE.read_valid(CLASSIC,false)
	if payload.is_empty() or int(payload.get("selected",0))!=4:
		fail("atomic serialized full data")
		return
	game.queue_free()
	await process_frame
	# Fresh instance before _ready, explicitly invoking the same loader with isolated headless override.
	game=SCENE.instantiate()
	game.call("load_lab",true)
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	player=game.get("player")
	if int(game.get("stone_count"))!=91 or int(game.get("health"))!=78 or absf(float(game.get("hunger"))-33.5)>.01 or absf(float(game.get("oxygen"))-12.5)>.01 or absf(float(game.get("drown_timer"))-.4)>.01 or absf(float(game.get("starving_timer"))-4.2)>.01:
		fail("survival real reload")
		return
	if game.get("bed_respawn")!=bed or not game.call("bed_safe_position",bed).is_finite() or int(game.get("selected"))!=4 or int(game.call("selected_material"))!=0:
		fail("checkpoint and hotbar reload")
		return
	if int(game.get("worn_armor").get(50,0))!=43 or not game.call("toggle_armor",50) or int(game.call("tool_remaining",50))!=43:
		fail("worn armor durability reload")
		return
	if int(game.call("chest_transfer",chest,19,false,2))!=2 or game.get("tool_durability").get(19)!=[7,12] or int(game.call("chest_transfer",chest,56,false,3))!=3 or int(game.call("stock",56))!=8:
		fail("chest real withdrawal and durability")
		return
	if absf(float(game.get("furnace_states")[furnace]["remaining"])-3.0)>.01 or game.call("furnace_take",furnace):
		fail("pending furnace real reload")
		return
	game.call("advance_furnaces",3.0)
	if not game.call("furnace_take",furnace) or int(game.call("stock",43))!=1 or int(game.call("stock",41))!=1 or int(game.call("stock",40))!=0:
		fail("furnace completion after real reload")
		return
	if absf(float(game.get("crop_growth").get(crop,0.0))-growth)>.01:
		fail("crop growth reload")
		return
	if game.get("crop_kinds").get(wheat_cell)!=58 or game.get("crop_kinds").get(potato_cell)!=60 or int(game.call("stock",58))!=1 or int(game.call("stock",60))!=1 or int(game.call("stock",62))!=1 or absf(float(game.get("crop_growth").get(wheat_cell,0.0))-growth)>.01:
		fail("new crop species, growth and stock reload")
		return
	game.call("advance_crops",41.0)
	if not game.call("harvest_crop",crop) or int(game.get("carrot_count"))!=1 or int(game.get("seed_count"))!=3:
		fail("crop harvest after reload")
		return
	if not game.call("harvest_crop",wheat_cell) or not game.call("harvest_crop",potato_cell) or int(game.call("stock",59))!=1 or int(game.call("stock",61))!=1:
		fail("new crops mature after reload")
		return
	if int(game.get("drop_club_durability").get(dropped_id,0))!=17 or absf(float(game.get("drop_pickup_delay").get(dropped_id,0.0))-2.0)>.01:
		fail("drop delay and durability")
		return
	player.position=game.get("apple_drops")[dropped_id]
	game.call("update_apples",.05)
	if int(game.call("stock",18))!=0:
		fail("drop delay respected after reload")
		return
	game.get("drop_pickup_delay")[dropped_id]=0.0
	player.position=game.get("apple_drops")[dropped_id]
	game.call("update_apples",.01)
	if int(game.call("tool_remaining",18))!=17:
		fail("tool recollection after reload")
		return
	if int(game.call("drop_amount",first_stack))!=2 or not game.call("age_drop",first_stack,4.2) or int(game.call("drop_amount",first_stack))!=1:
		fail("merged item lifetimes after reload")
		return
	game.call("apply_damage",100,"Teste")
	if int(game.get("health"))!=100 or float(game.get("hunger"))!=100.0 or float(game.get("oxygen"))!=100.0 or player.position.distance_to(Vector3(bed))>3.0:
		fail("death at saved bed")
		return
	# Second save rotates known-good prior primary; corrupt the new primary only in isolated test profile.
	game.set("stone_count",123)
	if not game.call("save_lab") or int(STORE.read_valid(CLASSIC+".bak",false)["counts"][2])!=91:
		fail("known-good backup rotation")
		return
	raw_write(CLASSIC,"{truncated")
	game.queue_free()
	await process_frame
	game=SCENE.instantiate()
	game.call("load_lab",true)
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	if int(game.get("stone_count"))!=91 or not String(game.get("solo_save_notice")).contains("recuperado"):
		fail("actual corrupt-primary recovery")
		return
	game.set("stone_count",124)
	if not game.call("save_lab") or int(STORE.read_valid(CLASSIC,false)["counts"][2])!=124 or int(STORE.read_valid(CLASSIC+".bak",false)["counts"][2])!=91:
		fail("save after recovery retains good backup")
		return
	var corrupt_preserved:=false
	for filename in DirAccess.get_files_at("user://"):
		if filename.begins_with(CLASSIC.get_file()+".corrupt-"):
			if FileAccess.get_file_as_string("user://"+filename)=="{truncated": corrupt_preserved=true
	if not corrupt_preserved:
		fail("corrupt primary preserved as evidence")
		return
	var classic_bytes:=FileAccess.get_file_as_string(CLASSIC)
	# Separate biome profile and blocked writes on invalid content without a valid candidate.
	game.set("world_biomes",true)
	game.set("mission_index",2)
	if not game.call("save_lab") or not STORE.valid_data(STORE.read_valid(BIOMES,true),true) or int(STORE.read_valid(BIOMES,true).get("mission_index",-1))!=2:
		fail("biome profile save")
		return
	if FileAccess.get_file_as_string(CLASSIC)!=classic_bytes:
		fail("biome overwrote classic")
		return
	raw_write(BIOMES,"{bad biome")
	game.queue_free()
	await process_frame
	game=SCENE.instantiate()
	game.set("world_biomes",true)
	game.call("load_lab",true)
	if bool(game.get("solo_save_compatible")) or game.call("save_lab") or FileAccess.get_file_as_string(BIOMES)!="{bad biome":
		fail("invalid world blocked actual writes")
		return
	game.free()
	print("SOLO AUDIT OK: legacy and actual reload, bed survival, tools/gear, chest, furnace, crops, dropped items, atomic backup, corrupt recovery, isolated profiles, refused invalid writes")
	quit(0)

