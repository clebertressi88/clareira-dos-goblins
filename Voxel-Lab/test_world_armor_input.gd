extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const EQUIP=preload("res://armor_equipment.gd")
var errors:=0
var count:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:errors+=1;printerr("WORLD ARMOR FAIL: "+label)
	else:print("WORLD ARMOR OK: "+label)
	return ok
func until(test:Callable)->bool:
	for i in range(120):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func right(g:Node)->void:
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true
	# Invoke the actual world input entry point. The armor guard executes
	# before mouse capture, so the held-item case is meaningful headless.
	g._unhandled_input(e)
func qdrop(g:Node)->void:
	var e:=InputEventKey.new();e.keycode=KEY_Q;e.pressed=true;g._unhandled_input(e)
func equip_exact(g:Node,kind:int,uses:int)->void:
	# Explicit drag into the equipment column chooses the requested material
	# even if the other material for that body slot remains in inventory.
	for i in range(g.slot_items.size()):
		if int(g.slot_items[i])==kind:
			g._armor_drop(Vector2.ZERO,{"hotbar_slot":i+1,"hotbar_kind":kind,"inventory_item":kind,"armor_drag_uses":uses},EQUIP.slot(kind));return
	for i in range(g.backpack_slots.size()):
		if int(g.backpack_slots[i][0])==kind:
			g._armor_drop(Vector2.ZERO,{"bag_source":i,"inventory_item":kind,"armor_drag_uses":uses},EQUIP.slot(kind));return
func peer(hosting:bool)->Node:
	count+=1
	var view:=SubViewport.new();view.name="ArmorInputView"+str(count);view.own_world_3d=true;view.size=Vector2i(1280,720);root.add_child(view)
	var g:Node=load("res://lab.tscn").instantiate();g.name="ArmorInputGame"+str(count);view.add_child(g);g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Armor input"):return null
	s.set_physics_process(false);return s
func field(g:Node)->void:
	for x in range(-5,12):
		for z in range(-5,12):
			g.changes[Vector3i(x,19,z)]=3
			for y in [20,21,22,23]:g.changes[Vector3i(x,y,z)]=0
	g.rebuild_around(Vector3i(3,20,3),8)
func run()->void:
	Engine.max_fps=60
	var solo:Node=load("res://lab.tscn").instantiate();root.add_child(solo);solo.set_physics_process(false);await process_frame
	field(solo)
	for k:int in EQUIP.ITEMS:
		solo.player.position=Vector3(3.5,20,3.5);solo.player.rotation.y=0
		var uses:=maxi(2,int(EQUIP.DURABILITY[k])/2);var second:=uses-1
		solo.grant_tool(k,uses);solo.set_inventory(true);solo.armor_buttons[EQUIP.slot(k)].pressed.emit();solo.set_inventory(false)
		check(solo.worn_armor.get(k,0)==uses,"solo explicit inventory equip "+str(k))
		solo.grant_tool(k,second);solo.refresh_inventory();check(solo.assign_slot(1,k),"solo second piece on hotbar")
		right(solo);check(solo.worn_armor.get(k,0)==uses and solo.stock(k)==1 and solo.hit_text.contains("coluna do inventário"),"solo world right click with duplicate held cannot unequip")
		var drop_id:int=solo.next_apple_id;qdrop(solo)
		check(solo.stock(k)==0 and solo.selected_material()==0 and solo.drop_kinds.get(drop_id)==k and solo.drop_club_durability.get(drop_id)==second,"solo Q drops only unworn duplicate exact wear")
		solo.player.position=Vector3(8.5,20,3.5)
		right(solo)
		check(solo.worn_armor.get(k,0)==uses and solo.stock(k)==0 and solo.apple_drops.has(drop_id) and solo.player.position.distance_to(solo.apple_drops[drop_id])>1.35,"solo away from drop empty right click retains worn armor")
		solo.set_inventory(true);solo.armor_buttons[EQUIP.slot(k)].pressed.emit();check(not solo.worn_armor.has(k) and solo.equipment_items(k)==[uses],"solo explicit column unequip retains wear")
		solo.set_inventory(false);solo.equipment_items(k).clear();solo.remove_drop(drop_id);solo.refresh_inventory()
	solo.queue_free();await process_frame
	prefix="user://world_armor_"+STORE.token();var h:=peer(true);var j:=peer(false)
	if not check(h!=null and j!=null and await until(func():return j.ready_for_play and h.participants.size()==2),"real ENet host guest"):quit(1);return
	var id:int=j.multiplayer.get_unique_id();var a:Node=h.game;var b:Node=j.game;field(a);field(b);a.player.position=Vector3(10.5,20,10.5)
	for k:int in EQUIP.ITEMS:
		b.player.position=Vector3(3.5,20,3.5);b.player.rotation.y=0
		if not check(await until(func():return h.positions[id].distance_to(b.player.position)<.1),"LAN exact pose"):quit(1);return
		var uses:=maxi(2,int(EQUIP.DURABILITY[k])/2);var second:=uses-1
		h._give_ground_tool(id,k,uses,1);h._send_stock(id);h._send_tools(id)
		check(await until(func():return b.stock(k)==1),"LAN first piece received")
		b.set_inventory(true);equip_exact(b,k,uses);b.set_inventory(false)
		check(await until(func():return b.worn_armor.get(k,0)==uses),"LAN inventory equips exact original "+str(k))
		h._give_ground_tool(id,k,second,1);h._send_stock(id);h._send_tools(id)
		check(await until(func():return b.stock(k)==1),"LAN second piece received")
		check(b.assign_slot(1,k) and await until(func():return h._selected_source(id,k)==1 and not j.hotbar_pending),"LAN second piece held in physical slot")
		right(b);await create_timer(.2).timeout
		check(b.worn_armor.get(k,0)==uses and b.stock(k)==1 and b.hit_text.contains("coluna do inventário"),"LAN duplicate held right click sends no unequip")
		var drop_id:int=h.next_ground_drop_id;qdrop(b);right(b)
		# This immediate click also covers pre-acknowledgement stale slot.
		check(await until(func():return b.stock(k)==0 and h.ground_drops.has(drop_id)),"LAN Q acknowledged and stale click safe")
		b.player.position=Vector3(8.5,20,3.5)
		check(await until(func():return h.positions[id].distance_to(b.player.position)<.1),"LAN guest moves away")
		right(b);await create_timer(.2).timeout
		var record:Dictionary=h.profiles[h.participants[id]];var drop:Dictionary=h.ground_drops[drop_id]
		check(b.worn_armor.get(k,0)==uses and b.stock(k)==0 and b.selected_material()==0 and EQUIP.as_dict(record.get("wolf_armor",[])).get(k,0)==uses and int(drop["kind"])==k and int(drop["uses"])==second and b.player.position.distance_to(drop["pos"])>1.35,"LAN empty world click retains worn original and exact distant drop")
		b.set_inventory(true);b.armor_buttons[EQUIP.slot(k)].pressed.emit()
		check(await until(func():return not b.worn_armor.has(k) and b.equipment_items(k)==[uses]),"LAN explicit column unequip preserves wear")
		b.set_inventory(false)
		# One type per body slot is tested independently; no need to delete
		# returned items or distant drops from the host inventory fixture.
	j.set_process(false);h.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close();b.get_parent().queue_free();a.get_parent().queue_free();await process_frame
	print("WORLD ARMOR ERRORS ",errors);quit(0 if errors==0 else 1)
