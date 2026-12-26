extends SceneTree
const SEEDS=preload("res://world_seeds.gd")
const NAMES=preload("res://world_names.gd")
const STORE=preload("res://lan_store.gd")
const A:=752381
const B:=752382
const H:=752383
const EDIT:=Vector3i(4,15,4)
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:errors+=1;printerr("WORLD NAME FAIL: "+label)
	else:print("WORLD NAME OK: "+label)
	return ok
func boot(args:PackedStringArray)->Node:
	root.set_meta("reino_world_boot_args",args)
	change_scene_to_file("res://lab.tscn");await scene_changed
	current_scene.set_physics_process(false)
	return current_scene
func menu(g:Node,hosting:bool=false)->void:
	g.set_menu(true)
	if hosting:g.show_lan_menu(true)
	else:g.show_world_menu()
func select_world(g:Node,profile:int,seed:int,hosting:bool=false)->int:
	var choices:OptionButton=g.lan_world_choice if hosting else g.world_list
	for index in range(choices.item_count):
		if choices.get_item_metadata(index)=={"profile":profile,"seed":seed}:
			choices.select(index);choices.item_selected.emit(index);return index
	return -1
func create_button(g:Node)->Button:
	for button:Button in g.world_menu.find_children("*","Button",true,false):
		if button.text=="Criar novo mundo":return button
	return null
func create_solo(g:Node,seed:int,title:String)->Node:
	menu(g);g.world_seed_input.text=str(seed);g.world_new_title.text=title
	var b:=create_button(g)
	if not check(b!=null,"real Create button"):return g
	b.pressed.emit()
	if not check(root.has_meta("reino_world_boot_args"),"new named world triggers real scene switch"):return g
	await scene_changed
	current_scene.set_physics_process(false)
	return current_scene
func wait_for(pred:Callable,seconds:float=35)->bool:
	for i in range(ceili(seconds*10)):
		if pred.call():return true
		await create_timer(.1).timeout
	return pred.call()
