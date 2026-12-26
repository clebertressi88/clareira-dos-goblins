extends SceneTree
const ID=preload("res://performance_identity.gd")
const PERF=preload("res://performance_log.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:errors+=1;printerr("PERF ID FAIL: "+msg)
	else:print("PERF ID OK: "+msg)
func row_for(path:String)->Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return {}
	var header:=f.get_csv_line()
	var values:=f.get_csv_line()
	var d:Dictionary={}
	if header.size()!=values.size():return {}
	for i in range(header.size()):d[header[i]]=values[i]
	return d
func sample(p:RefCounted,t:int)->void:
	p.record_frame(t+100000,"host","closed",true)
	p.record_frame(t+200000,"guest","closed",false)
	p.record_work("mesh",9000)
	p.emit_sample(t+1000000,{"fps":10,"players":3,"private":"SECRET_PRIVATE_VALUE"})
func run()->void:
	if "--identity-probe" in OS.get_cmdline_user_args():
		var value:=ID.get_or_create()
		print("DEVICE PROBE ",value)
		quit(0 if ID.valid_id(value) else 1)
		return
	var suffix:=Crypto.new().generate_random_bytes(8).hex_encode()
	var a_path:="user://profile_A_"+suffix+".id"
	var b_path:="user://profile_B_"+suffix+".id"
	var csv:="user://device_test_"+suffix+".csv"
	var p:=PERF.new();p.identity_path=a_path
	check(p.hardware_info.is_empty() and not p.enabled and not FileAccess.file_exists(csv) and not FileAccess.file_exists(a_path),"logger idle: no capture and no hardware collection")
	var a:String=p.ensure_identity()
	check(ID.valid_id(a) and a==ID.read_id(a_path) and p.hardware_info.is_empty(),"random local identity without opt-in hardware collection")
	var again:=PERF.new();again.identity_path=a_path
	check(again.ensure_identity()==a,"new logger same profile retains same ID")
	var other:=PERF.new();other.identity_path=b_path
	check(ID.valid_id(other.ensure_identity()) and other.installation_id!=a,"different installation profile has different ID")
	check(p.start(csv,1000000),"opt-in logger starts")
	sample(p,1000000);p.file.flush()
	var row:=row_for(csv)
	check(row.get("installation_id","")==a and row.get("mode","")=="guest" and row.get("players","")=="3" and row.get("fps","")=="10","identity and original context coexist in CSV")
	check(row.get("device_model","")!="" and row.get("cpu_model","")!="" and row.get("gpu_adapter","")!="" and int(row.get("ram_mib",-1))>=0 and row.get("os_name","")!="" and row.get("os_version","")!="" and row.get("game_version","")==ProjectSettings.get_setting("application/config/version"),"bounded hardware metadata and actual game version")
	check(str(row.get("timestamp_utc","")).ends_with("Z") and str(row.get("timestamp_utc","")).length()>=20,"UTC timestamp")
	check(not FileAccess.get_file_as_string(csv).contains("SECRET_PRIVATE_VALUE") and ID.safe_label("=1+1").begins_with("'") and not ID.safe_label("line\nnext").contains("\n"),"nonallowlisted data omitted and labels safe for CSV/spreadsheet")
	var previous:=p.previous_path()
	p.file.store_string("x".repeat(PERF.MAX_BYTES-2048-p.file.get_position()))
	sample(p,2000000);p.file.flush()
	check(FileAccess.file_exists(previous) and row_for(previous).get("installation_id","")==a and row_for(csv).get("installation_id","")==a,"rotation preserves ID in both CSVs")
	p.stop()
	var bytes:=FileAccess.get_file_as_string(csv)
	sample(p,3000000)
	check(bytes==FileAccess.get_file_as_string(csv) and p.hardware_info.is_empty(),"after opt-out: no new log writes or cached hardware")
	check(p.location_text().contains(a) and p.location_text().contains("device_test_"+suffix+".csv"),"copy location includes full ID and CSV paths")
	var broken:="user://broken_"+suffix+".id"
	var file:=FileAccess.open(broken,FileAccess.WRITE)
	file.store_string("not-an-id");file.close()
	var bad:=PERF.new();bad.identity_path=broken
	check(not bad.start("user://refused_"+suffix+".csv") and FileAccess.get_file_as_string(broken)=="not-an-id" and not FileAccess.file_exists("user://refused_"+suffix+".csv"),"corrupt identity is not silently overwritten or logged")
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	check(not g.performance_logger.enabled and g.performance_button.text.contains(g.performance_logger.installation_id.left(8)),"actual menu shows ID while diagnostic is off")
	g._open_performance_folder()
	check(g.hit_text.contains(g.performance_logger.installation_id) and not g.performance_logger.enabled,"actual local export control copies full identity and path without activation")
	g.queue_free();await process_frame
	print("PERF ID ERRORS ",errors)
	quit(0 if errors==0 else 1)
