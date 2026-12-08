extends RefCounted

const ORDER: = ["coffee", "traffic", "warehouse", "cyber", "festival", "scrapyard", "underground", "clockwork"]
const LAST_MAP: = 3
const DEFAULT_SAVE: = "user://chapter_progress_v1.cfg"
const OLD_SAVE: = "user://campaign.cfg"
const OLD_BACKUP: = "user://campaign.backup.cfg"
const VERSION: = 1
const BROWSER_RECOVERY: = "oinkoynk.expanded-ledger.v1"
const ENGINE_CHECKPOINT: = 7
const ROUTE_MASTERY: = {"traffic": "switchcraft", "warehouse": "first_class_freight", "cyber": "clean_signal"}
var finale_checkpoint: = 0
var finale_cleared: = false
var switchcraft: = false
var first_class_freight: = false
var clean_signal: = false
var morning_express: = false
var festival_encore: = false
var breaker_precision: = false
var pump_clean_run: = false
var tower_perfect_time: = false
var path: = DEFAULT_SAVE
var levels: Dictionary = {}
var preserved_cores: Dictionary = {}

func _init(at: = DEFAULT_SAVE) -> void :
	path = at
	empty()

func empty() -> void :
	for field: String in ROUTE_MASTERY.values(): set(field, false)
	breaker_precision = false
	pump_clean_run = false
	tower_perfect_time = false
	festival_encore = false
	morning_express = false
	finale_checkpoint = 0
	finale_cleared = false
	for district: String in ORDER:
		levels[district] = 0
		preserved_cores[district] = false

func read_ledger(cfg: ConfigFile, at: String) -> bool:
	cfg.clear()
	return cfg.load(at) == OK and valid_ledger(cfg)

func valid_ledger(cfg: ConfigFile) -> bool:
	if cfg.get_value("format", "version", 0) != VERSION:
		return false
	for district: String in ORDER:
		var count = cfg.get_value("completed", district, -1)
		var inherited = cfg.get_value("earned_legacy_core", district, null)
		if not count is int or count < 0 or count > LAST_MAP or not inherited is bool:
			return false
	for district: String in ROUTE_MASTERY:
		var earned = cfg.get_value("mastery", ROUTE_MASTERY[district], false)
		if not earned is bool or (earned and cfg.get_value("completed", district) != LAST_MAP): return false
	var precision = cfg.get_value("mastery", "breaker_precision", false)
	if not precision is bool or (precision and cfg.get_value("completed", "scrapyard") != LAST_MAP): return false
	var encore = cfg.get_value("mastery", "festival_encore", false)
	if not encore is bool or (encore and cfg.get_value("completed", "festival") != LAST_MAP): return false
	var express = cfg.get_value("mastery", "morning_express", false)
	if not express is bool or (express and cfg.get_value("completed", "coffee") != LAST_MAP): return false
	var clean = cfg.get_value("mastery", "pump_clean_run", false)
	if not clean is bool or (clean and cfg.get_value("completed", "underground") != LAST_MAP): return false
	var perfect = cfg.get_value("mastery", "tower_perfect_time", false)
	if not perfect is bool or (perfect and cfg.get_value("completed", "clockwork") != LAST_MAP): return false
	var handoffs = cfg.get_value("engine", "checkpoint", 0)
	var cleared = cfg.get_value("engine", "cleared", false)
	if not handoffs is int or handoffs not in [0, ENGINE_CHECKPOINT] or not cleared is bool or (cleared and handoffs != 0):
		return false
	if handoffs != 0 or cleared:
		for district: String in ORDER:
			if cfg.get_value("completed", district) != LAST_MAP and not cfg.get_value("earned_legacy_core", district):
				return false
	return true



func browser_recovery() -> ConfigFile:
	if not OS.has_feature("web") or path != DEFAULT_SAVE: return null
	var stored = JavaScriptBridge.eval("(()=>{try{return localStorage.getItem(" + JSON.stringify(BROWSER_RECOVERY) + ")}catch(_){return null}})()")
	if not stored is String or stored.length() > 16384: return null
	var cfg: = ConfigFile.new()
	if cfg.parse(stored) != OK or not valid_ledger(cfg): return null
	return cfg

func durable_rank(cfg: ConfigFile) -> int:
	if cfg.get_value("engine", "cleared", false): return ENGINE_CHECKPOINT + 1
	return int(cfg.get_value("engine", "checkpoint", 0))

