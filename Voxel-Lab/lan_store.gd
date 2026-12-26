extends RefCounted
const SPECIES=preload("res://wood_species.gd")
const RABBIT_SAVE=preload("res://rabbit_save.gd")
const TUFTS=preload("res://grass_tufts.gd")
const WOLF=preload("res://wolf_clothing.gd")
const EQUIP=preload("res://armor_equipment.gd")
const SEEDS=preload("res://world_seeds.gd")
const INFERNO=preload("res://inferno_generator.gd")
const TREE_LOOT=preload("res://tree_loot.gd")
const FURNACE_QUEUE=preload("res://furnace_queue.gd")
# Isolated save format for the LAN host and the guest device identity.
const FORMAT := "clareira-lan-v3"
const PREVIOUS_FORMAT := "clareira-lan-v2"
const LEGACY_FORMAT := "clareira-lan-v1"
const ID_FORMAT := "clareira-device-v1"
const MAX_EDITS := 20000
const MAX_CROPS := 256
const MAX_SAPLINGS:=128
const MAX_PLANTED_TREES:=512
const MAX_PROFILES := 64
const MAX_STOCK := 1000000
const MAX_GROUND_ITEMS := 4096
const GROUND_STACK := 64
const GROUND_MAGNET_RADIUS := 1.35
const ROOF := 49
const ROOF_MOUNT_NORMAL := 4
const ROOF_MOUNT_INVERTED := 9
const BED_HAY := 37
const BED_HAY_HEAD := 38
const BED_LEATHER := 77
const BED_LEATHER_HEAD := 78
const WINDOW_DOOR:=79
const WINDOW_DOOR_OPEN:=80
const WINDOW_DOOR_TOP:=81
const WINDOW_DOOR_TOP_OPEN:=82
const RABBIT_RUG:=83
const RUG_SUPPORT:=[1,2,3,4,5,10,15,40,41,46,47,65]+SPECIES.EXTRA_WOODS+SPECIES.EXTRA_PLANKS
const RUG_PATTERN:=[66,66,0,0,0,0,0,0,0]
const MAX_ITEM_KIND:=99
const MAX_BLOCK_KIND:=99
const DOOR_ITEMS:=[24,WINDOW_DOOR]+SPECIES.EXTRA_DOORS
const DOOR_BASES:=[24,25,WINDOW_DOOR,WINDOW_DOOR_OPEN]+SPECIES.EXTRA_DOOR_BASES
const DOOR_TOPS:=[33,34,WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN]+SPECIES.EXTRA_DOOR_TOPS
const DOOR_PARTS:=DOOR_BASES+DOOR_TOPS
const DOOR_OPEN_PARTS:=[25,34,WINDOW_DOOR_OPEN,WINDOW_DOOR_TOP_OPEN]+SPECIES.EXTRA_DOOR_OPEN
const WINDOW_DOOR_PARTS:=[WINDOW_DOOR,WINDOW_DOOR_OPEN,WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN]
const WINDOW_DOOR_PATTERNS:=[[47,47,0,10,10,0,10,10,0],[0,47,47,0,10,10,0,10,10]]

static func door_item(kind:int)->int:
	return WINDOW_DOOR if kind in WINDOW_DOOR_PARTS else SPECIES.normal_door_item(kind)

static func door_top(base:int)->int:
	return base+2 if base in [WINDOW_DOOR,WINDOW_DOOR_OPEN]+SPECIES.EXTRA_DOOR_BASES else base+9

static func door_base_kind(top:int)->int:
	return top-2 if top in [WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN]+SPECIES.EXTRA_DOOR_TOPS else top-9
const BED_ITEMS := [BED_HAY,BED_LEATHER]
const BED_PARTS := [BED_HAY,BED_HAY_HEAD,BED_LEATHER,BED_LEATHER_HEAD]
const BLOCKS := [1,2,3,5,6,10,15,24,25,26,27,28,29,30,31,32,33,34,35,37,38,40,41,46,47,48,49,57,65,75,77,78,79,80,81,82,83]+SPECIES.EXTRA_BLOCKS
const ORIENTED := [24,25,27,28,29,30,31,32,33,34,35,37,38,49,57,77,78,79,80,81,82]+SPECIES.EXTRA_DOOR_PARTS
const TORCH_SUPPORT := [1,2,3,4,5,10,15,40,41,46,47]+SPECIES.EXTRA_WOODS+SPECIES.EXTRA_PLANKS
const WALL_SIGN_SUPPORT:=[1,2,3,4,5,10,15,40,41,47,65,75]+SPECIES.EXTRA_WOODS+SPECIES.EXTRA_PLANKS
const TORCH_NORMALS := [Vector3i.UP,Vector3i.RIGHT,Vector3i.LEFT,Vector3i.BACK,Vector3i.FORWARD]
const MINING_TOOL_IDS := [17,18,19,20,21,22,72,76]
const BUCKET_IDS := [12,13,63,64]
const TOOL_IDS := [12,13,14,16,17,18,19,20,21,22,23,50,51,52,53,54,55,63,64,68,69,70,71,72,76]
const MAX_WATER_SOURCES := 32
const BIOME_WATER=preload("res://biome_water.gd")
const RIVER_VALLEYS=preload("res://river_valleys.gd")
const DISTRIBUTED_WATER=preload("res://distributed_water.gd")
static var distributed_water_validation:RefCounted
static var cached_valley_seed:=0
static var cached_valley_levels:Dictionary={}
const BIOME_V4=preload("res://biome_transition_prototype.gd")
const POND := Vector2i(-10,-7)
const MAX_TOOL_STACK := 64
const ITEMS := [1,2,3,5,6,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,26,27,29,30,31,32,35,36,37,40,41,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,76,77,79,83]+SPECIES.EXTRA_ITEMS
const RANGED_PATTERNS:={54:[10,43,10,10,10,10,0,10,0],55:[0,11,6,11,0,6,0,11,6],56:[0,3,0,0,11,0,0,6,0]}
const CROP_SEEDS := [44,58,60]
const CROP_FOOD := {44:45,58:59,60:61}
const MAX_SIGNS := 512
const SIGN_LIMIT := 40
const MAX_FURNACES := 512
const MAX_CHESTS := 512
const CHEST_SLOTS := 28
# Accept preexisting overflow for recovery. The runtime rejects deposits until
# at most CHEST_SLOTS remain. Item IDs are still checked and must be unique.
const CHEST_SAVE_MAX_SLOTS := 64
const CHEST_STACK := 64
const DEFAULT_SLOTS := [1,2,3,5,6,10]

# Storage remains an aggregate by kind on disk/wire. Each 64 items consume
# one of the physical slots; a partial final stack consumes one slot too.
# Both the LAN count-only dictionary and solo [count, uses] are supported.
static func chest_count(items: Dictionary,kind: int) -> int:
	var value: Variant=items.get(kind,0)
	return maxi(0,int(value[0] if value is Array else value))

static func chest_occupied_slots(items: Dictionary) -> int:
	var occupied:=0
	for kind: int in items:
		occupied+=ceili(float(chest_count(items,kind))/CHEST_STACK)
	return occupied

static func chest_room(items: Dictionary,kind: int) -> int:
	var occupied:=chest_occupied_slots(items)
	if occupied>CHEST_SLOTS: return 0
	var partial:=posmod(chest_count(items,kind),CHEST_STACK)
	return (CHEST_SLOTS-occupied)*CHEST_STACK+(CHEST_STACK-partial if partial>0 else 0)

# Player inventory is a single physical 5×4 grid. Old saves remain
# aggregate counts; no migration deletes or truncates legacy excess.
const INVENTORY_SLOTS:=20
const INVENTORY_STACK:=64
const INVENTORY_DURABLE_IDS:=[12,13,14,16,17,18,19,20,21,22,23,50,51,52,53,54,55,63,64,68,69,70,71,72,76]

static func inventory_stack_size(kind:int)->int:
	return 1 if kind in INVENTORY_DURABLE_IDS else INVENTORY_STACK

static func inventory_occupied(inv:Dictionary)->int:
	var occupied:=0
	for kind:int in inv:
		occupied+=ceili(float(maxi(0,int(inv[kind])))/inventory_stack_size(kind))
	return occupied

# Hotbar allocation is an ownership partition of existing inventory totals.
# Slot counts never exceed stock. Backpack remains 20 compact physical stacks.
const HOTBAR_SLOTS:=6
# Solo already supports these catalog kinds, while LAN profile validation
# independently rejects IDs not supported by the host protocol.
const HOTBAR_ITEMS:=ITEMS

static func hotbar_backpack(inv:Dictionary,slots:Array,amounts:Array)->Dictionary:
	var bag:=inv.duplicate()
	for i in range(mini(slots.size(),amounts.size())):
		var kind:=int(slots[i])
		if kind<=0:continue
		bag[kind]=maxi(0,int(bag.get(kind,0))-maxi(0,int(amounts[i])))
	return bag

