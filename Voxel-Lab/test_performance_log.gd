extends SceneTree
const PERF=preload("res://performance_log.gd")
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1;printerr("PERF LOG FAIL: "+label)
	return ok
func wait_until(condition:Callable,seconds:=12.0)->bool:
	for i in range(ceili(seconds*20)):
		if condition.call():return true
		await create_timer(.05).timeout
	return condition.call()
func make_world()->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	return g
func make_peer(host:bool,prefix:String,suffix:String="")->Node:
	var g:=make_world()
	g.name="PerfHost" if host else "PerfGuest"+suffix
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var lan:=LAN.new()
	lan.name="LAN"
	g.add_child(lan)
	g.lan=lan
	if not lan.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest"+suffix+".json","PrivateTestNickname"):return null
	return lan
func latest_rows(path:String)->Array:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return []
	var header:=f.get_csv_line()
	var rows:Array=[]
	while not f.eof_reached():
		var line:=f.get_csv_line()
		if line.size()!=header.size():continue
		var d:Dictionary={}
		for i in range(header.size()):d[header[i]]=line[i]
		rows.append(d)
	return rows
func run()->void:
	Engine.max_fps=60
	var p:=PERF.new()
	var path:="user://performance_unit_"+STORE.token()+".csv"
	p.record_frame(1000000,"host","chest",true)
	check(not p.enabled and not FileAccess.file_exists(path),"off by default, no file or work")
	check(p.start(path,1000000),"start local CSV")
	p.record_frame(1000000,"host","chest",true)
	p.record_frame(1010000,"host","chest",true)
	p.record_frame(1030000,"host","closed",false)
	p.record_frame(1100000,"host","closed",false)
	p.record_frame(1200000,"guest","recipe",false)
	p.record_physics(2000);p.record_physics(5000);p.record_physics(33000)
	p.record_work("mesh",78000);p.record_work("mesh_commit",46000)
	p.record_work("storage",12000);p.record_work("lan_save",28000)
	check(not p.due(1999999) and p.due(2000000),"sample throttled to one second")
	check(p.emit_sample(2000000,{"fps":30,"chunks":49,"players":3,"draw_calls":871,"engine_process_ms":27.0}),"write aggregate sample")
	var row:PackedStringArray=p.history.back()
	check(row.size()==p._header().size(),"fixed schema length")
	p.file.flush()
	var disk:=latest_rows(path)
	check(disk.size()==1 and int(disk[0]["spikes_ge_50ms"])==2 and float(disk[0]["frame_p50_ms"])==20.0 and float(disk[0]["frame_p95_ms"])==100.0 and float(disk[0]["frame_max_ms"])==100.0,"exact p50/p95/max and ≥50ms frame spikes")
	check(float(disk[0]["spike_events_offset_ms_duration_ms_before_mode_ui_moving_after_mode_ui_moving"].split(";")[0].split(":")[1])==70.0 and disk[0]["spike_events_offset_ms_duration_ms_before_mode_ui_moving_after_mode_ui_moving"].contains("closed"),"spike per-frame interval and context retained")
	check(float(disk[0]["physics_p95_ms"])==33.0 and float(disk[0]["mesh_max_ms"])==78.0 and float(disk[0]["mesh_commit_max_ms"])==46.0 and int(disk[0]["draw_calls"])==871,"phase timing and engine counts")
	# Malicious/unexpected strings are excluded, not logged raw.
	p.record_frame(2100000,"NAME 127.0.0.1","PRIVATE CHAT",true)
	p.emit_sample(3000000,{"player_name":"SecretName","ip":"127.0.0.1","chat":"private text","chunks":49})
	for i in range(4,10):p.emit_sample(i*1000000,{"chunks":49})
	check(p.history.size()==PERF.HISTORY_ROWS,"bounded recent context ring")
	p.file.store_string("x".repeat(PERF.MAX_BYTES-2048-p.file.get_position()))
	check(p.emit_sample(10000000,{}),"rotate before bounded limit")
	p.stop()
	check(FileAccess.file_exists(path) and FileAccess.file_exists(p.previous_path()),"active and previous only")
	var active:=FileAccess.open(path,FileAccess.READ)
	var prior:=FileAccess.open(p.previous_path(),FileAccess.READ)
	check(active.get_length()<=PERF.MAX_BYTES and prior.get_length()<=PERF.MAX_BYTES,"both files bounded")
	check(not prior.get_as_text().contains("SecretName") and not FileAccess.get_file_as_string(path).contains("PRIVATE CHAT"),"privacy allowlist")
	# Close readers before restarting: on Windows open handles block rotation.
	active.close();prior.close()
	# Microbenchmark enabled timestamp/metrics work, no file IO in tight loop.
	check(p.start(path,10000000),"benchmark start")
	var t:=Time.get_ticks_usec()
	for i in range(50000):
		p.record_frame(10000000+i*16667,"host","chest",true)
		p.record_physics(2500)
		p.record_work("hud",300)
	var elapsed:=Time.get_ticks_usec()-t
	p.stop()
	print("PERF LOG HOTPATH us/frame=",float(elapsed)/50000.0," (synthetic, logger only)")
	# Actual player scene and actual menu toggle; one deliberately slow real frame.
	var g:=make_world()
	await process_frame;await physics_frame
	check(not g.performance_logger.enabled,"actual scene default off")
	g.performance_button.pressed.emit()
	check(g.performance_logger.enabled,"actual menu button enables")
	await create_timer(.25).timeout
	var chest:=Vector3i(floori(g.player.position.x)+2,floori(g.player.position.y),floori(g.player.position.z))
	g.changes[chest]=g.CHEST
	g.build_sector(g.sector_at(chest))
	g.open_storage(chest,g.CHEST)
	OS.delay_msec(85)
	await process_frame;await create_timer(1.2).timeout
	g.set_inventory(false)
	g.performance_button.pressed.emit()
	check(not g.performance_logger.enabled,"actual menu button disables")
	var actual:=latest_rows(PERF.LOG_PATH)
	check(not actual.is_empty() and actual[0]["mode"]=="solo","scene produced real solo sample")
	var spike_seen:=false
	for x in actual:
		if int(x["spikes_ge_50ms"])>0 and float(x["frame_max_ms"])>=50.0:spike_seen=true
	check(spike_seen,"actual 85ms injected frame detected")
	var mesh_tasks:=0
	var storage_calls:=0
	for x in actual:
		mesh_tasks+=int(x["mesh_calls"])
		storage_calls+=int(x["storage_calls"])
	check(mesh_tasks>=1 and storage_calls>=1,"real sector rebuild and chest UI measured")
	g.queue_free();await process_frame
	# Separate actual ENet instances; no player identifiers in recorded data.
	var prefix:="user://perf_lan_"+STORE.token()
	var host:=make_peer(true,prefix)
	var guest:=make_peer(false,prefix)
	var guest2:=make_peer(false,prefix,"Two")
	if not check(host!=null and guest!=null and guest2!=null and await wait_until(func():return guest.ready_for_play and guest2.ready_for_play and host.participants.size()==3 and guest.avatars.size()==2 and guest2.avatars.size()==2 and host.avatars.size()==2),"actual 3 ENet peers"):quit(1);return
	var hostpath:="user://performance_host_test.csv"
	var guestpath:="user://performance_guest_test.csv"
	check(host.game.performance_logger.start(hostpath) and guest.game.performance_logger.start(guestpath),"enable each local logger")
	await create_timer(.25).timeout
	guest.game.set_inventory(true,false)
	await create_timer(1.1).timeout
	host.save_now()
	await create_timer(1.1).timeout
	host.game.performance_logger.stop()
	guest.game.performance_logger.stop()
	var h:=latest_rows(hostpath)
	var q:=latest_rows(guestpath)
	check(not h.is_empty() and h[0]["mode"]=="host" and int(h[0]["players"])==3 and int(h[0]["lan_calls"])>0,"host mode, real players and LAN work")
	check(not q.is_empty() and q[0]["mode"]=="guest" and int(q[0]["players"])==3 and q[0]["ui"]=="inventory","guest mode and actual inventory state")
	var saves:=0
	for x in h:saves+=int(x["lan_save_calls"])
	check(saves>=1,"authority save measured")
	check(not FileAccess.get_file_as_string(hostpath).contains("PrivateTestNickname") and not FileAccess.get_file_as_string(guestpath).contains("127.0.0.1"),"no peer identity or address")
	host.set_process(false);guest.set_process(false);guest2.set_process(false)
	guest2.multiplayer.multiplayer_peer.close();guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	print("PERFORMANCE LOG TEST errors=",errors)
	quit(0 if errors==0 else 1)
