extends RefCounted





const CACHE_FILE: = "user://story_cheats.cfg"
const DEFAULT_CODES: = {
	"IMMORTAL": "god", 
	"BLASTER": "gun", 
}

static var god: = false
static var gun: = false
static var super_jump: = false
static var codes: Dictionary = {}
static var _loaded: = false


static func _ensure() -> void :
	if _loaded:
		return
	_loaded = true
	codes = DEFAULT_CODES.duplicate()
	var cfg: = ConfigFile.new()
	if cfg.load(CACHE_FILE) == OK and cfg.has_section("codes"):
		codes.clear()
		for k in cfg.get_section_keys("codes"):
			codes[str(k)] = str(cfg.get_value("codes", k, ""))



static func set_codes(d: Dictionary) -> void :
	_ensure()
	codes = d.duplicate()
	var cfg: = ConfigFile.new()
	for k in codes:
		cfg.set_value("codes", str(k), str(codes[k]))
	cfg.save(CACHE_FILE)



static func submit(text: String) -> String:
	_ensure()
	match str(codes.get(text.strip_edges().to_upper(), "")):
		"god":
			god = not god
			return "CHEAT: IMMORTAL ON" if god else "CHEAT: IMMORTAL OFF"
		"gun":
			gun = not gun
			return "CHEAT: BLASTER ON" if gun else "CHEAT: BLASTER OFF"
		"superjump":
			super_jump = not super_jump
			return "CHEAT: SUPER JUMP ON" if super_jump else "CHEAT: SUPER JUMP OFF"
	return ""
