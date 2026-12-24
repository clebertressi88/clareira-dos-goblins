extends SceneTree
func _initialize() -> void: run.call_deferred()
func fail(reason: String) -> void:
	printerr("LAN WORLD FAIL: "+reason)
	quit(1)
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host: bool=args[0]=="--lan-host"
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	# Actual _ready() starts the ENet session via the same CLI arguments as the exported executable.
	var lan: Node=game.get("lan")
	if not bool(game.get("lan_mode")) or not is_instance_valid(lan):
		fail("CLI did not activate isolated network mode")
		return
	for i in range(200):
		await create_timer(.1).timeout
		var positions: Dictionary=lan.get("positions")
		var avatars: Dictionary=lan.get("avatars")
		if bool(lan.get("ready_for_play")) and ((host and positions.size()==2) or (not host and avatars.has(1))): break
	if not bool(lan.get("ready_for_play")):
		fail("connection never became ready: "+str(lan.get("status")))
		return
	if host:
		if lan.get("positions").size()!=2:
			fail("host did not see visitor")
			return
		for i in range(100):
			if game.get("changes").size()>0: break
			await create_timer(.1).timeout
		if game.get("changes").is_empty():
			fail("real host never received remote dig")
			return
		await create_timer(2.5).timeout
	else:
		if not lan.get("avatars").has(1):
			fail("client did not see host avatar")
			return
		var pos: Vector3=game.get("player").position
		var p:=Vector3i(floori(pos.x)+1,floori(pos.y)-1,floori(pos.z))
		var picked:=0
		for dx in range(-2,3):
			for dz in range(-2,3):
				var candidate:=Vector3i(floori(pos.x)+dx,0,floori(pos.z)+dz)
				candidate.y=int(game.call("height_at",candidate.x,candidate.z))
				var kind: int=game.call("block_at",candidate)
				if kind in [1,2,3,5,6] and (Vector3(candidate)+Vector3.ONE*.5).distance_to(pos+Vector3.UP*.8)<=5.0:
					p=candidate
					picked=kind
					break
			if picked!=0: break
		if picked==0:
			fail("no diggable block at spawn")
			return
		var previous: int=game.call("stock",picked)
		lan.call("request_block",false,p,picked)
		for i in range(30):
			if game.call("block_at",p)==0: break
			await create_timer(.1).timeout
		if game.call("block_at",p)!=0 or int(game.call("stock",picked))!=previous:
			fail("real client did not receive edit without immediate stock")
			return
		var material_seen:=false
		for id: int in game.apple_drops:
			if int(game.drop_kinds[id])==picked and game.apple_nodes.has(id) and game.apple_nodes[id].mesh!=null: material_seen=true
		if not material_seen:
			fail("real client did not display mined material")
			return
		game.player.position=Vector3(p)+Vector3(.5,.2,.5)
		for i in range(25):
			if int(game.call("stock",picked))==previous+1: break
			await create_timer(.1).timeout
		if int(game.call("stock",picked))!=previous+1:
			fail("real client could not walk onto dropped material")
			return
	if not bool(game.call("save_lab")) or FileAccess.file_exists("user://voxel_lab_save.json"):
		fail("LAN attempted to write offline save")
		return
	print("LAN WORLD OK: "+("host" if host else "client")+" actual scene CLI, avatar, remote mining, offline save untouched")
	quit(0)
