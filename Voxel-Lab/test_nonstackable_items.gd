extends SceneTree
const STORE=preload("res://lan_store.gd")
const BAG=preload("res://bag_slots.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:errors+=1;printerr("NONSTACKABLE FAIL: "+msg)
	else:print("NONSTACKABLE OK: "+msg)
func reset(g:Node)->void:
	for k:int in g.inventory_kinds():
		if g.durable_item(k):g.equipment_items(k).clear()
		else:g.change_stock(k,-g.stock(k))
	g.slot_items.assign([0,0,0,0,0,0]);g.slot_amounts.assign([0,0,0,0,0,0]);g.backpack_slots=[]
	for id:int in g.apple_drops.keys():g.remove_drop(id)
	g.refresh_inventory()
func physical(g:Node,kind:int)->int:
	var count:=0
	for i in range(g.slot_items.size()):
		if g.slot_items[i]==kind:
			if g.slot_amounts[i]!=1:return -1
			count+=1
	for row:Array in g.backpack_slots:
		if int(row[0])==kind:
			if int(row[1])!=1:return -1
			count+=1
	return count
func run()->void:
	Engine.max_fps=60
	var g:Node=load("res://lab.tscn").instantiate();root.add_child(g);g.set_physics_process(false);await process_frame
	check(STORE.TOOL_IDS==STORE.INVENTORY_DURABLE_IDS and STORE.TOOL_IDS==BAG.DURABLE_IDS and STORE.TOOL_IDS.size()==25,"all 25 durable IDs agree across bag, stock and authority")
	for k:int in g.inventory_kinds():
		check((g.durable_item(k) and STORE.inventory_stack_size(k)==1 and BAG.limit(k)==1) if k in STORE.TOOL_IDS else (not g.durable_item(k) and STORE.inventory_stack_size(k)==64 and BAG.limit(k)==64),"physical limit "+g.item_name(k))
	var start:Vector3=g.player.position
	for k:int in STORE.TOOL_IDS:
		# Arbitrary equal wear must still occupy three real separate spaces.
		reset(g);g.player.position=start
		var uses:=maxi(1,int(STORE.tool_max(k))/2)
		for i in range(3):g.equipment_items(k).append(uses)
		g.refresh_inventory();check(physical(g,k)==3,"three distinct bag cells: "+g.item_name(k))
		check(g.assign_slot(1,k) and physical(g,k)==3 and g.slot_amounts[0]==1,"one selected hotbar cell: "+g.item_name(k))
		check(g.drop_selected() and g.assign_slot(1,k) and g.drop_selected(),"two actual Q drops: "+g.item_name(k))
		var ids:Array=g.apple_drops.keys()
		if ids.size()!=2:check(false,"drop fixture count");continue
		g.merge_drops(ids[0],ids[1])
		check(g.apple_drops.size()==2 and g.drop_amount(ids[0])==1 and g.drop_amount(ids[1])==1 and int(g.drop_club_durability[ids[0]])==uses and int(g.drop_club_durability[ids[1]])==uses,"no same-wear ground merge: "+g.item_name(k))
		# Legacy saved pile still collects two items into distinct cells.
		g.drop_amounts[ids[0]]=2;g.drop_batches[ids[0]]=[[2,300.0]];g.remove_drop(ids[1]);g.drop_pickup_delay.erase(ids[0]);g.player.position=g.apple_drops[ids[0]]
		g.update_apples(0.0)
		check(g.stock(k)==3 and physical(g,k)==3 and g.equipment_items(k)==[uses,uses,uses],"legacy pickup splits exact durability: "+g.item_name(k))
	# Non-durable items, including arrows, continue to combine up to 64.
	reset(g);g.change_stock(56,3);g.refresh_inventory();g.assign_slot(1,56);g.drop_selected();g.drop_selected()
	var arrows:Array=g.apple_drops.keys()
	if arrows.size()==2:g.merge_drops(arrows[0],arrows[1])
	check(g.apple_drops.size()==1 and g.drop_amount(g.apple_drops.keys()[0])==2,"arrows remain stackable")
	print("NONSTACKABLE ERRORS ",errors);quit(0 if errors==0 else 1)
