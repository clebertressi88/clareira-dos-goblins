extends SceneTree
const RULES=preload("res://hunger_rules.gd")
func _initialize()->void: run.call_deferred()
func check(ok:bool,why:String)->bool:
	if ok:return true
	printerr("SOLO REGEN FAIL: "+why); quit(1); return false
func run()->void:
	var g=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.health=100
	g.hunger=70.0
	g.apple_count=2
	g.apply_damage(40,"Teste")
	if not check(g.eat_apple() and g.health==60 and g.hunger==95.0 and g.apple_count==1,"apple feeds only, exact spend"):return
	g.advance_survival(4.0,false,false,false)
	if not check(g.health==60,"four-second damage cooldown"):return
	g.advance_survival(1.0,false,false,false)
	if not check(g.health==62 and absf(g.hunger-94.22)<.02,"2 HP gradual and cost"):return
	g.advance_survival(1.0,false,false,false)
	if not check(g.health==64,"second tick, not instant"):return
	g.hunger=100.0
	if not check(not g.eat_apple() and g.apple_count==1 and g.health==64,"full hunger refuses waste"):return
	g.advance_survival(2.0,true,false,false)
	if not check(g.health==64,"submerged not healed"):return
	g.oxygen=100.0
	g.advance_survival(10.0,false,false,false,true)
	if not check(g.health==64,"embedded head not healed"):return
	g.advance_survival(5.0,false,false,false)
	if not check(g.health==66,"safe recovery resumes"):return
	g.apply_damage(10,"Golpe de jogador")
	g.hunger=80.0
	g.advance_survival(10.0,false,false,false)
	if not check(g.health==56,"below threshold no healing"):return
	g.hunger=0.0
	g.advance_survival(5.0,false,false,false)
	if not check(g.health==51,"starvation preserved"):return
	g.hunger=100.0
	g.health=99
	g.regeneration_timer=0.0
	g.advance_survival(1.0,false,false,false)
	if not check(g.health==100 and absf(g.hunger-99.694)<.01,"partial final heal exact cost and cap"):return
	print("SOLO REGEN OK")
	quit()
