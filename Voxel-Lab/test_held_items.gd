extends SceneTree
const LAN=preload("res://lan_session.gd")
func _initialize() -> void: run.call_deferred()
func check(v:bool,msg:String)->bool:
	if not v: printerr("HELD FAIL: "+msg); quit(1)
	return v
func wait_for(test:Callable,seconds:=12.0)->bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func remote_kind(lan:Node,id:int)->int:
	if not lan.avatars.has(id): return -1
	var item:MeshInstance3D=lan.avatars[id].get_node("PlayerVisual/HeldItem")
	return int(item.get_meta("held_kind",-1))
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	var item:MeshInstance3D=g.mining_view_tool
	if solo:
		var kinds:Array=[g.GLASS,g.COAL_ORE,g.ITEM_CHARCOAL,g.WOOD,g.ITEM_APPLE,g.ITEM_WHEAT,g.CHEST,g.ITEM_WOOD_PICK]
		for kind:int in kinds:
			g.slot_items[0]=kind
			g.selected=1
			if kind==g.ITEM_WOOD_PICK: g.grant_tool(kind,5)
			else: g.change_stock(kind,1)
			var before:int=g.stock(kind)
			g.update_mining_view_pose(.05)
			if not check(item.visible and item.mesh!=null and item.material_override!=null and g.stock(kind)==before,"render real held kind "+str(kind)): return
			var mesh:Mesh=item.mesh
			g.update_mining_view_pose(.05)
			if not check(mesh==item.mesh,"cached mesh "+str(kind)): return
			if kind==g.GLASS and not check(item.material_override==g.glass_material and g.glass_material.transparency!=0,"glass alpha"): return
			if kind==g.ITEM_CHARCOAL and not check(item.mesh==g.charcoal_mesh and item.material_override==g.charcoal_material,"coal authentic shape"): return
			if kind==g.ITEM_WOOD_PICK and not check(is_equal_approx(item.scale.x,1.0) and item.mesh==g.dropped_tool_meshes[kind],"tool original scale"): return
		g.slot_items[0]=g.GLASS
		g.change_stock(g.GLASS,-g.stock(g.GLASS))
		g.update_mining_view_pose(.05)
		if not check(not item.visible,"depleted slot empty"): return
		print("HELD SOLO OK: 8 kinds, authentic mesh/material, stock untouched, depleted hidden")
		quit(0); return
	var lan:Node=g.lan
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"real peers admitted"): return
	var other:int=1
	if host:
		for id:int in lan.participants:
			if id!=1: other=id
		for id:int in lan.participants:
			lan.inventories[id][g.GLASS]=1
			lan.inventories[id][g.ITEM_CHARCOAL]=1
			if id!=1: lan._inventory_sync.rpc_id(id,LAN.STORE.inventory_rows(lan.inventories[id]))
			else: lan._inventory_sync(LAN.STORE.inventory_rows(lan.inventories[id]))
	if not check(await wait_for(func():return g.stock(g.GLASS)>0 and g.stock(g.ITEM_CHARCOAL)>0),"authoritative inventory arrives"): return
	g.slot_items[0]=g.GLASS if host else g.ITEM_CHARCOAL
	g.selected=1
	var expected:int=g.ITEM_CHARCOAL if host else g.GLASS
	if not check(await wait_for(func():return remote_kind(lan,other)==expected),"other peer receives held item kind"): return
	var remote:MeshInstance3D=lan.avatars[other].get_node("PlayerVisual/HeldItem")
	if not check(remote.visible and remote.material_override==(g.charcoal_material if host else g.glass_material),"remote authentic mesh material"): return
	await create_timer(1.0).timeout
	if host: 
		lan.inventories[other].erase(g.ITEM_CHARCOAL)
		# Guest keeps its spoofed selection; host inventory governs displayed item.
	else: g.slot_items[0]=g.ITEM_CHARCOAL # remains selected
	if host and not check(await wait_for(func():return remote_kind(lan,other)==0),"host hides unowned item despite guest selection"): return
	await create_timer(1.5).timeout
	print("HELD LAN OK: "+("host" if host else "guest")+" authentic remote item and authoritative selection")
	quit(0)
