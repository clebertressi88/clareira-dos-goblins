extends SceneTree
const STORE=preload("res://lan_store.gd")
const FURNACE=preload("res://furnace_queue.gd")
const LAN=preload("res://lan_session.gd")
var game:Node
var errors:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1
		printerr("INVENTORY CAPACITY FAIL: "+label)
	return ok
func clear_stock(g:Node)->void:
	g.slot_items.fill(0)
	g.slot_amounts.fill(0)
	g.backpack_slots.clear()
	for kind:int in g.inventory_kinds():
		if g.durable_item(kind):g.equipment_items(kind).clear()
		else:g.change_stock(kind,-g.stock(kind))
func set_stock(g:Node,kind:int,count:int)->void:
	g.change_stock(kind,count-g.stock(kind))
func settle()->void:
	await process_frame
	await physics_frame
func peer(hosting:bool,prefix:String)->Node:
	var world:Node=load("res://lab.tscn").instantiate()
	world.name="InventoryCapacityHost" if hosting else "InventoryCapacityGuest"
	root.add_child(world)
	world.set_physics_process(false)
	world.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),world.get_path())
	var lan:=LAN.new()
	lan.name="LAN"
	world.add_child(lan)
	world.lan=lan
	if not lan.start(world,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","InvCapacity"):return null
	return lan
func wait_ready(lan:Node)->bool:
	for i in range(100):
		if lan.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await settle()
	clear_stock(game)
	set_stock(game,game.GRASS,1600)
	set_stock(game,game.DIRT,63)
	check(game.inventory_occupied()==20 and game.inventory_room(game.DIRT)==1 and game.inventory_room(game.WOOD)==0,"20 slots, only 1 matching partial available")
	game.set_inventory(true,false)
	await settle()
	check(game.inventory_items.get_child_count()==20 and not game.inventory_prev_page.visible and not game.inventory_next_page.visible,"single visible grid, no paginator")
	var count:=0
	for cell:Control in game.inventory_items.get_children():
		var icon:Control=cell.get_child(0)
		check(int(icon.inventory_amount)<=64,"display each physical stack <=64")
		count+=int(icon.inventory_amount)
	check(count==1279,"all backpack quantities displayed across exactly 20 cells")
	game.assign_slot(1,game.GRASS)
	check(game.inventory_occupied()==20 and int(game.hotbar.amounts[0])==64,"hotbar physical stack separate from backpack")
	game.set_inventory(false)
	var cell:Vector3i=Vector3i(2,18,2)
	game.player.position=Vector3(cell)+Vector3(.5,.8,.5)
	game.ensure_near(game.player.position)
	game.drop_item(cell,game.DIRT)
	var id:int=game.next_apple_id-1
	game.apple_drops[id]=game.player.position
	game.drop_amounts[id]=5
	game.drop_batches[id]=[[3,100.0],[2,200.0]]
	game.update_apples(0.0)
	check(game.stock(game.DIRT)==64 and game.drop_amount(id)==4 and game.drop_batches[id]==[[2,100.0],[2,200.0]],"partial pickup leaves 4 with expiration intact")
	game.update_apples(0.0)
	check(game.stock(game.DIRT)==64 and game.drop_amount(id)==4,"full inventory cannot duplicate pickup")
	game.remove_drop(id)
	# Chest/furnace withdrawals leave exact remainder.
	game.changes[cell]=game.CHEST
	game.chest_contents[cell]={game.DIRT:[5,[]]}
	check(game.chest_transfer(cell,game.DIRT,false,5)==0 and int(game.chest_contents[cell][game.DIRT][0])==5,"chest full rejection no loss")
	set_stock(game,game.DIRT,62)
	check(game.chest_transfer(cell,game.DIRT,false,5)==2 and game.stock(game.DIRT)==64 and int(game.chest_contents[cell][game.DIRT][0])==3,"chest partial withdrawal retains rest")
	check(game.chest_transfer(cell,game.DIRT,true,64)==64 and game.inventory_occupied()==19,"deposit frees one physical slot")
	game.changes[cell]=game.FURNACE
	game.chest_contents.erase(cell)
	var f:=FURNACE.blank()
	f["output"]=game.ITEM_CHARCOAL
	f["output_count"]=5
	game.furnace_states[cell]=f
	set_stock(game,game.ITEM_CHARCOAL,63)
	check(game.furnace_transfer(cell,FURNACE.RESULT,false,0,5) and game.stock(game.ITEM_CHARCOAL)==64 and int(game.furnace_states[cell]["output_count"])==4,"furnace partial output retains four")
	check(not game.furnace_transfer(cell,FURNACE.RESULT,false,0,5) and int(game.furnace_states[cell]["output_count"])==4,"full furnace withdrawal rejected")
	clear_stock(game)
	set_stock(game,game.GRASS,1600)
	set_stock(game,game.WOOD,2)
	game.set_inventory(true,false)
	await settle()
	game._craft_set_slot(0,game.WOOD,2)
	check(game.inventory_occupied()==20 and game.craft_grid_result()==Vector2i(game.PLANKS,4),"craft fixture wood occupies last slot")
	game.take_craft_result(false)
	check(game.stock(game.WOOD)==2 and game.stock(game.PLANKS)==0,"one craft would need 27 slots; atomic rejection")
	game.take_craft_result(true)
	check(game.stock(game.WOOD)==0 and game.stock(game.PLANKS)==8 and game.inventory_occupied()==20,"two batches free wood slot and fit eight output")
	game.set_inventory(false)
	clear_stock(game)
	set_stock(game,game.GRASS,1600)
	game.grant_tool(game.ITEM_WOOD_PICK,12)
	check(game.inventory_occupied()==20 and game.inventory_room(game.ITEM_WOOD_PICK)==0,"durable one per slot")
	# Old save may contain more than 20. No item loss on save or reload;
	# search can retrieve hidden types, then deposits recover space.
	set_stock(game,game.GRASS,1665)
	set_stock(game,game.ITEM_APPLE,3)
	var old:Dictionary=game.inventory_snapshot()
	check(game.inventory_occupied()>20 and game.inventory_room(game.GRASS)==0,"legacy overflow remains, no new pickup")
	check(game.save_lab(),"legacy overflow saves")
	clear_stock(game)
	game.load_lab(true)
	check(old==game.inventory_snapshot(),"legacy overflow restored exact quantities and durability")
	game.set_inventory(true,false)
	game.inventory_search.text=game.item_name(game.ITEM_APPLE)
	game.refresh_inventory()
	check(int(game.inventory_items.get_child(0).get_child(0).inventory_id)==game.ITEM_APPLE and game.inventory_items.get_child_count()==20,"legacy search exposes otherwise hidden types without paginator")
	game.set_inventory(false)
	game.queue_free()
	await process_frame
	# Actual ENet peer communication. Run in-process with separate SceneMultiplayer.
	var prefix:="user://inventory_capacity_test_"+STORE.token()
	var host:=peer(true,prefix)
	var guest:=peer(false,prefix)
	if not check(host!=null and guest!=null and await wait_ready(guest),"actual LAN guest ready"):
		quit(1);return
	var guest_id:int=guest.multiplayer.get_unique_id()
	var inv:Dictionary={1:1600,2:63}
	host.inventories[guest_id]=inv
	host.profiles[host.participants[guest_id]]["inventory"]=STORE.inventory_rows(inv)
	host._send_stock(guest_id)
	await create_timer(.2).timeout
	check(guest.game.inventory_occupied()==20 and guest.game.stock(2)==63,"actual guest receives full inventory")
	check(not host._stock_add(guest_id,5,1) and not host._stock_add(guest_id,2,2),"host denies excess new type and stack")
	check(host._stock_add(guest_id,2,1),"host accepts only matching partial quantity")
	check(not host._give_ground_tool(guest_id,14,20,1),"host rejects durable on full grid")
	host._send_stock(guest_id)
	await create_timer(.2).timeout
	check(guest.game.stock(2)==64 and guest.game.stock(5)==0,"authoritative sync exact")
	# Partial pickup via the actual host physics, no client pickup RPC.
	host.game.player.position=Vector3(cell)+Vector3(20,1,0)
	guest.game.player.position=Vector3(cell)+Vector3(.5,1,.5)
	await create_timer(.3).timeout
	host._stock_add(guest_id,2,-1)
	var ground_id:int=host.next_ground_drop_id
	host.next_ground_drop_id+=1
	host.ground_drops[ground_id]={"pos":guest.game.player.position,"kind":2,"amount":5,"delay":0.0,"batches":[[3,100.0],[2,200.0]]}
	host.ground_item_total+=5
	host._advance_ground_drops(0.0)
	check(int(host.inventories[guest_id][2])==64 and int(host.ground_drops[ground_id]["amount"])==4,"LAN actual partial pickup preserves remainder")
	check(host.ground_drops[ground_id]["batches"]==[[2,100.0],[2,200.0]],"LAN pickup retains original expirations")
	host.ground_item_total-=4
	host.ground_drops.erase(ground_id)
	host._publish_ground_drops([],[ground_id])
	host._send_stock(guest_id)
	# Chest and furnace operations use same authority room, direct host
	# invocation of server entry points after setting reachable target.
	host.game.changes[cell]=30
	host.shared_chests[cell]={2:5}
	guest.game.player.position=Vector3(cell)+Vector3(.5,1,.5)
	host.positions[guest_id]=guest.game.player.position
	await create_timer(.3).timeout
	host._apply_chest_transfer(guest_id,cell,2,false,5)
	check(int(host.shared_chests[cell][2])==5 and int(inv[2])==64,"LAN full chest unchanged")
	host._stock_add(guest_id,2,-2)
	await create_timer(.12).timeout
	host._apply_chest_transfer(guest_id,cell,2,false,5)
	check(int(host.shared_chests[cell][2])==3 and int(host.inventories[guest_id][2])==64,"LAN chest partial authoritative: "+str([host.shared_chests[cell],host.inventories[guest_id],host.positions[guest_id]]))
	host.game.changes[cell]=31
	host.shared_chests.erase(cell)
	var lf:=FURNACE.blank()
	lf["output"]=36
	lf["output_count"]=5
	host.shared_furnaces[cell]=lf
	check(not host._change_furnace_stack(guest_id,cell,FURNACE.RESULT,false,0,5),"LAN full furnace unchanged")
	host._stock_add(guest_id,2,-64)
	host._stock_add(guest_id,36,63)
	check(host._change_furnace_stack(guest_id,cell,FURNACE.RESULT,false,0,5) and int(host.inventories[guest_id][36])==64 and int(host.shared_furnaces[cell]["output_count"])==4,"LAN furnace partial")
	# Full inventory + two wood: one-batch reject; two-batch success.
	host.inventories[guest_id]={1:1600,5:2}
	host.profiles[host.participants[guest_id]]["inventory"]=STORE.inventory_rows(host.inventories[guest_id])
	await create_timer(.12).timeout
	host._apply_craft(guest_id,[5,0,0,0],1)
	check(int(host.inventories[guest_id].get(5,0))==2 and int(host.inventories[guest_id].get(10,0))==0,"LAN single craft lacks slot")
	await create_timer(.12).timeout
	host._apply_craft(guest_id,[5,0,0,0],2)
	check(int(host.inventories[guest_id].get(5,0))==0 and int(host.inventories[guest_id].get(10,0))==8,"LAN batch craft fits after consume")
	await create_timer(.2).timeout
	check(guest.game.stock(5)==0 and guest.game.stock(10)==8,"LAN result state synced")
	check(host.save_now(),"authority persists capacity: "+str(host.status))
	guest.set_process(false)
	host.set_process(false)
	guest.multiplayer.multiplayer_peer.close()
	host.multiplayer.multiplayer_peer.close()
	print("INVENTORY CAPACITY TEST errors=",errors)
	quit(0 if errors==0 else 1)
