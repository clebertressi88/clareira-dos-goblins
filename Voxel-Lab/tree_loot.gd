extends RefCounted
const SHAPE=preload("res://tree_species_shape.gd")
# Each tree life owns 1..3 immutable sapling-bearing canopy cells. Ranking is
# independent of harvest order. Existing AIR/replacement edits consume the cell.
static func quota(origin:Vector2i,base:int,life:int) -> int:
	return 1+posmod(hash([origin,base,life,607127]),3)

static func select_sites(origin:Vector2i,base:int,life:int,owned:Array[Vector3i]) -> Array[Vector3i]:
	var ranked:=owned.duplicate()
	ranked.sort_custom(func(a:Vector3i,b:Vector3i):
		var ha:=hash([origin,base,life,a,12937])
		var hb:=hash([origin,base,life,b,12937])
		if ha==hb:
			if a.x!=b.x: return a.x<b.x
			if a.y!=b.y: return a.y<b.y
			return a.z<b.z
		return ha<hb)
	var result:Array[Vector3i]=[]
	for i in range(mini(quota(origin,base,life),ranked.size())): result.append(ranked[i])
	return result

static func whole(value:Variant,lo:int,hi:int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=lo and float(value)<=hi and floorf(float(value))==float(value)

# Optional save field, backward compatible. Only touched natural trees and
# planted lives are persisted (not every explored/generated tree).
static func valid_rows(rows:Variant,max_records:int=100000) -> bool:
	if not rows is Array or rows.size()>max_records: return false
	var seen:Dictionary={}
	for row in rows:
		if not row is Array or row.size() not in [5,6] or (row.size()==6 and not whole(row[5],1,2)) or not whole(row[0],-99999,99999) or not whole(row[1],-99999,99999) or not whole(row[2],-12,24) or not whole(row[3],0,2000000000): return false
		var origin:=Vector2i(int(row[0]),int(row[1]))
		if seen.has(origin): return false
		seen[origin]=true
		var sites:Variant=row[4]
		var base:=int(row[2])
		if not sites is Array or sites.size()>quota(origin,base,int(row[3])): return false
		var top:=base+2+absi(hash(origin))%3
		var conifer_top:=base+4+absi(hash(origin))%2
		var unique:Dictionary={}
		for site in sites:
			if not site is Array or site.size()!=3 or not whole(site[0],origin.x-2,origin.x+2) or not whole(site[1],base+1,base+6) or not whole(site[2],origin.y-2,origin.y+2): return false
			var p:=Vector3i(int(site[0]),int(site[1]),int(site[2]))
			var horizontal:=absi(p.x-origin.x)+absi(p.z-origin.y)
			var edge:=horizontal+absi(p.y-top)
			var deciduous:=absi(p.y-top)<=1 and edge<=3 and not (edge==3 and absi(hash(p))%5==0)
			var conifer_dy:=p.y-conifer_top
			var conifer_radius:=0 if conifer_dy==1 else 1 if conifer_dy>=-1 else 2
			# Profile 3 natural conifers have four tapered layers. Planted
			# trees remain deciduous in every terrain profile.
			var conifer:=int(row[3])==0 and conifer_dy>=-3 and conifer_dy<=1 and horizontal<=conifer_radius
			if ((not SHAPE.canopy_has(origin,base,int(row[5]),p)) if row.size()==6 else (not deciduous and not conifer)) or unique.has(p):return false
			unique[p]=true
	return true

# Dense-tree shape is the accepted canopy at planting time. It is
# persisted and sent by the host so later edits cannot change regeneration.
static func valid_dense_canopy(origin:Vector2i,base:int,rows:Variant,species:int=0)->bool:
	if not rows is Array or rows.size()>80 or base<=-12 or base>=18:return false
	var top:=base+SHAPE.height(origin,species)-1
	var seen:Dictionary={}
	for row in rows:
		if not row is Array or row.size()!=3 or not whole(row[0],origin.x-2,origin.x+2) or not whole(row[1],top-3 if species==2 else top-1,top+1) or not whole(row[2],origin.y-2,origin.y+2):return false
		var p:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		var edge:=absi(p.x-origin.x)+absi(p.z-origin.y)+absi(p.y-top)
		if not SHAPE.canopy_has(origin,base,species,p) or (p.x==origin.x and p.z==origin.y and p.y<=top) or seen.has(p):return false
		seen[p]=true
	return true

static func encode_canopy(cells:Array[Vector3i])->Array:
	var rows:Array=[]
	for p:Vector3i in cells:rows.append([p.x,p.y,p.z])
	return rows

static func decode_canopy(rows:Array)->Array[Vector3i]:
	var cells:Array[Vector3i]=[]
	for row:Array in rows:cells.append(Vector3i(int(row[0]),int(row[1]),int(row[2])))
	return cells

static func encode(records:Dictionary) -> Array:
	var rows:Array=[]
	for origin:Vector2i in records:
		var record:Dictionary=records[origin]
		var sites:Array=[]
		for p:Vector3i in record["sites"]: sites.append([p.x,p.y,p.z])
		var row:Array=[origin.x,origin.y,int(record["base"]),int(record["life"]),sites]
		if int(record.get("species",0))>0:row.append(int(record["species"]))
		rows.append(row)
	return rows

static func decode(rows:Array) -> Dictionary:
	var records:Dictionary={}
	for row in rows:
		var sites:Array[Vector3i]=[]
		for site in row[4]: sites.append(Vector3i(int(site[0]),int(site[1]),int(site[2])))
		records[Vector2i(int(row[0]),int(row[1]))]={"base":int(row[2]),"life":int(row[3]),"sites":sites,"species":int(row[5]) if row.size()==6 else 0}
	return records
