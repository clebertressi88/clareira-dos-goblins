extends SceneTree
const SOURCE:=Vector3i(-10,0,-7)
const SECOND:=Vector3i(-11,0,-7)
const POS:=Vector3(-8.5,1.5,-6.5)
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:errors+=1;printerr("CREATIVE WATER FAIL: "+label)
	return ok
func until(cb:Callable)->bool:
	for i in range(500):
		if cb.call():return true
		await create_timer(.08).timeout
	return cb.call()
func mark(g:Node,key:String)->void:
	var f:=FileAccess.open("res://.godot/creative-water-"+g.lan.world_id+"-"+key,FileAccess.WRITE)
	f.store_string(key);f.close()
func seen(g:Node,key:String)->bool:
	return FileAccess.file_exists("res://.godot/creative-water-"+g.lan.world_id+"-"+key)
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);await process_frame;await physics_frame
	g.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		g.player.position=POS;g.ensure_near(POS)
		g.recompute_water({},true)
		check(g.block_at(SOURCE)==g.WATER and g.is_natural_water_source(SOURCE),"natural pond source")
		var stock:int=g.stock(g.STONE)
		check(not g.creative_solo_edit(SOURCE,true,g.STONE),"survival cannot free place")
		g.set_creative_mode(true)
		var target:Variant=g.creative_water_target(Vector3(SOURCE)+Vector3(.5,3.0,.5),Vector3.DOWN,5.0)
		check(target==SOURCE,"surface water ray")
		g.camera.look_at(Vector3(SOURCE)+Vector3.ONE*.5)
		await physics_frame
		g.creative_click(true)
		check(g.block_at(SOURCE)==g.STONE and g.stock(g.STONE)==stock,"actual camera surface free place")
		check(not g.removed_water_sources.has(SOURCE) and not g.water_at_overlay(SOURCE),"latent source not bucket-drained")
		check(not g.creative_solo_edit(SOURCE,true,g.WOOD),"cannot replace solid")
		check(g.creative_solo_edit(SOURCE,false,g.STONE),"remove creative solid")
		g.recompute_water({},true)
		check(g.block_at(SOURCE)==g.WATER,"natural source returns")
		g.player.position=Vector3(-9.5,-.75,-6.5)
		# Eye is in wet volume; skip body's current cell, aim away horizontally.
		var underwater:Variant=g.creative_water_target(Vector3(-9.5,.3,-6.5),Vector3.LEFT,4.0)
		check(underwater==SECOND,"submerged ray skips occupied body")
		check(not g.creative_solo_edit(SOURCE,true,g.STONE),"body overlap denied")
		check(g.creative_solo_edit(SECOND,true,g.STONE),"adjacent submerged placement")
		check(not g.creative_solo_edit(SECOND,true,g.GLASS),"solid overwrite denied")
		g.player.position=Vector3(20.5,18,20.5)
		var custom:=Vector3i(22,18,20)
		g.changes[custom+Vector3i.DOWN]=g.STONE
		g.custom_water_sources[custom]=true;g.recompute_water({},true)
		check(g.block_at(custom)==g.WATER,"custom source")
		check(not g.creative_cell_allowed(custom,true,g.ITEM_IRON_PICK),"invalid item denied")
		var wall:=Vector3i(21,18,20);g.changes[wall]=g.STONE
		check(g.creative_water_target(Vector3(20.5,18.4,20.5),Vector3.RIGHT,5.0)==null,"wall blocks ray")
		g.changes[wall]=g.AIR
		check(g.creative_solo_edit(custom,true,g.STONE) and not g.custom_water_sources.has(custom),"custom source displaced same as survival")
		check(g.creative_solo_edit(custom,false,g.STONE),"remove custom covering block")
		g.recompute_water({},true)
		check(g.block_at(custom)!=g.WATER,"custom source does not resurrect")
		check(g.stock(g.STONE)==stock,"no inventory mutation")
		g.set_creative_mode(false)
		check(g.save_lab(),"solo save")
		g.changes.clear();g.custom_water_sources.clear()
		g.load_lab(true)
		g.recompute_water({},true)
		check(g.block_at(SECOND)==g.STONE and g.block_at(SOURCE)==g.WATER and not g.custom_water_sources.has(custom),"solo save reload exact displaced source and block")
		print("CREATIVE WATER SOLO errors=",errors);quit(0 if errors==0 else 1);return
	var lan:Node=g.lan
	var host:=args[0]=="--lan-host"
	if host:
		if not check(await until(func():return lan.ready_for_play and lan.participants.size()==2),"host sees guest"):quit(1);return
		var id:int=lan.participants.keys().filter(func(k):return k!=1)[0]
		if not check(await until(func():return seen(g,"ready") and lan.positions[id].distance_to(POS)<.3),"guest near water"):quit(1);return
		check(g.block_at(SOURCE)==g.WATER and not lan._apply_creative_edit(id,SOURCE,true,g.STONE),"guest cannot free place in water")
		check(lan.admin_creative_mode(true,"id:"+str(id))=="" and lan.is_creative(id),"host grants")
		check(await until(func():return seen(g,"surface") and g.block_at(SOURCE)==g.STONE),"host natural water placement")
		check(not g.removed_water_sources.has(SOURCE),"source latent host")
		check(await until(func():return seen(g,"break") and g.solid_at(SOURCE)==g.AIR),"host block removed")
		g.recompute_water({},true)
		check(g.block_at(SOURCE)==g.WATER,"host restored water")
		if not check(await until(func():return seen(g,"underwater") and g.block_at(SECOND)==g.STONE),"host submerged placement"):
			print("HOST POS ",lan.positions[id]," block ",g.block_at(SECOND)," reach ",lan._within_reach(id,SECOND)," occupied ",lan._occupied(SECOND,id)," los ",g.lan_bucket_reachable(Vector3(lan.positions[id])+Vector3.UP*1.5,SECOND))
		check(lan.admin_creative_mode(false,"id:"+str(id))=="" and not lan.is_creative(id),"host revokes")
		check(await until(func():return seen(g,"revoked")),"guest revoked")
		check(not lan._apply_creative_edit(id,SOURCE,true,g.STONE),"revoked authority")
		check(lan.save_now(),"host save")
		var restored:Dictionary=preload("res://lan_store.gd").load_recovery(lan.world_path).get("data",{})
		var edits:Array=restored.get("edits",[])
		check(edits.any(func(row):return Vector3i(int(row[0]),int(row[1]),int(row[2]))==SECOND and int(row[3])==g.STONE),"host save contains submerged placement")
		check(not restored.get("removed_water_sources",[]).has([SOURCE.x,SOURCE.y,SOURCE.z]),"host natural source not permanently drained")
	else:
		if not check(await until(func():return lan.ready_for_play),"guest ready"):quit(1);return
		g.player.position=POS;g.ensure_near(POS)
		var stock:int=g.stock(g.STONE)
		mark(g,"ready")
		if not check(await until(func():return g.creative_mode),"granted"):quit(1);return
		g.recompute_water({},true)
		g.camera.look_at(Vector3(SOURCE)+Vector3.ONE*.5)
		await physics_frame
		g.creative_click(true)
		check(await until(func():return g.block_at(SOURCE)==g.STONE),"guest actual surface ray")
		mark(g,"surface");await create_timer(.25).timeout
		lan.request_creative_edit(SOURCE,false,g.STONE)
		check(await until(func():return g.solid_at(SOURCE)==g.AIR),"guest block broken")
		g.recompute_water({},true)
		check(g.block_at(SOURCE)==g.WATER,"guest natural refills")
		mark(g,"break");await create_timer(.5).timeout
		g.player.position=Vector3(-9.15,-.75,-6.5)
		await create_timer(.8).timeout
		g.camera.look_at(Vector3(SECOND)+Vector3(.5,.4,.5))
		await physics_frame
		g.creative_click(true)
		check(await until(func():return g.block_at(SECOND)==g.STONE),"guest submerged")
		check(g.stock(g.STONE)==stock,"guest stock unchanged")
		mark(g,"underwater")
		check(await until(func():return not g.creative_mode),"guest revocation")
		mark(g,"revoked")
	print("CREATIVE WATER LAN ",("host" if host else "guest")," errors=",errors)
	quit(0 if errors==0 else 1)
