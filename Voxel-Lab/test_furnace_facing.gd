extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const DIRECTIONS=[Vector3.FORWARD,Vector3.LEFT,Vector3.BACK,Vector3.RIGHT]
var prefix:String
var count:=0
var errors:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if ok:return true
	errors+=1
	printerr("FURNACE FACING FAIL: "+msg)
	return false
func scene()->Node:
	count+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="FurnaceWorld"+str(count)
	root.add_child(game)
	game.set_physics_process(false)
	return game
func check_front(game:Node,cell:Vector3i,turn:int)->void:
	var facing:Vector3=DIRECTIONS[turn]
	check(int(game.structure_orientation.get(cell,0))==turn,"orientation "+str(cell)+" = "+str(turn))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	game.append_furnace_mesh(st,cell,turn)
	var arrays:Array=st.commit_to_arrays()
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var mouth:=0
	for i in range(normals.size()):
		if colors[i].is_equal_approx(Color("#4f4439")):
			mouth+=1
			check(normals[i].dot(facing)>.99,"mouth normal "+str(turn))
	check(mouth>0,"mouth geometry emitted")
	var fire:Node3D=game._create_furnace_fire(cell)
	var front:Node3D=fire.get_node("GlowingFront")
	var glow:Node3D=fire.get_node("WarmGlow")
	check((front.global_position-fire.global_position).normalized().dot(facing)>.8,"fire follows front")
	check((glow.global_position-fire.global_position).normalized().dot(facing)>.8,"light follows front")
	fire.queue_free()
func solo_drop_check(game:Node)->void:
	var hole:=Vector3i(2,15,8)
	game.changes[hole]=0
	game.changes[hole+Vector3i.DOWN]=3
	game.rebuild_around(hole)
	var pos:=Vector3(hole)+Vector3(.5,.2,.5)
	game.player.position=pos+Vector3(1.1,.8,0)
	game.change_stock(2,1)
	var before:int=game.stock(3)
	var id:int=game.next_apple_id
	game.drop_item(hole,3)
	game.apple_drops[id]=pos
	check(game.place_block(hole,2),"solo filled hole")
	game.update_apples(.01)
	print("DROP SOLO ",game.apple_drops.get(id)," node=",game.apple_nodes.has(id)," rest=",game.apple_rest_y(pos)," stock=",game.stock(3)," before=",before," chunk=",game.chunks.has(game.sector_at(hole)))
	check(game.apple_drops.has(id) and absf(game.apple_drops.get(id,Vector3.ZERO).y-(hole.y+1.2))<.01 and game.stock(3)==before,"solo item visible at top after raising")
	game.update_apples(.50)
	check(game.apple_drops.has(id) and game.stock(3)==before,"solo still visible before grace expires")
	game.update_apples(.40)
	check(not game.apple_drops.has(id) and game.stock(3)==before+1,"solo item then collected once")
func lan_drop_check(host:Node,guest:Node)->void:
	var hole:=Vector3i(2,15,8)
	var id:int=guest.multiplayer.get_unique_id()
	host._apply_block(hole,0,0,0,0)
	host._commit_block.rpc_id(id,hole,0,0,0,0)
	host._apply_block(hole+Vector3i.DOWN,3,0,0,0)
	host._commit_block.rpc_id(id,hole+Vector3i.DOWN,3,0,0,0)
	host.game.player.position=Vector3(-8,15,-8)
	var pos:=Vector3(hole)+Vector3(.5,.2,.5)
	guest.game.player.position=pos+Vector3(1.1,.8,0)
	await create_timer(.3).timeout
	check(host._stock_add(id,2,1),"LAN fill stock")
	host._send_stock(id)
	var before:int=host.inventories[id].get(3,0)
	var drop_id:int=host.next_ground_drop_id
	# Pause automated ticks, retain live RPC processing for authoritative placement.
	host.set_process(false)
	host._spawn_ground_materials(hole,[3])
	host.ground_drops[drop_id]["pos"]=pos
	host.ground_drops[drop_id]["delay"]=0.0
	guest.request_block(true,hole,2)
	check(await wait_for(func():return host.game.block_at(hole)==2 and guest.game.block_at(hole)==2),"LAN hole fill replicated")
	host._advance_ground_drops(.01)
	check(host.ground_drops.has(drop_id) and absf(host.ground_drops.get(drop_id,{}).get("pos",Vector3.ZERO).y-(hole.y+1.2))<.01 and int(host.inventories[id].get(3,0))==before,"LAN lifted drop stays on surface")
	host._advance_ground_drops(.50)
	check(host.ground_drops.has(drop_id) and int(host.inventories[id].get(3,0))==before,"LAN no premature pickup")
	host._advance_ground_drops(.40)
	check(not host.ground_drops.has(drop_id) and int(host.inventories[id].get(3,0))==before+1,"LAN collected once by authority")
	host.set_process(true)
