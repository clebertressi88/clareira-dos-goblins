extends SceneTree
const SEEDS=preload("res://world_seeds.gd")
const NAMES=preload("res://world_names.gd")
const SAVE_SEED:=682781
const HOST_SEED:=682782
const EDIT:=Vector3i(4,16,4)
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("MAIN MENU FAIL: "+msg)
	else:print("MAIN MENU OK: "+msg)
	return ok
func wait_for(f:Callable,seconds:float=40)->bool:
	for i in range(ceili(seconds*10)):
		if f.call():return true
		await create_timer(.1).timeout
	return f.call()
func finish(role:String)->void:
	print("MAIN MENU "+role+" errors=",errors);quit(1 if errors else 0)
func button(panel:Node,label:String)->Button:
	for b:Button in panel.find_children("*","Button",true,false):
		if b.text==label:return b
	return null
func empty(g:Node)->bool:
	return g.front_menu_only and g.menu_open and g.terrain_generation==0 and g.player==null and g.mob_manager==null and g.lan==null and g.chunks.is_empty() and g.stream_queue.is_empty() and not g.is_physics_processing() and g.pause_panel.visible
func boot()->Node:
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await scene_changed
	await process_frame
	return current_scene
func select_world(list:OptionButton,seed:int)->bool:
	for i in range(list.item_count):
		if int(list.get_item_metadata(i).get("seed",0))==seed:
			list.select(i);list.item_selected.emit(i);return true
	return false
func exit_map(g:Node)->Node:
	g.set_menu(true)
	var b:=button(g.pause_panel,"Salvar e voltar ao menu")
	if not check(b!=null,"actual exit menu button"):return g
	b.pressed.emit()
	var old_id:=g.get_instance_id()
	if not check(await wait_for(func():return is_instance_valid(current_scene) and current_scene.get_instance_id()!=old_id and current_scene.front_menu_only),"exit scene returns to front menu"):return g
	return current_scene
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	var g:=await boot()
	if not check(empty(g),"startup uses project entrypoint, no world/physics/ENet"):finish("BOOT");return
	if "reopen-case" in args:
		var path:=SEEDS.path_for(SAVE_SEED,false,SEEDS.NEW_PROFILE)
		var before:=FileAccess.get_file_as_bytes(path)
		check(SEEDS.exists(path) and not before.is_empty(),"startup with existing save does not auto-load")
		g.show_world_menu()
		check(select_world(g.world_list,SAVE_SEED),"existing map listed after fresh process")
		g.world_saved_title.text="Nome alterado";g.world_rename_button.pressed.emit()
		check(FileAccess.get_file_as_bytes(path)==before and NAMES.read_name(path)=="Nome alterado","rename before playing preserves exact save")
		g.world_continue_button.pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
		check(g.changes.get(EDIT)==g.WOOD and g.stock(g.STONE)==11,"fresh process continues exact save")
		g=await exit_map(g)
		check(empty(g),"reopen returns menu")
		finish("REOPEN");return
	if "host-case" in args:await host_case(g);return
	if "guest-case" in args:await guest_case(g);return
	check(SEEDS.existing(false,SEEDS.NEW_PROFILE).is_empty(),"empty startup did not save map")
	check(g.save_lab() and not FileAccess.file_exists(g.SAVE_PATH),"front menu no-op save")
	g.resume_menu_button.pressed.emit()
	check(g.world_menu.visible and not g.pause_panel.visible and g.world_continue_button.disabled,"choose solo first")
	check(g.world_new_title.is_visible_in_tree() and g.world_new_title.editable,"name visible before creating")
	g.world_seed_input.text="invalid"
	var b:=button(g.world_menu,"Jogar · criar novo mundo")
	b.pressed.emit()
	check(current_scene==g and g.chunks.is_empty() and not g.world_status.text.is_empty(),"invalid seed remains in menu")
	g.world_seed_input.text=str(SAVE_SEED)
	g.world_new_title.text="Mundo do Davi"
	b.pressed.emit();await scene_changed;g=current_scene
	g.set_physics_process(false)
	check(not g.front_menu_only and g.terrain_seed==SAVE_SEED and g.player!=null and g.chunks.size()>0,"Jogar creates selected solo map")
	g.changes[EDIT]=g.WOOD;g.change_stock(g.STONE,11)
	var path:String=g.active_save_path()
	g=await exit_map(g)
	check(empty(g) and SEEDS.exists(path) and NAMES.read_name(path)=="Mundo do Davi","return saved world and no intermediate player")
	var saved:=FileAccess.get_file_as_bytes(path)
	g.show_world_menu()
	check(select_world(g.world_list,SAVE_SEED),"saved name/seed listed")
	g.close_world_menu()
	check(empty(g) and FileAccess.get_file_as_bytes(path)==saved,"back from selection does not touch save")
	g.show_world_menu();select_world(g.world_list,SAVE_SEED)
	g.world_continue_button.pressed.emit();await scene_changed;g=current_scene
	g.set_physics_process(false)
	check(g.changes.get(EDIT)==g.WOOD and g.stock(g.STONE)==11,"continuing restores edit and inventory")
	g=await exit_map(g)
	check(empty(g),"second exit same process and no world")
	g.show_lan_menu(false)
	check(g.lan_join_options.visible and not g.lan_host_options.visible,"join choice supports discovery and manual IP")
	g.join_lan_from_menu("8.8.8.8")
	check(g.lan_menu_status.text.contains("privado") and g.player==null,"public IP rejected before loading")
	g.close_lan_menu()
	check(empty(g) and g.lan_discovery.receiver==null,"back stops discovery")
	check(await wait_for(func():return empty(g),1),"still front menu after frames")
	# Create from the actual legacy entrypoint, then verify it can be selected
	# from the lightweight front menu rather than mistaken for current world.
	root.set_meta("reino_world_boot_args",PackedStringArray(["--classico"]))
	change_scene_to_file("res://lab.tscn");await scene_changed;g=current_scene;g.set_physics_process(false)
	g.change_stock(g.DIRT,9);g=await exit_map(g)
	g.show_world_menu();check(select_world(g.world_list,0),"legacy classic listed")
	g.world_continue_button.pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
	check(g.terrain_generation==1 and g.stock(g.DIRT)==9,"legacy classic actually opened intact")
	g=await exit_map(g)
	g.show_world_menu();g.world_new_title.text="";g.world_seed_input.text="682783"
	button(g.world_menu,"Jogar · criar novo mundo").pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
	check(NAMES.read_name(g.active_save_path())=="Mundo 682783","default new name when input empty")
	g=await exit_map(g)
	check(empty(g),"unnamed map exits normally")
	finish("SOLO")
