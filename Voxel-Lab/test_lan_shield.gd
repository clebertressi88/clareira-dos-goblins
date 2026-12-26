extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const SHIELD:=54
const PATTERN:Array=[10,43,10,10,10,10,0,10,0]
const BENCH:=Vector3i(4,20,4)
var prefix:String
var errors:=0
var count:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:
		errors+=1
		printerr("LAN SHIELD FAIL: "+msg)
	else:print("LAN SHIELD PASS: "+msg)
	return ok
func until(test:Callable,seconds:float=10.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if test.call():return true
		await create_timer(.05).timeout
	return test.call()
func right(pressed:bool)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.pressed=pressed
	Input.parse_input_event(e)
	await process_frame
func peer(hosting:bool)->Node:
	count+=1
	var view:=SubViewport.new()
	view.name="ShieldView"+str(count)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="ShieldWorld"+str(count)
	view.add_child(g)
	g.set_physics_process(false)
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s)
	g.lan=s
	if not s.start(g,hosting,"127.0.0.1",true,prefix+"_host.json",prefix+"_guest.json","Shield"):return null
	return s
func close_pair(h:Node,g:Node)->void:
	h.set_process(false);g.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	g.multiplayer.multiplayer_peer.close()
	h.multiplayer.multiplayer_peer.close()
	g.game.get_parent().queue_free()
	h.game.get_parent().queue_free()
	await process_frame
	await create_timer(.2).timeout
func wear(h:Node,id:int)->Array:
	return STORE.tools_from_rows(h.profiles[h.participants[id]].get("tools",[])).get(SHIELD,[])
func health(h:Node,id:int)->int:
	return int(h.game.health) if id==1 else int(h.profiles[h.participants[id]]["health"])
func reset_health(h:Node,g:Node,id:int)->void:
	h.game.health=100
	h.profiles[h.participants[1]]["health"]=100
	h.profiles[h.participants[id]]["health"]=100
	g.game.health=100
	await create_timer(.2).timeout
func place(h:Node,g:Node,hpos:Vector3,gpos:Vector3,hyaw:float=0.0,gyaw:float=0.0)->bool:
	h.game.player.position=hpos
	h.game.player.rotation.y=hyaw
	g.game.player.position=gpos
	g.game.player.rotation.y=gyaw
	h._capture_host()
	var id:int=g.multiplayer.get_unique_id()
	return await until(func():return h.positions[id].distance_to(gpos)<.1 and absf(float(h.rotations[id])-gyaw)<.01)
func select(h:Node,s:Node,id:int,slot:int,kind:int)->bool:
	if s.game.slot_items[slot-1]!=kind:
		var source:=-1
		for i in range(s.game.backpack_slots.size()):
			if int(s.game.backpack_slots[i][0])==kind:source=i;break
		if source<0 or not s.game._move_hotbar(0,slot,kind,1,0,source,-1):return false
	s.game.selected=slot
	return await until(func():return not s.hotbar_pending and h._held_item_kind(id)==kind and s.game.selected_material()==kind)
