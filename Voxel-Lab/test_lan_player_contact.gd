extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var prefix:String
var nodes:Array[SubViewport]=[]
var sequence:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr("CONTACT FAIL: "+msg)
	else:print("CONTACT OK: "+msg)
func peer(hosting:bool)->Node:
	sequence+=1
	var view:=SubViewport.new()
	view.name="ContactView"+str(sequence)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	nodes.append(view)
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="ContactWorld"+str(sequence)
	view.add_child(g)
	g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	var identity:=prefix+"_guest_"+str(sequence)+".json"
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",identity,"Contact"+str(sequence)):return null
	s.set_physics_process(false)
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func corridor(g:Node)->void:
	for x in range(-3,10):
		for z in range(-2,3):
			g.changes[Vector3i(x,19,z)]=3
			for y in [20,21,22]:
				g.changes[Vector3i(x,y,z)]=3 if z in [-1,1] and y<=21 else 0
	g.rebuild_around(Vector3i(3,20,0),5)
func step(g:Node,base:Vector3,cautious:bool=false)->void:
	g.player.velocity=g.lan_player_contact_velocity(base,1.0/60.0,cautious)
	g.player.move_and_slide()
func dist(a:Node,b:Node)->float:
	var delta:Vector3=a.player.position-b.player.position
	return Vector2(delta.x,delta.z).length()
