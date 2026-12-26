extends SceneTree
const SEEDS=preload("res://world_seeds.gd")
const STORE=preload("res://lan_store.gd")
const SPECIES=preload("res://wood_species.gd")
const SEED:=324553
const CELLS:Array[Vector3i]=[Vector3i(2,15,2),Vector3i(7,15,2)]
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if ok:print("TREE SPECIES LAN PASS: ",msg)
	else:printerr("TREE SPECIES LAN FAIL: ",msg);quit(1)
	return ok
func until(fn:Callable,seconds:float=45)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if fn.call():return true
		await create_timer(.1).timeout
	return fn.call()
func fingerprint(g:Node)->int:
	var rows:Array=[]
	for key:Vector2i in [Vector2i(-4,2),Vector2i(3,5),Vector2i(-5,-8),Vector2i(9,2),Vector2i(7,-6)]:
		g.ensure_dynamic_tree(key)
		for pos:Vector2i in g.dynamic_trees.get(key,[]):
			if g.tree_records.has(pos):
				var tree:Dictionary=g.tree_records[pos]
				rows.append([pos,tree["species"],tree["trunks"],tree["leaves"]])
	return hash(rows)
func count_kind(l:Node,kind:int)->int:
	var sum:=0
	for row:Dictionary in l.ground_drops.values():
		if row["kind"]==kind:sum+=int(row["amount"])
	return sum
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host-seed-v6"
	var resume:=args.has("resume")
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	var g:Node=current_scene
	g.set_physics_process(false)
	var l:Node=g.lan
	if not host:
		if not check(await until(func():return l.ready_for_play),"guest seed descriptor and actual ENet"):return
	if not check(g.terrain_generation==10 and l.terrain_generation==10 and g.terrain_seed==SEED,"exact profile10 and seed"):return
	print("SPECIES LAN FINGERPRINT ",fingerprint(g)," world=",l.world_id)
	var save_path:=SEEDS.path_for(SEED,true,10)
	if host:
		if not resume:
			for p:Vector3i in CELLS:l._apply_block(p+Vector3i.DOWN,2,0,0,0)
		else:
			if not check(g.block_at(CELLS[0])==84 and g.sapling_kind(CELLS[1])==91 and g.plantings.has(CELLS[1]),"host restores grown ipê and growing pine"):return
		var marker:=FileAccess.open("res://.godot/species-lan-ready-"+("resume" if resume else "fresh"),FileAccess.WRITE)
		marker.store_string(l.world_id);marker.close()
		if not check(await until(func():return l.participants.size()==2),"guest authenticated"):return
		var id:=0
		for p:int in l.participants:
			if p!=1:id=p
		if not resume:
			if not check(l._stock_add(id,87,1) and l._stock_add(id,91,1),"two real seed varieties granted"):return
			l._send_stock(id)
			if not check(await until(func():return g.plantings.has(CELLS[0]) and g.plantings.has(CELLS[1])),"selected typed planting reaches host"):return
			if not check(g.sapling_kind(CELLS[0])==87 and g.sapling_kind(CELLS[1])==91 and int(l.inventories[id].get(87,0))==0 and int(l.inventories[id].get(91,0))==0,"stock debited once and species retained"):return
			g.plantings[CELLS[0]]=0.0
			# Keep the other typed sprout alive for save/rejoin.
			g.plantings[CELLS[1]]=25.0
			if not check(await until(func():return g.block_at(CELLS[0])==84),"ipê grows typed solid trunk"):return
		else:
			g.plantings[CELLS[1]]=0.0
			if not check(await until(func():return g.block_at(CELLS[1])==88),"pine resumes and grows typed solid trunk"):return
			if not check(await until(func():return count_kind(l,88)>=1),"real guest mining drops pine, not generic oak"):return
		if not check(l.save_now() and not STORE.read_valid(save_path,false,10,SEED).is_empty() and STORE.read_valid(save_path,false,9,SEED).is_empty(),"typed snapshot durable, old profile read denied"):return
		if not check(await until(func():return l.participants.size()==1),"guest left without world loss"):return
		l.save_now()
		print("TREE SPECIES LAN HOST OK")
	else:
		g.player.position=Vector3(4.5,15,5.5)
		g.player.velocity=Vector3.ZERO
		if not resume:
			if not check(await until(func():return g.stock(87)==1 and g.stock(91)==1),"actual stock delivered"):return
			for species in [1,2]:
				var kind:int=SPECIES.SAPLINGS[species]
				if not check(g.assign_slot(1,kind) and await until(func():return not l.hotbar_pending and g.selected_material()==kind),"typed sapling selected in hotbar"):return
				await create_timer(.5).timeout
				l.request_sapling(true,CELLS[species-1],kind)
				if not check(await until(func():return g.plantings.has(CELLS[species-1]) and g.sapling_kind(CELLS[species-1])==kind and g.stock(kind)==0),"real guest typed planting replicated"):return
			if not check(await until(func():return g.block_at(CELLS[0])==84),"ipê trunk mesh and kind synced"):return
			if not check(g.plantings.has(CELLS[1]) and g.sapling_kind(CELLS[1])==91,"pine remains growing"):return
		else:
			if not check(g.block_at(CELLS[0])==84 and (g.sapling_kind(CELLS[1])==91 or g.block_at(CELLS[1])==88),"guest authentic rejoin preserves species"):return
			if not check(await until(func():return g.block_at(CELLS[1])==88),"pine typed growth replicates"):return
			g.player.position=Vector3(CELLS[1])+Vector3(0.5,0.0,2.5)
			await create_timer(.5).timeout
			var serial:int=l.request_mining_begin(CELLS[1],0)
			if not check(serial>0,"host-authoritative mine ticket pine"):return
			await create_timer(3.2).timeout
			l.request_mining_finish(CELLS[1],0,serial)
			if not check(await until(func():return g.block_at(CELLS[1])==0 and (g.stock(88)>0 or g.drop_kinds.values().has(88))),"mined pine yields correct physical drop"):return
		await create_timer(.7).timeout
		print("TREE SPECIES LAN GUEST OK")
		g.leave_lan_session(false)
		await create_timer(2.0).timeout
	quit(0)
