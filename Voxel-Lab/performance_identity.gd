extends RefCounted
# A random local installation identifier, not a hardware fingerprint.
# Updates preserve user://. No account name, address, hostname, serial,
# MAC address, or OS.get_unique_id()/LAN identity is used.
const ID_PATH:="user://diagnostic_installation.id"
const SIZE:=32
static func valid_id(value:String)->bool:
	if value.length()!=SIZE:return false
	for c:String in value:
		if c not in "0123456789abcdef":return false
	return true

static func read_id(id_path:String=ID_PATH)->String:
	if not id_path.begins_with("user://") or id_path.contains("..") or not id_path.ends_with(".id"):return ""
	if not FileAccess.file_exists(id_path):return ""
	var f:=FileAccess.open(id_path,FileAccess.READ)
	if f==null or f.get_length()>SIZE+2:return ""
	var value:=f.get_as_text().strip_edges()
	return value if valid_id(value) else ""

static func get_or_create(id_path:String=ID_PATH)->String:
	if not id_path.begins_with("user://") or id_path.contains("..") or not id_path.ends_with(".id"):return ""
	if FileAccess.file_exists(id_path):
		# Do not silently overwrite a damaged identity or split prior logs.
		return read_id(id_path)
	# Directory creation is atomic across processes on the same user profile.
	# Wait briefly if a second launch is already initializing this ID.
	var lock:=ProjectSettings.globalize_path(id_path+".lock")
	var acquired:=DirAccess.make_dir_absolute(lock)==OK
	if not acquired:
		for attempt in range(20):
			var existing:=read_id(id_path)
			if not existing.is_empty():return existing
			OS.delay_msec(5)
		# A crashed initializer can leave an empty lock directory. Recover only
		# an old lock and re-acquire atomically, never overwrite a valid ID.
		var modified:=FileAccess.get_modified_time(lock)
		if modified>0 and Time.get_unix_time_from_system()-float(modified)>60.0:
			DirAccess.remove_absolute(lock)
			acquired=DirAccess.make_dir_absolute(lock)==OK
		if not acquired:return read_id(id_path)
	var value:=read_id(id_path)
	if value.is_empty() and not FileAccess.file_exists(id_path):
		value=_write_identity(id_path)
	DirAccess.remove_absolute(lock)
	return value

static func _write_identity(id_path:String)->String:
	var value:=Crypto.new().generate_random_bytes(16).hex_encode()
	if not valid_id(value):return ""
	var temp:=id_path+".tmp"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if f==null:return ""
	f.store_string(value+"\n")
	f.flush()
	var error:=f.get_error()
	f.close()
	if error!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return ""
	var moved:=DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(id_path))
	if moved!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return ""
	return read_id(id_path)

# Only bounded platform-provided hardware labels. Strip control characters
# and protect spreadsheet readers from formula prefixes. No arbitrary metadata.
static func safe_label(value:String,fallback:String="indisponível")->String:
	var result:=""
	for i in range(mini(value.length(),120)):
		var point:=value.unicode_at(i)
		if point>=32 and point!=127 and point not in [0x2028,0x2029,0xFEFF] and not (point>=0x202A and point<=0x202E) and not (point>=0x2066 and point<=0x2069):
			result+=value[i]
	result=result.strip_edges()
	if result.is_empty():return fallback
	if result[0] in ["=","+","-","@"]:result="'"+result
	return result

static func hardware()->Dictionary:
	var os_name:=OS.get_name()
	var fallback:="Aparelho (modelo indisponível)" if os_name in ["Android","iOS"] else "PC (modelo não fornecido pelo jogo)"
	var model:=safe_label(OS.get_model_name(),fallback)
	if model.to_lower() in ["generic device","unknown","not available"]:model=fallback
	var gpu:="indisponível (sem renderização gráfica)"
	if DisplayServer.get_name()!="headless":
		gpu=safe_label(RenderingServer.get_video_adapter_name())
	var memory:=OS.get_memory_info()
	var ram:int=int(memory.get("physical",0))
	return {
		"device_model":model,
		"cpu_model":safe_label(OS.get_processor_name()),
		"cpu_threads":maxi(0,OS.get_processor_count()),
		"gpu_adapter":gpu,
		"ram_mib":floori(float(ram)/1048576.0) if ram>0 else 0,
		"os_name":safe_label(os_name),
		"os_version":safe_label(OS.get_version()),
		"rendering_method":safe_label(RenderingServer.get_current_rendering_method()),
		"game_version":safe_label(str(ProjectSettings.get_setting("application/config/version","indisponível")))
	}
