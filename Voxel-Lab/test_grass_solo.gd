extends SceneTree
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if ok:return true
	printerr("SOLO GRASS FAIL: "+msg); quit(1); return false
func run()->void:
	var g=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var p:=Vector3i(2,18,2)
	var q:=p+Vector3i.RIGHT
	g.changes[p]=1
	g.changes[q]=2
	g.changes[q+Vector3i.UP*3]=3
	g.grass_after_edit(q)
	if not check(not g.can_spread_grass(q),"no growth under roof"):return
	g.changes[q+Vector3i.UP*3]=0
	g.grass_after_edit(q+Vector3i.UP*3)
	g.advance_grass(1.0)
	if not check(g.solid_at(q)==2,"preserve slow timing"):return
	g.advance_grass(2.1)
	if not check(g.solid_at(q)==1,"roof removal opens sky and propagates"):return
	g.changes[q+Vector3i.UP]=3
	g.grass_after_edit(q+Vector3i.UP)
	if not check(g.solid_at(q)==2,"covered grass returns to dirt"):return
	print("SOLO GRASS OK")
	quit()
