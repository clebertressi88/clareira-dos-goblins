extends RefCounted
# Finite deterministic waterways for the optional LAN biome generation only.
# Lake/river beds use the same water engine as the original spawn pond; bounds
# keep source propagation and mesh costs independent of total explored area.
const LAKES: Array[Vector4i]=[
	Vector4i(-68,64,8,6),
	Vector4i(64,40,8,7),
	Vector4i(114,-40,6,5)
]
const RIVER_START:=-68
const RIVER_END:=64
const FLOW_MARGIN:=2
const MAX_SOURCES:=1600

static func river_z(x:int) -> int:
	var t:=float(x-RIVER_START)/float(RIVER_END-RIVER_START)
	return roundi(lerpf(64.0,40.0,t)+sin(TAU*t*1.5)*6.0)

static func bed_height(x:int,z:int) -> int:
	var bed:=1
	for lake in LAKES:
		var dx:=float(x-lake.x)/float(lake.z)
		var dz:=float(z-lake.y)/float(lake.w)
		var radial:=dx*dx+dz*dz
		if radial<=1.0: bed=mini(bed,-3 if radial<=.45 else -2)
	if x>=RIVER_START and x<=RIVER_END:
		# Continuous width 3–5, with a deeper central channel.
		var distance:=absi(z-river_z(x))
		var width:=1 if posmod(x,19)<7 else 2
		if distance<=width: bed=mini(bed,-3 if distance==0 else -2)
	return bed

static func offset_for_seed(seed:int)->Vector2i:
	# Keep waterways within a finite area and away from the spawn pond.
	if seed==0:return Vector2i.ZERO
	return Vector2i(posmod(hash(Vector2i(seed,347)),55)-27,posmod(hash(Vector2i(seed,683)),29)+8)

static func natural_source_cell(p:Vector3i,seed:int=0) -> bool:
	var offset:=offset_for_seed(seed)
	return p.y==0 and bed_height(p.x-offset.x,p.z-offset.y)<0

static func prepare(seed:int=0) -> Dictionary:
	var beds:Dictionary={}
	for lake in LAKES:
		for z in range(lake.y-lake.w,lake.y+lake.w+1):
			for x in range(lake.x-lake.z,lake.x+lake.z+1):
				var depth:=bed_height(x,z)
				if depth<0: beds[Vector2i(x,z)]=depth
	for x in range(RIVER_START,RIVER_END+1):
		var center:=river_z(x)
		for z in range(center-2,center+3):
			var depth:=bed_height(x,z)
			if depth<0: beds[Vector2i(x,z)]=depth
	if seed!=0:
		var translated:Dictionary={}
		var offset:=offset_for_seed(seed)
		for key:Vector2i in beds:translated[key+offset]=beds[key]
		beds=translated
	var regions:Dictionary={}
	for key:Vector2i in beds:
		for dz in range(-FLOW_MARGIN,FLOW_MARGIN+1):
			for dx in range(-FLOW_MARGIN,FLOW_MARGIN+1):
				regions[key+Vector2i(dx,dz)]=true
	return {"beds":beds,"regions":regions}
