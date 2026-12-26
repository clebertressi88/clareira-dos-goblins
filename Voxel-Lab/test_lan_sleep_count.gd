extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var prefix:String
var sequence:=0
var beds:Array[Vector3i]=[Vector3i(8,20,8),Vector3i(13,20,8),Vector3i(18,20,8)]
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:errors+=1;printerr("SLEEP COUNT FAIL: "+label)
	else:print("SLEEP COUNT OK: "+label)
	return ok
func until(test:Callable,seconds:=30.0)->bool:
	for i in range(ceili(seconds*10.0)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func peer(hosting:bool,key:String)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	sequence+=1;g.name="SleepCount"+str(sequence)
	root.add_child(g);g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_"+key+".json",key):return null
	return s
func ready(h:Node,peers:Array)->bool:
	return h.ready_for_play and h.participants.size()==peers.size() and peers.all(func(s):return s.ready_for_play)
func count_visible(peers:Array,count:int,total:int)->bool:
	return peers.all(func(s):return s.last_sleep_count==Vector2i(count,total) and s.game.sleep_count_state==Vector2i(count,total) and s.game.sleep_count_label.visible==(count>0) and s.game.sleep_count_label.text==("Dormindo: %d/%d" % [count,total] if count>0 else ""))
func beds_synced(g:Node)->bool:
	return beds.all(func(p):return g.bed_base_for(p)==p)
func fixture(h:Node)->void:
	for p:Vector3i in beds:
		var rows:Array=[]
		for x:int in range(-1,2):
			for z:int in range(-2,2):
				rows.append([p+Vector3i(x,-1,z),3,-1])
		rows.append([p,37,0]);rows.append([p+Vector3i.BACK,38,0])
		h._commit_structure_rows(rows,1,0,0)
func aim(s:Node,p:Vector3i)->void:
	s.game.player.position=Vector3(p)+Vector3(.5,0,-1.5)
	s.game.player.rotation.y=PI
	await physics_frame
	s.game.camera.look_at(Vector3(p)+Vector3(.5,.40,.5),Vector3.UP)
	await physics_frame
func sleep(s:Node,p:Vector3i)->void:
	await aim(s,p)
	await create_timer(.25).timeout
	s.game.lan_right_click(false)
func run()->void:
	prefix="user://sleep_count_"+STORE.token()
	var h:=peer(true,"host")
	var a:=peer(false,"a")
	var b:=peer(false,"b")
	if h==null or a==null or b==null:check(false,"start ENet");quit(1);return
	var peers:Array=[h,a,b]
	if not check(await until(func():return ready(h,peers) and count_visible(peers,0,3)),"three ENet peers; no status when none sleeping"):quit(1);return
	fixture(h)
	if not check(await until(func():return peers.all(func(s):return beds_synced(s.game))),"beds synced"):quit(1);return
	for i in range(3):
		await aim(peers[i],beds[i])
	h.game.day_clock=1300
	await create_timer(.25).timeout
	await sleep(h,beds[0])
	if not check(await until(func():return count_visible(peers,1,3)),"real host right-click; everyone sees 1/3"):quit(1);return
	check(peers.all(func(s):return not s.game.sleep_count_label.get_global_rect().intersects(s.game.hotbar.get_global_rect()) and s.game.sleep_count_label.z_index<s.game.sleep_overlay.z_index and s.game.sleep_count_label.mouse_filter==Control.MOUSE_FILTER_IGNORE),"indicator above hotbar and beneath black fade, noninteractive")
	await sleep(a,beds[1])
	if not check(await until(func():return count_visible(peers,2,3)),"guest right-click; everyone sees 2/3"):quit(1);return
	check(h.game.day_clock>=1200,"two cannot advance dawn")
	var key:=InputEventKey.new()
	key.keycode=KEY_W;key.pressed=true
	a.game._unhandled_input(key)
	if not check(await until(func():return count_visible(peers,1,3) and a.game.sleep_phase==0),"guest presses W to rise; everyone sees 1/3"):quit(1);return
	await sleep(a,beds[1])
	if not check(await until(func():return count_visible(peers,2,3)),"guest rests again; everyone sees 2/3"):quit(1);return
	var identity:String=a.device_identity
	a.multiplayer.multiplayer_peer.close()
	a.game.queue_free()
	peers=[h,b]
	if not check(await until(func():return ready(h,peers) and count_visible(peers,1,2)),"sleeping guest disconnects; others see 1/2"):quit(1);return
	a=peer(false,"a")
	if a==null:check(false,"guest rejoin startup");quit(1);return
	peers=[h,a,b]
	if not check(await until(func():return ready(h,peers) and count_visible(peers,1,3) and a.device_identity==identity and not a.game.lan_sleeping),"same guest rejoins awake; all see 1/3"):quit(1);return
	await sleep(a,beds[1])
	if not check(await until(func():return count_visible(peers,2,3)),"rejoined guest can sleep; everyone sees 2/3"):quit(1);return
	await sleep(b,beds[2])
	if not check(await until(func():return count_visible(peers,3,3)),"third right-click; everyone sees 3/3"):quit(1);return
	if not check(await until(func():return count_visible(peers,0,3) and h.game.day_clock<1200 and peers.all(func(s):return s.game.sleep_phase==0 and not s.game.lan_sleeping)),"unanimous fade and sunrise; labels clear"):quit(1);return
	check(h.sleep_votes.is_empty(),"authority votes cleared")
	print("SLEEP COUNT errors=",errors)
	quit(0 if errors==0 else 1)
