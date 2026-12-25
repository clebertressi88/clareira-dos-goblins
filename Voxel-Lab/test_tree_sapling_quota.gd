extends SceneTree
const STORE=preload("res://lan_store.gd")
const LOOT=preload("res://tree_loot.gd")
func _initialize()->void: run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok: printerr("SAPLING QUOTA FAIL: "+why); quit(1)
	return ok
func count_kind(game:Node,kind:int)->int:
	var n:=0
	for id:int in game.drop_kinds:
		if int(game.drop_kinds[id])==kind: n+=game.drop_amount(id)
	return n
func owned(game:Node,origin:Vector2i)->Array[Vector3i]:
	var out:Array[Vector3i]=[]
	for p:Vector3i in game.tree_records[origin]["leaves"]:
		if game.leaf_tree_owner.get(p)==origin and game.block_at(p)==game.LEAVES and not game.changes.has(p): out.append(p)
	return out
func fell(game:Node,origin:Vector2i)->bool:
	var leaves:=owned(game,origin)
	var selected:Dictionary=game.tree_sapling_selection(origin)
	var total:int=selected["sites"].size()
	if not check(total>=1 and total<=3,"quota 1..3 "+str(origin)):return false
	var expected:=0
	var apples:=0
	for p:Vector3i in leaves:
		if game.lan_leaf_supported(p,origin):continue
		if p in selected["sites"]:expected+=1
		if absi(hash(p))%18==0:apples+=1
	var before:=count_kind(game,game.ITEM_SAPLING)
	var fruit_before:=count_kind(game,game.ITEM_APPLE)
	var start:Vector3i=game.tree_records[origin]["trunks"][0]
	if not check(game.player_dig_block(start)==game.WOOD,"natural full tree fell"): return false
	return check(count_kind(game,game.ITEM_SAPLING)-before==expected and count_kind(game,game.ITEM_APPLE)-fruit_before==apples,"full fell exact saplings and unchanged apples")
func run()->void:
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var distribution:Dictionary={}
	for i in range(36):
		var origin:=Vector2i(100+i*8,104)
		game.add_tree(origin)
		var quota:int=game.tree_sapling_selection(origin)["sites"].size()
		distribution[quota]=int(distribution.get(quota,0))+1
		if not fell(game,origin): return
	if not check(distribution.size()==3,"seeded random count includes all 1,2,3"): return
	# Deliberately adjacent crowns: selected leaves belong to only one tree.
	var a:=Vector2i(100,130)
	var b:=Vector2i(102,130)
	game.add_tree(a)
	game.add_tree(b)
	var aa:Dictionary=game.tree_sapling_selection(a)
	var bb:Dictionary=game.tree_sapling_selection(b)
	for p:Vector3i in aa["sites"]:
		if not check(game.leaf_tree_owner[p]==a and p not in bb["sites"],"shared canopy ownership A"): return
	for p:Vector3i in bb["sites"]:
		if not check(game.leaf_tree_owner[p]==b,"shared canopy ownership B"): return
	var pair_before:=count_kind(game,game.ITEM_SAPLING)
	var pair_expected:int=aa["sites"].size()+bb["sites"].size()
	if not fell(game,a) or not fell(game,b):return
	for i in range(150):game.advance_decay(1.31)
	if not check(count_kind(game,game.ITEM_SAPLING)-pair_before==pair_expected,"shared canopy exact total quota after final support dies"):return
	# A partially harvested and replaced leaf retains the original entitlement.
	var origin:=Vector2i(8,6)
	var selection:Dictionary=game.tree_sapling_selection(origin).duplicate(true)
	var p:Vector3i=selection["sites"][0]
	var before:=count_kind(game,game.ITEM_SAPLING)
	game.dig_block(p,true)
	if not check(count_kind(game,game.ITEM_SAPLING)==before+1,"manual selected leaf yields one"): return
	game.changes[p]=game.LEAVES
	game.dig_block(p,true)
	if not check(count_kind(game,game.ITEM_SAPLING)==before+1,"placed replacement never rerolls"): return
	if not check(game.save_lab(),"persist partial entitlement"): return
	var saved:Dictionary=preload("res://solo_store.gd").read_valid(game.active_save_path(),false)
	if not check(LOOT.valid_rows(saved.get("sapling_sites",[])) and LOOT.decode(saved["sapling_sites"])[origin]==selection,"selection saved exactly"): return
	await process_frame
	root.remove_child(game); game.queue_free()
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.load_lab(true)
	if not check(game.tree_sapling_selection(origin)==selection,"reload same original sites"): return
	before=count_kind(game,game.ITEM_SAPLING)
	game.player_dig_block(game.tree_records[origin]["trunks"][0])
	if not check(count_kind(game,game.ITEM_SAPLING)-before==selection["sites"].size()-1,"remaining quota after reload; total life exact"): return
	# Plant/replant creates a new life at the same origin, never inherits spent cells.
	var plant:=Vector2i(200,150)
	var base:int=game.height_at(plant.x,plant.y)+1
	game.add_tree(plant,base,true)
	var first:Dictionary=game.tree_sapling_selection(plant).duplicate(true)
	if not fell(game,plant): return
	game.remove_tree_record(plant)
	game.add_tree(plant,base,true)
	var second:Dictionary=game.tree_sapling_selection(plant)
	if not check(int(second["life"])==int(first["life"])+1,"replant increments life and resets selected sites"): return
	if not fell(game,plant): return
	print("SAPLING QUOTA SOLO OK: 36 trees distribution ",distribution," adjacent ownership, exact apples, full fell, partial save/reload, replacement, replanted life")
	quit(0)
