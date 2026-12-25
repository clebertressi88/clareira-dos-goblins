extends RefCounted
# Profile 5 is immutable once released. Numeric seed identifies a new world;
# old profiles retain original paths, descriptors and generation entirely.
const PROFILE:=5
const MAX_SEED:=2147483647
const SOLO_PREFIX:="voxel_world_seed_"
const LAN_PREFIX:="voxel_lan_seed_"

static func valid(seed:Variant)->bool:
	return (seed is int or seed is float) and is_finite(float(seed)) and float(seed)>=1.0 and float(seed)<=float(MAX_SEED) and floorf(float(seed))==float(seed)

static func parse(raw:String)->int:
	var s:=raw.strip_edges()
	if s.is_empty() or s.length()>10 or not s.is_valid_int(): return 0
	var result:=int(s)
	return result if valid(result) else 0

static func path_for(seed:int,lan:bool)->String:
	if not valid(seed):return ""
	return "user://"+(LAN_PREFIX if lan else SOLO_PREFIX)+str(seed)+".json"

static func exists(path:String)->bool:
	if path.is_empty():return false
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak") or FileAccess.file_exists(path+".tmp"): return true
	for name:String in DirAccess.get_files_at(ProjectSettings.globalize_path(path).get_base_dir()):
		if name.begins_with(path.get_file()+".tmp-"):return true
	return false

static func existing(lan:bool)->Array[int]:
	var prefix:=LAN_PREFIX if lan else SOLO_PREFIX
	var seeds:Array[int]=[]
	for name:String in DirAccess.get_files_at("user://"):
		if not name.begins_with(prefix): continue
		var suffix:=name.substr(prefix.length())
		var stop:=suffix.find(".json")
		if stop<0: continue
		var tail:=suffix.substr(stop)
		if tail not in [".json",".json.bak",".json.tmp"] and not tail.begins_with(".json.tmp-"):continue
		var seed:=parse(suffix.substr(0,stop))
		if seed>0 and seed not in seeds: seeds.append(seed)
	seeds.sort_custom(func(a:int,b:int):
		var aa:=modified(path_for(a,lan))
		var bb:=modified(path_for(b,lan))
		return aa>bb if aa!=bb else a<b)
	return seeds

static func modified(path:String)->int:
	var result:=0
	for suffix:String in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):result=maxi(result,FileAccess.get_modified_time(path+suffix))
	return result

static func random_unused(lan:bool)->int:
	var rng:=RandomNumberGenerator.new()
	rng.randomize()
	for attempt in range(64):
		var seed:=rng.randi_range(1,MAX_SEED)
		if not exists(path_for(seed,lan)):return seed
	return 0
