extends RefCounted
## Preferencias locais de renderizacao. Nunca altera IA, fisica, recursos ou RPCs.
const MODES := ["auto","light","balanced","high"]
const NAMES := ["Automático","Leve","Equilibrado","Alto"]
const AUTO_NAMES := ["Leve 30 FPS","Leve 60 FPS","Equilibrado"]
var level := 2
var low_samples := 0
var good_samples := 0
var cooldown := 8

static func normalize(mode: String) -> String:
	return mode if mode in MODES else "auto"

static func preset(mode: String, auto_level: int = 2) -> Dictionary:
	match normalize(mode):
		"light": return {"fps":30,"scale":0.65,"density":0.4,"shadows":false,"shadow_distance":18.0,"radius":1}
		"balanced": return {"fps":60,"scale":0.8,"density":0.7,"shadows":true,"shadow_distance":18.0,"radius":1}
		"high": return {"fps":60,"scale":1.0,"density":1.0,"shadows":true,"shadow_distance":38.0,"radius":2}
		_:
			if auto_level <= 0:
				return preset("light")
			if auto_level == 1:
				var light := preset("light")
				light["fps"] = 60
				return light
			return preset("balanced")

func reset() -> void:
	level = 2
	pause_sampling()
	cooldown = 8

func pause_sampling() -> void:
	low_samples = 0
	good_samples = 0

## Uma amostra por segundo de jogo ativo. Histerese evita oscilar a qualidade.
func sample(fps: float) -> bool:
	if cooldown > 0:
		cooldown -= 1
		return false
	var previous := level
	if level > 0:
		low_samples = low_samples + 1 if fps < 45.0 else 0
		good_samples = good_samples + 1 if fps >= 58.0 else 0
		if low_samples >= 4:
			level -= 1
		elif level == 1 and good_samples >= 15:
			level = 2
	else:
		# Com limite de 30, aguarda estabilidade antes de tentar 60 novamente.
		good_samples = good_samples + 1 if fps >= 28.5 else 0
		if good_samples >= 25:
			level = 1
	if level != previous:
		pause_sampling()
		cooldown = 10
		return true
	return false
