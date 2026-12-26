extends SceneTree
const STORE=preload("res://lan_store.gd")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if ok: return true
	printerr("QDROP SOLO FAIL: "+why)
	quit(1)
	return false
func run() -> void:
	var g=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	var p: Vector3i=Vector3i(g.player.position.floor())+Vector3i(4,0,4)
	p.y=18
	for x in range(-2,4):
		g.changes[p+Vector3i(x,-1,0)]=2
		g.changes[p+Vector3i(x,0,0)]=0
	g.player.position=Vector3(p)+Vector3(0,3,0)
	for id in g.apple_drops.keys(): g.remove_drop(id)
	g.change_stock(2,3-g.stock(2))
	g.assign_slot(1,2)
	g.selected=1
	if not check(g.drop_selected() and g.stock(2)==2,"Q actual single debit"): return
	var qid: int=g.next_apple_id-1
	g.player.position=g.apple_drops[qid]
	g.update_apples(.3)
	if not check(g.apple_drops.has(qid) and g.stock(2)==2,"pickup delay"): return
	g.remove_drop(qid)
	g.player.position=Vector3(p)+Vector3(0,3,0)
	for i in range(66):
		g.drop_item(p+Vector3i(i%2,0,0),2)
	g.update_apples(.2)
	var sum:=0
	for id in g.apple_drops:
		var amount: int=g.drop_amount(id)
		sum+=amount
		if not check(amount<=64,"stack cap"): return
	if not check(sum==66 and g.apple_drops.size()==2,"neighbor magnet grouping, exact 66"): return
	for id in g.apple_drops.keys(): g.remove_drop(id)
	for uses in [7,7,11]:
		g.drop_item(p,17)
		g.drop_club_durability[g.next_apple_id-1]=uses
	g.update_apples(.2)
	var result: Dictionary={}
	for id in g.apple_drops: result[g.drop_club_durability[id]]=g.drop_amount(id)
	if not check(result=={7:2,11:1},"different durability never groups"): return
	print("QDROP SOLO OK")
	quit()