func peer(hosting:bool)->Node:
	var game:=scene()
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Furnace"):return null
	return session
func close_peer(session:Node)->void:
	session.set_process(false)
	if is_instance_valid(session.discovery):session.discovery.stop_advertising()
	session.multiplayer.multiplayer_peer.close()
	session.game.queue_free()
	await process_frame
func wait_for(predicate:Callable,seconds:=10.0)->bool:
	for i in range(ceili(seconds*10)):
		if predicate.call():return true
		await create_timer(.1).timeout
	return predicate.call()
func ready(session:Node)->bool:
	return await wait_for(func():return session.ready_for_play)
func run()->void:
	prefix="user://furnace_facing_"+STORE.token()
	var solo:=scene()
	await physics_frame
	var cells:Array[Vector3i]=[]
	solo.change_stock(31,4)
	for turn in range(4):
		var cell:=Vector3i(2+turn*5,15,2)
		cells.append(cell)
		solo.player.position=Vector3(cell)+Vector3(.5,0,.5)+DIRECTIONS[turn]*2.0
		check(solo.place_block(cell,31),"solo placed "+str(turn))
		check_front(solo,cell,turn)
	check(solo.save_lab(),"solo save")
	solo.load_lab(true)
	for turn in range(4):check_front(solo,cells[turn],turn)
	solo_drop_check(solo)
	solo.queue_free()
	await process_frame
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await ready(guest),"real ENet peers ready"):
		quit(1)
		return
	var id:int=guest.multiplayer.get_unique_id()
	check(host._stock_add(id,31,4),"stock for guest")
	host._send_stock(id)
	await create_timer(.3).timeout
	host.game.player.position=Vector3(-8,15,-8)
	for turn in range(4):
		var cell:=cells[turn]
		guest.game.player.position=Vector3(cell)+Vector3(.5,0,.5)+DIRECTIONS[turn]*2.0
		await create_timer(.4).timeout
		guest.request_block(true,cell,31)
		check(await wait_for(func():return host.game.block_at(cell)==31 and guest.game.block_at(cell)==31),"LAN placement replicated "+str(turn))
		check_front(host.game,cell,turn)
		check_front(guest.game,cell,turn)
	check(int(host.inventories[id].get(31,0))==0,"authoritative stock charged exactly four")
	check(host.save_now(),"LAN save")
	var saved:Dictionary=STORE.load_recovery(prefix+"_host.json").get("data",{})
	check(saved.get("orientations",[]).size()==4,"four furnace orientation rows stored")
	var legacy:=saved.duplicate(true)
	legacy["orientations"]=[]
	check(STORE.valid_world(legacy),"legacy furnaces without turn accepted")
	await close_peer(guest)
	await close_peer(host)
	await create_timer(.2).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await ready(guest),"reconnect and snapshot"):
		quit(1)
		return
	for turn in range(4):
		check_front(host.game,cells[turn],turn)
		check_front(guest.game,cells[turn],turn)
	guest.game.player.position=Vector3(cells[0])+Vector3(.5,0,-1.5)
	await create_timer(.4).timeout
	guest.request_block(false,cells[0],31)
	check(await wait_for(func():return host.game.block_at(cells[0])==0 and guest.game.block_at(cells[0])==0),"break synced")
	check(not host.orientations.has(cells[0]) and not guest.orientations.has(cells[0]),"orientation removed on break")
	await lan_drop_check(host,guest)
	await close_peer(guest)
	await close_peer(host)
	if errors==0:print("FURNACE FACING OK: 4 directions, face/fire/light solo & ENet peers, save/reconnect, legacy, removal, lifted drop grace solo/LAN")
	quit(0 if errors==0 else 1)
