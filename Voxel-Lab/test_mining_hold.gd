extends SceneTree

# Observe local requests without ever pretending to be an authoritative server.
# The existing test_lan.gd covers actual ENet ticket timing and wear validation.
class RecordingLan:
	extends Node
	var begins: Array=[]
	var finishes: Array=[]
	var cancels: int=0
	var ready_for_play:=true
	var hosting:=false
	var local_mining_allowed:=true
	func request_mining_begin(cell: Vector3i,tool: int) -> void: begins.append([cell,tool])
	func request_mining_finish(cell: Vector3i,tool: int) -> void: finishes.append([cell,tool])
	func request_mining_cancel() -> void: cancels+=1

func _initialize() -> void: run.call_deferred()

func check(good: bool,reason: String) -> bool:
	if good: return true
	printerr("MINING HOLD FAIL: "+reason)
	quit(1)
	return false

func settle() -> void:
	await physics_frame
	await physics_frame
	await process_frame

func hit_cell(hit: Dictionary) -> Vector3i:
	if hit.is_empty(): return Vector3i(999,-999,999)
	var p: Vector3=hit.position-hit.normal*.015
	return Vector3i(floori(p.x),floori(p.y),floori(p.z))

func wood_drops(game: Node) -> int:
	var count:=0
	for id: int in game.apple_drops:
		if game.drop_kinds.get(id)==game.WOOD: count+=game.drop_amount(id)
	return count

