extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const DISC=preload("res://lan_discovery.gd")
var errors:=0
var prefix:String
var seq:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:errors+=1;printerr("RULES FAIL: "+msg)
	else:print("RULES OK: "+msg)
func peer(hosting:bool,name:String,identity:String)->Node:
	seq+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="RulesWorld"+str(seq)
	root.add_child(g);g.set_physics_process(false);g.lan_mode=true
	# The same pause-menu button and panel constructors normally built in
	# make_menu for the LAN boot argument, for the multi-peer test fixture.
	var root_panel:Control=g.pause_panel.get_parent()
	var grid:Container=g.pause_panel.get_child(0).get_child(2)
	g.lan_rules_button=g.menu_button(grid,"Regras da partida","gear",g.show_lan_rules)
	g.make_lan_rules_menu(root_panel)
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_"+identity+".json",name):return null
	s.set_physics_process(false)
	return s
func wait_for(action:Callable,seconds:=8.0)->bool:
	for i in range(ceili(seconds*10)):
		if action.call():return true
		await create_timer(.1).timeout
	return action.call()
func field(g:Node)->void:
	for x in range(-2,7):
		for z in range(-2,5):
			g.changes[Vector3i(x,19,z)]=3
			g.changes[Vector3i(x,20,z)]=0
			g.changes[Vector3i(x,21,z)]=0
	g.rebuild_around(Vector3i(2,20,2),5)
func add_block(h:Node,p:Vector3i,kind:int)->void:
	h._apply_block(p,kind,0,0,0)
	for peer_id:int in h.participants:
		if peer_id!=1:h._commit_block.rpc_id(peer_id,p,kind,0,0,0)
func button_for(g:Node,name:String)->Button:
	for n:Node in g.lan_rules_players.get_children():
		if n is Button and n.text.contains(name):return n
	return null
