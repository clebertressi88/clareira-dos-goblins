extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const CELL:=Vector3i(4,20,4)
const TRAPPED:=Vector3(4.5,18.98,4.5)
const LEGS:=Vector3(4.5,20.05,4.5)
const EDGE:=Vector3(4.02,18.98,4.5)
const CLEAR:=Vector3(6.5,18.98,4.5)
const BED:=Vector3i(9,20,9)
var prefix: String
var worlds:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if ok: return true
	printerr("SUFFOCATION FAIL: "+why)
	quit(1)
	return false
func until(test:Callable,seconds:float) -> bool:
	for i in range(ceili(seconds*20.0)):
		if test.call(): return true
		await create_timer(.05).timeout
	return test.call()
func scene() -> Node:
	var g:Node=load("res://lab.tscn").instantiate()
	worlds+=1
	g.name="SuffocationWorld"+str(worlds)
	root.add_child(g)
	g.set_physics_process(false)
	return g
func peer(hosting: bool) -> Node:
	var g:=scene()
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var l:=LAN.new()
	l.name="LAN"
	g.add_child(l)
	g.lan=l
	if not l.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","HeadTest"): return null
	l.set_physics_process(false)
	return l
func bed_rows() -> Array:
	var rows:Array=[]
	for x in range(-1,2):
		for z in range(-1,3): rows.append([BED+Vector3i(x,-1,z),3,-1])
	rows.append([BED,37,0]); rows.append([BED+Vector3i.BACK,38,0])
	return rows
func move(g:Node,pos:Vector3) -> void:
	g.player.position=pos
	g.lan_crouching=false
	await create_timer(.15).timeout
func close_peer(l:Node) -> void:
	l.set_process(false)
	if is_instance_valid(l.discovery): l.discovery.stop_advertising()
	l.multiplayer.multiplayer_peer.close()
	l.game.queue_free()
	await process_frame
