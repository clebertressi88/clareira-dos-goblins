extends RefCounted
# Graphics is a per-computer choice, never a world/profile/network property.
const PATH:="user://reino_local_graphics.cfg"
const DEFAULT_RADIUS:=3
static func valid(radius:Variant)->bool:
	return radius is int and radius in [1,2,3]
static func load_radius()->int:
	var cfg:=ConfigFile.new()
	if cfg.load(PATH)!=OK:return DEFAULT_RADIUS
	var value:Variant=cfg.get_value("video","view_distance",DEFAULT_RADIUS)
	return int(value) if valid(value) else DEFAULT_RADIUS
static func save_radius(radius:int)->bool:
	if not valid(radius):return false
	var cfg:=ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("video","view_distance",radius)
	return cfg.save(PATH)==OK
