extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const DISC=preload("res://lan_discovery.gd")
var errors:=0
var prefix:String
var seq:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:
		errors+=1
		printerr("ADMIN TP FAIL: "+msg)
	return ok
func until(test:Callable,seconds:float=12.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if test.call():return true
		await create_timer(.05).timeout
	return test.call()
func peer(hosting:bool,name:String,identity:String)->Node:
	seq+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="AdminTPWorld"+str(seq)
	root.add_child(g);g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_"+identity+".json",name):return null
	s.set_physics_process(false)
	return s
func teardown(ps:Array)->void:
	for p:Node in ps:
		p.set_process(false)
		if is_instance_valid(p.discovery):p.discovery.stop_advertising()
		p.multiplayer.multiplayer_peer.close();p.game.queue_free()
	await process_frame
	await process_frame
func point(cell:Vector3i)->Vector3:return Vector3(cell)+Vector3(.5,.05,.5)
func setup_land(g:Node,cell:Vector3i)->void:
	g.changes[cell]=0
	g.changes[cell+Vector3i.UP]=0
	g.changes[cell+Vector3i.DOWN]=3
func run()->void:
	root.size=Vector2i(1280,720)
	var solo:Node=load("res://lab.tscn").instantiate();root.add_child(solo);solo.set_physics_process(false)
	await process_frame
	check(is_instance_valid(solo.player_name_entry),"main menu Seu nome field exists")
	solo.player_name_entry.text="  Davi! 🎮  "
	solo._save_name_from_menu()
	check(solo.player_name_entry.text=="Davi" and solo.load_player_name()=="Davi" and solo.lan_nickname.text=="Davi","sanitized persisted local name and prefilled join field")
	check(solo.save_player_name("Kléber Tressi"),"UTF-8 saved")
	var localfile:="user://name-test-isolated.cfg"
	check(solo.save_player_name("Paulo",localfile) and solo.load_player_name(localfile)=="Paulo","independent preferences")
	solo.queue_free();await process_frame
	solo=load("res://lab.tscn").instantiate();root.add_child(solo);solo.set_physics_process(false);await process_frame
	check(solo.player_name_entry.text=="Kléber Tressi","reopened menu local profile")
	# Own command and spawn keep the existing behavior.
	var own:=Vector3i(2,23,2);setup_land(solo,own)
	check(solo.execute_command("/tp 2 23 2").is_empty() and solo.player.position.distance_to(point(own))<.01,"solo own tp")
	check(solo.execute_command("/spawn").is_empty(),"solo spawn")
	solo.queue_free();await process_frame
	prefix="user://admin_tp_"+STORE.token()
	var host:=peer(true,"Kléber Tressi","host_id")
	var a:=peer(false,"Davi","a")
	var b:=peer(false,"Paulo","b")
	if host==null or a==null or b==null or not await until(func():return a.ready_for_play and b.ready_for_play and host.participants.size()==3,25.0):
		check(false,"ENet host plus two real guests");quit(1);return
	var aid:int=a.multiplayer.get_unique_id();var bid:int=b.multiplayer.get_unique_id()
	check(host.participant_names[1]=="Kléber Tressi" and host.participant_names[aid]=="Davi" and host.participant_names[bid]=="Paulo","authoritative names")
	check(await until(func():return a.avatars.has(1) and a.avatars.has(bid) and host.avatars.has(aid) and str(a.avatars[1].get_meta("lan_label","")).contains("Kléber") and str(a.avatars[bid].get_meta("lan_label","")).contains("Paulo")),"actual above-avatar names")
	check(str(host.game.execute_command("/jogadores")).contains("Davi") and str(host.game.execute_command("/jogadores")).contains("id:"+str(aid)),"player list includes slots and IDs")
	check(host.discovery.advert_host_name=="Kléber Tressi","advertisement name")
	var receiver:=DISC.new();root.add_child(receiver)
	var packet:Dictionary={"app":DISC.MARKER,"protocol":DISC.PROTOCOL,"port":DISC.GAME_PORT,"address":"127.0.0.1","pvp":false,"players":3,"capacity":8,"terrain_generation":1,"host_name":"Kléber Tressi"}
	check(receiver.ingest(JSON.stringify(packet).to_utf8_buffer(),"127.0.0.1",Time.get_ticks_msec()) and receiver.list_hosts()[0]["host_name"]=="Kléber Tressi","discovery packet accepted and displayed by host list")
	receiver.queue_free()
	var first:=Vector3i(1,23,1);var second:=Vector3i(4,23,4);var third:=Vector3i(8,23,8);var blocked:=Vector3i(9,23,9)
	for g:Node in [host.game,a.game,b.game]:
		for cell:Vector3i in [first,second,third,blocked]:setup_land(g,cell)
		g.changes[blocked]=3
	host.game.player.position=point(first);host._capture_host()
	b.game.player.position=point(second)
	check(await until(func():return host.positions[bid].distance_to(point(second))<.02),"other guest canonical pose")
	check(host._stock_add(aid,10,3),"seed material only in target")
	host._send_stock(aid)
	check(await until(func():return a.game.stock(10)==3),"target inventory synchronized")
	var before_hp:int=a.game.health
	var before_pos:Vector3=host.positions[aid]
	var before_inventory:Dictionary=host.inventories[aid].duplicate(true)
	var before_id:String=host.participants[aid]
	var stale:Dictionary=a.game.lan_capture_profile();stale["admin_tp_ack"]=0
	check(not a.game.execute_command("/tp Paulo 8 23 8").is_empty() and host.positions[bid].distance_to(point(second))<.02,"guest cannot admin teleport another")
	check(not a.admin_teleport_player("Paulo",third).is_empty(),"direct guest admin refused")
	check(not host.game.execute_command("/tp Davi 9 23 9").is_empty() and host.positions[aid].distance_to(before_pos)<.1,"blocked head/body refused")
	check(not host.game.execute_command("/tp Davi 4 23 4").is_empty(),"occupied other player refused")
	check(not host.game.execute_command("/tp Davi 100000000000 23 8").is_empty(),"out-of-bounds without integer wrap")
	host.game.changes[third+Vector3i.DOWN]=0
	check(not host.game.execute_command("/tp Davi 8 23 8").is_empty(),"no supported floor refused")
	host.game.changes[third+Vector3i.DOWN]=7
	check(not host.game.execute_command("/tp Davi 8 23 8").is_empty(),"water floor refused")
	host.game.changes[third+Vector3i.DOWN]=3
	a.game.player.velocity=Vector3(3,-5,2);a.game.fall_tracking=true;a.game.edge_anchor=true
	check(host.game.execute_command("/tp Davi 8 23 8").is_empty(),"host /tp name coordinates")
	# A report from before delivery/ack must not restore the old pose.
	host._accept_profile(aid,stale)
	check(host.positions[aid].distance_to(point(third))<.01,"old pose before ACK ignored")
	check(await until(func():return a.local_admin_tp_serial==1 and a.game.player.position.distance_to(point(third))<.03),"reliable RPC actual guest moved")
	host._accept_profile(aid,stale)
	check(host.positions[aid].distance_to(point(third))<.03,"old pose after ACK still ignored")
	# Old reliable fall-death generated before the teleport cannot kill the guest.
	a._fall_death_request.rpc_id(1,0)
	await create_timer(.2).timeout
	check(a.game.player.velocity.length()<.01 and not a.game.fall_tracking and not a.game.edge_anchor and a.game.health==before_hp and host.inventories[aid]==before_inventory,"movement reset no damage/no stock changes")
	check(host.participants[aid]==before_id and host.profiles[before_id]["pose"][0]==point(third).x,"canonical identity and destination")
	# Duplicate names cannot select an arbitrary target. #slot is unambiguous.
	host.participant_names[bid]="Davi"
	check(host.game.execute_command("/tp Davi 1 23 1").contains("duplicado"),"duplicate name requires slot")
	host.participant_names[bid]="Paulo"
	var selector:="#"+str(host.participant_slots[aid])
	var next:=Vector3i(11,23,11)
	for g:Node in [host.game,a.game,b.game]:setup_land(g,next)
	check(host.game.execute_command("/tp "+selector+" 11 23 11").is_empty(),"explicit slot teleport")
	check(await until(func():return a.local_admin_tp_serial==2 and a.game.player.position.distance_to(point(next))<.03),"second epoch accepted")
	var saved:=STORE.read_valid(prefix+"_host.json",false)
	check(not saved.is_empty() and float(saved["profiles"][before_id]["pose"][0])==point(next).x,"destination saved immediately")
	await teardown([b,a,host])
	host=peer(true,"Kléber Tressi","host_id");a=peer(false,"Davi Novo","a");b=peer(false,"Paulo","b")
	if host==null or a==null or b==null or not await until(func():return a.ready_for_play and b.ready_for_play and host.participants.size()==3,25.0):
		check(false,"rejoin actual ENet");quit(1);return
	aid=a.multiplayer.get_unique_id()
	check(host.participants[aid]==before_id and host.participant_names[aid]=="Davi Novo" and a.game.stock(10)==3,"renamed device same profile and inventory")
	check(a.game.player.position.distance_to(point(next))<.03 and a.local_admin_tp_serial==0,"reconnect restored saved canonical position")
	check(await until(func():return host.avatars.has(aid) and str(host.avatars[aid].get_meta("lan_label","")).contains("Davi Novo")),"renamed avatar")
	await teardown([b,a,host])
	print("ADMIN TP NAME TEST errors=",errors)
	quit(1 if errors else 0)