func finish(marker:String)->void:
	print(marker," errors=",errors);quit(1 if errors else 0)
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[0]=="--names-host":await host_case();return
	if not args.is_empty() and args[0]=="--lan-join":await guest_case("resume" in args);return
	if not args.is_empty() and args[0]=="--names-reopen":
		var g:=await boot(PackedStringArray([SEEDS.solo_arg(SEEDS.NEW_PROFILE),str(A)]));g.load_lab(true);g.update_menu_subtitle()
		check(g.terrain_seed==A and g.stock(g.STONE)==11 and g.changes.get(EDIT)==g.WOOD and NAMES.read_name(g.active_save_path())=="Floresta Úmida do Davi" and g.menu_subtitle.text.begins_with("Floresta Úmida"),"original named save reopened in fresh process")
		finish("WORLD NAME REOPEN");return
	var g:=await boot(PackedStringArray(["--classico"]));var pid:=OS.get_process_id()
	check(NAMES.clean("  Mundo\t  de\n  Davi  ")=="Mundo de Davi" and NAMES.clean("A\u202eB\u200bC")=="A B C" and NAMES.clean("á".repeat(90)).length()==40 and not NAMES.valid_path("user://../voxel_lab_save.json"),"Unicode accents and length, no controls or path traversal")
	check(g.save_lab(),"existing classic save fixture")
	var old_path:String=g.active_save_path();var old_bytes:=FileAccess.get_file_as_bytes(old_path)
	menu(g);var idx:=select_world(g,1,0)
	check(idx>=0 and g.world_list.get_item_text(idx)=="Antigo · clássico","legacy without metadata keeps default label")
	g.world_saved_title.text="Mundo Antigo";g.world_rename_button.pressed.emit()
	check(g.world_list.get_item_text(idx)=="Mundo Antigo · clássico" and FileAccess.get_file_as_bytes(old_path)==old_bytes and OS.get_process_id()==pid,"legacy named without rewriting or restarting map")
	g.world_saved_title.text="";g.world_rename_button.pressed.emit()
	check(g.world_list.get_item_text(idx)=="Antigo · clássico" and NAMES.read_name(old_path)=="","reset explicitly to fallback, not old backup")
	g=await create_solo(g,A,"Ilha do Davi")
	if not check(g.terrain_seed==A and g.menu_subtitle.text.contains("Ilha do Davi") and g.active_save_path()==SEEDS.path_for(A,false,SEEDS.NEW_PROFILE),"named world uses unchanged seed path and subtitle"):finish("WORLD NAME SOLO");return
	g.changes[EDIT]=g.WOOD;g.change_stock(g.STONE,11);check(g.save_lab(),"first world saves real edit and inventory")
	g=await create_solo(g,B,"Ilha do Davi")
	check(g.terrain_seed==B and not g.changes.has(EDIT) and g.stock(g.STONE)!=11 and g.save_lab(),"duplicate title allowed, independent second map")
	var ap:=SEEDS.path_for(A,false,SEEDS.NEW_PROFILE);var bp:=SEEDS.path_for(B,false,SEEDS.NEW_PROFILE)
	var a_bytes:=FileAccess.get_file_as_bytes(ap);var b_bytes:=FileAccess.get_file_as_bytes(bp)
	menu(g);idx=select_world(g,SEEDS.NEW_PROFILE,A);var a_label:String=g.world_list.get_item_text(idx)
	var b_idx:=select_world(g,SEEDS.NEW_PROFILE,B);var b_label:String=g.world_list.get_item_text(b_idx)
	check(a_label.begins_with("Ilha do Davi") and b_label.begins_with("Ilha do Davi") and a_label!=b_label and a_label.contains(str(A)) and b_label.contains(str(B)),"duplicate names always include unique seed and profile")
	check(SEEDS.existing(false,SEEDS.NEW_PROFILE).size()==2,"sidecars never counted as worlds")
	idx=select_world(g,SEEDS.NEW_PROFILE,A);var old_scene:Node=g
	g.world_saved_title.text="Floresta Úmida do Davi";g.world_rename_button.pressed.emit()
	check(current_scene==old_scene and g.world_list.selected==idx and g.world_list.get_item_text(idx).begins_with("Floresta Úmida") and NAMES.read_name(ap)=="Floresta Úmida do Davi","renaming saved world preserves selection and scene")
	check(FileAccess.get_file_as_bytes(ap)==a_bytes and FileAccess.get_file_as_bytes(bp)==b_bytes,"rename writes metadata only; both actual save bytes intact")
	check(not g.open_seeded_world(A,false,SEEDS.NEW_PROFILE,"Tentativa").is_empty() and NAMES.read_name(ap)=="Floresta Úmida do Davi","duplicate seed creation cannot rename existing save")
	g.world_continue_button.pressed.emit();await scene_changed;g=current_scene;g.set_physics_process(false)
	check(g.terrain_seed==A and g.stock(g.STONE)==11 and g.changes.get(EDIT)==g.WOOD and g.menu_subtitle.text.contains("Floresta Úmida") and OS.get_process_id()==pid,"continued exact existing named world, same process")
	# Corrupted display metadata recovers a prior name without touching the map.
	var meta:=NAMES.metadata_path(bp);check(NAMES.write_name(bp,"Cópia de segurança") and NAMES.write_name(bp,"Nome principal"),"display metadata backup")
	var f:=FileAccess.open(meta,FileAccess.WRITE);f.store_string("corrupt");f.close()
	check(NAMES.read_name(bp)=="Cópia de segurança" and FileAccess.get_file_as_bytes(bp)==b_bytes,"corrupt name recovers backup, world intact")
	check(NAMES.write_name(bp,"Novo nome") and NAMES.read_name(bp)=="Novo nome","recoverable metadata can be renamed safely")
	menu(g);await process_frame
	check(g.world_menu.get_combined_minimum_size().x<=700 and g.world_menu.get_combined_minimum_size().y<=650,"world menu fits native 1280x720")
	print("WORLD NAME MENU SIZE ",g.world_menu.get_combined_minimum_size())
	finish("WORLD NAME SOLO")
func start_host(g:Node,fresh:bool)->Node:
	menu(g,true)
	g.lan_address_list.clear();g.lan_address_list.add_item("127.0.0.1");g.lan_address_list.select(0)
	if fresh:
		g.lan_world_choice.select(0);g.lan_world_choice.item_selected.emit(0)
		g.lan_seed_input.text=str(H);g.lan_new_world_title.text="Casa do Davi"
	else:
		check(select_world(g,SEEDS.NEW_PROFILE,H,true)>=0,"named LAN host list contains saved seed")
	g.lan_start_button.pressed.emit()
	if not check(root.has_meta("reino_world_boot_args"),"actual host menu Start requests scene transition"):return g
	await scene_changed;current_scene.set_physics_process(false);return current_scene
