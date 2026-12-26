extends RefCounted
# Runtime infernal creatures share the game's existing authority, damage and
# pose code. No new inventory IDs are allocated for monsters or lava.
const PROFILE:=11
const LAVA:=100
const LAVA_INTERVAL:=.55
const LAVA_DAMAGE:=12
const LAVA_LEVEL:=-3
const EMBER_HP:=40
const EMBER_SPECIES:="ember"
const BONE:=Color("#d4c39e")
const SHADE:=Color("#947d62")
const DARK:=Color("#34241d")
const GLOW:=Color("#ffbc61")

static func burn_step(elapsed:float,dt:float,contact:bool)->Vector2:
	if not contact:return Vector2.ZERO
	var total:=maxf(elapsed,0.0)+clampf(dt,0.0,2.0)
	var hits:=mini(3,floori(total/LAVA_INTERVAL))
	return Vector2(fmod(total,LAVA_INTERVAL),hits*LAVA_DAMAGE)

# Original segmented goblin skeleton with broad pointed ears, long
# jaw, visible rib gaps, rounded knuckles and asymmetrical bone bracelets.
# The existing animated pivots and hit capsule remain authoritative.
static func box(st:SurfaceTool,c:Vector3,size:Vector3,color:Color)->void:
	var h:=size*.5
	var vs:Array[Vector3]=[
		c+Vector3(-h.x,-h.y,-h.z),c+Vector3(h.x,-h.y,-h.z),
		c+Vector3(h.x,h.y,-h.z),c+Vector3(-h.x,h.y,-h.z),
		c+Vector3(-h.x,-h.y,h.z),c+Vector3(h.x,-h.y,h.z),
		c+Vector3(h.x,h.y,h.z),c+Vector3(-h.x,h.y,h.z)]
	for f:Array in [[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[0,1,5,4],[3,7,6,2]]:
		st.set_normal(-(vs[f[1]]-vs[f[0]]).cross(vs[f[2]]-vs[f[0]]).normalized())
		st.set_color(color)
		for i:int in [0,2,1,0,3,2]:st.add_vertex(vs[f[i]])

static func part(parent:Node3D,name:String,point:Vector3,boxes:Array)->Node3D:
	var pivot:=Node3D.new()
	pivot.name=name
	pivot.position=point
	parent.add_child(pivot)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row:Array in boxes:box(st,row[0],row[1],row[2])
	var m:=MeshInstance3D.new()
	m.mesh=st.commit()
	pivot.add_child(m)
	return pivot

static func skeleton()->Node3D:
	var root:=Node3D.new()
	root.name="EsqueletoGoblin"
	var torso:Array=[
		[Vector3(0,.835,0),Vector3(.095,.48,.105),SHADE],
		[Vector3(0,.57,0),Vector3(.33,.15,.24),BONE],
		[Vector3(0,1.17,0),Vector3(.28,.13,.17),BONE]]
	for y:float in [.86,1.0,1.10]:
		torso.append([Vector3(0,y,.08),Vector3(.37,.064,.14),BONE])
		for side:float in [-1.0,1.0]:
			torso.append([Vector3(side*.155,y,-.015),Vector3(.062,.065,.23),SHADE])
	part(root,"Costelas",Vector3.ZERO,torso)
	var skull:Array=[
		[Vector3(0,.09,0),Vector3(.37,.32,.30),BONE],
		[Vector3(0,-.105,.045),Vector3(.28,.10,.25),SHADE],
		[Vector3(0,-.041,.168),Vector3(.19,.075,.042),DARK],
		[Vector3(0,-.080,.182),Vector3(.09,.042,.038),BONE],
		[Vector3(0,.045,.168),Vector3(.065,.045,.042),DARK],
		[Vector3(0,.16,.175),Vector3(.065,.07,.016),SHADE]]
	for side:float in [-1.0,1.0]:
		skull.append([Vector3(side*.104,.10,.159),Vector3(.093,.065,.026),DARK])
		skull.append([Vector3(side*.105,.099,.176),Vector3(.03,.022,.014),GLOW])
		skull.append([Vector3(side*.23,.10,0),Vector3(.15,.09,.12),BONE])
		skull.append([Vector3(side*.30,.13,0),Vector3(.065,.06,.075),SHADE])
	part(root,"Cabeca_girar",Vector3(0,1.38,0),skull)
	for i:int in range(2):
		var side:float=-1.0 if i==0 else 1.0
		var suffix:String="E" if i==0 else "D"
		var arm:=part(root,"Braco_"+suffix,Vector3(side*.29,1.12,0),[
			[Vector3(0,-.04,0),Vector3(.14,.13,.14),BONE],
			[Vector3(0,-.18,0),Vector3(.075,.26,.083),BONE]])
		part(arm,"Cotovelo_"+suffix,Vector3(0,-.30,0),[
			[Vector3(0,-.03,0),Vector3(.12,.10,.12),SHADE],
			[Vector3(-.026,-.145,0),Vector3(.048,.23,.066),BONE],
			[Vector3(.036,-.145,0),Vector3(.043,.23,.066),SHADE],
			[Vector3(0,-.29,0),Vector3(.12,.11,.13),BONE]])
		var leg:=part(root,"Perna_"+suffix,Vector3(side*.12,.60,0),[
			[Vector3(0,-.12,0),Vector3(.093,.26,.095),BONE],
			[Vector3(0,-.26,0),Vector3(.13,.10,.13),SHADE]])
		part(leg,"Joelho_"+suffix,Vector3(0,-.30,0),[
			[Vector3(0,-.10,0),Vector3(.075,.23,.075),BONE],
			[Vector3(0,-.245,.045),Vector3(.13,.09,.23),BONE]])
	return root