func run() -> void:
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await settle()
	var first:=Vector3i(2,19,2)
	var second:=Vector3i(2,19,1)
	var third:=Vector3i(2,19,0)
	for p in [first,second,third]: game.changes[p]=game.WOOD
	game.build_sector(game.sector_at(first))
	game.player.position=Vector3(2.5,18,4.5)
	game.player.rotation=Vector3.ZERO
	game.camera.rotation=Vector3.ZERO
	game.grant_tool(game.ITEM_STONE_AXE,1)
	game.assign_slot(1,game.ITEM_STONE_AXE)
	game.selected=1
	await settle()
	var wood:int=game.stock(game.WOOD)
	var ground_wood:=wood_drops(game)
	var hit:Dictionary=game.mining_ray()
	if not check(hit_cell(hit)==first,"real scene ray targets the first wood block"): return
	if not check(game.start_mining(first),"first block click begins"): return
	game.step_mining_hold(.25,true,hit)
	if not check(game.block_at(first)==game.AIR and game.stock(game.WOOD)==wood and wood_drops(game)==ground_wood+1 and game.stock(game.ITEM_STONE_AXE)==0 and game.mining_hold_active and game.mining_kind==game.AIR,"first block dropped once, last axe use broke, hold remains active"): return
	await settle()
	hit=game.mining_ray()
	if not check(hit_cell(hit)==second,"real ray advances to second wood"): return
	game.step_mining_hold(.016,true,hit)
	if not check(game.mining_cell==second and game.mining_elapsed==0.0 and is_equal_approx(game.mining_seconds(game.WOOD,game.ITEM_STONE_AXE),3.0),"second block begins fresh with hand after tool break"): return
	game.step_mining_hold(2.99,true,hit)
	if not check(game.block_at(second)==game.WOOD and game.stock(game.WOOD)==wood and wood_drops(game)==ground_wood+1,"new hand timing not inherited or accelerated"): return
	game.step_mining_hold(.02,true,hit)
	if not check(game.block_at(second)==game.AIR and game.stock(game.WOOD)==wood and wood_drops(game)==ground_wood+2,"second block dropped once without second mouse click"): return
	await settle()
	hit=game.mining_ray()
	if not check(hit_cell(hit)==third,"third real ray target"): return
	game.step_mining_hold(.016,false,hit)
	game.step_mining_hold(2.0,true,hit)
	if not check(game.block_at(third)==game.WOOD and not game.mining_hold_active and not game.crack_overlay.visible,"release stops hold; a new click is required"): return
	print("MINING HOLD SOLO OK: real scene ray, two consecutive blocks, tool break fallback, exact drops/stock, release")

	# Repeat the same local input pathway with a recording LAN façade. Delay the
	# authoritative block commit and tool sync separately, just as RPC delivery can.
	game.lan_mode=true
	var receiver:=RecordingLan.new()
	game.add_child(receiver)
	game.lan=receiver
	for p in [first,second,third]: game.changes[p]=game.WOOD
	game.build_sector(game.sector_at(first))
	game.grant_tool(game.ITEM_WOOD_AXE,1)
	# The recording facade does not own inventory RPCs; configure the real local slot first.
	game.lan_mode=false
	game.assign_slot(1,game.ITEM_WOOD_AXE)
	game.lan_mode=true
	await settle()
	hit=game.mining_ray()
	if not check(hit_cell(hit)==first and game.start_mining(first),"LAN first selection"): return
	game.step_mining_hold(.55,true,hit)
	if not check(receiver.begins==[[first,game.ITEM_WOOD_AXE]] and receiver.finishes==[[first,game.ITEM_WOOD_AXE]] and not game.mining_finish_pending.is_empty() and game.block_at(first)==game.WOOD and game.tool_remaining(game.ITEM_WOOD_AXE)==1,"LAN first ticket once; no client-side edit/wear"): return
	for i in range(5): game.step_mining_hold(.1,true,hit)
	if not check(receiver.begins.size()==1 and receiver.finishes.size()==1,"no duplicate begin/finish while host reply pending"): return
	# Host block update can arrive a frame before tool sync.
	game.changes[first]=game.AIR
	game.rebuild_around(first)
	await settle()
	hit=game.mining_ray()
	if not check(hit_cell(hit)==second,"LAN committed block reveals next block"): return
	game.step_mining_hold(.1,true,hit)
	if not check(receiver.begins.size()==1,"wait for wear/broken-tool sync rather than stale axe"): return
	game.lan_apply_tools([])
	game.step_mining_hold(.016,true,hit)
	if not check(receiver.begins==[[first,game.ITEM_WOOD_AXE],[second,0]] and game.mining_elapsed==0.0 and game.mining_finish_pending.is_empty(),"next LAN ticket uses effective bare hand and fresh timer"): return
	game.step_mining_hold(3.0,true,hit)
	if not check(receiver.finishes.size()==1,"second LAN timer retains host duration+safety margin"): return
	game.step_mining_hold(.14,true,hit)
	if not check(receiver.finishes==[[first,game.ITEM_WOOD_AXE],[second,0]],"second finish exactly once"): return
	game.changes[second]=game.AIR
	game.rebuild_around(second)
	await settle()
	hit=game.mining_ray()
	game.step_mining_hold(.016,true,hit)
	if not check(receiver.begins.back()==[third,0] and game.mining_elapsed==0.0,"third ticket begins independently after second commit"): return
	# Changing aim cancels the earlier ticket and resets progress, without carrying time.
	game.step_mining_hold(.20,true,hit)
	var collider: Object=hit.collider
	var different:=Vector3i(3,19,0)
	game.changes[different]=game.WOOD
	game.rebuild_around(different)
	var new_hit: Dictionary={"collider":collider,"position":Vector3(3.5,19.52,1),"normal":Vector3.BACK}
	game.step_mining_hold(.10,true,new_hit)
	if not check(receiver.cancels==1 and receiver.begins.back()==[different,0] and game.mining_elapsed==0.0,"changed target cancels preceding LAN ticket and restarts at zero"): return
	# Combat/crop never become continuous mining operations.
	var peer:=StaticBody3D.new()
	peer.set_meta("lan_peer",2)
	game.add_child(peer)
	game.step_mining_hold(.1,true,{"collider":peer,"position":Vector3.ZERO,"normal":Vector3.BACK})
	if not check(receiver.cancels==2 and game.mining_hold_active and game.mining_kind==game.AIR,"transient player occlusion pauses mining without attack or lost gesture"): return
	game.step_mining_hold(.016,true,new_hit)
	if not check(receiver.begins.back()==[different,0] and game.mining_kind==game.WOOD,"aim returns after occlusion without second mouse click"): return
	game.cancel_mining()
	# Unmineable bedrock is not retried, even while held.
	game.changes[third]=game.BEDROCK
	game.rebuild_around(third)
	await settle()
	if not check(not game.start_mining(third),"bedrock does not arm hold"): return
	var total_begins:=receiver.begins.size()
	for i in range(5): game.step_mining_hold(.1,true,game.mining_ray())
	if not check(receiver.begins.size()==total_begins,"unmineable target never produces repeat tickets"): return
	# Failure/no acknowledgement: one fresh bounded retry, no replay; then aim change resumes.
	game.changes[third]=game.WOOD
	game.rebuild_around(third)
	await settle()
	hit=game.mining_ray()
	if not check(hit_cell(hit)==third and game.start_mining(third),"start timeout test"): return
	game.step_mining_hold(3.14,true,hit)
	var total_finishes:=receiver.finishes.size()
	var retry_begins:=receiver.begins.size()
	game.step_mining_hold(3.01,true,hit)
	if not check(receiver.finishes.size()==total_finishes and game.mining_hold_active and game.mining_finish_pending.is_empty(),"timeout keeps gesture armed, no replay"): return
	game.step_mining_hold(.15,true,hit)
	if not check(receiver.begins.size()==retry_begins,"retry cooldown avoids spam"): return
	game.step_mining_hold(.21,true,hit)
	if not check(receiver.begins.size()==retry_begins+1 and game.mining_elapsed==0.0,"fresh retry begins with zero progress"): return
	game.step_mining_hold(3.14,true,hit)
	if not check(receiver.finishes.size()==total_finishes+1,"retry sends one new finish only after full duration"): return
	game.step_mining_hold(3.01,true,hit)
	for i in range(30): game.step_mining_hold(.6,true,hit)
	if not check(receiver.begins.size()==retry_begins+1 and receiver.finishes.size()==total_finishes+1 and game.mining_hold_active,"second denial blocks same target without network spam"): return
	# A remote player can change terrain while we wait; no matched tool wear
	# means no success debris. A new aim still restarts on the next block.
	new_hit["collider"]=hit.collider
	game.step_mining_hold(.016,true,new_hit)
	if not check(receiver.begins.size()==retry_begins+2 and receiver.begins.back()==[different,0] and game.mining_elapsed==0.0,"new target resumes held mining after denial"): return
	game.cancel_mining()
	# Actual other-peer race shape: block disappears, our valid axe never wears.
	# The existing host race test guarantees only one peer gets the wear/drop.
	game.grant_tool(game.ITEM_WOOD_AXE,2)
	game.changes[third]=game.WOOD
	game.rebuild_around(third)
	await settle()
	hit=game.mining_ray()
	var old_bursts: int=game.mining_debris_serial
	if not check(hit_cell(hit)==third and game.start_mining(third),"start concurrent race scenario"): return
	game.step_mining_hold(.55,true,hit)
	game.changes[third]=game.AIR
	game.rebuild_around(third)
	if not check(game.confirm_mining_finish(3.01)==false and game.mining_hold_active and game.tool_remaining(game.ITEM_WOOD_AXE)==2 and game.mining_debris_serial==old_bursts,"other miner commit without our wear is not our break but keeps hold"): return
	var next_body:=StaticBody3D.new()
	game.add_child(next_body)
	new_hit["collider"]=next_body
	game.step_mining_hold(.36,true,new_hit)
	if not check(receiver.begins.back()==[different,game.ITEM_WOOD_AXE] and game.mining_elapsed==0.0,"race recovery begins fresh target with unchanged usable axe"): return
	game.cancel_mining()
	game.lan_mode=false
	game.lan=null
	print("MINING HOLD LAN OK: consecutive distinct tickets, split authoritative commit/sync, fallback, release/target cancellation, transient occlusion, bounded fresh retry and new target recovery")
	quit(0)
