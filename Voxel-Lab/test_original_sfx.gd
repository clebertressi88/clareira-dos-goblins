extends SceneTree
const SFX=preload("res://game_sfx.gd")
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var n:=0
var views:Array[SubViewport]=[]
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if ok:print("ORIGINAL SFX OK: "+label)
	else:errors+=1;printerr("ORIGINAL SFX FAIL: "+label)
	return ok
func scene()->Node:
	n+=1
	var view:=SubViewport.new();view.name="SfxView"+str(n);view.own_world_3d=true;view.size=Vector2i(1280,720)
	root.add_child(view);views.append(view)
	var g:Node=load("res://lab.tscn").instantiate()
	view.add_child(g);g.set_physics_process(false);g.set_process(false);g.set_menu(false)
	g.goblin_health=0;g.mob_manager.population_tick=-100.0
	for id:int in g.mob_manager.creatures.keys():g.mob_manager.remove_creature(id)
	g.game_sfx.set_level(.65,false)
	return g
func peer(host:bool)->Node:
	var g:=scene();g.lan_mode=true;set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest"+str(n)+".json","SFX"):return null
	return s
func wait_for(pred:Callable)->bool:
	for i in range(180):
		if pred.call():return true
		await create_timer(.1).timeout
	return false
func clear_sounds(g:Node)->void:
	for p:Node in g.game_sfx.local_players+g.game_sfx.world_players:p.stop()
	g.game_sfx.recent.clear();g.game_sfx.played_counts.clear()
func count(g:Node,event:String)->int:return int(g.game_sfx.played_counts.get(event,0))
func pcm_checks()->void:
	var now:=Time.get_ticks_usec();SFX.warmup()
	print("SFX startup milliseconds ",(Time.get_ticks_usec()-now)*.001)
	var bytes:=0;var hashes:Dictionary={}
	for name:String in SFX.EVENTS:
		var clip:AudioStreamWAV=SFX.streams[name]
		var data:=clip.data
		var energy:=0.0;var peak:=0.0
		for i in range(0,data.size(),2):
			var x:=float(data.decode_s16(i))/32767.0
			peak=maxf(peak,absf(x));energy+=x*x
		var rms:=sqrt(energy/(data.size()/2))
		bytes+=data.size();hashes[hash(data)]=true
		check(clip.mix_rate==16000 and not clip.stereo and clip.format==AudioStreamWAV.FORMAT_16_BITS and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and absf(clip.get_length()-float(SFX.EVENTS[name][0]))<.002 and peak>.06 and peak<=.821 and rms>.012 and abs(data.decode_s16(0))<5 and abs(data.decode_s16(data.size()-2))<700,"PCM "+name+" peak="+str(snappedf(peak,.001))+" rms="+str(snappedf(rms,.001)))
		# Decode a real exported WAV for quality/format review; test-only data.
		clip.save_to_wav("user://original_sfx_"+name+".wav")
	for name:String in SFX.ALTERNATE_EVENTS:
		var alternate:AudioStreamWAV=SFX.alternates[name]
		var data:=alternate.data
		bytes+=data.size();hashes[hash(data)]=true
		check(alternate.get_length()==SFX.streams[name].get_length() and alternate.format==AudioStreamWAV.FORMAT_16_BITS and hash(data)!=hash(SFX.streams[name].data),"independent PCM variant "+name)
	check(hashes.size()==SFX.EVENTS.size()+SFX.ALTERNATE_EVENTS.size() and bytes<250000,"all effects and variants distinct, PCM cache "+str(bytes)+" bytes")
