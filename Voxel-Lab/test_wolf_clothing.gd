extends SceneTree
const WOLF=preload("res://wolf_clothing.gd")
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr("WOLF FAIL: "+msg)
	else:print("WOLF OK: "+msg)
func peer(hosting:bool)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="WolfHost" if hosting else "WolfGuest"
	root.add_child(g)
	g.set_physics_process(false)
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s)
	g.lan=s
	if not s.start(g,hosting,"127.0.0.1",true,prefix+"_host.json",prefix+"_guest.json","WolfTest"):return null
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	await physics_frame
	for k:int in g.inventory_kinds():
		if g.durable_item(k):g.equipment_items(k).clear()
		else:g.change_stock(k,-g.stock(k))
	var creature=g.mob_manager
	var pos:Vector3=g.player.position+Vector3(3,0,0)
	var wolf:Node=creature.create_creature("wolf",pos)
	var id:int=wolf.get_meta("creature_id")
	var prior:int=g.next_apple_id
	check(creature.hurt_creature(wolf,70,true) and not creature.hurt_creature_by_mob(id,70),"player lethal drop exactly once")
	check(g.next_apple_id==prior+1 and int(g.drop_kinds[prior])==67,"physical wolf pelt")
	g.drop_pickup_delay[prior]=0.0
	g.apple_drops[prior]=g.player.position
	g.update_apples(0.0)
	check(g.stock(67)==1 and not g.apple_drops.has(prior),"physical pelt pickup")
	wolf=creature.create_creature("wolf",pos)
	id=int(wolf.get_meta("creature_id"))
	prior=g.next_apple_id
	check(creature.hurt_creature_by_mob(id,70) and not creature.hurt_creature_by_mob(id,70) and int(g.drop_kinds[prior])==67,"goblin lethal drop once")
	g.change_stock(67,62)
	g.change_stock(g.GRASS,1600)
	g.apple_drops[prior]=g.player.position
	g.drop_pickup_delay[prior]=0.0
	g.update_apples(0.0)
	check(g.stock(67)==64 and not g.apple_drops.has(prior),"last partial stack slot receives wolf hide")
	g.drop_wolf_hide(g.player.position)
	prior=g.next_apple_id-1
	g.drop_pickup_delay[prior]=0.0
	g.apple_drops[prior]=g.player.position
	g.update_apples(0.0)
	check(g.stock(67)==64 and g.apple_drops.has(prior),"full backpack leaves physical drop intact")
	g.remove_drop(prior)
	g.change_stock(g.GRASS,-1600)
	g.change_stock(67,-51)
	g.craft_at_bench=true
	for k:int in WOLF.ITEMS:
		check(g.craft_recipe(k) and g.stock(k)==1 and g.toggle_armor(k) and g.stock(k)==0,"solo craft/equip "+str(k))
	check(g.stock(67)==0 and g.armor_protection()==25,"13 hides total; 25% protection")
	check(g.combat_damage_amount(20,pos,false)==15 and g.worn_armor[69]==59,"solo damage and wear")
	check(g.toggle_armor(69) and g.tool_remaining(69)==59 and g.toggle_armor(69),"unequip/re-equip retains uses")
	check(g.save_lab(),"save wolf armor")
	g.worn_armor.clear()
	g.load_lab(true)
	check(g.armor_protection()==25 and g.worn_armor[69]==59,"reload armor exact")
	g.queue_free()
	await process_frame
	prefix="user://wolf_clothing_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if host==null or guest==null:
		check(false,"LAN boot");quit(1);return
	check(await wait_ready(guest),"real ENet ready")
	var guest_id:int=guest.multiplayer.get_unique_id()
	var bench:=Vector3i(floori(guest.game.player.position.x)+2,floori(guest.game.player.position.y),floori(guest.game.player.position.z))
	host.game.changes[bench]=15
	host.inventories[guest_id][67]=13
	host.profiles[host.participants[guest_id]]["inventory"]=STORE.inventory_rows(host.inventories[guest_id])
	host._send_stock(guest_id)
	await create_timer(.4).timeout
	for k:int in WOLF.ITEMS:
		guest.request_craft(WOLF.PATTERNS[k],1,bench)
		await create_timer(.25).timeout
		check(guest.game.stock(k)==1,"LAN craft "+str(k))
		guest.request_wolf_armor(k,true)
		await create_timer(.25).timeout
		check(guest.game.worn_armor.has(k) and guest.game.stock(k)==0,"LAN equip "+str(k))
	check(guest.game.armor_protection()==25 and host.inventories[guest_id].get(67,0)==0,"LAN canonical armor and pelt consumption")
	guest.request_wolf_armor(69,true)
	await create_timer(.2).timeout
	check(guest.game.stock(69)==0 and guest.game.worn_armor[69]==60,"replayed equip no dupes")
	check(host.avatars[guest_id].get_meta("wolf_mask")==15,"remote full-set appearance")
	host.mob_damage_player(guest_id,20,guest.game.player.position+Vector3.RIGHT,"Ataque do goblin")
	await create_timer(.3).timeout
	check(guest.game.health==85 and guest.game.worn_armor[69]==59,"authoritative damage and wear")
	guest.request_wolf_armor(69,false)
	await create_timer(.2).timeout
	check(guest.game.stock(69)==1 and guest.game.tool_remaining(69)==59,"LAN unequip exact uses")
	guest.request_wolf_armor(69,true)
	await create_timer(.2).timeout
	check(host.save_now() and STORE.valid_profile(host.profiles[host.participants[guest_id]]),"LAN save canonical profile")
	host.set_process(false);guest.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	guest.game.queue_free();host.game.queue_free()
	await process_frame
	print("WOLF TEST ERRORS ",errors)
	quit(1 if errors else 0)
