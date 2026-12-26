extends RefCounted
# Shared presentation only. No collision, save or LAN descriptor state.
const LIE_SECONDS:=.55
const WAKE_SECONDS:=.85
const VIEW_PITCH:=1.52
# The mattress is .47 high; align the center of the lying body above it.
# Feet at .12 of the foot cell and head at ~1.62 place the avatar across
# both halves, including its pillow, with its face pointing at the ceiling.
static func direction(turn:int)->Vector3:
	return [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][posmod(turn,4)]
static func body(base:Vector3i,turn:int)->Transform3D:
	var d:=direction(turn)
	var basis:=Basis(Vector3.UP,atan2(d.x,d.z))*Basis(Vector3.RIGHT,PI*.5)
	return Transform3D(basis,Vector3(base)+Vector3(.5,.65,.5)-d*.38)
static func eye(base:Vector3i,turn:int)->Transform3D:
	var d:=direction(turn)
	var pose:=body(base,turn)
	var basis:=Basis(Vector3.UP,atan2(d.x,d.z))*Basis(Vector3.RIGHT,VIEW_PITCH)
	return Transform3D(basis,pose*Vector3(0,1.50,-.20))
# The eye moves toward the pillow just before its look settles on the roof.
static func lie_eye(from:Transform3D,to:Transform3D,blend:float)->Transform3D:
	var weight:=clampf(blend,0.0,1.0)
	var turn:=clampf((weight-.08)/.92,0.0,1.0)
	var result:=from.interpolate_with(to,turn)
	result.origin=from.origin.lerp(to.origin,weight)
	return result
