extends RefCounted
## Immutable Inferno profile 11. Only pure integer/coordinate seeded lookups;
## no streaming state, frame time, or global RNG may affect terrain.
const PROFILE:=11
const MIN_Y:=-12
const MAX_Y:=24
const AIR:=0
const GRASS:=1
const DIRT:=2
const STONE:=3
const BEDROCK:=4
const WATER:=7
const COAL:=40
const IRON:=41
const SAND:=46
const LAVA:=100
const REGION:=64
const SPRING_Y:=-1
const LAVA_Y:=-3
const REMOVED_LIMIT:=4096
const NO_SPRING:=Vector2i(999999,999999)
const NAMES:=["Abóbadas de basalto","Bosque carbonizado","Caldeiras de lava","Grutas minerais"]
const SHADE:=[Color("#aaa29b"),Color("#aba193"),Color("#b2a18b"),Color("#b6bcc0")]

static func sample(x:int,z:int,seed:int,salt:int)->float:
	return float(posmod(hash(Vector3i(x,seed^salt,z)),65521))/65520.0

static func smooth_noise(x:int,z:int,seed:int,scale:int,salt:int)->float:
	var gx:=floori(float(x)/scale);var gz:=floori(float(z)/scale)
	var tx:=float(posmod(x,scale))/scale;var tz:=float(posmod(z,scale))/scale
	tx=tx*tx*(3.0-2.0*tx);tz=tz*tz*(3.0-2.0*tz)
	return lerpf(lerpf(sample(gx,gz,seed,salt),sample(gx+1,gz,seed,salt),tx),lerpf(sample(gx,gz+1,seed,salt),sample(gx+1,gz+1,seed,salt),tx),tz)

static func region_for(x:int,z:int)->Vector2i:
	return Vector2i(floori(float(x)/REGION),floori(float(z)/REGION))

static func spring_center(region:Vector2i,seed:int)->Vector2i:
	if region==Vector2i.ZERO:return Vector2i(5,2) # dependable first water
	if sample(region.x,region.y,seed,80211)>.34:return NO_SPRING
	return region*REGION+Vector2i(12+floori(sample(region.x,region.y,seed,82321)*40.0),12+floori(sample(region.x,region.y,seed,82327)*40.0))

static func spring_cells(region:Vector2i,seed:int)->Array[Vector3i]:
	var c:=spring_center(region,seed)
	if c==NO_SPRING:return []
	return [Vector3i(c.x,SPRING_Y,c.y),Vector3i(c.x+1,SPRING_Y,c.y),Vector3i(c.x,SPRING_Y,c.y+1),Vector3i(c.x+1,SPRING_Y,c.y+1)]

static func spring_source(p:Vector3i,seed:int)->bool:
	if p.y!=SPRING_Y:return false
	var c:=spring_center(region_for(p.x,p.z),seed)
	return c!=NO_SPRING and p.x in [c.x,c.x+1] and p.z in [c.y,c.y+1]

static func biome(x:int,z:int,seed:int)->int:
	if maxi(absi(x),absi(z))<=11:return 1
	var a:=smooth_noise(x,z,seed,91,22571)
	var b:=smooth_noise(x,z,seed,79,22573)
	if a<.5:return 0 if b<.5 else 1
	return 2 if b<.5 else 3

# x=floor (inclusive), y=ceiling (inclusive), z=biome, w=fluid (0/7/100).
static func describe_column(x:int,z:int,seed:int)->Vector4i:
	var kind:=biome(x,z,seed)
	var rolling:=smooth_noise(x,z,seed,21,34511)
	var detail:=smooth_noise(x,z,seed,9,34513)
	var floor_y:=roundi(rolling*4.0-2.0+detail*2.0-1.0)
	var roof_y:=13+roundi(smooth_noise(x,z,seed,24,34517)*6.0)
	var fluid:=AIR
	match kind:
		0:
			# Isolated high basalt ribs; routes remain open between columns.
			if detail>.77:floor_y+=roundi((detail-.77)*17.0)
			if detail<.22:roof_y-=roundi((.22-detail)*12.0)
		1:
			floor_y=clampi(floor_y,-1,2)
		2:
			# Concave calderas, level lava below surrounding rim; no floating sheet.
			var basin:=smooth_noise(x,z,seed,17,34519)
			floor_y=roundi(basin*10.0-7.0)
			if floor_y<LAVA_Y:fluid=LAVA
		3:
			floor_y=clampi(floor_y,-3,3)
			if rolling>.65:roof_y-=2
	if maxi(absi(x),absi(z))<=11:
		floor_y=0;roof_y=maxi(roof_y,14);fluid=AIR
	# Tiny rock-bounded freshwater grotto, never shares a lava column.
	var c:=spring_center(region_for(x,z),seed)
	if c!=NO_SPRING and x>=c.x-1 and x<=c.x+2 and z>=c.y-1 and z<=c.y+2:
		kind=1
		fluid=AIR
		floor_y=maxi(floor_y,SPRING_Y)
		if x in [c.x,c.x+1] and z in [c.y,c.y+1]:
			floor_y=SPRING_Y-1;fluid=WATER
	roof_y=clampi(maxi(roof_y,floor_y+10),10,20)
	return Vector4i(floor_y,roof_y,kind,fluid)