func recovery_is_ahead(candidate: ConfigFile, existing: ConfigFile) -> bool:
	var ahead: = false
	for district: String in ORDER:
		var incoming: int = candidate.get_value("completed", district)
		var previous: int = existing.get_value("completed", district)
		if incoming < previous: return false
		var imported: bool = candidate.get_value("earned_legacy_core", district)
		var previous_import: bool = existing.get_value("earned_legacy_core", district)
		if previous_import and not imported: return false
		ahead = ahead or incoming > previous or (imported and not previous_import)
	for marker: String in ["switchcraft", "first_class_freight", "clean_signal", "morning_express", "festival_encore", "breaker_precision", "pump_clean_run", "tower_perfect_time"]:
		var incoming_mark: bool = candidate.get_value("mastery", marker, false)
		var previous_mark: bool = existing.get_value("mastery", marker, false)
		if previous_mark and not incoming_mark: return false
		ahead = ahead or (incoming_mark and not previous_mark)
	var incoming_rank: = durable_rank(candidate)
	var previous_rank: = durable_rank(existing)
	return incoming_rank >= previous_rank and (ahead or incoming_rank > previous_rank)

func open(legacy: ConfigFile = null) -> Error:
	var cfg: = ConfigFile.new()
	empty()
	var loaded: = read_ledger(cfg, path) or read_ledger(cfg, path + ".backup")
	var recovery: = browser_recovery()
	if recovery != null and ( not loaded or recovery_is_ahead(recovery, cfg)):
		cfg = recovery
		loaded = true
	if loaded:
		for district: String in ORDER:
			levels[district] = cfg.get_value("completed", district)
			preserved_cores[district] = cfg.get_value("earned_legacy_core", district)
		for field: String in ROUTE_MASTERY.values(): set(field, cfg.get_value("mastery", field, false))
		finale_checkpoint = cfg.get_value("engine", "checkpoint", 0)
		finale_cleared = cfg.get_value("engine", "cleared", false)
		breaker_precision = cfg.get_value("mastery", "breaker_precision", false)
		festival_encore = cfg.get_value("mastery", "festival_encore", false)
		tower_perfect_time = cfg.get_value("mastery", "tower_perfect_time", false)
		pump_clean_run = cfg.get_value("mastery", "pump_clean_run", false)
		morning_express = cfg.get_value("mastery", "morning_express", false)
	elif FileAccess.file_exists(path) or FileAccess.file_exists(path + ".backup"):

		return ERR_FILE_CORRUPT
	if legacy != null:

		for district: String in ORDER:
			if not bool(legacy.get_value(district, "cleared", false)):
				break
			preserved_cores[district] = true
	return OK

func open_launch() -> Error:


	var opened: = open()
	if opened != OK or path != DEFAULT_SAVE or FileAccess.file_exists(path) or FileAccess.file_exists(path + ".backup") or browser_recovery() != null:
		return opened
	var old: = ConfigFile.new()
	if not read_legacy_source(old, OLD_SAVE) and not read_legacy_source(old, OLD_BACKUP):
		return OK
	var imported: = 0
	for district: String in ORDER:
		if old.get_value(district, "cleared", false) != true: break
		preserved_cores[district] = true
		imported += 1
	if imported == 0: return OK
	if imported == ORDER.size():

		finale_cleared = old.get_value("finale", "cleared", false) == true
		if not finale_cleared and old.get_value("finale", "checkpoint", 0) == ENGINE_CHECKPOINT:
			finale_checkpoint = ENGINE_CHECKPOINT
	var saved: = commit()
	if saved != OK:
		empty()
		return saved
	return OK

func read_legacy_source(cfg: ConfigFile, at: String) -> bool:
	cfg.clear()
	if cfg.load(at) != OK or not cfg.has_section_key("coffee", "cleared") or not cfg.has_section_key("coffee", "best_kicks"):
		return false
	for district: String in ORDER:
		if not cfg.get_value(district, "cleared", false) is bool: return false
	return cfg.get_value("coffee", "best_kicks", 0) is int and cfg.get_value("finale", "cleared", false) is bool and cfg.get_value("finale", "checkpoint", 0) is int

func core_earned(district: String) -> bool:
	return levels.get(district, 0) == LAST_MAP or preserved_cores.get(district, false)

func can_enter(district: String, map_number: int) -> bool:
	var i: = ORDER.find(district)
	if i < 0 or map_number < 1 or map_number > LAST_MAP:
		return false
	if i > 0 and not core_earned(ORDER[i - 1]):
		return false
	return map_number <= levels[district] + 1

func can_enter_finale() -> bool:
	for district: String in ORDER:
		if not core_earned(district):
			return false
	return true

func record_clear(district: String, map_number: int) -> Error:
	if not can_enter(district, map_number):
		return ERR_UNAUTHORIZED
	var previous: int = levels[district]
	if map_number <= previous:
		return OK
	levels[district] = map_number
	var result: = commit()
	if result != OK:
		levels[district] = previous
	return result