func run() -> void:
	var solo:=scene()
	await physics_frame
	var head:Vector3=solo.survival_head_center(TRAPPED,false)
	if not check(not solo.head_embedded_in_solid(head),"empty world safe"): return
	for kind in [solo.STONE,solo.WOOD,solo.GRASS,solo.GLASS,solo.HAY_BLOCK,solo.FURNACE]:
		solo.changes[CELL]=kind
		if not check(solo.head_embedded_in_solid(head),"dense solid "+str(kind)): return
	for kind in [solo.TORCH,solo.LEAVES,solo.WATER,solo.CHEST,solo.DOOR_OPEN,solo.WOOD_FENCE]:
		solo.changes[CELL]=kind
		if not check(not solo.head_embedded_in_solid(head),"non-enclosing block "+str(kind)): return
	for kind in [solo.WOOD_SLAB,solo.WOOD_STAIRS,solo.WOOD_ROOF]:
		solo.changes[CELL]=kind
		solo.structure_orientation[CELL]=0
		if not check(solo.head_embedded_in_solid(Vector3(CELL)+Vector3(.5,.23,.75)) and not solo.head_embedded_in_solid(Vector3(CELL)+Vector3(.5,.9,.23)),"partial volume "+str(kind)): return
	solo.changes[CELL]=solo.STONE
	if not check(not solo.head_embedded_in_solid(solo.survival_head_center(LEGS,false)) and not solo.head_embedded_in_solid(solo.survival_head_center(EDGE,false)),"legs/near wall safe"): return
	solo.changes[CELL+Vector3i.RIGHT]=solo.STONE
	if not check(solo.head_embedded_in_solid(Vector3(CELL)+Vector3(1,.5,.5)),"solid seam not a false gap"): return
	solo.advance_suffocation(.5,true)
	if not check(solo.health==100,"half-second grace"): return
	solo.advance_suffocation(.3,false)
	solo.advance_suffocation(.5,true)
	if not check(solo.health==100,"escape resets timer"): return
	solo.advance_suffocation(.5,true)
	if not check(solo.health==90,"continuous second damages 10"): return
	solo.advance_suffocation(999,true)
	if not check(solo.health==90,"lag cannot damage in burst"): return
	solo.advance_suffocation(.5,true)
	if not check(solo.health==80,"next second damages 10"): return
	for row in bed_rows():
		solo.changes[row[0]]=row[1]
		if int(row[2])>=0: solo.structure_orientation[row[0]]=row[2]
	var spot:Vector3=solo.bed_safe_position(BED)
	if not check(spot.is_finite() and solo.set_bed_spawn(BED),"solo bed checkpoint"): return
	solo.player.position=TRAPPED
	solo.health=10
	solo.advance_suffocation(.5,true)
	solo.advance_suffocation(.5,true)
	if not check(solo.health==100 and solo.player.position.distance_to(spot)<.15 and solo.suffocation_timer==0 and solo.changes[CELL]==solo.STONE,"lethal head damage respawns at bed without block loss"): return
	solo.queue_free()
	await process_frame
	print("SUFFOCATION SOLO OK: real volumes, head only, grace, bed, no block loss")
	prefix="user://suffocation_ci_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await until(func(): return guest.ready_for_play,12.0),"actual ENet peers"): return
	var id:int=guest.multiplayer.get_unique_id()
	var identity:String=host.participants[id]
	var rows:=bed_rows()
	rows.append([CELL,3,-1])
	host._commit_structure_rows(rows,1,0,0)
	if not check(await until(func(): return guest.game.block_at(CELL)==3 and guest.game.bed_base_for(BED)==BED,4.0),"synced construction and bed"): return
	await move(host.game,LEGS)
	await create_timer(1.25).timeout
	if not check(host.game.health==100,"host legs-only safe"): return
	await move(host.game,TRAPPED)
	if not check(await until(func(): return host.game.health==90,2.0),"host head damage once"): return
	await move(host.game,CLEAR)
	await create_timer(1.1).timeout
	if not check(host.game.health==90,"host escape stops damage"): return
	await move(guest.game,LEGS)
	await create_timer(1.3).timeout
	if not check(guest.game.health==100 and int(host.profiles[identity]["health"])==100,"guest legs-only safe"): return
	await move(guest.game,EDGE)
	await create_timer(1.2).timeout
	if not check(guest.game.health==100,"guest near wall safe"): return
	await move(guest.game,TRAPPED)
	await create_timer(.35).timeout
	if not check(guest.game.health==100,"real ENet grace"): return
	await move(guest.game,CLEAR)
	await create_timer(.7).timeout
	if not check(guest.game.health==100,"guest escaped grace"): return
	await move(guest.game,TRAPPED)
	guest.set_process(false)
	await create_timer(1.4).timeout
	if not check(guest.game.health==100 and not host.suffocation_elapsed.has(id),"stale pose can't suffocate"): return
	guest.game.player.position=CLEAR
	guest.set_process(true)
	await create_timer(.3).timeout
	await move(guest.game,TRAPPED)
	var report:Dictionary=guest.game.lan_capture_profile()
	report["eye_offset"]=Vector3(-.32,1.32,0)
	host._accept_profile(id,report)
	if not check(await until(func(): return guest.game.health==90,2.0) and int(host.profiles[identity]["health"])==90,"authoritative guest damage despite camera offset"): return
	await move(guest.game,CLEAR)
	await create_timer(1.1).timeout
	if not check(guest.game.health==90 and int(host.profiles[identity]["health"])==90,"exactly one damage after escape"): return
	await move(guest.game,Vector3(BED)+Vector3(.5,0,-1.5))
	host.game.day_clock=10.0
	guest.request_bed(BED)
	if not check(await until(func(): return guest.game.bed_respawn==BED,4.0),"guest checkpoint accepted"): return
	host.profiles[identity]["health"]=10
	guest.game.health=10
	await move(guest.game,TRAPPED)
	if not check(await until(func(): return guest.game.health==100 and guest.game.player.position.distance_to(Vector3(BED))<4.0,3.0),"guest lethal suffocation bed respawn"): return
	await create_timer(1.1).timeout
	if not check(guest.game.health==100 and int(host.profiles[identity]["health"])==100 and not host.suffocation_elapsed.has(id) and host.game.block_at(CELL)==3 and guest.game.block_at(CELL)==3,"respawn once, timer cleared, construction untouched"): return
	await close_peer(guest)
	await close_peer(host)
	print("SUFFOCATION LAN OK: real ENet head-only, grace, stale pose, authority, escape, guest bed death")
	quit(0)