func run()->void:
	Engine.max_fps=60
	prefix="user://original_sfx_"+STORE.token()
	pcm_checks()
	var g:=scene();await physics_frame
	check(g.game_sfx.local_players.size()==2 and g.game_sfx.world_players.size()==4,"six bounded reusable audio voices")
	print("SFX menu native minimum ",g.pause_panel.get_combined_minimum_size())
	check(g.sfx_volume_choice.item_count==6 and g.pause_panel.get_combined_minimum_size().y<=650 and g.pause_panel.get_combined_minimum_size().x<=700,"settings menu remains legible")
	check(g.game_sfx.set_level(.45,true,prefix+"_volume.cfg") and is_equal_approx(SFX.read_level(prefix+"_volume.cfg"),.45),"per-device volume persisted")
	g.game_sfx.set_level(0,false)
	check(not g.play_game_sfx("pain") and count(g,"pain")==0,"mute suppresses valid effects")
	g.game_sfx.set_level(.65,false)
	g.health=100;clear_sounds(g)
	g.apply_damage(5,"Dano de queda")
	g.apply_damage(0,"No damage")
	check(g.health==95 and count(g,"pain")==1,"actual local health loss only plays pain")
	g.apply_damage(2,"Dano de queda")
	check(count(g,"pain")==1,"rapid real hits rate-limited")
	clear_sounds(g);g.notify_food_chew();g.notify_food_chew()
	check(count(g,"chew")==1,"animation bite API deduplicates fast replay")
	g.player.position=Vector3(.5,20,3.5)
	var mapping:Dictionary={3:"stone",46:"sand",1:"grass",2:"dirt",5:"wood",6:"leaves",47:"glass"}
	var i:=0
	for kind:int in mapping:
		clear_sounds(g)
		var cell:=Vector3i(i-2,20,1);i+=1
		g.changes[cell]=kind
		check(g.player_dig_block(cell)==kind and g.block_at(cell)==0 and count(g,mapping[kind])==1,"confirmed solo block "+str(kind))
		g.player_dig_block(cell)
		check(count(g,mapping[kind])==1,"already empty block no duplicate sound")
	check(SFX.break_event(84)=="wood" and SFX.break_event(89)=="wood" and SFX.break_event(90)=="leaves","new wood species retain timber/leaf effects")
	clear_sounds(g)
	var listener:Vector3=g.camera.global_position
	check(not g.play_game_sfx("wood",listener+Vector3(30,0,0)),"out of range spatial effect discarded")
	for event:String in ["stone","dirt","sand","grass","wood","glass"]:
		g.play_game_sfx(event,listener+Vector3(1,0,0))
	var spatial_played:=0
	for event:String in g.game_sfx.played_counts:spatial_played+=count(g,event)
	check(spatial_played==4,"dense bursts cannot exceed four 3D voices")
	clear_sounds(g);g.play_game_sfx("wolf",listener+Vector3(2,0,0))
	var first:int=g.game_sfx.world_players[0].get_meta("variant")
	check(int(g.game_sfx.recent["wolf"])>Time.get_ticks_msec(),"mob cooldown includes independent randomized spacing")
	clear_sounds(g);g.play_game_sfx("wolf",listener+Vector3(2,0,0))
	check(int(g.game_sfx.world_players[0].get_meta("variant"))!=first,"successive calls use different actual audio buffers")
	clear_sounds(g)
	g.player.position=Vector3(22.5,18,24.5)
	var source:=Vector3i(22,18,22);var dest:=Vector3i(26,18,22)
	g.changes[source+Vector3i.DOWN]=3;g.changes[dest+Vector3i.DOWN]=3
	g.custom_water_sources[source]=true;g.recompute_water({},true)
	g.grant_tool(12,4);g.assign_slot(1,12)
	check(g.collect_water(source,12) and count(g,"water_scoop")==1,"actual solo scoop")
	check(not g.place_water(dest+Vector3i.DOWN,13) and count(g,"water_pour")==0,"denied solo water placement muted")
	check(g.place_water(dest,13) and count(g,"water_pour")==1,"actual solo pour")
	clear_sounds(g)
	g.player.position=Vector3(.5,20,3.5)
	var wolf:CharacterBody3D=g.mob_manager.create_creature("wolf",Vector3(.5,20,-.5))
	g.goblin_health=100;g.goblin.visible=true;g.goblin.position=Vector3(3.5,20,2.5)
	g.sfx_nearby_tick=0.0;g.sfx_ambient_tick=999.0
	g.advance_game_sfx(.5)
	check(count(g,"wolf")==1 and count(g,"goblin")==1,"nearest living wolf and goblin emit distinct spatial clips")
	g.advance_game_sfx(.6)
	check(count(g,"wolf")==1 and count(g,"goblin")==1,"nearby mob cooldown no spam")
	g.mob_manager.remove_creature(int(wolf.get_meta("creature_id")));g.goblin_health=0
	clear_sounds(g);g.sfx_nearby_tick=0.0
	g.advance_game_sfx(.5)
	check(count(g,"wolf")==0 and count(g,"goblin")==0,"dead or removed mobs silent")
	g.game_sfx.set_level(0,false)
	# Dispose solo scene before true ENet peers.
	for view:SubViewport in views.duplicate():view.queue_free()
	views.clear();await process_frame

	var host:=peer(true);var guest:=peer(false);var other:=peer(false)
	if host==null or guest==null or other==null:check(false,"LAN start");quit(1);return
	if not check(await wait_for(func():return guest.ready_for_play and other.ready_for_play and host.participants.size()==3),"three real ENet peers ready"):quit(1);return
	host.set_physics_process(false)
	var hg:Node=host.game;var gg:Node=guest.game;var og:Node=other.game
	for world:Node in [hg,gg,og]:clear_sounds(world)
	hg.player.position=Vector3(7.5,18,5.5);gg.player.position=Vector3(3.5,18,5.5);og.player.position=Vector3(1.5,18,5.5)
	var gid:int=guest.multiplayer.get_unique_id();var oid:int=other.multiplayer.get_unique_id()
	if not check(await wait_for(func():return host.positions.has(gid) and host.positions[gid].distance_to(gg.player.position)<.1),"guest actual pose"):quit(1);return
	host._apply_survival_damage(gid,5,"Ataque do lobo")
	check(await wait_for(func():return count(gg,"pain")==1 and gg.health==95),"authoritative guest damage plays one pain")
	check(count(hg,"pain")==0 and count(og,"pain")==0,"other clients do not hear local damage")
	var serial:int=host.drown_serials[gid]
	host._survival_event.rpc_id(gid,serial,95,5,false,host.positions[gid],"Ataque do lobo",100.0,100.0)
	await create_timer(.25).timeout
	check(count(gg,"pain")==1,"replayed damage serial silent")
	clear_sounds(gg)
	gg.health=4;gg.apply_damage(5,"Dano de queda")
	check(count(gg,"pain")==0,"fatal local fall waits for authoritative confirmation")
	check(await wait_for(func():return count(gg,"pain")==1 and gg.health==100),"fall-death ACK plays once")
	gg.player.position=Vector3(3.5,18,5.5)
	await wait_for(func():return host.positions[gid].distance_to(gg.player.position)<.1)
	for world:Node in [hg,gg,og]:clear_sounds(world)
	var mine:=Vector3i(3,18,3)
	host._apply_block(mine,2,1,0,0)
	for id:int in [gid,oid]:host._commit_block.rpc_id(id,mine,2,1,0,0)
	await wait_for(func():return gg.block_at(mine)==2 and og.block_at(mine)==2)
	var ticket:int=guest.request_mining_begin(mine,0)
	if not check(await wait_for(func():return guest.mining_feedback_for(ticket).get("status","")=="begun"),"guest mining ticket accepted"):quit(1);return
	guest.request_mining_finish(mine,0,ticket)
	await create_timer(.12).timeout
	check(count(gg,"dirt")==0 and count(hg,"dirt")==0,"early mining request makes no sound")
	await create_timer(.65).timeout
	guest.request_mining_finish(mine,0,ticket)
	check(await wait_for(func():return gg.block_at(mine)==0 and count(gg,"dirt")==1 and count(hg,"dirt")==1 and count(og,"dirt")==1),"committed mine one sound at all nearby peers")
	guest.request_mining_finish(mine,0,ticket);await create_timer(.25).timeout
	check(count(gg,"dirt")==1 and count(hg,"dirt")==1,"replayed mine silent")
	clear_sounds(gg)
	var src:=Vector3i(3,18,3);var dst:=Vector3i(6,18,3)
	for cell:Vector3i in [src,dst]:
		host._apply_block(cell+Vector3i.DOWN,3,1,0,0)
		for id:int in [gid,oid]:host._commit_block.rpc_id(id,cell+Vector3i.DOWN,3,1,0,0)
	hg.custom_water_sources[src]=true;hg.recompute_water({},true);host._broadcast_water()
	host._give_ground_tool(gid,12,4,1);host._send_tools(gid);host._send_stock(gid)
	await wait_for(func():return gg.stock(12)==1 and gg.custom_water_sources.has(src))
	gg.assign_slot(1,12);await wait_for(func():return host._selected_source(gid,12)==1)
	await create_timer(.2).timeout
	guest.request_bucket(src,12)
	check(await wait_for(func():return not guest.bucket_pending and gg.stock(13)==1 and count(gg,"water_scoop")==1),"LAN acknowledged scoop")
	await create_timer(.2).timeout
	guest.request_bucket(dst+Vector3i.DOWN,13)
	await wait_for(func():return not guest.bucket_pending)
	check(gg.stock(13)==1 and count(gg,"water_pour")==0,"LAN denied pour silent")
	await create_timer(.2).timeout
	guest.request_bucket(dst,13)
	check(await wait_for(func():return not guest.bucket_pending and gg.stock(12)==1 and count(gg,"water_pour")==1),"LAN acknowledged pour")
	guest.set_process(false);other.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();other.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	for view:SubViewport in views:view.queue_free()
	await process_frame
	await create_timer(.08).timeout
	print("ORIGINAL SFX ERRORS ",errors);quit(1 if errors else 0)
