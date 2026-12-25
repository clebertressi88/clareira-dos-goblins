extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var columns:Array[Vector3i]=[Vector3i(-17,8,3),Vector3i(1,8,3),Vector3i(17,8,3)]
	for p in columns:
		g.changes[p]=g.STONE
		g.changes[p+Vector3i.UP*5]=g.SAND
		g.changes[p+Vector3i.UP*6]=g.SAND
		g.build_sector(g.sector_at(p))
		g.sand_mark_column(p+Vector3i.UP*5)
	var total_moves:=0
	var worst_authority:=0
	var worst_visual:=0
	for i in range(18):
		var start:=Time.get_ticks_usec()
		g.advance_sand_authority(.11)
		worst_authority=maxi(worst_authority,Time.get_ticks_usec()-start)
		start=Time.get_ticks_usec()
		g.advance_sand_visuals(.11)
		worst_visual=maxi(worst_visual,Time.get_ticks_usec()-start)
		if g.sand_visuals.size()>g.SAND_VISUAL_LIMIT or g.sand_pending_count>g.SAND_TRACKED_LIMIT: printerr("SAND BUDGET FAIL bounded state");quit(1);return
	for p in columns:
		if g.block_at(p+Vector3i.UP)==g.SAND and g.block_at(p+Vector3i.UP*2)==g.SAND and g.block_at(p+Vector3i.UP*5)==g.AIR and g.block_at(p+Vector3i.UP*6)==g.AIR: total_moves+=2
	if total_moves!=6: printerr("SAND BUDGET FAIL cascade");quit(1);return
	print("SAND BUDGET OK six blocks, three loaded sectors; max authority us=",worst_authority," max visual us=",worst_visual," remaining=",g.sand_pending_count," visuals=",g.sand_visuals.size())
	quit(0)
