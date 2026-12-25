extends SceneTree
const STORE=preload("res://solo_store.gd")

func _initialize() -> void: run.call_deferred()

func check(good: bool,reason: String) -> bool:
	if good: return true
	printerr("CAVERN V2 ENTRY FAIL: "+reason)
	quit(1)
	return false

func run() -> void:
	if not check("--cavernas-v2" in OS.get_cmdline_user_args(),"must launch with the actual pilot CLI arg"): return
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	if not check(game.terrain_generation==2 and game.active_save_path()==game.CAVERN_V2_SAVE_PATH and not game.lan_mode and not game.world_biomes and game.hud.text.contains("Cavernas naturais v2"),"real pilot CLI selects separate world and labels it"): return
	var cell:=Vector3i(-182,-10,21)
	var original: int=game.solid_at(cell)
	var edit:=Vector3i(-183,19,21)
	game.changes[edit]=game.WOOD
	if not check(game.save_lab(),"pilot save writes"): return
	var path:String=game.active_save_path()
	var data: Dictionary=STORE.recover(path,false,2).get("data",{})
	if not check(data.get("terrain_generation",0)==2 and not FileAccess.file_exists(game.SAVE_PATH) and not FileAccess.file_exists(game.BIOMES_SAVE_PATH),"marked pilot save only, no legacy files touched"): return
	game.changes.erase(edit)
	game.load_lab(true)
	if not check(game.solid_at(edit)==game.WOOD and game.solid_at(cell)==original and game.terrain_generation==2,"explicit pilot reload preserves edits and exact terrain"): return
	print("CAVERN V2 ENTRY OK: actual launch arg, isolated save, edit and terrain reproduced at screenshot coordinate (",cell," kind=",original,")")
	quit(0)
