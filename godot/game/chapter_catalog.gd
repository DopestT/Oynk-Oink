extends RefCounted

const Ledger = preload("res://game/chapter_progress.gd")
const ENTRY: = "res://coffee_chapter_start.tscn"
const FINALE: = "res://expanded_domino_engine.tscn"
const IDS: = [["daily_grind", "service_alley", "morning_rush"], ["quiet_junction", "tram_depot", "three_street_switch"], 
	["loading_bay", "crate_maze", "freight_lift"], ["boot_room", "server_loop", "arcade_blackout"], 
	["soundcheck", "parade_fork", "grandstand"], ["sorting_pen", "crane_crossing", "breaker_yard"], 
	["first_burrow", "two_mouth_tunnel", "pump_station"], ["counterweight_cellar", "escapement_walk", "clock_tower"]]
const TITLES: = [["The Daily Grind", "Service Alley", "Morning Rush"], ["Quiet Junction", "Tram Depot", "Three Street Switch"], 
	["Loading Bay", "Crate Maze", "Freight Lift"], ["Boot Room", "Server Loop", "Arcade Blackout"], 
	["Soundcheck", "Parade Fork", "The Grandstand"], ["Sorting Pen", "Crane Crossing", "Breaker Yard"], 
	["First Burrow", "Two-Mouth Tunnel", "Pump Station"], ["Counterweight Cellar", "Escapement Walk", "Clock Tower"]]
const DISTRICTS: = ["Coffee", "Traffic", "Warehouse", "Cyber", "Festival", "Scrapyard", "Underground", "Clockwork"]
const CREW: = ["Oynk", "Penny", "Porkchop", "Glitch", "Snort", "Truffle", "Nibbles", "Grumble"]
const MARKS: = [["morning_express", "Express"], ["switchcraft", "Switchcraft"], ["first_class_freight", "First-Class Freight"], ["clean_signal", "Clean Signal"], ["festival_encore", "Encore"], ["breaker_precision", "Precision"], ["pump_clean_run", "Clean Run"], ["tower_perfect_time", "Perfect Time"]]

static func path(chapter: int, map: int) -> String:
	if chapter < 0 or chapter >= IDS.size() or map < 0 or map >= IDS[chapter].size(): return ""
	return "res://" + IDS[chapter][map] + ".tscn"

static func locate(at: String) -> Vector2i:
	var stem: = at.get_file().get_basename()
	for chapter in range(IDS.size()):
		var map: int = IDS[chapter].find(stem)
		if map >= 0 and at == path(chapter, map): return Vector2i(chapter, map)
	return Vector2i(-1, -1)

static func resume(ledger: RefCounted, opened: Error) -> String:
	if opened != OK: return path(0, 0)
	if ledger.can_enter_finale(): return FINALE
	for chapter in range(IDS.size() - 1, -1, -1):
		for map in range(IDS[chapter].size() - 1, -1, -1):
			if ledger.can_enter(Ledger.ORDER[chapter], map + 1): return path(chapter, map)
	return path(0, 0)

static func cleared(ledger: RefCounted, chapter: int, map: int) -> bool:
	return not path(chapter, map).is_empty() and int(ledger.levels[Ledger.ORDER[chapter]]) > map and ledger.can_enter(Ledger.ORDER[chapter], map + 1)
