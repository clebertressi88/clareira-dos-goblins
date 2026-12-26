extends SceneTree
const SEEDS=preload("res://world_seeds.gd")
const BIOME=preload("res://biome_transition_prototype.gd")
const CAVES=preload("res://cavern_generator.gd")
const WATER=preload("res://biome_water.gd")
const VILLAGE=preload("res://village_generator.gd")
const SOLO=preload("res://solo_store.gd")
const LAN=preload("res://lan_store.gd")
const A:=11123
const B:=987654321
const EDIT:=Vector3i(4,14,4)
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("SEEDED WORLD FAIL: "+why);quit(1)
	return ok
func fingerprint(game:Node)->Dictionary:
	var heights:Array=[]
	var biomes:Array=[]
	var blocks:Array=[]
	for x in range(-128,129,11):
		for z in range(-128,129,13):
			heights.append(game.height_at(x,z))
			biomes.append(game.biome_at(x,z))
			for y in range(-11,-3):blocks.append(game.solid_at(Vector3i(x,y,z)))
	var water:Array=[]
	# Profile 9 has distributed water; a dry spawn says nothing about the seed.
	# Sample immutable natural geometry in fixed macroregions, not active cache.
	if game.terrain_generation>=9:
		for x in range(-4,5):
			for z in range(-4,5):
				var plan:Dictionary=game.distributed_water.geometry(Vector2i(x,z))
				var keys:Array=plan["levels"].keys()
				keys.sort()
				for pos:Vector2i in keys:
					water.append([pos,plan["levels"][pos],plan["beds"][pos]])
	else:
		water=game.biome_water_beds.keys()
		water.sort()
	return {"height":hash(heights),"biomes":hash(biomes),"caves":hash(blocks),"water":hash(water)}
func initial(args:PackedStringArray)->Node:
	root.set_meta("reino_world_boot_args",args)
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	current_scene.set_physics_process(false)
	return current_scene
