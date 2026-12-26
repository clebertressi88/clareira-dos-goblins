extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var scene := load("res://lab.tscn") as PackedScene
	var game := scene.instantiate()
	root.add_child(game)
	await physics_frame
	var legacy_subdir := "Godot/app_userdata/Clareira - Laboratorio Voxel"
	if OS.has_feature("linux") or OS.has_feature("bsd"):
		legacy_subdir = "godot/app_userdata/Clareira - Laboratorio Voxel"
	var base_dir := OS.get_data_dir()
	if OS.has_feature("windows") and not OS.get_environment("APPDATA").is_empty():
		base_dir = OS.get_environment("APPDATA")
	var expected_user_dir := base_dir.path_join(legacy_subdir).replace("\\","/").simplify_path()
	var actual_user_dir := OS.get_user_data_dir().replace("\\","/").simplify_path()
	if OS.has_feature("windows"):
		expected_user_dir = expected_user_dir.to_lower()
		actual_user_dir = actual_user_dir.to_lower()
	var menu_title: Label = game.get("pause_panel").get_child(0).get_child(0)
	var brand_hud: Label = game.get("hud")
	if ProjectSettings.get_setting("application/config/name")!="Reino Goblin" or ProjectSettings.get_setting("application/config/version")!="0.1.114" or game.get_window().title!="Reino Goblin 0.1.114" or menu_title.text!="Reino Goblin 0.1.114" or not brand_hud.text.begins_with("REINO GOBLIN • 0.1.114") or actual_user_dir!=expected_user_dir:
		printerr("VOXEL FAIL: Reino Goblin branding or legacy data directory: "+actual_user_dir+" expected "+expected_user_dir)
		quit(1)
		return
	print("BRAND OK: Reino Goblin; legacy user directory preserved")
	for modal: String in ["set_inventory","set_command","set_menu"]:
		game.mining_kind=game.STONE
		game.mining_elapsed=.25
		game.call(modal,true)
		if game.mining_kind!=game.AIR or game.mining_elapsed!=0.0:
			printerr("INPUT FAIL: stale mining survived "+modal)
			quit(1)
			return
		game.call(modal,false)
	game.mining_kind=game.STONE
	game.mining_elapsed=.25
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if game.mining_kind!=game.AIR or game.mining_elapsed!=0.0:
		printerr("INPUT FAIL: mining survived focus loss")
		quit(1)
		return
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	print("INPUT OK: cancel mining on inventory, command, pause and focus loss")

	var fence_test:=Vector3i(40,20,40)
	game.changes[fence_test]=game.WOOD_FENCE
	var st_fence:=SurfaceTool.new()
	st_fence.begin(Mesh.PRIMITIVE_TRIANGLES)
	var isolated:int=game.append_structure_mesh(st_fence,fence_test,game.WOOD_FENCE,0,true)
	game.changes[fence_test+Vector3i.RIGHT]=game.WOOD_FENCE
	var st_join:=SurfaceTool.new()
	st_join.begin(Mesh.PRIMITIVE_TRIANGLES)
	var joined:int=game.append_structure_mesh(st_join,fence_test,game.WOOD_FENCE,0,true)
	if isolated!=6 or joined!=18:
		printerr("BUILD FAIL: fence mesh does not connect by side")
		quit(1)
		return
	game.changes.erase(fence_test)
	game.changes.erase(fence_test+Vector3i.RIGHT)
	var torch_cell:=Vector3i(floori(game.player.position.x)+1,floori(game.player.position.y),floori(game.player.position.z))
	game.lan_update_torch_cell(torch_cell,game.TORCH)
	game.advance_torches(.8)
	if not game.torch_lights.has(torch_cell):
		printerr("BUILD FAIL: torch did not create real light")
		quit(1)
		return
	game.lan_update_torch_cell(torch_cell,game.AIR)
	if game.torch_lights.has(torch_cell):
		printerr("BUILD FAIL: torch light leaked after removal")
		quit(1)
		return
	print("BUILD VISUAL OK: connected fence mesh and bounded torch light")
	# Place two adjacent glass blocks in a loaded chunk, confirm one additional surface,
	# internal faces are culled, and the same collision body contains the window.
	var glass_key:Vector2i=game.chunks.keys()[0]
	var glass_cell:=Vector3i(glass_key.x*16+2,20,glass_key.y*16+2)
	game.changes[glass_cell]=game.GLASS
	game.changes[glass_cell+Vector3i.RIGHT]=game.GLASS
	game.build_sector(glass_key)
	var glass_body:StaticBody3D=game.chunks[glass_key]
	var glass_visual:MeshInstance3D=glass_body.get_node("Mesh")
	var glass_collider:CollisionShape3D=glass_body.get_node("Collision")
	if int(glass_body.get_meta("glass_faces",0))!=10 or glass_visual.mesh.get_surface_count()!=2 or glass_visual.mesh.surface_get_material(1)!=game.glass_material or glass_collider.shape==null or game.glass_material.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA:
		printerr("GLASS FAIL: transparent merged surface or collision")
		quit(1)
		return
	game.changes.erase(glass_cell)
	game.changes.erase(glass_cell+Vector3i.RIGHT)
	game.build_sector(glass_key)
	if game.chunks[glass_key].get_node("Mesh").mesh.get_surface_count()!=1:
		printerr("GLASS FAIL: glass-free sector gained an extra draw surface")
		quit(1)
		return
	print("GLASS VISUAL OK: transparent shared surface, adjacent face cull, collision and no unused draw surface")
	var slab_cell:=Vector3i(glass_key.x*16+4,20,glass_key.y*16+4)
	var roof_cell:=slab_cell+Vector3i.RIGHT
	game.changes[slab_cell]=game.WOOD_SLAB
	game.changes[roof_cell]=game.WOOD_ROOF
	game.structure_orientation[roof_cell]=0
	game.build_sector(glass_key)
	var slab_st:=SurfaceTool.new()
	slab_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	game.append_structure_mesh(slab_st,Vector3i.ZERO,game.WOOD_SLAB,0)
	var slab_mesh:=slab_st.commit()
	var roof_st:=SurfaceTool.new()
	roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	game.append_structure_mesh(roof_st,Vector3i.ZERO,game.WOOD_ROOF,0)
	var roof_mesh:=roof_st.commit()
	if absf(slab_mesh.get_aabb().size.y-.5)>.001 or absf(roof_mesh.get_aabb().size.y-1.0)>.001 or game.build_target(Vector3(slab_cell)+Vector3(.5,.5,.5),Vector3.UP)!=slab_cell+Vector3i.UP:
		printerr("ROOF FAIL: dimensions or slab placement face")
		quit(1)
		return
	await physics_frame
	var start:=Vector3(roof_cell)+Vector3(.5,2,.75)
	var ray:=PhysicsRayQueryParameters3D.create(start,start-Vector3.UP*2.2,1)
	var roof_hit:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(ray)
	if roof_hit.is_empty() or absf(float(roof_hit.position.y)-(float(roof_cell.y)+.75))>.015:
		printerr("ROOF FAIL: sloped physical collision ",roof_hit)
		quit(1)
		return
	game.changes.erase(slab_cell)
	game.changes.erase(roof_cell)
	game.structure_orientation.erase(roof_cell)
	game.build_sector(glass_key)
	print("ROOF VISUAL OK: half slab, sloped wedge collision and logical placement")
	var sign_cell:=Vector3i(floori(game.player.position.x)+2,floori(game.player.position.y)+2,floori(game.player.position.z))
	game.changes[sign_cell]=game.WOOD_SIGN
	game.structure_orientation[sign_cell]=1
	game.build_sector(game.sector_at(sign_cell))
	if not game.set_sign_text(sign_cell,"Casa do Davi\n") or game.sign_texts.get(sign_cell)!="Casa do Davi":
		printerr("SIGN FAIL: clean text")
		quit(1)
		return
	game.advance_signs(.7)
	if not game.sign_nodes.has(sign_cell) or game.sign_nodes[sign_cell].no_depth_test or game.sign_nodes[sign_cell].text!="Casa do Davi":
		printerr("SIGN FAIL: real label")
		quit(1)
		return
	game.open_sign_editor(sign_cell)
	if game.sign_entry.text!="Casa do Davi":
		printerr("SIGN FAIL: editor")
		quit(1)
		return
	game.sign_entry.text="Base do Davi"
	game.sign_dialog.confirmed.emit()
	game.sign_dialog.hide()
	if game.sign_texts.get(sign_cell)!="Base do Davi" or not game.save_lab():
		printerr("SIGN FAIL: editor save")
		quit(1)
		return
	game.lan_apply_sign(sign_cell,"")
	game.load_lab(true)
	if game.sign_texts.get(sign_cell)!="Base do Davi":
		printerr("SIGN FAIL: reload")
		quit(1)
		return
	game.changes.erase(sign_cell)
	game.structure_orientation.erase(sign_cell)
	game.lan_apply_sign(sign_cell,"")
	game.build_sector(game.sector_at(sign_cell))
	print("SIGN VISUAL OK: rotated sign, real label, editor and solo save reload")



	var goblin: CharacterBody3D=game.get("goblin")
	var limbs: Array=game.get("goblin_arms")
	if not is_instance_valid(goblin) or not is_instance_valid(game.get("goblin_head")) or limbs.size()!=2 or not is_instance_valid(limbs[0]) or not is_instance_valid(limbs[1]):
		printerr("VOXEL FAIL: imported goblin model/pivots")
		quit(1)
		return
	game.call("animate_goblin",.1,true)
	if absf(limbs[0].rotation.x)<.01:
		printerr("VOXEL FAIL: goblin walk animation")
		quit(1)
		return
	var colored_meshes:=0
	for child in goblin.find_children("*","MeshInstance3D",true,false):
		var mesh_node:=child as MeshInstance3D
		if String(mesh_node.name).begins_with("Porrete"): continue
		var palette:=mesh_node.material_override as StandardMaterial3D
		if palette==null or not palette.vertex_color_use_as_albedo:
			printerr("VOXEL FAIL: goblin material colors")
			quit(1)
			return
		var mesh_arrays:=mesh_node.mesh.surface_get_arrays(0)
		var colors: PackedColorArray=mesh_arrays[Mesh.ARRAY_COLOR]
		if colors.is_empty() or colors[0].is_equal_approx(Color.WHITE):
			printerr("VOXEL FAIL: goblin vertex colors lost")
			quit(1)
			return
		colored_meshes+=1
	if colored_meshes!=10 or not is_instance_valid(goblin.find_child("Porrete",true,false)) or not is_instance_valid(goblin.find_child("PorretePonta",true,false)):
		printerr("VOXEL FAIL: goblin mesh grouping")
		quit(1)
		return
	if not game.call("damage_goblin",20) or int(game.get("goblin_health"))!=80 or float(game.get("goblin_hurt_timer"))<=0.0 or not game.get("goblin_palette").emission_enabled:
		printerr("VOXEL FAIL: goblin damage")
		quit(1)
		return
	if not game.call("damage_goblin",80) or int(game.get("goblin_health"))!=0 or not goblin.visible or goblin.collision_layer!=0:
		printerr("VOXEL FAIL: goblin defeat")
		quit(1)
		return
	game.call("advance_goblin",.8)
	var fallen: Node3D=game.get("goblin_model")
	if absf(fallen.rotation.x)<1.4 or not goblin.visible or absf(limbs[0].rotation.x)>.001:
		printerr("VOXEL FAIL: goblin death animation")
		quit(1)
		return
	game.call("advance_goblin",3.0)
	if goblin.visible:
		printerr("VOXEL FAIL: goblin corpse disappears")
		quit(1)
		return
	game.call("goblin_reset")
	if absf(fallen.rotation.x)>.001:
		printerr("VOXEL FAIL: goblin reset pose")
		quit(1)
		return
	game.set("health",100)
	game.call("goblin_attack_player")
	if int(game.get("health"))!=90 or float(game.get("player_knockback_timer"))<=0.0:
		printerr("VOXEL FAIL: player attack reaction")
		quit(1)
		return
	game.set("health",100)
	game.set("goblin_attack_timer",0.0)
	game.call("advance_goblin_attack_motion")
	if int(game.get("health"))!=100 or not bool(game.get("goblin_attack_pending")):
		printerr("VOXEL FAIL: visible wind-up before damage")
		quit(1)
		return
	game.set("goblin_attack_flash",.15)
	game.call("advance_goblin_attack_motion")
	game.call("advance_goblin_attack_motion")
	if int(game.get("health"))!=90 or bool(game.get("goblin_attack_pending")):
		printerr("VOXEL FAIL: single impact after wind-up")
		quit(1)
		return
	game.set("health",100)
	game.set("goblin_attack_flash",0.0)
	game.set("player_knockback_timer",0.0)
	game.set("stone_count",1)
	var occupied:=Vector3i(floori(goblin.position.x),floori(goblin.position.y+.25),floori(goblin.position.z))
	if game.call("place_block",occupied,3) or int(game.get("stone_count"))!=1:
		printerr("VOXEL FAIL: placement inside goblin")
		quit(1)
		return
	game.set("stone_count",0)
	print("GOBLIN OK: imported mesh, colors, movement, combat and occupied block protection")
	if not is_equal_approx(float(game.call("daylight_factor",0.0)),1.0) or float(game.call("daylight_factor",1300.0))>.1 or not is_equal_approx(float(game.call("daylight_factor",1600.0)),1.0):
		printerr("VOXEL FAIL: day night durations")
		quit(1)
		return
	game.set("day_clock",1300.0)
	game.call("apply_daylight")
	var day_env: Environment=game.get("day_environment")
	if day_env.ambient_light_energy>.3 or not String(game.call("day_label")).begins_with("Noite"):
		printerr("VOXEL FAIL: nighttime lighting")
		quit(1)
		return
	game.set("day_clock",0.0)
	game.call("apply_daylight")
	print("DAY CYCLE OK: 1200s day and 400s night")
	game.call("remember_command","/tp goblin player")
	game.call("remember_command","/spawn")
	game.call("command_history_step",-1)
	var entry: LineEdit=game.get("command_entry")
	if entry.text!="/spawn":
		printerr("VOXEL FAIL: command history latest")
		quit(1)
		return
	game.call("command_history_step",-1)
	if entry.text!="/tp goblin player":
		printerr("VOXEL FAIL: command history previous")
		quit(1)
		return
	game.call("command_history_step",1)
	if entry.text!="/spawn":
		printerr("VOXEL FAIL: command history forward")
		quit(1)
		return
	game.call("command_history_step",1)
	if not entry.text.is_empty():
		printerr("VOXEL FAIL: history draft restoration")
		quit(1)
		return
	var chunks: Dictionary = game.get("chunks")
	if chunks.size()!=49:
		printerr("VOXEL FAIL: chunk count")
		quit(1)
		return
	for body in chunks.values():
		var tuft_body:StaticBody3D=body.get_node_or_null("GrassTufts")
		if body.get_child_count()!=(3 if tuft_body!=null else 2) or (tuft_body!=null and (tuft_body.get_child_count()!=2 or tuft_body.collision_layer!=4 or tuft_body.collision_mask!=0)):
			printerr("VOXEL FAIL: individual blocks as nodes or tufts not batched")
			quit(1)
			return
	var top: int = game.call("height_at",0,0)
	var stone := Vector3i(0,top-5,0)
	if game.call("block_at",stone)!=3 or game.call("dig_block",stone)!=3 or game.call("block_at",stone)!=0 or game.get("stone_count")!=1:
		printerr("VOXEL FAIL: mining")
		quit(1)
		return
	if game.call("dig_block",Vector3i(0,-12,0))!=0:
		printerr("VOXEL FAIL: bedrock")
		quit(1)
		return
	if not is_equal_approx(float(game.call("movement_speed",false)),5.7) or not is_equal_approx(float(game.call("movement_speed",true)),7.5):
		printerr("VOXEL FAIL: walking/running speed")
		quit(1)
		return
	if not game.call("place_block",stone,3) or game.call("block_at",stone)!=3 or game.get("stone_count")!=0:
		printerr("VOXEL FAIL: building/inventory")
		quit(1)
		return
	if game.call("place_block",stone+Vector3i.UP,3):
		printerr("VOXEL FAIL: infinite inventory")
		quit(1)
		return
	if game.call("dig_block",stone)!=3 or game.get("stone_count")!=1:
		printerr("VOXEL FAIL: recover placed block")
		quit(1)
		return
	var updater: Node = game.get("updater")
	var release := {"tag_name":"laboratorio-voxel-escavavel","body":"commit "+"a".repeat(40),"assets":[{"name":"Clareira-Voxel-Lab-Windows.zip","browser_download_url":"https://github.com/clebertressi88/clareira-dos-goblins/releases/download/laboratorio-voxel-escavavel/Clareira-Voxel-Lab-Windows.zip","size":10000000,"digest":"sha256:"+"b".repeat(64)}]}
	if not updater.call("_parse_release",release) or game.get("pause_panel").visible:
		printerr("VOXEL FAIL: isolated updater/menu")
		quit(1)
		return
	var immutable: String="Clareira-Voxel-Lab-Windows-"+"a".repeat(40)+".zip"
	release["body"]="commit "+"a".repeat(40)+"; asset "+immutable+"."
	release["assets"].append({"name":immutable,"browser_download_url":"https://github.com/clebertressi88/clareira-dos-goblins/releases/download/laboratorio-voxel-escavavel/"+immutable,"size":12000000,"digest":"sha256:"+"c".repeat(64)})
	if not updater.call("_parse_release",release) or updater.get("asset_name")!=immutable or updater.get("asset_sha256")!="c".repeat(64):
		printerr("VOXEL FAIL: immutable updater asset")
		quit(1)
		return
	release["assets"].pop_back()
	if updater.call("_parse_release",release):
		printerr("VOXEL FAIL: immutable updater must not use mutable fallback")
		quit(1)
		return
	print("UPDATE ASSET OK: legacy and immutable; no unsafe fallback")
	release["tag_name"]="jogo-windows"
	if updater.call("_parse_release",release):
		printerr("VOXEL FAIL: wrong release")
		quit(1)
		return
	if game.call("scroll_slot",6,1)!=1 or game.call("scroll_slot",1,-1)!=6 or game.call("scroll_slot",2,1)!=3:
		printerr("VOXEL FAIL: hotbar scroll")
		quit(1)
		return
	var bar: Control = game.get("hotbar")
	if bar.get("amounts").size()!=6:
		printerr("VOXEL FAIL: six hotbar slots")
		quit(1)
		return
	var tex: ImageTexture = game.call("make_texture")
	var img := tex.get_image()
	if img.get_width()!=game.ATLAS_WIDTH or img.get_height()!=32 or img.get_pixel(128+8,15)!=img.get_pixel(32+8,15):
		printerr("VOXEL FAIL: high contrast grass cap")
		quit(1)
		return
	var edits: Dictionary=game.get("changes")
	for y in range(top+1,top+8):
		edits[Vector3i(0,y,0)]=3
	var spawn: Vector3=game.call("safe_spawn")
	var cell := Vector3i(floori(spawn.x),floori(spawn.y),floori(spawn.z))
	if game.call("block_at",cell)!=0 or game.call("block_at",cell+Vector3i.UP)!=0 or game.call("block_at",cell+Vector3i.DOWN)==0:
		printerr("VOXEL FAIL: safe spawn, teleport command, pond, trees")
		quit(1)
		return
	if game.call("execute_command","/tp 5 20 10")!="":
		printerr("VOXEL FAIL: teleport valid")
		quit(1)
		return
	var player_body: CharacterBody3D=game.get("player")
	var saved_pose: Array=game.call("player_pose_for_save")
	if saved_pose.size()!=5 or not is_equal_approx(float(saved_pose[0]),player_body.position.x):
		printerr("VOXEL FAIL: saving player pose")
		quit(1)
		return
	game.set("saved_player_position",player_body.position)
	var restored: Vector3=game.call("restored_player_position")
	if restored.distance_to(player_body.position)>.001 or game.call("position_is_clear",Vector3(0,-12,0)):
		printerr("VOXEL FAIL: restored player position")
		quit(1)
		return
	game.set("saved_player_position",Vector3.INF)
	if floori(player_body.position.x)!=5 or floori(player_body.position.y)!=20 or floori(player_body.position.z)!=10 or game.call("execute_command","/tp 0 -12 0")=="" or game.call("execute_command","/tp 500000 3 0")=="" or game.call("execute_command","/spawn")!="":
		printerr("VOXEL FAIL: teleport safe bounds")
		quit(1)
		return
	if game.call("execute_command","/tp goblin 7 20 11")!="" or floori(goblin.position.x)!=7 or floori(goblin.position.y)!=20 or game.call("execute_command","/tp goblin 7 -12 11")=="":
		printerr("VOXEL FAIL: goblin coordinate teleport")
		quit(1)
		return
	if game.call("execute_command","/tp goblin player")!="" or goblin.position.distance_to(player_body.position)>4.2:
		printerr("VOXEL FAIL: goblin teleport near player")
		quit(1)
		return
	game.call("goblin_reset")
	var shore: Vector3=game.call("find_goblin_shore",Vector3(-9.5,-1.0,-6.5))
	if not shore.is_finite() or game.call("in_water",shore):
		printerr("VOXEL FAIL: goblin swim exit")
		quit(1)
		return
	# Construct an elevated pool and dry bank in voxel data, outside the original lake.
	var raised_bank:=Vector3i(35,15,35)
	var raised_water:=raised_bank+Vector3i.RIGHT
	edits[raised_bank]=3
	var flood_cells: Dictionary=game.get("flooded")
	flood_cells[raised_water]=true
	var high_shore: Vector3=game.call("find_goblin_shore",Vector3(raised_water)+Vector3(.5,.15,.5))
	if not high_shore.is_finite() or high_shore.y<15.9:
		printerr("VOXEL FAIL: elevated pool swim exit")
		quit(1)
		return
	# Alternate shore and a connected water detour around a submerged obstacle.
	var opposite_bank:=raised_water+Vector3i.RIGHT
	edits[opposite_bank]=3
	var other_shore: Vector3=game.call("find_goblin_shore",Vector3(raised_water)+Vector3(.5,.15,.5),high_shore)
	if not other_shore.is_finite() or other_shore.distance_to(high_shore)<1.5:
		printerr("VOXEL FAIL: alternate dry bank selection")
		quit(1)
		return
	edits.erase(raised_bank)
	edits.erase(opposite_bank)
	flood_cells.erase(raised_water)
	var swim_base:=Vector3i(32,15,32)
	var swim_goal:=swim_base+Vector3i.RIGHT*2
	var wet_path: Array[Vector3i]=[swim_base,swim_base+Vector3i.BACK,swim_base+Vector3i(1,0,1),swim_base+Vector3i(2,0,1),swim_goal]
	for wet_cell: Vector3i in wet_path: flood_cells[wet_cell]=true
	edits[swim_base+Vector3i.RIGHT]=3
	var swim_waypoint: Vector3=game.call("goblin_swim_step",Vector3(swim_base)+Vector3(.5,.15,.5),Vector3(swim_goal)+Vector3(.5,.15,.5))
	if not swim_waypoint.is_finite() or floori(swim_waypoint.z)!=swim_base.z+1:
		printerr("VOXEL FAIL: connected water obstacle detour")
		quit(1)
		return
	for wet_cell: Vector3i in wet_path: flood_cells.erase(wet_cell)
	edits.erase(swim_base+Vector3i.RIGHT)
	# Isolated stair platform behind the goblin must not cause chasing to become random wandering.
	var platform:=Vector3i(28,20,28)
	edits[platform]=3
	edits[platform+Vector3i.LEFT]=3
	var prior_player_pos:=player_body.position
	goblin.position=Vector3(platform)+Vector3(.5,1.04,.5)
	player_body.position=goblin.position+Vector3(2,0,0)
	game.set("goblin_chasing",true)
	game.call("goblin_choose_destination")
	if Vector3(game.get("goblin_target")).distance_to(goblin.position)>.01:
		printerr("VOXEL FAIL: blocked chasing must not wander")
		quit(1)
		return
	# Mark the only available next step as blocked, ensure idle wander cannot retry immediately.
	game.set("goblin_chasing",false)
	game.set("goblin_target",Vector3(platform+Vector3i.LEFT)+Vector3(.5,1.04,.5))
	game.call("goblin_avoid_target")
	game.call("goblin_choose_destination")
	if Vector3(game.get("goblin_target")).distance_to(goblin.position)>.01:
		printerr("VOXEL FAIL: failed-step cooldown")
		quit(1)
		return
	player_body.position=prior_player_pos
	game.call("goblin_reset")
	game.set("goblin_chasing",false)
	edits.erase(platform)
	edits.erase(platform+Vector3i.LEFT)
	print("GOBLIN NAV OK: elevated pool and stable blocked pursuit")
	var shore_floor:=Vector3i(floori(shore.x),floori(shore.y-.08),floori(shore.z))
	var entry_water: Vector3=game.call("goblin_water_entry",shore_floor,Vector3(-9.5,-1.0,-6.5))
	if not entry_water.is_finite() or not game.call("in_water",entry_water):
		printerr("VOXEL FAIL: goblin water entry")
		quit(1)
		return
	if game.call("block_at",Vector3i(-10,0,-7))!=7 or not game.call("in_water",Vector3(-9.5,.2,-6.5)) or game.get("water_meshes").is_empty():
		printerr("VOXEL FAIL: lake")
		quit(1)
		return
	var tree_base := Vector3i(-6,int(game.call("height_at",-6,5))+1,5)
	if game.call("block_at",tree_base)!=5 or game.call("dig_block",tree_base)!=5 or not game.call("place_block",Vector3i(10,20,10),5):
		printerr("VOXEL FAIL: tree harvesting")
		quit(1)
		return
	var record: Dictionary=game.get("tree_records")[Vector2i(-6,5)]
	var leaf: Vector3i=record["leaves"][0]
	for trunk: Vector3i in record["trunks"]:
		game.call("dig_block",trunk)
	game.call("advance_decay",.65)
	if game.call("block_at",leaf)!=6:
		printerr("VOXEL FAIL: leaves decay too fast")
		quit(1)
		return
	game.call("advance_decay",.7)
	if game.call("block_at",leaf)!=0:
		printerr("VOXEL FAIL: gradual leaf decay")
		quit(1)
		return
	if game.call("execute_command","/tp 96 20 10")!="" or not chunks.has(Vector2i(6,0)) or chunks.has(Vector2i.ZERO) or game.call("block_at",stone)!=0 or game.call("block_at",Vector3i(96,-12,10))!=4:
		printerr("VOXEL FAIL: streaming and edits")
		quit(1)
		return
	var before_load:=chunks.size()
	game.call("stream_step",.016)
	if game.get("stream_job").is_empty() or chunks.size()!=before_load:
		printerr("VOXEL FAIL: sector not split into frames")
		quit(1)
		return
	for frame in range(15):
		if chunks.size()>before_load: break
		game.call("stream_step",.016)
	if chunks.size()!=before_load+1:
		printerr("VOXEL FAIL: streamed sector did not finish")
		quit(1)
		return
	if game.call("execute_command","/spawn")!="" or not chunks.has(Vector2i.ZERO) or game.call("block_at",stone)!=0:
		printerr("VOXEL FAIL: return and persistent edits")
		quit(1)
		return
	var opening := Vector3i(-5,0,-7)
	if game.call("dig_block",opening)==0 or game.call("block_at",opening)!=0:
		printerr("VOXEL FAIL: water must not instantly fill")
		quit(1)
		return
	for step in range(100):
		game.call("advance_water",.2)
		if game.call("block_at",opening)==7: break
	if game.call("block_at",opening)!=7 or float(game.call("surface_height",opening))>=.9:
		printerr("VOXEL FAIL: water reaches bank gradually and shallow")
		quit(1)
		return
	if not game.call("place_block",opening,3) or game.call("block_at",opening)!=3 or game.call("dig_block",opening)!=3 or game.call("block_at",opening)!=0:
		printerr("VOXEL FAIL: block displaces flowing water")
		quit(1)
		return
	for step in range(100):
		game.call("advance_water",.2)
		if game.call("block_at",opening)==7: break
	if game.call("block_at",opening)!=7:
		printerr("VOXEL FAIL: water returns gradually")
		quit(1)
		return
	for distance in game.get("target_levels").values():
		if int(distance)>6:
			printerr("VOXEL FAIL: flow range")
			quit(1)
			return
	var outlet:=opening+Vector3i.RIGHT
	if game.call("block_at",outlet) not in [0,7]: game.call("dig_block",outlet)
	for step in range(100):
		game.call("advance_water",.2)
		if game.call("block_at",outlet)==7: break
	if game.call("block_at",outlet)!=7:
		printerr("VOXEL FAIL: outlet did not fill")
		quit(1)
		return
	var old_height:=float(game.call("surface_height",outlet))
	if not game.call("place_block",opening,3) or game.call("block_at",outlet)!=7:
		printerr("VOXEL FAIL: water disappeared instantly when blocked")
		quit(1)
		return
	game.call("advance_water",.2)
	if game.call("block_at",outlet)!=7 or float(game.call("surface_height",outlet))>=old_height:
		printerr("VOXEL FAIL: water does not lower")
		quit(1)
		return
	for step in range(100):
		game.call("advance_water",.2)
		if game.call("block_at",outlet)==0: break
	if game.call("block_at",outlet)!=0:
		printerr("VOXEL FAIL: water did not drain")
		quit(1)
		return
	var construction := Vector2i(12,12)
	var cb:=int(game.call("height_at",12,12))+1
	edits[Vector3i(12,cb,12)]=3
	game.call("add_tree",construction)
	if game.get("tree_records").has(construction) or not game.get("suppressed_trees").has(construction) or game.call("block_at",Vector3i(12,cb,12))!=3:
		printerr("VOXEL FAIL: protect player construction")
		quit(1)
		return
	game.get("grass_queue").clear()
	game.get("grass_marked").clear()
	game.set("grass_timer",0.0)
	game.set("grass_count",2)
	game.set("dirt_count",1)
	var g:=Vector3i(20,20,20)
	var d:=g+Vector3i.RIGHT
	if not game.call("place_block",g,1) or not game.call("place_block",d,2):
		printerr("VOXEL FAIL: grass setup")
		quit(1)
		return
	game.call("advance_grass",1.0)
	if game.call("block_at",d)!=2:
		printerr("VOXEL FAIL: instant grass spread")
		quit(1)
		return
	game.call("advance_grass",2.1)
	if game.call("block_at",d)!=1 or not game.call("place_block",g+Vector3i.UP,1) or game.call("block_at",g)!=2:
		printerr("VOXEL FAIL: spreading or covered grass")
		quit(1)
		return
	if game.call("fall_damage",2.5)!=0 or game.call("fall_damage",3.0)!=0 or game.call("fall_damage",5.0)!=20:
		printerr("VOXEL FAIL: fall damage values")
		quit(1)
		return
	game.set("health",100)
	player_body.position=Vector3(4.5,float(game.call("height_at",4,4))+7.05,4.5)
	player_body.velocity=Vector3.ZERO
	game.set("fall_tracking",false)
	for frame in range(150):
		await physics_frame
		if player_body.is_on_floor() and int(game.get("health"))<100: break
	if int(game.get("health"))>=100 or int(game.get("health"))<=0 or int(bar.get("health"))!=int(game.get("health")) or bar.get("atlas")==null:
		printerr("VOXEL FAIL: physical fall damage")
		quit(1)
		return
	game.call("apply_damage",100)
	if int(game.get("health"))!=100 or player_body.position.y<float(-12):
		printerr("VOXEL FAIL: recover after death")
		quit(1)
		return
	if game.call("swim_vertical_target",false,false)!=-2.0 or game.call("swim_vertical_target",false,true)!=-4.0 or game.call("swim_vertical_target",true,true)!=2.8:
		printerr("VOXEL FAIL: swim controls")
		quit(1)
		return
	edits[Vector3i(50,20,50)]=3
	var stopped: Vector3=game.call("safe_edge_velocity",Vector3(51.1,21.05,50.5),Vector3(2,0,0),.1)
	var allowed: Vector3=game.call("safe_edge_velocity",Vector3(50.95,21.05,50.5),Vector3(2,0,0),.1)
	var lean: Vector3=game.call("edge_lean_for",Vector3(51.1,21.05,50.5),Vector3.RIGHT)
	if not game.call("has_edge_support",Vector3(51.1,21.05,51.1)) or game.call("has_edge_support",Vector3(51.2,21.05,51.2)):
		printerr("VOXEL FAIL: safe diagonal corner")
		quit(1)
		return
	if absf(stopped.x)>.001 or allowed.x<1.9 or lean.x<.2 or not game.call("crossed_water",Vector3(-9.5,20,-6.5),Vector3(-9.5,-2.5,-6.5)):
		printerr("VOXEL FAIL: edge safety or water cushioning")
		quit(1)
		return
	if game.call("solid_at",Vector3i(-10,int(game.call("height_at",-10,-7)),-7))!=2:
		printerr("VOXEL FAIL: underwater grass")
		quit(1)
		return
	game.set("stone_count",2)
	player_body.position=Vector3(51.1,20.96,50.5)
	game.set("airborne_support_placed",false)
	# Four centimetres into the block is no longer floor contact. The
	# placement guard must reject it without consuming stock, then permit a
	# real bridge when the capsule feet are above the top.
	if game.call("place_block",Vector3i(51,20,50),3) or int(game.get("stone_count"))!=2:
		printerr("VOXEL FAIL: bridge allowed overlap or consumed stock")
		quit(1)
		return
	player_body.position=Vector3(51.1,21.001,50.5)
	if not game.call("place_block",Vector3i(51,20,50),3) or game.call("place_block",Vector3i(51,21,50),3):
		printerr("VOXEL FAIL: bridge placement at feet / body obstruction")
		quit(1)
		return
	player_body.position=Vector3(52.5,20.86,50.5)
	if game.call("place_block",Vector3i(52,20,50),3):
		printerr("VOXEL FAIL: block overlaps airborne feet")
		quit(1)
		return
	print("EDGE AND JUMP OK: normal bridge preserved, foot overlap rejected")
	game.call("apply_damage",100)
	if int(game.get("stone_count"))!=1:
		printerr("VOXEL FAIL: inventory lost on death")
		quit(1)
		return
	var apple_cell:=Vector3i(4,int(game.call("height_at",4,4))+1,4)
	var apple_id:=int(game.get("next_apple_id"))
	game.call("drop_apple",apple_cell)
	player_body.position=game.get("apple_drops")[apple_id]
	var old_apples:=int(game.get("apple_count"))
	game.call("update_apples",.01)
	if int(game.get("apple_count"))<=old_apples:
		printerr("VOXEL FAIL: apple pickup")
		quit(1)
		return
	game.set("health",50)
	game.set("hunger",65.0)
	if not game.call("eat_apple") or int(game.get("health"))!=50 or float(game.get("hunger"))!=90.0:
		printerr("VOXEL FAIL: apple nutrition without instant healing")
		quit(1)
		return
	var drop_id:=int(game.get("next_apple_id"))
	game.set("selected",3)
	game.set("stone_count",3)
	if not game.call("assign_slot",3,3):
		printerr("VOXEL FAIL: move stone to physical hotbar")
		quit(1)
		return
	if not game.call("drop_selected") or int(game.get("stone_count"))!=2 or int(game.get("drop_kinds")[drop_id])!=3:
		printerr("VOXEL FAIL: dropping one block")
		quit(1)
		return
	player_body.position=game.get("apple_drops")[drop_id]
	game.call("update_apples",.01)
	if int(game.get("stone_count"))!=2:
		printerr("VOXEL FAIL: immediate pickup of dropped item")
		quit(1)
		return
	game.get("drop_lifetime")[drop_id]=.01
	game.call("update_apples",.02)
	if game.get("apple_drops").has(drop_id):
		printerr("VOXEL FAIL: dropped item expiration")
		quit(1)
		return
	if game.get("sprout_mesh").get_surface_count()!=1:
		printerr("VOXEL FAIL: sapling mesh")
		quit(1)
		return
	var sprout_cell:=Vector3i(12,12,12)
	edits[sprout_cell+Vector3i.DOWN]=2
	game.set("sapling_count",1)
	game.call("refresh_inventory")
	var grid: GridContainer=game.get("inventory_items")
	if grid.columns!=5 or grid.get_child_count()!=20 or grid.get_child(0).get_child_count()!=1:
		printerr("VOXEL FAIL: circular inventory grid, sapling mesh, item dropping and expiry")
		quit(1)
		return
	var drag_position:=Vector2((bar.size.x-468.0)/2.0+39.0+78.0*5.0,96.0)
	game.call("set_inventory",true,false)
	if not game.call("_hotbar_accept_drop",drag_position,{"inventory_item":9}):
		printerr("VOXEL FAIL: hotbar drag target")
		quit(1)
		return
	game.call("_hotbar_receive_drop",drag_position,{"inventory_item":9,"inventory_amount":1})
	game.call("set_inventory",false)
	if game.call("selected_material")!=9 or int(game.get("sapling_count"))!=1:
		printerr("VOXEL FAIL: inventory drag preserves stock")
		quit(1)
		return
	var preserved_apples:=int(game.get("apple_count"))
	if not game.call("assign_slot",6,9) or game.call("selected_material")!=9 or int(game.get("apple_count"))!=preserved_apples:
		printerr("VOXEL FAIL: assign inventory slot")
		quit(1)
		return
	if not game.call("plant_sapling",sprout_cell) or int(game.get("sapling_count"))!=0:
		printerr("VOXEL FAIL: plant sapling")
		quit(1)
		return
	game.call("advance_plantings",.01)
	var planted_visual: Node3D=game.get("sapling_nodes")[sprout_cell]
	if planted_visual.get_child_count()!=1 or not game.call("break_sapling",sprout_cell) or int(game.get("sapling_count"))!=1 or game.call("block_at",sprout_cell+Vector3i.DOWN)!=2:
		printerr("VOXEL FAIL: sapling selection and break without soil damage")
		quit(1)
		return
	if not game.call("plant_sapling",sprout_cell):
		printerr("VOXEL FAIL: replant recovered sapling")
		quit(1)
		return
	game.call("advance_plantings",26.0)
	if game.call("block_at",sprout_cell)!=5 or not game.get("planted_origins").has(Vector2i(12,12)):
		printerr("VOXEL FAIL: grow planted tree")
		quit(1)
		return
	var planted_record: Dictionary=game.get("tree_records")[Vector2i(12,12)]
	var live_leaf: Vector3i=planted_record["leaves"][0]
	game.get("decay_queue").clear()
	game.get("decay_marked").clear()
	game.get("decay_groups").clear()
	game.get("decay_order").clear()
	game.set("decay_cursor",0)
	game.call("_queue_decay_cell",Vector2i(12,12),live_leaf)
	game.call("advance_decay",1.4)
	if game.call("block_at",live_leaf)!=6 or not game.call("tree_has_live_trunk",Vector2i(12,12)):
		printerr("VOXEL FAIL: stale leaf queue damaged living planted tree")
		quit(1)
		return
	print("TREE OK: live planted canopy protected from stale decay")
	var drop_cell:=Vector3i(20,int(game.call("height_at",20,20))+1,20)
	var stack_id:=int(game.get("next_apple_id"))
	game.call("drop_item",drop_cell,3)
	game.call("drop_item",drop_cell,3)
	var next_cell:=Vector3i(22,int(game.call("height_at",22,20))+1,20)
	game.call("drop_item",next_cell,3)
	game.call("update_apples",.4)
	if int(game.call("drop_amount",stack_id))!=2 or game.get("apple_drops").has(stack_id+1) or not game.get("apple_drops").has(stack_id+2):
		printerr("VOXEL FAIL: drop stacks by ground block")
		quit(1)
		return
	var before_stack:=int(game.get("stone_count"))
	player_body.position=game.get("apple_drops")[stack_id]
	game.call("update_apples",.01)
	if int(game.get("stone_count"))!=before_stack+2 or game.get("apple_drops").has(stack_id) or not game.get("apple_drops").has(stack_id+2):
		printerr("VOXEL FAIL: entire stack pickup")
		quit(1)
		return
	print("DROP OK: same-block stack and total pickup")
	game.set("wood_count",1)
	game.set("plank_count",0)
	game.set("stick_count",0)
	if not game.call("craft_recipe",10) or int(game.get("wood_count"))!=0 or int(game.get("plank_count"))!=4:
		printerr("VOXEL FAIL: craft planks")
		quit(1)
		return
	if not game.call("craft_recipe",11) or int(game.get("plank_count"))!=2 or int(game.get("stick_count"))!=4 or game.call("craft_recipe",10):
		printerr("VOXEL FAIL: craft sticks / no free items")
		quit(1)
		return
	var plank_cell:=Vector3i(24,20,20)
	if not game.call("place_block",plank_cell,10) or game.call("block_at",plank_cell)!=10 or game.call("dig_block",plank_cell)!=10 or int(game.get("plank_count"))!=2:
		printerr("VOXEL FAIL: wooden plank building")
		quit(1)
		return
	game.set("selected",2)
	if not game.call("select_block_kind",10) or game.call("selected_material")!=10 or int(game.get("plank_count"))!=2 or game.call("select_block_kind",4):
		printerr("VOXEL FAIL: pick aimed block and no creative items")
		quit(1)
		return
	print("CRAFT OK: planks, sticks and plank construction; pick block")
	game.set("plank_count",3)
	if not game.call("craft_recipe",12) or int(game.get("bucket_count"))!=1:
		printerr("VOXEL FAIL: craft bucket")
		quit(1)
		return
	if not game.call("collect_water",Vector3i(-10,0,-7)) or int(game.get("water_bucket_count"))!=1:
		printerr("VOXEL FAIL: collect source water")
		quit(1)
		return
	var relocated_water:=Vector3i(25,20,25)
	if not game.call("place_water",relocated_water) or not game.get("water_target").has(relocated_water) or int(game.get("bucket_count"))!=1 or int(game.get("water_bucket_count"))!=0:
		printerr("VOXEL FAIL: place movable water source")
		quit(1)
		return
	game.set("water_bucket_count",1)
	var source_count: int=game.get("custom_water_sources").size()
	if not game.call("place_water",relocated_water) or int(game.get("water_bucket_count"))!=0 or game.get("custom_water_sources").size()!=source_count:
		printerr("VOXEL FAIL: pouring into existing water source")
		quit(1)
		return
	game.set("stone_count",1)
	if not game.call("place_block",relocated_water,3) or game.get("custom_water_sources").has(relocated_water) or game.call("dig_block",relocated_water)!=3 or game.get("water_target").has(relocated_water):
		printerr("VOXEL FAIL: covered isolated source must not reappear")
		quit(1)
		return
	print("BUCKET OK: manufacture, collect, place, pour and displaced source")
	game.call("goblin_reset")
	game.get("club_durability").clear()
	for id in game.get("drop_kinds").keys():
		if int(game.get("drop_kinds")[id])==14: game.call("remove_drop",id)
	var club_id:=int(game.get("next_apple_id"))
	if game.call("drop_goblin_club",.10) or not game.call("drop_goblin_club",.099):
		printerr("VOXEL FAIL: 10 percent club drop")
		quit(1)
		return
	var durability:=int(game.get("drop_club_durability")[club_id])
	if durability<10 or durability>35:
		printerr("VOXEL FAIL: random worn club")
		quit(1)
		return
	player_body.position=game.get("apple_drops")[club_id]
	game.call("update_apples",.2)
	if not game.call("assign_slot",1,14) or not game.call("player_attack_goblin") or int(game.get("goblin_health"))!=70 or int(game.get("club_durability")[0])!=durability-1:
		printerr("VOXEL FAIL: club pickup, swing and durability")
		quit(1)
		return
	print("CLUB OK: 10% drop, worn durability, equipped damage")
	game.set("plank_count",6)
	game.set("stick_count",1)
	game.call("build_craft_grid",false)
	var cells: Array=game.get("craft_cells")
	for i in range(4): cells[i]=10
	if game.call("craft_grid_result")!=Vector2i(15,1):
		printerr("VOXEL FAIL: 2x2 workbench recipe")
		quit(1)
		return
	game.call("take_craft_result")
	if int(game.get("workbench_count"))!=1 or int(game.get("plank_count"))!=2:
		printerr("VOXEL FAIL: workbench ingredients")
		quit(1)
		return
	var bench_cell:=Vector3i(26,20,20)
	if not game.call("place_block",bench_cell,15) or game.call("block_at",bench_cell)!=15 or game.call("dig_block",bench_cell)!=15:
		printerr("VOXEL FAIL: place and recover workbench")
		quit(1)
		return
	game.call("build_craft_grid",true)
	cells=game.get("craft_cells")
	cells[1]=10
	cells[4]=10
	cells[7]=11
	if game.call("craft_grid_result")!=Vector2i(16,1):
		printerr("VOXEL FAIL: 3x3 wood sword recipe")
		quit(1)
		return
	game.call("take_craft_result")
	if int(game.call("stock",16))!=1 or int(game.get("plank_count"))!=0 or int(game.get("stick_count"))!=0:
		printerr("VOXEL FAIL: craft sword")
		quit(1)
		return
	print("WORKBENCH OK: circular 2x2, placeable bench and 3x3 sword recipe")
	game.set("plank_count",3)
	var previous_bucket_count: int=game.get("bucket_count")
	cells=game.get("craft_cells")
	cells[3]=10
	cells[4]=10
	cells[5]=10
	if game.call("craft_grid_result")!=Vector2i(48,6):
		printerr("VOXEL FAIL: straight plank row should craft slabs, not bucket")
		quit(1)
		return
	cells[4]=0
	cells[7]=10
	if game.call("craft_grid_result")!=Vector2i(12,1):
		printerr("VOXEL FAIL: 3x3 V bucket recipe")
		quit(1)
		return
	game.call("take_craft_result")
	if int(game.get("bucket_count"))!=previous_bucket_count+1 or int(game.get("plank_count"))!=0:
		printerr("VOXEL FAIL: V bucket ingredients")
		quit(1)
		return
	print("BUCKET V OK: screenshot pattern and three planks consumed")
	var line_left:=Vector3i(30,20,30)
	var line_middle:=line_left+Vector3i.RIGHT
	var line_right:=line_middle+Vector3i.RIGHT
	for pos in [line_left,line_middle,line_right]: edits[pos+Vector3i.DOWN]=3
	game.set("water_bucket_count",2)
	if not game.call("place_water",line_left) or not game.call("place_water",line_right) or not game.get("renewable_water_sources").has(line_middle):
		printerr("VOXEL FAIL: three-block renewable water")
		quit(1)
		return
	game.call("recompute_water",{},true)
	game.set("bucket_count",2)
	if not game.call("collect_water",line_middle) or not game.call("collect_water",line_middle) or int(game.get("water_bucket_count"))!=2:
		printerr("VOXEL FAIL: repeatedly collect renewable source")
		quit(1)
		return
	var corner:=Vector3i(40,20,40)
	for x in range(2):
		for z in range(2): edits[corner+Vector3i(x,-1,z)]=3
	if not game.call("place_water",corner) or not game.call("place_water",corner+Vector3i(1,0,1)) or not game.get("renewable_water_sources").has(corner+Vector3i.RIGHT) or not game.get("renewable_water_sources").has(corner+Vector3i.BACK):
		printerr("VOXEL FAIL: 2x2 diagonal renewable water")
		quit(1)
		return
	print("WATER SOURCE OK: 1x3, 2x2 and repeat collection")
	game.set("plank_count",20)
	game.set("stone_count",20)
	game.set("stick_count",20)
	game.call("build_craft_grid",true)
	cells=game.get("craft_cells")
	cells[0]=10
	cells[1]=10
	cells[2]=10
	cells[4]=11
	cells[7]=11
	if game.call("craft_grid_result")!=Vector2i(17,1):
		printerr("VOXEL FAIL: wooden pick recipe")
		quit(1)
		return
	game.call("take_craft_result")
	if int(game.call("stock",17))!=1 or int(game.get("plank_count"))!=17 or int(game.get("stick_count"))!=18:
		printerr("VOXEL FAIL: pick ingredients")
		quit(1)
		return
	cells[0]=3
	cells[1]=3
	cells[3]=3
	cells[4]=11
	cells[7]=11
	if game.call("craft_grid_result")!=Vector2i(20,1):
		printerr("VOXEL FAIL: stone axe recipe")
		quit(1)
		return
	game.call("take_craft_result")
	cells[1]=3
	cells[4]=11
	cells[7]=11
	if game.call("craft_grid_result")!=Vector2i(22,1):
		printerr("VOXEL FAIL: stone shovel recipe")
		quit(1)
		return
	game.call("take_craft_result")
	cells[1]=3
	cells[4]=3
	cells[7]=11
	if game.call("craft_grid_result")!=Vector2i(23,1):
		printerr("VOXEL FAIL: stone sword recipe")
		quit(1)
		return
	game.call("take_craft_result")
	if float(game.call("mining_seconds",3,17))>=float(game.call("mining_seconds",3,1)) or float(game.call("mining_seconds",5,20))>=float(game.call("mining_seconds",5,1)) or float(game.call("mining_seconds",2,22))>=float(game.call("mining_seconds",2,1)):
		printerr("VOXEL FAIL: proper tools speed mining")
		quit(1)
		return
	if int(game.call("tool_remaining",17))!=30 or int(game.call("tool_remaining",23))!=90:
		printerr("VOXEL FAIL: tool durability")
		quit(1)
		return
	game.call("wear_tool",17)
	if int(game.call("tool_remaining",17))!=29:
		printerr("VOXEL FAIL: tool wear")
		quit(1)
		return
	var tool_mesh: ArrayMesh=game.get("dropped_tool_meshes")[17]
	if tool_mesh.get_surface_count()!=1:
		printerr("VOXEL FAIL: pick model")
		quit(1)
		return
	print("TOOLS OK: workbench recipes, speed, wear, models")
	game.set("plank_count",20)
	game.set("stick_count",20)
	game.call("build_craft_grid",true)
	cells=game.get("craft_cells")
	for i in [0,1,3,4,6,7]: cells[i]=10
	if game.call("craft_grid_result")!=Vector2i(24,1):
		printerr("VOXEL FAIL: wooden door recipe")
		quit(1)
		return
	game.call("take_craft_result")
	var door_cell:=Vector3i(72,20,72)
	edits[door_cell+Vector3i.DOWN]=3
	if not game.call("place_block",door_cell,24) or int(game.call("block_at",door_cell+Vector3i.UP))!=33 or not game.call("toggle_structure",door_cell) or int(game.call("block_at",door_cell+Vector3i.UP))!=34 or not game.call("toggle_structure",door_cell+Vector3i.UP) or int(game.call("dig_block",door_cell+Vector3i.UP))!=24 or int(game.call("block_at",door_cell))!=0:
		printerr("VOXEL FAIL: place, toggle and recover two-cell door")
		quit(1)
		return
	for i in [0,2,3,4,5,6,8]: cells[i]=11
	if game.call("craft_grid_result")!=Vector2i(29,3):
		printerr("VOXEL FAIL: ladder recipe")
		quit(1)
		return
	game.call("take_craft_result")
	if int(game.call("stock",29))!=3:
		printerr("VOXEL FAIL: ladder stock")
		quit(1)
		return
	print("STRUCTURES OK: door toggles and recovers, ladder recipe")
	var storage_cell:=Vector3i(74,20,72)
	game.call("change_stock",30,1)
	if not game.call("place_block",storage_cell,30):
		printerr("VOXEL FAIL: place chest")
		quit(1)
		return
	game.set("stone_count",10)
	if int(game.call("chest_transfer",storage_cell,3,true,7))!=7 or int(game.get("stone_count"))!=3 or int(game.call("chest_transfer",storage_cell,3,false,7))!=7 or int(game.get("stone_count"))!=10:
		printerr("VOXEL FAIL: chest stores and retrieves without destruction")
		quit(1)
		return
	if int(game.call("chest_transfer",storage_cell,17,true,1))!=1 or int(game.call("stock",17))!=0 or int(game.call("chest_transfer",storage_cell,17,false,1))!=1 or int(game.call("tool_remaining",17))!=29:
		printerr("VOXEL FAIL: chest preserves tool durability")
		quit(1)
		return
	var furnace_cell:=Vector3i(76,20,72)
	game.call("change_stock",31,1)
	game.set("wood_count",2)
	game.set("plank_count",2)
	if not game.call("place_block",furnace_cell,31) or not game.call("furnace_start",furnace_cell,5,10) or game.call("furnace_take",furnace_cell) or int(game.call("dig_block",furnace_cell))!=0:
		printerr("VOXEL FAIL: furnace start, no early collection")
		quit(1)
		return
	game.call("advance_furnaces",5.0)
	if not game.call("furnace_take",furnace_cell) or int(game.call("stock",36))!=1 or int(game.get("wood_count"))!=1 or int(game.get("plank_count"))!=1:
		printerr("VOXEL FAIL: furnace consumes input and fuel, yields charcoal")
		quit(1)
		return
	print("FURNACE CHEST OK: storage, durability and timed charcoal production")
	var indexed_flood_cells: Dictionary=game.get("flooded")
	var indexed_cells: Dictionary=game.get("flooded_by_sector")
	var indexed_count: int=0
	for key: Vector2i in indexed_cells:
		var cells_in_sector: Dictionary=indexed_cells[key]
		for indexed_water_cell: Vector3i in cells_in_sector:
			if not indexed_flood_cells.has(indexed_water_cell) or game.call("sector_at",indexed_water_cell)!=key:
				printerr("VOXEL FAIL: water sector index mismatch")
				quit(1)
				return
			indexed_count+=1
	if indexed_count!=indexed_flood_cells.size():
		printerr("VOXEL FAIL: water sector index incomplete")
		quit(1)
		return
	print("STREAM OPTIMIZATION OK: adaptive slices and exact water sector index")
	var empty_mesh: ArrayMesh=game.get("dropped_bucket_mesh")
	var full_mesh: ArrayMesh=game.get("dropped_full_bucket_mesh")
	if empty_mesh.get_surface_count()!=1 or full_mesh.get_surface_count()!=1 or full_mesh.surface_get_array_len(0)<=empty_mesh.surface_get_array_len(0):
		printerr("VOXEL FAIL: empty and full bucket models")
		quit(1)
		return
	game.call("reset_survival")
	game.set("health",100)
	game.call("advance_survival",6.0,true,false,false)
	if absf(float(game.get("oxygen"))-60.0)>.01:
		printerr("VOXEL FAIL: oxygen drains under water")
		quit(1)
		return
	game.set("oxygen",0.0)
	game.call("advance_survival",1.0,true,false,false)
	if int(game.get("health"))!=90:
		printerr("VOXEL FAIL: drowning damage")
		quit(1)
		return
	game.call("advance_survival",4.0,false,true,true)
	if float(game.get("oxygen"))!=100.0 or float(game.get("hunger"))>=98.3:
		printerr("VOXEL FAIL: breathing recovery and hunger drain")
		quit(1)
		return
	game.set("health",100)
	game.set("hunger",50.0)
	game.set("apple_count",1)
	if not game.call("eat_apple") or float(game.get("hunger"))!=75.0 or int(game.get("apple_count"))!=0:
		printerr("VOXEL FAIL: eat when full health but hungry")
		quit(1)
		return
	game.set("hunger",0.0)
	game.call("advance_survival",5.0,false,false,false)
	if int(game.get("health"))!=95:
		printerr("VOXEL FAIL: starvation damage")
		quit(1)
		return
	game.call("apply_damage",100,"Teste")
	if float(game.get("oxygen"))!=100.0 or float(game.get("hunger"))!=100.0:
		printerr("VOXEL FAIL: survival reset after death")
		quit(1)
		return
	print("SURVIVAL OK: oxygen, drowning, hunger, food and respawn")
	var cave_cells:=0
	var coal_cell:=Vector3i.ZERO
	var iron_cell:=Vector3i.ZERO
	for x in range(64,100):
		for z in range(64,100):
			for y in range(-11,-2):
				var cell_test:=Vector3i(x,y,z)
				var kind_test: int=game.call("solid_at",cell_test)
				if kind_test==0 and y<=-7: cave_cells+=1
				if kind_test==40: coal_cell=cell_test
				if kind_test==41: iron_cell=cell_test
	if cave_cells<30 or coal_cell==Vector3i.ZERO or iron_cell==Vector3i.ZERO or game.call("solid_at",Vector3i(64,-12,64))!=4:
		printerr("VOXEL FAIL: deep cavern and mineral generation")
		quit(1)
		return
	var coal_before: int=game.call("stock",40)
	var iron_before: int=game.call("stock",41)
	if game.call("dig_block",coal_cell)!=40 or game.call("dig_block",iron_cell)!=41 or game.call("stock",40)!=coal_before+1 or game.call("stock",41)!=iron_before+1:
		printerr("VOXEL FAIL: harvest mines")
		quit(1)
		return
	if not game.call("assign_slot",1,40) or not game.call("place_block",Vector3i(91,20,91),40) or game.call("block_at",Vector3i(91,20,91))!=40 or game.call("stock",40)!=coal_before:
		printerr("VOXEL FAIL: ore hotbar and replacement")
		quit(1)
		return
	print("CAVERN OK: remote chambers, mineable coal and iron, bedrock preserved")
	# Independent fixtures: store previous section inventory before exercising the next.
	for kind:int in game.inventory_kinds():
		if game.durable_item(kind):game.equipment_items(kind).clear()
		elif game.stock(kind)>0:game.change_stock(kind,-game.stock(kind))
	game.slot_items.fill(game.AIR)
	game.slot_amounts.fill(0)
	var crop_cell:=Vector3i(2,20,2)
	edits[crop_cell+Vector3i.DOWN]=75
	game.set("seed_count",1)
	game.set("carrot_count",0)
	if not game.call("plant_seed",crop_cell) or int(game.get("seed_count"))!=0 or game.call("plant_seed",crop_cell):
		printerr("VOXEL FAIL: plant seed consumes inventory")
		quit(1)
		return
	game.call("advance_crops",41.0)
	if float(game.get("crop_growth").get(crop_cell,0.0))<40.0 or not game.call("harvest_crop",crop_cell) or int(game.get("seed_count"))!=2 or int(game.get("carrot_count"))!=1:
		printerr("VOXEL FAIL: crop growth/harvest")
		quit(1)
		return
	game.set("hunger",60.0)
	game.set("health",88)
	if not game.call("eat_carrot") or int(game.get("carrot_count"))!=0 or float(game.get("hunger"))!=80.0 or int(game.get("health"))!=88:
		printerr("VOXEL FAIL: carrot nutrition")
		quit(1)
		return
	print("CROP OK: seed planting, growth, harvest, nutrition")
	game.get("farm_stock").clear()
	var wheat_cell:=crop_cell+Vector3i.LEFT
	var potato_cell:=crop_cell+Vector3i.RIGHT
	edits[wheat_cell+Vector3i.DOWN]=75
	edits[potato_cell+Vector3i.DOWN]=75
	game.call("change_stock",58,1)
	game.call("change_stock",60,1)
	if not game.call("plant_seed",wheat_cell,58) or not game.call("plant_seed",potato_cell,60) or game.call("plant_seed",wheat_cell,58):
		printerr("VOXEL FAIL: new crop seed planting")
		quit(1)
		return
	var watering_cell:=wheat_cell+Vector3i(0,-1,-2)
	game.get("flooded")[watering_cell]=true
	game.call("advance_crops",20.0)
	if float(game.get("crop_growth").get(wheat_cell,0.0))!=40.0 or float(game.get("crop_growth").get(potato_cell,0.0))!=20.0:
		printerr("VOXEL FAIL: crop hydration distance and speed")
		quit(1)
		return
	game.get("flooded").erase(watering_cell)
	if game.get("crop_nodes")[wheat_cell].mesh==game.get("crop_nodes")[potato_cell].mesh:
		printerr("VOXEL FAIL: crop species share generic mesh")
		quit(1)
		return
	if not game.call("harvest_crop",wheat_cell) or int(game.call("stock",58)) not in [1,2] or int(game.call("stock",59))!=1 or not game.call("harvest_crop",potato_cell) or int(game.call("stock",60))!=1 or int(game.call("stock",61))!=0:
		printerr("VOXEL FAIL: correct crop species/immature yields")
		quit(1)
		return
	if not game.call("plant_seed",potato_cell,60):
		printerr("VOXEL FAIL: potato replant")
		quit(1)
		return
	game.call("advance_crops",40.0)
	if not game.call("harvest_crop",potato_cell) or int(game.call("stock",60))!=2 or int(game.call("stock",61))!=1:
		printerr("VOXEL FAIL: mature potato harvest")
		quit(1)
		return
	game.call("change_stock",59,2)
	game.call("set_inventory",true,true)
	for i in range(3): game.call("_craft_drop",Vector2.ZERO,{"inventory_item":59},i)
	if game.call("craft_grid_result")!=Vector2i(62,1):
		printerr("VOXEL FAIL: bread crafting")
		quit(1)
		return
	game.call("take_craft_result")
	game.call("set_inventory",false)
	game.set("hunger",40.0)
	game.set("health",60)
	if not game.call("eat_crop_food",61) or not game.call("eat_crop_food",62) or float(game.get("hunger"))!=86.0 or int(game.get("health"))!=60:
		printerr("VOXEL FAIL: potato and bread nutrition")
		quit(1)
		return
	for seed: int in [58,60]:
		var candidate:=Vector3i(-99999,-11,-99999)
		var offset:=Vector3i(89,3,19) if seed==58 else Vector3i(-57,7,41)
		var modulus:=7 if seed==58 else 9
		for x in range(64,85):
			for z in range(64,85):
				var p:=Vector3i(x,int(game.call("height_at",x,z)),z)
				if int(game.call("block_at",p))==1 and not edits.has(p) and absi(hash(p+offset))%modulus==0:
					candidate=p
					break
			if candidate.x!=-99999: break
		var before_seed:=int(game.call("stock",seed))
		if candidate.x==-99999 or int(game.call("dig_block",candidate))!=1 or int(game.call("stock",seed))!=before_seed:
			printerr("VOXEL FAIL: mining natural grass must not produce seeds ",seed)
			quit(1)
			return
	print("CROP VARIETIES OK: wheat, potato, irrigation, species, bread recipe, nutrition")
	var fall_owner:=Vector2i(8,6)
	var tree_fall: Dictionary=game.get("tree_records")[fall_owner]
	var fall_cells: Array=tree_fall["trunks"]
	var fall_base: Vector3i=fall_cells[0]
	var fall_drop_before: int=game.get("next_apple_id")
	if game.call("player_dig_block",fall_base)!=5 or game.call("tree_has_live_trunk",fall_owner):
		printerr("VOXEL FAIL: player bottom cut fells tree")
		quit(1)
		return
	if game.get("falling_trees").size()!=1 or int(game.get("next_apple_id"))<=fall_drop_before:
		printerr("VOXEL FAIL: falling tree mesh and wood drops")
		quit(1)
		return
	game.call("advance_falling_trees",1.0)
	if not game.get("falling_trees").is_empty():
		printerr("VOXEL FAIL: falling tree cleanup")
		quit(1)
		return
	print("TREE FALL OK: natural base cut, visual fall, timber loot and cleanup")
	game.set("coal_ore_count",1)
	game.set("iron_ore_count",1)
	game.set("iron_ingot_count",0)
	if not game.call("furnace_start",furnace_cell,41,40) or int(game.call("stock",40))!=0 or int(game.call("stock",41))!=0 or game.call("furnace_take",furnace_cell):
		printerr("VOXEL FAIL: coal fuel and iron ore smelting")
		quit(1)
		return
	game.call("advance_furnaces",5.0)
	if not game.call("furnace_take",furnace_cell) or int(game.call("stock",43))!=1 or not game.call("assign_slot",1,43):
		printerr("VOXEL FAIL: iron ingot collection and inventory")
		quit(1)
		return
	print("IRON OK: coal fuel, ore smelting, ingot inventory")
	var manager: Node3D=game.get("mob_manager")
	if not is_instance_valid(manager):
		printerr("VOXEL FAIL: creature manager")
		quit(1)
		return
	for id: int in manager.get("creatures").keys(): manager.call("remove_creature",id)
	var rabbit: CharacterBody3D=manager.call("create_creature","rabbit",Vector3(17.5,20.0,17.5))
	var wolf: CharacterBody3D=manager.call("create_creature","wolf",Vector3(33.5,20.0,17.5))
	if rabbit==null or wolf==null or not String(manager.call("target_name",rabbit)).begins_with("Coelho 30") or not String(manager.call("target_name",wolf)).begins_with("Lobo 70") or not manager.call("occupies",Vector3i(17,20,17)):
		printerr("VOXEL FAIL: passive/hostile model population")
		quit(1)
		return
	game.set("stone_count",1)
	if game.call("place_block",Vector3i(17,20,17),3) or manager.call("create_creature","wolf",Vector3(18.5,20.0,18.5))!=null:
		printerr("VOXEL FAIL: creature placement protection and sector cap")
		quit(1)
		return
	manager.call("create_creature","rabbit",Vector3(49.5,20.0,17.5))
	manager.call("create_creature","rabbit",Vector3(65.5,20.0,17.5))
	if manager.get("creatures").size()!=4 or manager.call("create_creature","wolf",Vector3(81.5,20.0,17.5))!=null:
		printerr("VOXEL FAIL: regional creature cap")
		quit(1)
		return
	if not manager.call("hurt_creature",rabbit,30) or manager.get("creatures").size()!=3 or manager.get("respawn_at").is_empty():
		printerr("VOXEL FAIL: creature defeat and cooldown")
		quit(1)
		return
	game.call("animate_goblin",.2,true)
	if absf(float(game.get("goblin_idle_phase")))<.01 or absf(game.get("goblin_head").scale.x-.78)>.001 or absf(limbs[0].position.x+.295)>.001:
		printerr("VOXEL FAIL: refined goblin pose")
		quit(1)
		return
	print("GOBLIN REFINEMENT OK: proportions, attack wind-up, water detour, alternate shore, blocked-step cooldown")
	print("CREATURES OK: passive rabbit, hostile wolf, local population limits, hit feedback, goblin pose")
	# Independent fixtures: store previous section inventory before exercising the next.
	for kind:int in game.inventory_kinds():
		if game.durable_item(kind):game.equipment_items(kind).clear()
		elif game.stock(kind)>0:game.change_stock(kind,-game.stock(kind))
	game.slot_items.fill(game.AIR)
	game.slot_amounts.fill(0)
	game.set("iron_ingot_count",30)
	game.set("stick_count",20)
	game.set("plank_count",20)
	game.set("leaf_count",20)
	game.set("stone_count",20)
	game.call("build_craft_grid",true)
	cells=game.get("craft_cells")
	for kind in [50,51,52,53,54,55,56]:
		var pattern: Array=game.call("gear_pattern",kind)
		game.set("inventory_open",true)
		for i in range(9):
			if pattern[i]>0: game.call("_craft_drop",Vector2.ZERO,{"inventory_item":pattern[i]},i)
		if game.call("craft_grid_result")!=Vector2i(kind,4 if kind==56 else 1):
			printerr("VOXEL FAIL: gear recipe "+str(kind))
			quit(1)
			return
		game.call("take_craft_result")
	if int(game.get("iron_ingot_count"))!=5 or int(game.get("arrow_count"))!=4 or int(game.call("stock",55))!=1:
		printerr("VOXEL FAIL: gear recipe consumption")
		quit(1)
		return
	for kind in [50,51,52,53]:
		if not game.call("toggle_armor",kind) or int(game.call("stock",kind))!=0:
			printerr("VOXEL FAIL: armor equip consumes inventory once")
			quit(1)
			return
	if int(game.call("armor_protection"))!=50:
		printerr("VOXEL FAIL: armor rating")
		quit(1)
		return
	game.set("health",100)
	game.call("apply_damage",10,"Afogamento")
	if int(game.get("health"))!=90 or int(game.get("worn_armor")[50])!=80:
		printerr("VOXEL FAIL: environmental damage bypasses armor")
		quit(1)
		return
	game.set("health",100)
	if not game.call("assign_slot",1,54):
		printerr("VOXEL FAIL: equip shield")
		quit(1)
		return
	var attacker_front: Vector3=player_body.position-player_body.basis.z*2
	var attacker_back: Vector3=player_body.position+player_body.basis.z*2
	if int(game.call("combat_damage_amount",20,attacker_front,true))!=3 or int(game.call("tool_remaining",54))!=54 or int(game.get("worn_armor")[50])!=79 or int(game.call("combat_damage_amount",20,attacker_back,true))!=10 or int(game.call("tool_remaining",54))!=54:
		printerr("VOXEL FAIL: directional shield and armor wear")
		quit(1)
		return
	if not game.call("toggle_armor",50) or int(game.call("tool_remaining",50))!=78:
		printerr("VOXEL FAIL: unequip exact durability")
		quit(1)
		return
	if not game.call("assign_slot",1,55):
		printerr("VOXEL FAIL: bow hotbar")
		quit(1)
		return
	var bow_origin: Vector3=player_body.position+Vector3.UP*1.4
	if not game.call("launch_bow",bow_origin,Vector3.UP) or game.call("launch_bow",bow_origin,Vector3.UP) or int(game.get("arrow_count"))!=3 or int(game.call("tool_remaining",55))!=44:
		printerr("VOXEL FAIL: bow ammunition, cooldown and wear")
		quit(1)
		return
	game.call("advance_bow",1.0)
	if not game.get("bow_projectiles").is_empty():
		printerr("VOXEL FAIL: arrow range cleanup")
		quit(1)
		return
	game.call("goblin_reset")
	if not game.call("resolve_bow_hit",goblin) or int(game.get("goblin_health"))!=72:
		printerr("VOXEL FAIL: projectile damage")
		quit(1)
		return
	print("GEAR OK: craft, equip, protection, shield, ammunition, projectile and durability")
	for id: int in manager.get("creatures").keys(): manager.call("remove_creature",id)
	game.set("plank_count",3)
	game.set("leaf_count",3)
	game.call("build_craft_grid",true)
	var bed_grid: Array=game.get("craft_cells")
	for col in range(3):
		bed_grid[3+col]=6
		bed_grid[6+col]=10
	if game.call("craft_grid_result")!=Vector2i(37,1):
		printerr("VOXEL FAIL: bed workbench recipe")
		quit(1)
		return
	game.call("take_craft_result")
	if int(game.call("stock",37))!=1 or int(game.get("plank_count"))!=0 or int(game.get("leaf_count"))!=0:
		printerr("VOXEL FAIL: bed ingredients")
		quit(1)
		return
	var bed_cell:=Vector3i(8,20,8)
	for bx in range(-2,3):
		for bz in range(-2,3):
			edits[bed_cell+Vector3i(bx,-1,bz)]=3
			edits[bed_cell+Vector3i(bx,0,bz)]=0
			edits[bed_cell+Vector3i(bx,1,bz)]=0
	if not game.call("place_block",bed_cell,37):
		printerr("VOXEL FAIL: place bed pair")
		quit(1)
		return
	var bed_turn: int=game.get("structure_orientation")[bed_cell]
	var head_cell: Vector3i=bed_cell+game.call("bed_direction",bed_turn)
	if int(game.call("block_at",head_cell))!=38 or not game.call("set_bed_spawn",head_cell):
		printerr("VOXEL FAIL: bed right-click spawn")
		quit(1)
		return
	var saved_bed: Array=game.call("saved_bed_spawn")
	game.call("restore_bed_spawn",[])
	if not game.call("saved_bed_spawn").is_empty():
		printerr("VOXEL FAIL: legacy no-bed save")
		quit(1)
		return
	game.call("restore_bed_spawn",saved_bed)
	var bed_position: Vector3=game.call("respawn_position")
	game.call("apply_damage",100,"Bed test")
	if player_body.position.distance_to(bed_position)>.15 or player_body.position.distance_to(Vector3(bed_cell))>3.0 or int(game.get("health"))!=100:
		printerr("VOXEL FAIL: safe bed respawn")
		quit(1)
		return
	for half: Vector3i in [bed_cell,head_cell]:
		for side: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.BACK,Vector3i.FORWARD]:
			var occupied_spot:=half+side
			if occupied_spot!=bed_cell and occupied_spot!=head_cell: edits[occupied_spot]=3
	var fallback_position: Vector3=game.call("respawn_position")
	if fallback_position.distance_to(Vector3(bed_cell))<3.0:
		printerr("VOXEL FAIL: blocked bed falls back")
		quit(1)
		return
	if int(game.call("dig_block",head_cell))!=37 or int(game.call("block_at",bed_cell))!=0 or int(game.call("stock",37))!=1 or not game.call("saved_bed_spawn").is_empty():
		printerr("VOXEL FAIL: paired bed removal and spawn clear")
		quit(1)
		return
	print("BED OK: recipe, linked place, safe respawn, legacy save and blocked fallback")
	var historic_height: int=game.call("height_at",96,96)
	var historic_kind: int=game.call("solid_at",Vector3i(96,-6,96))
	if game.call("active_save_path")!="user://voxel_lab_save.json" or int(game.call("biome_at",400,400))!=0:
		printerr("VOXEL FAIL: classic profile unchanged")
		quit(1)
		return
	game.set("world_biomes",true)
	game.get("height_cache").clear()
	game.get("biome_cache").clear()
	var distinct_biomes: Dictionary={}
	for bx in range(-480,481,40):
		for bz in range(-480,481,40):
			distinct_biomes[game.call("biome_at",bx,bz)]=true
	if distinct_biomes.size()!=5 or game.call("active_save_path")!="user://voxel_lab_biomas_save.json":
		printerr("VOXEL FAIL: independent five biome world")
		quit(1)
		return
	var camp_key:=Vector2i.ZERO
	for cx in range(10,35):
		for cz in range(10,35):
			var key:=Vector2i(cx,cz)
			if game.call("is_camp_sector",key):
				camp_key=key
				break
		if camp_key!=Vector2i.ZERO: break
	game.call("ensure_dynamic_tree",camp_key)
	var camp_center: Vector3i=game.get("camp_centers").get(camp_key,Vector3i(0,-999,0))
	if camp_center.y<=-999 or int(game.call("block_at",camp_center))!=15 or game.get("dynamic_camps").get(camp_key,[]).size()<40:
		printerr("VOXEL FAIL: deterministic camp generation")
		quit(1)
		return
	game.set("wood_count",8)
	game.set("apple_count",0)
	player_body.position=Vector3(camp_center)+Vector3(0,0,20)
	game.call("mission_command",PackedStringArray(["/missao","entregar"]))
	if int(game.get("mission_index"))!=0 or int(game.get("wood_count"))!=8:
		printerr("VOXEL FAIL: distant mission reward protection")
		quit(1)
		return
	player_body.position=Vector3(camp_center)+Vector3(0,0,2)
	game.call("mission_command",PackedStringArray(["/missao","entregar"]))
	if int(game.get("mission_index"))!=1 or int(game.get("wood_count"))!=0 or int(game.get("apple_count"))!=4:
		printerr("VOXEL FAIL: mission delivery and reward")
		quit(1)
		return
	game.get("changes")[camp_center]=0
	game.call("unload_sector",camp_key)
	game.call("ensure_dynamic_tree",camp_key)
	if int(game.call("block_at",camp_center))!=0:
		printerr("VOXEL FAIL: camp explicit edits survive regeneration")
		quit(1)
		return
	game.set("world_biomes",false)
	game.get("height_cache").clear()
	game.get("biome_cache").clear()
	if int(game.call("height_at",96,96))!=historic_height or int(game.call("solid_at",Vector3i(96,-6,96)))!=historic_kind or game.call("active_save_path")!="user://voxel_lab_save.json":
		printerr("VOXEL FAIL: legacy height/ore unchanged")
		quit(1)
		return
	print("BIOMES OK: classic terrain unchanged, five opt-in biomes, camps and mission rewards")
	# Inspect every real inventory drop branch and its final mesh/material/visual alignment.
	var visual_kinds: Array=game.call("inventory_kinds")
	if visual_kinds.size()!=79 or not [84,85,86,87,88,89,90,91,92,96].all(func(k):return k in visual_kinds):
		printerr("VOXEL FAIL: inventory kind audit changed")
		quit(1)
		return
	var visual_chunk: Vector2i=game.get("chunks").keys()[0]
	var visual_cell:=Vector3i(visual_chunk.x*16+3,20,visual_chunk.y*16+3)
	var visual_ids: Dictionary={}
	for kind: int in visual_kinds:
		var id:=int(game.get("next_apple_id"))
		game.call("drop_item",visual_cell,kind)
		game.get("drop_pickup_delay")[id]=2.0
		visual_ids[kind]=id
	game.call("update_apples",0.0)
	for kind: int in visual_kinds:
		var id: int=visual_ids[kind]
		var visual: MeshInstance3D=game.get("apple_nodes").get(id)
		if not is_instance_valid(visual) or visual.mesh==null or visual.mesh.get_surface_count()==0 or visual.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()<=0 or (visual.material_override==null and kind!=79):
			printerr("VOXEL FAIL: missing dropped appearance for item ",kind)
			quit(1)
			return
		if kind==79 and (visual.material_override!=null or visual.mesh.get_surface_count()!=2 or visual.mesh.surface_get_material(0)!=game.material or visual.mesh.surface_get_material(1)!=game.glass_material or visual.mesh.get_aabb().size.y<1.9):
			printerr("VOXEL FAIL: window door missing opaque frame or transparent pane")
			quit(1)
			return
		var box:=visual.mesh.get_aabb()
		var lo:=Vector3(INF,INF,INF)
		var hi:=Vector3(-INF,-INF,-INF)
		for audit_corner in range(8):
			var point: Vector3=visual.transform*box.get_endpoint(audit_corner)
			lo=lo.min(point)
			hi=hi.max(point)
		var logical: Vector3=game.get("apple_drops")[id]
		if absf(lo.y-(logical.y-.18))>.002 or absf((lo.x+hi.x)*.5-logical.x)>.002 or absf((lo.z+hi.z)*.5-logical.z)>.002:
			printerr("VOXEL FAIL: ground alignment for item ",kind)
			quit(1)
			return
		if kind in [8,12,13,14,16,32,36,37,43,44,45,54,55,56,63,64,66,67,77]:
			var arrays:=visual.mesh.surface_get_arrays(0)
			var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			var distinct: Dictionary={}
			for color: Color in colors: distinct[color]=true
			if distinct.size()<3:
				printerr("VOXEL FAIL: generic uncolored mesh for item ",kind)
				quit(1)
				return
	# Face-specific UVs use the same terrain atlas, including newly distinctive ore tiles.
	for kind: int in [1,15,40,41,84,85,86,88,89,90]:
		var mesh: ArrayMesh=game.get("dropped_block_meshes")[kind]
		var arrays:=mesh.surface_get_arrays(0)
		var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for i in range(uv.size()):
			var actual:=floori(uv[i].x*float(game.ATLAS_WIDTH)/32.0)
			var expected: int=int(game.call("voxel_texture_kind",kind,Vector3i(normals[i])))-1
			if actual!=expected:
				printerr("VOXEL FAIL: atlas UV mapping for dropped item ",kind)
				quit(1)
				return
	var audit_atlas: Image=game.get("material").albedo_texture.get_image()
	if audit_atlas.get_region(Rect2i(320,0,32,32)).get_data()==audit_atlas.get_region(Rect2i(352,0,32,32)).get_data() or audit_atlas.get_pixel(327,9).r>=.4 or audit_atlas.get_pixel(359,9).r<=audit_atlas.get_pixel(359,9).b:
		printerr("VOXEL FAIL: ore atlas distinctions")
		quit(1)
		return
	if game.get("dropped_structure_meshes")[24].get_aabb().size.y<1.9:
		printerr("VOXEL FAIL: miniature door only contains half")
		quit(1)
		return
	for id: int in visual_ids.values(): game.call("remove_drop",id)
	print("ITEM VISUAL OK: %d actual dropped meshes, ground alignment, distinct ore atlas and full door" % visual_kinds.size())
	print("VOXEL LAB OK: 49 grouped chunks, layers, mining, building, hotbar, teleport, pond, trees, leaf decay, streaming, persistent edits, gradual bounded water, gradual drainage, construction protected, grass propagation, fall damage, respawn, swim controls, textured hotbar health, sliced streaming, edge safety, bridge overhang, water cushion, bridge placement, apple nutrition, underwater grass, inventory retained, sapling growth, configurable inventory, circular inventory grid")
	quit(0)


