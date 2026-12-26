extends SceneTree
var errors:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,reason:String)->void:
	if not ok:errors+=1;printerr("RABBIT PAW FAIL: "+reason)
func inside(v:PackedVector3Array,index:int,p:Vector3,center:Vector3)->bool:
	for i in range(index*96,index*96+96,3):
		var a:=v[i]
		var normal:Vector3=(v[i+1]-a).cross(v[i+2]-a).normalized()
		if (p-a).dot(normal)*(center-a).dot(normal)<-.00000001:return false
	return true
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await physics_frame
	var m:Node=g.mob_manager
	for id:int in m.creatures.keys():m.remove_creature(id)
	m.population_tick=-100.0
	g.goblin_health=0
	var mesh:ArrayMesh=m.meshes["rabbit"]
	var v:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	ck(mesh.get_surface_count()==1 and v.size()==21*96,"single mesh 21 low-poly parts")
	ck(absf(mesh.get_aabb().position.y)<.00001,"sole touches Y=0")
	for n:int in [0,1]:
		var side:float=-1.0 if n==0 else 1.0
		var fore:=8+n*8
		var leg:=Vector3(side*.107,.19,.135)
		var paw:=Vector3(side*.122,.075,.16)
		var join:=false;var trunk:=false
		for x in range(5,17):
			for y in range(7,32):
				for z in range(6,23):
					var p:=Vector3(side*x*.01,y*.01,z*.01)
					if inside(v,fore,p,leg):
						join=join or inside(v,fore+1,p,paw)
						trunk=trunk or inside(v,0,p,Vector3(0,.27,-.10)) or inside(v,1,p,Vector3(0,.40,.20))
		ck(join and trunk,"real faceted meshes intersect: leg->paw and leg->body on side "+str(side))
		print("RABBIT PAW CONNECTED side=",side," leg-paw=",join," leg-body=",trunk)
	# Guest-side real model interpolation uses authority rows, not new collider logic.
	var pos:Vector3=g.safe_spawn()
	m.sync_remote_rows([[500,"rabbit",pos,0.0,30,false,true]])
	var e:Dictionary=m.creatures[500];var model:MeshInstance3D=e["model"]
	var peak:=0.0
	for i in range(60):
		m.advance_remote(.016,pos)
		peak=maxf(peak,model.position.y)
	ck(peak>.04,"moving rabbit retains hop")
	m.sync_remote_rows([[500,"rabbit",pos,0.0,30,false,false]])
	for i in range(60):
		m.advance_remote(.016,pos)
		ck(is_zero_approx(model.position.y) and is_zero_approx(model.rotation.z),"idle paws stay grounded across phase")
	# Solo authority route with stationary rabbit outside flee radius.
	m.remove_creature(500)
	var rabbit:CharacterBody3D=m.create_creature("rabbit",pos)
	var id:int=rabbit.get_meta("creature_id")
	g.player.position=pos+Vector3(8,0,0)
	e=m.creatures[id];e["think"]=100.0;e["direction"]=Vector3.ZERO
	model=e["model"];model.position.y=.07;model.rotation.z=.035
	for i in range(30):
		await physics_frame
		m.advance(.016)
		ck(is_zero_approx(model.position.y) and is_zero_approx(model.rotation.z),"authority idle pose grounded")
	print("RABBIT FRONT PAW errors=",errors," vertices=",v.size()," hop_peak=",peak)
	quit(0 if errors==0 else 1)
