extends RefCounted
const RABBIT_SAVE=preload("res://rabbit_save.gd")
const TUFTS=preload("res://grass_tufts.gd")
const SEEDS=preload("res://world_seeds.gd")
const TREE_LOOT=preload("res://tree_loot.gd")
const FURNACE_QUEUE=preload("res://furnace_queue.gd")
const LAN_STORE=preload("res://lan_store.gd")
# Solo save storage. No LAN paths or profile selection are changed here.
const MAX_FILE_BYTES := 134217728

static func numeric(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func whole(value: Variant,lo: int,hi: int) -> bool:
	return numeric(value) and float(value)>=float(lo) and float(value)<=float(hi) and floorf(float(value))==float(value)

static func valid_xyz(row: Array,start: int=0) -> bool:
	return row.size()>=start+3 and whole(row[start],-100000,99999) and whole(row[start+1],-100000,100000) and whole(row[start+2],-100000,99999)

static func valid_data(data: Variant,biomes: bool,terrain_generation: int=1,seed:int=0) -> bool:
	if not data is Dictionary: return false
	if not TREE_LOOT.valid_rows(data.get("sapling_sites",[])): return false
	if not TUFTS.valid_rows(data.get("removed_grass_tufts",[])):return false
	if not RABBIT_SAVE.valid_rows(data.get("rabbit_families",[])):return false
	if not whole(data.get("rabbit_hide_count",0),0,1000000) or not whole(data.get("wolf_hide_count",0),0,1000000): return false
	# An implicit old save is always generation 1. Do not let a v2 map be
	# opened under any legacy profile; the pilot is a separate save path.
	if terrain_generation not in [1,2,5,6,7,8,9,10,11,12] or not whole(data.get("terrain_generation",1),1,12) or int(data.get("terrain_generation",1))!=terrain_generation: return false
	if terrain_generation in [5,6,7,8,9,10,11,12]:
		if not biomes or not SEEDS.valid(seed) or not SEEDS.valid(data.get("terrain_seed")) or int(data["terrain_seed"])!=seed or data.get("world_profile")!=SEEDS.world_tag(terrain_generation):return false
	elif biomes and terrain_generation!=1: return false
	elif biomes:
		if data.get("world_profile","")!="biomes-v1": return false
	elif data.has("world_profile") and data["world_profile"]!="classic-v1": return false
	# The original soloplayer format already had these two essential fields.
	var edits: Variant=data.get("edits")
	var counts: Variant=data.get("counts")
	if not edits is Array or not counts is Array or counts.size()<3: return false
	for v in counts:
		if not whole(v,0,2147483647): return false
	for row in edits:
		if not row is Array or row.size()!=4 or not valid_xyz(row) or not whole(row[3],0,255): return false
	for key in ["apples","slots","hotbar_amounts","backpack_slots","plantings","planted","water_sources","removed_water_sources","suppressed_trees","structure_orientation","chest_contents","chest_slot_layouts","furnace_states","crops","club_durability","sword_durability","command_history","player_pose","bed_spawn","signs"]:
		if data.has(key) and not data[key] is Array: return false
	for key in ["tool_durability","structure_counts","worn_armor","farm_stock"]:
		if data.has(key) and not data[key] is Dictionary: return false
	for key in data.get("structure_counts",{}):
		if int(key) in LAN_STORE.SPECIES.EXTRA_ITEMS and not whole(data["structure_counts"][key],0,LAN_STORE.MAX_STOCK):return false
	# One worn item per body slot. Old iron-only saves remain valid.
	var worn:Dictionary=data.get("worn_armor",{})
	var occupied:Dictionary={}
	for key in worn:
		var kind:=int(key)
		if kind not in [50,51,52,53,68,69,70,71]:return false
		var slot:=kind-68 if kind>=68 else kind-50
		if occupied.has(slot):return false
		var limits:Dictionary={50:80,51:120,52:100,53:70,68:40,69:60,70:50,71:35}
		if not whole(worn[key],1,int(limits[kind])):return false
		occupied[slot]=true
	for key in ["health","hunger","oxygen","day_clock","seed_count","carrot_count","coal_ore_count","iron_ore_count","iron_ingot_count","charcoal_count","arrow_count","mission_index","selected","drown_timer","starving_timer"]:
		if data.has(key) and not numeric(data[key]): return false
	for key in ["plantings","planted","structure_orientation","crops","chest_contents","furnace_states"]:
		for row in data.get(key,[]):
			var expected:=3 if key=="planted" else 4
			if not row is Array or (row.size()!=expected and not (key=="crops" and row.size()==5) and not (key=="planted" and row.size() in [4,5]) and not (key=="plantings" and row.size()==5)) or not valid_xyz(row): return false
			if key in ["planted","plantings"] and row.size()==5 and not whole(row[4],1,2):return false
			if key=="planted" and row.size()>=4 and not TREE_LOOT.valid_dense_canopy(Vector2i(int(row[0]),int(row[2])),int(row[1]),row[3],int(row[4]) if row.size()==5 else 0):return false
			if key=="crops" and row.size()==5 and (not whole(row[4],1,62) or int(row[4]) not in [44,58,60]): return false
			if key=="chest_contents" and not row[3] is Dictionary: return false
			if key=="furnace_states" and not row[3] is Dictionary: return false
			if key not in ["planted","chest_contents","furnace_states"] and not numeric(row[3]): return false
	if terrain_generation in [9,10,11,12] and not LAN_STORE.valid_water_rows(data.get("water_sources",[]),data.get("removed_water_sources",[]),terrain_generation,seed):return false
	if data.get("crops",[]).size()>256: return false
	for key in data.get("farm_stock",{}):
		if str(key) not in ["58","59","60","61","62","73","74"] or not whole(data["farm_stock"][key],0,2147483647): return false
	var signs:Variant=data.get("signs",[])
	if not signs is Array or signs.size()>512: return false
	for row in signs:
		if not row is Array or row.size()!=4 or not valid_xyz(row) or not row[3] is String or row[3].length()>40: return false
	for key in ["water_sources","removed_water_sources"]:
		for row in data.get(key,[]):
			if not row is Array or row.size()!=3 or not valid_xyz(row): return false
	if terrain_generation in [6,7,8] and not LAN_STORE.valid_water_rows(data.get("water_sources",[]),data.get("removed_water_sources",[]),terrain_generation,seed):return false
	for row in data.get("suppressed_trees",[]):
		if not row is Array or row.size()!=2 or not numeric(row[0]) or not numeric(row[1]): return false
	for row in data.get("apples",[]):
		if not row is Array or row.size()<4 or not whole(row[0],1,2147483647): return false
		for i in range(1,mini(row.size(),7)):
			if not numeric(row[i]): return false
		if row.size()>=8:
			if not row[7] is Array: return false
			for batch in row[7]:
				if not batch is Array or batch.size()!=2 or not whole(batch[0],1,2147483647) or not numeric(batch[1]): return false
		if row.size()>=9 and not numeric(row[8]): return false
		if row.size()>=10 and not numeric(row[9]): return false
	if data.has("hotbar_amounts"):
		if data["hotbar_amounts"].size()!=6 or data.get("slots",[]).size()!=6:return false
		for i in range(6):
			if not whole(data["hotbar_amounts"][i],0,64) or not whole(data["slots"][i],0,255):return false
			if (int(data["slots"][i])==0)!=(int(data["hotbar_amounts"][i])==0):return false
	if data.has("backpack_slots") and not preload("res://bag_slots.gd").valid_shape(data["backpack_slots"]):return false
	for key in ["club_durability","sword_durability","slots","player_pose","bed_spawn"]:
		for value in data.get(key,[]):
			if not numeric(value): return false
	for key in data.get("tool_durability",{}):
		var uses: Variant=data["tool_durability"][key]
		if not uses is Array: return false
		for value in uses:
			if not numeric(value): return false
	for row in data.get("chest_contents",[]):
		for key in row[3]:
			var entry: Variant=row[3][key]
			if not entry is Array or entry.size()!=2 or not numeric(entry[0]) or not entry[1] is Array: return false
			for value in entry[1]:
				if not numeric(value): return false
	# New variant parts must be an exact oriented pair. Old 37/38 saves
	# remain compatible, but a malformed new head cannot mint another bed.
	var bed_edits:Dictionary={}
	var bed_turns:Dictionary={}
	var doors:Dictionary={}
	var door_turns:Dictionary={}
	var roofs:Dictionary={}
	var roof_turns:Dictionary={}
	var edit_occurrences:Dictionary={}
	var edited_kinds:Dictionary={}
	for row:Array in edits:
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		edit_occurrences[cell]=int(edit_occurrences.get(cell,0))+1
		edited_kinds[cell]=int(row[3])
		if int(row[3])==LAN_STORE.ROOF:roofs[cell]=true
		if int(row[3]) in LAN_STORE.WINDOW_DOOR_PARTS+LAN_STORE.SPECIES.EXTRA_DOOR_PARTS:
			if doors.has(cell):return false
			doors[cell]=int(row[3])
		if int(row[3]) in [LAN_STORE.BED_LEATHER,LAN_STORE.BED_LEATHER_HEAD]:
			if bed_edits.has(cell):return false
			bed_edits[cell]=int(row[3])
	for cell:Vector3i in edited_kinds:
		if edited_kinds[cell]==LAN_STORE.RABBIT_RUG and (int(edit_occurrences[cell])!=1 or (edited_kinds.has(cell+Vector3i.DOWN) and int(edited_kinds[cell+Vector3i.DOWN]) not in LAN_STORE.RUG_SUPPORT)):return false
	# Existing floor signs (0..3 or old saves without a turn) remain untouched.
	# New wall signs have explicit orientation and cannot reference a removed backing.
	var sign_turns:Dictionary={}
	for row:Array in data.get("structure_orientation",[]):
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if int(edited_kinds.get(cell,0))!=57:continue
		if not whole(row[3],0,8) or not LAN_STORE.sign_orientation_valid(int(row[3])) or sign_turns.has(cell):return false
		sign_turns[cell]=int(row[3])
		if LAN_STORE.wall_sign_mount(int(row[3])):
			var support:=cell-LAN_STORE.torch_normal(int(row[3]))
			if edited_kinds.has(support) and int(edited_kinds[support]) not in LAN_STORE.WALL_SIGN_SUPPORT:return false
	if not roofs.is_empty():
		for row:Array in data.get("structure_orientation",[]):
			var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if roofs.has(cell):
				if roof_turns.has(cell) or not whole(row[3],0,7) or int(edit_occurrences[cell])!=1:return false
				roof_turns[cell]=true
	if not doors.is_empty():
		for row:Array in data.get("structure_orientation",[]):
			var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if doors.has(cell):
				if door_turns.has(cell) or not whole(row[3],0,3):return false
				door_turns[cell]=int(row[3])
		for cell:Vector3i in doors:
			if int(edit_occurrences[cell])!=1 or not door_turns.has(cell):return false
			var kind:=int(doors[cell])
			var foot:=kind in LAN_STORE.DOOR_BASES
			var other:=cell+(Vector3i.UP if foot else Vector3i.DOWN)
			if int(doors.get(other,0))!=(LAN_STORE.door_top(kind) if foot else LAN_STORE.door_base_kind(kind)) or int(door_turns.get(other,-1))!=int(door_turns[cell]):return false
	if not bed_edits.is_empty():
		for row:Array in data.get("structure_orientation",[]):
			var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if bed_edits.has(cell):
				if bed_turns.has(cell) or not whole(row[3],0,3):return false
				bed_turns[cell]=int(row[3])
		for cell:Vector3i in bed_edits:
			if not bed_turns.has(cell) or int(edit_occurrences[cell])!=1:return false
			var foot:=int(bed_edits[cell])==LAN_STORE.BED_LEATHER
			var other:=cell+LAN_STORE.bed_direction(int(bed_turns[cell]))*(1 if foot else -1)
			if int(bed_edits.get(other,0))!=(LAN_STORE.BED_LEATHER_HEAD if foot else LAN_STORE.BED_LEATHER) or int(bed_turns.get(other,-1))!=int(bed_turns[cell]):return false
	# Layout metadata can be absent in old saves. Validate envelope; the
	# actual aggregate match is checked on restore, falling back without loss.
	for row in data.get("chest_slot_layouts",[]):
		if not row is Array or row.size()!=4 or not valid_xyz(row) or not row[3] is Array or row[3].size()>4096:return false
	for row in data.get("furnace_states",[]):
		if FURNACE_QUEUE.from_save(row[3]).is_empty(): return false
	return true

static func read_valid(path: String,biomes: bool,terrain_generation: int=1,seed:int=0) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>MAX_FILE_BYTES: return {}
	var parser:=JSON.new()
	if parser.parse(file.get_as_text())!=OK: return {}
	var data: Variant=parser.data
	if not valid_data(data,biomes,terrain_generation,seed): return {}
	return data

static func staged_paths(path: String) -> Array[String]:
	var result: Array[String]=[]
	var base:=ProjectSettings.globalize_path(path).get_base_dir()
	var prefix:=path.get_file()+".tmp-"
	for name in DirAccess.get_files_at(base):
		if name.begins_with(prefix): result.append(path.get_base_dir().path_join(name))
	# Newest staged snapshot first, but only considered if primary and backup are invalid.
	result.sort_custom(func(a: String,b: String): return FileAccess.get_modified_time(a)>FileAccess.get_modified_time(b))
	return result

static func recover(path: String,biomes: bool,terrain_generation: int=1,seed:int=0) -> Dictionary:
	var candidates: Array[String]=[path,path+".bak",path+".tmp"]
	candidates.append_array(staged_paths(path))
	var exists:=false
	for candidate: String in candidates:
		if not FileAccess.file_exists(candidate): continue
		exists=true
		var data:=read_valid(candidate,biomes,terrain_generation,seed)
		if not data.is_empty(): return {"ok":true,"exists":true,"data":data,"source":candidate}
	return {"ok":not exists,"exists":exists}

static func write_atomic(path: String,data: Dictionary,biomes: bool,terrain_generation: int=1,seed:int=0) -> bool:
	if not valid_data(data,biomes,terrain_generation,seed): return false
	var existing:=recover(path,biomes,terrain_generation,seed)
	# Never replace an existing unreadable world when no recoverable copy exists.
	if not bool(existing.get("ok",false)): return false
	var staged:=path+".tmp-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	var file:=FileAccess.open(staged,FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if not ok or read_valid(staged,biomes,terrain_generation,seed).is_empty(): return false
	var final_path:=ProjectSettings.globalize_path(path)
	var backup:=ProjectSettings.globalize_path(path+".bak")
	if FileAccess.file_exists(path):
		if not read_valid(path,biomes,terrain_generation,seed).is_empty():
			if FileAccess.file_exists(path+".bak") and DirAccess.remove_absolute(backup)!=OK: return false
			if DirAccess.rename_absolute(final_path,backup)!=OK: return false
		else:
			# Preserve the damaged primary for future recovery; never overwrite a valid backup.
			var corrupt:=final_path+".corrupt-"+str(Time.get_unix_time_from_system()).replace(".","-")+"-"+str(Time.get_ticks_usec())
			if DirAccess.rename_absolute(final_path,corrupt)!=OK: return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(staged),final_path)!=OK:
		if not FileAccess.file_exists(path) and FileAccess.file_exists(path+".bak"):
			DirAccess.copy_absolute(backup,final_path)
		return false
	# The new primary is complete and validated, so abandoned staging files can be removed.
	for candidate in staged_paths(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(candidate))
	return true