static func hotbar_counts_valid(inv:Dictionary,slots:Variant,amounts:Variant)->bool:
	if not slots is Array or not amounts is Array or slots.size()!=HOTBAR_SLOTS or amounts.size()!=HOTBAR_SLOTS:return false
	var allocated:Dictionary={}
	for i in range(HOTBAR_SLOTS):
		if not whole(slots[i],0,255) or not whole(amounts[i],0,INVENTORY_STACK):return false
		var kind:=int(slots[i])
		var amount:=int(amounts[i])
		if kind==0:
			if amount!=0:return false
			continue
		if kind not in HOTBAR_ITEMS or amount<1 or amount>inventory_stack_size(kind):return false
		allocated[kind]=int(allocated.get(kind,0))+amount
		if int(allocated[kind])>int(inv.get(kind,0)):return false
	return true

# Legacy profile refs have no quantities. Allocate at most one actual stack
# per ref from stock, without creating any stock, and clear empty references.
static func hotbar_reconcile(inv:Dictionary,slots:Array=[],amounts:Array=[],spill:bool=true)->Dictionary:
	var actual_slots:Array[int]=[]
	var actual_amounts:Array[int]=[]
	var remaining:=inv.duplicate()
	for i in range(HOTBAR_SLOTS):
		var kind:=int(slots[i]) if i<slots.size() else 0
		var requested:=int(amounts[i]) if amounts.size()==HOTBAR_SLOTS else inventory_stack_size(kind)
		var amount:=0
		if kind in HOTBAR_ITEMS:
			amount=clampi(requested,0,mini(inventory_stack_size(kind),maxi(0,int(remaining.get(kind,0)))))
		actual_slots.append(kind if amount>0 else 0)
		actual_amounts.append(amount)
		if amount>0:remaining[kind]=int(remaining[kind])-amount
	# Only when a new receipt cannot fit the 20 backpack stacks, use actual
	# free/partial hotbar slots. Never truncate a legacy overflowing bag.
	if spill and inventory_occupied(remaining)>INVENTORY_SLOTS:
		for i in range(HOTBAR_SLOTS):
			if actual_slots[i]<=0:continue
			var kind:=actual_slots[i]
			var move:=mini(inventory_stack_size(kind)-actual_amounts[i],int(remaining.get(kind,0)))
			if move<=0:continue
			actual_amounts[i]+=move
			remaining[kind]=int(remaining[kind])-move
			if inventory_occupied(remaining)<=INVENTORY_SLOTS:break
		for i in range(HOTBAR_SLOTS):
			if inventory_occupied(remaining)<=INVENTORY_SLOTS:break
			if actual_slots[i]!=0:continue
			var kind:=0
			# Deterministic ordering, including tools, across all peers.
			for candidate:int in HOTBAR_ITEMS:
				if int(remaining.get(candidate,0))>0:
					kind=candidate
					break
			if kind==0:break
			var move:=mini(inventory_stack_size(kind),int(remaining.get(kind,0)))
			actual_slots[i]=kind
			actual_amounts[i]=move
			remaining[kind]=int(remaining[kind])-move
	return {"slots":actual_slots,"amounts":actual_amounts,"backpack":remaining}

const BAG=preload("res://bag_slots.gd")

static func physical_layout(inv:Dictionary,slots:Array=[],amounts:Array=[],bag_rows:Array=[],spill:bool=true)->Dictionary:
	var layout:=hotbar_reconcile(inv,slots,amounts,false)
	var rows:=BAG.reconcile(layout["backpack"],bag_rows)
	# Existing aggregate-only legacy profiles use the original deterministic
	# spill rule before creating slot metadata. Once physical slots exist,
	# only the actual overflowing tail may move into free hotbar cells.
	if spill and (bag_rows.is_empty() or BAG.occupied(bag_rows)==0) and inventory_occupied(layout["backpack"])>INVENTORY_SLOTS:
		layout=hotbar_reconcile(inv,layout["slots"],layout["amounts"],true)
		rows=BAG.reconcile(layout["backpack"])
	elif spill and rows.size()>INVENTORY_SLOTS:
		var ids:Array=layout["slots"];var counts:Array=layout["amounts"]
		for i in range(rows.size()-1,INVENTORY_SLOTS-1,-1):
			var kind:=int(rows[i][0])
			if kind<=0:continue
			for phase in range(2):
				for h in range(HOTBAR_SLOTS):
					if int(rows[i][1])<=0:break
					if (phase==0 and int(ids[h])!=kind) or (phase==1 and int(ids[h])!=0):continue
					var moved:=mini(int(rows[i][1]),inventory_stack_size(kind)-int(counts[h]))
					if moved<=0:continue
					ids[h]=kind;counts[h]=int(counts[h])+moved
					rows[i][1]-=moved
					if int(rows[i][1])==0:rows[i]=BAG.EMPTY.duplicate()
					if int(rows[i][0])==0:break
		layout=hotbar_reconcile(inv,ids,counts,false)
		rows=BAG.reconcile(layout["backpack"],rows)
	layout["bag_rows"]=rows
	return layout

# Automatic spill must not silently swap two worn instances. Existing hotbar
# tokens stay attached to their cell. Legacy allocation moves first bag
# instances, while the physical spill path fills from the overflowing tail.
static func physical_spill_tool_order(tools:Dictionary,old:Dictionary,next:Dictionary,legacy:bool=false)->Dictionary:
	var out:=tools.duplicate(true)
	for kind:int in tools:
		var previous:Array=[]
		var bag:Array=tools[kind].duplicate()
		for i in range(HOTBAR_SLOTS):
			if int(old["slots"][i])==kind:
				if bag.is_empty():return {}
				previous.append(bag.pop_front())
			else:previous.append(null)
		var wear:Array=[]
		for i in range(HOTBAR_SLOTS):
			if int(next["slots"][i])!=kind:continue
			if previous[i]!=null:wear.append(previous[i])
			elif bag.is_empty():return {}
			else:wear.append(bag.pop_front() if legacy else bag.pop_back())
		wear.append_array(bag)
		if wear.size()!=tools[kind].size():return {}
		out[kind]=wear
	return out

static func physical_bag_move(inv:Dictionary,slots:Array,amounts:Array,bag_rows:Array,source:int,target:int,kind:int,amount:int,bag_source:int=-1,bag_target:int=-1)->Dictionary:
	if source<0 or source>HOTBAR_SLOTS or target<0 or target>HOTBAR_SLOTS:return {}
	var current:=physical_layout(inv,slots,amounts,bag_rows,false)
	var rows:Array=current["bag_rows"]
	if source==0 and target==0:
		var moved:=BAG.reposition(rows,bag_source,bag_target,kind,amount)
		if moved.is_empty():return {}
		current["bag_rows"]=moved
		return current
	if source==0 and bag_source>=0:
		if bag_source>=rows.size() or int(rows[bag_source][0])!=kind or amount>int(rows[bag_source][1]):return {}
	# Exact hotbar -> backpack swaps must update both physical containers.
	if source>0 and target==0 and bag_target>=0:
		if bag_target>=INVENTORY_SLOTS or rows.size()>INVENTORY_SLOTS or int(slots[source-1])!=kind or amount>int(amounts[source-1]):return {}
		var here:Array=rows[bag_target]
		if int(here[0])>0 and (int(here[0])!=kind or kind in INVENTORY_DURABLE_IDS):
			if amount!=int(amounts[source-1]):return {}
			var ids:=slots.duplicate();var counts:=amounts.duplicate()
			ids[source-1]=int(here[0]);counts[source-1]=int(here[1])
			rows=rows.duplicate(true);rows[bag_target]=[kind,amount]
			if not hotbar_counts_valid(inv,ids,counts) or not BAG.matches(rows,hotbar_backpack(inv,ids,counts)):return {}
			return {"slots":ids,"amounts":counts,"bag_rows":rows,"bag_swap":true}
		var take:=mini(amount,inventory_stack_size(kind)-int(here[1]))
		if take<=0:return {}
		var ids:=slots.duplicate();var counts:=amounts.duplicate()
		counts[source-1]=int(counts[source-1])-take
		if int(counts[source-1])==0:ids[source-1]=0
		rows=BAG.place_exact(rows,bag_target,kind,take)
		if rows.is_empty():return {}
		return {"slots":ids,"amounts":counts,"bag_rows":rows}
	var next:=hotbar_move(inv,slots,amounts,source,target,kind,amount)
	if next.is_empty():return {}
	var after:=hotbar_backpack(inv,next["slots"],next["amounts"])
	if source==0 and bag_source>=0:
		var removed:=int(current["backpack"].get(kind,0))-int(after.get(kind,0))
		if removed>0:
			rows=BAG.remove_exact(rows,bag_source,kind,removed)
			if rows.is_empty():return {}
			# Swapped hotbar stack returns to the just-cleared source cell.
			var displaced:=int(slots[target-1])
			if displaced>0 and displaced!=kind and int(rows[bag_source][0])==0:
				var placed:=BAG.place_exact(rows,bag_source,displaced,int(amounts[target-1]))
				if not placed.is_empty():rows=placed
	var projection:=BAG.reconcile(after,rows)
	if projection.size()>INVENTORY_SLOTS and BAG.occupied(projection)>BAG.occupied(current["bag_rows"]):return {}
	next["bag_rows"]=projection
	return next

