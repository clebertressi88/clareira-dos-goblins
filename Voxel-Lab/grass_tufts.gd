extends RefCounted

const MAX_REMOVED:=100000
# 8% of natural grass columns; independent from the loot roll and visit order.
static func candidate(x:int,z:int,seed:int,profile:int)->bool:
	return posmod(hash(Vector4i(x,seed,z,profile+17071)),100)<8

# Uniform 1..800: 38 wheat, 1 carrot, 1 potato; exactly 40 events total.
# Conditional on a drop: wheat 95%, carrot 2.5%, potato 2.5%.
static func seed_for_roll(roll:int)->int:
	if roll<=0 or roll>800:return 0
	if roll<=38:return 58
	if roll==39:return 44
	if roll==40:return 60
	return 0

static func roll_seed()->int:
	return seed_for_roll(randi_range(1,800))

static func integer(value:Variant,lo:int,hi:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=float(lo) and float(value)<=float(hi) and floorf(float(value))==float(value)

static func valid_rows(rows:Variant)->bool:
	if not rows is Array or rows.size()>MAX_REMOVED:return false
	var seen:Dictionary={}
	for row in rows:
		if not row is Array or row.size()!=3 or not integer(row[0],-100000,99999) or not integer(row[1],-11,24) or not integer(row[2],-100000,99999):return false
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if seen.has(cell):return false
		seen[cell]=true
	return true
