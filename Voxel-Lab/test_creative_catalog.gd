extends SceneTree
const CELL:=Vector3i(8,20,8)
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	if not ok:errors+=1;printerr("CREATIVE CATALOG FAIL: "+label)
func run()->void:
	root.size=Vector2i(1280,720)
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await physics_frame
	g.set_physics_process(false)
	var inv:Dictionary=g.inventory_snapshot().duplicate(true)
	var slots:Array=g.slot_items.duplicate()
	var amounts:Array=g.slot_amounts.duplicate()
	var selected:int=g.selected
	g.player.position=Vector3(8.5,20,5.5)
	check(not g.creative_assign_item(g.STONE),"survival catalog unavailable")
	g.set_creative_mode(true)
	g.creative_palette_show(true)
	await process_frame
	var ids:Array=g.creative_catalog_items()
	check(ids.size()==g.creative_buttons.size(),"one button per kind")
	check(ids.size()>=70 and ids.all(func(k):return g.inventory_kinds().has(k) or g.creative_blocks().has(k)) and g.inventory_kinds().all(func(k):return ids.has(k)),"complete catalog")
	for kind:int in ids:
		var b:Button=g.creative_buttons[kind]
		var icon:Control=b.get_child(0)
		check(b.text=="" and not b.tooltip_text.is_empty() and icon.inventory_id==kind and icon.inventory_amount==1 and icon.atlas!=null and icon.creative_display,"real icon "+str(kind))
		check(b.tooltip_text.contains("colocação livre") if kind in g.creative_blocks() else b.tooltip_text.contains("somente catálogo"),"accurate semantics "+str(kind))
	print("RECT viewport=",g.get_viewport().get_visible_rect()," palette=",g.creative_palette.get_global_rect()," hotbar=",g.hotbar.get_global_rect())
	check(g.creative_palette.get_global_rect().end.y<=g.hotbar.get_global_rect().position.y,"catalog avoids hotbar")
	root.size=Vector2i(800,600)
	await process_frame;await process_frame
	check(g.get_viewport().get_visible_rect().encloses(g.creative_palette.get_global_rect()) and g.creative_palette.get_global_rect().end.y<=g.hotbar.get_global_rect().position.y+52,"compact viewport")
	root.size=Vector2i(1280,720)
	await process_frame;await process_frame
	g.creative_buttons[g.WOOD].pressed.emit()
	check(g.creative_kind==g.WOOD and g.hotbar.item_ids[0]==g.WOOD and g.hotbar.amounts[0]==1 and g.hotbar.creative_display,"click selection displayed")
	var pos:=Vector2((g.hotbar.size.x-78.0*6)/2.0+39.0+78.0,96.0)
	check(g._hotbar_accept_drop(pos,{"creative_item":g.GLASS,"creative_source":0}),"drag accepts catalog")
	g._hotbar_receive_drop(pos,{"creative_item":g.GLASS,"creative_source":0})
	check(g.creative_selected==2 and g.creative_kind==g.GLASS and g.hotbar.item_ids[1]==g.GLASS,"drag slot2")
	var sourcepos:=Vector2(pos.x-78.0,96)
	g._hotbar_receive_drop(sourcepos,{"creative_item":g.GLASS,"creative_source":2})
	check(g.creative_slots[0]==g.GLASS and g.creative_slots[1]==g.WOOD,"swap")
	check(not g._hotbar_accept_drop(pos,{"inventory_item":g.STONE}),"survival drag refused")
	check(g.creative_assign_item(g.ITEM_IRON_PICK,3),"tool visible")
	check(g.hotbar.item_ids[2]==g.ITEM_IRON_PICK and not g.creative_cell_allowed(CELL,true,g.ITEM_IRON_PICK),"nonplaceable authority retained")
	g.creative_palette_show(false)
	g.creative_select_slot(1)
	check(g.creative_solo_edit(CELL,true,g.creative_kind) and g.block_at(CELL)==g.GLASS,"free glass")
	check(g.creative_solo_edit(CELL,false,g.creative_kind) and g.block_at(CELL)==g.AIR,"instant break")
	var event:=InputEventKey.new();event.keycode=KEY_Q;event.pressed=true
	g._unhandled_input(event)
	check(g.creative_kind==g.AIR and g.hotbar.item_ids[0]==g.AIR,"Q clears creative slot")
	check(g.inventory_snapshot()==inv and g.slot_items==slots and g.slot_amounts==amounts and g.selected==selected,"survival state unchanged")
	g.set_creative_mode(false)
	check(not g.hotbar.creative_display and Array(g.hotbar.item_ids)==Array(slots) and g.hotbar.selected_slot==selected,"survival display restored")
	check(not g.creative_solo_edit(CELL,true,g.STONE),"survival denied free placement")
	print("CREATIVE CATALOG items=",ids.size()," placeable=",g.creative_blocks().size()," errors=",errors)
	quit(0 if errors==0 else 1)
