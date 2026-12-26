extends SceneTree
const STORE=preload("res://lan_store.gd")
const SOLO: String="user://voxel_lab_save.json"
const HOST: String="user://voxel_lan_host_v1.json"
const IDENTITY: String="user://voxel_lan_identity_v1.json"
const SENTINEL: String="OFFLINE SAVE SENTINEL - CI ONLY"

func _initialize() -> void: run.call_deferred()
func fail(reason: String) -> void:
	printerr("LAN RESTART FAIL: "+reason)
	quit(1)
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<3 or args[1]!="127.0.0.1" or args[2] not in ["phase1","phase2"]:
		fail("test expects explicit loopback phase")
		return
	var host: bool=args[0]=="--lan-host"
	var first: bool=args[2]=="phase1"
	if first:
		# This test MUST use a fresh XDG_DATA_HOME / user profile. Refuse existing data.
		if FileAccess.file_exists(SOLO) or FileAccess.file_exists(HOST) or FileAccess.file_exists(IDENTITY):
			fail("refusing nonempty test profile")
			return
		var sentinel:=FileAccess.open(SOLO,FileAccess.WRITE)
		if sentinel==null:
			fail("cannot prepare sentinel")
			return
		sentinel.store_string(SENTINEL)
		sentinel.close()
	else:
		if FileAccess.get_file_as_string(SOLO)!=SENTINEL:
			fail("missing isolated test sentinel")
			return
	var previous:=STORE.load_recovery(HOST if host else IDENTITY,not host)
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	var lan: Node=game.get("lan")
	if not bool(game.get("lan_mode")) or not is_instance_valid(lan):
		fail("CLI did not activate actual LAN scene")
		return
	# The loaded host profile is applied synchronously during scene startup.
	# Check it here, before live creature damage can legitimately change HP
	# during the subsequent real networking handshake. Combat remains enabled.
	if host and not first:
		if not bool(previous.get("exists",false)):
			fail("persistent local file missing on restart")
			return
		var saved_host: Dictionary=previous["data"]["profiles"]["host"]
		if int(saved_host["health"])!=83 or int(saved_host["selected"])!=2:
			fail("host checkpoint differs from fixture: hp=%s selected=%s" % [saved_host["health"],saved_host["selected"]])
			return
		if int(game.get("health"))!=83 or int(game.get("selected"))!=2 or lan.get("world_id")!=previous["data"]["world_id"]:
			fail("host profile or world identity lost on load: hp=%s selected=%s world=%s" % [game.get("health"),game.get("selected"),lan.get("world_id")])
			return
	var host_cell:=Vector3i(1,int(game.call("height_at",1,0)),0)
	var guest_cell:=Vector3i(4,int(game.call("height_at",4,3)),3)
	var sign_cell:=Vector3i(2,int(game.call("height_at",2,-2))+1,-2)
	var roof_cell:=Vector3i(-1,int(game.call("height_at",-1,2))+1,2)
	var glass_cell:=Vector3i(0,int(game.call("height_at",0,-2))+1,-2)
	var furnace_cell:=Vector3i(-1,int(game.call("height_at",-1,-1))+1,-1)
	var chest_cell:=Vector3i(-2,int(game.call("height_at",-2,0))+1,0)
	var door_cell:=Vector3i(2,int(game.call("height_at",2,0))+1,0)
	var wheat_cell:=Vector3i(-2,int(game.call("height_at",-2,2))+1,2)
	var potato_cell:=Vector3i(1,int(game.call("height_at",1,2))+1,2)
	var tool_cell:=Vector3i(-3,int(game.call("height_at",-3,1)),1)
	var guest_pose:=Vector3(3.5,float(game.call("height_at",3,3))+1.05,3.5)
	for i in range(200):
		await create_timer(.1).timeout
		var participants: Dictionary=lan.get("participants")
		var avatars: Dictionary=lan.get("avatars")
		if bool(lan.get("ready_for_play")) and ((host and participants.size()==2) or (not host and avatars.has(1))): break
	if not bool(lan.get("ready_for_play")):
		fail("connection never ready: "+str(lan.get("status")))
		return
	if host and lan.get("participants").size()!=2:
		fail("host did not see visitor")
		return
	if not host and not lan.get("avatars").has(1):
		fail("visitor did not see host")
		return
	if first:
		if host:
			var host_prior: Vector3=game.player.position
			lan.call("request_block",false,host_cell,1)
			if game.call("block_at",host_cell)!=0 or int(game.call("stock",2))!=0 or int(game.call("stock",1))!=0:
				fail("host excavation not committed as a ground drop")
				return
			# .92 rules: breaking grass yields dirt, not a grass block.
			var dirt_drop:=0
			for record in lan.ground_drops.values():
				if int(record["kind"])==2 and Vector3(record["pos"]).distance_to(Vector3(host_cell)+Vector3(.5,.65,.5))<.1:
					dirt_drop+=int(record["amount"])
			if dirt_drop!=1:
				fail("host excavation must leave exactly one dirt item on ground")
				return
			game.player.position=Vector3(host_cell)+Vector3(.5,.2,.5)
			for i in range(25):
				if int(game.call("stock",2))==1: break
				await create_timer(.1).timeout
			if int(game.call("stock",2))!=1 or int(game.call("stock",1))!=0:
				fail("host walking pickup failed: expected 1 dirt/0 grass, got %s/%s; drops=%s" % [game.stock(2),game.stock(1),lan.ground_drops])
				return
			game.player.position=host_prior
			await create_timer(.25).timeout
			game.get("player").rotation.y=PI*.5
			await create_timer(.2).timeout
			if not bool(lan.call("_stock_add",1,24,1)):
				fail("door fixture stock")
				return
			lan.call("_send_stock",1)
			lan.call("request_block",true,door_cell,24)
			if game.call("block_at",door_cell)!=24 or game.call("block_at",door_cell+Vector3i.UP)!=33:
				fail("door placement in actual host")
				return
			await create_timer(.2).timeout
			lan.call("request_toggle",door_cell)
			if game.call("block_at",door_cell)!=25:
				fail("door opening in actual host")
				return
			game.get("player").rotation.y=0.0
			await create_timer(.2).timeout
			if not bool(lan.call("_stock_add",1,30,1)) or not bool(lan.call("_stock_add",1,5,4)):
				fail("chest fixture stock")
				return
			lan.call("_send_stock",1)
			lan.call("request_block",true,chest_cell,30)
			await create_timer(.2).timeout
			game.call("open_storage",chest_cell,30)
			var choices:OptionButton=game.get("storage_select")
			for i in range(choices.item_count):
				if choices.get_item_id(i)==5: choices.select(i)
			game.call("storage_action",1)
			game.call("set_inventory",false)
			if int(lan.get("shared_chests").get(chest_cell,{}).get(5,0))!=4 or game.call("stock",5)!=0:
				fail("actual chest storage panel deposit failed")
				return
			await create_timer(.2).timeout
			if not bool(lan.call("_stock_add",1,31,1)) or not bool(lan.call("_stock_add",1,41,1)) or not bool(lan.call("_stock_add",1,40,1)):
				fail("furnace fixture stock")
				return
			lan.call("_send_stock",1)
			lan.call("request_block",true,furnace_cell,31)
			await create_timer(.2).timeout
			game.call("open_storage",furnace_cell,31)
			var sources: Dictionary=game.get("furnace_available_buttons")
			sources[41].pressed.emit()
			await create_timer(.15).timeout
			sources[40].pressed.emit()
			game.call("set_inventory",false)
			if int(lan.get("shared_furnaces").get(furnace_cell,{}).get("output",0))!=43 or game.call("stock",41)!=0 or game.call("stock",40)!=0:
				fail("actual furnace panel start failed")
				return
			await create_timer(.2).timeout
			if not bool(lan.call("_stock_add",1,47,1)):
				fail("glass fixture stock")
				return
			lan.call("_send_stock",1)
			lan.call("request_block",true,glass_cell,47)
			if game.call("block_at",glass_cell)!=47:
				fail("actual glass placement")
				return
			await create_timer(.2).timeout
			if not bool(lan.call("_stock_add",1,49,1)):
				fail("roof fixture stock")
				return
			lan.call("_send_stock",1)
			lan.call("request_block",true,roof_cell,49)
			if game.call("block_at",roof_cell)!=49:
				fail("actual roof placement")
				return
			await create_timer(.25).timeout
			if not bool(lan.call("_stock_add",1,57,1)):
				fail("sign fixture stock")
				return
			lan.call("_send_stock",1)
			lan.call("request_block",true,sign_cell,57)
			await create_timer(.25).timeout
			game.call("open_sign_editor",sign_cell)
			game.get("sign_entry").text="Base do Davi"
			game.get("sign_dialog").confirmed.emit()
			game.get("sign_dialog").hide()
			if game.get("sign_texts").get(sign_cell)!="Base do Davi":
				fail("actual sign editor")
				return
			await create_timer(.2).timeout
			if not bool(lan.call("_stock_add",1,58,1)) or not bool(lan.call("_stock_add",1,60,1)) or not bool(lan.call("_stock_add",1,62,1)):
				fail("new crop fixture stock")
				return
			lan.call("_send_stock",1)
			# Cultivation requires prepared farmland since .92. Model the prepared
			# fixture on the server before sending the real planting requests.
			for soil:Vector3i in [wheat_cell+Vector3i.DOWN,potato_cell+Vector3i.DOWN]:
				lan._apply_block(soil,75,0,0,0)
				for peer:int in lan.participants:
					if peer!=1:lan._commit_block.rpc_id(peer,soil,75,0,0,0)
			for crop:Vector3i in [wheat_cell,potato_cell]:
				var seed_kind:=58 if crop==wheat_cell else 60
				print("RESTART CROP PROBE before ",seed_kind," cell=",crop," old=",game.block_at(crop)," support=",game.solid_at(crop+Vector3i.DOWN)," reach=",lan._within_reach(1,crop)," pos=",game.player.position," stock=",game.stock(seed_kind)," oldcrop=",game.crop_kinds.get(crop,-1)," sapling=",game.lan_has_sapling(crop)," rate_age=",Time.get_ticks_msec()-int(lan.last_actions.get(1,0))," ready=",lan.ready_for_play," health=",game.health)
				lan.call("request_crop",true,crop,seed_kind)
				print("RESTART CROP PROBE after ",seed_kind," crop=",game.crop_kinds.get(crop,-1)," stock=",game.stock(seed_kind)," pos=",game.player.position," rate_age=",Time.get_ticks_msec()-int(lan.last_actions.get(1,0)))
				if crop==wheat_cell:await create_timer(.2).timeout
			if game.get("crop_kinds").get(wheat_cell)!=58 or game.get("crop_kinds").get(potato_cell)!=60:
				fail("two crops in actual host")
				return
			await create_timer(.25).timeout
			if not bool(lan.call("_stock_add",1,10,1)) or not bool(lan.call("_stock_add",1,11,2)):
				fail("actual tool ingredients")
				return
			lan.call("_send_stock",1)
			game.call("set_inventory",true,true)
			var grid: Array=game.get("craft_cells")
			grid.assign([0,10,0,0,11,0,0,11,0])
			game.call("refresh_craft_grid")
			if game.call("craft_grid_result")!=Vector2i(21,1):
				fail("actual workbench tool recipe preview")
				return
			game.call("take_craft_result")
			if int(game.call("stock",21))!=1 or int(game.call("tool_remaining",21))!=30:
				fail("actual crafting tool and durability")
				return
			game.call("set_inventory",false)
			game.call("assign_slot",2,21)
			await create_timer(.25).timeout
			lan.call("request_mining_begin",tool_cell,21)
			await create_timer(.5).timeout
			lan.call("request_mining_finish",tool_cell,21)
			if int(game.call("tool_remaining",21))!=29 or game.call("block_at",tool_cell)!=0:
				fail("actual host tool wear and mining")
				return
			# Broken tool leaves a physically empty slot; the GUI must mine as a hand.
			game.get("slot_items")[2]=0
			game.get("slot_amounts")[2]=0
			game.set("selected",3)
			var hand_cell:=Vector3i(-3,int(game.call("height_at",-3,0)),0)
			if not bool(game.call("start_mining",hand_cell)) or int(game.get("mining_network_tool"))!=0:
				fail("empty tool slot cannot switch to hand mining")
				return
			game.call("cancel_mining")
			print("LAN TOOLS SCENE OK: real crafting panel, hotbar, mining and wear")
			game.set("selected",2)
			for i in range(100):
				var profiles: Dictionary=lan.get("profiles")
				var done:=false
				for id in profiles:
					if id!="host" and int(profiles[id]["selected"])==4 and int(profiles[id]["health"])==76 and STORE.inventory_from_rows(profiles[id]["inventory"]).get(2,0)==1:
						done=true
						break
				if done and game.call("block_at",guest_cell)==0: break
				await create_timer(.1).timeout
			if game.call("block_at",guest_cell)!=0:
				fail("host never received remote edit")
				return
			await create_timer(1.0).timeout
		else:
			if not bool(game.call("position_is_clear",guest_pose)):
				fail("fixture position not clear")
				return
			game.get("player").position=guest_pose
			game.call("ensure_near",guest_pose)
			game.get("player").rotation.y=.5
			game.set("health",76)
			game.set("selected",4)
			await create_timer(.4).timeout
			lan.call("request_block",false,guest_cell,1)
			for i in range(30):
				if game.call("block_at",guest_cell)==0: break
				await create_timer(.1).timeout
			if game.call("block_at",guest_cell)!=0 or int(game.call("stock",2))!=0 or int(game.call("stock",1))!=0:
				fail("visitor edit and uncollected material not confirmed")
				return
			game.player.position=Vector3(guest_cell)+Vector3(.5,.2,.5)
			for i in range(25):
				if int(game.call("stock",2))==1: break
				await create_timer(.1).timeout
			if int(game.call("stock",2))!=1 or int(game.call("stock",1))!=0:
				fail("visitor pickup not confirmed: expected 1 dirt/0 grass, got %s/%s" % [game.stock(2),game.stock(1)])
				return
			game.player.position=guest_pose
			await create_timer(.25).timeout
			lan.call("begin_leave")
			for i in range(30):
				if bool(lan.get("leave_finished")): break
				await create_timer(.1).timeout
			if not bool(lan.get("leave_finished")) or not bool(lan.get("leave_ok")):
				fail("host did not acknowledge guest progress")
				return
	else:
		if not bool(previous.get("exists",false)):
			fail("persistent local file missing on restart")
			return
		if game.call("block_at",host_cell)!=0 or game.call("block_at",guest_cell)!=0:
			fail("shared world edits lost after host restart")
			return
		if game.call("block_at",door_cell)!=25 or game.call("block_at",door_cell+Vector3i.UP)!=34 or int(game.get("structure_orientation").get(door_cell,-1))<0 or game.get("structure_orientation").get(door_cell)!=game.get("structure_orientation").get(door_cell+Vector3i.UP):
			fail("open door or orientation lost after actual host restart")
			return
		if game.call("block_at",chest_cell)!=30 or int(game.get("chest_contents").get(chest_cell,{}).get(5,[0,[]])[0])!=4:
			fail("actual chest contents lost after host restart")
			return
		if game.call("block_at",furnace_cell)!=31 or int(game.get("furnace_states").get(furnace_cell,{}).get("output",0))!=43:
			fail("actual furnace state lost after host restart")
			return
		if game.call("block_at",glass_cell)!=47:
			fail("glass lost on actual restart")
			return
		var key:Vector2i=game.call("sector_at",glass_cell)
		if not game.get("chunks").has(key) or int(game.get("chunks")[key].get_meta("glass_faces",0))<1:
			fail("transparent glass render lost on restart")
			return
		if game.call("block_at",roof_cell)!=49 or int(game.get("structure_orientation").get(roof_cell,-1))<0:
			fail("oriented roof lost on actual restart")
			return
		if game.call("block_at",sign_cell)!=57 or game.get("sign_texts").get(sign_cell)!="Base do Davi":
			fail("sign lost on actual restart")
			return
		if game.get("crop_kinds").get(wheat_cell)!=58 or game.get("crop_kinds").get(potato_cell)!=60 or game.call("block_at",wheat_cell+Vector3i.DOWN)!=75 or game.call("block_at",potato_cell+Vector3i.DOWN)!=75:
			fail("new crop species or farmland lost on actual restart")
			return
		if host and int(game.call("stock",62))!=1:
			fail("new food stock lost on restart")
			return
		if int(game.call("stock",2))!=1 or int(game.call("stock",1))!=0:
			fail("own inventory lost after restart")
			return
		if game.call("block_at",tool_cell)!=0:
			fail("mining edit lost after actual restart")
			return
		if host and (int(game.call("stock",21))!=1 or int(game.call("tool_remaining",21))!=29):
			fail("tool durability lost after actual restart")
			return
		if not host and int(game.call("stock",21))!=0:
			fail("host tool leaked into guest stock")
			return
		print("LAN TOOLS RESTART OK: actual saved wear and inventory privacy")
		if host:
			# Health was verified at restore, above; live mobs may hit during the
			# handshake. Selection and world identity must still match.
			if int(game.get("selected"))!=2 or lan.get("world_id")!=previous["data"]["world_id"]:
				fail("host selection or world identity lost during handshake")
				return
			for i in range(150):
				if lan.get("participants").size()==1: break
				await create_timer(.1).timeout
			if lan.get("participants").size()!=1:
				fail("guest did not complete restart handshake before host exit")
				return
		else:
			if int(game.get("health"))!=76 or int(game.get("selected"))!=4 or lan.get("device_identity")!=previous["data"]["id"]:
				fail("guest identity/health/hotbar lost")
				return
			var actual: Vector3=game.get("player").position
			if actual.distance_to(guest_pose)>.6 or absf(float(game.get("player").rotation.y)-.5)>.02:
				fail("guest position or yaw lost")
				return
			lan.call("begin_leave")
			for i in range(30):
				if bool(lan.get("leave_finished")): break
				await create_timer(.1).timeout
			if not bool(lan.get("leave_finished")) or not bool(lan.get("leave_ok")):
				fail("restart guest progress not acknowledged")
				return
	# Set the known host health fixture immediately before the real save.
	# Earlier .81 mob hits are legitimate gameplay, not a persistence loss.
	if first and host: game.set("health",83)
	if not bool(game.call("save_lab")) or FileAccess.get_file_as_string(SOLO)!=SENTINEL:
		fail("solo save overwritten")
		return
	if first and host:
		var checkpoint:=STORE.load_recovery(HOST,false)
		if not bool(checkpoint.get("exists",false)) or int(checkpoint["data"]["profiles"]["host"]["health"])!=83 or int(checkpoint["data"]["profiles"]["host"]["selected"])!=2:
			fail("host checkpoint failed to persist exact health and selection")
			return
	if not host and FileAccess.file_exists(HOST):
		fail("guest wrote host world save")
		return
	print("LAN RESTART OK: "+("host" if host else "client")+" "+args[2]+" actual scene, roof, glass, shared furnace, chest, edits, open door and orientation, identity, stock, profile and solo sentinel")
	quit(0)
