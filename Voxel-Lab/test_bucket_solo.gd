extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://solo_store.gd")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if ok: return true
	printerr("BUCKET SOLO FAIL: "+why)
	quit(1)
	return false
func run() -> void:
	var g: Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	var wood:=int(g.ITEM_BUCKET)
	var fullwood:=int(g.ITEM_WATER_BUCKET)
	var iron:=int(g.ITEM_IRON_BUCKET)
	var fulliron:=int(g.ITEM_IRON_WATER_BUCKET)
	var wood_v: Array=[10,0,10,0,10,0,0,0,0]
	var iron_v: Array=[43,0,43,0,43,0,0,0,0]
	if not check(LAN.craft_preview(wood_v)==Vector2i(wood,1) and LAN.craft_preview(iron_v)==Vector2i(iron,1) and LAN.craft_preview([43,43,43,0,0,0,0,0,0])==Vector2i.ZERO,"LAN exact V recipes; straight bars rejected"): return
	g.change_stock(g.PLANKS,3-g.stock(g.PLANKS))
	g.change_stock(g.ITEM_IRON_INGOT,3-g.stock(g.ITEM_IRON_INGOT))
	g.build_craft_grid(true)
	for i in range(9): g.craft_cells[i]=wood_v[i]
	if not check(g.craft_grid_result()==Vector2i(wood,1) and g.craft_recipe(wood) and g.stock(wood)==1 and g.tool_remaining(wood)==4 and g.stock(g.PLANKS)==0,"solo wood V exact craft and 4 uses"): return
	for i in range(9): g.craft_cells[i]=iron_v[i]
	if not check(g.craft_grid_result()==Vector2i(iron,1) and g.craft_recipe(iron) and g.stock(iron)==1 and g.tool_remaining(iron)==20 and g.stock(g.ITEM_IRON_INGOT)==0,"solo iron V exact craft and 20 uses"): return
	var source:=Vector3i(22,18,22)
	var dest:=Vector3i(26,18,22)
	g.changes[source+Vector3i.DOWN]=g.STONE
	g.changes[dest+Vector3i.DOWN]=g.STONE
	g.custom_water_sources[source]=true
	g.recompute_water({},true)
	g.assign_slot(1,wood)
	if not check(g.collect_water(source,wood) and g.stock(wood)==0 and g.stock(fullwood)==1 and g.tool_remaining(fullwood)==4 and not g.custom_water_sources.has(source),"wood pickup no wear, source removed"): return
	if not check(not g.place_water(dest+Vector3i.DOWN,fullwood) and g.tool_remaining(fullwood)==4,"solid placement fails without wear"): return
	if not check(g.place_water(dest,fullwood) and g.stock(fullwood)==0 and g.tool_remaining(wood)==3 and g.custom_water_sources.has(dest),"wood pour to new location costs exactly one use"): return
	g.recompute_water({},true)
	# Keep the wooden bucket in a chest and take it back; durability is not reset.
	var chest:=Vector3i(23,18,22)
	g.changes[chest]=g.CHEST
	if not check(g.chest_transfer(chest,wood,true,1,0,Vector3i(0,-999,0),1)==1 and g.stock(wood)==0 and g.chest_transfer(chest,wood,false,1)==1 and g.tool_remaining(wood)==3,"solo chest preserves individual wear"): return
	g.assign_slot(1,wood)
	if not check(g.drop_selected() and g.stock(wood)==0,"drop worn bucket"): return
	var drop: int=g.next_apple_id-1
	g.apple_drops[drop]=g.player.position
	g.drop_pickup_delay[drop]=0
	g.update_apples(0.0)
	if not check(g.tool_remaining(wood)==3,"pickup worn bucket preserves wear"): return
	# Repeatedly pour back into a renewable/actual source to exhaust only at pour.
	for i in range(3):
		if not check(g.collect_water(dest,wood) and g.tool_remaining(fullwood)==3-i,"wood filled retains remaining uses"): return
		if not check(g.place_water(dest,fullwood),"wood cycle successful"): return
		g.recompute_water({},true)
	if not check(g.stock(wood)==0 and g.stock(fullwood)==0 and g.custom_water_sources.has(dest),"fourth completed cycle breaks wood after water placed"): return
	g.assign_slot(1,iron)
	for i in range(19):
		if not check(g.collect_water(dest,iron) and g.tool_remaining(fulliron)==20-i,"iron filled type and wear"): return
		if not check(g.place_water(dest,fulliron) and g.tool_remaining(iron)==19-i,"iron pour decrements one"): return
		g.recompute_water({},true)
	if not check(g.collect_water(dest,iron) and g.tool_remaining(fulliron)==1 and g.save_lab(),"last iron use stored while full"): return
	var save: Dictionary=STORE.recover(g.active_save_path(),false).get("data",{})
	if not check(save.get("tool_durability",{}).get(str(fulliron),[]).size()==1 and int(save["tool_durability"][str(fulliron)][0])==1,"save carries full iron remaining use"): return
	g.queue_free()
	await process_frame
	g=load("res://lab.tscn").instantiate()
	g.load_lab(true)
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	if not check(g.stock(fulliron)==1 and g.tool_remaining(fulliron)==1 and g.stock(iron)==0,"actual reload full iron wear"):
		return
	if not check(g.place_water(dest,fulliron) and g.stock(fulliron)==0 and g.stock(iron)==0 and g.custom_water_sources.has(dest),"20th iron pour breaks only after water placed"): return
	if not check(g.dropped_iron_bucket_mesh!=null and g.dropped_full_iron_bucket_mesh!=null and g.dropped_iron_bucket_mesh!=g.dropped_bucket_mesh,"separate iron mesh shapes/material and full model"): return
	var old:=save.duplicate(true)
	old["tool_durability"].erase(str(wood))
	old["tool_durability"].erase(str(fullwood))
	old["tool_durability"].erase(str(iron))
	old["tool_durability"].erase(str(fulliron))
	old["counts"][9]=2
	old["counts"][10]=1
	if not check(STORE.write_atomic(g.active_save_path(),old,false),"legacy solo count fixture"): return
	g.queue_free()
	await process_frame
	g=load("res://lab.tscn").instantiate()
	g.load_lab(true)
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	if not check(g.stock(wood)==2 and g.tool_remaining(wood)==4 and g.stock(fullwood)==1 and g.tool_remaining(fullwood)==4,"old count-only wooden buckets migrate without loss"): return
	g.change_stock(g.PLANKS,6)
	g.build_craft_grid(true)
	for i in range(9): g._craft_set_slot(i,int(wood_v[i]),2 if int(wood_v[i])!=0 else 0)
	g.take_craft_result(true)
	if not check(g.stock(wood)==4 and g.equipment_items(wood)==[4,4,4,4] and g.stock(g.PLANKS)==0,"solo stacked V consumes two complete crafts and grants fresh durability"): return
	print("BUCKET SOLO OK: exact V recipes, 4/20 cycles, failed action free, chest/drop/reload wear, separate meshes, water source move")
	quit(0)
