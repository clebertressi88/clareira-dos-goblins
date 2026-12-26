extends RefCounted
const WOLF=preload("res://wolf_clothing.gd")
const IRON:=[50,51,52,53]
const ITEMS:=WOLF.ITEMS+IRON
const DURABILITY:={50:80,51:120,52:100,53:70,68:40,69:60,70:50,71:35}
const PROTECTION:={50:10,51:20,52:15,53:5,68:5,69:10,70:7,71:3}
const IRON_PATTERNS:={
	50:[43,43,43,43,0,43,0,0,0],
	51:[43,0,43,43,43,43,43,43,43],
	52:[43,43,43,43,0,43,43,0,43],
	53:[43,0,43,43,0,43,0,0,0]
}

static func slot(kind:int)->int:
	return IRON.find(kind) if kind in IRON else WOLF.ITEMS.find(kind)

static func alternate(kind:int)->int:
	var s:=slot(kind)
	if s<0:return 0
	return WOLF.ITEMS[s] if kind in IRON else IRON[s]

# Keep the existing v3 field "wolf_armor" on disk/wire for backward reads.
# A row now admits either material, with exactly one item per body slot.
static func valid(rows:Variant)->bool:
	if not rows is Array or rows.size()>4:return false
	var seen:Dictionary={}
	for row in rows:
		if not row is Array or row.size()!=2:return false
		if not (row[0] is int or row[0] is float) or not (row[1] is int or row[1] is float):return false
		if not is_finite(float(row[0])) or not is_finite(float(row[1])):return false
		var k:=int(row[0])
		var s:=slot(k)
		if s<0 or seen.has(s) or float(k)!=float(row[0]) or float(int(row[1]))!=float(row[1]) or int(row[1])<1 or int(row[1])>int(DURABILITY[k]):return false
		seen[s]=true
	return true

static func as_dict(rows:Array)->Dictionary:
	var result:Dictionary={}
	for row in rows:result[int(row[0])]=int(row[1])
	return result

static func as_rows(items:Dictionary)->Array:
	var rows:Array=[]
	for k:int in ITEMS:
		if int(items.get(k,0))>0:rows.append([k,int(items[k])])
	return rows

# Old wolf masks preserve exactly bits 0..3; iron bits are 4..7.
static func mask(rows:Array)->int:
	var result:=0
	for row in rows:
		var i:=ITEMS.find(int(row[0]))
		if i>=0:result|=1<<i
	return result

static func mask_valid(mask:int)->bool:
	return mask>=0 and mask<=255 and ((mask&15)&((mask>>4)&15))==0
