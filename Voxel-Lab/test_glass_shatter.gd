extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const A:=Vector3i(2,19,2)
const B:=Vector3i(4,19,2)
const C:=Vector3i(5,19,2)
var errors:=0
var n:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:errors+=1;printerr("GLASS SHATTER FAIL: "+why)
	else:print("GLASS SHATTER OK: "+why)
	return ok
func scene()->Node:
	n+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="GlassWorld"+str(n)
	root.add_child(g)
	g.set_physics_process(false)
	g.goblin_health=0
	return g
func peer(host:bool)->Node:
	var g:=scene()
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","GlassTest"):return null
	return s
func settle()->void:
	await physics_frame;await physics_frame;await process_frame
func aim(g:Node,cell:Vector3i)->void:
	g.player.position=Vector3(cell)+Vector3(.5,-1,2.5)
	g.player.rotation=Vector3.ZERO
	g.camera.rotation=Vector3.ZERO
func blocks(g:Node)->void:
	for cell:Vector3i in [A,B,C]:g.changes[cell]=g.GLASS
	g.build_sector(g.sector_at(A))
func local_loot(g:Node)->int:
	var total:=0
	for id:int in g.apple_drops:
		if int(g.drop_kinds[id])==g.GLASS:total+=g.drop_amount(id)
	return total
func lan_loot(s:Node)->int:
	var total:=0
	for row:Dictionary in s.ground_drops.values():
		if int(row.kind)==47:total+=int(row.amount)
	return total
func debris(g:Node)->bool:
	for group:Dictionary in g.mining_debris_groups:
		if int(group.kind)==47 and group.particles.size()>0:return true
	return false
func wait_for(pred:Callable)->bool:
	for i in range(120):
		if pred.call():return true
		await create_timer(.1).timeout
	return false
func mine_lan(g:Node,cell:Vector3i)->bool:
	if not g.start_mining(cell):return false
	for i in range(300):
		await create_timer(.025).timeout
		g.step_mining_hold(.025,true,g.mining_ray())
		if g.block_at(cell)==0 and g.mining_finish_pending.is_empty():
			g.cancel_mining();return true
	return false
func run()->void:
	prefix="user://glass_shatter_"+STORE.token()
	var g:=scene()
	blocks(g)
	g.change_stock(47,2)
	g.slot_items.fill(0);g.slot_amounts.fill(0);g.selected=1
	var before:int=g.stock(47)
	aim(g,A);await settle()
	check(g.start_mining(A) and not g.mining_ray().is_empty(),"solo hand actual ray")
	g.step_mining_hold(.55,true,g.mining_ray())
	check(g.block_at(A)==0 and g.stock(47)==before and local_loot(g)==0 and debris(g),"hand shatters, debris but no stock/drop")
	g.cancel_mining()
	g.grant_tool(g.ITEM_WOOD_PICK,3);g.assign_slot(1,g.ITEM_WOOD_PICK);g.selected=1
	aim(g,B);await settle()
	check(g.start_mining(B),"solo tool actual ray")
	g.step_mining_hold(.55,true,g.mining_ray())
	check(g.block_at(B)==0 and g.block_at(C)==47 and local_loot(g)==0 and g.stock(47)==before and g.tool_remaining(g.ITEM_WOOD_PICK)==2,"tool loses one use, adjacent glass preserved, no loot")
	g.cancel_mining()
	check(g.save_lab(),"solo save")
	g.load_lab(true)
	check(g.block_at(A)==0 and g.block_at(B)==0 and g.block_at(C)==47 and local_loot(g)==0,"solo restart preserves shattering")
	g.queue_free();await process_frame
	var host:=peer(true)
	if host==null:check(false,"host start");quit(1);return
	var hg:Node=host.game
	blocks(hg)
	hg.player.position=Vector3(7.5,18,4.5)
	var guest:=peer(false)
	if guest==null:check(false,"guest start");quit(1);return
	var gg:Node=guest.game
	if not check(await wait_for(func():return guest.ready_for_play),"real ENet guest ready"):quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	host.set_physics_process(false)
	host.inventories[id][47]=2
	host.profiles[host.participants[id]]["inventory"]=STORE.inventory_rows(host.inventories[id])
	check(host._give_ground_tool(id,gg.ITEM_STONE_PICK,3,1),"guest physical pickaxe")
	host._send_tools(id);host._send_stock(id)
	await create_timer(.5).timeout
	hg.selected=1
	aim(hg,A);await settle()
	check(await mine_lan(hg,A),"host actual hand mining confirmation")
	check(hg.block_at(A)==0 and gg.block_at(A)==0 and lan_loot(host)==0 and host.inventories[1].get(47,0)==0 and debris(hg),"host hand shatters for both, no loot")
	aim(hg,Vector3i(8,19,2))
	aim(gg,B)
	gg.assign_slot(1,gg.ITEM_STONE_PICK);gg.selected=1
	await create_timer(.6).timeout;await settle()
	check(await mine_lan(gg,B),"guest actual pickaxe mining confirmation")
	check(hg.block_at(B)==0 and gg.block_at(B)==0 and hg.block_at(C)==47 and gg.block_at(C)==47 and lan_loot(host)==0 and int(host.inventories[id].get(47,0))==2 and gg.stock(47)==2 and gg.tool_remaining(gg.ITEM_STONE_PICK)==2 and debris(gg),"guest wear once, adjacent intact, no loot and debris")
	check(host.save_now(),"LAN save")
	var result:Dictionary=STORE.load_recovery(prefix+"_host.json",false,1,0)
	var edits:Dictionary={}
	for row:Array in result.get("data",{}).get("edits",[]):edits[Vector3i(int(row[0]),int(row[1]),int(row[2]))]=int(row[3])
	check(result.get("ok",false) and edits.get(A,-1)==0 and edits.get(B,-1)==0 and edits.get(C,-1)==47,"LAN persisted exact three cells")
	guest.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	guest.game.queue_free();host.game.queue_free();await process_frame
	print("GLASS SHATTER ERRORS ",errors)
	quit(1 if errors else 0)
