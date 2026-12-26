extends SceneTree
const LAN=preload("res://lan_session.gd")
const SPECIES=preload("res://wood_species.gd")
const QUEUE=preload("res://furnace_queue.gd")
const STORE=preload("res://lan_store.gd")
var n:=0
var errors:=0
var prefix:String
var views:Array[SubViewport]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("WOOD REGISTRY FAIL: "+msg)
	else:print("WOOD REGISTRY OK: "+msg)
	return ok
func scene()->Node:
	n+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="WoodRegistry"+str(n)
	var view:=SubViewport.new()
	view.name="WoodRegistryView"+str(n)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	views.append(view)
	view.add_child(g)
	g.set_physics_process(false)
	g.goblin_health=0
	g.mob_manager.population_tick=-100.0
	for id:int in g.mob_manager.creatures.keys():g.mob_manager.remove_creature(id)
	return g
func peer(host:bool,identity:int=-1)->Node:
	var g:=scene()
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest"+str(n if identity<0 else identity)+".json","WoodRegistry"):return null
	return s
func wait_for(pred:Callable)->bool:
	for i in range(180):
		if pred.call():return true
		await create_timer(.1).timeout
	return false
func flat(g:Node)->Vector3:
	for x in range(-12,12):
		for z in range(-12,12):
			var p:Vector3=g.dry_spawn_column(x,z)
			var q:Vector3=g.dry_spawn_column(x+3,z)
			if p.is_finite() and q.is_finite() and absf(p.y-q.y)<.1 and g.lan_mob_clear_path(p+Vector3.UP,q+Vector3.UP*.5):return p
	return Vector3.INF
func clear_stock(g:Node)->void:
	for k:int in g.inventory_kinds():
		if g.durable_item(k):g.equipment_items(k).clear()
		else:g.change_stock(k,-g.stock(k))
	g.slot_items.assign([0,0,0,0,0,0]);g.slot_amounts.assign([0,0,0,0,0,0]);g.backpack_slots=[]
	g.refresh_inventory()
func recipe_index(g:Node,result:int)->int:
	for i in range(g.recipe_patterns.size()):
		if int(g.recipe_patterns[i][0])==result:return i+1
	return 0
func choose(g:Node,result:int,bench:bool=false,cell:Vector3i=Vector3i(0,-999,0))->bool:
	g.set_inventory(false);g.set_inventory(true,bench,cell)
	var idx:=recipe_index(g,result)
	if idx<=0:return false
	g._pick_recipe(idx)
	var r:Vector2i=g.craft_grid_result()
	if r.x!=result:return false
	g.take_craft_result()
	return true
func grant(host:Node,id:int,kind:int,count:int)->bool:
	if not host._stock_add(id,kind,count):return false
	host._send_stock(id);return true
