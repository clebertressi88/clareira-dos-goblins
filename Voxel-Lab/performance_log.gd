extends RefCounted
const IDENTITY=preload("res://performance_identity.gd")
# Opt-in local CSV. Fixed schema: no player identity, address, chat, seed,
# coordinates, inventory contents, command strings, or other user payload.
const LOG_PATH:="user://performance.csv"
const MAX_BYTES:=524288 # active + previous: at most ~1 MiB of diagnostics.
const SAMPLE_USEC:=1000000
const SPIKE_USEC:=50000
const MAX_TIMINGS:=2048
const MAX_SPIKES:=24
const HISTORY_ROWS:=4
const COUNTS:=["fps","draw_calls","rendered_objects","primitives","chunks","queue","drops","visible_drops","mobs","players","water_cells","crops","chest_lids","furnaces","focused"]
const ID_COLUMNS:=["installation_id","device_model","cpu_model","cpu_threads","gpu_adapter","ram_mib","os_name","os_version","rendering_method","game_version","timestamp_utc"]
const WORK:=["lan","lan_mobs","lan_save","solo_save","lan_drops","mesh","mesh_commit","stream_slice","stream","water","drops","mobs","goblin","hud","inventory","storage"]
var enabled:=false
var history:Array[PackedStringArray]=[]
var path:=LOG_PATH
var file:FileAccess
var start_usec:=0
var window_start:=0
var last_frame:=0
var last_mode:="solo"
var last_ui:="closed"
var last_moving:=false
var frames:Array[int]=[]
var physics:Array[int]=[]
var frame_count:=0
var physics_count:=0
var frame_max:=0
var physics_max:=0
var spikes:=0
var spike_events:PackedStringArray=[]
var work:Dictionary={}
var last_metrics:Dictionary={}
var flush_count:=0
var installation_id:=""
var hardware_info:Dictionary={}
var identity_path:=IDENTITY.ID_PATH

func ensure_identity()->String:
	if installation_id.is_empty():installation_id=IDENTITY.get_or_create(identity_path)
	return installation_id

func identity_display()->String:
	return "ID "+installation_id.left(8) if not installation_id.is_empty() else "ID indisponível"

func location_text()->String:
	return "ID de diagnóstico: "+(installation_id if not installation_id.is_empty() else "indisponível")+"\nCSV: "+ProjectSettings.globalize_path(path)+"\nCSV anterior: "+ProjectSettings.globalize_path(previous_path())

func start(output:String=LOG_PATH,now_usec:int=-1)->bool:
	stop()
	if not output.begins_with("user://") or output.contains("..") or not output.ends_with(".csv"):return false
	path=output
	if ensure_identity().is_empty():return false
	hardware_info=IDENTITY.hardware()
	if not _rotate():return false
	var now:=Time.get_ticks_usec() if now_usec<0 else now_usec
	start_usec=now
	window_start=now
	flush_count=0
	last_frame=0
	history.clear()
	last_metrics.clear()
	_reset_window()
	enabled=true
	return true

func stop()->void:
	enabled=false
	hardware_info.clear()
	if file!=null:file.flush()
	file=null
	_reset_window()
	last_frame=0

func _header()->PackedStringArray:
	var fields:=PackedStringArray(["elapsed_ms","interval_ms","mode","ui","moving","frames","frame_p50_ms","frame_p95_ms","frame_max_ms","spikes_ge_50ms","spike_events_offset_ms_duration_ms_before_mode_ui_moving_after_mode_ui_moving","physics_ticks","physics_p50_ms","physics_p95_ms","physics_max_ms","engine_process_ms","engine_physics_ms"])
	fields.append_array(PackedStringArray(COUNTS))
	for name:String in WORK:
		fields.append_array(PackedStringArray([name+"_calls",name+"_total_ms",name+"_max_ms"]))
	fields.append_array(PackedStringArray(ID_COLUMNS))
	return fields

func previous_path()->String:
	return path.trim_suffix(".csv")+".previous.csv"

func _rotate()->bool:
	if file!=null:file.flush()
	file=null
	var active:=ProjectSettings.globalize_path(path)
	var previous:=ProjectSettings.globalize_path(previous_path())
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(previous_path()) and DirAccess.remove_absolute(previous)!=OK:return false
		if DirAccess.rename_absolute(active,previous)!=OK:return false
	file=FileAccess.open(path,FileAccess.WRITE)
	if file==null:return false
	file.store_csv_line(_header())
	return file.get_error()==OK

func _reset_window()->void:
	frames.clear()
	physics.clear()
	frame_count=0
	physics_count=0
	frame_max=0
	physics_max=0
	spikes=0
	spike_events.clear()
	work.clear()

