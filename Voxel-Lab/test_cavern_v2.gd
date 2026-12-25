extends SceneTree

const GEN=preload("res://cavern_generator.gd")
const STORE=preload("res://solo_store.gd")

func _initialize() -> void: run.call_deferred()

func check(good: bool,reason: String) -> bool:
	if good: return true
	printerr("CAVERN V2 FAIL: "+reason)
	quit(1)
	return false

func old_cave(p: Vector3i,top: int) -> bool:
	if (absi(p.x)<32 and absi(p.z)<32) or p.y<-10 or p.y>-7 or p.y>top-4: return false
	var cx:=posmod(p.x,40)
	var cz:=posmod(p.z,40)
	var dx:=cx-20
	var dz:=cz-20
	return absi(cz-20-roundi(sin(float(p.x)*.14)*4.0))<=1 or absi(cx-20-roundi(cos(float(p.z)*.14)*4.0))<=1 or dx*dx+dz*dz<=36

func legacy_underground(p: Vector3i,top: int,coal_limit: int=3,iron_limit: int=5) -> int:
	if (absi(p.x)<32 and absi(p.z)<32) or p.y>-3: return 3
	if old_cave(p,top): return 0
	var seam:=Vector3i(floori(float(p.x)*.5),floori(float(p.y)*.5),floori(float(p.z)*.5))
	var mineral:=absi(hash(seam))%100
	if mineral<coal_limit: return 40
	if p.y<=-5 and mineral<iron_limit: return 41
	return 3

func floor_in_mask(mask: int) -> int:
	for y in range(GEN.MIN_AIR_Y,GEN.MAX_AIR_Y):
		if GEN.contains(mask,y) and GEN.contains(mask,y+1) and not GEN.contains(mask,y-1): return y
	return -999

func cached_mask(game: Node,x: int,z: int) -> int:
	var top: int=game.height_at(x,z)
	var result:=0
	for y in range(GEN.MIN_AIR_Y,GEN.MAX_AIR_Y+1):
		if game.deep_cavern(Vector3i(x,y,z),top): result|=1<<(y-GEN.MIN_AIR_Y)
	return result

func find_edge_passage(game: Node,a: Vector2i,b: Vector2i) -> bool:
	# Flood actual foot cells, two-block clearance, rise/drop <= one block.
	# Verify the two uniquely located endpoint rooms actually connect.
	var bounds_lo:=Vector2i(mini(a.x,b.x),mini(a.y,b.y))*GEN.STRIDE
	var bounds_hi:=(Vector2i(maxi(a.x,b.x),maxi(a.y,b.y))+Vector2i.ONE)*GEN.STRIDE
	var origin:=Vector2i(GEN.node_center(a))
	var destination:=Vector2i(GEN.node_center(b))
	var floors: Dictionary={}
	for x in range(bounds_lo.x,bounds_hi.x):
		for z in range(bounds_lo.y,bounds_hi.y):
			var y:=floor_in_mask(cached_mask(game,x,z))
			if y!=-999: floors[Vector2i(x,z)]=y
	if not floors.has(origin) or not floors.has(destination): return false
	var queue: Array[Vector2i]=[origin]
	var seen: Dictionary={origin:true}
	var head:=0
	while head<queue.size():
		var q:=queue[head]
		head+=1
		if q==destination: return true
		for d: Vector2i in GEN.DIRECTIONS:
			var n:=q+d
			if floors.has(n) and not seen.has(n) and absi(int(floors[n])-int(floors[q]))<=1:
				seen[n]=true
				queue.append(n)
	return false

func closed_edge_stays_closed(game: Node,a: Vector2i,b: Vector2i) -> bool:
	var d:=b-a
	var lo:=a if d.x+d.y>0 else b
	var boundary: int=(lo.x+1)*GEN.STRIDE if d.x!=0 else (lo.y+1)*GEN.STRIDE
	var cross_low:int=lo.y*GEN.STRIDE if d.x!=0 else lo.x*GEN.STRIDE
	for cross in range(cross_low,cross_low+GEN.STRIDE):
		var first:=Vector2i(boundary-1,cross) if d.x!=0 else Vector2i(cross,boundary-1)
		var next:=first+(Vector2i.RIGHT if d.x!=0 else Vector2i.DOWN)
		if cached_mask(game,first.x,first.y)&cached_mask(game,next.x,next.y):
			return false
	return true

