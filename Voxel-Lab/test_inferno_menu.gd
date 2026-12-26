extends SceneTree
const SEEDS=preload("res://world_seeds.gd")
const NAMES=preload("res://world_names.gd")
const S:=684017
const EDIT:=Vector3i(4,20,4)
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("INFERNO MENU FAIL: "+msg)
	else:print("INFERNO MENU OK: "+msg)
	return ok
func wait_for(pred:Callable,seconds:float=45)->bool:
	for i in range(ceili(seconds*10)):
		if pred.call():return true
		await create_timer(.1).timeout
	return pred.call()
func finish(role:String)->void:
	print("INFERNO MENU "+role+" errors=",errors);quit(1 if errors else 0)
func button(panel:Node,label:String)->Button:
	for b:Button in panel.find_children("*","Button",true,false):
		if b.text==label:return b
	return null
func empty(g:Node)->bool:
	return g.front_menu_only and g.terrain_generation==0 and g.player==null and g.mob_manager==null and g.chunks.is_empty() and g.lan==null and g.pause_panel.visible
func boot()->Node:
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await scene_changed
	await process_frame
	return current_scene
func choose(list:OptionButton,profile:int,seed:int)->bool:
	for i in range(list.item_count):
		if list.get_item_metadata(i)=={"profile":profile,"seed":seed}:
			list.select(i);list.item_selected.emit(i);return true
	return false
func only_family(list:OptionButton,inferno:bool)->bool:
	for i in range(list.item_count):
		if SEEDS.is_inferno(int(list.get_item_metadata(i).get("profile",0)))!=inferno:return false
	return true
func exit_map(g:Node)->Node:
	g.set_menu(true)
	var b:=button(g.pause_panel,"Salvar e voltar ao menu")
	if not check(b!=null,"actual save/return button"):return g
	var old_id:=g.get_instance_id()
	b.pressed.emit()
	if not check(await wait_for(func():return is_instance_valid(current_scene) and current_scene.get_instance_id()!=old_id and current_scene.front_menu_only),"return to menu"):return current_scene
	return current_scene
func inferno_panel(g:Node,label:String)->bool:
	g.inferno_entry_button.pressed.emit()
	if not check(g.inferno_menu.visible and not g.pause_panel.visible and g.player==null and g.chunks.is_empty(),"Inferno entry is menu only"):return false
	var b:=button(g.inferno_menu,label)
	if not check(b!=null,"Inferno mode option "+label):return false
	b.pressed.emit()
	return true
