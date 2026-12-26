extends RefCounted
# Stable item/block IDs. Original oak keeps every previous identifier.
const WOODS:=[5,84,88]
const PLANKS:=[10,85,89]
const LEAVES:=[6,86,90]
const SAPLINGS:=[9,87,91]
const DOORS:=[24,92,96]
const EXTRA_WOODS:=[84,88]
const EXTRA_PLANKS:=[85,89]
const EXTRA_LEAVES:=[86,90]
const EXTRA_SAPLINGS:=[87,91]
const EXTRA_DOORS:=[92,96]
const EXTRA_DOOR_BASES:=[92,93,96,97]
const EXTRA_DOOR_TOPS:=[94,95,98,99]
const EXTRA_DOOR_OPEN:=[93,95,97,99]
const EXTRA_DOOR_PARTS:=[92,93,94,95,96,97,98,99]
const EXTRA_ITEMS:=EXTRA_WOODS+EXTRA_PLANKS+EXTRA_LEAVES+EXTRA_SAPLINGS+EXTRA_DOORS
const EXTRA_FULL_BLOCKS:=EXTRA_WOODS+EXTRA_PLANKS+EXTRA_LEAVES
const EXTRA_BLOCKS:=EXTRA_FULL_BLOCKS+EXTRA_DOOR_PARTS
const EXTRA_PLACEABLE:=EXTRA_FULL_BLOCKS+EXTRA_DOORS
const EXTRA_MATERIALS:=EXTRA_FULL_BLOCKS
const SPECIES_NAMES:=["Carvalho","Ipê","Pinheiro"]

static func species_of(kind:int)->int:
	for group:Array in [WOODS,PLANKS,LEAVES,SAPLINGS]:
		var i:=group.find(kind)
		if i>=0:return i
	if kind==24 or kind in [25,33,34,79,80,81,82]:return 0
	if kind in [92,93,94,95]:return 1
	if kind in [96,97,98,99]:return 2
	return -1

static func canonical_material(kind:int)->int:
	for group:Array in [WOODS,PLANKS,LEAVES]:
		if kind in group:return int(group[0])
	return kind

static func wood_name(kind:int)->String:
	var sp:=species_of(kind)
	if sp<0:return ""
	var name:String=SPECIES_NAMES[sp]
	if kind in WOODS:return "Tronco de "+name
	if kind in PLANKS:return "Tábuas de "+name
	if kind in LEAVES:return "Folhas de "+name
	if kind in SAPLINGS:return "Muda de "+name
	if kind in DOORS or kind in EXTRA_DOOR_PARTS or kind in [25,33,34]:
		return "Porta de "+name+(" aberta" if kind in [25,34]+EXTRA_DOOR_OPEN else "")
	return ""

# Atlas tiles are one-based, preserving all original 15 tiles.
static func tile(kind:int,top:bool=false)->int:
	var sp:=species_of(kind)
	if sp<=0:return 6 if kind in WOODS else 7 if kind in LEAVES else 8
	var first:=16+(sp-1)*4
	if kind in WOODS:return first+1 if top else first
	if kind in LEAVES:return first+2
	return first+3

static func door_tile(kind:int)->int:
	var sp:=species_of(kind)
	return 8 if sp<1 else tile(PLANKS[sp])

static func normal_door_item(kind:int)->int:
	var sp:=species_of(kind)
	return DOORS[sp] if sp>=0 else 24

static func door_for_species(sp:int)->int:
	return DOORS[clampi(sp,0,DOORS.size()-1)]

# Resolve generic wood inputs using exact available typed stock. Choose a
# combination that supports the largest number of identical craft batches.
# No material is converted in stock; the result is real consumed IDs.
static func resolve_group(pattern:Array,group:Array,stocks:Dictionary)->Array:
	var out:=pattern.duplicate()
	var base:=int(group[0])
	var need:=pattern.count(base)
	if need==0:return out
	var max_batches:=0
	for kind:int in group:max_batches+=int(stocks.get(kind,0))
	max_batches=int(max_batches/need)
	var lo:=0;var hi:=max_batches+1
	while hi-lo>1:
		var mid:=int((hi+lo)/2)
		var total:=0
		for kind:int in group:total+=int(int(stocks.get(kind,0))/mid)
		if total>=need:lo=mid
		else:hi=mid
	var capacity:Dictionary={}
	for kind:int in group:capacity[kind]=int(int(stocks.get(kind,0))/maxi(lo,1))
	for i in range(out.size()):
		if int(out[i])!=base:continue
		for kind:int in group:
			if int(capacity[kind])>0:
				out[i]=kind;capacity[kind]=int(capacity[kind])-1
				break
	return out
