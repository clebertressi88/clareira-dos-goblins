extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const SOLO_SENTINEL:="solo-save-not-touched-by-lan-test"
func _initialize() -> void: run.call_deferred()
func check(ok:bool,msg:String) -> bool:
	if not ok: printerr("DISCONNECT FAIL: "+msg); quit(1)
	return ok
func wait_for(test:Callable,seconds:float=25) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host"
	var abrupt:bool="abrupt" in args
	var resume:bool="resume" in args
	var menu:bool="menu" in args
	var storage:bool="storage" in args
	var g:Node=load("res://lab.tscn").instantiate()
	var solo_path:String=g.SAVE_PATH
	if not host:
		var f:=FileAccess.open(solo_path,FileAccess.WRITE)
		f.store_string(SOLO_SENTINEL)
		f.close()
	root.add_child(g)
	g.set_physics_process(false)
	var l:Node=g.lan
	if host:
		if not check(l.ready_for_play,"host starts"): return
		print("DISCONNECT HOST READY")
		if not check(await wait_for(func(): return l.participants.size()==4,30),"three actual guests connected"): return
		if resume:
			# Release the guests only after the host has observed everyone together.
			# The reliable authoritative stone grant is a test-only barrier; dirt
			# and pose restoration checks remain unchanged on each guest.
			for id:int in l.participants:
				if id!=1:
					if not check(int(l.inventories[id].get(g.STONE,0))==0 and l._stock_add(id,g.STONE,1),"resume barrier grant"): return
					l._send_stock(id)
			if not check(await wait_for(func(): return l.participants.size()==1,30),"all guests disconnected after verification"): return
			print("DISCONNECT RECONNECT HOST OK")
			quit(0)
			return
		# Guests send their position even with personal UI open. Do not let
		# either graceful or abrupt case overwrite their saved profiles.
		if not check(await wait_for(func():
			var count:=0
			for id:int in l.positions:
				if id!=1 and absf(l.positions[id].y-20.0)<.05: count+=1
			return count==3,20),"authoritative poses from all three guest overlays"): return
		for id:int in l.participants:
			if id!=1:
				l._stock_add(id,g.DIRT,7)
				l._send_stock(id)
		await create_timer(.6).timeout
		if not check(l.save_now(),"last acknowledged host checkpoint"): return
		print("DISCONNECT HOST "+("ABRUPT" if abrupt else "GRACEFUL"))
		if abrupt:
			# ENet close does not send the graceful application notice.
			l.multiplayer.multiplayer_peer.close()
			quit(0)
		else: g.leave_lan_session(false)
		return
	if not check(await wait_for(func(): return l.ready_for_play,30),"guest ready"): return
	var identity_before:=FileAccess.get_file_as_string(LAN.DEVICE_SAVE)
	if resume:
		if not check(absf(g.player.position.y-20)<.1 and g.stock(g.DIRT)==7 and not l.disconnection_seen,"same profile restored after restarting"): return
		if not check(await wait_for(func(): return g.stock(g.STONE)==1 and not l.disconnection_seen,35),"host observed all three guests before release"): return
		l.begin_leave()
		if not check(await wait_for(func(): return l.leave_finished,10) and l.leave_ok,"guest leaves with confirmed save"): return
		print("DISCONNECT RECONNECT GUEST OK")
		quit(0)
		return
	g.player.position=Vector3(4.5 if menu else 8.5 if storage else 6.5,20.0,6.5)
	g.ensure_near(g.player.position)
	if not check(g.position_is_clear(g.player.position),"fixture pose free from solids on reconnection"): return
	if menu: g.set_menu(true)
	elif storage: g.open_storage(Vector3i(0,4,0),g.FURNACE)
	else: g.set_inventory(true,true)
	if not check(g.menu_open if menu else g.storage_panel.visible if storage else g.inventory_panel.visible,"expected overlay open before disconnect"): return
	if not check(await wait_for(func(): return l.disconnection_seen and g.lan_disconnected,25),"automatic LAN lobby transition"): return
	await create_timer(.4).timeout
	if not check(g.lan_mode and not l.ready_for_play and not g.inventory_open and not g.command_open and not g.pause_panel.visible and not g.inventory_panel.visible and not g.storage_panel.visible and not g.sign_dialog.visible and g.lan_menu.visible and g.lan_join_options.visible and not g.lan_host_options.visible,"all overlays closed; only LAN lobby visible"): return
	if not check(g.lan_disconnect_banner.visible and ("perdida" in g.lan_disconnect_banner.text if abrupt else "encerrou" in g.lan_disconnect_banner.text) and l.avatars.is_empty() and g.lan_manual_ip.text=="127.0.0.1","clear reason and reconnect IP"): return
	var pos:Vector3=g.player.position
	g.set_menu(false)
	g.close_lan_menu()
	if not check(g.lan_menu.visible and g.menu_open and g.player.position==pos and not l.ready_for_play,"cannot resume guest world by closing menu"): return
	if not check(FileAccess.get_file_as_string(solo_path)==SOLO_SENTINEL and not FileAccess.file_exists(LAN.HOST_SAVE) and FileAccess.get_file_as_string(LAN.DEVICE_SAVE)==identity_before,"solo and identity untouched, no host save on guest"): return
	print("DISCONNECT GUEST OK "+("menu" if menu else "storage" if storage else "inventory")+" "+("abrupt" if abrupt else "graceful"))
	quit(0)