static func physical_tool_order(tools:Dictionary,old_slots:Array,old_bag:Array,new:Dictionary,source:int,target:int,kind:int,bag_offset:int=0,bag_source:int=-1,bag_target:int=-1)->Dictionary:
	var new_bag:Array=new["bag_rows"]
	if source==0 and target==0:return BAG.order_durable(tools,old_bag,new_bag,bag_source,bag_target,old_slots)
	# Build a token per physical old tool cell; move the two selected tokens
	# according to the real source/destination, then read them in new slot order.
	var held:Dictionary={};var bag:Dictionary={}
	for k:int in tools:
		var uses:Array=tools[k].duplicate()
		for i in range(old_slots.size()):
			if int(old_slots[i])==k and not uses.is_empty():held[i]=[k,uses.pop_front()]
		for i in range(old_bag.size()):
			if int(old_bag[i][0])==k and not uses.is_empty():bag[i]=[k,uses.pop_front()]
		if not uses.is_empty():return {} # malformed or unsupported enormous legacy tool overflow
	var actual_source:=bag_source
	if source==0 and actual_source<0 and kind in INVENTORY_DURABLE_IDS:
		var skipped:=0
		for i in range(old_bag.size()):
			if int(old_bag[i][0])!=kind:continue
			if skipped==bag_offset:actual_source=i;break
			skipped+=1
	var moving:Array=held.get(source-1,[]) if source>0 else bag.get(actual_source,[])
	var displaced:Array=held.get(target-1,[]) if target>0 else bag.get(bag_target,[]) if bag_target>=0 else []
	if source>0:held.erase(source-1)
	elif actual_source>=0:bag.erase(actual_source)
	if target>0:
		held.erase(target-1)
		if not moving.is_empty():held[target-1]=moving
	elif bag_target>=0:
		bag.erase(bag_target)
		if not moving.is_empty():bag[bag_target]=moving
	var returned:Array=[]
	if target==0 and bag_target<0 and not moving.is_empty():returned.append(moving)
	if not displaced.is_empty():
		if source>0 and (target>0 or bool(new.get("bag_swap",false))):held[source-1]=displaced
		elif source==0 and actual_source>=0 and int(new_bag[actual_source][0])==int(displaced[0]):bag[actual_source]=displaced
		else:returned.append(displaced)
	# Auto-return finds the actual newly allocated bag cell.
	for token:Array in returned:
		var placed:=false
		for i in range(new_bag.size()):
			if int(new_bag[i][0])==int(token[0]) and not bag.has(i):bag[i]=token;placed=true;break
		if not placed:return {}
	var out:Dictionary={}
	for k:int in tools:
		var wear:Array=[]
		for i in range(new["slots"].size()):
			if int(new["slots"][i])==k:
				if not held.has(i) or int(held[i][0])!=k:return {}
				wear.append(held[i][1])
		for i in range(new_bag.size()):
			if int(new_bag[i][0])==k:
				if not bag.has(i) or int(bag[i][0])!=k:return {}
				wear.append(bag[i][1])
		if wear.size()!=tools[k].size():return {}
		out[k]=wear
	return out

static func hotbar_pickup(inv:Dictionary,slots:Array,amounts:Array,kind:int,received:int)->Dictionary:
	var layout:=hotbar_reconcile(inv,slots,amounts,false)
	var ids:Array=layout["slots"]
	var counts:Array=layout["amounts"]
	var available:=mini(received,int(layout["backpack"].get(kind,0)))
	var size:=inventory_stack_size(kind)
	for phase in range(2):
		for i in range(HOTBAR_SLOTS):
			if available<=0:break
			if (phase==0 and int(ids[i])!=kind) or (phase==1 and int(ids[i])!=0):continue
			var add:=mini(available,size-int(counts[i]))
			if add<=0:continue
			ids[i]=kind
			counts[i]=int(counts[i])+add
			available-=add
	return hotbar_reconcile(inv,ids,counts)

static func hotbar_move(inv:Dictionary,slots:Array,amounts:Array,source:int,target:int,kind:int,amount:int)->Dictionary:
	# source/target zero refer to backpack, 1..6 to physical hotbar cells.
	if source<0 or source>HOTBAR_SLOTS or target<0 or target>HOTBAR_SLOTS or source==target or kind not in HOTBAR_ITEMS or amount<1:return {}
	if not hotbar_counts_valid(inv,slots,amounts):return {}
	var next_slots:=slots.duplicate()
	var next_amounts:=amounts.duplicate()
	var bag:=hotbar_backpack(inv,slots,amounts)
	var old_used:=inventory_occupied(bag)
	var source_amount:=int(bag.get(kind,0)) if source==0 else (int(amounts[source-1]) if int(slots[source-1])==kind else 0)
	if amount>source_amount:return {}
	if target==0:
		next_amounts[source-1]=source_amount-amount
		if int(next_amounts[source-1])==0:next_slots[source-1]=0
	else:
		var current:=int(slots[target-1])
		var held:=int(amounts[target-1])
		if current==kind and inventory_stack_size(kind)==1 and source>0 and amount==1:return {"slots":next_slots,"amounts":next_amounts}
		if current==kind or current==0:
			var moved:=mini(amount,inventory_stack_size(kind)-held)
			if moved<=0:return {}
			next_slots[target-1]=kind
			next_amounts[target-1]=held+moved
			if source>0:
				next_amounts[source-1]=source_amount-moved
				if int(next_amounts[source-1])==0:next_slots[source-1]=0
		elif source==0:
			if amount>inventory_stack_size(kind):return {}
			next_slots[target-1]=kind
			next_amounts[target-1]=amount
		else:
			if amount!=source_amount:return {}
			next_slots[target-1]=kind
			next_amounts[target-1]=source_amount
			next_slots[source-1]=current
			next_amounts[source-1]=held
	if not hotbar_counts_valid(inv,next_slots,next_amounts):return {}
	var new_used:=inventory_occupied(hotbar_backpack(inv,next_slots,next_amounts))
	if new_used>INVENTORY_SLOTS and new_used>old_used:return {}
	return {"slots":next_slots,"amounts":next_amounts}

static func hotbar_tool_index(slots:Array,slot:int,kind:int)->int:
	if slot<1 or slot>slots.size() or int(slots[slot-1])!=kind:return -1
	var offset:=0
	for i in range(slot-1):
		if int(slots[i])==kind:offset+=1
	return offset

# Existing durable instances retain their wear. Their order is the physical
# hotbar slot order for a given kind, followed by the backpack instance order.
# Exact physical exchange. Plan both records and wear before committing either.
# No backpack slot is used, even when the target is occupied by another kind.
static func chest_hotbar_row(layout:Dictionary,tools:Dictionary,slot:int)->Array:
	if slot<1 or slot>HOTBAR_SLOTS:return []
	var kind:=int(layout["slots"][slot-1]);var amount:=int(layout["amounts"][slot-1]);var wear:=0
	if kind in TOOL_IDS:
		var index:=hotbar_tool_index(layout["slots"],slot,kind)
		var uses:Array=tools.get(kind,[])
		if index<0 or index>=uses.size():return []
		wear=int(uses[index])
	return [kind,amount,wear]

static func chest_hotbar_exchange(inv:Dictionary,layout:Dictionary,tools:Dictionary,rows:Array,chest_index:int,hot_slot:int,from_hot:bool,expected_chest:Array,expected_hot:Array,allow_durable:bool)->Dictionary:
	if hot_slot<1 or hot_slot>HOTBAR_SLOTS or chest_index<0 or chest_index>=rows.size() or chest_index>=CHEST_SLOTS or rows.size()>CHEST_SLOTS:return {}
	var chest:Array=rows[chest_index].duplicate()
	var hot:=chest_hotbar_row(layout,tools,hot_slot)
	if hot.is_empty() or chest!=expected_chest or hot!=expected_hot:return {} # reject stale source AND destination
	var src:Array=hot if from_hot else chest
	var dst:Array=chest if from_hot else hot
	if int(src[0])==0:return {}
	for row:Array in [chest,hot]:
		var k:=int(row[0]);var n:=int(row[1]);var wear:=int(row[2])
		if k==0:
			if n!=0 or wear!=0:return {}
		elif k not in ITEMS or n<1 or n>inventory_stack_size(k):return {}
		elif k in TOOL_IDS:
			if not allow_durable or n!=1 or wear<1 or wear>tool_max(k):return {}
		elif wear!=0:return {}
	var new_chest:Array
	var new_hot:Array
	if int(src[0])==int(dst[0]) and int(src[0]) not in TOOL_IDS:
		var moved:=mini(int(src[1]),CHEST_STACK-int(dst[1]))
		if moved<=0:return {}
		var rest:Array=[int(src[0]),int(src[1])-moved,0] if int(src[1])>moved else [0,0,0]
		var added:Array=[int(dst[0]),int(dst[1])+moved,0]
		new_chest=added if from_hot else rest
		new_hot=rest if from_hot else added
	else:
		# Empty destinations and different occupied kinds exchange exact piles.
		# Two durable instances of the same kind exchange their distinct wear.
		new_chest=hot.duplicate();new_hot=chest.duplicate()
	var next_inv:=inv.duplicate();var next_tools:=tools.duplicate(true)
	var slots:Array=layout["slots"].duplicate();var amounts:Array=layout["amounts"].duplicate();var bag:Array=layout["bag_rows"].duplicate(true)
	var old_kind:=int(hot[0]);var new_kind:=int(new_hot[0])
	if old_kind>0:
		var remain:=int(next_inv.get(old_kind,0))-int(hot[1])
		if remain<0:return {}
		if remain==0:next_inv.erase(old_kind)
		else:next_inv[old_kind]=remain
		if old_kind in TOOL_IDS:
			var uses:Array=next_tools.get(old_kind,[])
			var off:=hotbar_tool_index(slots,hot_slot,old_kind)
			if uses.size()!=int(inv.get(old_kind,0)) or off<0 or off>=uses.size():return {}
			uses.remove_at(off)
			if uses.is_empty():next_tools.erase(old_kind)
			else:next_tools[old_kind]=uses
	slots[hot_slot-1]=new_kind;amounts[hot_slot-1]=int(new_hot[1])
	if new_kind>0:
		var count:=int(next_inv.get(new_kind,0))+int(new_hot[1])
		if count>MAX_STOCK:return {}
		if new_kind in TOOL_IDS:
			var uses:Array=next_tools.get(new_kind,[])
			var off:=hotbar_tool_index(slots,hot_slot,new_kind)
			if uses.size()!=int(next_inv.get(new_kind,0)) or off<0 or off>uses.size():return {}
			uses.insert(off,int(new_hot[2]));next_tools[new_kind]=uses
		next_inv[new_kind]=count
	if not hotbar_counts_valid(next_inv,slots,amounts) or not BAG.matches(bag,hotbar_backpack(next_inv,slots,amounts)):return {}
	var next_rows:=rows.duplicate(true);next_rows[chest_index]=new_chest
	return {"inventory":next_inv,"tools":next_tools,"slots":slots,"amounts":amounts,"bag_rows":bag,"rows":next_rows}

