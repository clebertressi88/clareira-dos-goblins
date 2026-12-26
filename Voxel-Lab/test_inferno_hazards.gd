extends SceneTree
const M=preload("res://inferno_mobs.gd")
const SEEDS=preload("res://world_seeds.gd")
var checks:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,s:String)->bool:
	if not ok:printerr("INFERNO HAZARDS FAIL: "+s);quit(1)
	else:checks+=1;print("INFERNO HAZARDS PASS: "+s)
	return ok
func run()->void:
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	var g:Node=current_scene
	g.set_physics_process(false)
	var m:Node=g.mob_manager
	if not ck(g.terrain_generation==11,"native inferno world"):return
	var cell:=Vector3i.ZERO
	for x:int in range(-70,71):
		for z:int in range(-70,71):
			if g.inferno_lava_cell(Vector3i(x,-3,z)) and (cell==Vector3i.ZERO or Vector2(x,z).length()<Vector2(cell.x,cell.z).length()):cell=Vector3i(x,-3,z)
	if not ck(cell!=Vector3i.ZERO,"natural lava basin"):return
	var pos:=Vector3(cell)+Vector3(.5,.2,.5)
	g.player.position=pos;g.ensure_near(pos)
	g.build_lava_sector(g.sector_at(cell))
	await physics_frame
	if not ck(g.block_at(cell)==100 and g.solid_at(cell)==0 and g.in_lava(pos) and not g.in_water(pos),"distinct non-solid liquid"):return
	if not ck(g.lava_contact(pos) and not g.lava_contact(pos+Vector3.UP*2),"real contact and clearance"):return
	if not ck(g.lava_meshes.has(g.sector_at(cell)) and g.lava_meshes[g.sector_at(cell)].mesh.get_surface_count()>0,"natural lava geometry"):return
	var query:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*3,pos-Vector3.UP*10,1,[g.player.get_rid()])
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(query)
	if not ck(not hit.is_empty() and hit.position.y<=-3.0,"physics ray passes liquid to floor"):return
	g.health=100;g.lava_elapsed=0.0
	for i in range(6):g.advance_lava_hazard(.1)
	if not ck(g.health==88,"12 HP per lava interval"):return
	g.player.position=pos+Vector3.UP*2
	for i in range(10):g.advance_lava_hazard(.1)
	if not ck(g.health==88,"no continued burn away from lava"):return
	g._render_daylight(1.0)
	if not ck(g.day_sun.light_energy==0.0,"sun disabled below roof"):return
	g.advance_lava_lights(.6)
	if not ck(g.lava_lights.size()>0 and g.lava_lights.size()<=5,"bounded local lava illumination"):return
	if not ck(g.goblin_display_name()=="Goblin esqueleto" and g.goblin.name=="GoblinEsqueleto" and is_instance_valid(g.goblin_head),"original animated skeleton"):return
	for id:int in m.creatures.keys():m.remove_creature(id)
	var dry:Vector3=g.safe_spawn()
	g.player.position=dry;g.ensure_near(dry)
	var generated:=Vector3.INF
	for i in range(12):
		generated=g.goblin_spawn()
		if generated.is_finite():break
	if not ck(generated.is_finite() and not g.lava_contact(generated),"skeleton naturally spawns underground on dry terrain"):return
	for i in range(10):m.fill_population_at(dry,{1:dry})
	if not ck(m.creatures.size()>=1 and m.creatures.size()<=2,"real Brasa population, bounded cap"):return
	for other:int in m.creatures.keys():m.remove_creature(other)
	g.goblin.position=dry+Vector3.RIGHT*.9
	g.health=100;g.goblin_attack_player()
	if not ck(g.health==88,"skeleton deals 12 combat damage"):return
	g.goblin_waiting_spawn=false;g.goblin_health=100
	if not ck(g.damage_goblin(100,dry,true) and g.goblin_health==0 and not g.damage_goblin(100,dry,true),"skeleton death once, heat yields no combat drop"):return
	if not ck(m.create_creature("rabbit",dry)==null and m.create_creature("wolf",dry)==null,"ordinary creatures excluded"):return
	var brasa:Node=m.create_creature("ember",dry+Vector3.RIGHT*2)
	if not ck(is_instance_valid(brasa),"Brasa model created"):return
	var id:=int(brasa.get_meta("creature_id"))
	var before:int=g.apple_drops.size()
	if not ck(m.creatures[id]["hp"]==40 and m.hurt_creature(brasa,20,true) and m.creatures[id]["hp"]==20,"Brasa health and damage"):return
	if not ck(m.hurt_creature(brasa,20,true) and not m.creatures.has(id) and not m.hurt_creature(brasa,20,true) and g.apple_drops.size()==before+1,"one lethal charcoal drop, no duplication"):return
	print("INFERNO HAZARDS OK: ",checks," checks")
	g.set_process(false)
	for audio in g.game_sfx.local_players+g.game_sfx.world_players:
		audio.stop()
	await create_timer(.2).timeout
	quit(0)
