extends SceneTree
const BASE:=Vector3i(4,8,4)
const SUPPORT:=Vector3i(4,12,4)
const LOW:=Vector3i(4,9,4)
const SOURCE:=Vector3i(4,13,4)
const POND:=Vector3i(-10,0,-7)
const CUSTOM:=Vector3i(12,9,5)
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok: printerr("SAND SOLO FAIL: "+msg); quit(1)
	return ok
func tick(g:Node,n:int=12)->void:
	for i in range(n): g.advance_sand_authority(.11); g.advance_sand_visuals(.11)
func settle_water(g:Node)->void:
	for i in range(100):
		if g.pending_fill.is_empty() and g.draining.is_empty(): break
		g.advance_water(.2)
func fixture(g:Node)->void:
	g.changes[BASE]=g.STONE
	g.changes[SUPPORT]=g.DIRT
	g.rebuild_around(BASE)
	g.rebuild_around(SUPPORT)
func run()->void:
	var resume:bool="resume" in OS.get_cmdline_user_args()
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	if resume:
		g.load_lab(true)
		g.sand_resume_edits()
		g.recompute_water({},true)
		g.rebuild_around(LOW)
		if not check(g.block_at(LOW)==g.SAND and g.block_at(SOURCE)==g.AIR and g.block_at(SOURCE+Vector3i.UP)==g.SAND,"first fall committed in save, second still pending by support edit"): return
		tick(g)
		if not check(g.block_at(LOW)==g.SAND and g.block_at(LOW+Vector3i.UP)==g.SAND and g.block_at(SOURCE+Vector3i.UP)==g.AIR,"restart discovers and settles remaining stack, no duplicate"): return
		print("SAND SOLO RESUME OK")
		quit(0)
		return
	fixture(g)
	g.change_stock(g.SAND,4)
	if not check(g.place_block(SOURCE,g.SAND) and g.place_block(SOURCE+Vector3i.UP,g.SAND),"actual sand placements"): return
	var inventory:int=g.stock(g.SAND)
	if not check(g.dig_block(SUPPORT)==g.DIRT,"actual support removed"): return
	# Player underneath prevents the fall until he/she moves away.
	g.player.position=Vector3(LOW)+Vector3(.5,.05,.5)
	tick(g,6)
	if not check(g.block_at(SOURCE)==g.SAND and g.block_at(LOW)==g.AIR,"body under column prevents burial"): return
	g.player.position=Vector3(8.5,9.0,4.5)
	g.advance_sand_authority(.11)
	if not check(g.block_at(LOW)==g.SAND and g.block_at(SOURCE)==g.AIR and g.block_at(SOURCE+Vector3i.UP)==g.SAND,"first atomic move, second still unsupported"): return
	if not check(g.sand_visuals.has(LOW) and is_instance_valid(g.sand_visuals[LOW].proxy) and g.sand_visuals[LOW].node.position.y>LOW.y+1,"falling cube plus settled collision proxy"): return
	await physics_frame
	await physics_frame
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(2.5,9.5,4.5),Vector3(5.5,9.5,4.5),1,[g.player.get_rid()])
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(ray)
	if not check(not hit.is_empty() and hit.collider==g.sand_visuals[LOW].proxy,"actual temporary collider during fall"): return
	if not check(g.stock(g.SAND)==inventory and g.save_lab(),"gravity no inventory change and save mid cascade/animation"): return
	# This save intentionally contains one final block and one still unsupported.
	# Continue isolated test without replacing that saved checkpoint.
	tick(g)
	if not check(g.block_at(LOW+Vector3i.UP)==g.SAND and g.sand_visuals.is_empty(),"stack falls bottom-up and visual finishes"): return
	# Source under a water surface displaced only while occupied; natural source
	# remains latent, and reappears when sand is explicitly removed.
	g.player.position=Vector3(-6.5,3.5,-7.5)
	g.ensure_near(g.player.position)
	g.changes[POND+Vector3i.DOWN]=g.STONE
	g.changes[POND+Vector3i.UP]=g.DIRT
	g.recompute_water({},true)
	if not check(g.is_natural_water_source(POND) and g.place_block(POND+Vector3i.UP*2,g.SAND),"sand above natural pond"): return
	var before_water:int=g.stock(g.SAND)
	g.dig_block(POND+Vector3i.UP)
	tick(g)
	if not check(g.block_at(POND)==g.SAND and g.is_natural_water_source(POND) and not g.removed_water_sources.has(POND) and g.stock(g.SAND)==before_water,"settled sand preserves underlying natural water marker, no stock"): return
	g.dig_block(POND)
	settle_water(g)
	if not check(g.block_at(POND)==g.WATER,"natural water returns after sand dug"): return
	# A movable custom bucket source remains protected, never silently deleted.
	g.changes[CUSTOM+Vector3i.DOWN]=g.STONE
	g.changes[CUSTOM+Vector3i.UP*3]=g.DIRT
	g.custom_water_sources[CUSTOM]=true
	g.recompute_water({},true)
	g.change_stock(g.SAND,1)
	if not check(g.place_block(CUSTOM+Vector3i.UP*4,g.SAND),"sand above custom source"): return
	g.dig_block(CUSTOM+Vector3i.UP*3)
	tick(g)
	if not check(g.custom_water_sources.has(CUSTOM) and g.block_at(CUSTOM+Vector3i.UP*4)==g.SAND,"custom bucket source protected from disappearance"): return
	# Non-voxel crops/saplings must not be silently overwritten by landing sand.
	var crop:=Vector3i(15,10,5)
	g.crop_growth[crop]=1.0
	if not check(not g.sand_path_clear(crop+Vector3i.UP*2,crop),"crop landing protected"): return
	g.crop_growth.erase(crop)
	g.plantings[crop]=1.0
	if not check(not g.sand_path_clear(crop+Vector3i.UP*2,crop),"sapling landing protected"): return
	g.plantings.erase(crop)
	print("SAND SOLO OK: stack, body guard, proxy mesh, atomic save, natural/custom water, crop protection, no stock change")
	quit(0)