func run()->void:
	Engine.max_fps=60
	check(STORE.tool_max(SHIELD)==55 and STORE.inventory_stack_size(SHIELD)==1 and LAN.craft_preview(PATTERN)==Vector2i(SHIELD,1),"solo/LAN exact recipe and 55-use durability")
	var solo:Node=load("res://lab.tscn").instantiate()
	root.add_child(solo)
	solo.set_physics_process(false)
	solo.grant_tool(SHIELD,55)
	solo.assign_slot(1,SHIELD)
	solo.player.rotation.y=0.0
	check(solo.combat_damage_amount(20,solo.player.position+Vector3.FORWARD*2,true)==6 and solo.tool_remaining(SHIELD)==54,"solo frontal reduction unchanged")
	check(solo.combat_damage_amount(20,solo.player.position+Vector3.BACK*2,true)==20 and solo.tool_remaining(SHIELD)==54,"solo rear attack unchanged")
	solo.queue_free()
	await process_frame
	prefix="user://lan_shield_"+STORE.token()
	var h:=peer(true)
	var g:=peer(false)
	if not check(h!=null and g!=null and await until(func():return g.ready_for_play and h.participants.size()==2,20.0),"ENet ready separate physics worlds"):quit(1);return
	var id:int=g.multiplayer.get_unique_id()
	if not check(await place(h,g,Vector3(5.5,20,3.5),Vector3(5.5,20,5.5)),"front combat pose accepted"):quit(1);return
	h.game.changes[BENCH]=15
	g.game.changes[BENCH]=15
	for i in [1,id]:
		check(h._stock_add(i,10,12) and h._stock_add(i,43,2),"craft materials")
		h._send_stock(i)
	check(await until(func():return g.game.stock(10)>=12 and g.game.stock(43)>=2),"guest materials received")
	g.request_craft(PATTERN,1,Vector3i(100,100,100))
	check(await until(func():return not g.craft_pending) and g.game.stock(SHIELD)==0,"out of reach bench denied")
	await create_timer(.2).timeout
	for s:Node in [h,g]:
		s.request_craft(PATTERN,2,BENCH)
		check(await until(func():return s.game.stock(SHIELD)==2 and s.game.equipment_items(SHIELD)==[55,55]),"two physical shields crafted on valid bench")
		await create_timer(.2).timeout
	check(g.game.assign_slot(1,SHIELD) and await until(func():return not g.hotbar_pending and h._held_item_kind(id)==SHIELD and g.game.selected_material()==SHIELD),"duplicate durable click selects real slot")
	check(g.game.stock(SHIELD)==2 and wear(h,id)==[55,55] and STORE.valid_profile(h.profiles[h.participants[id]]),"guest valid durable stock")
	check(await until(func():return h.avatars.has(id) and h.avatars[id].get_node("PlayerVisual/HeldItem").get_meta("held_kind",0)==SHIELD and h.avatars[id].get_node("PlayerVisual/HeldItem").visible),"remote shield uses existing visible mesh")
	await right(true)
	check(await until(func():return g.game.shield_is_held() and h._shield_active(id)),"actual held right-button pose validated by host")
	var before:=health(h,id)
	h.request_attack(id)
	check(await until(func():return g.game.health==before-6 and wear(h,id)==[54,55] and g.game.tool_remaining(SHIELD)==54),"front PvP 20→6, one wear exact physical slot")
	await create_timer(.5).timeout
	check(await place(h,g,Vector3(5.5,20,7.5),Vector3(5.5,20,5.5)),"rear combat pose")
	before=health(h,id)
	h.request_attack(id)
	check(await until(func():return g.game.health==before-20) and wear(h,id)==[54,55],"rear attack not blocked/no wear")
	await right(false)
	check(await until(func():return not h._shield_active(id)),"release clears block")
	check(await place(h,g,Vector3(5.5,20,3.5),Vector3(5.5,20,5.5)),"front position restored")
	await create_timer(.5).timeout
	before=health(h,id)
	h.request_attack(id)
	check(await until(func():return g.game.health==before-20) and wear(h,id)==[54,55],"released shield takes full damage")
	await right(true)
	check(await until(func():return h._shield_active(id)),"stance re-established")
	g.set_process(false)
	await create_timer(.6).timeout
	check(not h._shield_active(id),"stale guest stance expires")
	g.set_process(true)
	check(await until(func():return h._shield_active(id)),"fresh pose restores stance")
	g.game.set_inventory(true)
	check(await until(func():return not h._shield_active(id)),"inventory UI cancels stance")
	g.game.set_inventory(false)
	check(await until(func():return h._shield_active(id)),"closing UI resumes actual held button")
	before=health(h,id)
	h.mob_damage_player(id,10,Vector3(5.5,20,3.5),"Ataque do goblin")
	check(await until(func():return g.game.health==before-3 and wear(h,id)==[53,55]),"mob authoritative front damage 10→3 and wear")
	before=health(h,id)
	h._apply_survival_damage(id,10,"Afogamento")
	check(await until(func():return g.game.health==before-10) and wear(h,id)==[53,55],"survival damage shield-independent")
	await reset_health(h,g,id)
	# Break the selected instance; a separate full shield remains in bag.
	var record:Dictionary=h.profiles[h.participants[id]]
	var tools:=STORE.tools_from_rows(record["tools"])
	tools[SHIELD][0]=1
	record["tools"]=STORE.tool_rows(tools)
	h._send_tools(id)
	check(await until(func():return g.game.tool_remaining(SHIELD)==1 and h._shield_active(id)),"one-use fixture synced")
	before=health(h,id)
	h.mob_damage_player(id,10,Vector3(5.5,20,3.5),"Ataque do goblin")
	check(await until(func():return g.game.health==before-3 and g.game.stock(SHIELD)==1 and g.game.selected_material()==0 and wear(h,id)==[55]),"last use breaks only selected instance")
	check(not h._shield_active(id) and STORE.valid_profile(h.profiles[h.participants[id]]),"empty selected slot cannot protect; valid inventory")
	check(g.game.backpack_slots==h.profiles[h.participants[id]]["backpack_slots"],"durable break preserves exact guest/host backpack cell")
	# Even a forged true pose with no shield selected cannot grant defense.
	g.set_process(false)
	var claim:Dictionary=g.game.lan_capture_profile()
	claim["shield_block"]=true
	claim["drown_ack"]=g.local_drown_serial
	claim["admin_tp_ack"]=g.local_admin_tp_serial
	g._submit_pose.rpc_id(1,claim)
	await create_timer(.2).timeout
	check(not h._shield_active(id),"forged stance without selected shield rejected")
	g.set_process(true)
	await right(false)
	check(await select(h,g,id,1,SHIELD),"remaining shield equipped")
	check(await select(h,h,1,1,SHIELD),"host shield equipped")
	check(await place(h,g,Vector3(5.5,20,3.5),Vector3(5.5,20,5.5),PI,0.0),"host faces guest")
	await reset_health(h,g,id)
	await right(true)
	check(h.game.shield_is_held() and h._shield_active(1),"local host input checked without guest report")
	before=health(h,1)
	g.request_attack(1)
	check(await until(func():return h.game.health==before-6 and wear(h,1)==[54,55]),"guest actual PvP attack blocked by host")
	await right(false)
	check(await until(func():return not h._shield_active(1) and not h._shield_active(id)),"release both")
	check(h.save_now(),"durable profiles saved")
	await close_pair(h,g)
	h=peer(true);g=peer(false)
	if not check(h!=null and g!=null and await until(func():return g.ready_for_play and h.participants.size()==2,20.0),"reconnect saved world"):quit(1);return
	id=g.multiplayer.get_unique_id()
	check(wear(h,1)==[54,55] and wear(h,id)==[55] and g.game.stock(SHIELD)==1 and g.game.tool_remaining(SHIELD)==55,"exact remaining shields and wear after reconnect")
	check(not h._shield_active(1) and not h._shield_active(id) and not h.profiles[h.participants[id]].has("shield_block") and not h.profiles["host"].has("shield_block"),"no persisted stance")
	await close_pair(h,g)
	print("LAN SHIELD TEST errors=",errors)
	quit(0 if errors==0 else 1)
