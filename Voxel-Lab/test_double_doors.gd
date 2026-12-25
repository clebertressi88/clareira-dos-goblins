extends SceneTree
const STORE=preload("res://lan_store.gd")
const RIGHT=[Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.LEFT,Vector3i.BACK]
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("DOUBLE DOOR FAIL: "+why); quit(1)
	return ok
func wait_for(test: Callable,seconds:=10.0) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func local_to_world(cell: Vector3i,turn: int,local: Vector3) -> Vector3:
	var center:=Vector3(.5,0,.5)
	return Vector3(cell)+center+(local-center).rotated(Vector3.UP,float(turn)*PI*.5)
func local_bounds(game: Node,cell: Vector3i,turn: int,neighbors: bool=true) -> AABB:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	game.append_structure_mesh(s,cell,game.block_at(cell),turn,neighbors)
	var verts: PackedVector3Array=s.commit().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var center:=Vector3(.5,0,.5)
	var first:Vector3=(verts[0]-Vector3(cell)-center).rotated(Vector3.UP,-float(turn)*PI*.5)+center
	var box:=AABB(first,Vector3.ZERO)
	for v:Vector3 in verts:
		box=box.expand((v-Vector3(cell)-center).rotated(Vector3.UP,-float(turn)*PI*.5)+center)
	return box
func check_closed_pair(game: Node,left: Vector3i,turn: int) -> bool:
	var right: Vector3i=left+RIGHT[turn]
	if not check(game.block_at(left)==game.DOOR and game.block_at(right)==game.DOOR,"both closed"): return false
	for dy in [0,1]:
		var l:=local_bounds(game,left+Vector3i.UP*dy,turn)
		var r:=local_bounds(game,right+Vector3i.UP*dy,turn)
		if not check(absf(l.end.x-1.0)<.0001 and absf(r.position.x)<.0001,"closed panel halves meet with no overlap or hole "+str([turn,dy,l,r])): return false
		if not check(absf(l.position.x-.02)<.0001 and absf(r.end.x-.98)<.0001,"old external clearance unchanged"): return false
		if not check(absf(l.position.z-.035)<.0001 and absf(r.position.z-.035)<.0001,"same door plane"): return false
	return true

func check_pair(game: Node,left: Vector3i,turn: int) -> bool:
	var right: Vector3i=left+RIGHT[turn]
	if not check(game.door_pair_hinge(left,turn)==-1 and game.door_pair_hinge(right,turn)==1,"external hinges "+str(turn)): return false
	if not check(game.block_at(left)==game.DOOR_OPEN and game.block_at(right)==game.DOOR_OPEN,"both open"): return false
	for dy in [0,1]:
		var l:=local_bounds(game,left+Vector3i.UP*dy,turn)
		var r:=local_bounds(game,right+Vector3i.UP*dy,turn)
		if not check(l.end.x<=.221 and r.position.x>=.779 and l.position.z>=.034 and r.position.z>=.034 and l.end.z>=.994 and r.end.z>=.994,"both leaves extend SAME local +Z, outer edges and clear gap "+str([l,r])): return false
	return true