func begin_host(g:Node,fresh:bool)->Node:
	g.show_lan_menu(true)
	g.lan_address_list.clear();g.lan_address_list.add_item("127.0.0.1");g.lan_address_list.select(0)
	if fresh:
		g.lan_world_choice.select(0);g.lan_world_choice.item_selected.emit(0)
		check(g.lan_new_world_title.is_visible_in_tree() and g.lan_new_world_title.editable,"host name visible before play")
		g.lan_seed_input.text=str(HOST_SEED);g.lan_new_world_title.text="LAN família"
		g.lan_pvp_option.button_pressed=true
	else:check(select_world(g.lan_world_choice,HOST_SEED) and g.lan_pvp_option.button_pressed,"host saved PvP setting")
	g.lan_start_button.pressed.emit();await scene_changed;return current_scene
func marker(name:String,value:String)->void:
	var f:=FileAccess.open("res://.godot/"+name,FileAccess.WRITE)
	f.store_string(value);f.close()
func host_case(g:Node)->void:
	g=await begin_host(g,true)
	g.set_physics_process(false)
	if not check(g.lan_mode and g.lan.hosting and g.lan.ready_for_play,"actual host ready from menu"):finish("HOST");return
	var identity:String=g.lan.world_id
	var path:String=g.lan.world_path
	marker("main-menu-ready-1",identity)
	if not check(await wait_for(func():return g.lan.participants.size()==2),"real guest joined"):finish("HOST");return
	var guest_id:int=0
	for id:int in g.lan.participants:
		if id!=1:guest_id=id
	check(g.lan._stock_add(guest_id,g.STONE,7),"grant guest fixture stock")
	g.lan._send_stock(guest_id)
	if not check(await wait_for(func():return g.lan.participants.size()==1),"guest saved and returned to menu"):finish("HOST");return
	g=await exit_map(g)
	check(empty(g) and SEEDS.exists(path) and not FileAccess.file_exists(g.SAVE_PATH),"host save without solo map")
	g=await begin_host(g,false);g.set_physics_process(false)
	check(g.lan.world_id==identity and g.lan.ready_for_play,"same host identity on reopen")
	marker("main-menu-ready-2",identity)
	check(await wait_for(func():return g.lan.participants.size()==2),"guest rejoined")
	check(await wait_for(func():return FileAccess.file_exists("res://.godot/main-menu-guest-rejoined")),"guest confirmed rejoin snapshot before host closes")
	# End while the guest is in-game. The disconnected lobby must offer the
	# front menu rather than closing the process or loading an unrelated save.
	g=await exit_map(g)
	check(empty(g),"host returns to menu again")
	finish("HOST")
func join(g:Node)->Node:
	g.show_lan_menu(false)
	g.lan_nickname.text="Davi"
	g.lan_manual_ip.text="127.0.0.1"
	g.lan_manual_button.pressed.emit()
	await scene_changed
	return current_scene
func guest_case(g:Node)->void:
	g=await join(g);g.set_physics_process(false)
	if not check(await wait_for(func():return g.lan.ready_for_play and g.stock(g.STONE)==7),"join menu actual ENet stock"):finish("GUEST");return
	var identity:String=g.lan.world_id
	g=await exit_map(g)
	check(empty(g) and not FileAccess.file_exists(g.SAVE_PATH),"guest exit no solo map")
	if not check(await wait_for(func():return FileAccess.file_exists("res://.godot/main-menu-ready-2")),"host reopened"):finish("GUEST");return
	g=await join(g);g.set_physics_process(false)
	check(await wait_for(func():return g.lan.ready_for_play and g.stock(g.STONE)==7 and g.lan.world_id==identity),"guest rejoin restores stock and world ID")
	marker("main-menu-guest-rejoined",identity)
	if not check(await wait_for(func():return g.lan_disconnected and g.lan_menu.visible),"host gracefully ended; guest sees disconnected lobby"):finish("GUEST");return
	var back:=button(g.lan_menu,"Voltar ao menu")
	if not check(back!=null,"disconnected lobby has return menu button"):finish("GUEST");return
	back.pressed.emit()
	await scene_changed;g=current_scene
	check(empty(g) and not FileAccess.file_exists(g.SAVE_PATH),"disconnected guest returns to front menu, no solo map")
	finish("GUEST")
