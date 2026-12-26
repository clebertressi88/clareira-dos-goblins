extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const DISCOVERY=preload("res://lan_discovery.gd")
const V4=preload("res://biome_transition_prototype.gd")
const SEEDS=preload("res://world_seeds.gd")
const TEST_SEED:=939361

class GuardWorld:
	extends Node
	var generation:=0
	var seed:=0
	var changes: Dictionary={}
	var prepared:=0
	func lan_prepare_generation(value: int,requested_seed:int=0) -> bool:
		if generation!=0: return generation==value and seed==requested_seed
		generation=value
		seed=requested_seed
		prepared+=1
		return true
	func ensure_dynamic_tree(_key: Vector2i) -> void: pass
	func sector_at(_cell: Vector3i) -> Vector2i: return Vector2i.ZERO

func _initialize() -> void: run.call_deferred()

func check(ok: bool,reason: String) -> bool:
	if ok: return true
	printerr("CAVERN LAN GUARD FAIL: "+reason)
	quit(1)
	return false

func new_receiver() -> Array:
	var l:=LAN.new()
	var g:=GuardWorld.new()
	root.add_child(g)
	root.add_child(l)
	l.game=g
	l.set_process(false)
	return [l,g]

func run() -> void:
	var first:=new_receiver()
	var l: Node=first[0]
	var g: Node=first[1]
	var cell:=Vector3i(5,5,5)
	var world_id:=STORE.token()
	l._snapshot([[cell,3,-1]])
	l._snapshot_end(false,{},0.0)
	if not check(g.changes.is_empty() and not l.ready_for_play and g.generation==0,"no snapshot edits or ready before descriptor"): return
	l._snapshot_begin(13,world_id,TEST_SEED)
	l._snapshot_begin(2,world_id)
	l._snapshot([[cell,3,-1]])
	if not check(l.terrain_descriptor_rejected and not l.terrain_descriptor_received and g.generation==0 and g.changes.is_empty(),"unknown generation rejected; cannot relock same session"): return
	var second:=new_receiver()
	l=second[0]
	g=second[1]
	l._snapshot_begin(2,world_id)
	if not check(g.prepared==1 and g.generation==2 and l.world_id==world_id and l.terrain_descriptor_received,"valid authoritative descriptor locks once"): return
	l._snapshot([[cell,3,-1]])
	if not check(g.changes.get(cell)==3,"valid descriptor permits snapshot"): return
	l._snapshot_begin(1,STORE.token())
	l._snapshot([[cell,5,-1]])
	if not check(l.terrain_descriptor_rejected and g.generation==2 and g.prepared==1 and g.changes[cell]==3 and not l.ready_for_play,"duplicate descriptor cannot switch terrain or permit further edits"): return
	var wrong_seed:=new_receiver()
	l=wrong_seed[0]; g=wrong_seed[1]
	l._snapshot_begin(4,world_id,V4.SEED+1)
	if not check(l.terrain_descriptor_rejected and g.prepared==0 and not l.terrain_descriptor_received,"wrong profile4 seed rejected before terrain"): return
	var valid_seed:=new_receiver()
	l=valid_seed[0]; g=valid_seed[1]
	l._snapshot_begin(4,world_id,V4.SEED)
	if not check(l.terrain_descriptor_received and l.terrain_seed==V4.SEED and g.generation==4 and g.prepared==1,"seed and profile4 descriptor lock together"): return
	# Profile 5 is valid only with a numeric seed in the supported range.
	for bad_seed:int in [0,-1,SEEDS.MAX_SEED+1]:
		var bad:=new_receiver()
		l=bad[0];g=bad[1]
		l._snapshot_begin(5,world_id,bad_seed)
		l._snapshot_begin(5,world_id,TEST_SEED)
		l._snapshot([[cell,3,-1]])
		if not check(l.terrain_descriptor_rejected and not l.terrain_descriptor_received and g.prepared==0 and g.changes.is_empty(),"invalid unified seed fails closed without relock "+str(bad_seed)):return
	var good:=new_receiver()
	l=good[0];g=good[1]
	l._snapshot_begin(5,world_id,TEST_SEED)
	l._snapshot([[cell,3,-1]])
	if not check(l.terrain_descriptor_received and l.terrain_seed==TEST_SEED and g.generation==5 and g.seed==TEST_SEED and g.prepared==1 and g.changes.get(cell)==3,"valid unified seed locks, generates and accepts snapshot"):return
	l._snapshot_begin(5,world_id,TEST_SEED+1)
	l._snapshot([[cell,5,-1]])
	if not check(l.terrain_descriptor_rejected and g.seed==TEST_SEED and g.prepared==1 and g.changes.get(cell)==3,"duplicate descriptor cannot silently swap a unified seed"):return
	var river:=new_receiver()
	l=river[0];g=river[1]
	l._snapshot_begin(6,world_id,0)
	if not check(l.terrain_descriptor_rejected and g.prepared==0,"profile6 missing seed rejected"):return
	river=new_receiver()
	l=river[0];g=river[1]
	l._snapshot_begin(6,world_id,TEST_SEED)
	if not check(l.terrain_descriptor_received and g.generation==6 and g.seed==TEST_SEED,"profile6 valid seed locks"):return
	var rooted:=new_receiver()
	l=rooted[0];g=rooted[1]
	l._snapshot_begin(7,world_id,0)
	if not check(l.terrain_descriptor_rejected and g.prepared==0,"profile7 missing seed rejected"):return
	rooted=new_receiver()
	l=rooted[0];g=rooted[1]
	l._snapshot_begin(7,world_id,TEST_SEED)
	if not check(l.terrain_descriptor_received and g.generation==7 and g.seed==TEST_SEED,"profile7 valid seed locks"):return
	var roofed:=new_receiver()
	l=roofed[0];g=roofed[1]
	l._snapshot_begin(8,world_id,0)
	if not check(l.terrain_descriptor_rejected and g.prepared==0,"profile8 missing seed rejected"):return
	roofed=new_receiver()
	l=roofed[0];g=roofed[1]
	l._snapshot_begin(8,world_id,TEST_SEED)
	if not check(l.terrain_descriptor_received and g.generation==8 and g.seed==TEST_SEED,"profile8 valid seed locks"):return
	var distant:=new_receiver()
	l=distant[0];g=distant[1]
	l._snapshot_begin(9,world_id,0)
	if not check(l.terrain_descriptor_rejected and g.prepared==0,"profile9 missing seed rejected"):return
	distant=new_receiver()
	l=distant[0];g=distant[1]
	l._snapshot_begin(9,world_id,TEST_SEED)
	if not check(l.terrain_descriptor_received and g.generation==9 and g.seed==TEST_SEED,"profile9 valid seed locks"):return
	var species:=new_receiver()
	l=species[0];g=species[1]
	l._snapshot_begin(10,world_id,0)
	if not check(l.terrain_descriptor_rejected and g.prepared==0,"profile10 missing seed rejected"):return
	species=new_receiver()
	l=species[0];g=species[1]
	l._snapshot_begin(10,world_id,TEST_SEED)
	if not check(l.terrain_descriptor_received and g.generation==10 and g.seed==TEST_SEED,"profile10 valid seed locks"):return
	for bad_seed:int in [0,-1,SEEDS.MAX_SEED+1]:
		var inferno_bad:=new_receiver()
		l=inferno_bad[0];g=inferno_bad[1]
		l._snapshot_begin(11,world_id,bad_seed)
		if not check(l.terrain_descriptor_rejected and g.prepared==0,"Inferno invalid seed rejected before terrain"):return
	var inferno:=new_receiver()
	l=inferno[0];g=inferno[1]
	l._snapshot_begin(11,world_id,TEST_SEED)
	if not check(l.terrain_descriptor_received and g.generation==11 and g.seed==TEST_SEED,"Inferno valid seed locks"):return
	# Profile 12 now valid; bad seed still fails closed and cannot relock.
	for bad_seed:int in [0,-1,SEEDS.MAX_SEED+1]:
		var dry_bad:=new_receiver()
		l=dry_bad[0];g=dry_bad[1]
		l._snapshot_begin(12,world_id,bad_seed)
		l._snapshot_begin(12,world_id,TEST_SEED)
		l._snapshot([[cell,3,-1]])
		if not check(l.terrain_descriptor_rejected and not l.terrain_descriptor_received and g.prepared==0 and g.changes.is_empty(),"Inferno dry invalid seed rejected; no relock"):return
	var dry:=new_receiver()
	l=dry[0];g=dry[1]
	l._snapshot_begin(12,world_id,TEST_SEED)
	l._snapshot([[cell,3,-1]])
	if not check(l.terrain_descriptor_received and g.generation==12 and g.seed==TEST_SEED and g.prepared==1 and g.changes.get(cell)==3,"Inferno dry valid descriptor locks"):return
	l._snapshot_begin(11,world_id,TEST_SEED)
	l._snapshot([[cell,5,-1]])
	if not check(l.terrain_descriptor_rejected and g.generation==12 and g.prepared==1 and g.changes.get(cell)==3,"Inferno dry duplicate cannot switch to legacy"):return
	# Discovery labels are only hints; unknown generation advertisements are ignored.
	var discovery:=DISCOVERY.new()
	root.add_child(discovery)
	var info: Dictionary={"app":DISCOVERY.MARKER,"protocol":DISCOVERY.PROTOCOL,"port":DISCOVERY.GAME_PORT,"address":"192.168.1.10","pvp":false,"players":1,"capacity":8}
	info["terrain_generation"]=13
	if not check(not discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",1),"unknown broadcast generation ignored"): return
	info["terrain_generation"]=5
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==5,"unified generation discovery hint is valid"):return
	info["terrain_generation"]=6.5
	if not check(not discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==5,"fractional malformed generation rejected"):return
	info["terrain_generation"]=6
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==6,"valley generation advertised"):return
	info["terrain_generation"]=7
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==7,"rooted generation advertised"):return
	info["terrain_generation"]=8
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==8,"roofed generation advertised"):return
	info["terrain_generation"]=9
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==9,"distributed generation advertised"):return
	info["terrain_generation"]=10
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==10,"species generation advertised"):return
	info["terrain_generation"]=11
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==11,"Inferno advertised as separate profile"):return
	# New generation is a valid discovery hint; unknown/fractional remain rejected.
	info["terrain_generation"]=12
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==12,"Inferno dry advertised as separate profile"):return
	info["terrain_generation"]=2
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==2,"valid discovery label propagated"): return
	info.erase("terrain_generation")
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",3) and discovery.list_hosts()[0]["terrain_generation"]==1,"legacy discovery label defaults to 1"): return
	# New worlds are unified; older terrain styles only appear as existing
	# saved worlds. Metadata (not transient menu numeric ID) is authoritative.
	var paths:Array=[LAN.HOST_SAVE,LAN.HOST_CAVERN_SAVE,LAN.HOST_BIOMES_SAVE,LAN.HOST_VILLAGES_SAVE,SEEDS.path_for(TEST_SEED,true,5),SEEDS.path_for(TEST_SEED,true,6),SEEDS.path_for(TEST_SEED,true,7),SEEDS.path_for(TEST_SEED,true,8),SEEDS.path_for(TEST_SEED,true,9),SEEDS.path_for(TEST_SEED,true,10)]
	for path:String in paths:
		if not check(not SEEDS.exists(path),"test requires clean isolated LAN world fixtures"):return
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	game.show_lan_menu(true)
	if not check(game.lan_world_choice.item_count==1 and game.lan_world_choice.get_item_metadata(0)=={"profile":SEEDS.NEW_PROFILE,"seed":0} and game.lan_world_choice.get_item_text(0).contains("biomas + cavernas") and game.lan_seed_row.visible,"fresh host menu offers only new unified world"):return
	# Create ten genuinely valid independent saves. Their original bytes and
	# generation/seed must not change when merely displaying the selector.
	var files:Dictionary={}
	for i in range(paths.size()):
		var profile:=i+1
		var seed:=TEST_SEED if profile in [5,6,7,8,9,10] else (V4.SEED if profile==4 else 0)
		var data:Dictionary={"format":STORE.FORMAT,"generation":1,"world_id":STORE.token(),"terrain_generation":profile,"day_clock":0.0,"edits":[],"crops":[],"profiles":{"host":{"pose":[.5,3.0,.5,0.0,0.0],"health":100,"selected":1,"slots":STORE.DEFAULT_SLOTS,"inventory":[]}}}
		if profile in [4,5,6,7,8,9,10]:data["terrain_seed"]=seed
		if not check(STORE.write_atomic(paths[i],data,false,profile,TEST_SEED if profile in [5,6,7,8,9,10] else 0),"valid independent LAN fixture "+str(profile)):return
		files[paths[i]]=FileAccess.get_file_as_bytes(paths[i])
	game.show_lan_menu(true)
	if not check(game.lan_world_choice.item_count==11 and game.lan_world_choice.get_item_metadata(0)=={"profile":SEEDS.NEW_PROFILE,"seed":0},"new unified default and ten saved maps"):return
	var choices:Dictionary={}
	for i in range(1,game.lan_world_choice.item_count):
		var metadata:Dictionary=game.lan_world_choice.get_item_metadata(i)
		choices[int(metadata.profile)]=int(metadata.seed)
		if int(metadata.profile)<6:
			if not check(game.lan_world_choice.get_item_text(i).begins_with("Antigo"),"legacy maps shown only as saved worlds"):return
		else:
			if not check(game.lan_world_choice.get_item_text(i).begins_with("Continuar"),"saved seed offered as continuation"):return
	if not check(choices=={1:0,2:0,3:0,4:0,5:TEST_SEED,6:TEST_SEED,7:TEST_SEED,8:TEST_SEED,9:TEST_SEED,10:TEST_SEED},"all existing legacy profiles and exact saved seed selectable"):return
	game.lan_world_choice.select(1)
	game.lan_world_choice.item_selected.emit(1)
	if not check(not game.lan_seed_row.visible,"continuing existing save never asks for new seed"):return
	game.show_lan_menu(true)
	if not check(game.lan_world_choice.selected==0 and game.lan_seed_row.visible and game.lan_seed_input.text.is_empty(),"reopening host defaults to a new unified world"):return
	for path:String in files:
		if not check(FileAccess.get_file_as_bytes(path)==files[path],"menu leaves every saved world unchanged"):return
	print("CAVERN LAN GUARDS OK: descriptor required, unknown/invalid/duplicate seed fail-closed, informational discovery, unified menu and preserved legacy saves")
	quit(0)