func run()->void:
	# Three uncapped headless viewports can starve ENet pose polling.
	# Keep realistic rendered-frame pacing without altering runtime or reducing assertions.
	Engine.max_fps=60
	var solo:Node=load("res://lab.tscn").instantiate()
	root.add_child(solo);solo.set_physics_process(false)
	await process_frame
	check(solo.player.collision_mask==1 and solo.lan_player_contact_velocity(Vector3.RIGHT,.1,false)==Vector3.RIGHT,"solo unchanged")
	solo.queue_free();await process_frame
	check(LAN.player_pair_push(Vector3.ZERO,Vector3(2,0,0),Vector3.RIGHT,Vector3.LEFT,1,2)==Vector3.ZERO,"no distant force")
	check(LAN.player_pair_push(Vector3.ZERO,Vector3(0,2,0),Vector3.ZERO,Vector3.ZERO,1,2)==Vector3.ZERO,"no force on separate height")
	var p:=LAN.player_pair_push(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,1,2)
	check(p.x>0.0 and p.length()<=LAN.PLAYER_CONTACT_MAX and LAN.player_pair_push(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,2,1)==-p,"coincident pair bounded deterministic opposite axes")
	var start_usec:=Time.get_ticks_usec()
	for k in range(1000):
		for i in range(8):
			for j in range(i+1,8):LAN.player_pair_push(Vector3(i*.59,20,0),Vector3(j*.59,20,0),Vector3.RIGHT,Vector3.LEFT,i,j)
	print("CONTACT 28-PAIR CPU per tick usec: ",float(Time.get_ticks_usec()-start_usec)/1000.0)
	prefix="user://player_contact_"+STORE.token()
	var h:=peer(true);var j:=peer(false);var k:=peer(false)
	if h==null or j==null or k==null:check(false,"peer creation");quit(1);return
	check(await wait_ready(j) and await wait_ready(k),"real ENet host and two guests")
	var jid:int=j.multiplayer.get_unique_id()
	var kid:int=k.multiplayer.get_unique_id()
	var a:Node=h.game;var b:Node=j.game;var c:Node=k.game
	for g:Node in [a,b,c]:corridor(g)
	a.player.position=Vector3(.5,20.02,.5)
	b.player.position=Vector3(1.02,20.02,.5)
	c.player.position=Vector3(2.6,20.02,.5)
	await create_timer(.6).timeout
	check(h.participants.size()==3 and h.avatars.size()==2 and j.avatars.size()==2 and k.avatars.size()==2,"three players and no self avatars")
	check(h.avatars[jid].collision_layer==18 and j.avatars[1].collision_layer==18 and a.player.collision_mask==17 and b.player.collision_mask==17,"separate physical capsule plus PvP ray layer")
	for attempt in range(30):
		if a.lan_contact_target.x<0.0 and b.lan_contact_target.x>0.0 and c.lan_contact_target==Vector3.ZERO:break
		await create_timer(.1).timeout
	print("contact targets A/B/C=",a.lan_contact_target," ",b.lan_contact_target," ",c.lan_contact_target," host serial=",h.drown_serials," guest=",j.local_drown_serial," sleeping=",b.lan_sleeping," forces=",h.contact_forces)
	check(a.lan_contact_target.x<0.0 and b.lan_contact_target.x>0.0 and c.lan_contact_target==Vector3.ZERO,"host-authoritative opposite bounded push reaches guest only on contact")
	var hp_a:int=a.health;var hp_b:int=b.health
	for i in range(30):
		await physics_frame
		step(a,Vector3.ZERO);step(b,Vector3.ZERO);step(c,Vector3.ZERO)
	check(dist(a,b)>=.57 and a.player.position.x<b.player.position.x and a.health==hp_a and b.health==hp_b,"physical separation no damage or swap")
	# Walk into the stationary guest in the one-block-wide corridor. The
	# local swept collision must block crossing even if velocity RPC is late.
	for i in range(24):
		await physics_frame
		a.player.velocity=Vector3(5.7,-.05,0)
		a.player.move_and_slide()
	check(a.player.position.x<=b.player.position.x-.52,"actual capsule blocks walking through guest")
	# Push the guest away as it walks toward the third player's capsule.
	b.player.position=Vector3(2.05,20.02,.5)
	c.player.position=Vector3(2.58,20.02,.5)
	await create_timer(.4).timeout
	for attempt in range(30):
		if b.lan_contact_target.x<0.0 and c.lan_contact_target.x>0.0:break
		await create_timer(.1).timeout
	check(b.lan_contact_target.x<0.0 and c.lan_contact_target.x>0.0,"guest-to-guest push symmetric")
	for i in range(25):
		await physics_frame
		step(a,Vector3.ZERO);step(b,Vector3.ZERO);step(c,Vector3.ZERO)
	check(dist(b,c)>=.57 and b.player.position.x<c.player.position.x,"guest-to-guest capsules separate")
	for i in range(12):
		await physics_frame
		step(b,Vector3(0,-.05,5.7))
	check(b.player.position.z<=.71,"narrow wall not breached")
	b.lan_set_player_contact(Vector3.RIGHT)
	check(b.lan_player_contact_velocity(Vector3.LEFT,.1,false,true)==Vector3.LEFT,"combat knockback has priority")
	# Stale avatars cease physically blocking, while the PvP ray layer stays.
	var ghost:StaticBody3D=j.avatars[kid]
	ghost.set_meta("contact_last_update",Time.get_ticks_msec()-1000)
	j._advance_avatars(0.0)
	check(ghost.collision_layer==2,"stale proxy cannot trap player")
	# Explicit edge check near isolated supported platform.
	var edge:=Vector3(8.95,20.02,.5)
	for g:Node in [a,b,c]:
		for x in [9,10]:
			g.changes[Vector3i(x,19,0)]=0
		g.rebuild_around(Vector3i(8,20,0))
	# Movement toward empty space beyond support is blocked for cautious player.
	var result:Vector3=h._contact_safe_push(edge,Vector3.RIGHT,true)
	check(result==Vector3.ZERO or a.has_edge_support(edge+result*.12),"crouch edge contact cannot invalidate support")
	k.multiplayer.multiplayer_peer.close();await create_timer(.4).timeout
	check(not h.participants.has(kid) and not h.avatars.has(kid),"disconnect removes peer collision")
	h.set_process(false);j.set_process(false);k.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	for view:SubViewport in nodes:view.queue_free()
	await process_frame
	print("CONTACT TEST ERRORS ",errors)
	quit(1 if errors else 0)
