extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const GOB:=Vector3(14.5,18.04,2.5)
const FIGHT:=Vector3(14.5,18.04,3.6)
const WALLSIDE:=Vector3(16.5,18.04,2.5)
const RABBIT:=Vector3(13.5,18.04,5.5)
const WOLF:=Vector3(18.5,18.04,5.5)
const OBSERVE:=Vector3(19.5,18.04,7.5)
const HOSTPOS:=Vector3(10.5,18.04,0.5)
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if ok: return true
	printerr("MOBS LAN FAIL: "+why)
	quit(1)
	return false
func wait_for(p:Callable,s:float=20.0) -> bool:
	for i in range(ceili(s*10.0)):
		if p.call(): return true
		await create_timer(.1).timeout
	return p.call()
func move(g:Node,pos:Vector3) -> void:
	g.player.position=pos
	g.ensure_near(pos)
	await create_timer(.4).timeout
# Reliable mob snapshots interpolate the visual and its collision body. Wait
# for the real physics ray to hit the synchronized goblin, not one frame.
func aim_at_goblin(g:Node)->bool:
	for i in range(50):
		if is_instance_valid(g.goblin) and g.goblin.visible and g.goblin.collision_layer==2:
			g.camera.look_at(g.goblin.position+Vector3.UP*.9)
			await physics_frame
			var hit:Dictionary=g.mining_ray()
			if not hit.is_empty() and hit.collider==g.goblin:return true
		await create_timer(.1).timeout
	return false