func host_case()->void:
	var g:=await boot(PackedStringArray(["--classico"]));g=await start_host(g,true)
	var path:=SEEDS.path_for(H,true,SEEDS.NEW_PROFILE)
	if not check(g.lan_mode and g.lan.hosting and g.lan.ready_for_play and g.lan.world_path==path and g.menu_subtitle.text.contains("Casa do Davi") and g.active_lan_name_row.visible,"host local title created and world ID/path unchanged"):finish("WORLD NAME LAN HOST");return
	var id:String=g.lan.world_id
	# CI must wait for the actual world/menu/save transition, not CPU timing.
	var ready_1:=FileAccess.open("res://.godot/world-name-ready-1",FileAccess.WRITE)
	if not check(ready_1!=null,"host readiness marker 1"):finish("WORLD NAME LAN HOST");return
	ready_1.store_string(id);ready_1.close()
	print("WORLD NAME LAN HOST READY 1 ",id)
	if not check(await wait_for(func():return g.lan.participants.size()==2),"real ENet guest ready"):finish("WORLD NAME LAN HOST");return
	var before:=FileAccess.get_file_as_bytes(path)
	g.active_lan_title_field.text="Casa do Davi — anfitrião";g.active_lan_rename_button.pressed.emit()
	check(NAMES.read_name(path)=="Casa do Davi — anfitrião" and g.lan.world_id==id and g.lan.participants.size()==2 and FileAccess.get_file_as_bytes(path)==before,"active LAN host rename never disconnects or writes game save")
	if not check(await wait_for(func():return g.lan.participants.size()==1),"guest left cleanly"):finish("WORLD NAME LAN HOST");return
	g.leave_lan_session(true);await scene_changed;g=current_scene;g.set_physics_process(false)
	menu(g,true);var idx:=select_world(g,SEEDS.NEW_PROFILE,H,true)
	check(idx>=0 and g.lan_world_choice.get_item_text(idx).contains("Casa do Davi — anfitrião") and g.lan_rename_row.visible and not g.lan_seed_row.visible,"saved host name appears in setup list")
	before=FileAccess.get_file_as_bytes(path)
	g.lan_saved_world_title.text="Reino da Família";g.lan_world_rename.pressed.emit()
	check(g.lan_world_choice.get_item_text(idx).begins_with("Reino da Família") and FileAccess.get_file_as_bytes(path)==before,"offline LAN rename preserves exact host world bytes")
	g=await start_host(g,false)
	check(g.lan.world_id==id and g.terrain_seed==H and g.menu_subtitle.text.contains("Reino da Família"),"reopened host preserves world identity and new local label")
	# CI must wait for the actual world/menu/save transition, not CPU timing.
	var ready_2:=FileAccess.open("res://.godot/world-name-ready-2",FileAccess.WRITE)
	if not check(ready_2!=null,"host readiness marker 2"):finish("WORLD NAME LAN HOST");return
	ready_2.store_string(id);ready_2.close()
	print("WORLD NAME LAN HOST READY 2 ",id)
	check(await wait_for(func():return g.lan.participants.size()==2),"guest reconnects same renamed world")
	check(await wait_for(func():return g.lan.participants.size()==1),"reconnected guest left cleanly")
	finish("WORLD NAME LAN HOST")
func guest_case(resume:bool)->void:
	root.set_meta("reino_return_solo_args",PackedStringArray(["--classico"]))
	var g:=await boot(PackedStringArray(["--lan-join","127.0.0.1"]))
	if not check(await wait_for(func():return g.lan.ready_for_play),"actual guest received descriptor"):finish("WORLD NAME LAN GUEST");return
	var path:=SEEDS.path_for(H,true,SEEDS.NEW_PROFILE)
	var id:String=g.lan.world_id
	check(g.terrain_seed==H and g.terrain_generation==SEEDS.NEW_PROFILE and g.menu_subtitle.text=="SEMENTE "+str(H) and not g.active_lan_name_row.visible and not FileAccess.file_exists(NAMES.metadata_path(path)),"guest sees seed only; host name not transmitted or stored")
	if resume:
		check(FileAccess.get_file_as_string("user://world-name-fixture-id.txt")==id,"guest identity reconnects unchanged world id")
	else:
		var f:=FileAccess.open("user://world-name-fixture-id.txt",FileAccess.WRITE);f.store_string(id);f.close()
	await create_timer(1.2).timeout
	g.leave_lan_session(true);await scene_changed
	finish("WORLD NAME LAN GUEST")