static func hotbar_reorder_tools(tools:Dictionary,old_slots:Array,new_slots:Array,source:int,target:int,kind:int,bag_offset:int=0,pickup:int=0)->Dictionary:
	var held:Dictionary={}
	var bags:Dictionary={}
	for item:int in tools:
		var uses:Array=tools[item].duplicate()
		for i in range(old_slots.size()):
			if int(old_slots[i])==item and not uses.is_empty():held[i+1]=[item,uses.pop_front()]
		bags[item]=uses
	if pickup>0:
		var bag:Array=bags.get(kind,[])
		var start:=maxi(0,bag.size()-pickup)
		for i in range(new_slots.size()):
			if int(new_slots[i])==kind and int(old_slots[i])!=kind and start<bag.size():
				held[i+1]=[kind,bag.pop_at(start)]
		bags[kind]=bag
	else:
		var moving:Array=[]
		var displaced:Array=held.get(target,[]) if target>0 else []
		if source>0:
			moving=held.get(source,[])
			held.erase(source)
		elif kind in INVENTORY_DURABLE_IDS:
			var bag:Array=bags.get(kind,[])
			if bag_offset>=0 and bag_offset<bag.size():moving=[kind,bag.pop_at(bag_offset)]
			bags[kind]=bag
		if target>0:
			held.erase(target)
			if not moving.is_empty():held[target]=moving
		elif not moving.is_empty():
			var bag:Array=bags.get(int(moving[0]),[])
			bag.append(moving[1])
			bags[int(moving[0])]=bag
		if not displaced.is_empty():
			if source>0:held[source]=displaced
			else:
				var bag:Array=bags.get(int(displaced[0]),[])
				bag.append(displaced[1])
				bags[int(displaced[0])]=bag
	var out:Dictionary={}
	for item:int in tools:
		var uses:Array=[]
		for i in range(new_slots.size()):
			var token:Array=held.get(i+1,[])
			if not token.is_empty() and int(token[0])==item:uses.append(token[1])
		uses.append_array(bags.get(item,[]))
		# A malformed request must never drop wear values.
		if uses.size()!=tools[item].size():return {}
		out[item]=uses
	return out

# Plan real debits before touching stock. Explicit dragged hotbar sources get
# priority; remaining requirements draw from the backpack, then hotbar.
static func physical_craft_bag_debits(bag_rows:Array,needs:Dictionary,hotbar_debits:Array,bag_debits:Array)->Dictionary:
	var rows:=bag_rows.duplicate(true)
	var remaining:=needs.duplicate()
	for row:Array in hotbar_debits:remaining[int(row[1])]=int(remaining.get(int(row[1]),0))-int(row[2])
	for row in bag_debits:
		if not row is Array or row.size()!=3 or not whole(row[0],0,4095) or not whole(row[1],1,255) or not whole(row[2],1,64):return {}
		var index:=int(row[0]);var kind:=int(row[1]);var amount:=int(row[2])
		if amount>int(remaining.get(kind,0)):return {}
		rows=BAG.remove_exact(rows,index,kind,amount)
		if rows.is_empty():return {}
		remaining[kind]=int(remaining[kind])-amount
	return {"rows":rows}

static func hotbar_debit_plan(inv:Dictionary,slots:Array,amounts:Array,needs:Dictionary,explicit:Array=[])->Dictionary:
	if not hotbar_counts_valid(inv,slots,amounts):return {}
	var ids:=slots.duplicate()
	var counts:=amounts.duplicate()
	var remaining:=needs.duplicate()
	var bag:=hotbar_backpack(inv,slots,amounts)
	for row in explicit:
		if not row is Array or row.size()!=3 or not whole(row[0],1,6) or not whole(row[1],1,255) or not whole(row[2],1,1664):return {}
		var i:=int(row[0])-1
		var kind:=int(row[1])
		var take:=int(row[2])
		if int(ids[i])!=kind or take>int(counts[i]) or take>int(remaining.get(kind,0)):return {}
		counts[i]=int(counts[i])-take
		remaining[kind]=int(remaining[kind])-take
		if int(counts[i])==0:ids[i]=0
	for kind:int in remaining:
		var lack:=maxi(0,int(remaining[kind])-int(bag.get(kind,0)))
		for i in range(ids.size()):
			if lack<=0:break
			if int(ids[i])!=kind:continue
			var take:=mini(lack,int(counts[i]))
			counts[i]=int(counts[i])-take
			lack-=take
			if int(counts[i])==0:ids[i]=0
		if lack>0:return {}
	return {"slots":ids,"amounts":counts}

# Consume one selected food and return exactly one container, as one transaction.
static func hotbar_container_return(inv:Dictionary,slots:Array,amounts:Array,food:int,container:int,source:int=0)->Dictionary:
	if int(inv.get(food,0))<=0:return {}
	var debits:Array=[[source,food,1]] if source>0 else []
	var layout:=hotbar_debit_plan(inv,slots,amounts,{food:1},debits)
	if layout.is_empty():return {}
	var trial:=inv.duplicate()
	trial[food]=int(trial[food])-1
	if int(trial[food])==0:trial.erase(food)
	if inventory_room(trial,container,layout["slots"],layout["amounts"])<1:return {}
	trial[container]=int(trial.get(container,0))+1
	var out:=hotbar_pickup(trial,layout["slots"],layout["amounts"],container,1)
	if not inventory_layout_fits(trial,out["slots"],out["amounts"]):return {}
	out["inventory"]=trial
	return out

static func inventory_room(inv:Dictionary,kind:int,slots:Array=[],amounts:Array=[],bag_rows:Array=[])->int:
	var physical:=slots.size()==HOTBAR_SLOTS and amounts.size()==HOTBAR_SLOTS
	var bag:=hotbar_backpack(inv,slots,amounts) if physical else inv
	var used:=inventory_occupied(bag)
	if used>INVENTORY_SLOTS:return 0
	var actual:=BAG.reconcile(bag,bag_rows) if not bag_rows.is_empty() else []
	if not actual.is_empty() and actual.size()>INVENTORY_SLOTS:return 0
	var count:=maxi(0,int(bag.get(kind,0)))
	var size:=inventory_stack_size(kind)
	var partial:=posmod(count,size)
	var room:=BAG.room(actual,kind) if not actual.is_empty() else (INVENTORY_SLOTS-used)*size+(size-partial if partial>0 else 0)
	if physical:
		for i in range(HOTBAR_SLOTS):
			if int(slots[i])==0:room+=size
			elif int(slots[i])==kind:room+=size-int(amounts[i])
	return maxi(0,mini(room,(MAX_TOOL_STACK if kind in INVENTORY_DURABLE_IDS else MAX_STOCK)-int(inv.get(kind,0))))

static func inventory_layout_fits(inv:Dictionary,slots:Array=[],amounts:Array=[],bag_rows:Array=[])->bool:
	if slots.size()!=HOTBAR_SLOTS or amounts.size()!=HOTBAR_SLOTS:return inventory_occupied(inv)<=INVENTORY_SLOTS
	var layout:=physical_layout(inv,slots,amounts,bag_rows)
	return layout["bag_rows"].size()<=INVENTORY_SLOTS and BAG.matches(layout["bag_rows"],layout["backpack"])

