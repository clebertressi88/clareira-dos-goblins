extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
var errors:=0
var count:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:errors+=1;printerr("FOOD ANIMATION FAIL: "+label)
	else:print("FOOD ANIMATION OK: "+label)
	return ok
func until(test:Callable)->bool:
	for i in range(140):
		if test.call():return true
		await create_timer(.08).timeout
	return test.call()
func peer(hosting:bool)->Node:
	count+=1
	var view:=SubViewport.new();view.name="FoodView"+str(count);view.own_world_3d=true;view.size=Vector2i(1280,720);root.add_child(view)
	var g:Node=load("res://lab.tscn").instantiate();g.name="FoodGame"+str(count);view.add_child(g);g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var l:=LAN.new();l.name="LAN";g.add_child(l);g.lan=l
	if not l.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Food test"):return null
	l.set_physics_process(false);return l
func run()->void:
	Engine.max_fps=60
	var solo:Node=load("res://lab.tscn").instantiate();root.add_child(solo);solo.set_physics_process(false);await process_frame
	var foods:Array[int]=[8,45,61,62,74]
	for k:int in foods:
		solo.hunger=30
		solo.change_stock(k,1)
		solo.refresh_inventory()
		check(solo.assign_slot(1,k),"solo selected real food "+str(k))
		solo.selected=1
		var initial:int=solo.stock(k)
		var ate:bool=solo.eat_apple() if k==8 else solo.eat_crop_food(k)
		check(ate and solo.stock(k)==initial-1 and solo.food_eat_kind==k,"accepted once; last item still visually held")
		var base:Vector3=solo.MINING_VIEW_IDLE
		solo.update_mining_view_pose(.23)
		check(solo.mining_view_kind==k and solo.mining_view_tool.visible and solo.food_eat_beats==1 and solo.mining_view_pose_position.distance_to(base)>.25,"first bite moves real food and arm")
		solo.update_mining_view_pose(.21)
		check(solo.mining_view_pose_position.distance_to(base)<.08,"returns toward rest")
		solo.update_mining_view_pose(.23)
		check(solo.food_eat_beats==2 and solo.mining_view_pose_position.distance_to(base)>.25,"second bite")
		solo.update_mining_view_pose(.44)
		check(solo.food_eat_beats==3,"third bite")
		solo.update_mining_view_pose(.22)
		check(solo.food_eat_kind==0 and solo.stock(k)==initial-1,"animation ends, no additional consumption")
	solo.hunger=100;solo.change_stock(8,1);solo.refresh_inventory();solo.assign_slot(1,8)
	check(not solo.eat_apple() and solo.food_eat_kind==0,"full hunger refused no gesture")
	solo.hunger=40;solo.eat_apple();solo.selected=2;solo.advance_food_eating(.1)
	check(solo.food_eat_kind==0,"slot change cancels")
	solo.hunger=40;solo.selected=1;solo.change_stock(8,1);solo.refresh_inventory();solo.assign_slot(1,8);solo.eat_apple();solo.begin_sleep_presentation()
	check(solo.food_eat_kind==0,"sleep cancels")
	solo.clear_sleep_presentation();solo.hunger=40;solo.change_stock(8,1);solo.refresh_inventory();solo.assign_slot(1,8);solo.eat_apple();solo.reset_survival()
	check(solo.food_eat_kind==0,"death/survival reset cancels")
	solo.queue_free();await process_frame
	prefix="user://food_animation_"+STORE.token()
	var h:=peer(true);var j:=peer(false)
	if not check(h!=null and j!=null and await until(func():return j.ready_for_play and h.participants.size()==2),"actual ENet host and guest"):quit(1);return
	var id:int=j.multiplayer.get_unique_id();var a:Node=h.game;var b:Node=j.game
	check(await until(func():return h.avatars.has(id) and j.avatars.has(1)),"both remote avatars ready")
	var r:Dictionary=h.profiles[h.participants[id]]
	r["hunger"]=45.0
	h._stock_add(id,8,1);h._send_stock(id)
	check(await until(func():return b.stock(8)>0 and b.hunger<99),"host stock and hunger arrived")
	b.assign_slot(1,8);b.selected=1
	check(await until(func():return h._selected_source(id,8)==1 and not j.hotbar_pending),"guest selection confirmed")
	var initial:int=b.stock(8)
	for g:Node in [a,b]:
		g.game_sfx.set_level(.65,false)
		g.game_sfx.recent.clear()
		g.game_sfx.played_counts.clear()
		for voice:Node in g.game_sfx.local_players+g.game_sfx.world_players:voice.stop()
	j.request_eat(8)
	check(b.food_eat_kind==0,"guest cannot animate before authority")
	check(await until(func():return b.food_eat_kind==8 and b.stock(8)==initial-1 and h.avatars[id].has_meta("food_kind")),"accepted remote stock plus local and avatar events")
	var av:StaticBody3D=h.avatars[id]
	h.set_process(false)
	var vis:MeshInstance3D=av.get_node("PlayerVisual")
	var arm:Node3D=vis.get_node_or_null("EatingArm")
	check(is_instance_valid(arm) and is_equal_approx(av.get_child(0).shape.height,1.65),"separate animated arm retains collider")
	h._advance_avatar_food(av,.23)
	var food:MeshInstance3D=vis.get_node("HeldItem")
	print("Remote food center ",food.transform*food.mesh.get_aabb().get_center()," mouth ",Vector3(0,1.41,-.16))
	check(is_instance_valid(arm) and arm.rotation.length()>.3 and food.visible and (food.transform*food.mesh.get_aabb().get_center()).distance_to(Vector3(0,1.41,-.16))<.30,"remote arm raises food toward mouth")
	# Guest view is tested on actual input pose without changing camera geometry.
	b.update_mining_view_pose(.23)
	check(b.food_eat_beats==1 and b.mining_view_kind==8,"LAN local actual hand first bite")
	check(a.game_sfx.played_counts.get("chew",0)==1 and b.game_sfx.played_counts.get("chew",0)==1,"first bite emits exactly one spatial and one local sound")
	await create_timer(.46).timeout
	h._advance_avatar_food(av,.44);b.update_mining_view_pose(.44)
	check(a.game_sfx.played_counts.get("chew",0)==2 and b.game_sfx.played_counts.get("chew",0)==2,"second bite plays exactly once per view")
	await create_timer(.46).timeout
	h._advance_avatar_food(av,.44);b.update_mining_view_pose(.44)
	check(a.game_sfx.played_counts.get("chew",0)==3 and b.game_sfx.played_counts.get("chew",0)==3,"third bite plays exactly once per view")
	h._advance_avatar_food(av,.25)
	b.update_mining_view_pose(.25)
	h.set_process(true)
	check(not av.has_meta("food_kind") and vis.get_node_or_null("EatingArm")==null and b.food_eat_kind==0 and b.stock(8)==initial-1,"remote and local finish, no duplicate stock use")
	r["hunger"]=100.0
	j.request_eat(8)
	await create_timer(.25).timeout
	check(not av.has_meta("food_kind") and b.food_eat_kind==0 and a.game_sfx.played_counts.get("chew",0)==3 and b.game_sfx.played_counts.get("chew",0)==3,"denied request does not animate or sound")
	j.set_process(false);h.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close();b.get_parent().queue_free();a.get_parent().queue_free();await process_frame
	print("FOOD ANIMATION ERRORS ",errors);quit(0 if errors==0 else 1)
