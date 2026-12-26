extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const A:=Vector3i(3,15,3)
const B:=Vector3i(4,15,3)
const C:=Vector3i(7,15,3)
const D:=Vector3i(10,15,3)
const NONE:=Vector3i(0,-999,0)
var errors:=0
var number:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("CHEST SPILL FAIL: "+msg)
	else:print("CHEST SPILL OK: "+msg)
	return ok
func scene()->Node:
	number+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="SpillWorld"+str(number)
	root.add_child(game)
	game.set_physics_process(false)
	return game
func peer(hosting:bool,guest_name:String="")->Node:
	var game:=scene()
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest_"+guest_name+".json","Spill"+guest_name):return null
	return session
func close_peer(session:Node)->void:
	session.set_process(false)
	if is_instance_valid(session.discovery):session.discovery.stop_advertising()
	session.multiplayer.multiplayer_peer.close()
	session.game.queue_free()
	await process_frame
func wait_for(predicate:Callable,seconds:=10.0)->bool:
	for _i in range(ceili(seconds*10)):
		if predicate.call():return true
		await create_timer(.1).timeout
	return predicate.call()
func solo_loot(game:Node,cell:Vector3i,kind:int)->int:
	var n:=0
	for id:int in game.apple_drops:
		var pos:Vector3=game.apple_drops[id]
		if floori(pos.x)==cell.x and floori(pos.z)==cell.z and int(game.drop_kinds[id])==kind:n+=game.drop_amount(id)
	return n
func lan_loot(host:Node,cell:Vector3i,kind:int)->int:
	var n:=0
	for row:Dictionary in host.ground_drops.values():
		var pos:Vector3=row["pos"]
		if floori(pos.x)==cell.x and floori(pos.z)==cell.z and int(row["kind"])==kind:n+=int(row["amount"])
	return n
func solo_place(g:Node,cell:Vector3i)->void:
	g.changes[cell+Vector3i.DOWN]=3
	g.player.position=Vector3(cell)+Vector3(.5,0,-1.5)
	check(g.place_block(cell,30),"solo place chest "+str(cell))
func lan_break(host:Node,cell:Vector3i)->void:
	host.request_mining_begin(cell,0)
	await create_timer(.65).timeout
	host.request_mining_finish(cell,0)
	await create_timer(.2).timeout
