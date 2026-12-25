extends SceneTree
const STORE=preload("res://solo_store.gd")
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if ok:return true
	printerr("TIME SOLO FAIL: "+msg);quit(1);return false
func run()->void:
	var g=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.day_clock=1400.0
	var e:=InputEventKey.new()
	e.keycode=KEY_T
	e.physical_keycode=KEY_T
	e.pressed=true
	g._unhandled_input(e)
	if not check(g.command_open and "/noite" in g.command_hint.text,"T help"):return
	g.submit_command("/dia")
	if not check(g.day_clock==0.0 and g.day_label()=="Dia 06:00" and g.hit_text=="Amanheceu! 06:00" and not g.command_open,"dawn"):return
	if not check(g.execute_command("/NOITE")=="" and g.day_clock==1200.0 and g.day_label()=="Noite 18:00","night case insensitive"):return
	if not check(g.execute_command("/dia 7")!="" and g.day_clock==1200.0,"argument refusal"):return
	var path:String=g.active_save_path()
	var saved:Dictionary=STORE.recover(path,false,1).get("data",{})
	if not check(float(saved.get("day_clock",-1))==1200.0,"immediate save"):return
	g.queue_free()
	await process_frame
	var restored=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(restored)
	restored.set_physics_process(false)
	restored.load_lab(true)
	if not check(restored.day_clock==1200.0 and restored.DAY_SECONDS==1200.0 and restored.NIGHT_SECONDS==400.0,"saved clock and duration"):return
	print("TIME COMMAND SOLO OK")
	quit()
