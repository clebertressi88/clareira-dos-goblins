extends SceneTree
const RIVER=preload("res://river_valleys.gd")
const LAND=preload("res://biome_transition_prototype.gd")
var failures:=0
func check(ok:bool,msg:String)->void:
	if not ok:failures+=1;printerr("RIVER FAIL "+msg)
func _initialize()->void:
	var seeds:Array[int]=[1,11123,324553,987654321,2147483647,77,999]
	var rng:=RandomNumberGenerator.new()
	rng.seed=87377
	for i in range(48):seeds.append(rng.randi_range(1,2147483647))
	for seed:int in seeds:
		var g:=RIVER.prepare(seed)
		var low:=99
		var high:=-99
		var edges:=0
		for p:Vector2i in g.levels:
			var level:int=g.levels[p]
			low=mini(low,level);high=maxi(high,level)
			check(int(g.beds[p])<level and int(g.beds[p])<=LAND.smooth_height(p.x,p.y,seed),"bed below water/no raised bed")
			for d:Vector2i in RIVER.DIRECTIONS:
				var q:=p+d
				if g.levels.has(q):
					check(absi(int(g.levels[q])-level)<=1,"smooth flow step")
				else:
					edges+=1
					var top:int=g.banks.get(q,LAND.smooth_height(q.x,q.y,seed))
					check(top>=level and top<=LAND.smooth_height(q.x,q.y,seed),"bank contains water with no added wall")
		for p:Vector2i in g.banks:
			var natural:=LAND.smooth_height(p.x,p.y,seed)
			check(int(g.banks[p])<natural,"bank only carved")
			for d:Vector2i in RIVER.DIRECTIONS:
				var q:=p+d
				if g.levels.has(q):continue
				var qnatural:=LAND.smooth_height(q.x,q.y,seed)
				var qtop:int=g.banks.get(q,qnatural)
				check(absi(qtop-int(g.banks[p]))<=maxi(1,absi(qnatural-natural)),"taper avoids extra dry-land cliff")
		for x:int in g.centerline:
			if g.centerline.has(x+1):check(absi(int(g.centerline[x])-int(g.centerline[x+1]))<=1,"connected river path")
		for i in range(1,g.stages.size()):check(int(g.caps[g.stages[i]])<=int(g.caps[g.stages[i-1]]),"flow not uphill")
		check(g==RIVER.prepare(seed),"seed deterministic")
		print("RIVER GEOMETRY seed=",seed," wet=",g.levels.size()," edges=",edges," elevation=",low,"..",high," tapered banks=",g.banks.size())
	print("RIVER GEOMETRY errors=",failures)
	quit(1 if failures else 0)
