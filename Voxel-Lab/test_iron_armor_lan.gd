extends SceneTree
const EQUIP=preload("res://armor_equipment.gd")
const WOLF=preload("res://wolf_clothing.gd")
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var prefix:String
var nodes:Array[SubViewport]=[]
var sequence:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr("IRON ARMOR FAIL: "+msg)
	else:print("IRON ARMOR OK: "+msg)
func peer(hosting:bool,tag:String="")->Node:
	sequence+=1
	var view:=SubViewport.new()
	view.name="IronArmorView"+str(sequence)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	nodes.append(view)
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="IronArmorWorld"+str(sequence)
	view.add_child(g)
	g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	var identity:=prefix+"_guest_"+(str(sequence) if tag.is_empty() else tag)+".json"
	if not s.start(g,hosting,"127.0.0.1",true,prefix+"_host.json",identity,"IronArmor"+str(sequence)):return null
	s.set_physics_process(false)
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func field(g:Node)->void:
	for x in range(-3,9):
		for z in range(-3,9):
			g.changes[Vector3i(x,19,z)]=3
			for y in [20,21,22,23]:g.changes[Vector3i(x,y,z)]=0
	g.rebuild_around(Vector3i(3,20,3),5)
func wait()->void:
	await create_timer(.35).timeout
func armor_rows(host:Node,id:int)->Array:
	return host.profiles[host.participants[id]].get("wolf_armor",[])
