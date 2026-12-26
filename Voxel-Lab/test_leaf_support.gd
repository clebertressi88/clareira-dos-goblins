extends SceneTree
func _initialize() -> void: run.call_deferred()
func fail(reason: String) -> void:
	printerr("LEAF SUPPORT FAIL: "+reason)
	quit(1)
func run() -> void:
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var a:=Vector2i(100,100)
	var b:=Vector2i(102,100)
	var at:=Vector3i(100,12,100)
	var bt:=Vector3i(102,12,100)
	var shared:=Vector3i(101,12,100)
	var unsupported:=Vector3i(99,12,100)
	var placed:=Vector3i(100,13,100)
	# Test an overlapping natural canopy and a manually placed block.
	game.tree_records[a]={"trunks":[at],"leaves":[shared,unsupported,placed]}
	game.tree_records[b]={"trunks":[bt],"leaves":[]}
	game.trunk_tree_owner[at]=a
	game.trunk_tree_owner[bt]=b
	game.leaf_tree_owner[shared]=a
	game.leaf_tree_owner[unsupported]=a
	game.leaf_tree_owner[placed]=a
	game.feature_blocks[at]=5
	game.feature_blocks[bt]=5
	game.feature_blocks[shared]=6
	game.feature_blocks[unsupported]=6
	game.feature_blocks[placed]=6
	game.changes[placed]=6
	game.changes[at]=0
	game.decay_queue.clear()
	game.decay_marked.clear()
	game.decay_groups.clear()
	game.decay_order.clear()
	game.decay_cursor=0
	game.decay_clock=0.0
	game.lan_queue_tree_decay_after_edit(at)
	if game.lan_next_leaf_decay(.65)!=null:
		fail("decay too fast"); return
	if game.lan_next_leaf_decay(.7)!=null or game.block_at(shared)!=6:
		fail("living adjacent trunk failed to protect overlapping canopy"); return
	var cell: Variant=game.lan_next_leaf_decay(1.4)
	if cell!=unsupported:
		fail("unsupported natural leaf was not eligible"); return
	game.changes[unsupported]=0
	if game.lan_next_leaf_decay(1.4)!=null or game.block_at(placed)!=6:
		fail("manually edited foliage was eligible"); return
	game.changes[bt]=0
	game.lan_queue_tree_decay_after_edit(bt)
	if game.lan_next_leaf_decay(1.4)!=shared:
		fail("shared canopy not reconsidered after final live trunk cut"); return
	print("LEAF SUPPORT OK: adjacent trunk protection, placed leaves preserved, 1.3s cadence, final shared canopy eligible")
	quit(0)
