extends RefCounted
# Physical chest cells. Row [item, count, uses] where durable cells are one
# item with wear, ordinary piles are at most 64. The aggregate save remains
# the compatibility source; exact slot metadata is accepted only if totals
# and individual durability agree. Legacy excess stays accessible.
const CAPACITY:=28
const STACK:=64
const EMPTY:=[0,0,0]
const DURABLE_IDS:=[12,13,14,16,17,18,19,20,21,22,23,50,51,52,53,54,55,63,64,68,69,70,71,72,76]
static func stack_limit(kind:int)->int:return 1 if kind in DURABLE_IDS else STACK
static func numeric_whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi
# Plan the entire physical spill without altering the chest, its layout, or
# the player inventory. The aggregate is authoritative even for legacy overflow.
static func break_loot(items:Dictionary,allowed:Array,allow_durable:bool,available:int)->Dictionary:
	var total:=1 # the chest itself
	if available<1:return {}
	for key in items:
		var kind:=int(key)
		if kind not in allowed:return {}
		var value:Variant=items[key]
		var n:Variant=value[0] if value is Array and value.size()==2 else value
		if not numeric_whole(n,1,available):return {}
		total+=int(n)
		if total>available:return {}
		if kind in DURABLE_IDS:
			if not allow_durable or not value is Array or value.size()!=2 or not value[1] is Array or value[1].size()!=int(n):return {}
			for wear in value[1]:
				if not numeric_whole(wear,1,10000):return {}
	# One physical item record for each durable instance; count-only stacks
	# of ordinary supplies, including any other chests stored inside.
	var rows:Array=[[30,1,0]]
	var keys:Array=items.keys();keys.sort()
	for key in keys:
		var kind:=int(key)
		var value:Variant=items[key]
		var n:=int(value[0] if value is Array else value)
		if kind in DURABLE_IDS:
			for wear in value[1]:rows.append([kind,1,int(wear)])
		else:
			for off in range(0,n,STACK):rows.append([kind,mini(STACK,n-off),0])
	return {"total":total,"rows":rows}

# Bounded scatter within the broken cell, never into an adjacent solid block.
static func spill_position(cell:Vector3i,index:int)->Vector3:
	if index==0:return Vector3(cell)+Vector3(.5,.65,.5)
	var angle:=float(index)*2.39996323
	var radius:=.14+.19*float(posmod(index,7))/6.0
	return Vector3(cell)+Vector3(.5+cos(angle)*radius,.65,.5+sin(angle)*radius)

static func occupied(rows:Array)->int:
	var used:=0
	for row in rows:
		if row[0]!=0:used+=1
	return used
static func normalize(items:Dictionary)->Dictionary:
	var out:Dictionary={}
	for key in items:
		var kind:=int(key)
		var value:Variant=items[key]
		var count:=int(value[0] if value is Array else value)
		if count>0:
			var uses:Array=value[1].duplicate() if value is Array and value.size()==2 and value[1] is Array else []
			out[kind]=[count,uses]
	return out
static func aggregate(rows:Array)->Dictionary:
	var out:Dictionary={}
	for row:Array in rows:
		var kind:=int(row[0]);var count:=int(row[1])
		if kind==0:continue
		var value:Array=out.get(kind,[0,[]])
		value[0]+=count
		if kind in DURABLE_IDS:value[1].append(int(row[2]))
		out[kind]=value
	return out
static func counts(rows:Array)->Dictionary:
	var out:Dictionary={}
	var items:=aggregate(rows)
	for kind:int in items:out[kind]=int(items[kind][0])
	return out
static func same_stock(a:Dictionary,b:Dictionary)->bool:
	if a.size()!=b.size():return false
	for kind:int in a:
		if not b.has(kind) or int(a[kind][0])!=int(b[kind][0]):return false
		var u:Array=a[kind][1].duplicate();var v:Array=b[kind][1].duplicate()
		u.sort();v.sort()
		if u!=v:return false
	return true
static func valid_rows(rows:Variant,items:Dictionary)->bool:
	if not rows is Array or rows.size()<CAPACITY or rows.size()>4096:return false
	for row in rows:
		if not row is Array or row.size()!=3 or not numeric_whole(row[0],0,255) or not numeric_whole(row[1],0,64) or not numeric_whole(row[2],0,10000):return false
		var k:=int(row[0]);var n:=int(row[1]);var wear:=int(row[2])
		if k==0:
			if n!=0 or wear!=0:return false
		elif n<1 or n>stack_limit(k) or (k in DURABLE_IDS)!=(wear>0):return false
	return same_stock(aggregate(rows),normalize(items))
