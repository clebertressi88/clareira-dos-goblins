extends RefCounted
# Species selection is part of immutable natural profile 10. Shape uses only
# origin/species, so it is reproducible for planted trees in any profile.
static func natural_species(origin:Vector2i,biome:int,seed:int)->int:
	var roll:=posmod(hash([origin,seed,3117]),100)
	match biome:
		0:return 1 if roll<32 else 0
		1:return 1 if roll<43 else (2 if roll>=90 else 0)
		2:return 2 if roll<75 else 0
		3:return 1
		4:return 2 if roll<95 else 0
	return 0

static func height(origin:Vector2i,species:int)->int:
	match species:
		1:return 3+posmod(hash(origin),2)
		2:return 5+absi(hash(origin))%2
	return 3+absi(hash(origin))%3

static func canopy_has(origin:Vector2i,base:int,species:int,p:Vector3i)->bool:
	var dx:=absi(p.x-origin.x)
	var dz:=absi(p.z-origin.y)
	var dy:=p.y-(base+height(origin,species)-1)
	if dx>2 or dz>2:return false
	if species==2:
		var radius:=0 if dy==1 else (1 if dy>=-1 else 2)
		return dy>=-3 and dy<=1 and dx+dz<=radius
	if species==1:
		# Short crown with broad flat blossom clusters, broken outer edge.
		if dy< -1 or dy>1:return false
		var radius:=3 if dy==0 else (2 if dy==-1 else 1)
		return dx+dz<=radius and not (dx+dz==radius and radius>1 and posmod(hash(p),5)==0)
	var edge:=dx+dz+absi(dy)
	return absi(dy)<=1 and edge<=3 and not (edge==3 and absi(hash(p))%5==0)