func count_bits(mask: int) -> int:
	var count:=0
	for bit in range(GEN.MAX_AIR_Y-GEN.MIN_AIR_Y+1):
		if mask&(1<<bit): count+=1
	return count

func compare_offset(offset: Vector2i) -> Vector2:
	var different:=0
	var total:=0
	var union:=0
	var overlap:=0
	var descs: Dictionary={}
	for center: Vector2i in [Vector2i(-240,-80),Vector2i(-182,21),Vector2i(105,90),Vector2i(167,-110)]:
		for dx in range(40):
			for dz in range(40):
				var a:=center+Vector2i(dx,dz)
				var b:=a+offset
				var masks: Array[int]=[]
				for p: Vector2i in [a,b]:
					var tile:=GEN.tile_at(p.x,p.y)
					if not descs.has(tile): descs[tile]=GEN.describe_tile(tile)
					masks.append(GEN.column_mask_for_tile(p.x,p.y,1,descs[tile]))
				if masks[0]!=masks[1]: different+=1
				total+=1
				union+=count_bits(masks[0]|masks[1])
				overlap+=count_bits(masks[0]&masks[1])
	return Vector2(float(different)/float(total),float(overlap)/float(maxi(1,union)))

func straight_runs(masks: Dictionary,lo: Vector2i,hi: Vector2i) -> PackedInt32Array:
	var runs:=PackedInt32Array()
	for axis in range(2):
		var along_lo:=lo.x if axis==0 else lo.y
		var along_hi:=hi.x if axis==0 else hi.y
		var cross_lo:=lo.y if axis==0 else lo.x
		var cross_hi:=hi.y if axis==0 else hi.x
		for across in range(cross_lo,cross_hi):
			for y in range(GEN.MIN_AIR_Y,GEN.MAX_AIR_Y+1):
				var count:=0
				for along in range(along_lo,along_hi):
					var point:=Vector2i(along,across) if axis==0 else Vector2i(across,along)
					if GEN.contains(int(masks.get(point,0)),y): count+=1
					elif count>0:
						runs.append(count)
						count=0
				if count>0: runs.append(count)
	runs.sort()
	return runs

