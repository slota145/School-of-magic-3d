class_name AudioSettings
extends RefCounted
## Głośność szyn audio (0..1) z zapisem w user://settings.cfg.

const PATH: String = "user://settings.cfg"
const SECTION: String = "audio"


static func get_volume(bus: String) -> float:
	var idx: int = AudioServer.get_bus_index(bus)
	if idx < 0:
		return 1.0
	if AudioServer.is_bus_mute(idx):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(idx))


static func set_volume(bus: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)


static func save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(PATH)  # zachowaj inne sekcje, jeśli są
	for i in AudioServer.bus_count:
		var bus: String = AudioServer.get_bus_name(i)
		cfg.set_value(SECTION, bus, get_volume(bus))
	cfg.save(PATH)


static func load_and_apply() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK or not cfg.has_section(SECTION):
		return
	for bus in cfg.get_section_keys(SECTION):
		set_volume(bus, float(cfg.get_value(SECTION, bus, 1.0)))
