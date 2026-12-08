extends RefCounted
const PATH: = "user://campaign.cfg"
const BACKUP: = "user://campaign.backup.cfg"
const TEMP: = "user://campaign.pending.cfg"
var best: = 0
var cleared: = false
var traffic_best: = 0
var traffic_cleared: = false
var warehouse_best: = 0
var warehouse_cleared: = false
var cyber_cleared: = false
var cyber_time_ms: = 0
var festival_cleared: = false
var festival_best: = 0
var scrapyard_cleared: = false
var scrapyard_best: = 0
var underground_cleared: = false
var underground_best: = 0
var clockwork_cleared: = false
var clockwork_best: = 0
var finale_checkpoint: = 0
var finale_cleared: = false

func read_valid(cfg: ConfigFile, path: String) -> bool:
	cfg.clear()
	return cfg.load(path) == OK and cfg.has_section_key("coffee", "cleared") and cfg.has_section_key("coffee", "best_kicks")

func load_progress() -> void :
	var cfg: = ConfigFile.new()
	if not read_valid(cfg, PATH) and not read_valid(cfg, BACKUP):
		return
	cleared = bool(cfg.get_value("coffee", "cleared", false))
	best = maxi(0, int(cfg.get_value("coffee", "best_kicks", 0)))
	traffic_cleared = bool(cfg.get_value("traffic", "cleared", false))
	traffic_best = maxi(0, int(cfg.get_value("traffic", "best_kicks", 0)))
	warehouse_cleared = bool(cfg.get_value("warehouse", "cleared", false))
	warehouse_best = maxi(0, int(cfg.get_value("warehouse", "best_kicks", 0)))
	cyber_cleared = bool(cfg.get_value("cyber", "cleared", false))
	cyber_time_ms = maxi(0, int(cfg.get_value("cyber", "best_ms", 0)))
	festival_cleared = bool(cfg.get_value("festival", "cleared", false))
	festival_best = maxi(0, int(cfg.get_value("festival", "best_pulses", 0)))

	scrapyard_cleared = bool(cfg.get_value("scrapyard", "cleared", false))
	scrapyard_best = maxi(0, int(cfg.get_value("scrapyard", "best_magnet_uses", 0)))

	underground_cleared = bool(cfg.get_value("underground", "cleared", false))
	underground_best = maxi(0, int(cfg.get_value("underground", "best_digs", 0)))

	clockwork_cleared = bool(cfg.get_value("clockwork", "cleared", false))
	clockwork_best = maxi(0, int(cfg.get_value("clockwork", "best_rewinds", 0)))

	var stored: = int(cfg.get_value("finale", "checkpoint", 0))
	finale_checkpoint = 7 if stored == 7 and clockwork_cleared else 0
	finale_cleared = clockwork_cleared and bool(cfg.get_value("finale", "cleared", false))

func record(kicks: int) -> Error:
	cleared = true
	best = kicks if best == 0 else mini(kicks, best)
	return save_progress()

func record_traffic(kicks: int) -> Error:
	if not cleared:
		return ERR_UNAUTHORIZED
	traffic_cleared = true
	traffic_best = kicks if traffic_best == 0 else mini(kicks, traffic_best)
	return save_progress()

func record_warehouse(kicks: int) -> Error:
	if not traffic_cleared:
		return ERR_UNAUTHORIZED
	warehouse_cleared = true
	warehouse_best = kicks if warehouse_best == 0 else mini(kicks, warehouse_best)
	return save_progress()

func record_cyber(duration_ms: int) -> Error:
	if not warehouse_cleared or duration_ms < 1:
		return ERR_INVALID_PARAMETER
	cyber_cleared = true
	cyber_time_ms = duration_ms if cyber_time_ms == 0 else mini(cyber_time_ms, duration_ms)
	return save_progress()

func record_festival(pulses: int) -> Error:
	if not cyber_cleared or pulses < 1:
		return ERR_INVALID_PARAMETER
	festival_cleared = true
	festival_best = pulses if festival_best == 0 else mini(festival_best, pulses)
	return save_progress()

func record_scrapyard(magnet_uses: int) -> Error:
	if not festival_cleared or magnet_uses < 1:
		return ERR_INVALID_PARAMETER
	scrapyard_cleared = true
	scrapyard_best = magnet_uses if scrapyard_best == 0 else mini(scrapyard_best, magnet_uses)
	return save_progress()

func record_underground(dig_count: int) -> Error:
	if not scrapyard_cleared or dig_count < 2:
		return ERR_INVALID_PARAMETER
	underground_cleared = true
	underground_best = dig_count if underground_best == 0 else mini(underground_best, dig_count)
	return save_progress()

func record_clockwork(rewinds: int) -> Error:
	if not underground_cleared or rewinds < 2:
		return ERR_INVALID_PARAMETER
	clockwork_cleared = true
	clockwork_best = rewinds if clockwork_best == 0 else mini(clockwork_best, rewinds)
	return save_progress()

func mark_finale_checkpoint() -> Error:
	if not clockwork_cleared:
		return ERR_UNAUTHORIZED
	finale_checkpoint = 7
	return save_progress()

func clear_finale_checkpoint() -> Error:
	finale_checkpoint = 0
	return save_progress()

func record_finale() -> Error:
	if not clockwork_cleared:
		return ERR_UNAUTHORIZED
	finale_checkpoint = 0
	finale_cleared = true
	return save_progress()

func save_progress() -> Error:
	var cfg: = ConfigFile.new()
	if not read_valid(cfg, PATH):
		read_valid(cfg, BACKUP)
	cfg.set_value("coffee", "cleared", cleared)
	cfg.set_value("coffee", "best_kicks", best)
	cfg.set_value("traffic", "cleared", traffic_cleared)
	cfg.set_value("traffic", "best_kicks", traffic_best)
	cfg.set_value("warehouse", "cleared", warehouse_cleared)
	cfg.set_value("warehouse", "best_kicks", warehouse_best)
	cfg.set_value("cyber", "cleared", cyber_cleared)
	cfg.set_value("cyber", "best_ms", cyber_time_ms)
	cfg.set_value("festival", "cleared", festival_cleared)
	cfg.set_value("festival", "best_pulses", festival_best)
	cfg.set_value("scrapyard", "cleared", scrapyard_cleared)
	cfg.set_value("scrapyard", "best_magnet_uses", scrapyard_best)
	cfg.set_value("underground", "cleared", underground_cleared)
	cfg.set_value("underground", "best_digs", underground_best)
	cfg.set_value("clockwork", "cleared", clockwork_cleared)
	cfg.set_value("clockwork", "best_rewinds", clockwork_best)
	cfg.set_value("finale", "checkpoint", finale_checkpoint)
	cfg.set_value("finale", "cleared", finale_cleared)
	var error: = cfg.save(TEMP)
	if error != OK:
		return error
	var current: = ProjectSettings.globalize_path(PATH)
	var backup: = ProjectSettings.globalize_path(BACKUP)
	var pending: = ProjectSettings.globalize_path(TEMP)
	var check: = ConfigFile.new()
	if read_valid(check, PATH):
		error = DirAccess.copy_absolute(current, backup)
		if error != OK:
			return error
	return DirAccess.rename_absolute(pending, current)
