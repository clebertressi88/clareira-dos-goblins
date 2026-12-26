extends RefCounted
const SPECIES=preload("res://wood_species.gd")
# Shared furnace escrow and deterministic five-second recipe engine.
# Slot 0=raw material, 1=fuel, 2=finished output. One stack per slot.
const RAW:=0
const FUEL:=1
const RESULT:=2
const LIMIT:=64
const SECONDS:=5.0
const RAWS:=[5,41,46]+SPECIES.EXTRA_WOODS
const FUELS:=[10,36,40]+SPECIES.EXTRA_PLANKS
const OUTPUTS:=[36,43,47]

static func fuel_capacity(kind: int) -> int:
	return 8 if kind==40 else (1 if kind in FUELS else 0)

static func recipe(raw: int) -> int:
	return 36 if raw in SPECIES.WOODS else 43 if raw==41 else 47 if raw==46 else 0

static func blank() -> Dictionary:
	return {"queue_version":3,"remaining":0.0,"output":0,"raw":0,"raw_count":0,"fuel":0,"fuel_count":0,"output_count":0,"fuel_uses":0}

static func numeric(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func whole(value: Variant,lo: int,hi: int) -> bool:
	return numeric(value) and floorf(float(value))==float(value) and float(value)>=lo and float(value)<=hi

static func valid(state: Variant) -> bool:
	if not state is Dictionary or not whole(state.get("queue_version"),2,3): return false
	if int(state["queue_version"])==3 and not whole(state.get("fuel_uses"),0,7): return false
	if not numeric(state.get("remaining")) or float(state["remaining"])<0.0 or float(state["remaining"])>SECONDS: return false
	for key: String in ["raw_count","fuel_count","output_count"]:
		if not whole(state.get(key),0,LIMIT): return false
	for key: String in ["raw","fuel","output"]:
		if not whole(state.get(key),0,99): return false
	if (int(state["raw"]) not in RAWS if int(state["raw_count"])>0 else int(state["raw"])!=0): return false
	if (int(state["fuel"]) not in FUELS if int(state["fuel_count"])>0 else int(state["fuel"])!=0): return false
	var burning:=float(state["remaining"])>0.0
	var count:=int(state["output_count"])
	if burning and count>=LIMIT: return false
	return (int(state["output"]) in OUTPUTS) if burning or count>0 else int(state["output"])==0

# Paid unused heat is not an item and can never be withdrawn as a coal.
static func fuel_uses(state: Dictionary) -> int:
	return int(state.get("fuel_uses",0)) if int(state.get("queue_version",0))==3 else 0

static func has_contents(state: Dictionary) -> bool:
	return float(state.get("remaining",0.0))>0.0 or int(state.get("raw_count",0))>0 or int(state.get("fuel_count",0))>0 or int(state.get("output_count",0))>0

static func empty(state: Dictionary) -> bool:
	return not has_contents(state) and fuel_uses(state)==0

# Legacy v1 saves contained only an already-paid single job or one ready item.
static func legacy(remaining: Variant,output: Variant) -> Dictionary:
	if not numeric(remaining) or float(remaining)<0.0 or float(remaining)>SECONDS or not whole(output,1,62) or int(output) not in OUTPUTS: return {}
	var state:=blank()
	state["remaining"]=float(remaining)
	state["output"]=int(output)
	if float(remaining)<=0.0: state["output_count"]=1
	return state

static func from_save(raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	if not raw.has("queue_version"): return legacy(raw.get("remaining"),raw.get("output"))
	if not valid(raw) or empty(raw): return {}
	var state:=blank()
	for key: String in state:
		if key in ["queue_version","fuel_uses"]: continue
		state[key]=float(raw[key]) if key=="remaining" else int(raw[key])
	state["fuel_uses"]=fuel_uses(raw) # v2 active jobs already paid, no extra retroactive fuel
	return state

# Preserve legacy row[3]/row[4] (remaining/output) so older tests and validators
# still inspect their original positions. Eight fields after x,y,z in v3.
static func wire(state: Dictionary) -> Array:
	if empty(state): return []
	return [float(state["remaining"]),int(state["output"]),int(state["raw"]),int(state["raw_count"]),int(state["fuel"]),int(state["fuel_count"]),int(state["output_count"]),fuel_uses(state)]

static func from_wire(row: Variant) -> Dictionary:
	if not row is Array: return {}
	if row.size()==2: return legacy(row[0],row[1])
	if row.size() not in [7,8]: return {}
	var state: Dictionary={"queue_version":3 if row.size()==8 else 2,"remaining":row[0],"output":row[1],"raw":row[2],"raw_count":row[3],"fuel":row[4],"fuel_count":row[5],"output_count":row[6]}
	if row.size()==8: state["fuel_uses"]=row[7]
	return from_save(state)

static func slot_kind(state: Dictionary,slot: int) -> int:
	return int(state.get("raw" if slot==RAW else ("fuel" if slot==FUEL else "output"),0))

static func slot_count(state: Dictionary,slot: int) -> int:
	return int(state.get("raw_count" if slot==RAW else ("fuel_count" if slot==FUEL else "output_count"),0))

static func begin_next(state: Dictionary) -> bool:
	if float(state["remaining"])>0.0 or int(state["raw_count"])<=0 or (fuel_uses(state)<=0 and int(state["fuel_count"])<=0) or int(state["output_count"])>=LIMIT: return false
	var output:=recipe(int(state["raw"]))
	if output==0 or (int(state["output"])!=0 and int(state["output"])!=output): return false
	state["output"]=output
	state["raw_count"]=int(state["raw_count"])-1
	if int(state["raw_count"])==0: state["raw"]=0
	if fuel_uses(state)>0:
		state["fuel_uses"]=fuel_uses(state)-1
	else:
		state["fuel_uses"]=fuel_capacity(int(state["fuel"]))-1
		state["fuel_count"]=int(state["fuel_count"])-1
		if int(state["fuel_count"])==0: state["fuel"]=0
	state["remaining"]=SECONDS
	return true

static func deposit(state: Dictionary,slot: int,kind: int,amount: int) -> int:
	if amount<=0 or slot not in [RAW,FUEL] or (kind not in RAWS if slot==RAW else kind not in FUELS): return 0
	var current:=slot_kind(state,slot)
	if current!=0 and current!=kind: return 0
	var moved:=mini(amount,LIMIT-slot_count(state,slot))
	if moved<=0: return 0
	var key: String="raw" if slot==RAW else "fuel"
	state[key]=kind
	state[key+"_count"]=slot_count(state,slot)+moved
	begin_next(state)
	return moved

static func withdraw(state: Dictionary,slot: int,amount: int) -> Vector2i:
	if slot not in [RAW,FUEL,RESULT] or amount<=0: return Vector2i.ZERO
	var kind:=slot_kind(state,slot)
	var moved:=mini(slot_count(state,slot),amount)
	if kind==0 or moved<=0: return Vector2i.ZERO
	var key: String="raw" if slot==RAW else ("fuel" if slot==FUEL else "output")
	state[key+"_count"]=slot_count(state,slot)-moved
	if int(state[key+"_count"])==0 and (slot!=RESULT or float(state["remaining"])<=0.0): state[key]=0
	begin_next(state)
	return Vector2i(kind,moved)

# Return true on a completed/started job. Countdown alone does not need RPCs.
static func advance(state: Dictionary,dt: float) -> bool:
	var changed:=begin_next(state)
	var time:=maxf(0.0,dt)
	for _i in range(LIMIT+1):
		var remaining:=float(state["remaining"])
		if remaining<=0.0 or time<=0.0: break
		if time<remaining:
			state["remaining"]=remaining-time
			break
		time-=remaining
		state["remaining"]=0.0
		state["output_count"]=int(state["output_count"])+1
		changed=true
		if not begin_next(state): break
	return changed
