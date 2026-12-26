extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const BASE:=Vector3i(4,8,4)
const SUPPORT:=Vector3i(4,12,4)
const LOW:=Vector3i(4,9,4)
const SOURCE:=Vector3i(4,13,4)
const POND:=Vector3i(-10,0,-7)
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok: printerr("SAND LAN FAIL: "+msg); quit(1)
	return ok
func wait_for(test:Callable,seconds:float=25)->bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func stacked(g:Node)->bool:
	return g.block_at(LOW)==g.SAND and g.block_at(LOW+Vector3i.UP)==g.SAND and g.block_at(SOURCE)==g.AIR and g.block_at(SOURCE+Vector3i.UP)==g.AIR
# Drops now obey gravity and nearby players may collect before the
# observer's timer fires. Count ground plus canonical inventory together.
func material_total(l:Node,kind:int)->int:
	var count:=0
	for row:Dictionary in l.ground_drops.values():
		if int(row["kind"])==kind:count+=int(row["amount"])
	for stock:Dictionary in l.inventories.values():count+=int(stock.get(kind,0))
	return count
func ground_material_total(l:Node,kind:int)->int:
	var count:=0
	for row:Dictionary in l.ground_drops.values():
		if int(row["kind"])==kind:count+=int(row["amount"])
	return count
func pond_state(g:Node)->bool:
	return g.block_at(POND)==g.SAND and g.is_natural_water_source(POND) and not g.removed_water_sources.has(POND)
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host-vilas"
	var guard:bool="guard" in args
	var resume:bool="resume" in args
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var l:Node=g.lan
	if host:
		if not resume:
			g.changes[BASE]=g.STONE
			g.changes[SUPPORT]=g.DIRT
			g.changes[SOURCE]=g.SAND
			g.changes[SOURCE+Vector3i.UP]=g.SAND
			g.changes[POND+Vector3i.DOWN]=g.STONE
			g.changes[POND+Vector3i.UP]=g.DIRT
			g.changes[POND+Vector3i.UP*2]=g.SAND
			g.recompute_water({},true)
			g.rebuild_around(SUPPORT)
			g.rebuild_around(POND)
		else:
			if not check(stacked(g) and pond_state(g),"restored stacked sand and natural source state"): return
		if not check(l.save_now(),"host checkpoint"): return
		print("SAND LAN HOST READY")
		if not check(await wait_for(func():return l.participants.size()==3,35),"two guests admitted"): return
		if resume:
			# Keep both restored guests connected until the host has observed
			# all three simultaneous participants. A reliable test-only stock
			# grant releases them; neither may leave during the join race.
			for id:int in l.participants:
				if id!=1:
					if not check(int(l.inventories[id].get(g.STONE,0))==0 and l._stock_add(id,g.STONE,1),"resume barrier grant"): return
					l._send_stock(id)
		else:
			if not check(await wait_for(func():
				var near_guard:=false
				var near_other:=false
				for id:int in l.positions:
					if id==1: continue
					near_guard=near_guard or l.positions[id].distance_to(Vector3(4.5,9.05,4.5))<.1
					near_other=near_other or l.positions[id].distance_to(Vector3(8.5,10.0,4.5))<.1
				return near_guard and near_other),"both guests synchronized positions"): return
			var dirt_before:=material_total(l,g.DIRT)
			var first_drop:=int(l.next_ground_drop_id)
			for id:int in l.participants:
				if id!=1: l._stock_add(id,43,1); l._send_stock(id)
			if not check(await wait_for(func():return g.block_at(SUPPORT)==g.AIR),"concurrent mining removes support once"): return
			await create_timer(.5).timeout
			if not check(int(l.next_ground_drop_id)==first_drop+1 and material_total(l,g.DIRT)==dirt_before+1 and g.block_at(SOURCE)==g.SAND and g.block_at(LOW)==g.AIR,"one support drop or pickup conserved; remote player blocks fall"): return
			# The removed support falls into the guard's pickup radius. Keep
			# the guard in place until pickup confirms that physical falling
			# material cannot bypass the separate sand-body obstruction.
			if not check(await wait_for(func():return ground_material_total(l,g.DIRT)==0,8),"support drop reaches guard and is automatically collected"):return
			if not check(material_total(l,g.DIRT)==dirt_before+1 and g.block_at(SOURCE)==g.SAND and g.block_at(LOW)==g.AIR,"pickup conserved once; stationary guard still prevents sand fall"):return
			for id:int in l.participants:
				if id!=1: l._stock_add(id,11,1); l._send_stock(id)
			if not check(await wait_for(func():return g.block_at(LOW)==g.SAND),"guard moved and atomic sand fall resumed"): return
			if not check(l.save_now() and not g.sand_visuals.is_empty(),"saved committed sand during transient falling cube"): return
			var snapshot:Dictionary=STORE.load_recovery(l.world_path,false,4).get("data",{})
			if not check(not snapshot.is_empty() and not snapshot.has("sand_visuals") and not snapshot.has("sand_pending"),"no animation or half transaction serialized"): return
			if not check(await wait_for(func():return stacked(g)),"stack settles in authority"): return
			if not check(await wait_for(func():return pond_state(g),25),"sand falls in natural water without deleting source"): return
			for id:int in l.ground_drops:
				if not check(int(l.ground_drops[id]["kind"])!=g.SAND,"falling sand never creates ground loot"): return
			for id:int in l.inventories:
				if not check(int(l.inventories[id].get(g.SAND,0))==0,"falling sand never enters any inventory"): return
		if not check(await wait_for(func():return l.participants.size()==1,40),"two guests leave safely"): return
		if not check(stacked(g) and pond_state(g) and l.save_now(),"world saved with full stack and water marker"): return
		print("SAND LAN HOST OK")
	else:
		if not check(await wait_for(func():return l.ready_for_play,35),"guest ready"): return
		if resume:
			if not check(stacked(g) and pond_state(g) and g.stock(g.SAND)==0,"guest reconnect receives saved sand not inventory"): return
			if not check(await wait_for(func():return g.stock(g.STONE)==1 and not l.disconnection_seen,40),"host observed both restored guests before release"): return
		else:
			g.player.position=Vector3(4.5,9.05,4.5) if guard else Vector3(8.5,10.0,4.5)
			g.ensure_near(g.player.position)
			if not check(await wait_for(func():return g.stock(43)==1),"race fixture ready"): return
			l.request_block(false,SUPPORT,0)
			if not check(await wait_for(func():return g.block_at(SUPPORT)==g.AIR and g.stock(11)==1),"support removed and movement released"): return
			if guard:
				g.player.position=Vector3(0.5,10.0,4.5)
				g.ensure_near(g.player.position)
			if not check(await wait_for(func():return stacked(g)),"both guests receive atomic stack final cells"): return
			if not check(g.stock(g.SAND)==0,"guest no sand stock"): return
			for i in range(8): g.advance_sand_visuals(.12)
			if not check(g.sand_visuals.is_empty(),"guest animation complete"): return
			if not guard:
				g.player.position=Vector3(-7.5,4.0,-7.5)
				g.ensure_near(g.player.position)
				await create_timer(.5).timeout
				l.request_block(false,POND+Vector3i.UP,0)
			if not check(await wait_for(func():return pond_state(g),20),"natural water source marker preserved on guest"): return
		l.begin_leave()
		if not check(await wait_for(func():return l.leave_finished,12) and l.leave_ok,"guest leave saved"): return
		print("SAND LAN GUEST OK "+("guard" if guard else "other"))
	quit(0)
