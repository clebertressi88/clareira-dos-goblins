extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const A:=Vector3i(2,19,2)
const B:=Vector3i(2,19,1)
const C:=Vector3i(2,19,0)
const D:=Vector3i(2,19,-1)
const E:=Vector3i(3,19,2)
const UPDATE:=Vector3i(5,19,1)
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("MINING ACK FAIL: "+why);quit(1)
	return ok
func wait_for(f:Callable,seconds:float)->bool:
	for i in range(ceili(seconds*50)):
		if f.call():return true
		await create_timer(.02).timeout
	return f.call()
func feedback(lan:Node,token:int)->String:
	return str(lan.mining_feedback_for(token).get("status",""))
func hit_cell(hit:Dictionary)->Vector3i:
	if hit.is_empty():return Vector3i(999,-999,999)
	var p:Vector3=hit.position-hit.normal*.015
	return Vector3i(floori(p.x),floori(p.y),floori(p.z))
func settle()->void:
	await physics_frame
	await physics_frame
	await process_frame
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args.size()>=2 and args[0]=="--lan-host"
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var l:Node=g.lan
	if host:
		for cell in [A,B,C,D,E]:g.changes[cell]=g.STONE
		g.build_sector(g.sector_at(A))
		g.build_sector(g.sector_at(D))
		g.player.position=Vector3(5.5,18,2.5)
		print("MINING ACK HOST READY")
		if not check(await wait_for(func():return l.ready_for_play and l.participants.size()==2,30),"real guest connected"):return
		var id:=0
		for peer:int in l.participants:
			if peer!=1:id=peer
		if not check(l._give_ground_tool(id,g.ITEM_STONE_PICK,4,1) and l._give_ground_tool(1,g.ITEM_STONE_PICK,90,1),"tool fixture"):return
		l._send_stock(id)
		l._send_tools(id)
		l._send_stock(1)
		l._send_tools(1)
		# Simulate a congested host/main-thread: network is still real ENet,
		# but poll at 200ms rather than every frame. Both BEGIN and premature
		# FINISH can arrive together, exactly the lost-ticket failure.
		multiplayer_poll=false
		var seen_early:=false
		var saw_unrelated:=false
		var saw_race:=false
		var host_token:=0
		for i in range(250):
			await create_timer(.20).timeout
			root.multiplayer.poll()
			var ticket:Dictionary=l.mine_tickets.get(id,{})
			var last:Dictionary=l.mine_last_feedback.get(id,{})
			if str(last.get("status",""))=="early" and not ticket.is_empty() and ticket.cell==A:
				seen_early=true
			if not saw_unrelated and not ticket.is_empty() and ticket.cell==B:
				saw_unrelated=true
				# Unrelated authoritative block commit rebuilds the same chunk.
				l._apply_block(UPDATE,g.DIRT,0,0,0)
				l._commit_block.rpc_id(id,UPDATE,g.DIRT,0,0,0)
				if not check(l.mine_tickets.has(id) and l.mine_tickets[id].cell==B,"unrelated commit retains host ticket"):return
				host_token=l.request_mining_begin(C,g.ITEM_STONE_PICK)
			if not saw_race and host_token>0 and not ticket.is_empty() and ticket.cell==C:
				l.request_mining_finish(C,g.ITEM_STONE_PICK,host_token)
				if feedback(l,host_token)=="done":saw_race=true
			if l.participants.size()==1:break
		multiplayer_poll=true
		if not check(seen_early and saw_unrelated and saw_race,"early finish, chunk update and competing mining observed"):return
		if not check(g.block_at(A)==g.AIR and g.block_at(B)==g.AIR and g.block_at(C)==g.AIR and g.block_at(D)==g.AIR and g.block_at(E)==g.STONE,"four blocks broken, cancelled/stale replay untouched"):return
		var total:=0
		for row:Dictionary in l.ground_drops.values():
			if int(row.kind)==g.STONE:total+=int(row.amount)
		if not check(total==4 and g.tool_remaining(g.ITEM_STONE_PICK)==89,"exactly four physical drops, host wear once"):return
		print("MINING ACK HOST OK early=",seen_early," update=",saw_unrelated," race=",saw_race," drops=",total)
		quit(0)
		return
	if not check(await wait_for(func():return l.ready_for_play and g.tool_remaining(g.ITEM_STONE_PICK)==4,30),"host fixture received"):return
	g.player.position=Vector3(2.5,18,4.5)
	g.player.rotation=Vector3.ZERO
	g.camera.rotation=Vector3.ZERO
	if not check(g.assign_slot(1,g.ITEM_STONE_PICK),"request physical pickaxe slot"):return
	if not check(await wait_for(func():return not l.hotbar_pending and g.selected_material()==g.ITEM_STONE_PICK,5),"authoritative pickaxe assigned"):return
	g.selected=1
	await settle()
	await create_timer(.55).timeout
	# Deliberately submit a too-early FINISH against a real host. It must not
	# destroy the live ticket. Retry the identical token after host deadline.
	var first_token:int=l.request_mining_begin(A,g.ITEM_STONE_PICK)
	await create_timer(.035).timeout
	l.request_mining_finish(A,g.ITEM_STONE_PICK,first_token)
	if not check(await wait_for(func():return feedback(l,first_token)=="early",2),"early FINISH gets explicit remaining time"):return
	if not check(g.block_at(A)==g.STONE and g.tool_remaining(g.ITEM_STONE_PICK)==4,"early finish did not wear or break"):return
	var ready:=int(l.mining_feedback_for(first_token).ready_at)
	if not check(await wait_for(func():return Time.get_ticks_msec()>=ready,2),"authoritative remaining time elapsed"):return
	l.request_mining_finish(A,g.ITEM_STONE_PICK,first_token)
	if not check(await wait_for(func():return feedback(l,first_token)=="done" and g.block_at(A)==g.AIR and g.tool_remaining(g.ITEM_STONE_PICK)==3,3),"same token accepted without new BEGIN, wear once"):return
	l.request_mining_finish(A,g.ITEM_STONE_PICK,first_token)
	await create_timer(.3).timeout
	if not check(g.tool_remaining(g.ITEM_STONE_PICK)==3,"duplicate FINISH does not wear"):return
	await settle()
	if not check(hit_cell(g.mining_ray())==B and g.start_mining(B),"real held mining starts next block"):return
	var token_b:int=g.mining_network_token
	var updated:=false
	var gap_observed:=false
	var race_started:=false
	var race_time:=0
	var third_finished:=false
	var before_race_uses:=0
	var deadline:=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<deadline:
		await create_timer(.02).timeout
		var hit:Dictionary=g.mining_ray()
		if not updated and g.block_at(UPDATE)==g.DIRT and g.mining_kind==g.STONE and g.mining_cell==B:
			updated=true
			gap_observed=hit.is_empty()
			var previous:float=g.mining_elapsed
			# A controlled missing sample at the real same-chunk replacement.
			# If the engine already returned an empty ray, it is the same case.
			g.step_mining_hold(.02,true,{})
			if not check(g.mining_network_token==token_b and g.mining_kind==g.STONE and is_equal_approx(g.mining_elapsed,previous),"brief rebuild gap retains exact active ticket/progress"):return
			# Stale BEGIN and FINISH cannot erase the current B ticket.
			l._mine_begin_request.rpc_id(1,A,g.ITEM_STONE_PICK,first_token)
			l._mine_finish_request.rpc_id(1,B,g.ITEM_STONE_PICK,first_token)
		else:
			g.step_mining_hold(.02,true,hit)
		if not race_started and g.mining_kind==g.STONE and g.mining_cell==C:
			race_started=true
			race_time=Time.get_ticks_msec()
			before_race_uses=g.tool_remaining(g.ITEM_STONE_PICK)
		if race_started and g.block_at(C)==g.AIR and g.mining_kind==g.STONE and g.mining_cell==D and not third_finished:
			third_finished=true
			if not check(g.tool_remaining(g.ITEM_STONE_PICK)==before_race_uses and Time.get_ticks_msec()-race_time<2000,"other player's commit skips stale wait, no wear"):return
		if g.block_at(D)==g.AIR and g.tool_remaining(g.ITEM_STONE_PICK)==1 and g.mining_finish_pending.is_empty():break
	if not check(updated and race_started and third_finished and g.block_at(B)==g.AIR and g.block_at(D)==g.AIR and g.tool_remaining(g.ITEM_STONE_PICK)==1,"continuous held mining recovered after unrelated update and competition"):return
	g.cancel_mining()
	# Start E, release before completion and replay its token much later.
	await settle()
	g.player.position=Vector3(3.5,18,4.5)
	await settle()
	await create_timer(.45).timeout
	if not check(hit_cell(g.mining_ray())==E and g.start_mining(E),"new deliberate gesture on E"):return
	var cancel_token:int=g.mining_network_token
	g.step_mining_hold(.02,false,{})
	if not check(await wait_for(func():return feedback(l,cancel_token)=="cancelled",2),"release confirmed cancelled"):return
	await create_timer(.6).timeout
	l._mine_finish_request.rpc_id(1,E,g.ITEM_STONE_PICK,cancel_token)
	await create_timer(.45).timeout
	if not check(g.block_at(E)==g.STONE and g.tool_remaining(g.ITEM_STONE_PICK)==1,"cancelled serial cannot be replayed into break"):return
	l.begin_leave()
	if not check(await wait_for(func():return l.leave_finished,10) and l.leave_ok,"saved exit"):return
	print("MINING ACK GUEST OK actual_empty_ray=",gap_observed," controlled_gap=",updated," competitor_skip_ms<2000")
	quit(0)
