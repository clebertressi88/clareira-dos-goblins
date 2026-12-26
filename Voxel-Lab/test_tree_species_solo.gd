extends SceneTree
const STORE=preload("res://solo_store.gd")
const SPECIES=preload("res://wood_species.gd")
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if ok:print("TREE SPECIES SOLO PASS: ",msg)
	else:failures+=1;printerr("TREE SPECIES SOLO FAIL: ",msg)
func count_kind(g:Node,kind:int)->int:
	var n:=0
	for id:int in g.drop_kinds:
		if g.drop_kinds[id]==kind:n+=g.drop_amount(id)
	return n
func game()->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	return g
func run()->void:
	var g:=game()
	check(g.terrain_generation==10,"native solo profile10 selected")
	var a:=Vector3i(2,15,2)
	var b:=Vector3i(7,15,2)
	for p:Vector3i in [a,b]:
		g.changes[p+Vector3i.DOWN]=g.GRASS
		g.rebuild_around(p)
	g.change_stock(87,1);g.change_stock(91,1)
	check(g.plant_sapling(a,87) and g.plant_sapling(b,91) and g.stock(87)==0 and g.stock(91)==0,"two physical species seeds planted")
	g.plantings[a]=0.0
	g.advance_plantings(.1)
	check(g.block_at(a)==84 and g.plantings.has(b) and g.sapling_kind(b)==91,"grown typed ipê and pending typed pine")
	check(g.save_lab() and not STORE.read_valid(g.active_save_path(),true,10,g.terrain_seed).is_empty(),"solo typed tree save validated")
	root.remove_child(g);g.queue_free();await process_frame
	root.set_meta("reino_world_boot_args",PackedStringArray(["--world-seed-v6","324553"]))
	g=game()
	check(g.block_at(a)==84 and g.plantings.has(b) and g.sapling_kind(b)==91,"solo saved growth + pending species restored")
	g.plantings[b]=0.0
	g.advance_plantings(.1)
	check(g.block_at(b)==88,"pine grows after restart")
	var o:=Vector2i(b.x,b.z)
	var trunks:int=g.tree_records[o]["trunks"].size()
	var quota:int=g.tree_sapling_selection(o)["sites"].size()
	check(g.player_dig_block(b)==88,"physical solo whole pine fells")
	check(count_kind(g,88)==trunks and count_kind(g,91)==quota and count_kind(g,5)==0 and count_kind(g,9)==0,"exact pine logs and typed seed quota, no oak conversions")
	g.player_dig_block(b)
	check(count_kind(g,88)==trunks and count_kind(g,91)==quota,"already harvested tree cannot duplicate")
	check(g.save_lab(),"fell edits and resulting typed drops save")
	print("TREE SPECIES SOLO ERRORS ",failures)
	quit(1 if failures else 0)