func run() -> void:
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	# Existing implicit v1 saves remain valid and cannot leak into the pilot.
	var legacy: Dictionary={"edits":[],"counts":[0,0,0]}
	var explicit_v2: Dictionary=legacy.duplicate(true)
	explicit_v2["terrain_generation"]=2
	if not check(STORE.valid_data(legacy,false) and not STORE.valid_data(legacy,false,2) and STORE.valid_data(explicit_v2,false,2) and not STORE.valid_data(explicit_v2,false) and not STORE.valid_data(explicit_v2,true,2),"strict save version and legacy compatibility"): return
	if not check(game.terrain_generation==1 and game.active_save_path()==game.SAVE_PATH,"default stays legacy"): return
	var legacy_path: String=game.active_save_path()
	if not check(STORE.write_atomic(legacy_path,legacy,false),"write isolated test classic save"): return
	var old_bytes:=FileAccess.get_file_as_string(legacy_path)
	game.terrain_generation=2
	if not check(game.active_save_path()==game.CAVERN_V2_SAVE_PATH and game.active_save_path()!=legacy_path,"pilot cannot share world save"): return
	if not check(game.save_lab() and STORE.recover(game.active_save_path(),false,2).get("ok",false) and FileAccess.get_file_as_string(legacy_path)==old_bytes,"pilot save marker written, old bytes untouched"): return
	var pilot_data: Dictionary=STORE.recover(game.active_save_path(),false,2)["data"]
	if not check(pilot_data.get("terrain_generation",0)==2 and not STORE.recover(game.active_save_path(),false).get("ok",false),"v2 save cannot open as legacy"): return
	print("CAVERN V2 SAVE OK: separate file, strict version, old bytes unchanged")

	var old_counts: Dictionary={"coal":0,"iron":0,"air":0}
	var new_counts: Dictionary={"coal":0,"iron":0,"air":0}
	var both_old: Dictionary={"coal":0,"iron":0}
	var both_new: Dictionary={"coal":0,"iron":0}
	var cols:=0
	var floors: Dictionary={}
	var roofs: Dictionary={}
	var clearances: Dictionary={}
	var signatures: Dictionary={}
	var old_signatures: Dictionary={}
	var widths: Dictionary={}
	var old_wrong:=0
	var protected_wrong:=0
	var deterministic_wrong:=0
	for x in range(-272,-72):
		var run_width:=0
		for z in range(-62,98):
			var top: int=game.height_at(x,z)
			var mask:=GEN.column_mask(x,z,top)
			# The generator/profile is independent of chunk order/cache.
			signatures[Vector2i(x,z)]=mask
			var old_mask:=0
			for y in range(GEN.MIN_AIR_Y,GEN.MAX_AIR_Y+1):
				if old_cave(Vector3i(x,y,z),top): old_mask|=1<<(y-GEN.MIN_AIR_Y)
			old_signatures[Vector2i(x,z)]=old_mask
			if GEN.column_mask(x,z,top)!=mask: deterministic_wrong+=1
			if mask!=0:
				run_width+=1
				cols+=1
				var low:=floor_in_mask(mask)
				var high: int=-999
				for y in range(GEN.MIN_AIR_Y,GEN.MAX_AIR_Y+1):
					if GEN.contains(mask,y): high=y
				floors[low]=true
				roofs[high]=true
				clearances[high-low+1]=true
				if low==-999 or high>top-4: protected_wrong+=1
			elif run_width>0:
				widths[run_width]=true
				run_width=0
			for y in range(-11,-3):
				if y>top-4: continue
				var p:=Vector3i(x,y,z)
				var expected:=legacy_underground(p,top)
				game.terrain_generation=1
				var old: int=game.underground_kind(p,top)
				if old!=expected or game.deep_cavern(p,top)!=old_cave(p,top): old_wrong+=1
				game.terrain_generation=2
				var now: int=game.underground_kind(p,top)
				if old==0: old_counts.air+=1
				elif old==40: old_counts.coal+=1
				elif old==41: old_counts.iron+=1
				if now==0: new_counts.air+=1
				elif now==40: new_counts.coal+=1
				elif now==41: new_counts.iron+=1
				if old!=0 and now!=0:
					if old==40: both_old.coal+=1
					elif old==41: both_old.iron+=1
					if now==40: both_new.coal+=1
					elif now==41: both_new.iron+=1
					if now in [40,41] and now!=old: deterministic_wrong+=1
			if game.solid_at(Vector3i(x,game.MIN_Y,z))!=game.BEDROCK: protected_wrong+=1
		if run_width>0: widths[run_width]=true
	if not check(old_wrong==0 and protected_wrong==0 and deterministic_wrong==0 and cols>1000,"legacy formula exact, bedrock/soil preserved, same deterministic input and ore type"): return
	if not check(floors.size()>=3 and roofs.size()>=4 and clearances.size()>=4 and widths.size()>=6,"irregular walls, changing width, floor, roof and height"): return
	print("CAVERN V2 GEOMETRY OK: cave cols=",cols," widths=",widths.keys()," floor y=",floors.keys()," roof y=",roofs.keys()," clearances=",clearances.keys()," legacy mismatch=",old_wrong)
	var coal_drop:=1.0-float(both_new.coal)/float(both_old.coal)
	var iron_drop:=1.0-float(both_new.iron)/float(both_old.iron)
	var total_drop:=1.0-float(both_new.coal+both_new.iron)/float(both_old.coal+both_old.iron)
	if not check(both_new.coal>0 and both_new.iron>0 and absf(coal_drop-.20)<.055 and absf(iron_drop-.20)<.055 and absf(total_drop-.20)<.035,"approximately 20% fewer ore occurrences on identical rock cells"): return
	print("CAVERN V2 ORE OK: shared rock old/new coal=",both_old.coal,"/",both_new.coal," (",coal_drop*100,"%) iron=",both_old.iron,"/",both_new.iron," (",iron_drop*100,"%) total reduction=",total_drop*100,"%")
	print("CAVERN V2 TOTAL (geometry included): legacy=",old_counts," new=",new_counts)
	# Confirm all existing biome threshold variants retain their relative richness
	# under the same seam gate. (The pilot itself is intentionally classic-only.)
	var biome_counts: Array=[]
	for limits: Vector2i in [Vector2i(3,5),Vector2i(5,9),Vector2i(4,6),Vector2i(2,6)]:
		var old_c:=0
		var old_i:=0
		var new_c:=0
		var new_i:=0
		for sx in range(-64,64):
			for sz in range(-64,64):
				for sy in range(-6,-1):
					var seam:=Vector3i(sx,sy,sz)
					var mineral:=absi(hash(seam))%100
					if mineral<limits.x:
						old_c+=1
						if GEN.keep_ore(seam): new_c+=1
					elif mineral<limits.y:
						old_i+=1
						if GEN.keep_ore(seam): new_i+=1
		if not check(new_c>0 and new_i>0 and absf(1.0-float(new_c)/float(old_c)-.20)<.055 and absf(1.0-float(new_i)/float(old_i)-.20)<.055,"biome thresholds retain both ore types and about 80% of occurrences"): return
		biome_counts.append([limits,old_c,new_c,old_i,new_i])
	print("CAVERN V2 BIOME ORE OK: thresholds/old/new coal/old/new iron=",biome_counts)
	# Graph topology over a broad region: connected radial parent tree, actual
	# dead-end rooms, junctions, nonuniform link lengths and uncarved links.
	var degree_counts: Dictionary={}
	var lengths: Dictionary={}
	var enabled:=0
	var possible:=0
	for tx in range(-12,13):
		for tz in range(-12,13):
			var tile:=Vector2i(tx,tz)
			if GEN.forbidden(tile): continue
			var desc:=GEN.describe_tile(tile)
			var degree:int=desc["degree"]
			if not check(degree>=1 and degree<=4 and float(desc["rx"])<=7.0 and float(desc["rz"])<=7.0,"bounded rooms and no isolated graph node"): return
			degree_counts[degree]=int(degree_counts.get(degree,0))+1
			for d: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
				var other:=tile+d
				if GEN.forbidden(other): continue
				possible+=1
				if GEN.edge_enabled(tile,other):
					enabled+=1
					var delta:Vector2=GEN.node_center(other)-GEN.node_center(tile)
					lengths[roundi(absf(delta.x) if d.x!=0 else absf(delta.y))]=true
			var current:=tile
			var steps:=0
			while not GEN.is_ring(current) and steps<100:
				var next:=GEN.parent_of(current)
				if not check(GEN.edge_enabled(current,next),"parent edge exists"): return
				current=next
				steps+=1
			if not check(GEN.is_ring(current),"every outer parent chain reaches protected ring"): return
	var density:=float(enabled)/float(possible)
	if not check(float(degree_counts.get(1,0))/621.0>.12 and float(degree_counts.get(3,0)+degree_counts.get(4,0))/621.0>.10 and density>.45 and density<.72 and lengths.size()>=15,"network has actual blind ends, varied junctions/lengths and many sealed links"): return
	print("CAVERN V2 GRAPH OK: degrees=",degree_counts," link density=",density," distinct lengths=",lengths.keys())
	var old_runs:=straight_runs(old_signatures,Vector2i(-272,-62),Vector2i(-72,98))
	var new_runs:=straight_runs(signatures,Vector2i(-272,-62),Vector2i(-72,98))
	var old_p95:=old_runs[floori(.95*float(old_runs.size()-1))]
	var new_p95:=new_runs[floori(.95*float(new_runs.size()-1))]
	print("CAVERN V2 SIGHTLINE: longest straight open back/forward row old/new=",old_runs[-1],"/",new_runs[-1]," p95=",old_p95,"/",new_p95)
	# Short, curved links should not introduce giant open straight corridors.
	if not check(new_p95<=old_p95+2 and new_runs[-1]<=64,"no oversized straight corridor in broad sample"): return
	for offset: Vector2i in [Vector2i(32,0),Vector2i(40,0),Vector2i(80,0),Vector2i(0,32),Vector2i(0,40),Vector2i(0,80)]:
		var comparison:=compare_offset(offset)
		if not check(comparison.x>.20 and comparison.y<.55,"sections shifted by chunk/40/80 must not repeat"): return
		print("CAVERN V2 VARIATION offset=",offset," differing columns=",comparison.x*100,"% air overlap Jaccard=",comparison.y)
	# Routes from eight distant graph positions to the outer ring. Each actual
	# link is flood-tested once; their shared accessible room endpoints connect.
	var checked: Dictionary={}
	var route_steps:=0
	for origin: Vector2i in [Vector2i(-10,-4),Vector2i(-10,6),Vector2i(-4,-10),Vector2i(6,-10),Vector2i(10,-3),Vector2i(10,7),Vector2i(-5,10),Vector2i(7,10)]:
		var current:=origin
		while not GEN.is_ring(current):
			var next:=GEN.parent_of(current)
			var key:=str(current)+":"+str(next)
			if not checked.has(key):
				if not check(find_edge_passage(game,current,next),"real graph link passable "+key): return
				checked[key]=true
			route_steps+=1
			current=next
	# Verify some omitted edges are truly sealed at the seam, not accidental
	# neighboring passages through a periodic tile boundary.
	var sealed:=0
	for tx in range(-6,-2):
		for tz in range(-2,3):
			var a:=Vector2i(tx,tz)
			for d: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
				var b:=a+d
				if not GEN.edge_enabled(a,b):
					if not check(closed_edge_stays_closed(game,a,b),"disabled link must remain rock at seam"): return
					sealed+=1
	if not check(sealed>=8 and checked.size()>=40,"enough independent physical routes and dead-end links tested"): return
	print("CAVERN V2 PATH OK: ",route_steps," route steps, ",checked.size()," distinct walkable links, ",sealed," closed links remain sealed")
	# Same output when visiting the same columns in reverse order after cache clear.
	game.cavern_mask_cache.clear()
	game.cavern_tile_cache.clear()
	var keys: Array=signatures.keys()
	keys.reverse()
	for key: Vector2i in keys:
		var top: int=game.height_at(key.x,key.y)
		var mask: int=signatures[key]
		for y in range(GEN.MIN_AIR_Y,GEN.MAX_AIR_Y+1):
			if game.deep_cavern(Vector3i(key.x,y,key.y),top)!=GEN.contains(mask,y):
				if not check(false,"reverse order mask differs"): return
	if not check(game.cavern_mask_cache.size()<=game.CAVERN_CACHE_LIMIT and game.cavern_tile_cache.size()<=game.CAVERN_TILE_CACHE_LIMIT,"bounded caches"): return
	print("CAVERN V2 DETERMINISM OK: reverse-order entire region and cache bound")
	# Actual game terrain mesh, not a proxy generator. Remote sector around screenshot.
	var cell:=Vector3i(-182,-10,21)
	var sector: Vector2i=game.sector_at(cell)
	var old_ms: Array[float]=[]
	var new_ms: Array[float]=[]
	var old_vertices:=0
	var new_vertices:=0
	for generation in [1,2]:
		game.terrain_generation=generation
		game.cavern_mask_cache.clear()
		game.cavern_tile_cache.clear()
		for dx in range(-1,2):
			for dz in range(-1,2):
				var key:=sector+Vector2i(dx,dz)
				var at:=Time.get_ticks_usec()
				game.build_sector(key)
				var elapsed:=float(Time.get_ticks_usec()-at)/1000.0
				var model: MeshInstance3D=game.chunks[key].get_node("Mesh")
				var vertices:=0
				for i in range(model.mesh.get_surface_count()): vertices+=model.mesh.surface_get_array_len(i)
				if generation==1: old_ms.append(elapsed); old_vertices+=vertices
				else: new_ms.append(elapsed); new_vertices+=vertices
	old_ms.sort()
	new_ms.sort()
	print("CAVERN V2 MESH: 9 actual remote sectors old/new median ms=",old_ms[4],"/",new_ms[4]," vertices=",old_vertices,"/",new_vertices)
	print("CAVERN V2 OK")
	quit(0)