static func inventory_recipe_fits(inv:Dictionary,needs:Dictionary,result:int,amount:int,batches:int=1,slots:Array=[],amounts:Array=[],bag_rows:Array=[])->bool:
	if result<=0 or amount<=0 or batches<=0:return false
	var after:=inv.duplicate()
	var totals:Dictionary={}
	for kind:int in needs:totals[kind]=int(needs[kind])*batches
	var planned:=hotbar_debit_plan(inv,slots,amounts,totals) if slots.size()==HOTBAR_SLOTS and amounts.size()==HOTBAR_SLOTS else {}
	if slots.size()==HOTBAR_SLOTS and amounts.size()==HOTBAR_SLOTS and planned.is_empty():return false
	for kind:int in needs:
		var left:=int(after.get(kind,0))-int(needs[kind])*batches
		if left<0:return false
		after[kind]=left
	after[result]=int(after.get(result,0))+amount*batches
	if int(after[result])>(MAX_TOOL_STACK if result in INVENTORY_DURABLE_IDS else MAX_STOCK):return false
	return inventory_layout_fits(after,planned.get("slots",slots),planned.get("amounts",amounts),bag_rows)

static func inventory_recipe_limit(inv:Dictionary,needs:Dictionary,result:int,amount:int,maximum:int=1664,slots:Array=[],amounts:Array=[],bag_rows:Array=[])->int:
	if result<=0 or amount<=0 or needs.is_empty():return 0
	var spaces:=INVENTORY_SLOTS+(HOTBAR_SLOTS if slots.size()==HOTBAR_SLOTS and amounts.size()==HOTBAR_SLOTS else 0)
	var limit:=mini(maximum,floori(float(spaces*inventory_stack_size(result))/amount))
	for kind:int in needs:
		if int(needs[kind])<=0:return 0
		limit=mini(limit,floori(float(int(inv.get(kind,0)))/int(needs[kind])))
	for count in range(limit,0,-1):
		if inventory_recipe_fits(inv,needs,result,amount,count,slots,amounts,bag_rows):return count
	return 0

# Keep the remaining drop batches and their original expiration times.
static func inventory_remainder(batches:Array,taken:int)->Array:
	var remaining:Array=[]
	for batch:Array in batches:
		var remove:=mini(taken,int(batch[0]))
		taken-=remove
		var count:=int(batch[0])-remove
		if count>0:remaining.append([count,float(batch[1])])
	return remaining

# Deliberately separate chests encode 12..15; modulo 4 is the visual turn.
static func chest_orientation_valid(turn: int) -> bool:
	return turn in [0,1,2,3,12,13,14,15]

static func chest_neighbors(cell: Vector3i,turn: int,block: Callable,orient: Dictionary) -> Array[Vector3i]:
	var out: Array[Vector3i]=[]
	if turn<0 or turn>3: return out
	var side:=Vector3i.RIGHT if turn%2==0 else Vector3i.BACK
	for p: Vector3i in [cell-side,cell+side]:
		if block.call(p)==30 and int(orient.get(p,0))==turn: out.append(p)
	return out

static func chest_pair(cell: Vector3i,block: Callable,orient: Dictionary) -> Vector3i:
	if block.call(cell)!=30: return cell
	var turn:=int(orient.get(cell,0))
	var neighbors:=chest_neighbors(cell,turn,block,orient)
	if neighbors.size()!=1: return cell
	# Legacy triples are left independent rather than ambiguously merging.
	var other:=neighbors[0]
	if chest_neighbors(other,turn,block,orient).size()==1: return other
	return cell

static func chest_placement_allowed(cell: Vector3i,turn: int,block: Callable,orient: Dictionary) -> bool:
	if turn>=12: return true
	var neighbors:=chest_neighbors(cell,turn,block,orient)
	if neighbors.size()>1: return false
	return neighbors.is_empty() or chest_neighbors(neighbors[0],turn,block,orient).is_empty()

static func chest_cells(cell: Vector3i,block: Callable,orient: Dictionary) -> Array[Vector3i]:
	var pair:=chest_pair(cell,block,orient)
	if pair==cell: return [cell]
	if pair.x<cell.x or (pair.x==cell.x and pair.z<cell.z): return [pair,cell]
	return [cell,pair]

# The latch is modeled on local -Z. Face its nearest cardinal side toward the placer.
static func chest_turn_toward(cell: Vector3i,placer: Vector3,yaw: float) -> int:
	var toward:=placer-(Vector3(cell)+Vector3(.5,0,.5))
	if Vector2(toward.x,toward.z).length_squared()<.10:
		return posmod(roundi((yaw+PI)/(PI*.5)),4)
	return posmod(roundi(atan2(-toward.x,-toward.z)/(PI*.5)),4)

# 0..3 were ignored by the old solo torch model. Keep them upright.
static func torch_mount_for(normal: Vector3) -> int:
	if normal.length_squared()<.5: return -1
	var axis:=Vector3i.ZERO
	if absf(normal.y)>=absf(normal.x) and absf(normal.y)>=absf(normal.z): axis.y=1 if normal.y>0 else -1
	elif absf(normal.x)>=absf(normal.z): axis.x=1 if normal.x>0 else -1
	else: axis.z=1 if normal.z>0 else -1
	var index:=TORCH_NORMALS.find(axis)
	return 4+index if index>=0 else -1

static func torch_normal(mount: int) -> Vector3i:
	return TORCH_NORMALS[mount-4] if mount>=4 and mount<=8 else Vector3i.UP

# Ground signs keep turns 0..3. Wall mount is the clicked horizontal normal,
# using torch mount indices 5..8 but never the torch's slanted geometry.
static func wall_sign_mount(turn:int)->bool:
	return turn>=5 and turn<=8

static func sign_mount_for(normal:Vector3)->int:
	return torch_mount_for(normal)

static func sign_wall_turn(mount:int)->int:
	match mount:
		5:return 3 # outward +X
		6:return 1 # outward -X
		7:return 2 # outward +Z
		8:return 0 # outward -Z
	return posmod(mount,4)

static func sign_orientation_valid(turn:int)->bool:
	return (turn>=0 and turn<=3) or wall_sign_mount(turn)

static func wall_sign_cells(support:Vector3i,block_at:Callable,turns:Dictionary)->Array[Vector3i]:
	var result:Array[Vector3i]=[]
	for n:Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.BACK,Vector3i.FORWARD]:
		var p:=support+n
		var turn:=int(turns.get(p,0))
		if wall_sign_mount(turn) and torch_normal(turn)==n and int(block_at.call(p))==57:result.append(p)
	return result

static func torch_transform(mount: int) -> Transform3D:
	if mount<=4 or mount>8: return Transform3D.IDENTITY
	var outward:=Vector3(torch_normal(mount))
	var basis:=Basis(Vector3.UP.cross(outward),deg_to_rad(28.0))
	var center:=Vector3(.5,0,.5)
	return Transform3D(basis,center-outward*.46+Vector3.UP*.13-basis*center)

static func token() -> String:
	return Crypto.new().generate_random_bytes(32).hex_encode()

static func valid_token(value: Variant) -> bool:
	if not value is String or value.length()!=64: return false
	for i in range(value.length()):
		if not value[i] in "0123456789abcdef": return false
	return true

static func valid_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func whole(value: Variant,lo: int,hi: int) -> bool:
	return valid_number(value) and float(value)>=float(lo) and float(value)<=float(hi) and floorf(float(value))==float(value)

static func valid_cell(x: Variant,y: Variant,z: Variant) -> bool:
	return whole(x,-99999,99999) and whole(y,-11,24) and whole(z,-99999,99999)

static func valid_pose(p: Variant) -> bool:
	if not p is Array or p.size()!=5: return false
	for n in p:
		if not valid_number(n): return false
	return absf(float(p[0]))<100000.0 and absf(float(p[2]))<100000.0 and float(p[1])>-40.0 and float(p[1])<80.0 and absf(float(p[3]))<1000000.0 and absf(float(p[4]))<=1.6

static func inventory_from_rows(rows: Array) -> Dictionary:
	var result: Dictionary={}
	for row in rows: result[int(row[0])]=int(row[1])
	return result

# Immature harvest refunds one seed. Mature wheat yields one guaranteed seed
# plus an independent 25% second seed; other crops retain their original two.
# The LAN host is the only networked authority that calls the gameplay RNG.
static func harvest_seed_yield(seed_kind: int,ripe: bool) -> int:
	if not ripe: return 1
	if seed_kind==58: return 2 if randi_range(1,4)==1 else 1
	return 2

# Detached crops follow direct harvest's yield, but become ground loot.
# Capacity must be checked for the maximum before invoking this RNG.
static func harvest_ground_yield(seed_kind:int,ripe:bool)->Array[int]:
	var result:Array[int]=[]
	for _i in range(harvest_seed_yield(seed_kind,ripe)):
		result.append(seed_kind)
	if ripe:result.append(int(CROP_FOOD[seed_kind]))
	return result

# Apple frequency stays the original rule. The tree owner supplies the
# immutable per-life sapling entitlement for this natural leaf.
static func natural_leaf_loot(cell: Vector3i,sapling:bool=false,species:int=0) -> Array[int]:
	var result: Array[int]=[]
	if species==0 and absi(hash(cell))%18==0: result.append(8)
	if sapling: result.append(SPECIES.SAPLINGS[species])
	return result

static func inventory_rows(inv: Dictionary) -> Array:
	var rows: Array=[]
	for kind: int in ITEMS:
		if int(inv.get(kind,0))>0: rows.append([kind,int(inv[kind])])
	return rows

