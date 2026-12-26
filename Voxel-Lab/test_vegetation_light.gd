extends SceneTree
var errors:=0
var fingerprint:Array=[]
func _initialize()->void:run.call_deferred()
func ck(ok:bool,why:String)->void:
	if not ok:errors+=1;printerr("VEGETATION LIGHT FAIL: "+why)
func until(fn:Callable)->bool:
	for i in range(300):
		if fn.call():return true
		await create_timer(.1).timeout
	return fn.call()
func lit(m:StandardMaterial3D)->bool:
	return m.shading_mode==BaseMaterial3D.SHADING_MODE_PER_PIXEL and not m.emission_enabled and m.cull_mode==BaseMaterial3D.CULL_DISABLED and m.vertex_color_use_as_albedo and m.metallic_specular==0.0 and m.roughness==1.0
func mesh_check(mesh:ArrayMesh,label:String)->void:
	var a:Array=mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
	fingerprint.append([positions,colors])
	var norms:Variant=a[Mesh.ARRAY_NORMAL]
	ck(mesh.get_surface_count()==1 and colors.size()==positions.size(),"same single colored surface "+label)
	if not norms is PackedVector3Array:
		ck(false,"missing normals "+label);return
	ck(norms.size()==positions.size(),"normal count "+label)
	for n:Vector3 in norms:
		if not n.is_finite() or n.length()<.8:
			ck(false,"invalid normal "+label);break
func run()->void:
	Engine.max_fps=60
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	if g.lan_mode:
		if g.lan.hosting:
			var ready:=FileAccess.open("res://.godot/vegetation-light-ready",FileAccess.WRITE)
			ready.store_string("ready");ready.close()
		ck(await until(func():return g.lan.ready_for_play and (g.lan.participants.size()==2 if g.lan.hosting else g.lan.avatars.has(1))),"real LAN admission")
	ck(g.terrain_generation==1,"normal map")
	for m:StandardMaterial3D in [g.grass_tuft_material,g.crop_material,g.sprout_material]:ck(lit(m),"plant uses actual non-emissive lit material")
	var e:Environment=g.day_environment
	g.day_clock=0.0;g._render_daylight(1.0)
	var day:float=e.ambient_light_energy
	g.day_clock=g.DAY_SECONDS+.5;g._render_daylight(1.0)
	var night:float=e.ambient_light_energy
	g._render_daylight(0.0)
	ck(is_equal_approx(day,.75) and night<day*.4 and is_equal_approx(e.ambient_light_energy,.045),"day/night/cavern unchanged")
	for group:Array in [g.carrot_stage_meshes,g.potato_stage_meshes,g.wheat_stage_meshes]:
		for mesh:ArrayMesh in group:mesh_check(mesh,"crop")
	mesh_check(g.sprout_mesh,"sapling")
	var grass:MeshInstance3D
	var keys:Array=g.chunks.keys();keys.sort()
	for key:Vector2i in keys:
		var tuft:Node=g.chunks[key].get_node_or_null("GrassTufts")
		if tuft!=null:
			grass=tuft.get_child(0);break
	ck(is_instance_valid(grass),"real loaded grass tuft")
	if is_instance_valid(grass):
		ck(lit(grass.material_override),"grass node lit")
		mesh_check(grass.mesh,"grass")
	var cell:=Vector3i(2,12,2)
	for i:int in range(3):
		var p:=cell+Vector3i(i,0,0)
		g.crop_growth[p]=0.0;g.crop_kinds[p]=[g.ITEM_SEED,g.ITEM_WHEAT_SEED,g.ITEM_POTATO_SEED][i]
	g.lan_render_crops()
	for i:int in range(3):
		var p:=cell+Vector3i(i,0,0)
		ck(g.crop_nodes.has(p) and lit(g.crop_nodes[p].material_override),"actual crop node lit")
	for i:int in range(3):
		var p:=cell+Vector3i(i,0,2)
		g.sapling_species[p]=i;g.ensure_sapling_node(p)
		ck(lit(g.sapling_nodes[p].material_override),"all three species sapling node lit")
	var torch_cell:=Vector3i(2,12,1)
	g.player.position=Vector3(torch_cell)+Vector3(.5,1.0,.5)
	g.lan_update_torch_cell(torch_cell,g.TORCH)
	g.advance_torches(.75)
	ck(g.torch_lights.has(torch_cell) and g.torch_lights[torch_cell] is OmniLight3D and is_equal_approx(g.torch_lights[torch_cell].light_energy,1.35) and is_equal_approx(g.torch_lights[torch_cell].omni_range,7.0),"actual local torch emits original light")
	g._make_furnace_fire_material()
	ck(g.lava_material.shader.code.contains("EMISSION=") and g.furnace_fire_material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"intentional lava and fire unchanged")
	print("VEGETATION GEOMETRY fingerprint=",hash(fingerprint)," meshes=",fingerprint.size())
	print("VEGETATION LIGHT errors=",errors," day=",day," night=",night," cave=",e.ambient_light_energy," role=",("host" if g.lan_mode and g.lan.hosting else ("guest" if g.lan_mode else "solo")))
	if g.lan_mode:
		if g.lan.hosting:await create_timer(2.0).timeout
		else:await create_timer(.6).timeout
		g.leave_lan_session(false)
		await create_timer(.5).timeout
	quit(0 if errors==0 else 1)
