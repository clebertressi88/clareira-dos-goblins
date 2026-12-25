extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const POND:=Vector3i(-10,0,-7)
const BIOME:=Vector3i(114,0,-40)
func _initialize() -> void: run.call_deferred()
func check(ok:bool,msg:String) -> bool:
	if not ok: printerr("WATER REFILL FAIL: "+msg); quit(1)
	return ok
func settle(g:Node) -> void:
	for i in range(120):
		if g.pending_fill.is_empty() and g.draining.is_empty(): break
		g.advance_water(.2)
func surface_quad(g:Node,p:Vector3i) -> bool:
	g.build_water_sector(g.sector_at(p))
	var key:Vector2i=g.sector_at(p)
	if not g.water_meshes.has(key) or g.water_meshes[key].mesh==null: return false
	var mesh:Mesh=g.water_meshes[key].mesh
	var arrays:Array=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var height:float=float(p.y)+g.surface_height(p)
	var count:=0
	for i in range(0,vertices.size(),3):
		var v:Vector3=(vertices[i]+vertices[i+1]+vertices[i+2])/3.0
		if normals[i].y>.99 and is_equal_approx(v.y,height) and v.x>p.x and v.x<p.x+1 and v.z>p.z and v.z<p.z+1: count+=1
	return count==2
func fixture(g:Node,p:Vector3i) -> void:
	# Five sides sealed; only this natural source can refill its own cavity.
	for n:Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK,Vector3i.DOWN]: g.changes[p+n]=g.STONE
	g.recompute_water({},true)
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:bool=args.size()>0 and args[0] in ["--lan-host","--lan-host-biomas"]
	var guest:bool=args.size()>0 and args[0]=="--lan-join"
	var p:=BIOME if "biome" in args or "--lan-host-biomas" in args else POND
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	if host or guest:
		await test_lan(g,p,host,"resume" in args)
		return
	fixture(g,p)
	if not check(g.block_at(p)==g.WATER and surface_quad(g,p),"baseline surface and physical source"): return
	g.dirt_count=8
	if not check(g.place_block(p+Vector3i.UP,g.DIRT) and g.block_at(p)==g.WATER,"roof above water leaves water physical"): return
	var roof_quad:=surface_quad(g,p)
	print("WATER REFILL roof_quad=",roof_quad)
	g.dig_block(p+Vector3i.UP)
	if not check(g.place_block(p,g.DIRT) and g.block_at(p)==g.DIRT,"placed solid displaces water"): return
	g.dig_block(p)
	settle(g)
	print("WATER REFILL restored=",g.block_at(p)==g.WATER, " removed=",g.removed_water_sources.has(p))
	if not check(g.block_at(p)==g.WATER and not g.removed_water_sources.has(p) and roof_quad,"natural refill and roof mesh"): return
	# Bucket removal is intentional and stays drained. A solid cover must not resurrect it.
	if not check(g.bucket_water_edit(p,true) and g.removed_water_sources.has(p),"bucket removes natural source intentionally"): return
	settle(g)
	if not check(g.place_block(p,g.DIRT) and g.dig_block(p)==g.DIRT,"cover intentionally drained source"): return
	settle(g)
	if not check(g.block_at(p)==g.AIR and g.removed_water_sources.has(p),"intentional bucket removal retained"): return
	# At the sector boundary, a water column is full; its exposed neighbour
	# is only .9 high. The connecting strip must have actual mesh vertices.
	if not check(join_quad(g),"cross-sector full-to-partial water has connecting side strip"): return
	print("WATER REFILL SOLO OK")
	quit(0)
func join_quad(g:Node) -> bool:
	var a:=Vector3i(15,20,15)
	var b:=a+Vector3i.RIGHT
	for cell in [a,b,a+Vector3i.UP]:
		g.flooded[cell]=true
		g.water_level[cell]=0
	g.rebuild_flooded_index()
	var key:Vector2i=g.sector_at(a)
	g.build_water_sector(key)
	var arrays:Array=g.water_meshes[key].mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var low:=false
	var high:=false
	for i in range(vertices.size()):
		var v:=vertices[i]
		if normals[i].x>.99 and is_equal_approx(v.x,16.0) and v.z>=15 and v.z<=16:
			if is_equal_approx(v.y,20.9): low=true
			if is_equal_approx(v.y,21.0): high=true
	return low and high
