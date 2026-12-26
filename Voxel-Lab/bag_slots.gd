extends RefCounted
# A stable physical backpack: 20 visible positions. The aggregate inventory
# is still the conservation source; layout partitions its non-hotbar stock.
# A legacy excess is kept in recoverable rows beyond the 20 positions.
const CAPACITY:=20
const STACK:=64
const EMPTY:=[0,0]
const DURABLE_IDS:=[12,13,14,16,17,18,19,20,21,22,23,50,51,52,53,54,55,63,64,68,69,70,71,72,76]
static func limit(kind:int)->int:return 1 if kind in DURABLE_IDS else STACK
static func whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi
static func trim(rows:Array)->Array:
	while rows.size()>CAPACITY and rows.back()[0]==0:rows.pop_back()
	while rows.size()<CAPACITY:rows.append(EMPTY.duplicate())
	return rows
static func counts(rows:Array)->Dictionary:
	var stock:Dictionary={}
	for row:Array in rows:
		var k:=int(row[0]);var n:=int(row[1])
		if k>0 and n>0:stock[k]=int(stock.get(k,0))+n
	return stock
static func valid_shape(rows:Variant)->bool:
	if not rows is Array or rows.size()<CAPACITY or rows.size()>4096:return false
	for row in rows:
		if not row is Array or row.size()!=2 or not whole(row[0],0,255) or not whole(row[1],0,64):return false
		var k:=int(row[0]);var n:=int(row[1])
		if (k==0)!=(n==0) or n>limit(k):return false
	return true
static func normalized(inv:Dictionary)->Dictionary:
	var out:Dictionary={}
	for k in inv:
		var kind:=int(k);var n:=int(inv[k])
		if kind>0 and n>0:out[kind]=n
	return out
static func matches(rows:Array,inv:Dictionary)->bool:
	return valid_shape(rows) and counts(rows)==normalized(inv)
static func occupied(rows:Array)->int:
	var n:=0
	for row:Array in rows:
		if int(row[0])>0:n+=1
	return n
static func remove_exact(rows:Array,index:int,kind:int,amount:int)->Array:
	if index<0 or index>=rows.size() or amount<=0 or int(rows[index][0])!=kind or int(rows[index][1])<amount:return []
	var out:=rows.duplicate(true)
	out[index][1]-=amount
	if int(out[index][1])==0:out[index]=EMPTY.duplicate()
	return trim(out)
static func place_exact(rows:Array,index:int,kind:int,amount:int)->Array:
	if index<0 or index>=CAPACITY or amount<=0 or rows.size()>CAPACITY:return []
	var row:Array=rows[index]
	if int(row[0]) not in [0,kind] or int(row[1])+amount>limit(kind):return []
	var out:=rows.duplicate(true);out[index]=[kind,int(row[1])+amount]
	return out
static func reconcile(inv:Dictionary,old:Array=[])->Array:
	var desired:=normalized(inv)
	var rows:Array=[]
	if valid_shape(old):
		for row:Array in old:rows.append([int(row[0]),int(row[1])])
	rows=trim(rows)
	var current:=counts(rows)
	# Remove reductions from overflow/end first so unaffected cells stay put.
	for k:int in current:
		var excess:=int(current[k])-int(desired.get(k,0))
		for i in range(rows.size()-1,-1,-1):
			if excess<=0:break
			if int(rows[i][0])!=k:continue
			var take:=mini(excess,int(rows[i][1]))
			rows[i][1]-=take;excess-=take
			if int(rows[i][1])==0:rows[i]=EMPTY.duplicate()
	current=counts(rows)
	# Existing partial stacks first, then free physical cells; overflow only
	# represents already-owned aggregate legacy stock, never authorizes pick-up.
	var keys:=desired.keys();keys.sort()
	for k:int in keys:
		var missing:=int(desired[k])-int(current.get(k,0))
		if missing<=0:continue
		for phase in range(2):
			for i in range(rows.size()):
				if missing<=0:break
				if (phase==0 and int(rows[i][0])!=k) or (phase==1 and int(rows[i][0])!=0):continue
				var n:=mini(missing,limit(k)-int(rows[i][1]))
				if n>0:rows[i]=[k,int(rows[i][1])+n];missing-=n
		while missing>0 and rows.size()<4096:
			var n:=mini(missing,limit(k));rows.append([k,n]);missing-=n
	return trim(rows)
static func room(rows:Array,kind:int)->int:
	if rows.size()>CAPACITY:return 0
	var n:=0
	for row:Array in rows:
		if int(row[0])==0:n+=limit(kind)
		elif int(row[0])==kind:n+=limit(kind)-int(row[1])
	return n
static func reposition(rows:Array,source:int,target:int,kind:int,amount:int)->Array:
	if source<0 or source>=rows.size() or target<0 or target>=CAPACITY or source==target:return []
	if rows.size()>CAPACITY and source>=CAPACITY and int(rows[target][0])!=0:return []
	if int(rows[source][0])!=kind or int(rows[source][1])!=amount:return []
	var next:=rows.duplicate(true)
	var dest:Array=next[target].duplicate();var src:Array=next[source].duplicate()
	if int(dest[0])==kind and kind not in DURABLE_IDS:
		var n:=mini(int(src[1]),limit(kind)-int(dest[1]))
		if n<=0:return []
		next[target]=[kind,int(dest[1])+n];next[source]=[kind,int(src[1])-n] if int(src[1])>n else EMPTY.duplicate()
	else:
		next[target]=src;next[source]=dest
	return trim(next)
static func offset(rows:Array,index:int,kind:int)->int:
	var n:=0
	for i in range(mini(index,rows.size())):
		if int(rows[i][0])==kind:n+=int(rows[i][1])
	return n
static func order_durable(tools:Dictionary,old:Array,new:Array,source:int,target:int,slot_ids:Array)->Dictionary:
	# All same-kind durable cells are one item. Arrays store hotbar tools
	# first, then backpack tools in physical index order.
	var out:=tools.duplicate(true)
	var ids:Array=[source,target]
	var old_kinds:Array=[int(old[source][0]),int(old[target][0])]
	if old_kinds[0]==old_kinds[1] and old_kinds[0] in DURABLE_IDS:
		var k:int=old_kinds[0];var uses:Array=out.get(k,[])
		var hot:=slot_ids.count(k)
		var a:=hot+offset(old,source,k);var b:=hot+offset(old,target,k)
		if a>=uses.size() or b>=uses.size():return {}
		var wear:Variant=uses[a];uses[a]=uses[b];uses[b]=wear
		out[k]=uses
	else:
		for j in range(2):
			var k:int=old_kinds[j]
			if k not in DURABLE_IDS:continue
			var uses:Array=out.get(k,[])
			var hot:=slot_ids.count(k)
			var a:=hot+offset(old,int(ids[j]),k)
			var b:=hot+offset(new,int(ids[1-j]),k)
			if a>=uses.size() or b>=uses.size():return {}
			var value:Variant=uses.pop_at(a);uses.insert(b,value);out[k]=uses
	return out
