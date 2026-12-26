extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const SAVE=preload("res://rabbit_save.gd")
var errors:=0
var n:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("RABBIT FAMILY FAIL: "+msg)
	else:print("RABBIT FAMILY OK: "+msg)
	return ok
func scene()->Node:
	n+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="RabbitFamily"+str(n)
	root.add_child(g)
	g.set_physics_process(false)
	g.goblin_health=0
	g.mob_manager.population_tick=-1000.0
	for id:int in g.mob_manager.creatures.keys():g.mob_manager.remove_creature(id)
	return g
func peer(hosting:bool,label:String)->Node:
	var g:=scene()
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s)
	g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_"+label+".json",label):return null
	return s
func wait_for(pred:Callable)->bool:
	for i in range(100):
		if pred.call():return true
		await create_timer(.1).timeout
	return false
func settle()->void:
	await physics_frame
	await process_frame
func site(g:Node)->Vector3:
	for x in range(-12,12):
		for z in range(-12,12):
			var p:Vector3=g.dry_spawn_column(x,z)
			if not p.is_finite():continue
			var ok:=true
			for dx:int in range(-2,3):
				for dz:int in range(-2,3):
					var q:Vector3=g.dry_spawn_column(x+dx,z+dz)
					if not q.is_finite() or absf(q.y-p.y)>.1:ok=false
			if ok:return p
	return Vector3.INF
func aim(g:Node,b:Node)->void:
	g.camera.look_at(b.position+Vector3.UP*.33,Vector3.UP)
func spawn_pair(g:Node,p:Vector3)->Array:
	var m:Node=g.mob_manager
	var a:Node=m.create_creature("rabbit",p+Vector3(-1,0,0),0,false,true)
	var b:Node=m.create_creature("rabbit",p+Vector3(1,0,0),0,false,true)
	return [a,b]
func child_id(m:Node)->int:
	for id:int in m.creatures:
		if float(m.creatures[id].get("age",120.0))<120.0:return id
	return 0
func stop(s:Node)->void:
	s.set_process(false)
	if is_instance_valid(s.discovery):s.discovery.stop_advertising()
	s.multiplayer.multiplayer_peer.close()
	s.game.queue_free()
	await process_frame
