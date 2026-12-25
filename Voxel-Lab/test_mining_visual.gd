extends SceneTree

func fail(reason: String) -> void:
	printerr("MINING VISUAL FAIL: "+reason)
	quit(1)

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	var crack: MeshInstance3D=game.get("crack_overlay")
	var stages: Array=game.get("crack_meshes")
	var arm_view: Node3D=game.get("mining_view")
	var arm_tool: MeshInstance3D=game.get("mining_view_tool")
	if not is_instance_valid(crack) or crack.visible or stages.size()!=5 or crack.get_child_count()!=0 or arm_view.get_parent()!=game.get("camera"):
		fail("feedback nodes must be local, initially hidden and non-colliding")
		return
	var count:=0
	for stage in stages:
		var mesh:=stage as ArrayMesh
		var vertices: PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if mesh.get_surface_count()!=1 or vertices.size()<=count or colors.size()!=vertices.size():
			fail("stage progression or mesh draw budget")
			return
		if not colors.has(Color("#211d1a")) or not colors.has(Color("#f1e9dc")):
			fail("high contrast core/outline colors")
			return
		count=vertices.size()
	var cell:=Vector3i(2,19,0)
	game.changes[cell]=game.WOOD
	game.build_sector(game.sector_at(cell))
	game.player.position=Vector3(2.5,18,2.5)
	game.player.rotation=Vector3.ZERO
	game.camera.rotation=Vector3.ZERO
	game.grant_tool(game.ITEM_WOOD_AXE,5)
	game.assign_slot(1,game.ITEM_WOOD_AXE)
	game.selected=1
	var original_stock:int=game.stock(game.WOOD)
	var mined_drop_id: int=game.next_apple_id
	await physics_frame
	await physics_frame
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	Input.parse_input_event(press)
	await process_frame
	if not game.start_mining(cell):
		fail("start mining wood with selected axe")
		return
	print("INPUT STATE: ",Input.mouse_mode," ",Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		game.advance_mining(.08)
		game.refresh_mining_view(.08)
		if not crack.visible or game.crack_stage!=0 or not arm_tool.visible or arm_tool.mesh!=game.dropped_tool_meshes[game.ITEM_WOOD_AXE] or (arm_view.position as Vector3).distance_to(game.MINING_VIEW_IDLE)<.05:
			fail("actual held first mining frame failed")
			return
		game.advance_mining(.25)
		game.refresh_mining_view(.03)
		if not crack.visible or game.crack_stage<3 or game.block_at(cell)!=game.WOOD or game.tool_remaining(game.ITEM_WOOD_AXE)!=5:
			fail("progress does not preserve block and tool until finish")
			return
		game.advance_mining(.15)
		if crack.visible or game.mining_kind!=game.AIR or game.block_at(cell)!=game.AIR or game.tool_remaining(game.ITEM_WOOD_AXE)!=4 or game.stock(game.WOOD)!=original_stock or game.drop_kinds.get(mined_drop_id)!=game.WOOD:
			fail("actual hold did not collect once, clear overlay and use one durability")
			return
		print("MINING INPUT OK: actual ray and held mouse progress, drop one, wear one")
	else:
		# Headless systems may omit mouse capture; still verify the exact visual methods
		# on the real scene and run the existing mining rule tests separately.
		game.update_mining_crack(.08,Vector3(2.5,19.52,1),Vector3.BACK)
		game.mining_elapsed=.16
		game.update_mining_view_pose(.05)
		if not arm_view.visible or not arm_tool.visible or arm_tool.mesh!=game.dropped_tool_meshes[game.ITEM_WOOD_AXE] or arm_view.position.distance_to(game.MINING_VIEW_IDLE)<.10 or arm_view.rotation.length()<.4:
			fail("axe grip/swing did not render a tool and move the arm from rest")
			return
		if not crack.visible or game.crack_stage!=0 or absf(crack.global_position.z-1.009)>.002:
			fail("real scene crack placement")
			return
		game.update_mining_crack(.93,Vector3(2.5,19.52,1),Vector3.BACK)
		if not crack.visible or game.crack_stage!=4:
			fail("last stage is not visible")
			return
		game.cancel_mining()
		if crack.visible or game.tool_remaining(game.ITEM_WOOD_AXE)!=5 or game.block_at(cell)!=game.WOOD:
			fail("visual cancellation unexpectedly changed mining rules")
			return
		# LAN visuals derive from the same local progress and host duration; test pose
		# while keeping the simulated network entirely untouched.
		game.lan_mode=true
		game.mining_kind=game.WOOD
		game.mining_network_tool=game.ITEM_WOOD_AXE
		game.mining_elapsed=.17
		game.update_mining_view_pose(.05)
		if not arm_tool.visible or arm_view.rotation.length()<.4:
			fail("LAN swing preview must animate the selected axe")
			return
		game.lan_mode=false
		game.cancel_mining()
		game.selected=2
		game.change_stock(game.selected_material(),-game.stock(game.selected_material()))
		game.update_mining_view_pose(.05)
		if arm_tool.visible:
			fail("empty or non-tool slot should show the hand, not a phantom tool")
			return
		print("MINING VISUAL HEADLESS: scene crack, solo/LAN grip+swing, empty slot exercised (mouse capture unavailable)")
	var release:=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT
	release.pressed=false
	Input.parse_input_event(release)
	game.mining_kind=game.WOOD
	game.update_mining_crack(.7,Vector3(2.5,19.52,1),Vector3.BACK)
	game.cancel_mining()
	if crack.visible or game.crack_stage!=-1 or arm_view.position!=game.MINING_VIEW_IDLE or arm_view.rotation!=Vector3.ZERO:
		fail("cancel cleans stale visual state")
		return
	print("MINING VISUAL OK: five progressively branched meshes, one surface each, contrasting outlines, cleanup, final vertex budget ",count)
	quit(0)
