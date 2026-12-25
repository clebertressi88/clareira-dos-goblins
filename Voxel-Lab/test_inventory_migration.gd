extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const SOLO=preload("res://solo_store.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1
		printerr("INVENTORY MIGRATION FAIL: "+label)
	return ok
func until(test:Callable,seconds:=15.0)->bool:
	for i in range(ceili(seconds*20)):
		if test.call():return true
		await create_timer(.05).timeout
	return test.call()
func scene()->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	return g
func peer(hosting:bool,prefix:String)->Node:
	var world:=scene()
	world.name="MigrationHost" if hosting else "MigrationGuest"
	world.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),world.get_path())
	var lan:=LAN.new()
	lan.name="LAN"
	world.add_child(lan)
	world.lan=lan
	if not lan.start(world,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Migration"):return null
	return lan
func legacy_profile(pose:Array,items:Array,slots:Array,tools:Array,selected:int)->Dictionary:
	return {"pose":pose,"health":100,"slots":slots,"selected":selected,"inventory":items,"tools":tools,"display_name":"Migration"}
func write_json(path:String,data:Dictionary)->bool:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f==null:return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true
func run()->void:
	var g:=scene()
	await process_frame;await physics_frame
	# Real pre-.91 save schema: aggregate counts and reference slots, no amounts.
	var path:String=g.active_save_path()
	var old:Dictionary={"edits":[],"counts":[0,0,0,150,0,0,0,0,0,0,0,0],"slots":[0,0,0,0,0,0],"selected":5,"tool_durability":{"17":[12,24]}}
	check(write_json(path,old) and not SOLO.read_valid(path,false).is_empty(),"pre-.91 file valid")
	g.load_lab(true)
	check(g.stock(g.WOOD)==150 and g.backpack_stock(g.WOOD)==150 and g.slot_items.count(0)==6 and g.selected==5,"old empty references remain empty")
	g.set_inventory(true,false)
	await process_frame
	check(g.inventory_visible_stacks()==[Vector2i(g.WOOD,64),Vector2i(g.WOOD,64),Vector2i(g.WOOD,22),Vector2i(g.ITEM_WOOD_PICK,1),Vector2i(g.ITEM_WOOD_PICK,1)],"150 -> 64/64/22, tools one each")
	check(g.inventory_items.get_child_count()==20 and g.inventory_count_label.text=="5/20","actual 20 cell UI and count")
	for i in range(3):
		check(int(g.inventory_items.get_child(i).get_child(0).inventory_amount)==[64,64,22][i],"UI stack amount "+str(i))
	g.set_inventory(false)
	check(g.save_lab(),"migrated save written")
	var first:Dictionary=SOLO.read_valid(path,false)
	check(first.get("hotbar_amounts",[]).map(func(n):return int(n))==[0,0,0,0,0,0] and first["counts"][3]==150,"persisted quantity, physical layout")
	# Old duplicate refs and insufficient capacity. References allocate real
	# stacks once; excess remains recoverable instead of being discarded.
	old["counts"]=[1800,0,0,150,0,3,0,0,0,0,0,0]
	old["slots"]=[17,5,5,5,17,0]
	check(write_json(path,old),"write overflowing old save")
	g.load_lab(true)
	check(g.stock(g.GRASS)==1800 and g.stock(g.WOOD)==150 and g.stock(g.ITEM_APPLE)==3 and g.equipment_items(g.ITEM_WOOD_PICK)==[12,24],"overflow and physical tool wear conserved")
	check(g.slot_items==[17,5,5,5,17,1] and g.slot_amounts==[1,64,64,22,1,64] and g.selected==5,"legacy duplicate refs allocated real counts")
	check(g.inventory_occupied()>20 and g.inventory_room(g.GRASS)==0 and g.inventory_room(g.DIRT)==0,"overflow cannot accept new pickup")
	g.set_inventory(true,false)
	check(g.inventory_count_label.text=="20/20" and g.inventory_page_label.text.contains("pilhas antigas"),"overflow not extra writable inventory")
	g.inventory_search.text=g.item_name(g.ITEM_APPLE);g.refresh_inventory()
	check(g.inventory_visible_stacks(g.inventory_search_key(g.item_name(g.ITEM_APPLE)))==[Vector2i(g.ITEM_APPLE,3)],"hidden item recoverable by search")
	g.set_inventory(false)
	var cell:=Vector3i(2,18,2)
	g.changes[cell]=g.CHEST
	check(g.chest_transfer(cell,g.ITEM_APPLE,true,3)==3 and g.stock(g.ITEM_APPLE)==0 and int(g.chest_contents[cell][g.ITEM_APPLE][0])==3,"overflow recover deposit without loss")
	var before:Dictionary=g.inventory_snapshot()
	var old_slots:Array=g.slot_items.duplicate()
	var old_amounts:Array=g.slot_amounts.duplicate()
	check(g.save_lab(),"save full migrated profile")
	g.load_lab(true)
	check(g.inventory_snapshot()==before and g.slot_items==old_slots and g.slot_amounts==old_amounts and g.equipment_items(g.ITEM_WOOD_PICK)==[12,24],"repeat migration idempotent")
	g.queue_free();await process_frame
	# Prepare authentic old host and guest profile files; both have aggregate
	# counts and only reference slots. Reconnect uses persisted device identity.
	var prefix:="user://inventory_migrate_"+STORE.token()
	var identity:=STORE.token()
	var pose:Array=[0.5,18.0,0.5,0.0,0.0]
	var old_world:Dictionary={"format":STORE.FORMAT,"world_id":STORE.token(),"generation":3,"day_clock":0.0,"edits":[],"crops":[],"profiles":{"host":legacy_profile(pose,[[5,150],[17,2]],[0,0,0,0,0,0],[[17,[12,24]]],4),identity:legacy_profile(pose,[[1,1800],[5,150],[8,3],[17,2]],[17,5,5,5,17,0],[[17,[12,24]]],5)}}
	check(STORE.write_atomic(prefix+"_host.json",old_world) and STORE.write_atomic(prefix+"_guest.json",{"format":STORE.ID_FORMAT,"id":identity},true),"write valid old host/identity save")
	var host:=peer(true,prefix)
	var guest:=peer(false,prefix)
	if not check(host!=null and guest!=null and await until(func():return guest.ready_for_play),"real ENet host and guest restore"):quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	check(host.game.stock(5)==150 and host.game.inventory_visible_stacks()==[Vector2i(5,64),Vector2i(5,64),Vector2i(5,22),Vector2i(17,1),Vector2i(17,1)] and host.game.selected==4,"authoritative host 150 -> 64/64/22")
	check(guest.game.stock(1)==1800 and guest.game.stock(5)==150 and guest.game.stock(8)==3 and guest.game.equipment_items(17)==[12,24],"guest preserves overflow and tool wear")
	check(guest.game.slot_items==[17,5,5,5,17,1] and guest.game.slot_amounts==[1,64,64,22,1,64] and guest.game.selected==5,"guest authoritative physical migration")
	check(guest.game.inventory_occupied()>20 and host._inventory_room(id,1)==0 and not host._stock_add(id,1,1),"LAN overflow cannot receive more")
	check(host.save_now(),"LAN migrated save written")
	var saved:=STORE.read_valid(prefix+"_host.json",false)
	check(saved["profiles"]["host"]["hotbar_amounts"].map(func(n):return int(n))==[0,0,0,0,0,0] and saved["profiles"][identity]["hotbar_amounts"].map(func(n):return int(n))==[1,64,64,22,1,64],"host and guest layout persisted")
	guest.set_process(false)
	guest.multiplayer.multiplayer_peer.close()
	guest.game.queue_free()
	await until(func():return host.participants.size()==1)
	await process_frame
	var guest2:=peer(false,prefix)
	if not check(guest2!=null and await until(func():return guest2.ready_for_play),"same identity reconnect"):quit(1);return
	check(guest2.game.stock(1)==1800 and guest2.game.stock(5)==150 and guest2.game.stock(8)==3 and guest2.game.equipment_items(17)==[12,24] and guest2.game.slot_amounts==[1,64,64,22,1,64],"actual reconnect conservation")
	guest2.set_process(false);host.set_process(false)
	guest2.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	print("INVENTORY LEGACY MIGRATION errors=",errors)
	quit(0 if errors==0 else 1)