func run()->void:
	prefix="user://chest_spill_"+STORE.token()
	var solo:=scene()
	await physics_frame
	for kind:int in solo.inventory_kinds():
		if solo.durable_item(kind):solo.equipment_items(kind).clear()
		elif solo.stock(kind)>0:solo.change_stock(kind,-solo.stock(kind))
	solo.slot_items.fill(0)
	solo.slot_amounts.fill(0)
	solo.change_stock(30,4)
	for cell:Vector3i in [A,B,C,D]:solo_place(solo,cell)
	check(solo.chest_pair_for(A)==B and solo.chest_pair_for(B)==A,"paired chest")
	for _i in range(26):
		solo.change_stock(5,64)
		check(solo.chest_transfer(A,5,true,64)==64,"full-half physical stack")
	solo.grant_tool(17,7)
	solo.grant_tool(17,12)
	check(solo.chest_transfer(A,17,true,1)==1 and solo.chest_transfer(A,17,true,1)==1,"both tools deposited")
	check(solo._chest_group_used(A)==28,"full half has 28 slots")
	solo.change_stock(3,4)
	check(solo.chest_transfer(B,3,true,4,0,Vector3i(0,-999,0),0,B,0)==4,"other half only stone")
	solo.open_storage(B,30)
	await process_frame
	solo.player.position=Vector3(A)+Vector3(.5,0,-1.5)
	var before_chest:int=solo.stock(30)
	check(solo.player_dig_block(A)==30,"full half player mining")
	check(solo.block_at(A)==0 and solo.block_at(B)==30 and solo.chest_pair_for(B)==B and STORE.chest_count(solo.chest_contents[B],3)==4,"survivor intact")
	check(not solo.inventory_open and not solo.chest_contents.has(A) and not solo.chest_slot_layouts.has(A) and solo.chest_lids.is_empty(),"all stale local view/layout/hinge cleared")
	check(solo.stock(30)==before_chest and solo_loot(solo,A,30)==1 and solo_loot(solo,A,5)==1664 and solo_loot(solo,A,17)==2,"all contents and chest physically dropped")
	var wears:Array=[]
	for id:int in solo.apple_drops:
		if int(solo.drop_kinds[id])==17:wears.append(int(solo.drop_club_durability[id]))
		check(solo.drop_amount(id)<=64 and float(solo.drop_pickup_delay[id])>=1.25,"bounded stack + visible grace")
	wears.sort()
	check(wears==[7,12],"durable instances preserve exact uses")
	check(solo.player_dig_block(A)==0 and solo_loot(solo,A,30)==1,"repeat break cannot duplicate")
	solo.update_apples(.01)
	var chest_mesh:=false
	for id:int in solo.apple_drops:
		if int(solo.drop_kinds[id])==30 and solo.apple_nodes.has(id):chest_mesh=true
	check(chest_mesh,"visible physical chest mesh")
	check(solo.dig_block(C)==30 and solo_loot(solo,C,30)==1 and solo.stock(30)==before_chest,"empty chest also physically drops through direct dig")
	# Legacy aggregate overflow: 35 full stacks, still under world ground cap.
	solo.chest_contents[D]={5:[2240,[]]}
	solo.chest_slot_layouts[D]=solo.CHEST_LAYOUT.reconcile(solo.chest_contents[D])
	check(solo.chest_slot_layouts[D].size()==35,"legacy overflow remains accessible")
	check(solo.dig_block(D)==30 and solo_loot(solo,D,5)==2240 and solo_loot(solo,D,30)==1,"legacy overflow spilled in legal piles")
	# Capacity refusal is atomic: fill the remaining allowance with valid piles.
	var total:=0
	for id:int in solo.apple_drops:total+=solo.drop_amount(id)
	var cap_ids:Array[int]=[]
	while total<STORE.MAX_GROUND_ITEMS:
		var n:=mini(64,STORE.MAX_GROUND_ITEMS-total)
		var id:int=solo.next_apple_id
		solo.drop_item(Vector3i(100,20,100),3)
		solo.drop_amounts[id]=n
		solo.drop_batches[id]=[[n,300.0]]
		cap_ids.append(id)
		total+=n
	var before:Dictionary=solo.chest_contents[B].duplicate(true)
	check(solo.dig_block(B)==0 and solo.block_at(B)==30 and solo.chest_contents[B]==before,"full ground refuses break without losing or moving items")
	for id in cap_ids:solo.remove_drop(id)
	check(solo.save_lab(),"save loot and surviving chest")
	solo.queue_free()
	await process_frame
	solo=load("res://lab.tscn").instantiate()
	solo.load_lab(true)
	root.add_child(solo)
	solo.set_physics_process(false)
	await physics_frame
	check(solo_loot(solo,A,5)==1664 and solo_loot(solo,A,30)==1 and solo_loot(solo,D,5)==2240 and STORE.chest_count(solo.chest_contents[B],3)==4,"reload ground and other chest stock")
	wears.clear()
	for id:int in solo.apple_drops:
		if int(solo.drop_kinds[id])==17:wears.append(int(solo.drop_club_durability[id]))
	wears.sort()
	check(wears==[7,12],"wear survives reload")
	var saved_chest:int=solo.stock(30)
	solo.player.position=Vector3(C)+Vector3(.5,0,.5)
	solo.ensure_near(solo.player.position)
	for _i in range(16):solo.update_apples(.10)
	check(solo.stock(30)==saved_chest+1 and solo_loot(solo,C,30)==0,"walk over and pick up empty chest normally after grace")
	solo.queue_free()
	await process_frame
	var host:=peer(true)
	var one:=peer(false,"one")
	var two:=peer(false,"two")
	if not check(host!=null and one!=null and two!=null and await wait_for(func():return one.ready_for_play and two.ready_for_play),"real host and two guest ENet"):quit(1);return
	host.set_process(false)
	var id1:int=one.multiplayer.get_unique_id()
	var id2:int=two.multiplayer.get_unique_id()
	for cell:Vector3i in [A,B,C]:
		host._apply_block(cell+Vector3i.DOWN,3,0,0,0)
		for id in [id1,id2]:host._commit_block.rpc_id(id,cell+Vector3i.DOWN,3,0,0,0)
		host.game.player.position=Vector3(cell)+Vector3(.5,0,-1.5)
		check(host._stock_add(1,30,1),"host chest stock")
		await create_timer(.12).timeout
		host.request_block(true,cell,30)
	check(await wait_for(func():return host.game.chest_pair_for(A)==B and two.game.chest_pair_for(B)==A),"LAN paired chest placement")
	host.game.player.position=Vector3(A)+Vector3(.5,0,-1.5)
	one.game.player.position=Vector3(A)+Vector3(-1.5,0,.5)
	two.game.player.position=Vector3(B)+Vector3(.5,0,2.0)
	await create_timer(.4).timeout
	check(host._stock_add(id1,5,66) and host._stock_add(id2,3,4),"guest resources")
	host._send_stock(id1);host._send_stock(id2)
	await create_timer(.2).timeout
	one.request_chest_transfer(A,5,true,64,NONE,0,A,0)
	await create_timer(.15).timeout
	one.request_chest_transfer(A,5,true,2,NONE,0,A,1)
	two.request_chest_transfer(B,3,true,4,NONE,0,B,0)
	check(await wait_for(func():return int(host.shared_chests.get(A,{}).get(5,0))==66 and int(host.shared_chests.get(B,{}).get(3,0))==4),"two peers independent physical deposits")
	# Full legacy-compatible physical layout; host fixture augments only A.
	var full_rows:Array=[]
	for _i in range(28):full_rows.append([5,64,0])
	host._publish_chest_slots(A,full_rows)
	check(await wait_for(func():return int(one.shared_chests.get(A,{}).get(5,0))==1792 and int(two.shared_chests.get(A,{}).get(5,0))==1792),"full 28x64 target half replicated")
	one.game.open_storage(B,30)
	two.game.open_storage(B,30)
	check(await wait_for(func():return host.chest_viewers.has(id1) and host.chest_viewers.has(id2)),"both viewers open same unified chest")
	# Withdraw once before concurrent host break; preserve exact total.
	await create_timer(.15).timeout
	one.request_chest_transfer(B,5,false,2,A,0,NONE,-1,1)
	check(await wait_for(func():return int(host.shared_chests[A].get(5,0))==1790),"guest withdrawal before break")
	var p1_before:int=host.inventories[id1].get(5,0)
	var p2_before:int=host.inventories[id2].get(3,0)
	host.request_mining_begin(A,0)
	await create_timer(.65).timeout
	# The second guest submits a withdrawal in the same frame the host
	# commits the break. It must not mutate the now-single surviving half
	# through the stale 56-slot view after the atomic host commit.
	two.request_chest_transfer(B,3,false,1,B)
	host.request_mining_finish(A,0)
	await create_timer(.2).timeout
	check(await wait_for(func():return host.game.block_at(A)==0 and one.game.block_at(A)==0 and two.game.block_at(A)==0),"timed host break replicated during guest request")
	check(not host.shared_chests.has(A) and not host.shared_chest_slots.has(A) and not one.shared_chests.has(A) and not two.shared_chests.has(A),"aggregate and metadata cleared on all peers")
	check(host.game.block_at(B)==30 and two.game.chest_pair_for(B)==B and int(host.shared_chests[B][3])==4,"other physical half unchanged")
	check(not one.game.inventory_open and not two.game.inventory_open and not host.chest_viewers.has(id1) and not host.chest_viewers.has(id2),"both old views invalidated")
	check(lan_loot(host,A,30)==1 and lan_loot(host,A,5)==1790 and int(host.inventories[id1].get(5,0))==p1_before and int(host.inventories[id2].get(3,0))==p2_before,"exact spill without touching inventories")
	await create_timer(.12).timeout
	one.request_chest_transfer(B,3,false,1,B)
	two.request_chest_reposition(B,B,0,B,1,3,1)
	await create_timer(.3).timeout
	check(int(host.shared_chests[B][3])==4 and int(host.inventories[id1].get(3,0))==0,"stale surviving-half requests denied")
	one.game.open_storage(B,30)
	await create_timer(.25).timeout
	one.request_chest_transfer(B,3,false,1,B)
	check(await wait_for(func():return int(host.shared_chests[B][3])==3 and int(host.inventories[id1].get(3,0))==1),"explicit reopen accepts new transfer")
	# LAN durable chest prohibition remains.
	check(host._give_ground_tool(id1,17,8,1),"durable tool stock fixture")
	host._send_stock(id1);host._send_tools(id1)
	one.request_chest_transfer(B,17,true,1)
	await create_timer(.2).timeout
	check(not host.shared_chests[B].has(17) and int(host.inventories[id1].get(17,0))==1,"LAN durable chest forbidden")
	one.game.set_inventory(false)
	# Capacity check with legal staged piles; keep all old drops undisturbed.
	var cap_drop_ids:Array[int]=[]
	var rows:Array=[]
	var remaining:int=STORE.MAX_GROUND_ITEMS-host.ground_item_total
	while remaining>0:
		var n:=mini(remaining,64)
		rows.append([3,n,0]);remaining-=n
	var first_cap:int=host.next_ground_drop_id
	host._spawn_chest_spill(Vector3i(100,20,100),rows)
	for did:int in host.ground_drops:
		if did>=first_cap:cap_drop_ids.append(did)
	host.game.player.position=Vector3(B)+Vector3(.5,0,-1.5)
	await lan_break(host,B)
	check(host.game.block_at(B)==30 and int(host.shared_chests[B][3])==3 and str(host.mining_feedback_for(host.mining_request_serial).get("status",""))=="chest_no_space","host capacity refusal leaves contents and block and gives specific feedback")
	for did in cap_drop_ids:
		host.ground_item_total-=int(host.ground_drops[did]["amount"])
		host.ground_drops.erase(did)
	host._publish_ground_drops([],cap_drop_ids)
	# Empty separate chest broken through guest timed mining, no direct inventory.
	two.game.player.position=Vector3(C)+Vector3(.5,0,-1.5)
	await create_timer(.35).timeout
	var guest_chests:int=host.inventories[id2].get(30,0)
	await lan_break(two,C)
	check(await wait_for(func():return host.game.block_at(C)==0 and two.game.block_at(C)==0),"guest timed empty break")
	check(lan_loot(host,C,30)==1 and int(host.inventories[id2].get(30,0))==guest_chests,"empty chest drop no direct inventory")
	check(host.save_now(),"authoritative save after spill")
	await close_peer(two);await close_peer(one);await close_peer(host)
	await create_timer(.2).timeout
	host=peer(true);one=peer(false,"one");two=peer(false,"two")
	if not check(host!=null and one!=null and two!=null and await wait_for(func():return one.ready_for_play and two.ready_for_play),"reload all three peers"):quit(1);return
	host.set_process(false)
	check(host.game.block_at(A)==0 and host.game.block_at(C)==0 and int(host.shared_chests[B][3])==3 and lan_loot(host,A,30)==1 and lan_loot(host,A,5)==1790 and lan_loot(host,C,30)==1,"ground and surviving half persisted")
	id2=two.multiplayer.get_unique_id()
	host.game.player.position=Vector3(-8,15,-8)
	guest_chests=int(host.inventories[id2].get(30,0))
	two.game.player.position=Vector3(C)+Vector3(.5,0,.5)
	await create_timer(.35).timeout
	for _i in range(16):host._advance_ground_drops(.10)
	check(await wait_for(func():return int(host.inventories[id2].get(30,0))==guest_chests+1 and two.game.stock(30)==guest_chests+1 and lan_loot(host,C,30)==0),"guest walks over empty chest and collects once after grace")
	await close_peer(two);await close_peer(one);await close_peer(host)
	print("CHEST SPILL TEST ERRORS ",errors)
	quit(0 if errors==0 else 1)
