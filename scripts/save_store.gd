extends RefCounted

var path := "user://progress.json"
const DEFAULT_MUSIC_VOLUME := 36
const LEGACY_ROOMS := {"X01": "18", "X02": "19", "X03": "20"}
const OPTION_MAX := {"volume": 100, "music_volume": 100, "move_speed": 2, "room_titles": 3, "path_weight": 2}
var data := {"version": 1, "language": "en", "completed": {}, "session": {}, "campaign_sessions": {}, "campaign_order": [], "extra_completed": {}, "extra_sessions": {}, "entrances": {}, "sound": true, "motion": true, "paths": false, "fullscreen": false,
	"volume": 100, "music_volume": DEFAULT_MUSIC_VOLUME, "step_sounds": true, "move_speed": 1, "room_titles": 2, "path_weight": 1}
var last_error := ""
var _web_progress: JavaScriptObject

func _init(custom_path: String = "") -> void:
	if not custom_path.is_empty():
		path = custom_path
	elif OS.has_feature("web"):
		# Other Godot games on phyll1s0.com share the same browser origin.
		# Keep ECHO's progress separate from their user://progress.json files.
		DirAccess.make_dir_recursive_absolute("user://echo")
		path = "user://echo/progress.json"
		_web_progress = JavaScriptBridge.get_interface("window").echoProgress
	if FileAccess.file_exists(path):
		_apply_save(JSON.parse_string(FileAccess.get_file_as_string(path)))
	if _web_progress != null:
		_apply_save(JSON.parse_string(_web_progress.loadSave(JSON.stringify(data))))

func _apply_save(parsed: Variant) -> void:
	if not parsed is Dictionary or parsed.get("version") != 1:
		return
	if parsed.get("language") in ["en", "zh_CN"]:
		data.language = parsed.language
	for key in ["completed", "session", "campaign_sessions", "extra_completed", "extra_sessions", "entrances"]:
		if parsed.get(key) is Dictionary:
			data[key] = parsed[key]
	data.campaign_order.clear()
	if parsed.get("campaign_order") is Array:
		for id in parsed.campaign_order:
			if id is String and data.campaign_sessions.has(id) and id not in data.campaign_order:
				data.campaign_order.append(id)
	# Earlier releases kept only the current campaign room.
	var current = data.session.get("level_id")
	if current is String:
		set_campaign_draft(current, data.session)
	else:
		data.session = {}
	for key in ["sound", "motion", "paths", "fullscreen", "step_sounds"]:
		if parsed.get(key) is bool:
			data[key] = parsed[key]
	for key in OPTION_MAX:
		var value = parsed.get(key)
		if (value is int or value is float) and is_finite(value):
			data[key] = roundi(clampf(value, 0, OPTION_MAX[key]))
	if not parsed.has("music_volume"):
		data.music_volume = roundi(DEFAULT_MUSIC_VOLUME * data.volume / 100.0)
	# Keep unopened drafts under their old keys until that room is resumed.
	for old_id in LEGACY_ROOMS:
		if data.extra_completed.has(old_id):
			var new_id: String = LEGACY_ROOMS[old_id]
			if not data.completed.has(new_id): data.completed[new_id] = data.extra_completed[old_id]
			data.extra_completed.erase(old_id)

func campaign_draft(id: String) -> Dictionary:
	var draft = data.session if data.session.get("level_id") == id else data.campaign_sessions.get(id)
	if not draft is Dictionary:
		return {}
	# A preview at beat zero must not mask a real, not-yet-migrated Extra route.
	if not _has_moves(draft) and LEGACY_ROOMS.find_key(id) in data.extra_sessions:
		return {}
	return draft

func _has_moves(draft: Dictionary) -> bool:
	var steps = draft.get("draft")
	var echoes = draft.get("echoes")
	return (steps is Array and steps.size() > 1) or (echoes is Array and not echoes.is_empty()) or draft.has("edit_origin")

func has_campaign_draft(id: String) -> bool:
	return _has_moves(campaign_draft(id))

func has_extra_draft(id: String) -> bool:
	var draft = data.extra_sessions.get(id)
	return draft is Dictionary and draft.get("level_id") == id and _has_moves(draft)

# A pre-0.28 win has no recorded entrance. Never infer one from its beat count.
func entrances(level: Dictionary) -> Array:
	var saved = data.entrances.get(level.id)
	if not level.has("alternate") or not saved is Array: return []
	return [level.entrance, level.alternate.entrance].filter(func(side): return side in saved)

func remember_entrance(level: Dictionary, side: String) -> void:
	if not level.has("alternate") or side not in [level.entrance, level.alternate.entrance]: return
	var known := entrances(level)
	if side not in known: known.append(side)
	data.entrances[level.id] = known

func set_campaign_draft(id: String, draft: Dictionary) -> void:
	data.campaign_order.erase(id)
	if not draft.is_empty():
		data.campaign_order.append(id)
		data.campaign_sessions[id] = draft
		data.session = draft
		return
	data.campaign_sessions.erase(id)
	data.session = {}
	for i in range(data.campaign_order.size() - 1, -1, -1):
		var previous: String = data.campaign_order[i]
		if has_campaign_draft(previous):
			data.session = campaign_draft(previous)
			break

func sync_room_url(id: String, resume: bool = true) -> void:
	if _web_progress == null:
		return
	if resume:
		_apply_save(JSON.parse_string(_web_progress.loadSave(JSON.stringify(data))))
	_web_progress.setRoom(id)

func flush() -> bool:
	last_error = ""
	var serialized := JSON.stringify(data)
	if _web_progress != null:
		serialized = _web_progress.mergeSave(serialized)
		if serialized.is_empty():
			# The shell offers a reload when another tab edited this room.
			return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		last_error = "Could not write the save file."
		return false
	file.store_string(serialized)
	file.flush()
	file.close()
	var error := DirAccess.rename_absolute(path + ".tmp", path)
	if error != OK:
		last_error = "Could not save your progress."
		return false
	if OS.has_feature("web"): JavaScriptBridge.force_fs_sync()
	return true
