extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const PICK:=72
const PATTERN:=[43,43,43,0,11,0,0,11,0]
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr("IRON PICK FAIL: "+msg)
func settle()->void:
	await physics_frame
	await physics_frame
	await process_frame
func empty(g:Node)->void:
	for k:int in g.inventory_kinds():
		if g.durable_item(k):g.equipment_items(k).clear()
		else:g.change_stock(k,-g.stock(k))
func count_drops(g:Node,kind:int)->int:
	var amount:=0
	for id in g.apple_drops:
		if g.drop_kinds.get(id)==kind:amount+=g.drop_amount(id)
	return amount
func peer(hosting:bool)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="IronPickHost" if hosting else "IronPickGuest"
	root.add_child(g)
	g.set_physics_process(false)
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s)
	g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","IronPick"):return null
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func close_pair(host:Node,guest:Node)->void:
	host.set_process(false);guest.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	guest.game.queue_free();host.game.queue_free()
	await process_frame
	await process_frame
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await settle()
	empty(g)
	check(g.item_name(PICK)=="Picareta de ferro" and g.durable_item(PICK) and g.tool_max(PICK)==180 and STORE.tool_max(PICK)==180,"named durable tier")
	check(is_equal_approx(LAN.mining_duration(3,17),.765) and is_equal_approx(LAN.mining_duration(3,18),.408) and is_equal_approx(LAN.mining_duration(3,PICK),.272),"iron faster, not instant; old tiers unchanged")
	check(LAN.craft_preview(PATTERN)==Vector2i(PICK,1) and LAN.craft_preview([43,43,0,11])==Vector2i.ZERO,"authoritative exact 3x3")
	g.set_inventory(true,false)
	check(not g.quick_recipe_catalog(false).has([PICK,PATTERN]),"not 2x2")
	g.set_inventory(true,true)
	var index:=0
	for i in range(g.recipe_patterns.size()):
		if int(g.recipe_patterns[i][0])==PICK:index=i+1
	check(index>0,"workbench book entry")
	g._select_book_recipe(index)
	check(g.craft_grid_result()==Vector2i.ZERO and g.craft_result_button.disabled,"missing ingredients preview")
	g.change_stock(43,3);g.change_stock(11,2)
	g._select_book_recipe(index)
	check(g.craft_grid_result()==Vector2i(PICK,1),"book ready")
	g.take_craft_result(false)
	check(g.stock(PICK)==1 and g.stock(43)==0 and g.stock(11)==0 and g.tool_remaining(PICK)==180,"solo craft exact 3+2 and fresh 180")
	g.set_inventory(false)
	check(g.dropped_tool_meshes[PICK].get_aabb().size!=g.dropped_tool_meshes[18].get_aabb().size,"mesh has distinct band and cap")
	check(g.assign_slot(1,PICK) and g.hotbar.amounts[0]==1,"hotbar")
	var a:=Vector3i(2,19,2)
	var b:=Vector3i(2,19,1)
	g.changes[a]=g.STONE
	g.changes[b]=g.IRON_ORE
	g.build_sector(g.sector_at(a))
	g.player.position=Vector3(2.5,18,4.5)
	g.player.rotation=Vector3.ZERO;g.camera.rotation=Vector3.ZERO
	await settle()
	var old:=count_drops(g,g.STONE)
	check(g.start_mining(a),"solo actual ray")
	g.step_mining_hold(.10,true,g.mining_ray())
	check(g.block_at(a)==g.STONE and g.tool_remaining(PICK)==180,"early mining not spent")
	g.step_mining_hold(.20,true,g.mining_ray())
	check(g.block_at(a)==g.AIR and count_drops(g,g.STONE)==old+1 and g.tool_remaining(PICK)==179,"actual rock yields one, wear once")
	await settle()
	g.step_mining_hold(.016,true,g.mining_ray())
	g.step_mining_hold(.28,true,g.mining_ray())
	check(g.block_at(b)==g.AIR and count_drops(g,g.IRON_ORE)==1 and g.tool_remaining(PICK)==178,"actual held mining ore")
	g.cancel_mining()
	for id in g.apple_drops.keys():g.remove_drop(id)
	g.change_stock(g.GRASS,1600)
	check(g.inventory_occupied()==20 and g.inventory_room(PICK)==0,"one tool occupies one of 26 physical slots (20 backpack + 6 hotbar)")
	var chest:=Vector3i(2,19,4)
	g.changes[chest]=g.CHEST
	check(g.chest_transfer(chest,PICK,true,1,0,Vector3i(0,-999,0),1)==1 and g.stock(PICK)==0,"solo chest stores worn pick")
	check(g.chest_transfer(chest,PICK,false,1)==1 and g.tool_remaining(PICK)==178,"solo chest exact wear")
	check(g.assign_slot(1,PICK) and g.drop_selected(),"Q actual drop")
	var drop:int=g.next_apple_id-1
	check(g.stock(PICK)==0 and int(g.drop_club_durability[drop])==178,"drop retains wear")
	g.apple_drops[drop]=g.player.position;g.drop_pickup_delay[drop]=0.0
	g.update_apples(0.0)
	check(g.stock(PICK)==1 and g.tool_remaining(PICK)==178 and not g.apple_drops.has(drop),"pickup exact")
	check(g.assign_slot(1,PICK) and g.save_lab(),"save tool and hotbar")
	empty(g);g.load_lab(true)
	check(g.stock(PICK)==1 and g.tool_remaining(PICK)==178 and g.slot_items[0]==PICK,"reload tool and hotbar")
	g.queue_free()
	await process_frame
	prefix="user://iron_pick_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if host==null or guest==null or not await wait_ready(guest):
		check(false,"real ENet LAN connect");quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	var pos:Vector3=guest.game.player.position
	var bench:=Vector3i(floori(pos.x)+2,floori(pos.y),floori(pos.z))
	host.game.changes[bench]=15
	check(host._stock_add(id,43,3) and host._stock_add(id,11,2),"LAN material fixture")
	host._send_stock(id)
	await create_timer(.25).timeout
	guest.request_craft(PATTERN,1,bench)
	await create_timer(.30).timeout
	check(guest.game.stock(PICK)==1 and guest.game.stock(43)==0 and guest.game.stock(11)==0 and guest.game.tool_remaining(PICK)==180,"LAN craft authoritative")
	for k:int in [3,41]:
		var cell:=bench+Vector3i(0,0,-1 if k==3 else 1)
		host.game.changes[cell]=k
		var token:int=guest.request_mining_begin(cell,PICK)
		await create_timer(.10).timeout
		guest.request_mining_finish(cell,PICK,token)
		await create_timer(.10).timeout
		check(host.game.block_at(cell)==k,"LAN early finish preserves terrain")
		await create_timer(.25).timeout
		guest.request_mining_finish(cell,PICK,token)
		await create_timer(.25).timeout
		check(host.game.block_at(cell)==0 and guest.game.tool_remaining(PICK)==(179 if k==3 else 178),"LAN actual mining and wear")
		guest.game.player.position=Vector3(cell)+Vector3(.5,.2,.5)
		await create_timer(.7).timeout
		guest.game.player.position=pos
		await create_timer(.25).timeout
		check(guest.game.stock(k)==1,"LAN ground pickup exact "+str(k))
		guest.request_mining_finish(cell,PICK,token)
		await create_timer(.1).timeout
	check(guest.game.tool_remaining(PICK)==178,"LAN duplicate mining tokens cannot double spend")
	guest.game.assign_slot(1,PICK)
	await create_timer(.3).timeout
	var held:MeshInstance3D=host.avatars[id].get_node("PlayerVisual/HeldItem")
	check(int(held.get_meta("held_kind",-1))==PICK and held.visible and held.mesh!=null,"remote held iron visual")
	check(guest.game.inventory_occupied()<=20 and STORE.inventory_stack_size(PICK)==1,"LAN backpack durable one slot")
	guest.request_drop(PICK)
	await create_timer(.35).timeout
	var qid:=-1
	for candidate in host.ground_drops:
		if int(host.ground_drops[candidate].kind)==PICK:qid=int(candidate)
	check(qid>0 and guest.game.stock(PICK)==0 and int(host.ground_drops.get(qid,{}).get("uses",0))==178,"LAN Q drop retains wear")
	if qid>0:
		guest.game.player.position=host.ground_drops[qid].pos
		await create_timer(2.5).timeout
	check(guest.game.stock(PICK)==1 and guest.game.tool_remaining(PICK)==178 and not host.ground_drops.has(qid),"LAN Q pickup exact wear, no duplicates")
	check(guest.game.assign_slot(1,PICK) and host.save_now(),"LAN save exact tool")
	var saved:=STORE.read_valid(prefix+"_host.json",false)
	check(not saved.is_empty() and STORE.valid_profile(host.profiles[host.participants[id]]),"host persisted valid profile")
	await close_pair(host,guest)
	host=peer(true);guest=peer(false)
	if host==null or guest==null or not await wait_ready(guest):
		check(false,"LAN reconnect");quit(1);return
	check(guest.game.stock(PICK)==1 and guest.game.tool_remaining(PICK)==178 and guest.game.stock(41)==1,"real LAN host/guest reload preserves wear and ore")
	await close_pair(host,guest)
	print("IRON PICKAXE TEST errors=",errors)
	quit(1 if errors else 0)