func mixed_door(a:int,b:int)->Array:return [a,b,0,a,b,0,a,b,0]
func door_grid(plank:int)->Array:return [plank,plank,0,plank,plank,0,plank,plank,0]
func run()->void:
	Engine.max_fps=60
	prefix="user://wood_registry_"+STORE.token()
	check(SPECIES.WOODS==[5,84,88] and SPECIES.PLANKS==[10,85,89] and SPECIES.LEAVES==[6,86,90] and SPECIES.SAPLINGS==[9,87,91],"stable IDs")
	for sp in range(3):
		var raw:int=SPECIES.WOODS[sp];var plank:int=SPECIES.PLANKS[sp]
		check(LAN.craft_preview([raw,0,0,0])==Vector2i(plank,4) and LAN.craft_preview([raw,0,0,0,0,0,0,0,0])==Vector2i(plank,4),"typed log conversion "+str(sp))
		var door:int=SPECIES.DOORS[sp]
		check(LAN.craft_preview(door_grid(plank))==Vector2i(door,1) and STORE.door_item(door+1)==door and STORE.door_base_kind(STORE.door_top(door+1))==door+1,"complete door states "+str(sp))
	check(LAN.craft_preview(mixed_door(85,89))==Vector2i.ZERO,"mixed species cannot silently create oak door")
	check(LAN.craft_preview([85,0,89,0])==Vector2i(11,4) and LAN.craft_preview([0,11,86,11,0,90,0,11,86])==Vector2i(55,1),"mixed typed planks/leaves accepted for generic recipes")
	var g:=scene();await physics_frame
	clear_stock(g)
	g.change_stock(84,1);g.change_stock(88,1)
	check(choose(g,85) and g.stock(84)==0 and g.stock(85)==4 and g.stock(10)==0,"solo actual 2x2 book ipê")
	check(choose(g,89) and g.stock(88)==0 and g.stock(89)==4 and g.stock(10)==0,"solo actual 2x2 book pine")
	clear_stock(g);g.change_stock(85,1);g.change_stock(89,1)
	g.set_inventory(false);g.set_inventory(true,false)
	var idx:=recipe_index(g,11)
	check(g._recipe_book_status(g.recipe_patterns[idx-1]).ready,"generic book shows available with mixed wood and no oak")
	check(choose(g,11) and g.stock(85)==0 and g.stock(89)==0 and g.stock(11)==4 and g.stock(10)==0,"solo mixed material debit exact")
	clear_stock(g);g.change_stock(85,6);g.change_stock(89,6)
	check(choose(g,92,true) and g.stock(85)==0 and g.stock(92)==1,"solo ipê door recipe")
	check(choose(g,96,true) and g.stock(89)==0 and g.stock(96)==1,"solo pine door recipe")
	g.set_inventory(false);g.player.position=Vector3(.5,20,3.5)
	for k:int in [92,96]:
		var base:=Vector3i(0,20,0) if k==92 else Vector3i(2,20,0)
		g.changes[base+Vector3i.DOWN]=3
		check(g.place_block(base,k) and g.block_at(base+Vector3i.UP)==STORE.door_top(k) and g.stock(k)==0,"solo door place "+str(k))
		check(g.toggle_structure(base+Vector3i.UP) and g.block_at(base)==k+1 and g.toggle_structure(base) and g.block_at(base)==k,"solo toggle top/bottom "+str(k))
		check(g.dig_structure(base+Vector3i.UP,STORE.door_top(k),true)==k and g.block_at(base)==0 and g.block_at(base+Vector3i.UP)==0,"solo break typed drop "+str(k))
		var found:=false
		for id:int in g.drop_kinds:found=found or g.drop_kinds[id]==k
		check(found,"typed item preserved from broken door "+str(k))
	for i in range(SPECIES.EXTRA_FULL_BLOCKS.size()):
		var kind:int=SPECIES.EXTRA_FULL_BLOCKS[i];var cell:=Vector3i(7+i,20,1)
		var before:int=g.stock(kind)
		g.change_stock(kind,1)
		check(g.place_block(cell,kind) and g.block_at(cell)==kind and g.stock(kind)==before,"solo place full typed block "+str(kind))
		if kind in SPECIES.EXTRA_PLANKS:
			check(g.dig_block(cell,true)==kind and g.block_at(cell)==0,"solo mined plank "+str(kind))
			var found:=false
			for id:int in g.drop_kinds:found=found or g.drop_kinds[id]==kind
			check(found,"solo mined plank keeps species "+str(kind))
	var atlas:Image=g.material.albedo_texture.get_image()
	var distinct:Dictionary={}
	for i in range(15,23):
		distinct[atlas.get_region(Rect2i(i*32,0,32,32)).get_data()]=true
	check(distinct.size()==8 and g.dropped_structure_meshes[92].get_aabb().size.y>=1.9 and g.dropped_structure_meshes[96].get_aabb().size.y>=1.9,"8 distinct texture tiles, complete door meshes")
	var q:=QUEUE.blank();check(QUEUE.deposit(q,QUEUE.RAW,84,1) and QUEUE.deposit(q,QUEUE.FUEL,89,1) and QUEUE.valid(q),"furnace escrow typed raw and fuel")
	check(QUEUE.recipe(84)==36 and QUEUE.recipe(88)==36 and QUEUE.fuel_capacity(85)==1 and QUEUE.fuel_capacity(89)==1,"new woods make charcoal and fuel")
	var forge:=Vector3i(4,20,0);g.changes[forge]=31
	g.change_stock(84,1);g.change_stock(89,1)
	var coal_before:int=g.stock(36)
	check(g.furnace_start(forge,84,89) and g.stock(84)==0 and g.stock(89)==0,"solo actual typed smelting debits exactly")
	g.advance_furnaces(5.1)
	check(g.furnace_take(forge) and g.stock(36)==coal_before+1,"solo typed charcoal output")
	# Save a complete typed door pair and typed stock; reload same isolated fixture.
	var saved_door:=Vector3i(6,20,0)
	g.change_stock(92,1);g.changes[saved_door+Vector3i.DOWN]=3
	check(g.place_block(saved_door,92),"solo persistent door placed")
	g.change_stock(87,3);g.change_stock(89,7)
	check(g.save_lab(),"solo typed save accepted")
	g.changes.erase(saved_door);g.changes.erase(saved_door+Vector3i.UP);g.structure_counts.clear()
	g.load_lab(true)
	check(g.stock(87)==3 and g.stock(89)==7 and g.block_at(saved_door)==92 and g.block_at(saved_door+Vector3i.UP)==94,"solo save reload preserves typed inventory and door")
	g.queue_free();await process_frame
	var host:=peer(true);var guest:=peer(false);var other:=peer(false)
	if host==null or guest==null or other==null:check(false,"LAN startup");quit(1);return
	if not check(await wait_for(func():return guest.ready_for_play and other.ready_for_play and host.participants.size()==3),"three ENet peers ready"):quit(1);return
	host.set_physics_process(false)
	var hg:Node=host.game;var gg:Node=guest.game;var og:Node=other.game
	var gid:int=guest.multiplayer.get_unique_id();var oid:int=other.multiplayer.get_unique_id()
	hg.player.position=Vector3(5.5,20,2.5);gg.player.position=Vector3(.5,20,2.5);og.player.position=Vector3(-3.5,20,2.5)
	if not check(await wait_for(func():return host.positions.has(gid) and host.positions[gid].distance_to(gg.player.position)<.1),"guest reachable"):quit(1);return
	var bench:=Vector3i(1,20,2)
	host._apply_block(bench,15,1,0,0)
	for id:int in [gid,oid]:host._commit_block.rpc_id(id,bench,15,1,0,0)
	await wait_for(func():return gg.block_at(bench)==15)
	grant(host,gid,84,2);grant(host,gid,88,2)
	await wait_for(func():return gg.stock(84)==2 and gg.stock(88)==2)
	for kind:int in [85,89,85,89]:
		var before:int=gg.stock(kind)
		check(choose(gg,kind),"guest book typed planks "+str(kind))
		check(await wait_for(func():return not guest.craft_pending and gg.stock(kind)==before+4),"authority typed output "+str(kind))
		await create_timer(.16).timeout
	check(host.inventories[gid].get(84,0)==0 and host.inventories[gid].get(88,0)==0 and gg.stock(85)==8 and gg.stock(89)==8,"typed log exact debit in LAN")
	for kind:int in [92,96]:
		check(choose(gg,kind,true,bench),"guest book door "+str(kind))
		check(await wait_for(func():return not guest.craft_pending and gg.stock(kind)==1),"authority door result "+str(kind))
		await create_timer(.16).timeout
	gg.set_inventory(false)
	var a:=Vector3i(0,20,0);var b:=Vector3i(2,20,0)
	for base:Vector3i in [a,b]:
		host._apply_block(base+Vector3i.DOWN,3,1,0,0)
		for id:int in [gid,oid]:host._commit_block.rpc_id(id,base+Vector3i.DOWN,3,1,0,0)
	for i in range(2):
		var kind:=92 if i==0 else 96;var cell:=a if i==0 else b
		gg.assign_slot(i+1,kind)
		await wait_for(func():return host._selected_source(gid,kind)==i+1)
		await create_timer(.2).timeout
		guest.request_block(true,cell,kind)
		check(await wait_for(func():return hg.block_at(cell)==kind and gg.block_at(cell+Vector3i.UP)==STORE.door_top(kind) and og.block_at(cell)==kind),"typed door placed by guest sync "+str(kind))
		await create_timer(.2).timeout
		guest.request_toggle(cell)
		check(await wait_for(func():return hg.block_at(cell)==kind+1 and og.block_at(cell+Vector3i.UP)==STORE.door_top(kind+1)),"door open synchronized "+str(kind))
		await create_timer(.2).timeout
		guest.request_toggle(cell+Vector3i.UP)
		check(await wait_for(func():return gg.block_at(cell)==kind and og.block_at(cell)==kind),"door close synchronized "+str(kind))
		await create_timer(.2).timeout
	check(choose(gg,11),"guest mixed generic book")
	check(await wait_for(func():return not guest.craft_pending and gg.stock(11)==4),"guest crafted sticks")
	check(gg.stock(10)==0 and gg.stock(85)+gg.stock(89)==2,"no oak stock consumed/granted")
	var typed_cells:Array[Vector3i]=[Vector3i(-2,20,1),Vector3i(-1,20,1),Vector3i(2,20,-1),Vector3i(2,20,1),Vector3i(-2,20,0),Vector3i(-1,20,0)]
	for i in range(SPECIES.EXTRA_FULL_BLOCKS.size()):
		var kind:int=SPECIES.EXTRA_FULL_BLOCKS[i];var cell:Vector3i=typed_cells[i]
		var before:int=gg.stock(kind)
		var granted:=grant(host,gid,kind,1)
		var stock_ack:=await wait_for(func():return gg.stock(kind)==before+1)
		var assigned:bool=gg.assign_slot(3,kind)
		var slot_ack:=await wait_for(func():return host._selected_source(gid,kind)==3)
		await create_timer(.2).timeout
		print("WOOD PROBE before ",kind," cell=",cell," blocks=", [hg.block_at(cell),gg.block_at(cell),og.block_at(cell)]," stock=", [before,gg.stock(kind),host.inventories[gid].get(kind,0)]," grant/stock/assign/slot=", [granted,stock_ack,assigned,slot_ack]," occupied/mob/local/reach=", [host._occupied(cell,gid),hg.lan_mob_occupies(cell),LAN.placement_overlaps_player(cell,gg.player.position),host._within_reach(gid,cell)]," positions=",host.positions," click=",gg.player.position," selected=",host.profiles[host.participants[gid]].get("selected")," slots=",host.profiles[host.participants[gid]].get("slots")," stockslot=",host.profiles[host.participants[gid]].get("hotbar_amounts")," last_action_age=",Time.get_ticks_msec()-int(host.last_actions.get(gid,0))," crop=",hg.crop_growth.has(cell))
		guest.request_block(true,cell,kind)
		var placed:=await wait_for(func():return hg.block_at(cell)==kind and og.block_at(cell)==kind and gg.stock(kind)==before)
		print("WOOD PROBE after ",kind," blocks=", [hg.block_at(cell),gg.block_at(cell),og.block_at(cell)]," stock=", [before,gg.stock(kind),host.inventories[gid].get(kind,0)]," occupied/mob=", [host._occupied(cell,gid),hg.lan_mob_occupies(cell)]," changes=",hg.changes.get(cell,-999)," positions=",host.positions)
		check(placed,"LAN placed full typed block "+str(kind))
		await create_timer(.2).timeout
		if kind==85:
			grant(host,gid,32,1);await wait_for(func():return gg.stock(32)>0)
			guest.request_block(true,cell+Vector3i.UP,32,4)
			check(await wait_for(func():return hg.block_at(cell+Vector3i.UP)==32),"typed plank supports torch")
			await create_timer(.2).timeout
		if kind in SPECIES.EXTRA_PLANKS:
			guest.request_block(false,cell,kind)
			check(await wait_for(func():return hg.block_at(cell)==0 and og.block_at(cell)==0),"LAN plank broke "+str(kind))
			var found:=false
			for row:Dictionary in host.ground_drops.values():found=found or int(row.kind)==kind
			check(found,"authority drops exact plank species "+str(kind))
	var furnace:=Vector3i(1,20,0);host._apply_block(furnace,31,1,0,0)
	for id:int in [gid,oid]:host._commit_block.rpc_id(id,furnace,31,1,0,0)
	await wait_for(func():return gg.block_at(furnace)==31)
	grant(host,gid,84,1);grant(host,gid,89,1)
	await wait_for(func():return gg.stock(84)==1)
	guest.request_furnace(furnace,true,84,89)
	check(await wait_for(func():return gg.stock(84)==0 and gg.stock(89)+gg.stock(85)==2),"LAN typed furnace debits exact ingredients")
	host._advance_shared_furnaces(5.1);await create_timer(.2).timeout
	guest.request_furnace(furnace,false)
	check(await wait_for(func():return gg.stock(36)==1),"guest receives one charcoal after typed furnace")
	var identity:String=host.participants[gid]
	check(host.save_now() and not STORE.load_recovery(prefix+"_host.json").is_empty(),"new IDs valid persisted host save")
	guest.set_process(false);guest.multiplayer.multiplayer_peer.close();gg.queue_free()
	if not check(await wait_for(func():return not host.participants.has(gid)),"guest disconnect"):quit(1);return
	var resumed:=peer(false,3)
	if resumed==null or not check(await wait_for(func():return resumed.ready_for_play),"same installation rejoin"):quit(1);return
	var nid:int=resumed.multiplayer.get_unique_id()
	check(host.participants[nid]==identity and resumed.game.stock(11)==4 and resumed.game.stock(85)+resumed.game.stock(89)==2,"typed stacks preserved after rejoin")
	check(resumed.game.block_at(a)==92 and resumed.game.block_at(b)==96 and resumed.game.block_at(a+Vector3i.UP)==94 and resumed.game.block_at(b+Vector3i.UP)==98,"both typed door pairs preserved")
	resumed.set_process(false);other.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	resumed.multiplayer.multiplayer_peer.close();other.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	for view:SubViewport in views:view.queue_free()
	await process_frame
	print("WOOD REGISTRY ERRORS ",errors);quit(1 if errors else 0)
