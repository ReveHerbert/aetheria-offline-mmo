extends RefCounted

const CREATURES = {
	"C": ["Reef Warden", "Reef Wardens"], "J": ["Veil Medusa", "Veil Medusas"],
	"S": ["Brine Serpent", "Brine Serpents"], "W": ["Ivory Wyrm", "Ivory Wyrms"],
	"D": ["Obsidian Drake", "Obsidian Drakes"]
}

var _stamps: Array[int] = []
var _previous_stamps: Array = []
var _previous_best_ms := 0
var _new_best := false
var _legacy_reference := false
var transition_seconds := 0.0

static func room_name(room: Dictionary) -> String:
	if room.has("title"):return room.title
	var boss := String(room.get("name", ""))
	if not boss.is_empty():
		return boss
	var counts := {}
	for creature in String(room.roster):
		counts[creature] = int(counts.get(creature, 0)) + 1
	var names := PackedStringArray()
	for creature in counts:
		var count: int = counts[creature]
		var forms: Array = CREATURES[creature]
		names.append("%d %s" % [count, forms[1]] if count > 1 else forms[0])
	return "  ·  ".join(names)

static func _room_keys(route: Dictionary) -> Array:
	var keys := []
	for room in route.rooms:
		keys.append(JSON.stringify([route.name, room.get("name", ""), int(room.map), room.roster,
			room.get("score", ""), room.get("last", "")]))
	return keys

static func _valid_times(value: Variant, room_count: int) -> bool:
	if not value is Array or value.size() != room_count or room_count == 0:
		return false
	var previous := 0
	for stamp in value:
		if not stamp is int or stamp <= previous:
			return false
		previous = stamp
	return true

static func sanitize(value: Variant, routes: Array, clears: Variant, tide_records: Dictionary) -> Dictionary:
	var clean := {}
	if not value is Dictionary:
		return clean
	for id in routes.size():
		var key := str(id)
		var modes: Variant = value.get(key)
		if not modes is Dictionary:
			continue
		var keys := _room_keys(routes[id])
		var accepted := {}
		for mode in ["normal", "high_tide"]:
			var data: Variant = modes.get(mode)
			if not data is Dictionary or not data.get("rooms") is Array or data.rooms != keys:
				continue
			var times: Variant = data.get("cumulative_ms")
			if not _valid_times(times, keys.size()):
				continue
			if mode == "high_tide":
				if times.back() != tide_records.get(key, {}).get("best_ms", 0):
					continue
			elif not clears is Dictionary or not clears.get(key) is int or clears[key] <= 0:
				continue
			accepted[mode] = {"rooms": keys, "cumulative_ms": times.duplicate()}
		if not accepted.is_empty():
			clean[key] = accepted
	return clean

static func _saved_times(records: Dictionary, id: int, tide: bool) -> Array:
	var modes: Dictionary = records.get(str(id), {})
	var data: Dictionary = modes.get("high_tide" if tide else "normal", {})
	return data.get("cumulative_ms", [])

static func best_ms(records: Dictionary, id: int, tide: bool, tide_best_ms: int) -> int:
	if tide:
		return tide_best_ms
	var times := _saved_times(records, id, false)
	return 0 if times.is_empty() else times.back()

func begin(records: Dictionary, id: int, tide: bool, tide_best_ms: int) -> void:
	_stamps.clear()
	_previous_stamps = _saved_times(records, id, tide).duplicate()
	_previous_best_ms = best_ms(records, id, tide, tide_best_ms)
	_new_best = false
	_legacy_reference = tide and _previous_best_ms > 0 and _previous_stamps.is_empty()
	transition_seconds = 0.0

func comparison_ms(run_seconds: float) -> int:
	# Pre-split High Tide records timed the entire expedition, including the
	# forced presentations after cleared rooms. Compare on their original clock.
	return roundi((run_seconds + (transition_seconds if _legacy_reference else 0.0)) * 1000.0)

func clear_room(index: int, elapsed_ms: int) -> void:
	if index == _stamps.size():
		var previous := 0 if _stamps.is_empty() else int(_stamps.back())
		if elapsed_ms > previous:
			_stamps.append(elapsed_ms)

func record_clear(records: Dictionary, id: int, tide: bool, route: Dictionary, run_seconds: float) -> bool:
	if _stamps.size() != route.rooms.size() or _stamps.is_empty():
		return false
	if _previous_best_ms > 0 and comparison_ms(run_seconds) >= _previous_best_ms:
		return false
	var key := str(id)
	var modes: Dictionary = records.get(key, {})
	modes["high_tide" if tide else "normal"] = {"rooms": _room_keys(route), "cumulative_ms": _stamps.duplicate()}
	records[key] = modes
	_new_best = true
	return true

func report(rooms: Array, chamber: int, fallen: bool, run_seconds: float) -> Dictionary:
	var elapsed_ms := roundi(run_seconds * 1000.0)
	var rows: Array[Dictionary] = []
	for i in rooms.size():
		var state := "pending"
		var stamp := 0
		var duration := 0
		if i < _stamps.size():
			state = "cleared"
			stamp = _stamps[i]
		elif i == chamber:
			state = "fallen" if fallen else "active"
			stamp = elapsed_ms
		if state != "pending":
			var last_stamp := 0 if i == 0 or i > _stamps.size() else _stamps[i-1]
			duration = maxi(0, stamp - last_stamp)
		var reference := 0
		var reference_duration := 0
		if state != "pending" and i < _previous_stamps.size():
			reference = _previous_stamps[i]
			reference_duration = reference - (0 if i == 0 else int(_previous_stamps[i-1]))
		rows.append({"index": i, "name": room_name(rooms[i]), "state": state,
			"duration_ms": duration, "cumulative_ms": stamp,
			"previous_duration_ms": reference_duration, "previous_cumulative_ms": reference})
	return {"rows": rows, "elapsed_ms": elapsed_ms, "previous_best_ms": _previous_best_ms,
		"legacy_reference": _legacy_reference, "comparison_ms": comparison_ms(run_seconds),
		"best_ms": _stamps.back() if _new_best else _previous_best_ms, "new_best": _new_best}