static func lava_at(y:int,column:Vector4i)->bool:
	return column.w==LAVA and y>column.x and y<=LAVA_Y

static func block_for_column(x:int,y:int,z:int,seed:int,c:Vector4i)->int:
	if y<MIN_Y or y>MAX_Y:return AIR
	# The top and bottom are unmineable caps. Thick, real stone encloses them.
	if y==MIN_Y or y==MAX_Y:return BEDROCK
	if y>c.x and y<c.y:
		if lava_at(y,c):return LAVA
		if c.w==WATER and y==SPRING_Y:return WATER
		return AIR
	if y<=c.x:
		if c.z==1 and y>=c.x-2:return GRASS if y==c.x and c.w==AIR else DIRT
		if c.z==2 and c.w==AIR and y==c.x and sample(x,z,seed,76513)<.40:return SAND
	# Clustered coal/iron in stone (including exposed mineral grotto walls).
	var seam:=Vector3i(floori(float(x)*.5),floori(float(y)*.5),floori(float(z)*.5))
	var ore:=posmod(hash(seam+Vector3i(seed%100003,(seed>>8)%100003,(seed>>16)%100003)),100)
	var coal_limit:=7 if c.z==3 else 3
	var iron_limit:=14 if c.z==3 else 6
	if ore<coal_limit:return COAL
	if ore<iron_limit and (y<c.x or c.z==3):return IRON
	return STONE

static func block_at(x:int,y:int,z:int,seed:int)->int:
	return block_for_column(x,y,z,seed,describe_column(x,z,seed))

static func tree_site(x:int,z:int,seed:int,c:Vector4i)->bool:
	if c.z!=1 or c.w!=AIR or c.y-c.x<9:return false
	if Vector2i(x,z) in [Vector2i(-6,5),Vector2i(8,6)]:return true
	if maxi(absi(x),absi(z))<=11:return false
	return posmod(x,16) in [3,12] and posmod(z,16) in [3,12] and sample(x,z,seed,98771)<.63

static func tint(kind:int,biome_id:int)->Color:
	if kind==GRASS:return Color("#9c8980")
	if kind==DIRT:return Color("#bdada4")
	if kind in [6,86,90]:return Color("#a99e91")
	if kind in [5,84,88]:return Color("#baaa9b")
	if kind==STONE:return SHADE[clampi(biome_id,0,3)]
	return Color.WHITE


# New profile only. Every branch stays within two columns of its root and
# uses face-connected wood cells. Existing legacy tree_site/hashes stay intact.
static func dry_tree_cells(origin:Vector2i,base:int,seed:int)->Array[Vector3i]:
	var root:=Vector3i(origin.x,base,origin.y)
	var axis:Vector3i=[Vector3i.RIGHT,Vector3i.BACK,Vector3i.LEFT,Vector3i.FORWARD][posmod(hash(Vector3i(origin.x,seed,origin.y)),4)]
	var cross:=Vector3i(-axis.z,0,axis.x)
	var chain:Array[Vector3i]=[root,root+Vector3i.UP,root+Vector3i.UP*2,root+Vector3i.UP*2+axis,root+Vector3i.UP*3+axis,root+Vector3i.UP*4+axis,root+Vector3i.UP*4+axis*2]
	var out:Array[Vector3i]=[]
	for p:Vector3i in chain:
		if block_at(p.x,p.y,p.z,seed)!=AIR:break
		out.append(p)
	if out.size()<3:return []
	for row:Array in [[root+Vector3i.UP,-axis],[root+Vector3i.UP*2,cross]]:
		var start:Vector3i=row[0]
		var branch:Vector3i=row[1]
		if start not in out:continue
		for p:Vector3i in [start+branch,start+branch*2,start+branch*2+Vector3i.UP]:
			if block_at(p.x,p.y,p.z,seed)!=AIR:break
			if p not in out:out.append(p)
	return out