static func clean_name(raw: String) -> String:
	var result: String=""
	for i in range(mini(raw.length(),32)):
		var cp:=raw.unicode_at(i)
		if (cp>=48 and cp<=57) or (cp>=65 and cp<=90) or (cp>=97 and cp<=122) or (cp>=192 and cp<=255) or cp in [32,45,95]:
			result+=raw[i]
		if result.length()>=16: break
	return result.strip_edges()

static func clean_sign(raw: String) -> String:
	var result:String=""
	for i in range(mini(raw.length(),160)):
		var cp:=raw.unicode_at(i)
		if cp<32 or (cp>=127 and cp<=159) or (cp>=8203 and cp<=8207) or (cp>=8234 and cp<=8238) or (cp>=8294 and cp<=8297): continue
		result+=raw[i]
		if result.length()>=SIGN_LIMIT: break
	return result.strip_edges()

static func tool_max(kind: int) -> int:
	if kind==72:return 180
	if kind==54:return 55
	if kind==55:return 45
	if kind in EQUIP.ITEMS:return int(EQUIP.DURABILITY[kind])
	if kind==14: return 40
	if kind in [12,13]: return 4
	if kind in [63,64]: return 20
	return 90 if kind in [18,20,22,23] else 30

static func valid_tools(rows: Variant,inventory: Dictionary) -> bool:
	if not rows is Array or rows.size()>TOOL_IDS.size(): return false
	var seen: Dictionary={}
	for row in rows:
		if not row is Array or row.size()!=2 or (not whole(row[0],12,76) or int(row[0]) not in TOOL_IDS) or not row[1] is Array: return false
		var kind:=int(row[0])
		if seen.has(kind) or row[1].is_empty() or row[1].size()>MAX_TOOL_STACK or row[1].size()!=int(inventory.get(kind,0)): return false
		for uses in row[1]:
			if not whole(uses,1,tool_max(kind)): return false
		seen[kind]=true
	for kind: int in TOOL_IDS:
		if int(inventory.get(kind,0))>0 and not seen.has(kind): return false
	return true

static func tool_rows(tools: Dictionary) -> Array:
	var rows: Array=[]
	for kind: int in TOOL_IDS:
		var uses: Array=tools.get(kind,[])
		if not uses.is_empty(): rows.append([kind,uses.duplicate()])
	return rows

static func tools_from_rows(rows: Array) -> Dictionary:
	var tools: Dictionary={}
	for row in rows:
		var uses: Array=[]
		for usage in row[1]: uses.append(int(usage))
		tools[int(row[0])]=uses
	return tools

static func bed_item(kind:int)->int:
	return BED_LEATHER if kind in [BED_LEATHER,BED_LEATHER_HEAD] else BED_HAY

static func bed_head(item:int)->int:
	return BED_LEATHER_HEAD if item==BED_LEATHER else BED_HAY_HEAD

static func bed_direction(turn: int) -> Vector3i:
	return [Vector3i.BACK,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.LEFT][posmod(turn,4)]

static func valid_profile(record: Variant) -> bool:
	if not record is Dictionary: return false
	if record.has("display_name") and (not record["display_name"] is String or clean_name(record["display_name"])!=record["display_name"]): return false
	if record.has("preferred_slot") and not whole(record["preferred_slot"],1,8): return false
	if not valid_pose(record.get("pose",null)) or not whole(record.get("health",null),1,100): return false
	for field in ["oxygen","drown_timer","hunger","starving_timer"]:
		if record.has(field):
			var value: Variant=record[field]
			if not valid_number(value) or float(value)<0.0: return false
			if field in ["oxygen","hunger"] and float(value)>100.0: return false
			if field=="drown_timer" and float(value)>=1.0: return false
			if field=="starving_timer" and float(value)>=5.0: return false
	var bed: Variant=record.get("bed_spawn",[])
	if not bed is Array or (not bed.is_empty() and (bed.size()!=3 or not valid_cell(bed[0],bed[1],bed[2]))): return false
	if not whole(record.get("selected",null),1,6): return false
	var slots: Variant=record.get("slots",null)
	if not slots is Array or slots.size()!=6: return false
	for slot in slots:
		if not whole(slot,0,MAX_ITEM_KIND) or (int(slot)!=0 and int(slot) not in ITEMS): return false
	var rows: Variant=record.get("inventory",null)
	if not rows is Array or rows.size()>ITEMS.size(): return false
	var seen: Dictionary={}
	for row in rows:
		if not row is Array or row.size()!=2 or not whole(row[0],1,MAX_ITEM_KIND) or int(row[0]) not in ITEMS or not whole(row[1],1,MAX_STOCK): return false
		if seen.has(int(row[0])): return false
		seen[int(row[0])]=true
	if record.has("hotbar_amounts") and not hotbar_counts_valid(inventory_from_rows(rows),slots,record["hotbar_amounts"]):return false
	if record.has("backpack_slots") and not BAG.valid_shape(record["backpack_slots"]):return false
	return EQUIP.valid(record.get("wolf_armor",[])) and valid_tools(record.get("tools",[]),inventory_from_rows(rows))

static func valid_water_rows(custom: Variant,removed: Variant,terrain_generation:int=1,seed:int=0) -> bool:
	if terrain_generation not in [1,2,3,4,5,6,7,8,9,10,11,12] or (terrain_generation in [5,6,7,8,9,10,11,12] and not SEEDS.valid(seed)): return false
	var removal_limit:int=DISTRIBUTED_WATER.REMOVED_LIMIT if terrain_generation in [9,10] else 81+(BIOME_WATER.MAX_SOURCES if terrain_generation in [3,4,5,6,7,8] else 0)
	if terrain_generation in [11,12]:removal_limit=INFERNO.REMOVED_LIMIT
	if not custom is Array or not removed is Array or custom.size()>MAX_WATER_SOURCES or removed.size()>removal_limit: return false
	var valley_levels:Dictionary={}
	if terrain_generation in [9,10] and not removed.is_empty() and (distributed_water_validation==null or distributed_water_validation.seed!=seed):distributed_water_validation=DISTRIBUTED_WATER.new(seed)
	if terrain_generation in [6,7,8] and not removed.is_empty():
		if cached_valley_seed!=seed:
			cached_valley_seed=seed
			cached_valley_levels=RIVER_VALLEYS.prepare(seed)["levels"]
		valley_levels=cached_valley_levels
	for index: int in range(2):
		var rows: Array=custom if index==0 else removed
		var seen: Dictionary={}
		for row in rows:
			if not row is Array or row.size()!=3 or not valid_cell(row[0],row[1],row[2]): return false
			var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if seen.has(cell): return false
			seen[cell]=true
			if terrain_generation in [11,12]:
				if index==1 and not INFERNO.spring_source(cell,seed):return false
				if index==0 and INFERNO.block_at(cell.x,cell.y,cell.z,seed)==INFERNO.LAVA:return false
				continue
			if index==1:
				var pond_ok:=cell.y==0 and Vector2(cell.x-POND.x,cell.z-POND.y).length()<4.8
				var river_ok:=int(valley_levels.get(Vector2i(cell.x,cell.z),-999))==cell.y if terrain_generation in [6,7,8] else (terrain_generation in [3,4,5] and BIOME_WATER.natural_source_cell(cell,seed if terrain_generation==5 else 0))
				if terrain_generation in [9,10]:river_ok=distributed_water_validation!=null and distributed_water_validation.natural_source(cell)
				if not pond_ok and not river_ok:return false
	return true

static func valid_sapling_rows(plants:Variant,planted:Variant) -> bool:
	if not plants is Array or not planted is Array or plants.size()>MAX_SAPLINGS or planted.size()>MAX_PLANTED_TREES: return false
	var seen:Dictionary={}
	for row in plants:
		if not row is Array or row.size() not in [4,5] or (row.size()==5 and not whole(row[4],1,2)) or not valid_cell(row[0],row[1],row[2]) or int(row[1])>=18 or not whole(row[0],-99998,99997) or not whole(row[2],-99998,99997) or not valid_number(row[3]) or float(row[3])<0.0 or float(row[3])>25.0: return false
		var p:=Vector2i(int(row[0]),int(row[2]))
		if seen.has(p): return false
		seen[p]=true
	seen.clear()
	for row in planted:
		if not row is Array or row.size() not in [3,4,5] or (row.size()==5 and not whole(row[4],1,2)) or not valid_cell(row[0],row[1],row[2]) or int(row[1])>=18 or not whole(row[0],-99998,99997) or not whole(row[2],-99998,99997): return false
		var p:=Vector2i(int(row[0]),int(row[2]))
		if seen.has(p) or (row.size()>=4 and not TREE_LOOT.valid_dense_canopy(p,int(row[1]),row[3],int(row[4]) if row.size()==5 else 0)): return false
		seen[p]=true
	return true