func run()->void:
	prefix="user://rabbit_family_"+STORE.token()
	var g:=scene()
	await settle()
	var p:=site(g)
	if not check(p.is_finite(),"flat natural site"):quit(1);return
	var m:Node=g.mob_manager
	var pair:=spawn_pair(g,p)
	var a:Node=pair[0];var b:Node=pair[1]
	if not check(a!=null and b!=null,"two adults"):quit(1);return
	var aid:int=a.get_meta("creature_id")
	g.change_stock(45,4);g.assign_slot(1,45);g.selected=1
	g.player.position=p+Vector3(0,0,1)
	await settle();aim(g,a);await settle()
	check(g.try_carrot_lure() and g.stock(45)==3 and m.creatures[aid].fed>0,"solo actual camera interaction consumes one")
	check(g.try_carrot_lure() and g.stock(45)==3,"repeat clicks cost nothing")
	aim(g,b);await settle()
	check(g.try_carrot_lure() and g.stock(45)==2,"second adult fed")
	m._advance_family(.3,{1:g.player.position})
	var kid:=child_id(m)
	if not check(kid>0 and m.creatures.size()==3,"single newborn"):quit(1);return
	var scale_before:float=m.creatures[kid].model.scale.x
	check(scale_before<.6 and m.creatures[kid].body.get_child(0).shape.height<.4,"small mesh and collision")
	m._advance_family(30.0,{1:g.player.position})
	check(m.creatures[kid].model.scale.x>scale_before and m.creatures[kid].model.scale.x<1.0,"continuous growth after 30 seconds")
	check(m.creatures.size()==3 and m.creatures[aid].cooldown>0,"no repeated birth")
	var rows:Array=m.family_rows()
	check(SAVE.valid_rows(rows),"validated family rows")
	check(g.save_lab(),"solo save")
	g.load_lab(true)
	check(m.parked_rabbits.size()==3 and m.creatures.is_empty(),"reopen restores dormant family")
	m._advance_family(.3,{1:g.player.position})
	check(m.creatures.has(kid) and m.creatures[kid].age>30.0 and m.creatures[kid].model.scale.x<1.0,"restored juvenile progress")
	m._advance_family(100.0,{1:g.player.position})
	check(is_equal_approx(m.creatures[kid].model.scale.x,1.0),"adult after full growth")
	g.queue_free();await process_frame
	var host:=peer(true,"host");var guest:=peer(false,"guest1");var guest2:=peer(false,"guest2")
	if host==null or guest==null or guest2==null:check(false,"ENet start");quit(1);return
	if not check(await wait_for(func():return guest.ready_for_play and guest2.ready_for_play),"two ENet guests"):quit(1);return
	host.set_physics_process(false)
	var hg:Node=host.game;var gg:Node=guest.game;var gg2:Node=guest2.game
	m=hg.mob_manager
	for id:int in m.creatures.keys():m.remove_creature(id)
	p=site(hg)
	pair=spawn_pair(hg,p);a=pair[0];b=pair[1]
	if not check(a!=null and b!=null,"LAN adult pair"):quit(1);return
	aid=int(a.get_meta("creature_id"));var bid:int=b.get_meta("creature_id")
	var ids:Array=[guest.multiplayer.get_unique_id(),guest2.multiplayer.get_unique_id()]
	hg.player.position=p+Vector3(0,0,4)
	gg.player.position=p+Vector3(-1,0,1)
	gg2.player.position=p+Vector3(1,0,1)
	for id:int in ids:
		host.inventories[id][45]=3
		host.profiles[host.participants[id]]["inventory"]=STORE.inventory_rows(host.inventories[id])
		host._send_stock(id)
	await create_timer(.4).timeout
	for game:Node in [gg,gg2]:
		game.assign_slot(1,45);game.selected=1
	await create_timer(.6).timeout
	if not check(await wait_for(func():return gg.mob_manager.creatures.has(aid) and gg2.mob_manager.creatures.has(bid)),"adult replicas"):quit(1);return
	aim(gg,gg.mob_manager.creatures[aid].body)
	aim(gg2,gg2.mob_manager.creatures[bid].body)
	await settle()
	gg.lan_right_click(false);gg2.lan_right_click(false)
	await create_timer(.6).timeout
	check(host.inventories[ids[0]].get(45,0)==2 and host.inventories[ids[1]].get(45,0)==2,"two guests each debit one")
	m._advance_family(.3,{1:hg.player.position,ids[0]:gg.player.position,ids[1]:gg2.player.position})
	kid=child_id(m)
	if not check(kid>0,"host-only birth"):quit(1);return
	check(await wait_for(func():return gg.mob_manager.creatures.has(kid) and gg2.mob_manager.creatures.has(kid)),"baby replicated to both")
	check(gg.mob_manager.creatures[kid].model.scale.x<.6 and gg2.mob_manager.creatures[kid].model.scale.x<.6,"both see juvenile scale")
	m._advance_family(30.0,{1:hg.player.position})
	check(host.save_now(),"host save with juvenile")
	await stop(guest2);await stop(guest);await stop(host)
	host=peer(true,"host");guest=peer(false,"guest1");guest2=peer(false,"guest2")
	if not check(await wait_for(func():return guest.ready_for_play and guest2.ready_for_play),"all reconnect"):quit(1);return
	m=host.game.mob_manager
	host.game.player.position=p+Vector3(0,0,4)
	m._advance_family(.3,{1:host.game.player.position})
	check(m.creatures.has(kid) and m.creatures[kid].age>=30.0,"host restores saved child age")
	check(await wait_for(func():return guest.game.mob_manager.creatures.has(kid) and guest2.game.mob_manager.creatures.has(kid)),"reconnected guests receive child")
	check(guest.game.stock(45)==2 and guest2.game.stock(45)==2,"reconnect preserves exactly paid carrots")
	await stop(guest2);await stop(guest);await stop(host)
	print("RABBIT FAMILY ERRORS ",errors)
	quit(1 if errors else 0)