func animal(g:Node,species:String) -> int:
	for id:int in g.mob_manager.creatures:
		if g.mob_manager.creatures[id]["species"]==species: return id
	return -1
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host"
	var resume:bool="resume" in args
	var observer:bool="observer" in args
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var l:Node=g.lan
	if not check(g.lan_mode and is_instance_valid(l),"actual LAN scene"): return
	if host:
		# Freeze only authority AI for controlled attack assertions; still run
		# its actual step against the remote target before granting the weapon.
		l.set_physics_process(false)
		if not resume:
			for x in range(10,21):
				for z in range(0,9): g.changes[Vector3i(x,17,z)]=g.STONE
			g.changes[Vector3i(15,18,2)]=g.STONE
			g.changes[Vector3i(15,19,2)]=g.STONE
			g.player.position=HOSTPOS
			g.ensure_near(HOSTPOS)
			for key in [g.sector_at(Vector3i(14,18,2)),g.sector_at(Vector3i(18,18,2))]: g.build_sector(key)
			g.goblin.position=GOB
			g.goblin_waiting_spawn=false
			g.goblin.visible=true
			g.goblin.collision_layer=2
			g.goblin.collision_mask=1
			g.goblin_attack_timer=0.0
			if not check(g.mob_manager.create_creature("rabbit",RABBIT)!=null and g.mob_manager.create_creature("wolf",WOLF)!=null,"existing host animal models spawn"): return
			if not check(l._occupied(Vector3i(14,18,2)) and l._occupied(Vector3i(13,18,5)),"host placement guard protects mob bodies"): return
		else:
			if not check(g.mob_manager.creatures.is_empty() and g.goblin_health==100,"runtime creatures never persisted in old or new terrain saves"): return
			if not check(l.ground_drops.size()==1 and int(l.ground_drops.values()[0]["kind"])==14 and int(l.ground_drops.values()[0]["uses"])==17,"uncollected durable club restored from eighth save field"): return
		print("MOBS HOST READY")
		if not check(await wait_for(func(): return l.participants.size()==(2 if resume else 3),25.0),"real peers join"): return
		var fighter:=0
		for id:int in l.participants:
			if l.participant_names.get(id)=="Fighter": fighter=id
		if not check(fighter!=0,"fighter identity"): return
		if not resume:
			if not check(await wait_for(func(): return Vector3(l.positions[fighter]).distance_to(FIGHT)<.3),"guest near actual mob"): return
			# Actual host physics tick chooses the remote fighter, winds up and
			# commits damage to that profile, not the host health.
			l.set_physics_process(true)
			if not check(await wait_for(func(): return int(l.profiles[l.participants[fighter]]["health"])<=90,6.0),"host AI damages nearest real guest"): return
			l.set_physics_process(false)
			if not check(g.health==100 and g.lan_goblin_target_id==fighter,"host unharmed; goblin targeted guest"): return
			g.goblin.position=GOB
			g.goblin_waiting_spawn=false
			g.goblin.visible=true
			g.goblin_health=100
			# Choose deterministic host RNG whose next roll is below 10%.
			for i in range(1000):
				seed(i)
				if randf()<.1:
					seed(i)
					break
			var tool_profile: Dictionary=l.profiles[l.participants[fighter]]
			l.inventories[fighter][20]=1
			tool_profile["inventory"]=STORE.inventory_rows(l.inventories[fighter])
			tool_profile["tools"]=[[20,[8]]]
			l._send_stock(fighter)
			l._send_tools(fighter)
		if not check(await wait_for(func(): return l.participants.size()==1,70.0),"guests gracefully disconnected"): return
		if not resume:
			# Unloading a defeated actor must not shorten the original cooldown.
			g.goblin.position=Vector3(1000,18,1000)
			g.goblin_health=0
			g.goblin_death_cooldown=g.goblin_respawn_delay()
			g.goblin_respawn_timer=g.goblin_death_cooldown
			g.lan_advance_mobs(.02,{1:g.player.position})
			if not check(g.goblin_health==0 and g.goblin_respawn_timer>g.goblin_death_cooldown-.1,"unloaded defeat preserves respawn delay"): return
			if not check(l.spawn_mob_club(Vector3i(80,18,80),17),"fixture uncollected durable club before host shutdown"): return
		if not check(l.save_now(),"actual host save"): return
		var data:Dictionary=STORE.load_recovery(l.world_path)["data"]
		var found:=false
		for identity in data["profiles"]:
			var rec: Dictionary=data["profiles"][identity]
			if rec.get("display_name")!="Fighter": continue
			var stock:=STORE.inventory_from_rows(rec["inventory"])
			var tools:=STORE.tools_from_rows(rec.get("tools",[]))
			found=int(stock.get(67,0))==1 and int(stock.get(66,0))==1 and int(stock.get(14,0))==1 and int(stock.get(20,0))==1 and int(tools.get(20,[0])[0])==1 and int(tools.get(14,[0])[0])>=9 and int(tools.get(14,[0])[0])<=34
		if not check(found,"one club, rabbit hide, wolf hide and exact tool wear persisted after all attacks"): return
		if not check(data["drops"].size()==1 and int(data["drops"][0][4])==14 and data["drops"][0].size()==8 and int(data["drops"][0][7])==17,"separate uncollected club saved with exact durability"): return
		var malformed:=data.duplicate(true)
		malformed["drops"][0][7]=41
		if not check(not STORE.valid_world(malformed),"malformed durable loot cannot be restored"): return
		print("MOBS HOST OK: remote AI damage, durable loot and authoritative save")
		quit(0)
		return
	if not check(await wait_for(func(): return l.ready_for_play),"real guest ready"): return
	if resume:
		if not check(g.stock(67)==1 and g.stock(66)==1 and g.stock(14)==1 and g.stock(20)==1 and g.tool_remaining(20)==1 and g.club_durability.size()==1,"reconnect preserves both hides, club and axe wear"): return
	else:
		await move(g,OBSERVE if observer else FIGHT)
		if not check(await wait_for(func(): return is_instance_valid(g.goblin) and g.goblin.visible and animal(g,"rabbit")>0 and animal(g,"wolf")>0,10.0),"all three remote models/snapshot available"): return
		g.lan_sync_mob_rows([],[])
		if not check(not g.goblin.visible and g.goblin.collision_layer==0,"empty snapshot hides stale mob hitbox"): return
		if not check(await wait_for(func(): return g.goblin.visible and animal(g,"rabbit")>0 and animal(g,"wolf")>0,6.0),"next authoritative snapshot restores actor visuals"): return
		if observer:
			l.request_mob_attack(0) # far from goblin, cannot spoof damage
			if not check(await wait_for(func(): return g.goblin_health==0 and animal(g,"rabbit")==-1 and animal(g,"wolf")==-1,55.0),"observer sees same kills and despawns"): return
			if not check(g.stock(14)==0 and g.stock(66)==0 and g.stock(67)==0,"observer cannot duplicate loot"): return
		else:
			if not check(await wait_for(func(): return g.health<=90 and g.stock(20)==1 and g.tool_remaining(20)==8,12.0),"nearest guest receives host AI damage and tool fixture"): return
			g.assign_slot(1,20)
			await move(g,WALLSIDE)
			l.request_mob_attack(0)
			await create_timer(.4).timeout
			if not check(g.goblin_health==100 and g.tool_remaining(20)==8,"wall denies attack and wear"): return
			await move(g,FIGHT)
			if not check(await aim_at_goblin(g),"actual camera targets remote goblin hitbox"): return
			for i in range(4):
				l.request_mob_attack(0)
				var hp:=75-i*25
				if not check(await wait_for(func(): return g.goblin_health==hp and g.tool_remaining(20)==7-i,4.0),"host exact damage/wear per hit"): return
				await create_timer(.5).timeout
			if not check(await wait_for(func(): return g.stock(14)==1 and not g.club_durability.is_empty(),5.0),"one actual kill club ground loot collected"): return
			var club_uses:int=g.club_durability[0]
			var rabbit:=animal(g,"rabbit")
			if not check(rabbit>0,"rabbit observed before attack"): return
			var rabbit_pos:Vector3=g.mob_manager.creatures[rabbit]["body"].position
			await move(g,rabbit_pos+Vector3(0,0,1.0))
			g.assign_slot(1,14)
			await create_timer(.3).timeout
			l.request_mob_attack(rabbit)
			if not check(await wait_for(func(): return animal(g,"rabbit")==-1 and g.club_durability[0]==club_uses-1,4.0),"club one hit kills rabbit, one durability"): return
			if not check(await wait_for(func(): return g.stock(66)==1,5.0),"one rabbit hide ground loot collected"): return
			var wolf:=animal(g,"wolf")
			if not check(wolf>0,"wolf observed before attack"): return
			var wolf_pos:Vector3=g.mob_manager.creatures[wolf]["body"].position
			await move(g,wolf_pos+Vector3(0,0,1.0))
			g.assign_slot(1,20)
			await create_timer(.3).timeout
			for i in range(3):
				l.request_mob_attack(wolf)
				var remaining:=3-i
				if not check(await wait_for(func(): return g.tool_remaining(20)==remaining,4.0),"wolf hit authority response"): return
				if i==2:await move(g,Vector3(10.5,18.04,6.5)) # proof-only deliberate move outside pickup radius
				await create_timer(.6).timeout
			if not check(await wait_for(func(): return animal(g,"wolf")==-1 and g.tool_remaining(20)==1,5.0),"wolves preserve 70 HP and exact axe wear"): return
			# The wolf attack radius is larger than the pickup radius; the
			# interpolated creature position is not necessarily the loot cell.
			# Wait for the actual authority ground row (or an automatic pickup),
			# then walk over that physical item if it is still on the ground.
			if not check(await wait_for(func(): return g.stock(67)==1 or 67 in g.drop_kinds.values(),5.0),"wolf hide delivered as stock or synchronized ground item"): return
			if g.stock(67)==0:
				var hide_id:=-1
				for drop_id:int in g.drop_kinds:
					if int(g.drop_kinds[drop_id])==67:
						hide_id=drop_id
						break
				if not check(hide_id>=0 and g.apple_drops.has(hide_id) and g.drop_amount(hide_id)==1,"one physical wolf hide on ground"):return
				await move(g,Vector3(g.apple_drops[hide_id]))
				print("MOBS PICKUP WALK: synchronized wolf hide")
			if not check(await wait_for(func(): return g.stock(67)==1 and 67 not in g.drop_kinds.values(),5.0),"one wolf hide ground loot collected before disconnect"): return
			if not check(g.stock(14)==1,"animals do not create extra club loot"): return
	l.begin_leave()
	if not check(await wait_for(func(): return l.leave_finished,8.0) and l.leave_ok,"leave save acknowledged"): return
	print("MOBS GUEST OK: "+("resume" if resume else ("observer" if observer else "AI damage, LOS, exact hits and loot")))
	quit(0)