static func valid_world(data: Variant,terrain_generation: int=1,seed:int=0) -> bool:
	if not data is Dictionary or data.get("format") not in [FORMAT,PREVIOUS_FORMAT,LEGACY_FORMAT] or not valid_token(data.get("world_id")) or not whole(data.get("generation",null),0,2000000000): return false
	# Save transaction generation is independent from terrain generation; legacy maps retain v1.
	if terrain_generation not in [1,2,3,4,5,6,7,8,9,10,11,12] or not whole(data.get("terrain_generation",1),1,12) or int(data.get("terrain_generation",1))!=terrain_generation: return false
	if terrain_generation!=1 and data.get("format")!=FORMAT: return false
	if terrain_generation==4 and not whole(data.get("terrain_seed",null),BIOME_V4.SEED,BIOME_V4.SEED): return false
	if terrain_generation in [5,6,7,8,9,10,11,12] and (not SEEDS.valid(seed) or not SEEDS.valid(data.get("terrain_seed")) or int(data["terrain_seed"])!=seed):return false
	if not valid_water_rows(data.get("water_sources",[]),data.get("removed_water_sources",[]),terrain_generation,seed): return false
	if not TUFTS.valid_rows(data.get("removed_grass_tufts",[])):return false
	if not RABBIT_SAVE.valid_rows(data.get("rabbit_families",[])):return false
	var day: Variant=data.get("day_clock",null)
	if not valid_number(day) or float(day)<0.0 or float(day)>=1600.0: return false
	var edits: Variant=data.get("edits",null)
	var crops: Variant=data.get("crops",null)
	var profiles: Variant=data.get("profiles",null)
	if not edits is Array or edits.size()>MAX_EDITS or not crops is Array or crops.size()>MAX_CROPS or not profiles is Dictionary or profiles.size()>MAX_PROFILES or not profiles.has("host"): return false
	if data.has("pvp") and not data["pvp"] is bool:return false
	var restricted:Variant=data.get("restricted_miners",[])
	if not restricted is Array or restricted.size()>MAX_PROFILES-1:return false
	var restricted_seen:Dictionary={}
	for identity in restricted:
		if not valid_token(identity) or identity=="host" or not profiles.has(identity) or restricted_seen.has(identity):return false
		restricted_seen[identity]=true
	var seen: Dictionary={}
	for row in edits:
		if not row is Array or row.size()!=4 or not valid_cell(row[0],row[1],row[2]) or not whole(row[3],0,MAX_BLOCK_KIND): return false
		if int(row[3])!=0 and int(row[3]) not in BLOCKS: return false
		var p:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if seen.has(p): return false
		seen[p]=int(row[3])
	if not TREE_LOOT.valid_rows(data.get("sapling_sites",[]),MAX_EDITS+MAX_PLANTED_TREES): return false
	if not valid_sapling_rows(data.get("plantings",[]),data.get("planted",[])): return false
	var orientation_rows: Variant=data.get("orientations",[])
	if not orientation_rows is Array or orientation_rows.size()>edits.size(): return false
	var turns: Dictionary={}
	for row in orientation_rows:
		if not row is Array or row.size()!=4 or not valid_cell(row[0],row[1],row[2]) or not whole(row[3],0,15): return false
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if int(seen.get(cell,0))==30:
			if not chest_orientation_valid(int(row[3])): return false
		elif int(seen.get(cell,0))==32:
			if int(row[3])<4 or int(row[3])>8: return false
		elif int(seen.get(cell,0))==57:
			if not sign_orientation_valid(int(row[3])):return false
		elif int(seen.get(cell,0))==ROOF:
			if int(row[3])>7:return false
		elif int(row[3])>3: return false
		if turns.has(cell) or int(seen.get(cell,0)) not in ORIENTED: return false
		turns[cell]=int(row[3])
	for cell: Vector3i in seen:
		var kind:=int(seen[cell])
		if kind==RABBIT_RUG and seen.has(cell+Vector3i.DOWN) and int(seen[cell+Vector3i.DOWN]) not in RUG_SUPPORT:return false
		if kind not in ORIENTED: continue
		if not turns.has(cell):
			if kind in [30,31,32]: continue # Legacy chest/furnace front and torch upright.
			return false
		if kind==32:
			var support:=cell-torch_normal(int(turns[cell]))
			if seen.has(support) and int(seen[support]) not in TORCH_SUPPORT: return false
		if kind==57 and wall_sign_mount(int(turns[cell])):
			var support:=cell-torch_normal(int(turns[cell]))
			if seen.has(support) and int(seen[support]) not in WALL_SIGN_SUPPORT:return false
		if kind in DOOR_PARTS:
			var other:=cell+Vector3i.UP if kind in DOOR_BASES else cell+Vector3i.DOWN
			var other_kind:=door_top(kind) if kind in DOOR_BASES else door_base_kind(kind)
			if int(seen.get(other,0))!=other_kind or not turns.has(other) or turns[cell]!=turns[other]: return false
		if kind in BED_PARTS:
			var item:=bed_item(kind)
			var foot:=kind in BED_ITEMS
			var other:=cell+bed_direction(int(turns[cell]))*(1 if foot else -1)
			if int(seen.get(other,0))!=(bed_head(item) if foot else item) or not turns.has(other) or turns[cell]!=turns[other]: return false
	var chest_rows: Variant=data.get("chests",[])
	if not chest_rows is Array or chest_rows.size()>MAX_CHESTS: return false
	var chest_seen: Dictionary={}
	for row in chest_rows:
		if not row is Array or row.size()!=4 or not valid_cell(row[0],row[1],row[2]): return false
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if chest_seen.has(cell) or int(seen.get(cell,0))!=30: return false
		chest_seen[cell]=true
		if not row[3] is Array or row[3].is_empty() or row[3].size()>CHEST_SAVE_MAX_SLOTS: return false
		var kinds: Dictionary={}
		var occupied:=0
		for item in row[3]:
			if not item is Array or item.size()!=2 or not whole(item[0],1,MAX_ITEM_KIND) or int(item[0]) not in ITEMS or int(item[0]) in TOOL_IDS or not whole(item[1],1,CHEST_SAVE_MAX_SLOTS*CHEST_STACK): return false
			if kinds.has(int(item[0])): return false
			kinds[int(item[0])]=true
			occupied+=ceili(float(item[1])/CHEST_STACK)
		if occupied>CHEST_SAVE_MAX_SLOTS: return false
	var physical_chest_rows:Variant=data.get("chest_slot_layouts",[])
	if not physical_chest_rows is Array or physical_chest_rows.size()>MAX_CHESTS:return false
	var physical_chest_seen:Dictionary={}
	for row in physical_chest_rows:
		if not row is Array or row.size()!=4 or not valid_cell(row[0],row[1],row[2]) or not row[3] is Array or row[3].size()>4096:return false
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if not chest_seen.has(cell) or physical_chest_seen.has(cell):return false
		physical_chest_seen[cell]=true
	var furnace_rows: Variant=data.get("furnaces",[])
	if not furnace_rows is Array or furnace_rows.size()>MAX_FURNACES: return false
	var furnace_seen: Dictionary={}
	for row in furnace_rows:
		if not row is Array or row.size() not in [5,10,11] or not valid_cell(row[0],row[1],row[2]): return false
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if furnace_seen.has(cell) or int(seen.get(cell,0))!=31 or FURNACE_QUEUE.from_wire(row.slice(3)).is_empty(): return false
		furnace_seen[cell]=true
	var sign_rows: Variant=data.get("signs",[])
	if not sign_rows is Array or sign_rows.size()>MAX_SIGNS: return false
	var sign_seen:Dictionary={}
	for row in sign_rows:
		if not row is Array or row.size()!=4 or not valid_cell(row[0],row[1],row[2]) or not row[3] is String or row[3].is_empty() or clean_sign(row[3])!=row[3]: return false
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if sign_seen.has(cell) or int(seen.get(cell,0))!=57: return false
		sign_seen[cell]=true
	seen.clear()
	for row in crops:
		if not row is Array or row.size() not in [4,5] or not valid_cell(row[0],row[1],row[2]) or not valid_number(row[3]) or float(row[3])<0.0 or float(row[3])>40.0: return false
		if row.size()==5 and (not whole(row[4],1,65) or int(row[4]) not in CROP_SEEDS): return false
		var p:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if seen.has(p): return false
		seen[p]=true
	for id in profiles:
		if id!="host" and not valid_token(id): return false
		if not valid_profile(profiles[id]): return false
	# Old worlds have no ground drops. A new world persists loot with the
	# same atomic transaction as the authoritative inventories and edits.
	var drops: Variant=data.get("drops",[])
	if not drops is Array or drops.size()>MAX_GROUND_ITEMS: return false
	var drop_ids: Dictionary={}
	var drop_total:=0
	for row in drops:
		if not row is Array or row.size() not in [7,8] or not whole(row[0],1,2000000000): return false
		var id:=int(row[0])
		if drop_ids.has(id): return false
		drop_ids[id]=true
		if not valid_number(row[1]) or not valid_number(row[2]) or not valid_number(row[3]): return false
		if absf(float(row[1]))>=100000.0 or absf(float(row[3]))>=100000.0 or float(row[2])< -12.0 or float(row[2])>26.0: return false
		if not whole(row[4],1,MAX_ITEM_KIND) or int(row[4]) not in ITEMS: return false
		var durable:=int(row[4]) in TOOL_IDS
		if durable:
			if row.size()!=8 or not whole(row[7],1,tool_max(int(row[4]))): return false
		elif row.size()!=7: return false
		if not valid_number(row[5]) or float(row[5])<0.0 or float(row[5])>2.0 or not row[6] is Array or row[6].is_empty() or row[6].size()>MAX_GROUND_ITEMS: return false
		var record_amount:=0
		for batch in row[6]:
			if not batch is Array or batch.size()!=2 or not whole(batch[0],1,MAX_GROUND_ITEMS) or not valid_number(batch[1]) or float(batch[1])<=0.0 or float(batch[1])>300.0: return false
			record_amount+=int(batch[0])
			drop_total+=int(batch[0])
			if drop_total>MAX_GROUND_ITEMS: return false
		if durable and record_amount>GROUND_STACK: return false
	return true

