extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const BOWL:=73
const STEW:=74
const BOWL_PATTERN:=[0,10,0,0,10,0,0,10,0]
const STEW_PATTERN:=[45,61,73,0]
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr("STEW FAIL: "+msg)
func clear_stock(g:Node)->void:
	g.slot_items.fill(0);g.slot_amounts.fill(0)
	for kind:int in g.inventory_kinds():
		if g.durable_item(kind):g.equipment_items(kind).clear()
		else:g.change_stock(kind,-g.stock(kind))
func recipe_index(g:Node,kind:int)->int:
	for i in range(g.recipe_patterns.size()):
		if int(g.recipe_patterns[i][0])==kind:return i+1
	return 0
func peer(hosting:bool)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="StewHost" if hosting else "StewGuest"
	root.add_child(g)
	g.set_physics_process(false)
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s)
	g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","StewTest"):return null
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
func fixture(host:Node,id:int,inv:Dictionary,hunger:float,hp:int=100)->void:
	host.inventories[id]=inv.duplicate()
	var record:Dictionary=host.profiles[host.participants[id]]
	record["inventory"]=STORE.inventory_rows(inv)
	record["slots"]=[0,0,0,0,0,0];record["hotbar_amounts"]=[0,0,0,0,0,0]
	record["hunger"]=hunger
	record["health"]=hp
	host._send_stock(id)
	host._send_survival_event(id,0,false,host.positions[id],"Fixture")
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	await physics_frame
	clear_stock(g)
	check(g.item_name(BOWL)=="Gamela de madeira" and g.item_name(STEW)=="Ensopado de legumes" and STORE.inventory_stack_size(BOWL)==64 and STORE.inventory_stack_size(STEW)==64,"two named ordinary stackable items")
	check(LAN.craft_preview(BOWL_PATTERN)==Vector2i(BOWL,1) and LAN.craft_preview(STEW_PATTERN)==Vector2i(STEW,1) and LAN.craft_preview([73,0,61,0,0,45,0,0,0])==Vector2i(STEW,1),"bowl and shapeless stew exact recipes")
	check(LAN.craft_preview([45,61,73,45])==Vector2i.ZERO and LAN.craft_preview([10,0,10,0,10,0,0,0,0])==Vector2i(12,1),"invalid extra food denied; old bucket retained")
	check(g.farm_drop_meshes[BOWL]!=g.farm_drop_meshes[STEW] and g.farm_drop_meshes[STEW].surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()>g.farm_drop_meshes[BOWL].surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(),"separate hollow bowl and visible food mesh")
	g.change_stock(10,3)
	g.set_inventory(true,true)
	var bowl_idx:=recipe_index(g,BOWL)
	check(bowl_idx>0,"workbench recipe book bowl")
	g._select_book_recipe(bowl_idx)
	g.take_craft_result(false)
	check(g.stock(BOWL)==1 and g.stock(10)==0,"three planks make exactly one gamela")
	g.set_inventory(true,false)
	var stew_idx:=recipe_index(g,STEW)
	check(stew_idx>0 and recipe_index(g,BOWL)==0,"inventory stew book, bowl requires bench")
	g._select_book_recipe(stew_idx)
	check(g.craft_result_button.disabled and g.recipe_preview_index==stew_idx,"missing ghost vegetables")
	g.change_stock(45,1);g.change_stock(61,1)
	g._select_book_recipe(stew_idx)
	g.take_craft_result(false)
	check(g.stock(BOWL)==0 and g.stock(45)==0 and g.stock(61)==0 and g.stock(STEW)==1,"solo exact inventory craft")
	g.set_inventory(false)
	g.health=45;g.hunger=20
	check(g.eat_crop_food(STEW) and g.stock(BOWL)==1 and g.stock(STEW)==0 and is_equal_approx(g.hunger,60) and g.health==45,"+40 hunger, returned container, no direct healing")
	check(not g.eat_crop_food(STEW) and g.stock(BOWL)==1,"empty stack cannot duplicate bowl")
	# Full backpack, last stew frees a slot; two stews do not.
	clear_stock(g);g.change_stock(1,1600);g.change_stock(STEW,2);g.hunger=10
	check(g.inventory_occupied()==20 and not g.eat_crop_food(STEW) and g.stock(STEW)==2 and g.hunger==10 and g.stock(BOWL)==0 and g.hit_text.contains("Sem espaço"),"full backpack blocks eating safely")
	g.change_stock(STEW,-1)
	check(g.eat_crop_food(STEW) and g.stock(STEW)==0 and g.stock(BOWL)==1 and g.inventory_occupied()==20,"last stew releases slot and returns empty gamela")
	# A partial bowl stack also allows eating while all 20 slots are used.
	clear_stock(g);g.change_stock(1,1536);g.change_stock(STEW,2);g.change_stock(BOWL,63);g.hunger=10
	check(g.inventory_occupied()==20 and g.eat_crop_food(STEW) and g.stock(BOWL)==64 and g.stock(STEW)==1,"matching partial bowl stack fills exactly to 64")
	g.hunger=100
	check(not g.eat_crop_food(STEW) and g.stock(STEW)==1 and g.stock(BOWL)==64,"full hunger never spends stew")
	g.assign_slot(1,STEW)
	check(g.save_lab(),"solo save stew/bowls")
	clear_stock(g);g.load_lab(true)
	check(g.stock(STEW)==1 and g.stock(BOWL)==64 and g.slot_items[0]==STEW,"solo save restores both types and hotbar")
	# Ordinary chest transfer and Q/pickup are inherited with no loss.
	var c:=Vector3i(2,19,2)
	g.changes[c]=g.CHEST
	check(g.chest_transfer(c,BOWL,true,64)==64 and g.stock(BOWL)==0,"gamela chest deposit")
	check(g.chest_transfer(c,BOWL,false,64)==64 and g.stock(BOWL)==64,"gamela chest withdrawal")
	check(g.drop_selected(),"solo drop stew")
	var drop:int=g.next_apple_id-1
	g.apple_drops[drop]=g.player.position;g.drop_pickup_delay[drop]=0.0
	g.update_apples(0)
	check(g.stock(STEW)==1 and not g.apple_drops.has(drop),"solo pickup stew exactly once")
	g.queue_free()
	await process_frame
	prefix="user://stew_"+STORE.token()
	var host:=peer(true);var guest:=peer(false)
	if host==null or guest==null or not await wait_ready(guest):
		check(false,"ENet peer ready");quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	var pos:Vector3=guest.game.player.position
	var bench:=Vector3i(floori(pos.x)+2,floori(pos.y),floori(pos.z))
	host.game.changes[bench]=15
	fixture(host,id,{10:3,45:1,61:1},20,45)
	await create_timer(.3).timeout
	guest.request_craft(BOWL_PATTERN,1,bench)
	await create_timer(.3).timeout
	check(guest.game.stock(BOWL)==1 and guest.game.stock(10)==0,"LAN authoritative bowl craft")
	guest.request_craft(STEW_PATTERN)
	await create_timer(.3).timeout
	check(guest.game.stock(STEW)==1 and guest.game.stock(BOWL)==0 and guest.game.stock(45)==0 and guest.game.stock(61)==0,"LAN authoritative stew")
	guest.request_eat(STEW)
	await create_timer(.35).timeout
	check(guest.game.stock(STEW)==0 and guest.game.stock(BOWL)==1 and guest.game.hunger>59 and guest.game.hunger<=60 and guest.game.health==45,"LAN nutrition and bowl, not health")
	guest.request_eat(STEW)
	await create_timer(.3).timeout
	check(guest.game.stock(BOWL)==1,"LAN repeated request no second bowl")
	fixture(host,id,{1:1600,STEW:2},10,45)
	await create_timer(.3).timeout
	guest.request_eat(STEW)
	await create_timer(.35).timeout
	check(guest.game.stock(STEW)==2 and guest.game.stock(BOWL)==0 and guest.game.hunger<11 and guest.game.hit_text.contains("Sem espaço"),"LAN full inventory rejects with text")
	fixture(host,id,{1:1600,STEW:1},10,45)
	await create_timer(.3).timeout
	guest.request_eat(STEW)
	await create_timer(.35).timeout
	check(guest.game.stock(STEW)==0 and guest.game.stock(BOWL)==1 and guest.game.inventory_occupied()==20,"LAN last stew frees slot")
	fixture(host,id,{1:1536,BOWL:63,STEW:2},10,45)
	await create_timer(.3).timeout
	guest.request_eat(STEW)
	await create_timer(.35).timeout
	check(guest.game.stock(BOWL)==64 and guest.game.stock(STEW)==1 and guest.game.inventory_occupied()==20,"LAN partial empty bowls fill exactly")
	guest.request_drop(STEW)
	await create_timer(.35).timeout
	var qid:=-1
	for key:int in host.ground_drops:
		if int(host.ground_drops[key].kind)==STEW:qid=key
	check(qid>0 and guest.game.stock(STEW)==0,"LAN Q drop")
	if qid>0:
		guest.game.player.position=host.ground_drops[qid].pos
		await create_timer(2.5).timeout
	check(guest.game.stock(STEW)==1 and not host.ground_drops.has(qid),"LAN pickup exactly one stew")
	check(guest.game.assign_slot(1,STEW),"LAN hotbar assign")
	await create_timer(.3).timeout
	check(host.save_now() and STORE.valid_profile(host.profiles[host.participants[id]]),"LAN save valid")
	await close_pair(host,guest)
	host=peer(true);guest=peer(false)
	if host==null or guest==null or not await wait_ready(guest):
		check(false,"LAN restart");quit(1);return
	check(guest.game.stock(BOWL)==64 and guest.game.stock(STEW)==1 and guest.game.slot_items[0]==STEW,"real ENet restart preserves both and hotbar")
	await close_pair(host,guest)
	print("VEGETABLE STEW TEST errors=",errors)
	quit(1 if errors else 0)
