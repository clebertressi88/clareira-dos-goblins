extends SceneTree
const STORE=preload("res://lan_store.gd")
const EQUIP=preload("res://armor_equipment.gd")
const LAN=preload("res://lan_session.gd")
var errors:=0
var cursor:=Vector2.ZERO
var seq:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:errors+=1;printerr("INVENTORY LAYOUT FAIL: "+label)
	else:print("INVENTORY LAYOUT OK: "+label)
	return ok
func settle()->void:
	for i in range(5):await process_frame
func motion(pos:Vector2,held:=false)->void:
	var e:=InputEventMouseMotion.new();e.position=pos;e.global_position=pos;e.relative=pos-cursor;e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0;cursor=pos
	Input.parse_input_event(e);await process_frame
func mouse(pos:Vector2,down:bool)->void:
	var e:=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0;e.pressed=down
	Input.parse_input_event(e);await process_frame
func click(c:Control)->void:
	var at:=c.get_global_rect().get_center();await motion(at);await mouse(at,true);await mouse(at,false);await settle()
func drag(c:Control,target:Control)->void:
	var a:=c.get_global_rect().get_center();var b:=target.get_global_rect().get_center()
	await motion(a);await mouse(a,true)
	await motion(a.lerp(b,.2),true);await motion(a.lerp(b,.5),true);await motion(b,true)
	await mouse(b,false);await settle()
func bag_button(g:Node,kind:int,nth:int=0)->Control:
	for c:Control in g.inventory_items.get_children():
		if int(c.get_child(0).inventory_id)==kind:
			if nth==0:return c
			nth-=1
	return null
func check_panel(g:Node,size:Vector2i,book:bool,bench:bool)->void:
	var panel:Control=g.inventory_panel;var box:Control=panel.get_child(0);var close:Control=box.get_child(box.get_child_count()-1)
	var bounds:=panel.get_global_rect();var craft:Control=g.recipe_crafting_row;var bag:Control=g.inventory_items.get_parent();var lib:Control=g.recipe_book_panel
	check(bounds.position.x>=-1 and bounds.position.y>=-1 and bounds.end.x<=size.x+1 and bounds.end.y<=size.y+1 and not bounds.intersects(g.hotbar.get_global_rect()),"viewport and hotbar "+str(size)+" book="+str(book)+" bench="+str(bench))
	check(absf(bounds.end.y-close.get_global_rect().end.y)<8.0 and panel.size.is_equal_approx(panel.get_combined_minimum_size()),"no blank panel below close")
	check(g.inventory_items.columns==5 and g.inventory_items.get_child_count()==20 and g.slot_items.size()==6 and craft.visible and g.craft_grid.get_child_count()==(9 if bench else 4),"20 bag/6 hotbar and crafting retained")
	check(g.armor_buttons.size()==4 and g.armor_buttons[0].get_global_rect().end.x<bag.get_global_rect().position.x,"gear at left of backpack")
	for i in range(4):
		var slot:Control=g.armor_buttons[i]
		check(bounds.grow(1).encloses(slot.get_global_rect()) and (i==0 or slot.get_global_rect().position.y>g.armor_buttons[i-1].get_global_rect().end.y) and slot.get_node("EmptySlotIcon").texture!=null,"vertical distinct armor slot "+str(i))
	check(lib.visible==book and (not book or (bag.get_global_rect().end.x<craft.get_global_rect().position.x and craft.get_global_rect().end.x<lib.get_global_rect().position.x and bounds.grow(1).encloses(lib.get_global_rect()))),"book is adjacent, never covers crafting")
func peer(hosting:bool)->Node:
	seq+=1
	var view:=SubViewport.new();view.name="LayoutView"+str(seq);view.own_world_3d=true;view.size=Vector2i(1280,720);root.add_child(view)
	var g:Node=load("res://lab.tscn").instantiate();g.name="LayoutGame"+str(seq);view.add_child(g);g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest"+str(seq)+".json","LayoutTest"):return null
	s.set_physics_process(false);return s