# Neighbor-bin magnetism keeps work bounded and respects physical barriers.
static func ground_bin(pos: Vector3,kind: int,uses: int) -> Vector4i:
	return Vector4i(floori(pos.x/2.0),floori(pos.y/2.0),floori(pos.z/2.0),kind*1024+uses)

static func ground_neighbors(bins: Dictionary,pos: Vector3,kind: int,uses: int) -> Array:
	# Durable items are individual physical items even when their wear is
	# identical. Old saved grouped drops remain readable and can be picked
	# up into distinct one-item cells; never create a new durable stack.
	if kind in INVENTORY_DURABLE_IDS or uses>0:return []
	var key:=ground_bin(pos,kind,uses)
	var out: Array=[]
	for dz in range(-1,2):
		for dx in range(-1,2):
			for dy in range(-1,2):
				out.append_array(bins.get(key+Vector4i(dx,dy,dz,0),[]))
	return out

static func ground_path_clear(world: Node,a: Vector3,b: Vector3) -> bool:
	var steps:=maxi(1,ceili(a.distance_to(b)*5.0))
	for i in range(1,steps+1):
		var cell:=Vector3i(a.lerp(b,float(i)/float(steps)).floor())
		if world.solid_at(cell) not in [0,32]: return false
	return true

static func valid_identity(data: Variant) -> bool:
	return data is Dictionary and data.get("format")==ID_FORMAT and valid_token(data.get("id"))

static func read_valid(path: String,identity: bool,terrain_generation: int=1,seed:int=0) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>8000000: return {}
	var parser:=JSON.new()
	if parser.parse(file.get_as_text())!=OK: return {}
	var parsed: Variant=parser.data
	if (valid_identity(parsed) if identity else valid_world(parsed,terrain_generation,seed)): return parsed
	return {}

static func load_recovery(path: String,identity: bool=false,terrain_generation: int=1,seed:int=0) -> Dictionary:
	if path.is_empty(): return {"ok":true,"exists":false}
	var exists:=FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak") or FileAccess.file_exists(path+".tmp")
	for suffix in ["",".bak",".tmp"]:
		var data:=read_valid(path+suffix,identity,terrain_generation,seed)
		if not data.is_empty(): return {"ok":true,"exists":true,"data":data,"source":suffix}
	return {"ok":not exists,"exists":exists}

static func absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path)

static func write_atomic(path: String,data: Dictionary,identity: bool=false,terrain_generation: int=1,seed:int=0) -> bool:
	if path.is_empty(): return true
	if not (valid_identity(data) if identity else valid_world(data,terrain_generation,seed)): return false
	# Direct calls are also fail-closed if every candidate belongs to a
	# different terrain version or is unreadable.
	if not bool(load_recovery(path,identity,terrain_generation,seed).get("ok",false)): return false
	var tmp:=path+".tmp"
	var file:=FileAccess.open(tmp,FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if not ok or read_valid(tmp,identity,terrain_generation,seed).is_empty(): return false
	var final_path:=absolute(path)
	var backup:=absolute(path+".bak")
	if FileAccess.file_exists(path):
		# Rotate only a known-good primary. If it's corrupt, preserve the backup.
		if not read_valid(path,identity,terrain_generation,seed).is_empty():
			if FileAccess.file_exists(path+".bak") and DirAccess.remove_absolute(backup)!=OK: return false
			if DirAccess.rename_absolute(final_path,backup)!=OK: return false
		else:
			var corrupt:=absolute(path+".corrupt-"+str(Time.get_unix_time_from_system()).replace(".","-")+"-"+str(Time.get_ticks_usec()))
			if DirAccess.rename_absolute(final_path,corrupt)!=OK: return false
	if DirAccess.rename_absolute(absolute(tmp),final_path)!=OK:
		# Leave the valid .bak intact even if restoring the primary also fails.
		if FileAccess.file_exists(path+".bak"): DirAccess.copy_absolute(backup,final_path)
		return false
	return true

# Pure equip transaction used by both the solo avatar and LAN authority.  An
# explicit drag is bound to a real slot plus the observed durability token;
# stale, mismatched, forged and full-bag requests return no mutation.
static func armor_token_index(kind:int,slots:Array,bag:Array,hot:int,cell:int)->int:
	var index:=0
	for i in range(slots.size()):
		if i==hot:return index
		if int(slots[i])==kind:index+=1
	for i in range(bag.size()):
		if i==cell:return index
		if int(bag[i][0])==kind:index+=1
	return -1

static func armor_transaction(inventory:Dictionary,layout:Dictionary,tools:Dictionary,worn_rows:Array,kind:int,equip:bool,preferred_hot:int=0,source_bag:int=-1,source_hot:int=0,expected_uses:int=-1)->Dictionary:
	if kind not in EQUIP.ITEMS or not EQUIP.valid(worn_rows) or source_bag< -1 or source_hot<0 or source_hot>HOTBAR_SLOTS or expected_uses< -1:return {}
	if (source_bag>=0 or source_hot>0) and (expected_uses<1 or expected_uses>tool_max(kind)):return {}
	var armor:=EQUIP.as_dict(worn_rows)
	var inv:Dictionary=inventory.duplicate()
	var slots:Array=layout["slots"].duplicate()
	var amounts:Array=layout["amounts"].duplicate()
	var bag:Array=layout["bag_rows"].duplicate(true)
	var items:=tools.duplicate(true)
	var hot:=-1
	var cell:=-1
	var returned_kind:=0
	var returned_uses:=0
	if equip:
		var uses:Array=items.get(kind,[])
		if armor.has(kind) or int(inv.get(kind,0))<1 or uses.size()!=int(inv.get(kind,0)):return {}
		if source_bag>=0:
			if source_hot!=0 or source_bag>=bag.size() or int(bag[source_bag][0])!=kind or int(bag[source_bag][1])!=1:return {}
			cell=source_bag
		elif source_hot>0:
			if source_hot>HOTBAR_SLOTS or int(slots[source_hot-1])!=kind or int(amounts[source_hot-1])!=1:return {}
			hot=source_hot-1
		else:
			hot=preferred_hot-1 if preferred_hot>0 and preferred_hot<=HOTBAR_SLOTS and int(slots[preferred_hot-1])==kind else slots.find(kind)
			if hot<0:
				for i in range(bag.size()):
					if int(bag[i][0])==kind:cell=i;break
				if cell<0:return {}
		var index:=armor_token_index(kind,slots,bag,hot,cell)
		if index<0 or index>=uses.size() or (expected_uses>=0 and int(uses[index])!=expected_uses):return {}
		armor[kind]=int(uses.pop_at(index))
		if uses.is_empty():inv.erase(kind);items.erase(kind)
		else:inv[kind]=uses.size();items[kind]=uses
		if hot>=0:slots[hot]=0;amounts[hot]=0
		else:bag[cell]=BAG.EMPTY.duplicate()
		# Swap the other material into the vacated physical cell so even a
		# full inventory can replace equipment, preserving its exact wear.
		var other:=EQUIP.alternate(kind)
		if armor.has(other):
			returned_kind=other
			returned_uses=int(armor[other])
			armor.erase(other)
	else:
		if source_bag!=-1 or source_hot!=0 or expected_uses!=-1 or not armor.has(kind) or inventory_room(inv,kind,slots,amounts,bag)<1:return {}
		returned_kind=kind
		returned_uses=int(armor[kind])
		armor.erase(kind)
		# Prefer an actual backpack cell; otherwise a free hotbar cell.
		for i in range(mini(bag.size(),INVENTORY_SLOTS)):
			if int(bag[i][0])==0:cell=i;break
		if cell<0:
			hot=slots.find(0)
			if hot<0:return {}
	if returned_kind>0:
		var returned:Array=items.get(returned_kind,[])
		if returned.size()!=int(inv.get(returned_kind,0)) or returned.size()>=MAX_TOOL_STACK:return {}
		var index:=armor_token_index(returned_kind,slots,bag,hot,cell)
		if index<0 or index>returned.size():return {}
		returned.insert(index,returned_uses)
		items[returned_kind]=returned
		inv[returned_kind]=returned.size()
		if hot>=0:slots[hot]=returned_kind;amounts[hot]=1
		else:bag[cell]=[returned_kind,1]
	bag=BAG.trim(bag)
	var armor_rows:=EQUIP.as_rows(armor)
	var tool_rows:=tool_rows(items)
	if not EQUIP.valid(armor_rows) or not valid_tools(tool_rows,inv) or not hotbar_counts_valid(inv,slots,amounts) or not BAG.matches(bag,hotbar_backpack(inv,slots,amounts)):return {}
	return {"inventory":inv,"tools":items,"slots":slots,"amounts":amounts,"bag_rows":bag,"armor":armor,"armor_rows":armor_rows,"tool_rows":tool_rows}