func record_route_mastery(district: String) -> Error:
	if not ROUTE_MASTERY.has(district) or not can_enter(district, LAST_MAP): return ERR_UNAUTHORIZED
	var field: String = ROUTE_MASTERY[district]
	if get(field): return OK
	var previous: int = levels[district]
	set(field, true)
	levels[district] = LAST_MAP
	var code: = commit()
	if code != OK:
		set(field, false)
		levels[district] = previous
	return code

func record_morning_express() -> Error:

	if not can_enter("coffee", 3): return ERR_UNAUTHORIZED
	if morning_express: return OK
	var previous: int = levels.coffee
	morning_express = true
	levels.coffee = LAST_MAP
	var code: = commit()
	if code != OK:
		morning_express = false
		levels.coffee = previous
	return code

func record_festival_encore() -> Error:
	if not can_enter("festival", 3): return ERR_UNAUTHORIZED
	if festival_encore: return OK
	var previous: int = levels.festival
	festival_encore = true
	levels.festival = LAST_MAP
	var code: = commit()
	if code != OK:
		festival_encore = false
		levels.festival = previous
	return code

func record_breaker_precision() -> Error:
	if not can_enter("scrapyard", 3): return ERR_UNAUTHORIZED
	if breaker_precision: return OK
	var previous: int = levels.scrapyard
	breaker_precision = true
	levels.scrapyard = LAST_MAP
	var code: = commit()
	if code != OK:
		breaker_precision = false
		levels.scrapyard = previous
	return code

func record_pump_clean_run() -> Error:
	if not can_enter("underground", 3): return ERR_UNAUTHORIZED
	if pump_clean_run: return OK
	var previous: int = levels.underground
	pump_clean_run = true
	levels.underground = LAST_MAP
	var code: = commit()
	if code != OK:
		pump_clean_run = false
		levels.underground = previous
	return code

func record_tower_perfect_time() -> Error:
	if not can_enter("clockwork", 3): return ERR_UNAUTHORIZED
	if tower_perfect_time: return OK
	var previous: int = levels.clockwork
	tower_perfect_time = true
	levels.clockwork = LAST_MAP
	var code: = commit()
	if code != OK:
		tower_perfect_time = false
		levels.clockwork = previous
	return code

func record_engine_checkpoint() -> Error:
	if not can_enter_finale(): return ERR_UNAUTHORIZED
	if finale_cleared or finale_checkpoint == ENGINE_CHECKPOINT: return OK
	finale_checkpoint = ENGINE_CHECKPOINT
	var code: = commit()
	if code != OK: finale_checkpoint = 0
	return code

func record_engine_clear() -> Error:
	if not can_enter_finale(): return ERR_UNAUTHORIZED
	if finale_cleared: return OK
	if finale_checkpoint != ENGINE_CHECKPOINT: return ERR_UNAUTHORIZED
	finale_cleared = true
	finale_checkpoint = 0
	var code: = commit()
	if code != OK:
		finale_cleared = false
		finale_checkpoint = ENGINE_CHECKPOINT
	return code

func commit() -> Error:
	var cfg: = ConfigFile.new()
	cfg.set_value("format", "version", VERSION)
	for district: String in ORDER:
		cfg.set_value("completed", district, levels[district])
		cfg.set_value("earned_legacy_core", district, preserved_cores[district])
	for field: String in ROUTE_MASTERY.values(): cfg.set_value("mastery", field, get(field))
	cfg.set_value("mastery", "morning_express", morning_express)
	cfg.set_value("mastery", "festival_encore", festival_encore)
	cfg.set_value("mastery", "breaker_precision", breaker_precision)
	cfg.set_value("mastery", "pump_clean_run", pump_clean_run)
	cfg.set_value("mastery", "tower_perfect_time", tower_perfect_time)
	cfg.set_value("engine", "checkpoint", finale_checkpoint)
	cfg.set_value("engine", "cleared", finale_cleared)
	var next: = path + ".pending"
	var code: = cfg.save(next)
	if code != OK:
		return code
	if not read_ledger(ConfigFile.new(), next):
		return ERR_FILE_CORRUPT
	if read_ledger(ConfigFile.new(), path):
		code = DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".backup"))
		if code != OK:
			return code
	code = DirAccess.rename_absolute(ProjectSettings.globalize_path(next), ProjectSettings.globalize_path(path))
	if code == OK and OS.has_feature("web") and path == DEFAULT_SAVE:
		var recovery_saved = JavaScriptBridge.eval("(()=>{try{localStorage.setItem(" + JSON.stringify(BROWSER_RECOVERY) + "," + JSON.stringify(cfg.encode_to_text()) + ");return true}catch(_){return false}})()")
		if OS.is_userfs_persistent():
			JavaScriptBridge.force_fs_sync()
		elif recovery_saved != true:
			return ERR_CANT_CREATE
	return code