func run()->void:
	check(EQUIP.valid([[68,40],[51,120]]) and not EQUIP.valid([[68,40],[50,80]]) and not EQUIP.valid([[50,81]]) and not EQUIP.valid([[51,0]]) and EQUIP.mask_valid(240) and not EQUIP.mask_valid(17),"old wolf row and hybrid slot validation, malformed values denied")
	var sole:Node=load("res://lab.tscn").instantiate()
	root.add_child(sole);sole.set_physics_process(false)
	await process_frame
	sole.change_stock(43,24);sole.craft_at_bench=true
	for kind:int in EQUIP.IRON:
		check(LAN.craft_preview(EQUIP.IRON_PATTERNS[kind])==Vector2i(kind,1) and EQUIP.IRON_PATTERNS[kind]==sole.gear_pattern(kind),"LAN recipe matches existing solo "+str(kind))
		check(sole.craft_recipe(kind) and sole.toggle_armor(kind),"original solo craft/equip "+str(kind))
	check(sole.stock(43)==0 and sole.armor_protection()==50 and sole.combat_damage_amount(20,sole.player.position+Vector3.RIGHT,false)==10,"solo full 50% protection unchanged")
	sole.queue_free();await process_frame
	prefix="user://iron_armor_"+STORE.token()
	var h:=peer(true);var j:=peer(false,"davi");var k:=peer(false,"caio")
	if h==null or j==null or k==null:check(false,"peer creation");quit(1);return
	check(await wait_ready(j) and await wait_ready(k),"real ENet host and two guests")
	var jid:int=j.multiplayer.get_unique_id();var kid:int=k.multiplayer.get_unique_id()
	var a:Node=h.game;var b:Node=j.game;var c:Node=k.game
	for world:Node in [a,b,c]:field(world)
	a.player.position=Vector3(6.5,20.02,6.5)
	b.player.position=Vector3(2.5,20.02,2.5)
	c.player.position=Vector3(4.5,20.02,2.5)
	var bench:=Vector3i(2,20,4)
	for world:Node in [a,b,c]:world.changes[bench]=15;world.rebuild_around(bench)
	await wait()
	h._stock_add(jid,43,24);h._send_stock(jid)
	await wait()
	j.request_craft(EQUIP.IRON_PATTERNS[50],1)
	await wait()
	check(b.stock(50)==0 and h.inventories[jid].get(43,0)==24,"LAN no bench recipe denied")
	b.set_inventory(true,true,bench)
	for kind:int in EQUIP.IRON:
		b.craft_cells.assign(EQUIP.IRON_PATTERNS[kind])
		b.craft_amounts.assign(EQUIP.IRON_PATTERNS[kind].map(func(n):return 1 if n>0 else 0))
		check(b.craft_grid_result()==Vector2i(kind,1),"actual guest UI recipe preview "+str(kind))
		j.request_craft(EQUIP.IRON_PATTERNS[kind],1,bench)
		await wait()
		check(b.stock(kind)==1 and b.tool_remaining(kind)==EQUIP.DURABILITY[kind],"guest crafts actual durability "+str(kind))
		b.craft_cells.fill(0);b.craft_amounts.fill(0)
		b.refresh_armor_buttons()
		check(not b.armor_buttons[EQUIP.slot(kind)].disabled,"guest armor button enabled "+str(kind))
		b.armor_buttons[EQUIP.slot(kind)].pressed.emit()
		await wait()
		check(b.worn_armor.get(kind,0)==EQUIP.DURABILITY[kind] and b.stock(kind)==0,"equip via real inventory button "+str(kind))
	b.set_inventory(false)
	check(b.armor_protection()==50 and h.inventories[jid].get(43,0)==0 and EQUIP.mask(armor_rows(h,jid))==240,"24 ingots, full set 50%, authoritative")
	check(h.avatars[jid].get_meta("wolf_mask")==240 and k.avatars[jid].get_meta("wolf_mask")==240,"both peers see iron silhouette")
	var mesh:Mesh=h.avatars[jid].get_node("PlayerVisual").mesh
	check(mesh!=h._avatar_mesh(h.participant_slots[jid],0) and mesh!=h._avatar_mesh(h.participant_slots[jid],15) and mesh.surface_get_array_len(0)>h._avatar_mesh(h.participant_slots[jid],0).surface_get_array_len(0),"steel geometry distinct not color alone")
	j.request_wolf_armor(50,true);await wait()
	check(b.stock(50)==0 and b.worn_armor.get(50)==80,"replayed equip no duplication")
	var original_hp:int=b.health
	h.mob_damage_player(jid,20,b.player.position+Vector3.RIGHT,"Ataque do goblin")
	await wait()
	check(b.health==original_hp-10 and b.worn_armor.get(50)==79 and b.worn_armor.get(51)==119,"mob hit halves damage, wear one")
	var hp:int=b.health
	k.request_attack(jid)
	await wait()
	check(b.health==hp-10 and b.worn_armor.get(50)==78,"actual guest PvP 20 damage halves")
	for sword:int in [16,23]:
		check(h._give_ground_tool(kid,sword,STORE.tool_max(sword),1),"grant actual sword fixture "+str(sword))
		h._send_stock(kid);h._send_tools(kid)
		await wait()
		var slot:int=c.slot_items.find(sword)
		if slot<0:
			var bag_index:=-1
			for i in range(c.backpack_slots.size()):
				if int(c.backpack_slots[i][0])==sword:bag_index=i;break
			k.request_hotbar_move(0,1,sword,1,0,bag_index,-1)
			await wait()
			slot=c.slot_items.find(sword)
		check(slot>=0,"sword selected physical hotbar")
		c.selected=slot+1
		await create_timer(.7).timeout
		hp=b.health
		k.request_attack(jid)
		await wait()
		check(b.health==hp-(13 if sword==16 else 18),"actual PvP sword "+str(sword)+" damage matches solo ceil")
	var remaining:int=b.worn_armor.get(50,0)
	check(h._give_ground_tool(jid,68,17,1),"wolf hood fixture worn uses")
	h._send_stock(jid);h._send_tools(jid)
	await wait()
	b.toggle_armor(68);await wait()
	check(b.worn_armor.get(68)==17 and not b.worn_armor.has(50) and b.stock(50)==1 and b.tool_remaining(50)==remaining,"atomic wolf/iron swap, old wear retained")
	b.toggle_armor(50);await wait()
	check(b.worn_armor.get(50)==remaining and b.stock(68)==1 and b.tool_remaining(68)==17 and not b.worn_armor.has(68),"swap back exact durable instances")
	# Full physical bag/hotbar fixture: replace into the very cell vacated
	# by the new item, and deny unequip with nowhere to place the gear.
	var saved_inv:Dictionary=h.inventories[jid].duplicate(true)
	var saved_profile:Dictionary=h.profiles[h.participants[jid]].duplicate(true)
	var full:Dictionary=h.profiles[h.participants[jid]]
	var bag:Array=[]
	for i in range(20):bag.append([68,1] if i==7 else [1,64])
	full["slots"]=[1,1,1,1,1,1]
	full["hotbar_amounts"]=[64,64,64,64,64,64]
	full["backpack_slots"]=bag
	full["inventory"]=[[1,1600],[68,1]]
	full["tools"]=[[68,[17]]]
	h.inventories[jid]={1:1600,68:1}
	h._send_stock(jid);h._send_tools(jid)
	await wait()
	b.toggle_armor(68);await wait()
	check(b.worn_armor.get(68)==17 and b.backpack_slots[7]==[50,1] and b.inventory_occupied()==20 and b.tool_remaining(50)==remaining,"full physical bag swap uses exact freed cell")
	b.toggle_armor(68);await wait()
	check(b.worn_armor.get(68)==17 and b.stock(68)==0,"full bag unequip denied without loss")
	b.toggle_armor(50);await wait()
	check(b.worn_armor.get(50)==remaining and b.backpack_slots[7]==[68,1] and b.tool_remaining(68)==17,"full bag swap back same wear and cell")
	h.inventories[jid]=saved_inv;h.profiles[h.participants[jid]]=saved_profile
	h._send_stock(jid);h._send_tools(jid);h._send_wolf_armor(jid)
	await wait()
	var wear_before:Dictionary=b.worn_armor.duplicate()
	h._apply_survival_damage(jid,2,"Fome");await wait()
	check(b.worn_armor==wear_before,"survival damage no armor wear")
	var rec:Dictionary=h.profiles[h.participants[jid]]
	var armor:=EQUIP.as_dict(rec["wolf_armor"])
	armor[50]=1;rec["wolf_armor"]=EQUIP.as_rows(armor);h._send_wolf_armor(jid)
	await wait()
	h.mob_damage_player(jid,4,b.player.position,"Ataque do lobo")
	await wait()
	check(not b.worn_armor.has(50) and b.stock(50)==0 and not EQUIP.as_dict(armor_rows(h,jid)).has(50),"break at zero no duplicate or resurrection")
	check(h.save_now() and STORE.valid_profile(h.profiles[h.participants[jid]]),"mixed-generation save valid")
	var expected:=armor_rows(h,jid).duplicate(true)
	var stable:String=h.participants[jid]
	j.multiplayer.multiplayer_peer.close()
	await create_timer(.5).timeout
	var again:=peer(false,"davi")
	check(again!=null and await wait_ready(again),"real same-device reconnect")
	var rid:int=again.multiplayer.get_unique_id()
	check(h.participants[rid]==stable and armor_rows(h,rid)==expected and again.game.worn_armor==EQUIP.as_dict(expected),"same worn durability restored exactly")
	var piece:=51
	again.request_wolf_armor(piece,false);await wait()
	var uses:int=again.game.tool_remaining(piece)
	check(again.game.stock(piece)==1 and uses>0 and not again.game.worn_armor.has(piece),"unequip retains exact remaining wear")
	again.game.player.position=Vector3(3.5,20.02,5.5)
	await wait()
	again.request_drop(piece)
	await wait()
	var found:=false
	for item:Dictionary in h.ground_drops.values():
		if int(item.get("kind",0))==piece and int(item.get("uses",0))==uses:found=true
	check(found and again.game.stock(piece)==0,"physical dropped iron item retains wear")
	h.set_process(false);j.set_process(false);k.set_process(false);again.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	k.multiplayer.multiplayer_peer.close();again.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	for view:SubViewport in nodes:view.queue_free()
	await process_frame
	print("IRON ARMOR ERRORS ",errors)
	quit(1 if errors else 0)
