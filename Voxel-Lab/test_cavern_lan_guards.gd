extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const DISCOVERY=preload("res://lan_discovery.gd")
const V4=preload("res://biome_transition_prototype.gd")

class GuardWorld:
	extends Node
	var generation:=0
	var changes: Dictionary={}
	var prepared:=0
	func lan_prepare_generation(value: int) -> bool:
		if generation!=0: return generation==value
		generation=value
		prepared+=1
		return true
	func ensure_dynamic_tree(_key: Vector2i) -> void: pass
	func sector_at(_cell: Vector3i) -> Vector2i: return Vector2i.ZERO

func _initialize() -> void: run.call_deferred()

func check(ok: bool,reason: String) -> bool:
	if ok: return true
	printerr("CAVERN LAN GUARD FAIL: "+reason)
	quit(1)
	return false

func new_receiver() -> Array:
	var l:=LAN.new()
	var g:=GuardWorld.new()
	root.add_child(g)
	root.add_child(l)
	l.game=g
	l.set_process(false)
	return [l,g]

func run() -> void:
	var first:=new_receiver()
	var l: Node=first[0]
	var g: Node=first[1]
	var cell:=Vector3i(5,5,5)
	var world_id:=STORE.token()
	l._snapshot([[cell,3,-1]])
	l._snapshot_end(false,{},0.0)
	if not check(g.changes.is_empty() and not l.ready_for_play and g.generation==0,"no snapshot edits or ready before descriptor"): return
	l._snapshot_begin(5,world_id)
	l._snapshot_begin(2,world_id)
	l._snapshot([[cell,3,-1]])
	if not check(l.terrain_descriptor_rejected and not l.terrain_descriptor_received and g.generation==0 and g.changes.is_empty(),"unknown generation rejected; cannot relock same session"): return
	var second:=new_receiver()
	l=second[0]
	g=second[1]
	l._snapshot_begin(2,world_id)
	if not check(g.prepared==1 and g.generation==2 and l.world_id==world_id and l.terrain_descriptor_received,"valid authoritative descriptor locks once"): return
	l._snapshot([[cell,3,-1]])
	if not check(g.changes.get(cell)==3,"valid descriptor permits snapshot"): return
	l._snapshot_begin(1,STORE.token())
	l._snapshot([[cell,5,-1]])
	if not check(l.terrain_descriptor_rejected and g.generation==2 and g.prepared==1 and g.changes[cell]==3 and not l.ready_for_play,"duplicate descriptor cannot switch terrain or permit further edits"): return
	var wrong_seed:=new_receiver()
	l=wrong_seed[0]; g=wrong_seed[1]
	l._snapshot_begin(4,world_id,V4.SEED+1)
	if not check(l.terrain_descriptor_rejected and g.prepared==0 and not l.terrain_descriptor_received,"wrong profile4 seed rejected before terrain"): return
	var valid_seed:=new_receiver()
	l=valid_seed[0]; g=valid_seed[1]
	l._snapshot_begin(4,world_id,V4.SEED)
	if not check(l.terrain_descriptor_received and l.terrain_seed==V4.SEED and g.generation==4 and g.prepared==1,"seed and profile4 descriptor lock together"): return
	# Discovery labels are only hints; unknown generation advertisements are ignored.
	var discovery:=DISCOVERY.new()
	root.add_child(discovery)
	var info: Dictionary={"app":DISCOVERY.MARKER,"protocol":DISCOVERY.PROTOCOL,"port":DISCOVERY.GAME_PORT,"address":"192.168.1.10","pvp":false,"players":1,"capacity":8}
	info["terrain_generation"]=5
	if not check(not discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",1),"unknown broadcast generation ignored"): return
	info["terrain_generation"]=2
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",2) and discovery.list_hosts()[0]["terrain_generation"]==2,"valid discovery label propagated"): return
	info.erase("terrain_generation")
	if not check(discovery.ingest(JSON.stringify(info).to_utf8_buffer(),"192.168.1.10",3) and discovery.list_hosts()[0]["terrain_generation"]==1,"legacy discovery label defaults to 1"): return
	# UI default remains classic each time the player opens the host menu.
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	if not check(game.lan_world_choice.get_selected_id()==1 and game.lan_world_choice.item_count==4,"old map remains default, v2 explicit selection only"): return
	game.lan_world_choice.select(1)
	if not check(game.lan_world_choice.get_selected_id()==2,"v2 menu choice available"): return
	game.lan_world_choice.select(2)
	if not check(game.lan_world_choice.get_selected_id()==3,"new biome choice available"): return
	game.lan_world_choice.select(3)
	if not check(game.lan_world_choice.get_selected_id()==4 and "vilas naturais" in game.lan_world_choice.get_item_text(3),"profile4 explicit menu choice"): return
	game.show_lan_menu(true)
	if not check(game.lan_world_choice.get_selected_id()==1,"reopening host always defaults to current classic map"): return
	print("CAVERN LAN GUARDS OK: descriptor required, unknown/duplicate version fail-closed, informational discovery, explicit menu choice")
	quit(0)
