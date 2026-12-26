extends SceneTree

class RecordingLan:
	extends Node
	var finishes:=0
	var ready_for_play:=true
	var hosting:=false
	var local_mining_allowed:=true
	var status:="Test"
	func request_mining_begin(_cell: Vector3i,_tool: int) -> void: pass
	func request_mining_cancel() -> void: pass
	func request_mining_finish(_cell: Vector3i,_tool: int) -> void: finishes+=1

func _initialize() -> void: run.call_deferred()

func check(good: bool,reason: String) -> bool:
	if good: return true
	printerr("MINING DEBRIS FAIL: "+reason)
	quit(1)
	return false

func settle() -> void:
	await physics_frame
	await physics_frame
	await process_frame

func active_particles(game: Node) -> int:
	var total:=0
	for group in game.mining_debris_groups: total+=group["particles"].size()
	return total

func run() -> void:
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await settle()
	if not check(game.mining_debris_nodes.size()==3 and active_particles(game)==0,"three preallocated render-only pools start empty"): return
	for node in game.mining_debris_nodes:
		if not check(not node.visible and node.multimesh.instance_count==18 and node.get_child_count()==0 and node.multimesh.mesh.get_surface_count()==1,"fixed capacity and one draw surface per pool, no collision"): return
	var cell:=Vector3i(2,19,1)
	game.changes[cell]=game.WOOD
	game.build_sector(game.sector_at(cell))
	game.player.position=Vector3(2.5,18,4.5)
	game.player.rotation=Vector3.ZERO
	game.camera.rotation=Vector3.ZERO
	game.grant_tool(game.ITEM_WOOD_AXE,4)
	game.assign_slot(1,game.ITEM_WOOD_AXE)
	game.selected=1
	await settle()
	var hit: Dictionary=game.mining_ray()
	if not check(not hit.is_empty() and game.start_mining(cell),"real scene hit and mining start"): return
	game.step_mining_hold(.13,true,hit)
	game.step_mining_hold(.1,false,hit)
	if not check(game.mining_debris_serial==0 and active_particles(game)==0 and game.block_at(cell)==game.WOOD,"cancelled mining emits no debris"): return
	game.start_mining(cell)
	game.step_mining_hold(.43,true,hit)
	if not check(game.block_at(cell)==game.AIR and game.tool_remaining(game.ITEM_WOOD_AXE)==3 and game.mining_debris_serial==1 and active_particles(game)==9,"successful solo dig triggers one burst and exactly one tool wear"): return
	var node: MultiMeshInstance3D=game.mining_debris_nodes[0]
	var part: Dictionary=game.mining_debris_groups[0]["particles"][0]
	var old_pos: Vector3=part["position"]
	if not check(node.visible and node.multimesh.visible_instance_count==9 and node.multimesh.mesh==game.dropped_block_meshes[game.WOOD] and node.material_override==game.material and float(part["size"])*.32<.13 and float(part["life"])<=.48,"tiny wood fragments use the original texture and short lifetime"): return
	game.advance_mining_debris(.10)
	if not check(Vector3(part["position"]).distance_to(old_pos)>.005,"fragments actually move"): return
	game.advance_mining_debris(.5)
	if not check(active_particles(game)==0 and not node.visible and node.multimesh.visible_instance_count==0,"debris expires, disappears and returns to reusable pool"): return

	var receiver:=RecordingLan.new()
	game.add_child(receiver)
	game.lan=receiver
	game.lan_mode=true
	game.changes[cell]=game.WOOD
	game.build_sector(game.sector_at(cell))
	await settle()
	hit=game.mining_ray()
	game.start_mining(cell)
	game.step_mining_hold(.55,true,hit)
	if not check(receiver.finishes==1 and game.mining_debris_serial==1 and game.block_at(cell)==game.WOOD,"LAN request itself does not emit"): return
	game.step_mining_hold(.1,true,hit)
	if not check(game.mining_debris_serial==1,"while host reply pending no premature burst"): return
	game.changes[cell]=game.AIR # simulate delivery of authoritative block removal before wear sync
	if not check(not game.confirm_mining_finish(.1) and game.mining_debris_serial==1,"block commit alone must not precede required tool confirmation"): return
	game.lan_apply_tools([[game.ITEM_WOOD_AXE,[2]]])
	if not check(game.confirm_mining_finish(.1) and game.mining_debris_serial==2 and active_particles(game)==9,"confirmed host break and tool sync emit exactly once"): return
	game.confirm_mining_finish(.1)
	if not check(game.mining_debris_serial==2,"confirmed reply cannot replay burst"): return
	game.cancel_mining()
	game.changes[cell]=game.WOOD
	game.build_sector(game.sector_at(cell))
	await settle()
	game.start_mining(cell)
	game.step_mining_hold(.55,true,game.mining_ray())
	if not check(receiver.finishes==2,"second LAN request submitted"): return
	game.confirm_mining_finish(3.01)
	if not check(game.mining_debris_serial==2 and game.block_at(cell)==game.WOOD and game.mining_hold_active and game.mining_finish_pending.is_empty(),"denied/timed-out mining does not emit or replay"): return
	game.lan_mode=false
	game.lan=null
	# Stress rapid alternating materials: caps are strict and previous nodes recycled.
	var count: int=game.mining_debris_serial
	for i in range(48):
		game.emit_mining_debris(cell,[game.WOOD,game.STONE,game.DIRT,game.LEAVES,game.SAND,game.GLASS][i%6])
	if not check(game.mining_debris_serial==count+48 and active_particles(game)<=54 and game.mining_debris_nodes.size()==3,"rapid bursts remain bounded and create no additional scene nodes"): return
	for group in game.mining_debris_groups:
		if not check(group["particles"].size()<=18,"pool cap"): return
	game.advance_mining_debris(.49)
	if not check(active_particles(game)==0,"all burst fragments expire under half a second"): return
	print("MINING DEBRIS OK: solo success only, LAN authoritative confirmation only, textured noncollectible fragments, three pools/54 max, motion and expiration")
	quit(0)
