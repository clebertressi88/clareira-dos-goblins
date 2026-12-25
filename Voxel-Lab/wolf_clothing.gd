extends RefCounted
const HIDE:=67
const ITEMS:=[68,69,70,71]
const DURABILITY:={68:40,69:60,70:50,71:35}
const PROTECTION:={68:5,69:10,70:7,71:3}
const PATTERNS:={68:[67,67,67,0,0,0,0,0,0],69:[67,0,67,0,67,0,0,67,0],70:[67,0,67,67,0,67,0,0,0],71:[67,0,67,0,0,0,0,0,0]}
static func valid(rows:Variant)->bool:
	if not rows is Array or rows.size()>4:return false
	var seen:Dictionary={}
	for row in rows:
		if not row is Array or row.size()!=2:return false
		if not (row[0] is int or row[0] is float) or not (row[1] is int or row[1] is float):return false
		if not is_finite(float(row[0])) or not is_finite(float(row[1])):return false
		var k:=int(row[0])
		if k not in ITEMS or seen.has(k) or float(k)!=float(row[0]) or float(int(row[1]))!=float(row[1]) or int(row[1])<1 or int(row[1])>int(DURABILITY[k]):return false
		seen[k]=true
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
static func mask(rows:Array)->int:
	var result:=0
	for row in rows:
		if int(row[0]) in ITEMS:result|=1<<ITEMS.find(int(row[0]))
	return result
