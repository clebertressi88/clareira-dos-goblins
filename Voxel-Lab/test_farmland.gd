extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const PATTERN:=[10,10,0,0,11,0,0,11,0]
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:errors+=1;printerr("FARM FAIL: "+msg)
	else:print("FARM OK: "+msg)
func settle()->void:
	await physics_frame
	await process_frame
func peer(hosting:bool)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="FarmHost" if hosting else "FarmGuest"
	root.add_child(g)
	g.set_physics_process(false)
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","FarmTest"):return null
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func field(g:Node,c:Vector3i)->void:
	for dx in range(-2,4):
		for dz in range(-2,3):
			g.changes[c+Vector3i(dx,0,dz)]=2
			g.changes[c+Vector3i(dx,1,dz)]=0
			g.changes[c+Vector3i(dx,2,dz)]=0
	g.rebuild_around(c)
func aim(g:Node,c:Vector3i)->void:g.camera.look_at(Vector3(c)+Vector3(.5,1,.5),Vector3.UP)
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await settle()
	for k:int in g.inventory_kinds():
		if g.durable_item(k):g.equipment_items(k).clear()
		else:g.change_stock(k,-g.stock(k))
	var c:=Vector3i(5,12,4)
	field(g,c);g.player.position=Vector3(c)+Vector3(-1.5,1.05,.5)
	g.ensure_near(g.player.position)
	g.changes[c]=1
	g.rebuild_around(c)
	var crop:=c+Vector3i.UP
	g.change_stock(44,3);g.change_stock(58,3);g.change_stock(60,3)
	check(not g.plant_seed(crop,44) and not g.plant_seed(crop,58) and not g.plant_seed(crop,60),"new planting on ordinary grass denied")
	g.change_stock(10,2);g.change_stock(11,2)
	g.set_inventory(true,true,c+Vector3i.LEFT)
	for i in range(9):
		if PATTERN[i]!=0:g._craft_set_slot(i,PATTERN[i],1)
	check(g.craft_grid_result()==Vector2i(76,1),"actual crafting grid recognizes hoe")
	g.take_craft_result(false)
	check(g.stock(76)==1 and g.tool_remaining(76)==30 and g.stock(10)==0 and g.stock(11)==0,"craft consumes exactly 2 planks/2 sticks")
	g.set_inventory(false);g.assign_slot(1,76);g.selected=1
	await settle();aim(g,c);await settle()
	check(g.try_till_soil() and g.block_at(c)==75 and g.tool_remaining(76)==29,"solo actual camera till grass once")
	await settle()
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(c)+Vector3(.5,2,.5),Vector3(c)+Vector3(.5,.2,.5),1,[g.player.get_rid()])
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty() and absf(hit.position.y-(float(c.y)+.875))<.015,"farmland real collision at .875")
	check(g.position_is_clear(Vector3(c)+Vector3(.5,.875,.5)),"standing on arada valid on save/reload")
	check(g.try_till_soil() and g.tool_remaining(76)==29,"already arada no duplicate wear")
	var natural_tuft:=Vector3i(0,-999,0)
	for key:Vector2i in g.chunks:
		var candidates:Array[Vector3i]=g.grass_tuft_cells(key)
		if not candidates.is_empty():natural_tuft=candidates[0];break
	if natural_tuft.y!=-999:
		var soil:=natural_tuft+Vector3i.DOWN
		g.player.position=Vector3(soil)+Vector3(-1.5,1.05,.5)
		g.ensure_near(g.player.position)
		await settle();aim(g,soil);await settle()
		var seed_drop_count:int=g.apple_drops.size()
		check(g.try_till_soil() and g.block_at(soil)==75 and g.tool_remaining(76)==28 and not g.grass_tuft_available(natural_tuft) and g.apple_drops.size()==seed_drop_count,"hoe actual ray ignores tuft, no free seed")
		g.player.position=Vector3(c)+Vector3(-1.5,1.05,.5)
		g.ensure_near(g.player.position)
		g.tool_durability[76][0]=29 # isolate save/durability fixture
	else:check(false,"natural tuft fixture available")
	check(g.plant_seed(crop,44) and g.stock(44)==2,"carrot on arada succeeds")
	g.crop_growth[crop]=38.0
	g.crop_tick=0.0;g.advance_crops(2.0)
	check(g.crop_growth.has(crop) and float(g.crop_growth[crop])>=40.0,"farmland crop matures")
	check(g.harvest_crop(crop) and g.stock(45)==1,"farmland harvest")
	var old:=c+Vector3i.RIGHT+Vector3i.UP
	g.crop_growth[old]=39.0;g.crop_kinds[old]=58
	g.advance_crops(2.0)
	check(g.crop_growth.has(old) and float(g.crop_growth[old])==40.0 and g.harvest_crop(old),"legacy wheat on dirt matures and harvests")
	var p:=c+Vector3i(2,0,0);g.changes[p]=1
	var before:int=g.next_apple_id
	check(g.dig_block(p,true)==1 and int(g.drop_kinds[before])==2,"grass actually drops dirt")
	before=g.next_apple_id
	check(g.dig_block(c,true)==75 and int(g.drop_kinds[before])==2,"farmland actually drops dirt")
	g.changes[c]=75;g.plant_seed(crop,60)
	check(g.save_lab(),"solo save arada and hoe")
	g.changes.erase(c);g.crop_growth.erase(crop);g.tool_durability.clear()
	g.load_lab(true)
	check(g.block_at(c)==75 and g.crop_growth.has(crop) and g.tool_remaining(76)==29,"solo reload arada crop and durability")
	g.queue_free();await process_frame
	prefix="user://farmland_"+STORE.token()
	var h:=peer(true);var j:=peer(false)
	if h==null or j==null:check(false,"LAN boot");quit(1);return
	check(await wait_ready(j),"real ENet")
	var id:int=j.multiplayer.get_unique_id()
	var hg:Node=h.game;var gg:Node=j.game
	h.set_physics_process(false)
	field(hg,c);field(gg,c)
	hg.player.position=Vector3(c)+Vector3(-3,1.05,0)
	gg.player.position=Vector3(c)+Vector3(-1.5,1.05,.5)
	hg.ensure_near(hg.player.position);gg.ensure_near(gg.player.position)
	var bench:=c+Vector3i(0,1,2)
	hg.changes[bench]=15;gg.changes[bench]=15
	h.inventories[id][10]=2;h.inventories[id][11]=2;h.inventories[id][44]=2
	h.profiles[h.participants[id]]["inventory"]=STORE.inventory_rows(h.inventories[id])
	h._send_stock(id)
	await create_timer(.4).timeout
	j.request_craft(PATTERN,1,bench)
	await create_timer(.3).timeout
	check(gg.stock(76)==1 and gg.tool_remaining(76)==30,"LAN guest validated workbench craft")
	gg.assign_slot(1,76);gg.selected=1
	await create_timer(.4).timeout
	aim(gg,c);await settle()
	gg.lan_right_click(false)
	await create_timer(.3).timeout
	check(hg.block_at(c)==75 and gg.block_at(c)==75 and gg.tool_remaining(76)==29,"guest actual right-click synced arada and wear")
	j.request_till(c)
	await create_timer(.2).timeout
	check(gg.tool_remaining(76)==29,"duplicate till no wear")
	j.request_crop(true,crop,44)
	await create_timer(.3).timeout
	check(hg.crop_growth.has(crop) and gg.crop_growth.has(crop) and gg.stock(44)==1,"LAN guest plant in arada")
	j.request_crop(true,crop+Vector3i.RIGHT,44)
	await create_timer(.3).timeout
	check(not hg.crop_growth.has(crop+Vector3i.RIGHT) and gg.stock(44)==1,"LAN no planting on normal dirt")
	check(h.save_now() and STORE.valid_profile(h.profiles[h.participants[id]]),"LAN save valid")
	j.request_mining_begin(c,76)
	await create_timer(.85).timeout
	j.request_mining_finish(c,76)
	await create_timer(.35).timeout
	check(hg.block_at(c)==0 and gg.block_at(c)==0 and not hg.crop_growth.has(crop),"LAN mining arada and support crop removal")
	var dirt:=0
	for row:Dictionary in h.ground_drops.values():
		if int(row["kind"])==2:dirt+=int(row["amount"])
	check(dirt>=1 and gg.tool_remaining(76)==28,"LAN arada drop dirt and normal hoe wear")
	h.set_process(false);j.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	j.game.queue_free();h.game.queue_free();await process_frame
	print("FARM TEST ERRORS ",errors)
	quit(1 if errors else 0)
