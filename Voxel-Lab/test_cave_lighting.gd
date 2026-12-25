extends SceneTree
func _initialize() -> void: run.call_deferred()
func fail(reason: String) -> void:
	printerr("CAVE LIGHT FAIL: "+reason)
	quit(1)

# Find an actual walkable point under a canopy, not inside a trunk or leaf.
func canopy_point(game: Node, owner: Vector2i) -> Vector3:
	var record: Dictionary=game.tree_records.get(owner,{})
	for leaf: Vector3i in record.get("leaves",[]):
		var top: int=game.height_at(leaf.x,leaf.z)
		var head_y:=top+2
		if leaf.y<=head_y or game.solid_at(Vector3i(leaf.x,head_y,leaf.z))!=game.AIR: continue
		var clear:=true
		for y in range(head_y+1,game.MAX_Y+1):
			if game.solid_at(Vector3i(leaf.x,y,leaf.z)) not in [game.AIR,game.LEAVES]: clear=false; break
		if clear: return Vector3(leaf.x+.5,head_y+.52,leaf.z+.5)
	return Vector3.INF

func run() -> void:
	var game: Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var sky_pos:=Vector3(0.5,float(game.height_at(0,0))+2.0,0.5)
	if not is_equal_approx(game.cave_skylight(sky_pos),1.0):
		fail("outdoor light changed"); return
	# Natural canopy, real planted tree canopy, and manually placed leaves should
	# use the same full sky ambient as an open-air player; local shadow geometry
	# still shades the ground. Cave shading must not darken the entire outdoors.
	var natural:=Vector3.INF
	for owner: Vector2i in game.tree_records:
		natural=canopy_point(game,owner)
		if natural.is_finite(): break
	if not natural.is_finite() or game.cave_skylight(natural)<.95:
		fail("natural tree canopy darkened the sky"); return
	game.day_clock=0.0
	game.player.position=natural-Vector3(0,1.52,0)
	game.apply_daylight()
	if game.day_sun.light_energy<.95 or game.day_environment.ambient_light_energy<.70:
		fail("actual outdoor canopy camera darkened the environment"); return
	var planted:=Vector2i(7,25)
	game.add_tree(planted,int(game.height_at(planted.x,planted.y))+1)
	var grown:=canopy_point(game,planted)
	if not grown.is_finite() or game.cave_skylight(grown)<.95:
		fail("planted canopy darkened sky"); return
	var leaf_block:=Vector3i(0,game.MAX_Y-1,0)
	game.change_stock(game.LEAVES,1)
	if not game.place_block(leaf_block,game.LEAVES) or game.cave_skylight(sky_pos)<.95:
		fail("placed leaves darkened sky"); return
	game.lan_mode=true
	game.player.position=natural-Vector3(0,1.52,0)
	game.apply_daylight()
	if game.day_sun.light_energy<.95 or game.day_environment.ambient_light_energy<.70:
		fail("LAN uses dark canopy light"); return
	game.lan_mode=false
	# Crossing an outdoor block-edge overhang used to snap exposure 1.0
	# -> 0.782 (then jump back to 1.0 once the head rose past the edge).
	var edge_open:=Vector3(40.99,12.4,40.5)
	var edge_under:=Vector3(41.01,12.4,40.5)
	game.changes[Vector3i(41,13,40)]=game.STONE
	if game.cave_skylight(edge_open)<.99 or game.cave_skylight(edge_under)<.99:
		fail("outdoor step edge still globally dims daylight"); return
	if game.cave_skylight(Vector3(41.5,12.99,40.5))<.99 or game.cave_skylight(Vector3(41.5,13.01,40.5))<.99:
		fail("vertical climb past block edge flickers"); return
	# Reproduce the reported .77 outdoor narrow dirt/grass strip over X=-12,
	# player Y~1, moving Z=1 -> Z=0. Every covered head has adjacent open sky.
	for x in range(-15,-8):
		game.changes[Vector3i(x,3,0)]=game.GRASS if x%2==0 else game.DIRT
	var strip_outside:=Vector3(-11.5,2.52,1.5)
	var strip_below:=Vector3(-11.5,2.52,.5)
	if game.cave_skylight(strip_outside)<.99 or game.cave_skylight(strip_below)<.99:
		fail("reported narrow outdoor grass strip darkened ambient"); return
	game.player.position=strip_outside-Vector3(0,1.52,0)
	game.day_clock=0.0
	game.apply_daylight()
	var strip_sky:Color=game.day_environment.background_color
	var strip_fog:Color=game.day_environment.fog_light_color
	game.player.position=strip_below-Vector3(0,1.52,0)
	for i in range(40): game.advance_cave_light(.02)
	if game.day_environment.ambient_light_energy<.74 or game.day_sun.light_energy<.99 or not game.day_environment.background_color.is_equal_approx(strip_sky) or not game.day_environment.fog_light_color.is_equal_approx(strip_fog):
		fail("reported grass strip changed global daylight, sky or horizon"); return
	# Crouching/leaning into a stone voxel uses the actual clear head column.
	game.player.position=Vector3(40.9,11.1,40.5)
	game.camera.position=Vector3(.20,1.52,0)
	game.changes[Vector3i(41,12,40)]=game.STONE
	if game.camera_sky_exposure()<.99:
		fail("camera lean inside adjacent block changes ambient"); return
	game.camera.position=Vector3(0,1.52,0)
	# Davi-like above-ground house: doorway with daylight, then an enclosed
	# unlit interior. Keep sky and outdoor haze unchanged as ambience fades.
	for x in range(48,59):
		for z in range(48,59):
			game.changes[Vector3i(x,16,z)]=game.WOOD
			for y in range(12,16):
				if x in [48,58] or z in [48,58]: game.changes[Vector3i(x,y,z)]=game.WOOD
	for y in range(12,16): game.changes[Vector3i(48,y,53)]=game.AIR
	var house_door:=Vector3(47.5,14.5,53.5)
	var house_inside:=Vector3(56.5,14.5,53.5)
	if game.cave_skylight(house_door)<.99 or game.cave_skylight(house_inside)!=0.0:
		fail("house doorway/interior light queries"); return
	game.player.position=house_door-Vector3(0,1.52,0)
	game.apply_daylight()
	var exterior_sky:Color=game.day_environment.background_color
	var exterior_fog:Color=game.day_environment.fog_light_color
	game.player.position=house_inside-Vector3(0,1.52,0)
	game.daylight_update_timer=.24
	game.advance_cave_light(.02)
	if game.day_environment.ambient_light_energy<.60:
		fail("house entry looked like an abrupt nighttime switch"); return
	for i in range(40): game.advance_cave_light(.02)
	if game.day_environment.ambient_light_energy>.05 or not game.day_environment.background_color.is_equal_approx(exterior_sky) or not game.day_environment.fog_light_color.is_equal_approx(exterior_fog):
		fail("unlit house darkened sky/horizon or stayed too bright"); return
	game.player.position=house_door-Vector3(0,1.52,0)
	game.daylight_update_timer=.24
	game.advance_cave_light(.02)
	if game.day_environment.ambient_light_energy>.10:
		fail("house exit flashed immediately"); return
	for i in range(40): game.advance_cave_light(.02)
	if game.day_environment.ambient_light_energy<.74:
		fail("house exit did not recover daylight"); return
	# Dig a deterministic stepped underground tunnel in the actual block world.
	# Only its mouth has a direct view of the sky.
	for x in range(12,25):
		for y in range(-8,-5):
			game.changes[Vector3i(x,y,24)]=game.AIR
	for y in range(-8,game.MAX_Y+1):
		game.changes[Vector3i(12,y,24)]=game.AIR
	var entrance:=Vector3(12.5,-6.5,24.5)
	var near:=Vector3(14.5,-6.5,24.5)
	var inside:=Vector3(17.5,-6.5,24.5)
	var deep:=Vector3(24.5,-6.5,24.5)
	var f_near: float=game.cave_skylight(near)
	var f_inside: float=game.cave_skylight(inside)
	if not is_equal_approx(game.cave_skylight(entrance),1.0) or not (f_near>.4 and f_near<1.0) or not (f_inside>0.0 and f_inside<f_near) or game.cave_skylight(deep)!=0.0:
		fail("shaft, graded entrance, and dark interior: "+str([f_near,f_inside,game.cave_skylight(deep)])); return
	# Nearby sky beyond a solid wall must not count.
	for y in range(-8,game.MAX_Y+1):
		game.changes[Vector3i(26,y,24)]=game.AIR
	if game.cave_skylight(deep)!=0.0:
		fail("light crossed a blocking rock wall"); return
	# Breaking a vertical opening above the player should immediately restore sky.
	for y in range(-5,game.MAX_Y+1):
		game.changes[Vector3i(24,y,24)]=game.AIR
	if not is_equal_approx(game.cave_skylight(deep),1.0):
		fail("roof opening not respected"); return
	game.changes[Vector3i(24,-5,24)]=game.GLASS
	if not is_equal_approx(game.cave_skylight(deep),1.0):
		fail("transparent skylight blocked"); return
	game.changes[Vector3i(24,-5,24)]=game.STONE
	# Put foliage in the sealed room's ceiling beneath an opaque roof.
	# It must not magically transmit through the overlying stone.
	game.changes[Vector3i(24,-6,24)]=game.LEAVES
	if game.cave_skylight(deep)!=0.0:
		fail("foliage transmitted sky through a solid cave roof"); return
	game.changes[Vector3i(24,-6,24)]=game.AIR
	# Actual camera/environment, preserving original outdoor day and night.
	game.day_clock=0.0
	game.player.position=sky_pos-Vector3(0,1.52,0)
	game.apply_daylight()
	if not is_equal_approx(game.day_sun.light_energy,1.0) or not is_equal_approx(game.day_environment.ambient_light_energy,.75):
		fail("outside daylight parameters changed"); return
	game.day_clock=1300.0
	game.apply_daylight()
	if not is_equal_approx(game.day_environment.ambient_light_energy,lerpf(.18,.75,game.daylight_factor(1300.0))):
		fail("outdoor nighttime parameters changed"); return
	game.day_clock=0.0
	game.player.position=deep-Vector3(0,1.52,0)
	game.apply_daylight()
	if game.day_sun.light_energy>.001 or game.day_environment.ambient_light_energy>.05:
		fail("covered camera remains lit"); return
	# Test a real open -> sealed -> open transition. The exact raw sky query
	# still reaches 0 or 1, but the visible ambient must progress smoothly.
	game.player.position=sky_pos-Vector3(0,1.52,0)
	game.apply_daylight()
	game.player.position=deep-Vector3(0,1.52,0)
	game.daylight_update_timer=.24
	game.advance_cave_light(.02)
	if not (game.day_environment.ambient_light_energy>.60 and game.day_environment.ambient_light_energy<.75 and game.cave_exposure_target==0.0):
		fail("cave entrance changed ambient in one frame"); return
	var last:=float(game.day_environment.ambient_light_energy)
	for i in range(40):
		game.advance_cave_light(.02)
		var current:=float(game.day_environment.ambient_light_energy)
		if current>last+.00001 or last-current>.03:
			fail("non-monotonic or abrupt cave transition"); return
		last=current
	if game.day_environment.ambient_light_energy>.05:
		fail("sealed cave never became dark after transition"); return
	game.lan_mode=true
	game.player.position=sky_pos-Vector3(0,1.52,0)
	game.daylight_update_timer=.24
	game.advance_cave_light(.02)
	if not (game.day_environment.ambient_light_energy>.045 and game.day_environment.ambient_light_energy<.10):
		fail("LAN exit from cave flashed bright in one frame"); return
	for i in range(40): game.advance_cave_light(.02)
	if game.day_environment.ambient_light_energy<.74:
		fail("outdoor LAN daylight never recovered"); return
	game.lan_mode=false
	game.player.position=deep-Vector3(0,1.52,0)
	game.apply_daylight()
	var torch:=Vector3i(22,-8,24)
	game.change_stock(game.TORCH,1)
	if not game.place_block(torch,game.TORCH):
		fail("existing solo torch placement rejected"); return
	game.advance_torches(.8)
	if not game.torch_lights.has(torch):
		fail("torch created no real local light"); return
	var light: OmniLight3D=game.torch_lights[torch]
	if light.light_energy<1.0 or light.omni_range<6.0 or game.day_environment.ambient_light_energy>.05:
		fail("torch fails to illuminate independently of cave ambient"); return
	game.dig_block(torch)
	if game.torch_lights.has(torch) or game.torch_cells.has(torch):
		fail("solo torch light not removed"); return
	# Actual LAN receiver entry point: client receives authoritative edit.
	game.changes[torch]=game.TORCH
	game.lan_update_torch_cell(torch,game.TORCH)
	game.advance_torches(.8)
	if not game.torch_lights.has(torch):
		fail("replicated torch did not produce local light"); return
	game.changes[torch]=game.AIR
	game.lan_update_torch_cell(torch,game.AIR)
	if game.torch_lights.has(torch) or game.torch_cells.has(torch):
		fail("replicated removal left a light"); return
	# Worst-case-ish low ceiling, many reachable cells but no sky within radius.
	for x in range(-30,-18):
		for z in range(-30,-18):
			for y in range(-8,-5):
				game.changes[Vector3i(x,y,z)]=game.AIR
	var chamber:=Vector3(-24.5,-6.5,-24.5)
	if game.cave_skylight(chamber)!=0.0:
		fail("sealed chamber unexpectedly lit"); return
	var started:=Time.get_ticks_usec()
	for i in range(200):
		game.cave_skylight(chamber)
	var avg_usec:=float(Time.get_ticks_usec()-started)/200.0
	print("CAVE LIGHT OK: smooth unlit-house entry/exit, constant sky/horizon, reported narrow grass strip, stable outdoor step/ledge, camera lean, smooth solo/LAN transitions, natural/planted/placed foliage, solo/LAN daylight, unchanged outdoor/day-night, deep open shaft, graded entrance %.2f/%.2f, rock wall/roof/glass, local and replicated torch placement/removal, enclosed ambient %.3f; sealed chamber query average %.0f us at 4 Hz" % [f_near,f_inside,game.day_environment.ambient_light_energy,avg_usec])
	quit(0)
