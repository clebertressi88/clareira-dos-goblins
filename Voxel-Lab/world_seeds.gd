extends RefCounted
# Profile 5 is immutable once released. Numeric seed identifies a new world;
# old profiles retain original paths, descriptors and generation entirely.
const PROFILE:=5
const NEW_PROFILE:=10
const INFERNO_PROFILE:=11 # immutable legacy
const INFERNO_NEW_PROFILE:=12
const MAX_SEED:=2147483647
const SOLO_PREFIX:="voxel_world_seed_"
const LAN_PREFIX:="voxel_lan_seed_"
const SOLO_V2_PREFIX:="voxel_world_seed_v2_"
const LAN_V2_PREFIX:="voxel_lan_seed_v2_"
const SOLO_V3_PREFIX:="voxel_world_seed_v3_"
const LAN_V3_PREFIX:="voxel_lan_seed_v3_"
const SOLO_V4_PREFIX:="voxel_world_seed_v4_"
const LAN_V4_PREFIX:="voxel_lan_seed_v4_"
const SOLO_V5_PREFIX:="voxel_world_seed_v5_"
const LAN_V5_PREFIX:="voxel_lan_seed_v5_"
const SOLO_V6_PREFIX:="voxel_world_seed_v6_"
const LAN_V6_PREFIX:="voxel_lan_seed_v6_"
const SOLO_INFERNO_PREFIX:="voxel_inferno_seed_"
const LAN_INFERNO_PREFIX:="voxel_lan_inferno_seed_"
const SOLO_INFERNO_NEW_PREFIX:="voxel_inferno_v2_seed_"
const LAN_INFERNO_NEW_PREFIX:="voxel_lan_inferno_v2_seed_"

static func is_inferno(profile:int)->bool:return profile in [INFERNO_PROFILE,INFERNO_NEW_PROFILE]

static func valid(seed:Variant)->bool:
	return (seed is int or seed is float) and is_finite(float(seed)) and float(seed)>=1.0 and float(seed)<=float(MAX_SEED) and floorf(float(seed))==float(seed)

static func parse(raw:String)->int:
	var s:=raw.strip_edges()
	if s.is_empty() or s.length()>10 or not s.is_valid_int(): return 0
	var result:=int(s)
	return result if valid(result) else 0

static func prefix_for(lan:bool,profile:int)->String:
	if profile==INFERNO_NEW_PROFILE:return LAN_INFERNO_NEW_PREFIX if lan else SOLO_INFERNO_NEW_PREFIX
	if profile==INFERNO_PROFILE:return LAN_INFERNO_PREFIX if lan else SOLO_INFERNO_PREFIX
	if profile==10:return LAN_V6_PREFIX if lan else SOLO_V6_PREFIX
	if profile==9:return LAN_V5_PREFIX if lan else SOLO_V5_PREFIX
	if profile==8:return LAN_V4_PREFIX if lan else SOLO_V4_PREFIX
	if profile==7:return LAN_V3_PREFIX if lan else SOLO_V3_PREFIX
	if profile==6:return LAN_V2_PREFIX if lan else SOLO_V2_PREFIX
	return LAN_PREFIX if lan else SOLO_PREFIX
static func path_for(seed:int,lan:bool,profile:int=5)->String:
	if not valid(seed) or profile not in [5,6,7,8,9,10,INFERNO_PROFILE,INFERNO_NEW_PROFILE]:return ""
	return "user://"+prefix_for(lan,profile)+str(seed)+".json"

static func exists(path:String)->bool:
	if path.is_empty():return false
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak") or FileAccess.file_exists(path+".tmp"): return true
	for name:String in DirAccess.get_files_at(ProjectSettings.globalize_path(path).get_base_dir()):
		if name.begins_with(path.get_file()+".tmp-"):return true
	return false

static func existing(lan:bool,profile:int=5)->Array[int]:
	var prefix:=prefix_for(lan,profile)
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
		var aa:=modified(path_for(a,lan,profile))
		var bb:=modified(path_for(b,lan,profile))
		return aa>bb if aa!=bb else a<b)
	return seeds

static func modified(path:String)->int:
	var result:=0
	for suffix:String in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):result=maxi(result,FileAccess.get_modified_time(path+suffix))
	return result

static func random_unused(lan:bool,profile:int=5)->int:
	var rng:=RandomNumberGenerator.new()
	rng.randomize()
	for attempt in range(64):
		var seed:=rng.randi_range(1,MAX_SEED)
		if not exists(path_for(seed,lan,profile)):return seed
	return 0

# Explicit immutable profile routing; old seeds retain their original paths.
static func world_tag(profile:int)->String:
	if profile==INFERNO_NEW_PROFILE:return "inferno-v2"
	if profile==INFERNO_PROFILE:return "inferno-v1"
	if profile==10:return "unified-v6"
	if profile==9:return "unified-v5"
	return "unified-v4" if profile==8 else ("unified-v3" if profile==7 else ("unified-v2" if profile==6 else "unified-v1"))

static func solo_arg(profile:int)->String:
	if profile==INFERNO_NEW_PROFILE:return "--world-inferno-v2"
	if profile==INFERNO_PROFILE:return "--world-inferno"
	if profile==10:return "--world-seed-v6"
	if profile==9:return "--world-seed-v5"
	return "--world-seed-v4" if profile==8 else ("--world-seed-v3" if profile==7 else ("--world-seed-v2" if profile==6 else "--world-seed"))

static func host_arg(profile:int)->String:
	if profile==INFERNO_NEW_PROFILE:return "--lan-host-inferno-v2"
	if profile==INFERNO_PROFILE:return "--lan-host-inferno"
	if profile==10:return "--lan-host-seed-v6"
	if profile==9:return "--lan-host-seed-v5"
	return "--lan-host-seed-v4" if profile==8 else ("--lan-host-seed-v3" if profile==7 else ("--lan-host-seed-v2" if profile==6 else "--lan-host-seed"))

static func host_action(profile:int)->String:
	if profile==INFERNO_NEW_PROFILE:return "host-inferno-v2"
	if profile==INFERNO_PROFILE:return "host-inferno"
	if profile==10:return "host-seed-v6"
	if profile==9:return "host-seed-v5"
	return "host-seed-v4" if profile==8 else ("host-seed-v3" if profile==7 else ("host-seed-v2" if profile==6 else "host-seed-legacy"))

static func existing_profile(seed:int,lan:bool)->int:
	for p:int in [10,9,8,7,6,5]:
		if exists(path_for(seed,lan,p)):return p
	return NEW_PROFILE
