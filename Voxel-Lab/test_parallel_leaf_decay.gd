extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const ORIGINS:=[Vector2i(-6,5),Vector2i(8,6),Vector2i(-20,8),Vector2i(8,-15)]
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr("DECAY FAIL: "+msg)
	else:print("DECAY OK: "+msg)
func count_dead(g:Node,origin:Vector2i)->int:
	var n:=0
	for p:Vector3i in g.tree_records[origin]["leaves"]:
		if g.block_at(p)==0:n+=1
	return n
func original_leaves(g:Node,origin:Vector2i)->Array:
	return g.tree_records[origin]["leaves"].duplicate()
func cut_solo(g:Node,origin:Vector2i)->void:
	var trunks:Array=g.tree_records[origin]["trunks"].duplicate()
	trunks.reverse()
	for p:Vector3i in trunks:g.player_dig_block(p)
func peer(hosting:bool)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="DecayHost" if hosting else "DecayGuest"
	root.add_child(g);g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var session:=LAN.new()
	session.name="LAN";g.add_child(session);g.lan=session
	if not session.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","DecayTest"):return null
	return session
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func cut_guest(h:Node,j:Node,origin:Vector2i)->bool:
	var id:int=j.multiplayer.get_unique_id()
	var trunks:Array=h.game.tree_records[origin]["trunks"].duplicate()
	var last:Vector3i=trunks.pop_front()
	for p:Vector3i in trunks:
		h._apply_block(p,0,0,5,0)
		h._commit_block.rpc_id(id,p,0,0,5,0)
	j.game.player.position=Vector3(last)+Vector3(1.5,.05,.5)
	await create_timer(.4).timeout
	j.request_mining_begin(last,0)
	await create_timer(LAN.mining_duration(5,0)+.25).timeout
	j.request_mining_finish(last,0)
	await create_timer(.3).timeout
	return h.game.block_at(last)==0 and j.game.block_at(last)==0
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame;await physics_frame
	for origin:Vector2i in ORIGINS:
		check(g.tree_records.has(origin),"natural tree fixture "+str(origin))
		if not g.tree_records.has(origin):quit(1);return
	cut_solo(g,ORIGINS[0])
	g.advance_decay(.65)
	check(count_dead(g,ORIGINS[0])==0,"first tree waits 1.3s")
	cut_solo(g,ORIGINS[1])
	g.advance_decay(.66)
	check(count_dead(g,ORIGINS[0])==1 and count_dead(g,ORIGINS[1])==0,"first tree advances before later second timer")
	cut_solo(g,ORIGINS[2]);cut_solo(g,ORIGINS[3])
	g.advance_decay(.65)
	check(count_dead(g,ORIGINS[1])==1 and count_dead(g,ORIGINS[0])==1 and count_dead(g,ORIGINS[2])==0,"second advances without waiting first canopy")
	g.advance_decay(.66)
	check(count_dead(g,ORIGINS[0])==2 and count_dead(g,ORIGINS[2])==1 and count_dead(g,ORIGINS[3])==1,"four trees independent and interleaved")
	# After a very long frame, never remove more than the global cap.
	var before:=0
	for o:Vector2i in ORIGINS:before+=count_dead(g,o)
	g.advance_decay(50.0)
	var after:=0
	for o:Vector2i in ORIGINS:after+=count_dead(g,o)
	check(after-before==3,"global 3-per-frame work budget")
	g.advance_decay(0.0)
	var after2:=0
	for o:Vector2i in ORIGINS:after2+=count_dead(g,o)
	check(after2-after==1,"fourth same-deadline tree serviced next frame")
	check(g.save_lab(),"save partial canopy edits")
	var saved:Dictionary={}
	for o:Vector2i in ORIGINS:saved[o]=count_dead(g,o)
	g.queue_free();await process_frame
	g=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	g.load_lab(true);g.lan_resume_tree_decay()
	for o:Vector2i in ORIGINS:check(count_dead(g,o)==saved[o],"reload preserves already removed leaves "+str(o))
	g.advance_decay(1.31);g.advance_decay(0.0)
	for o:Vector2i in ORIGINS:check(count_dead(g,o)==int(saved[o])+1,"reload resumes each independent queue "+str(o))
	# A dynamic tree's record is discarded by chunk unloading, not its edits.
	var k:=Vector2i(3,0)
	g.ensure_dynamic_tree(k)
	var value:Variant=g.dynamic_trees.get(k,[])
	var origin:Vector2i=value[0] if value is Array and not value.is_empty() else value
	var remaining:Array=original_leaves(g,origin)
	cut_solo(g,origin)
	g.unload_sector(k)
	check(not g.tree_records.has(origin),"dynamic tree unloaded")
	for i in range(4):g.advance_decay(1.31 if i==0 else 0.0)
	check(g.tree_records.has(origin) and int(g.block_at(remaining[0]))==0,"unloaded canopy reconstructed and decayed")
	g.queue_free();await process_frame
	prefix="user://parallel_leaf_"+STORE.token()
	var h:=peer(true);var j:=peer(false)
	if h==null or j==null:check(false,"LAN boot");quit(1);return
	check(await wait_ready(j),"real ENet guest ready")
	h.set_process(false);h.set_physics_process(false)
	h.game.decay_clock=0.0
	check(await cut_guest(h,j,ORIGINS[0]),"guest cuts first last trunk via timed mining")
	h._advance_leaf_decay(.65)
	check(await cut_guest(h,j,ORIGINS[1]),"guest cuts second before first canopy finishes")
	h._advance_leaf_decay(.66)
	await create_timer(.2).timeout
	check(count_dead(h.game,ORIGINS[0])==1 and count_dead(j.game,ORIGINS[0])==1 and count_dead(h.game,ORIGINS[1])==0,"first synchronized cadence")
	h._advance_leaf_decay(.65)
	await create_timer(.2).timeout
	check(count_dead(h.game,ORIGINS[1])==1 and count_dead(j.game,ORIGINS[1])==1 and count_dead(h.game,ORIGINS[0])==1,"second synchronized independent cadence")
	h._advance_leaf_decay(1.31)
	await create_timer(.2).timeout
	check(count_dead(h.game,ORIGINS[0])==2 and count_dead(j.game,ORIGINS[0])==2 and count_dead(h.game,ORIGINS[1])==2 and count_dead(j.game,ORIGINS[1])==2,"both host and guest consistent")
	check(h.save_now(),"host saves same edits")
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.set_process(false);j.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	j.game.queue_free();h.game.queue_free();await process_frame
	print("DECAY TEST ERRORS ",errors)
	quit(1 if errors else 0)