func safe_mode(value:String)->String:
	return value if value in ["solo","host","guest","connecting"] else "solo"

func safe_ui(value:String)->String:
	return value if value in ["closed","menu","inventory","recipe","chest","furnace","command","sleep"] else "closed"

func record_frame(now_usec:int,mode:String,ui:String,moving:bool)->void:
	if not enabled:return
	if last_frame>0 and now_usec>=last_frame:
		var span:=now_usec-last_frame
		frame_count+=1
		frame_max=maxi(frame_max,span)
		if frames.size()<MAX_TIMINGS:frames.append(span)
		if span>=SPIKE_USEC:
			spikes+=1
			# Keep exact slow-frame duration up to a bounded list. The count
			# and maximum include every frame, even when more than 24 spike.
			if spike_events.size()<MAX_SPIKES:
				spike_events.append("%d:%s:%s:%s:%d:%s:%s:%d" % [maxi(0,roundi(float(last_frame-window_start)/1000.0)),ms(span),last_mode,last_ui,int(last_moving),safe_mode(mode),safe_ui(ui),int(moving)])
	last_frame=now_usec
	last_mode=safe_mode(mode)
	last_ui=safe_ui(ui)
	last_moving=moving

func record_physics(elapsed_usec:int)->void:
	if not enabled:return
	physics_count+=1
	physics_max=maxi(physics_max,elapsed_usec)
	if physics.size()<MAX_TIMINGS:physics.append(maxi(0,elapsed_usec))

func record_work(name:String,elapsed_usec:int)->void:
	if not enabled or name not in WORK:return
	var count:Vector3i=work.get(name,Vector3i.ZERO)
	count.x+=1
	count.y+=maxi(0,elapsed_usec)
	count.z=maxi(count.z,elapsed_usec)
	work[name]=count

func due(now_usec:int)->bool:
	return enabled and now_usec-window_start>=SAMPLE_USEC

static func ms(usec:int)->String:
	return String.num(float(usec)/1000.0,3)

static func percentiles(samples:Array[int])->PackedStringArray:
	if samples.is_empty():return PackedStringArray(["0","0"])
	samples.sort()
	var n:=samples.size()
	return PackedStringArray([ms(samples[maxi(0,ceili(n*.50)-1)]),ms(samples[maxi(0,ceili(n*.95)-1)])])

func emit_sample(now_usec:int,metrics:Dictionary,force:bool=false)->bool:
	if file==null or not enabled or now_usec<=window_start or (not force and not due(now_usec)):return false
	if force and frame_count==0 and physics_count==0 and work.is_empty():return false
	if not metrics.is_empty():
		# Cache only numeric allowed fields for a final partial interval.
		last_metrics.clear()
		for key:String in COUNTS+["engine_process_ms","engine_physics_ms"]:
			last_metrics[key]=float(metrics.get(key,0.0))
	else:metrics=last_metrics
	var row:=PackedStringArray([str(roundi(float(now_usec-start_usec)/1000.0)),str(roundi(float(now_usec-window_start)/1000.0)),last_mode,last_ui,str(int(last_moving)),str(frame_count)])
	row.append_array(percentiles(frames))
	row.append_array(PackedStringArray([ms(frame_max),str(spikes),";".join(spike_events),str(physics_count)]))
	row.append_array(percentiles(physics))
	row.append_array(PackedStringArray([ms(physics_max),String.num(float(metrics.get("engine_process_ms",0.0)),3),String.num(float(metrics.get("engine_physics_ms",0.0)),3)]))
	for name:String in COUNTS:row.append(str(maxi(0,int(metrics.get(name,0)))))
	for name:String in WORK:
		var value:Vector3i=work.get(name,Vector3i.ZERO)
		row.append_array(PackedStringArray([str(value.x),ms(value.y),ms(value.z)]))
	# Hardware labels are sampled once per opt-in session; timestamp per row.
	row.append(installation_id)
	for key:String in ID_COLUMNS.slice(1,-1):row.append(str(hardware_info.get(key,"indisponível")))
	row.append(Time.get_datetime_string_from_system(true)+"Z")
	# Reserve space conservatively before writing, rather than grow without limit.
	if file.get_position()+8192>MAX_BYTES and not _rotate():
		stop();return false
	file.store_csv_line(row)
	if file.get_error()!=OK:
		stop();return false
	flush_count+=1
	# Keep disk flushes bounded even during repeated severe spikes.
	if flush_count>=5:
		file.flush()
		flush_count=0
	history.append(row)
	if history.size()>HISTORY_ROWS:history.pop_front()
	window_start=now_usec
	_reset_window()
	return true
