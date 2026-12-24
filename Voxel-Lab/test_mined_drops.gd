extends SceneTree
const SOLO=preload("res://solo_store.gd")
func _initialize() -> void: run.call_deferred()
func fail(reason: String) -> void:
	printerr("MINED DROP FAIL: "+reason)
	quit(1)
func run() -> void:
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var cell:=Vector3i(2,int(game.height_at(2,0))+1,0)
	game.changes[cell]=game.WOOD
	game.player.position=Vector3(cell)+Vector3(3.5,0,.5)
	var previous: int=game.stock(game.WOOD)
	var id: int=game.next_apple_id
	if game.player_dig_block(cell)!=game.WOOD or game.stock(game.WOOD)!=previous or game.drop_kinds.get(id)!=game.WOOD or game.block_at(cell)!=game.AIR:
		fail("player mining did not leave one material without instant credit"); return
	game.update_apples(.2)
	if not game.apple_nodes.has(id) or game.apple_nodes[id].mesh==null or game.stock(game.WOOD)!=previous:
		fail("no real visible mined wood or incorrect automatic stock"); return
	game.player.position=game.apple_drops[id]
	game.update_apples(.55)
	if game.stock(game.WOOD)!=previous+1 or game.apple_drops.has(id):
		fail("walking near material did not collect exactly one"); return
	game.update_apples(.3)
	if game.stock(game.WOOD)!=previous+1:
		fail("material collected twice"); return
	# Mined structures also drop their inventory item rather than returning it.
	game.changes[cell]=game.TORCH
	game.lan_update_torch_cell(cell,game.TORCH)
	game.advance_torches(.8)
	previous=game.stock(game.TORCH)
	id=game.next_apple_id
	if game.player_dig_block(cell)!=game.TORCH or game.stock(game.TORCH)!=previous or game.drop_kinds.get(id)!=game.TORCH or game.torch_lights.has(cell):
		fail("broken torch did not drop item/remove light"); return
	# Persist a mined ground drop using the existing solo save format.
	if not game.save_lab():
		fail("could not save mined loot"); return
	var saved:=SOLO.read_valid(game.active_save_path(),false)
	var saved_match:=false
	for row in saved.get("apples",[]):
		if int(row[0])==id and int(row[4])==game.TORCH and float(row[9])>0.0: saved_match=true
	if not saved_match:
		fail("mined material absent from saved ground items"); return
	# Full tree felling retains timber exactly, without credit at the base.
	game.player.position=Vector3(0,20,0)
	var tree: Dictionary=game.tree_records[Vector2i(8,6)]
	var stems: Array=tree["trunks"]
	var timber_before: int=game.stock(game.WOOD)
	var drops_before:=0
	for did: int in game.apple_drops:
		if game.drop_kinds[did]==game.WOOD: drops_before+=game.drop_amount(did)
	if game.player_dig_block(stems[0])!=game.WOOD or game.stock(game.WOOD)!=timber_before:
		fail("tree cutting unexpectedly credited inventory"); return
	var wood_drop_total:=0
	for did: int in game.apple_drops:
		if game.drop_kinds[did]==game.WOOD: wood_drop_total+=game.drop_amount(did)
	if wood_drop_total-drops_before!=stems.size():
		fail("tree did not drop every cut trunk exactly once"); return
	game.advance_falling_trees(1.0)
	game.update_apples(5.0)
	var grouped:=0
	for did: int in game.apple_drops:
		if game.drop_kinds[did]==game.WOOD: grouped+=game.drop_amount(did)
	if grouped!=wood_drop_total:
		fail("grouping lost or duplicated wood"); return
	game.update_apples(300.0)
	if not game.apple_drops.is_empty():
		fail("five-minute expiration did not clean ground items"); return
	print("MINED DROP OK: visible material, delayed pickup once, torch item, solo save, full timber, grouping and five-minute despawn")
	quit(0)