func marker(name:String,value:String)->void:
	var f:=FileAccess.open("res://.godot/"+name,FileAccess.WRITE);f.store_string(value);f.close()
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	var g:=await boot()
	if not check(empty(g) and SEEDS.NEW_PROFILE==10 and SEEDS.INFERNO_PROFILE==11 and SEEDS.INFERNO_NEW_PROFILE==12,"front menu with separate profile"):finish("BOOT");return
	if "host-case" in args:await host_case(g);return
	if "guest-case" in args:await guest_case(g);return
	if "reopen-case" in args:
		if not inferno_panel(g,"Jogar sozinho no Inferno"):finish("REOPEN");return
		if not check(choose(g.world_list,SEEDS.INFERNO_NEW_PROFILE,S),"Inferno save listed after fresh process"):finish("REOPEN");return
		g.world_continue_button.pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
		check(g.terrain_generation==12 and g.changes.get(EDIT)==g.WOOD and g.stock(g.STONE)==7,"fresh process restores exact independent save")
		g=await exit_map(g);check(empty(g),"fresh process returns menu")
		finish("REOPEN");return
	g.resume_menu_button.pressed.emit()
	check(only_family(g.world_list,false),"normal list excludes Inferno")
	g.world_new_title.text="Mundo normal";g.world_seed_input.text=str(S)
	button(g.world_menu,"Jogar · criar novo mundo").pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
	g.changes[EDIT]=g.DIRT;g.change_stock(g.STONE,3)
	var normal_path:String=g.active_save_path()
	g=await exit_map(g)
	if not check(empty(g) and normal_path==SEEDS.path_for(S,false,10),"normal save created unchanged"):finish("SOLO");return
	var normal_before:=FileAccess.get_file_as_bytes(normal_path)
	if not inferno_panel(g,"Jogar sozinho no Inferno"):finish("SOLO");return
	check(g.world_menu.visible and g.world_menu_heading.text.contains("Inferno") and g.world_list.item_count==0 and g.world_new_title.is_visible_in_tree(),"Inferno list and name before creation")
	g.close_world_menu()
	check(g.inferno_menu.visible,"back from Inferno selection")
	g.close_inferno_menu()
	check(empty(g),"back to main menu")
	if not inferno_panel(g,"Jogar sozinho no Inferno"):finish("SOLO");return
	g.world_new_title.text="Reino de fogo";g.world_seed_input.text=str(S)
	button(g.world_menu,"Jogar · criar novo mundo").pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
	if not check(g.terrain_generation==12 and g.terrain_seed==S and g.active_save_path()==SEEDS.path_for(S,false,12) and g.active_save_path()!=normal_path and g.menu_subtitle.text.contains("INFERNO"),"same seed opens independent Inferno"):finish("SOLO");return
	check(not g.changes.has(EDIT) and g.stock(g.STONE)!=3,"normal world edits and stock not loaded")
	g.changes[EDIT]=g.WOOD;g.change_stock(g.STONE,7)
	var inferno_path:String=g.active_save_path()
	g=await exit_map(g)
	check(empty(g) and FileAccess.get_file_as_bytes(normal_path)==normal_before and NAMES.read_name(inferno_path)=="Reino de fogo","Inferno save does not modify normal")
	g.show_world_menu()
	check(only_family(g.world_list,false) and choose(g.world_list,10,S) and not choose(g.world_list,12,S),"normal list still excludes Inferno")
	g.close_world_menu()
	inferno_panel(g,"Jogar sozinho no Inferno")
	check(only_family(g.world_list,true) and choose(g.world_list,12,S) and not choose(g.world_list,10,S),"Inferno list excludes normal world")
	var before:=FileAccess.get_file_as_bytes(inferno_path)
	g.world_saved_title.text="Inferno do Davi";g.world_rename_button.pressed.emit()
	check(NAMES.read_name(inferno_path)=="Inferno do Davi" and FileAccess.get_file_as_bytes(inferno_path)==before,"rename Inferno before play without changing terrain")
	g.world_continue_button.pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
	check(g.changes.get(EDIT)==g.WOOD and g.stock(g.STONE)==7,"reopen restores Inferno edit and stock")
	g=await exit_map(g)
	check(empty(g),"returned from Inferno solo")
	finish("SOLO")
func start_host(g:Node,inferno:bool,fresh:bool)->Node:
	if inferno:inferno_panel(g,"Hospedar Inferno LAN")
	else:g.show_lan_menu(true)
	check(g.lan_host_options.visible and only_family(g.lan_world_choice,inferno),"host selector separate family")
	g.lan_address_list.clear();g.lan_address_list.add_item("127.0.0.1");g.lan_address_list.select(0)
	if fresh:
		check(choose(g.lan_world_choice,12 if inferno else 10,0),"correct preset before creating")
		check(g.lan_new_world_title.is_visible_in_tree(),"LAN name before playing")
		g.lan_seed_input.text=str(S);g.lan_new_world_title.text="Inferno família" if inferno else "Normal família"
		g.lan_pvp_option.button_pressed=inferno
	else:
		check(choose(g.lan_world_choice,12,S) and g.lan_pvp_option.button_pressed,"saved Inferno host PvP retained")
	g.lan_start_button.pressed.emit();await scene_changed;return current_scene
