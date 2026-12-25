extends SceneTree
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:printerr("SWORD MINING FAIL: "+label);quit(1)
	return ok
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await physics_frame
	g.set_physics_process(false)
	var p:=Vector3i(2,19,2)
	g.changes[p]=g.DIRT
	g.build_sector(g.sector_at(p))
	g.player.position=Vector3(2.5,18,3.5)
	g.sword_durability.assign([30])
	g.grant_tool(g.ITEM_STONE_SWORD,90)
	for kind:int in [g.ITEM_WOOD_SWORD,g.ITEM_STONE_SWORD]:
		if g.lan_mode:
			# Intentional forged local sword to test host rejects unsupported mining.
			g.slot_items[0]=kind
			g.slot_amounts[0]=1
		else:g.assign_slot(1,kind)
		g.selected=1
		if not check(g.selected_material()==kind and not g.start_mining(p) and g.player_dig_block(p)==g.AIR and g.block_at(p)==g.DIRT,"sword cannot damage dirt"):return
		if g.lan_mode:
			if not check(g.lan.ready_for_play and not g.lan._valid_mining_tool(1,0) and g.lan.request_mining_begin(p,kind)==0,"host rejects sword mining"):return
			g.lan.request_block(false,p,0)
			if not check(g.block_at(p)==g.DIRT,"host direct request cannot bypass sword"):return
		else:
			var before:int=g.goblin_health
			g.goblin_waiting_spawn=false
			g.goblin_health=100
			if not check(g.player_attack_goblin() and g.goblin_health==(75 if kind==g.ITEM_WOOD_SWORD else 65),"sword retains combat"):return
	g.slot_items[0]=g.AIR
	g.slot_amounts[0]=0
	if not check(g.start_mining(p),"empty hand still mines dirt"):return
	g.cancel_mining()
	print("SWORD MINING OK ", "HOST" if g.lan_mode else "SOLO")
	quit(0)
