extends SceneTree
const DISCOVERY=preload("res://lan_discovery.gd")
func _initialize() -> void: run.call_deferred()
func fail(reason: String) -> void:
	printerr("LAN MENU FAIL: "+reason)
	quit(1)
func run() -> void:
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.call("set_menu",true)
	game.call("show_lan_menu",true)
	if not game.get("lan_menu").visible or not game.get("lan_host_options").visible or game.get("pause_panel").visible:
		fail("host panel did not open")
		return
	game.call("close_lan_menu")
	if not game.get("pause_panel").visible:
		fail("back button did not restore pause")
		return
	game.call("show_lan_menu",false)
	if not game.get("lan_join_options").visible or not game.get("lan_join_button").disabled:
		fail("join panel initial state")
		return
	var sender: Node=DISCOVERY.new()
	root.add_child(sender)
	# Real UDP packets over loopback. Production uses IPv4 limited broadcast.
	if not bool(sender.call("start_advertising","127.0.0.1",true,"127.0.0.1")):
		fail("local UDP sender failed")
		return
	sender.call("set_available",true)
	for i in range(30):
		if not game.get("lan_join_button").disabled: break
		await create_timer(.1).timeout
	var listing: OptionButton=game.get("lan_host_list")
	if game.get("lan_join_button").disabled or listing.item_count!=1 or str(listing.get_item_metadata(0))!="127.0.0.1" or not listing.get_item_text(0).contains("PvP ligado"):
		fail("real received UDP host not shown")
		return
	var listener: Node=game.get("lan_discovery")
	var spoof:=JSON.stringify({"app":DISCOVERY.MARKER,"protocol":DISCOVERY.PROTOCOL,"port":DISCOVERY.GAME_PORT,"address":"192.168.0.10","pvp":false}).to_utf8_buffer()
	if bool(listener.call("ingest",spoof,"8.8.8.8",Time.get_ticks_msec())) or bool(listener.call("ingest",spoof,"192.168.0.11",Time.get_ticks_msec())):
		fail("untrusted announcement accepted")
		return
	game.call("join_lan_from_menu","8.8.8.8")
	if not str(game.get("lan_menu_status").text).contains("privado"):
		fail("manual public address should be rejected")
		return
	sender.call("set_available",false)
	for i in range(60):
		if game.get("lan_join_button").disabled: break
		await create_timer(.1).timeout
	if not game.get("lan_join_button").disabled or listing.item_count!=0:
		fail("stale host did not expire")
		return
	game.call("set_menu",false)
	if game.get("lan_menu").visible or listener.get("receiver")!=null:
		fail("listener remains open after closing menu")
		return
	print("LAN MENU OK: host and join panels, actual UDP discovery, expiry, private address validation and manual fallback")
	quit(0)