func wait_for(test:Callable,seconds:float=25) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func test_lan(g:Node,p:Vector3i,host:bool,resume:bool) -> void:
	var l:Node=g.lan
	if host:
		if not resume: fixture(g,p)
		if not check(g.block_at(p)==g.WATER and not g.removed_water_sources.has(p) and l.save_now(),"host init/restart original natural source"): return
		print("WATER REFILL HOST READY")
		if not check(await wait_for(func(): return l.participants.size()==2),"guest joined"): return
		var id:=0
		for peer:int in l.participants:
			if peer!=1: id=peer
		if not resume:
			l._stock_add(id,g.DIRT,4)
			l._stock_add(id,g.CHEST,1)
			l._send_stock(id)
		if not check(await wait_for(func(): return l.participants.size()==1,35),"guest left"): return
		settle(g)
		if not check(g.block_at(p)==g.WATER and not g.removed_water_sources.has(p) and l.save_now(),"host water restored and saved"): return
		print("WATER REFILL HOST OK")
	else:
		if not check(await wait_for(func(): return l.ready_for_play),"guest descriptor ready"): return
		settle(g)
		if not check(g.block_at(p)==g.WATER and not g.removed_water_sources.has(p),"guest snapshot water"): return
		if not resume:
			if not check(await wait_for(func(): return g.stock(g.DIRT)>=4 and g.stock(g.CHEST)==1),"fixture materials"): return
			var dirt_before:int=g.stock(g.DIRT)
			g.player.position=Vector3(p)+Vector3(.5,.1,.5)
			g.ensure_near(g.player.position)
			await create_timer(.5).timeout
			l.request_block(true,p,g.DIRT)
			await create_timer(.35).timeout
			if not check(g.block_at(p)==g.WATER and g.stock(g.DIRT)==dirt_before,"body guard denies water block inside player, no debit"): return
			g.player.position=Vector3(p)+Vector3(.5,3,.5)
			g.ensure_near(g.player.position)
			await create_timer(.5).timeout
			l.request_block(true,p,g.CHEST)
			await create_timer(.35).timeout
			if not check(g.block_at(p)==g.WATER and g.stock(g.CHEST)==1,"structures denied in water without debit"): return
			l.request_block(true,p+Vector3i.UP,g.DIRT)
			if not check(await wait_for(func(): return g.block_at(p+Vector3i.UP)==g.DIRT),"network roof placed"): return
			if not check(g.block_at(p)==g.WATER and surface_quad(g,p),"network roof leaves physical water and surface mesh"): return
			await create_timer(.15).timeout
			l.request_mining_begin(p+Vector3i.UP,0)
			await create_timer(1.3).timeout
			l.request_mining_finish(p+Vector3i.UP,0)
			if not check(await wait_for(func(): return g.solid_at(p+Vector3i.UP)==g.AIR),"network roof removed"): return
			await create_timer(.15).timeout
			l.request_block(true,p,g.DIRT)
			if not check(await wait_for(func(): return g.block_at(p)==g.DIRT),"network solid over source"): return
			await create_timer(.2).timeout
			l.request_mining_begin(p,0)
			await create_timer(3.0).timeout
			l.request_mining_finish(p,0)
			if not check(await wait_for(func(): return g.solid_at(p)==g.AIR),"network mining removes cover"): return
			settle(g)
			if not check(g.block_at(p)==g.WATER and not g.removed_water_sources.has(p) and surface_quad(g,p),"network source and mesh restored"): return
		l.begin_leave()
		if not check(await wait_for(func(): return l.leave_finished,10) and l.leave_ok,"guest leave save"): return
		print("WATER REFILL GUEST OK")
	quit(0)
