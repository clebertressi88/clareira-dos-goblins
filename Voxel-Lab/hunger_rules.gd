extends RefCounted

# Percent hunger lost per second: 30% less than previous rates.
const IDLE:=.056
const WALK:=.154
const SPRINT:=.35
const HEAL_THRESHOLD:=90.0
const HEAL_PER_SECOND:=2
const HEAL_COST_PER_HP:=.25
const DAMAGE_DELAY:=4.0

static func activity(moving: bool,running: bool) -> float:
	return SPRINT if moving and running else (WALK if moving else IDLE)

# x=elapsed safe regeneration time (negative during damage cooldown),
# y=health gained, z=hunger spent. Reconnect never retains fractional credit.
static func regenerate(timer: float,dt: float,hp: int,food: float,safe: bool) -> Vector3:
	if not safe: return Vector3(-DAMAGE_DELAY,0,0)
	var elapsed:=timer+maxf(0.0,dt)
	if hp>=100 or food<HEAL_THRESHOLD: return Vector3(minf(0.0,elapsed),0,0)
	if elapsed<1.0: return Vector3(elapsed,0,0)
	var ticks:=mini(floori(elapsed),ceili(float(100-hp)/HEAL_PER_SECOND))
	ticks=mini(ticks,floori((food-HEAL_THRESHOLD)/(HEAL_PER_SECOND*HEAL_COST_PER_HP))+1)
	var heal:=mini(100-hp,ticks*HEAL_PER_SECOND)
	return Vector3(fmod(elapsed,1.0),heal,float(heal)*HEAL_COST_PER_HP)
