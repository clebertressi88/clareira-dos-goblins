extends RefCounted
# Experimental pure profile4 candidate. Never called by profile3 and no save IO.
const VERSION:="biome-transition-v4"
# Fixed seed is part of this immutable terrain profile. No arbitrary seed UI.
const SEED:=840027
static func seed_offset(seed:int)->Vector2i:
	if seed==0:return Vector2i.ZERO
	return Vector2i(posmod(hash(Vector2i(seed,731)),8191)-4095,posmod(hash(Vector2i(seed,-1597)),8191)-4095)

static func raw_warmth(x:int,z:int,seed:int=0) -> float:
	var offset:=seed_offset(seed)
	return sin(float(x+offset.x)*.007)+cos(float(z+offset.y)*.008)
static func raw_moisture(x:int,z:int,seed:int=0) -> float:
	var offset:=seed_offset(seed)
	return cos(float(x+offset.x)*.012)+sin(float(z+offset.y)*.009)
static func weights(x:int,z:int,seed:int=0) -> Array[float]:
	# This method is deliberately not a terrain protocol yet.
	var warmth:=raw_warmth(x,z,seed)
	var moisture:=raw_moisture(x,z,seed)
	var cold:=1.0-smoothstep(-.81,-.49,warmth)
	var dry:=smoothstep(.59,.91,warmth)*(1.0-smoothstep(-.01,.31,moisture))
	var forest:=smoothstep(.34,.66,moisture)
	var mountain:=1.0-smoothstep(-.66,-.34,moisture)
	var rem:float=1.0-cold
	var w3:float=rem*dry
	rem-=w3
	var w1:float=rem*forest
	rem-=w1
	var w2:float=rem*mountain
	var w0:float=rem-w2
	# Circular, softly feathered start region. Original core stays familiar,
	# no hard square at x/z +/-32. Slow waviness avoids a neat circle.
	var distance:=Vector2(x,z).length()+sin(float(x+z)*.06)*3.0+cos(float(x-z)*.045)*2.0
	var t:=smoothstep(22.0,52.0,distance)
	return [lerpf(1.0,w0,t),w1*t,w2*t,w3*t,cold*t]
static func smooth_height(x:int,z:int,seed:int=0) -> int:
	var w:Array=weights(x,z,seed)
	var offset:=seed_offset(seed)
	x+=offset.x
	z+=offset.y
	var base:=1.0+sin(float(x)*.15)*1.8+cos(float(z)*.14)*1.8+sin(float(x+z)*.11)*.8
	var forest:=base+sin(float(x+z)*.09)*1.4
	var mountain:=base+3.0+sin(float(x)*.08)*2.5+cos(float(z)*.07)*2.5
	var dry:=minf(base,2.0)
	var cold:=base+2.0+sin(float(x-z)*.075)*1.8
	return floori(base*w[0]+forest*w[1]+mountain*w[2]+dry*w[3]+cold*w[4])
static func dominant(x:int,z:int,seed:int=0) -> int:
	var w:Array=weights(x,z,seed)
	var index:=0
	for i in range(1,5):
		if w[i]>w[index]: index=i
	return index
static func tree_density(x:int,z:int,seed:int=0) -> float:
	var w:Array=weights(x,z,seed)
	return w[0]*.14+w[1]*.86+w[2]*.04+w[3]*0.0+w[4]*.20
static func contrast_tint(x:int,z:int,seed:int=0) -> Color:
	var w:Array=weights(x,z,seed)
	var palette:Array[Color]=[Color.WHITE,Color("#82b47b"),Color("#a4b1a0"),Color("#d4aa67"),Color("#adc5dc")]
	var out:=Color(0,0,0,0)
	for i in range(5): out+=palette[i]*float(w[i])
	return out

static func stable_climate(x:int,z:int,seed:int=0) -> bool:
	var w:=weights(x,z,seed)
	return float(w.max())>=.75

static func surface_kind(x:int,z:int,top:int,seed:int=0) -> int:
	var w:=weights(x,z,seed)
	# Different materials remain distinct by texture, not hue alone. Broad
	# coherent patches pick among climate weights instead of a sharp cutoff.
	var sand:=w[3]
	var stone:=w[2]*(.98 if top>=4 else .45)
	var patch:=clampf(.5+.22*sin(float(x)*.19+float(z)*.07+float((SEED if seed==0 else seed)%97))+.20*cos(float(z)*.17-float(x)*.09),0.0,1.0)
	if patch<sand: return 46 # SAND
	if patch>1.0-stone: return 3 # STONE
	return 1 # GRASS
