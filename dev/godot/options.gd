extends RefCounted
## Pilihan pemain yang disimpan di ConfigFile.

const SECTION := "opsi"
const RENDER_LEVELS := ["rendah", "sedang", "tinggi"]
const FPS_LIMITS := [30, 60]
const Pemain := preload("res://pemain.gd")


## Pilihan tersimpan. Nilai yang tidak dikenal kembali ke bawaan.
static func load_from(cfg: ConfigFile) -> Dictionary:
	var level := str(cfg.get_value(SECTION, "render", "tinggi"))
	var fps := int(cfg.get_value(SECTION, "fps", 60))
	return {
		render = level if level in RENDER_LEVELS else "tinggi",
		fps = fps if fps in FPS_LIMITS else 60,
		musik = clampf(float(cfg.get_value(SECTION, "musik", 1.0)), 0.0, 1.0),
		sekitar = clampf(float(cfg.get_value(SECTION, "sekitar", 1.0)), 0.0, 1.0),
		getar = bool(cfg.get_value(SECTION, "getar", true)),
		chat = bool(cfg.get_value(SECTION, "chat", true)),
		gender = Pemain.id(cfg.get_value(SECTION, "gender", Pemain.DEFAULT)),
	}


static func store(cfg: ConfigFile, key: String, value: Variant) -> void:
	cfg.set_value(SECTION, key, value)