func host_case(g:Node)->void:
	g=await start_host(g,false,true);g.set_physics_process(false)
	if not check(g.lan.hosting and g.lan.ready_for_play,"real normal LAN ready"):finish("HOST");return
	var normal_path:String=g.lan.world_path
	var normal_id:String=g.lan.world_id
	g=await exit_map(g)
	var normal_before:=FileAccess.get_file_as_bytes(normal_path)
	g=await start_host(g,true,true);g.set_physics_process(false)
	if not check(g.lan.hosting and g.lan.ready_for_play and g.terrain_generation==12 and g.lan.pvp and g.lan.world_path==SEEDS.path_for(S,true,12) and g.lan.world_id!=normal_id,"separate host save, new world ID, PvP on"):finish("HOST");return
	var id:String=g.lan.world_id
	var path:String=g.lan.world_path
	marker("inferno-menu-ready-1",id)
	# Wrong-category guest may briefly be admitted by ENet, then must reject
	# and disconnect before the real Inferno guest arrives from discovery.
	if not check(await wait_for(func():return FileAccess.file_exists("res://.godot/inferno-menu-wrong-return")),"wrong-family guest rejected and returned"):finish("HOST");return
	if not check(await wait_for(func():return g.lan.participants.size()==1),"wrong guest is no longer in host participants"):finish("HOST");return
	marker("inferno-menu-accept-correct",id)
	if not check(await wait_for(func():return g.lan.participants.size()==2),"Inferno guest joined"):finish("HOST");return
	var guest_id:int=0
	for peer:int in g.lan.participants:
		if peer!=1:guest_id=peer
	check(g.lan._stock_add(guest_id,g.STONE,7),"grant profile fixture stock")
	g.lan._send_stock(guest_id)
	if not check(await wait_for(func():return g.lan.participants.size()==1),"actual guest leaves with save"):finish("HOST");return
	g=await exit_map(g)
	check(empty(g) and SEEDS.exists(path) and FileAccess.get_file_as_bytes(normal_path)==normal_before,"host exit has no cross-world save")
	g=await start_host(g,true,false);g.set_physics_process(false)
	check(g.lan.world_id==id and NAMES.read_name(path)=="Inferno família" and g.lan.pvp,"host reopens same Inferno save")
	marker("inferno-menu-ready-2",id)
	check(await wait_for(func():return g.lan.participants.size()==2),"Inferno guest rejoins")
	check(await wait_for(func():return g.lan.participants.size()==1),"guest exits again with loaded profile")
	g=await exit_map(g);check(empty(g),"Inferno host returns to menu")
	finish("HOST")
func guest_case(g:Node)->void:
	g.show_lan_menu(false)
	if not check(await wait_for(func():return not g.lan_discovery.hosts.is_empty()),"normal picker receives real Inferno advertisement"):finish("GUEST");return
	check(g.lan_host_list.item_count==0 and g.lan_join_button.disabled,"normal picker hides Inferno host")
	g.lan_manual_ip.text="127.0.0.1";g.lan_manual_button.pressed.emit();await scene_changed;g=current_scene
	if not check(await wait_for(func():return g.lan_disconnected and g.lan_menu.visible),"manual wrong-family connection rejected"):finish("GUEST");return
	check(g.terrain_generation==0 and g.chunks.is_empty() and not g.lan.ready_for_play,"wrong family never loads map")
	button(g.lan_menu,"Voltar ao menu").pressed.emit();await scene_changed;g=current_scene
	if not check(empty(g),"wrong-family rejection returns menu"):finish("GUEST");return
	marker("inferno-menu-wrong-return","ok")
	if not check(await wait_for(func():return FileAccess.file_exists("res://.godot/inferno-menu-accept-correct")),"host freed wrong-category session"):finish("GUEST");return
	if not inferno_panel(g,"Entrar no Inferno LAN"):finish("GUEST");return
	if not check(await wait_for(func():return g.lan_host_list.item_count==1 and not g.lan_join_button.disabled),"Inferno picker shows real UDP host"):finish("GUEST");return
	check(g.lan_host_list.get_item_text(0).contains("Inferno") and g.lan_host_list.get_item_text(0).contains("PvP ligado"),"Inferno and PvP labels visible")
	g.lan_join_button.pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
	if not check(await wait_for(func():return g.lan.ready_for_play and g.stock(g.STONE)==7),"guest actually receives Inferno snapshot/stock"):finish("GUEST");return
	check(g.terrain_generation==12 and g.terrain_seed==S and g.lan.pvp and g.menu_subtitle.text.contains("INFERNO"),"guest profile, seed and PvP authoritative")
	var id:String=g.lan.world_id
	g=await exit_map(g)
	check(empty(g) and not SEEDS.exists(SEEDS.path_for(S,false,12)) and not SEEDS.exists(SEEDS.path_for(S,true,12)),"guest exit no local world file")
	if not check(await wait_for(func():return FileAccess.file_exists("res://.godot/inferno-menu-ready-2")),"host reopened same save"):finish("GUEST");return
	inferno_panel(g,"Entrar no Inferno LAN")
	g.lan_manual_ip.text="127.0.0.1";g.lan_manual_button.pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
	check(await wait_for(func():return g.lan.ready_for_play and g.stock(g.STONE)==7 and g.lan.world_id==id),"manual Inferno rejoin restores authoritative profile")
	g=await exit_map(g);check(empty(g),"guest returns menu after Inferno LAN")
	finish("GUEST")
