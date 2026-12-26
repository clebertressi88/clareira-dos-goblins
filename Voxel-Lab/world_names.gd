extends RefCounted
# Local-only display metadata: never rename/modify a world's game save, seed,
# network world ID, discovery record or the guest's identity file.
const SEEDS=preload("res://world_seeds.gd")
const MAX_LENGTH:=40
const MAX_FILE_BYTES:=1024
const SUFFIX:=".name.json"
const LEGACY:=["voxel_lab_save.json","voxel_lab_biomas_save.json","voxel_lab_cavernas_v2_save.json","voxel_lan_host_v1.json","voxel_lan_host_cavernas_v2.json","voxel_lan_host_biomas_v1.json","voxel_lan_host_biomas_vilas_v1.json"]

static func valid_path(save_path:String)->bool:
	if not save_path.begins_with("user://") or save_path.get_base_dir()!="user://":return false
	var file:=save_path.get_file()
	if file in LEGACY:return true
	for lan:bool in [false,true]:
		for profile:int in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE]:
			var prefix:=SEEDS.prefix_for(lan,profile)
			if not file.begins_with(prefix) or not file.ends_with(".json"):continue
			var seed:=SEEDS.parse(file.trim_prefix(prefix).trim_suffix(".json"))
			if seed>0 and save_path==SEEDS.path_for(seed,lan,profile):return true
	return false

static func clean(raw:String)->String:
	var result:=""
	for c in raw:
		var code:=c.unicode_at(0)
		# Control characters, bidi overrides and invisible formatting must not
		# masquerade as the suffix identifying a different save. Preserve accents,
		# letters and visible Unicode, including non-Latin names.
		if code<32 or (code>=127 and code<=159) or (code>=0x200B and code<=0x200F) or (code>=0x202A and code<=0x202E) or (code>=0x2060 and code<=0x206F) or code in [0x061C,0xFEFF]:c=" "
		if code==0x00A0 or (code>=0x2000 and code<=0x200A) or code in [0x2028,0x2029,0x202F,0x205F,0x3000]:c=" "
		if c==" " and (result.is_empty() or result.ends_with(" ")):continue
		result+=c
		if result.length()>=MAX_LENGTH:break
	return result.strip_edges()

static func metadata_path(save_path:String)->String:
	return save_path+SUFFIX if valid_path(save_path) else ""

static func read_record(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>MAX_FILE_BYTES:return {}
	var parser:=JSON.new()
	if parser.parse(f.get_as_text())!=OK:return {}
	var data:Variant=parser.data
	if not data is Dictionary or data.get("format",0)!=1 or not data.get("name") is String:return {}
	var value:String=data["name"]
	if clean(value)!=value:return {}
	return {"name":value}

static func read_name(save_path:String)->String:
	var path:=metadata_path(save_path)
	if path.is_empty():return ""
	for suffix:String in ["",".bak"]:
		var data:=read_record(path+suffix)
		if not data.is_empty():return data["name"]
	return ""

static func write_name(save_path:String,raw:String)->bool:
	var path:=metadata_path(save_path)
	if path.is_empty():return false
	var value:=clean(raw)
	if value.is_empty() and not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"):return true
	var data:=read_record(path)
	if not data.is_empty() and data["name"]==value:return true
	var stage:=path+".tmp-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	var f:=FileAccess.open(stage,FileAccess.WRITE)
	if f==null:return false
	f.store_string(JSON.stringify({"format":1,"name":value}));f.flush()
	var ok:=f.get_error()==OK;f.close()
	if not ok or read_record(stage).get("name",null)!=value:return false
	var dest:=ProjectSettings.globalize_path(path);var backup:=ProjectSettings.globalize_path(path+".bak")
	if FileAccess.file_exists(path):
		if not data.is_empty():
			if FileAccess.file_exists(path+".bak") and DirAccess.remove_absolute(backup)!=OK:return false
			if DirAccess.rename_absolute(dest,backup)!=OK:return false
		else:
			# Do not overwrite a recoverable backup with a damaged primary.
			if DirAccess.rename_absolute(dest,dest+".corrupt-"+str(Time.get_ticks_usec()))!=OK:return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(stage),dest)!=OK:
		if not FileAccess.file_exists(path) and FileAccess.file_exists(path+".bak"):DirAccess.copy_absolute(backup,dest)
		return false
	return true