func run()->void:
	if not check(SEEDS.parse("1")==1 and SEEDS.parse("2147483647")==2147483647 and SEEDS.parse("2147483648")==0 and SEEDS.parse("-1")==0 and SEEDS.parse("1.5")==0,"seed range and input sanitation"):return
	var pid:=OS.get_process_id()
	# Preserve old save bytes when opening/saving/switching new maps.
	var old:Dictionary={"edits":[],"counts":[1,2,3],"player_pose":[1.5,5.0,1.5,0.0,0.0]}
	var old_path:="user://voxel_lab_save.json"
	# read actual classic path after opening scene; no guessed file name.
	var g:Node=await initial(PackedStringArray(["--classico"]))
	old_path=g.SAVE_PATH
	if not check(SOLO.write_atomic(old_path,old,false,1),"legacy save fixture"):return
	var old_bytes:=FileAccess.get_file_as_bytes(old_path)
	if not check(g.world_command(PackedStringArray(["/mundo","novo",str(A)]))=="","new world via public command"):return
	await scene_changed
	g=current_scene
	g.set_physics_process(false)
	if not check(g.terrain_generation==SEEDS.NEW_PROFILE and g.terrain_seed==A and g.world_biomes and g.active_save_path()==SEEDS.path_for(A,false,SEEDS.NEW_PROFILE),"new scene has unified seed"):return
	old_bytes=FileAccess.get_file_as_bytes(old_path) # actual save-before-switch
	var first:=fingerprint(g)
	g.changes[EDIT]=g.WOOD
	g.change_stock(g.STONE,11)
	if not check(g.save_lab() and SEEDS.exists(g.active_save_path()),"new world's edit and inventory persisted"):return
	var data:=SOLO.read_valid(g.active_save_path(),true,SEEDS.NEW_PROFILE,A)
	if not check(not data.is_empty() and SOLO.read_valid(g.active_save_path(),true,SEEDS.NEW_PROFILE,B).is_empty() and not SOLO.valid_data(data,true,1),"wrong-seed and legacy read fail closed"):return
	var file_a:=FileAccess.get_file_as_bytes(g.active_save_path())
	g.set_menu(true)
	g.show_world_menu()
	if not check(g.world_menu.visible and g.world_list.item_count==2 and not g.world_continue_button.disabled,"menu offers existing new and legacy save; no separate new terrain types"):return
	g.world_seed_input.text=str(B)
	var create_button:Button
	for button:Button in g.world_menu.find_children("*","Button",true,false):
		if button.text=="Criar novo mundo":create_button=button;break
	if not check(is_instance_valid(create_button) and create_button.icon!=null,"actual illustrated Create button"):return
	create_button.pressed.emit()
	if not check(root.has_meta("reino_world_boot_args"),"new seed switches same process from UI"):return
	await scene_changed
	g=current_scene
	g.set_physics_process(false)
	if not check(OS.get_process_id()==pid and g.terrain_generation==SEEDS.NEW_PROFILE and g.terrain_seed==B and not g.changes.has(EDIT) and g.stock(g.STONE)!=11,"separate seed, process unchanged, no inventory/edit leak"):return
	file_a=FileAccess.get_file_as_bytes(SEEDS.path_for(A,false,SEEDS.NEW_PROFILE))
	var second:=fingerprint(g)
	for key in first:
		if not check(first[key]!=second[key],"seed changes "+key):return
	if not check(g.save_lab() and SEEDS.existing(false,SEEDS.NEW_PROFILE).size()==2,"two separately saved worlds"):return
	var path_b:String=g.active_save_path()
	var file_b:=FileAccess.get_file_as_bytes(path_b)
	if not check(not g.open_seeded_world(A,false).is_empty() and FileAccess.get_file_as_bytes(SEEDS.path_for(A,false,SEEDS.NEW_PROFILE))==file_a,"create existing seed blocked without write"):return
	g.set_menu(true)
	g.show_world_menu()
	for index in range(g.world_list.item_count):
		if int(g.world_list.get_item_metadata(index).get("seed",0))==A:g.world_list.select(index);break
	g.world_continue_button.pressed.emit()
	if not check(root.has_meta("reino_world_boot_args"),"continue saved seed via UI"):return
	await scene_changed
	g=current_scene
	g.set_physics_process(false)
	if not check(g.terrain_seed==A and fingerprint(g)==first and g.changes[EDIT]==g.WOOD and g.stock(g.STONE)==11,"same seed, edits, inventory recovered"):return
	if not check(FileAccess.get_file_as_bytes(old_path)==old_bytes and FileAccess.get_file_as_bytes(path_b)==file_b,"legacy and other seed untouched"):return
	# Both solo and LAN world selections use the actual visible GUI and real icons.
	g.set_menu(true)
	g.show_world_menu()
	await process_frame
	if not check(g.world_menu.get_combined_minimum_size().x<=700 and g.world_menu.get_combined_minimum_size().y<=650,"world menu fits 1280x720"):return
	print("MENU WORLD native minimum=",g.world_menu.get_combined_minimum_size()," size=",g.world_menu.size)
	for button:Button in g.world_menu.find_children("*","Button",true,false):
		if button is OptionButton:continue
		if not check(button.icon!=null and button.get_theme_font_size("font_size")>=18,"recognisable icon on every main action"):return
	g.close_world_menu()
	if not check(g.pause_panel.get_combined_minimum_size().x<=700 and g.pause_panel.get_combined_minimum_size().y<=650,"main menu fits 1280x720"):return
	print("MENU MAIN native minimum=",g.pause_panel.get_combined_minimum_size()," size=",g.pause_panel.size)
	g.show_lan_menu(true)
	if not check(g.lan_world_choice.item_count==1 and g.lan_world_choice.get_item_text(0).contains("biomas + cavernas"),"LAN only creates unified worlds"):return
	await process_frame
	if not check(g.lan_menu.get_combined_minimum_size().x<=700 and g.lan_menu.get_combined_minimum_size().y<=650,"LAN UI fits viewport"):return
	print("MENU LAN native minimum=",g.lan_menu.get_combined_minimum_size()," size=",g.lan_menu.size)
	print("SEEDED WORLD SOLO OK: same process, different height/biome/cave/water, repeatable seed, edits and inventory restored, legacy untouched.")
	quit(0)