func run()->void:
	prefix="user://lan_rules_"+STORE.token()
	var h:=peer(true,"Host","host_device")
	var j:=peer(false,"Davi","davi")
	var k:=peer(false,"Caio","caio")
	if h==null or j==null or k==null:check(false,"peer boot");quit(1);return
	check(await wait_for(func():return j.ready_for_play and k.ready_for_play),"real ENet host plus two guests")
	var jid:int=j.multiplayer.get_unique_id();var kid:int=k.multiplayer.get_unique_id()
	var hg:Node=h.game;var jg:Node=j.game;var kg:Node=k.game
	for g:Node in [hg,jg,kg]:field(g)
	hg.player.position=Vector3(.5,20.02,.5)
	jg.player.position=Vector3(1.5,20.02,.5)
	kg.player.position=Vector3(3.5,20.02,.5)
	await create_timer(.5).timeout
	hg.set_menu(true);jg.set_menu(true)
	check(hg.lan_rules_button.visible and not jg.lan_rules_button.visible,"Esc admin button is host only")
	hg.lan_rules_button.pressed.emit()
	check(hg.lan_rules_panel.visible and button_for(hg,"Davi")!=null and button_for(hg,"Caio")!=null,"actual menu shows named guest controls")
	jg.show_lan_rules()
	check(not jg.lan_rules_panel.visible and not j.set_pvp_enabled(true) and not j.set_mining_allowed(kid,false),"guest cannot change either rule")
	jg.set_menu(false)
	hg.lan_rules_pvp_button.pressed.emit()
	check(await wait_for(func():return h.pvp and j.pvp and k.pvp),"host UI enables PvP live and synchronizes two guests")
	check(h.discovery.advert_pvp,"discovery advert reflects ON")
	var listener:=DISC.new()
	root.add_child(listener)
	check(listener.start_listening(),"local UDP discovery listener")
	check(await wait_for(func():return not listener.list_hosts().is_empty() and listener.list_hosts()[0]["pvp"]==true),"actual discovery advertisement ON")
	j.request_attack(1)
	check(await wait_for(func():return hg.health==80),"actual guest attack when enabled")
	var old_epoch:int=j.pvp_epoch
	hg.lan_rules_pvp_button.pressed.emit()
	check(await wait_for(func():return not h.pvp and not j.pvp and not k.pvp),"host UI disables PvP with session still live")
	check(not h.discovery.advert_pvp and h.participants.size()==3,"discovery OFF, no disconnect")
	check(await wait_for(func():return not listener.list_hosts().is_empty() and listener.list_hosts()[0]["pvp"]==false),"actual discovery advertisement OFF")
	await create_timer(.5).timeout
	j._attack_request.rpc_id(1,1,j.pvp_epoch)
	await create_timer(.3).timeout
	check(hg.health==80,"direct malicious PvP packet denied while off")
	hg.lan_rules_pvp_button.pressed.emit()
	check(await wait_for(func():return h.pvp and j.pvp and k.pvp),"PvP re-enable immediately")
	j._attack_request.rpc_id(1,1,old_epoch)
	await create_timer(.3).timeout
	check(hg.health==80,"stale attack epoch denied after re-enable")
	hg.lan_rules_pvp_button.pressed.emit()
	await wait_for(func():return not j.pvp)
	var d:=Vector3i(1,20,2)
	var e:=Vector3i(4,20,2)
	add_block(h,d,2);add_block(h,e,2)
	await create_timer(.3).timeout
	var serial:int=j.request_mining_begin(d,0)
	check(await wait_for(func():return h.mine_tickets.has(jid)),"Davi started mining before host restriction")
	button_for(hg,"Davi").pressed.emit()
	check(await wait_for(func():return not j.local_mining_allowed and k.local_mining_allowed),"individual named Davi restricted, Caio allowed")
	check(not h.mine_tickets.has(jid) and not h.can_break_blocks(jid) and h.can_break_blocks(kid) and h.can_break_blocks(1),"host cancelled current mining ticket")
	await create_timer(.7).timeout
	j._mine_finish_request.rpc_id(1,d,0,serial)
	j._mine_begin_request.rpc_id(1,d,0,serial+1)
	j._block_request.rpc_id(1,false,d,0,4,j.game.player.position)
	await create_timer(.3).timeout
	check(hg.block_at(d)==2 and not h.mine_tickets.has(jid),"finish, fresh begin, and direct break packets blocked")
	check(not jg.start_mining(d),"blocked guest local mining UI denied")
	k.request_mining_begin(e,0)
	await create_timer(.8).timeout
	k.request_mining_finish(e,0)
	check(await wait_for(func():return hg.block_at(e)==0),"other guest still breaks blocks")
	# Placement is intentionally separate.
	h._stock_add(jid,2,1);h._send_stock(jid)
	await create_timer(.35).timeout
	jg.assign_slot(1,2);jg.selected=1
	await create_timer(.35).timeout
	var place:=Vector3i(2,20,2)
	j.request_block(true,place,2)
	check(await wait_for(func():return hg.block_at(place)==2),"blocked Davi may still place block")
	# PvP off as well; mob interaction remains independent of both rules.
	var rabbit:Node=hg.mob_manager.create_creature("rabbit",Vector3(1.5,20.02,1.5))
	if rabbit==null:check(false,"rabbit fixture")
	else:
		var rid:int=rabbit.get_meta("creature_id")
		j.request_mob_attack(rid)
		check(await wait_for(func():return int(hg.lan_mob_info(rid).get("hp",30))<30),"blocked Davi still attacks mob with PvP off")
	var saved_identity:String=h.participants[jid]
	check(h.save_now(),"rules saved atomically")
	var data:Dictionary=STORE.load_recovery(h.world_path).get("data",{})
	check(data.get("pvp",true)==false and saved_identity in data.get("restricted_miners",[]),"world saves OFF and stable restricted identity")
	j.multiplayer.multiplayer_peer.close()
	check(await wait_for(func():return not h.participants.has(jid)),"Davi disconnected")
	j.set_process(false);jg.queue_free();await process_frame
	j=peer(false,"Davi Novo","davi")
	if j==null:check(false,"rejoin boot");quit(1);return
	check(await wait_for(func():return j.ready_for_play and not j.local_mining_allowed),"same device rejoins with block permission intact")
	jid=j.multiplayer.get_unique_id();jg=j.game
	check(h.participants[jid]==saved_identity and h.participants.size()==3,"stable identity even changed display name")
	check(await wait_for(func():return button_for(hg,"Davi Novo")!=null),"host panel updates renamed rejoined guest")
	button_for(hg,"Davi Novo").pressed.emit()
	check(await wait_for(func():return j.local_mining_allowed and h.can_break_blocks(jid)),"individual named guest restored in real time")
	jg.player.position=Vector3(1.5,20.02,.5)
	await create_timer(.35).timeout
	j.request_mining_begin(d,0)
	await create_timer(.8).timeout
	j.request_mining_finish(d,0)
	check(await wait_for(func():return hg.block_at(d)==0),"restored guest mining works")
	hg.set_menu(true)
	check(hg.pause_panel.visible and not hg.lan_rules_panel.visible,"back to pause without ending session")
	h.set_process(false);j.set_process(false);k.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.multiplayer.multiplayer_peer.close();k.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	hg.queue_free();jg.queue_free();kg.queue_free();listener.queue_free();await process_frame
	# An existing world's preference is preselected in the visible checkbox,
	# while a fresh world remains OFF. The host still explicitly chooses.
	data["pvp"]=true
	check(STORE.write_atomic(LAN.HOST_SAVE,data),"isolated menu preference fixture")
	var solo:Node=load("res://lab.tscn").instantiate()
	root.add_child(solo);solo.set_physics_process(false)
	await process_frame
	solo.refresh_lan_world_choices()
	for index in range(solo.lan_world_choice.item_count):
		var item:Dictionary=solo.lan_world_choice.get_item_metadata(index)
		if int(item["profile"])==1:solo.lan_world_choice.select(index)
	solo.refresh_lan_pvp_choice()
	check(solo.lan_pvp_option.button_pressed,"reopening existing world shows saved ON preference")
	solo.lan_world_choice.select(0);solo.refresh_lan_pvp_choice()
	check(not solo.lan_pvp_option.button_pressed,"new world defaults safely OFF")
	solo.queue_free();await process_frame
	print("RULES TEST ERRORS ",errors)
	quit(1 if errors else 0)