static func trim(rows:Array)->Array:
	while rows.size()>CAPACITY and rows.back()[0]==0:rows.pop_back()
	while rows.size()<CAPACITY:rows.append(EMPTY.duplicate())
	return rows
static func reconcile(items:Dictionary,saved:Array=[])->Array:
	if valid_rows(saved,items):
		var restored:Array=[]
		for row:Array in saved:restored.append([int(row[0]),int(row[1]),int(row[2])])
		return trim(restored)
	var rows:Array=[]
	var normalized:=normalize(items)
	var keys:Array=normalized.keys();keys.sort()
	for kind:int in keys:
		var value:Array=normalized[kind]
		var n:=int(value[0])
		if kind in DURABLE_IDS:
			for wear in value[1]:rows.append([kind,1,int(wear)])
		else:
			for off in range(0,n,STACK):rows.append([kind,mini(STACK,n-off),0])
	return trim(rows)
static func room(rows:Array,kind:int,target:int=-1)->int:
	if rows.size()>CAPACITY:return 0
	if target>=0:
		if target>=CAPACITY:return 0
		var row:Array=rows[target]
		return stack_limit(kind) if row[0]==0 else (stack_limit(kind)-int(row[1]) if int(row[0])==kind else 0)
	var result:=0
	for row:Array in rows:
		if int(row[0])==0:result+=stack_limit(kind)
		elif int(row[0])==kind:result+=stack_limit(kind)-int(row[1])
	return result
static func deposit(rows:Array,kind:int,amount:int,wear:Array=[],target:int=-1)->Dictionary:
	var next:=rows.duplicate(true)
	var remaining:=mini(amount,room(rows,kind,target))
	if remaining<=0:return {}
	var total:=remaining
	var indexes:Array[int]=[]
	if target>=0:indexes.append(target)
	else:
		for i in range(CAPACITY):
			if int(rows[i][0])==kind:indexes.append(i)
		for i in range(CAPACITY):
			if int(rows[i][0])==0:indexes.append(i)
	if kind in DURABLE_IDS and wear.size()<total:return {}
	var offset:=0
	for i in indexes:
		if remaining<=0:break
		var count:=mini(remaining,stack_limit(kind)-int(next[i][1]))
		if count<=0:continue
		next[i]=[kind,int(next[i][1])+count,int(wear[offset]) if kind in DURABLE_IDS else 0]
		offset+=count;remaining-=count
	return {"rows":next,"moved":total-remaining}
static func withdraw(rows:Array,kind:int,amount:int,offset:int=0,exact:int=-1)->Dictionary:
	var next:=rows.duplicate(true);var remaining:=amount;var wear:Array=[]
	var indexes:Array[int]=[]
	if exact>=0:
		if exact>=rows.size() or int(rows[exact][0])!=kind:return {}
		indexes.append(exact)
	else:
		var skipped:=0
		for i in range(rows.size()):
			if int(rows[i][0])!=kind:continue
			if skipped<offset:skipped+=int(rows[i][1]);continue
			indexes.append(i)
	for i in indexes:
		if remaining<=0:break
		var count:=mini(int(next[i][1]),remaining)
		if kind in DURABLE_IDS:wear.append(int(next[i][2]))
		next[i][1]-=count
		if int(next[i][1])==0:next[i]=EMPTY.duplicate()
		remaining-=count
	if remaining==amount:return {}
	return {"rows":trim(next),"moved":amount-remaining,"wear":wear}
static func reposition(a:Array,source:int,b:Array,target:int,same_half:bool,kind:int,amount:int)->Dictionary:
	if source<0 or source>=a.size() or target<0 or target>=CAPACITY or (same_half and source==target):return {}
	if int(a[source][0])!=kind or int(a[source][1])!=amount:return {} # stale drag
	if a.size()>CAPACITY or b.size()>CAPACITY:return {} # overflow must be withdrawn
	var from:=a.duplicate(true)
	var to:=from if same_half else b.duplicate(true)
	var src:Array=from[source].duplicate();var dst:Array=to[target].duplicate()
	if int(dst[0])==kind and kind not in DURABLE_IDS:
		var count:=mini(int(src[1]),STACK-int(dst[1]))
		if count<=0:return {}
		to[target]=[kind,int(dst[1])+count,0]
		from[source]=[kind,int(src[1])-count,0] if int(src[1])>count else EMPTY.duplicate()
	else:
		to[target]=src;from[source]=dst
	return {"source":from,"target":to}