func collision_check(game:Node,left:Vector3i,turn:int,closed:bool) -> bool:
	await physics_frame
	await physics_frame
	var space:PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
	for x in [.7,.9999,1.0,1.0001,1.3]:
		var from:=local_to_world(left,turn,Vector3(x,.8,-.35))
		var to:=local_to_world(left,turn,Vector3(x,.8,1.3))
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,[game.player.get_rid()]))
		if not check(hit.is_empty()!=closed,"actual collider closed/open "+str([turn,x,closed])): return false
	return true

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var restart:=args.has("phase2")
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var pairs:Array[Vector3i]=[Vector3i(15,18,2),Vector3i(3,18,4),Vector3i(8,18,5),Vector3i(12,18,9)]
	if solo:
		game.change_stock(game.DOOR,9)
		for turn in range(4):
			var left:=pairs[turn]
			var right:Vector3i=left+RIGHT[turn]
			game.changes[left+Vector3i.DOWN]=game.STONE
			game.changes[right+Vector3i.DOWN]=game.STONE
			game.player.position=local_to_world(left,turn,Vector3(.5,0,-2))
			game.player.rotation.y=float(turn)*PI*.5-PI
			if not check(game.place_block(left,game.DOOR) and game.door_pair_hinge(left,turn)==0,"single first placement"): return
			if not check(local_bounds(game,left,turn)==local_bounds(game,left,turn,false),"single mesh untouched"): return
			if not check(game.place_block(right,game.DOOR),"second placement"): return
			if not check(check_closed_pair(game,left,turn),"closed seam"): return
			if not check(await collision_check(game,left,turn,true),"closed collision including exact seam"): return
			if not check(game.toggle_structure(left) and game.block_at(right)==game.DOOR and game.toggle_structure(right),"independent open"): return
			if not check(check_pair(game,left,turn),"paired mesh"): return
			if not check(await collision_check(game,left,turn,false),"both open collision"): return
			game.player.position=local_to_world(left,turn,Vector3(1,.05,-.35))
			await physics_frame
			if not check(game.player.move_and_collide(Vector3(0,0,1.7).rotated(Vector3.UP,float(turn)*PI*.5))==null,"actual capsule crosses double opening"): return
		# A third same-plane door makes the row ambiguous. Removing it restores
		# the pair across a chunk seam TWO cells from that edit.
		var left:=pairs[0]
		var third:=left+Vector3i.RIGHT*2
		game.changes[third+Vector3i.DOWN]=game.STONE
		game.player.position=Vector3(third)+Vector3(.5,0,-2)
		game.player.rotation.y=-PI
		if not check(game.place_block(third,game.DOOR) and game.door_pair_hinge(left,0)==0,"ambiguous row preserves singles"): return
		if not check(game.player_dig_block(third)==game.DOOR and check_pair(game,left,0),"remove third restores pair across chunk"): return
		if not check(await collision_check(game,left,0,false),"rebuilt chunk seam collision"): return
		if not check(game.stock(game.DOOR)==0 and game.save_lab(),"exact placements and save"): return
		await process_frame
		root.remove_child(game); game.queue_free()
		game=load("res://lab.tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.load_lab(true)
		for turn in range(4):
			if not check(check_pair(game,pairs[turn],turn),"restored paired orientation"): return
		if not check(game.player_dig_block(pairs[0]+Vector3i.RIGHT)==game.DOOR and game.door_pair_hinge(pairs[0],0)==0 and local_bounds(game,pairs[0],0)==local_bounds(game,pairs[0],0,false),"existing single restored when partner removed"): return
		print("DOUBLE DOOR SOLO OK: four closed seams, four orientations, same-room mirrored leaves, real collider/capsule, chunk seam, independent opening and save")
		quit(0); return
	var lan:Node=game.lan
	if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),20),"real LAN ready"): return
	var left:=pairs[0]
	var right:=left+Vector3i.RIGHT
	if not restart:
		if host:
			var guest_id:=0
			for id: int in lan.participants:
				if id!=1: guest_id=id
			for cell in [left,right]:
				lan._apply_block(cell+Vector3i.DOWN,game.STONE,0,0,0)
				lan._commit_block.rpc_id(guest_id,cell+Vector3i.DOWN,game.STONE,0,0,0)
			lan._stock_add(guest_id,game.DOOR,2)
			lan._send_stock(guest_id)
		else:
			if not check(await wait_for(func(): return game.stock(game.DOOR)==2),"guest stock"): return
			game.player.position=Vector3(left)+Vector3(1,0,-2)
			game.player.rotation.y=-PI
			await create_timer(.4).timeout
			lan.request_block(true,left,game.DOOR)
			if not check(await wait_for(func(): return game.block_at(left)==game.DOOR),"guest first door"): return
			await create_timer(.12).timeout
			lan.request_block(true,right,game.DOOR)
			if not check(await wait_for(func(): return game.block_at(right)==game.DOOR),"guest second door"): return
			if not check(check_closed_pair(game,left,0) and await collision_check(game,left,0,true),"guest closed mesh seam and collision"): return
			lan.request_toggle(left)
			if not check(await wait_for(func(): return game.block_at(left)==game.DOOR_OPEN) and game.block_at(right)==game.DOOR,"independent LAN open"): return
			await create_timer(.12).timeout
			lan.request_toggle(right)
			if not check(await wait_for(func(): return game.block_at(right)==game.DOOR_OPEN),"guest second open"): return
			if not check(await wait_for(func(): return game.stock(game.DOOR)==0),"exact stock"): return
		if not check(await wait_for(func(): return game.block_at(right)==game.DOOR_OPEN),"committed both open"): return
	if not check(check_pair(game,left,0) and await collision_check(game,left,0,false),"both peer meshes and colliders"): return
	if host:
		if not check(lan.save_now(),"persist open pair"): return
		await create_timer(2.5).timeout
	else: await create_timer(.7).timeout
	print("DOUBLE DOOR LAN OK: "+("host" if host else "guest")+" "+("restart" if restart else "placement")+" same-room mirrored leaves and colliders")
	quit(0)