func wait_for(f:Callable)->bool:
	for i in range(100):
		if f.call():return true
		await create_timer(.1).timeout
	return f.call()
func run()->void:
	Engine.max_fps=60
	root.size=Vector2i(1920,1080)
	var g:Node=load("res://lab.tscn").instantiate();root.add_child(g);g.set_physics_process(false)
	for size:Vector2i in [Vector2i(1920,1080),Vector2i(1280,720),Vector2i(800,600)]:
		root.size=size;await settle()
		for bench:bool in [false,true]:
			g.set_inventory(true,bench);await settle();check_panel(g,size,false,bench)
			var width:float=g.inventory_panel.size.x
			await click(g.recipe_book_button);check_panel(g,size,true,bench)
			check(g.inventory_panel.size.x>width,"book extends horizontally")
			if bench:
				var last:Control=g.recipe_book_grid.get_child(g.recipe_book_grid.get_child_count()-1);g.recipe_book_panel.ensure_control_visible(last);await settle()
				check(g.recipe_book_panel.scroll_vertical>0,"long recipe catalog scrolls")
			await click(g.recipe_book_button);check_panel(g,size,false,bench)
			check(g.inventory_panel.size.x==width,"close restores compact width")
			var e:=InputEventKey.new();e.keycode=KEY_ESCAPE;e.pressed=true;Input.parse_input_event(e);await settle()
			check(not g.inventory_open and not g.inventory_panel.visible,"escape closes inventory")
	root.size=Vector2i(1280,720)
	g.grant_tool(50,39);g.grant_tool(50,12);g.grant_tool(68,23);g.grant_tool(51,77);g.set_inventory(true);await settle()
	var first:=bag_button(g,50);var second:=bag_button(g,50,1);var wolf:=bag_button(g,68)
	if not check(first!=null and second!=null and wolf!=null,"physical duplicate helmets with different durability"):quit(1);return
	var second_cell:=int(second.get_meta("bag_index"))
	var invalid={"inventory_item":50,"bag_source":second_cell,"armor_drag_uses":12}
	check(not g._armor_accept(Vector2.ZERO,invalid,1),"wrong slot rejected")
	await drag(second,g.armor_buttons[0])
	check(g.worn_armor.get(50,0)==12 and g.equipment_items(50)==[39] and g.armor_buttons[0].get_node("EquippedIcon").visible and g.armor_buttons[0].get_node("Durability").text=="12/80","actual mouse drag equips exact second helmet and displays wear")
	check(not g._armor_accept(Vector2.ZERO,invalid,0),"stale drag denied")
	wolf=bag_button(g,68)
	await drag(wolf,g.armor_buttons[0])
	check(g.worn_armor.get(68,0)==23 and not g.worn_armor.has(50) and g.equipment_items(50).has(12) and g.equipment_items(50).has(39),"actual drag swaps material and preserves both helmets")
	await click(g.armor_buttons[0]);check(g.equipment_items(68)==[23] and not g.worn_armor.has(68),"click safely returns equipped piece")
	g.set_inventory(false)
	# Double chest and furnace retain all cells, no oversized blank space.
	var a:=Vector3i(0,20,0);var b:=Vector3i(1,20,0)
	g.changes[a]=30;g.changes[b]=30;g.structure_orientation[a]=0;g.structure_orientation[b]=0
	g.open_storage(a,30);await settle()
	check(g.chest_item_buttons.size()==56 and not g.storage_panel.get_global_rect().intersects(g.hotbar.get_global_rect()),"double chest 56 slots remains visible")
	g.set_inventory(false);g.changes[a]=31;g.open_storage(a,31);await settle()
	check(g.furnace_buttons.visible and not g.chest_grid_panel.visible and g.storage_panel.size.is_equal_approx(g.storage_panel.get_combined_minimum_size()) and not g.storage_panel.get_global_rect().intersects(g.hotbar.get_global_rect()),"furnace retains compact layout")
	g.set_inventory(false);g.queue_free();await process_frame
	prefix="user://layout_equip_"+STORE.token();var h:=peer(true);var j:=peer(false)
	if not check(h!=null and j!=null and await wait_for(func():return j.ready_for_play and h.participants.size()==2),"real LAN host and guest"):quit(1);return
	var id:int=j.multiplayer.get_unique_id();var profile:Dictionary=h.profiles[h.participants[id]];var inv:Dictionary=h.inventories[id]
	# Construct a canonical host-owned fixture with real slot order and unequal wear.
	inv[50]=2;inv[68]=1;inv[51]=1
	var tools:Dictionary=STORE.tools_from_rows(profile.get("tools",[]));tools[50]=[39,12];tools[68]=[23];tools[51]=[77]
	profile["tools"]=STORE.tool_rows(tools);profile["inventory"]=STORE.inventory_rows(inv);h._profile_hotbar(id);h._send_stock(id);h._send_tools(id)
	var guest:Node=j.game
	if not check(await wait_for(func():return guest.stock(50)==2 and guest.equipment_items(50)==[39,12]),"canonical duplicate items synchronized"):quit(1);return
	guest.set_inventory(true);await settle()
	var second_guest:=bag_button(guest,50,1)
	if not check(second_guest!=null,"exact guest bag source"):quit(1);return
	var cell:=int(second_guest.get_meta("bag_index"));var data={"inventory_item":50,"bag_source":cell,"armor_drag_uses":12}
	j.request_wolf_armor(50,true,cell,0,39);await create_timer(.4).timeout
	check(not guest.worn_armor.has(50) and guest.stock(50)==2,"host denies stale wrong wear token")
	guest._armor_drop(Vector2.ZERO,data,0)
	check(await wait_for(func():return guest.worn_armor.get(50,0)==12 and guest.equipment_items(50)==[39]),"guest UI callback equips exact second piece with host authority")
	var before:Dictionary=h.profiles[h.participants[id]].duplicate(true);j.request_wolf_armor(50,true,cell,0,12);await create_timer(.4).timeout
	var after:Dictionary=h.profiles[h.participants[id]]
	check(after.get("inventory")==before.get("inventory") and after.get("tools")==before.get("tools") and after.get("wolf_armor")==before.get("wolf_armor") and after.get("backpack_slots")==before.get("backpack_slots"),"replay rejected with no stock or armor change")
	var w:=bag_button(guest,68);guest._armor_drop(Vector2.ZERO,{"inventory_item":68,"bag_source":int(w.get_meta("bag_index")),"armor_drag_uses":23},0)
	check(await wait_for(func():return guest.worn_armor.get(68,0)==23 and not guest.worn_armor.has(50) and guest.equipment_items(50).size()==2),"LAN swap returns worn helmet exactly")
	guest.armor_buttons[0].pressed.emit();check(await wait_for(func():return not guest.worn_armor.has(68) and guest.equipment_items(68)==[23]),"LAN click unequips with exact wear")
	var body:=bag_button(guest,51)
	check(body!=null and guest.assign_slot(1,51),"prepare physical hotbar armor")
	check(await wait_for(func():return guest.slot_items[0]==51 and not j.hotbar_pending),"host acknowledges hotbar source")
	guest._armor_drop(Vector2.ZERO,{"hotbar_slot":1,"hotbar_kind":51,"inventory_item":51,"armor_drag_uses":77},1)
	check(await wait_for(func():return guest.worn_armor.get(51,0)==77 and guest.slot_items[0]!=51),"LAN exact hotbar source and wear")
	check(h.save_now(),"host saves authority state")
	var live:Dictionary=h.profiles[h.participants[id]]
	check(STORE.valid_tools(live.get("tools",[]),h.inventories[id]) and EQUIP.valid(live.get("wolf_armor",[])),"canonical authority save valid")
	j.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	print("INVENTORY LAYOUT ERRORS ",errors);quit(0 if errors==0 else 1)
