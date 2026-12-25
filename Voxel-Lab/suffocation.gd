extends RefCounted
# One full second of continuous true head penetration before any damage.
# Missing/stale/clear contact resets the timer. Lag cannot deliver a burst.
const INTERVAL:=1.0
const DAMAGE:=10
static func advance(elapsed: float,dt: float,embedded: bool) -> Vector2:
	if not embedded: return Vector2.ZERO
	var timer:=clampf(elapsed,0.0,INTERVAL-.000001)+clampf(dt,0.0,.5)
	if timer>=INTERVAL: return Vector2(timer-INTERVAL,DAMAGE)
	return Vector2(timer,0)
