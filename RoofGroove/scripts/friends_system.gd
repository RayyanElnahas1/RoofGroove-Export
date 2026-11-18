extends Node







signal friends_updated
signal id_ready(player_id: String)
signal invite_received(from_name: String, code: String)

const FRIENDS_FILE: = "user://friends.cfg"
const MIN_PUBLIC_ID: = 10000
const MAX_FRIENDS: = 50
const INVITE_POLL_SECONDS: = 8.0
const INVITE_MAX_AGE: = 120.0
const UI: = preload("res://scripts/ui_kit.gd")

var friends: Dictionary = {}
var player_id: = ""
var _registering: = false
var pending_join_code: = ""
var _polling: = false
var _popup: CanvasLayer = null


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_load()
	if player_id == "" or player_id == "0":
		player_id = _random_id()
		_save()
	var timer: = Timer.new()
	timer.wait_time = INVITE_POLL_SECONDS
	timer.autostart = true
	timer.timeout.connect(_poll_invites)
	add_child(timer)





func register_id(cloud_pid: String = "") -> void :
	var c: Node = Network.cloud
	if c == null or not c.is_signed_in() or _registering:
		return
	_registering = true


	if cloud_pid != "" and cloud_pid != player_id:
		var rc: Dictionary = await c.doc_get("ids/" + cloud_pid)
		if rc["ok"] and _str_field(rc["data"], "uid") == c.uid:
			player_id = cloud_pid
			_save()


	for attempt in 8:
		var r: Dictionary = await c.doc_get("ids/" + player_id)
		if r["ok"]:
			if _str_field(r["data"], "uid") == c.uid:
				break
			player_id = _random_id()
			_save()
			continue
		if int(r["code"]) != 404:
			break
		var w: Dictionary = await c.doc_create("ids/" + player_id, {"uid": {"stringValue": c.uid}})
		if w["ok"]:
			break
		player_id = _random_id()
		_save()

	_registering = false
	id_ready.emit(player_id)
	friends_updated.emit()






func add_friend(friend_id: String) -> Dictionary:
	friend_id = friend_id.strip_edges()
	if friend_id == "" or friend_id.to_int() <= 0 or str(friend_id.to_int()) != friend_id:
		return _result(false, "Enter a numeric ID")
	if friend_id == player_id:
		return _result(false, "That's your own ID")
	if friends.has(friend_id):
		return _result(false, "Already in your friends list")
	if friends.size() >= MAX_FRIENDS:
		return _result(false, "Friends list is full")

	var c: Node = Network.cloud
	if c == null or not c.is_signed_in():
		return _result(false, "Sign in first (ACCOUNT / RANKING)")

	var r: Dictionary = await c.doc_get("ids/" + friend_id)
	if int(r["code"]) == 404:
		return _result(false, "ID not found")
	if not r["ok"]:
		return _result(false, "Connection problem, try again")
	var fuid: = _str_field(r["data"], "uid")
	if fuid == "":
		return _result(false, "ID not found")
	if fuid == c.uid:
		return _result(false, "That's your own ID")

	var stats: Dictionary = await _fetch_stats(c, fuid)
	friends[friend_id] = {
		"uid": fuid, 
		"name": stats["name"], 
		"checkpoints": stats["checkpoints"], 
		"best_time": stats["best_time"], 
	}
	_save()
	friends_updated.emit()
	return _result(true, tr("Added %s") % stats["name"])


func remove_friend(friend_id: String) -> bool:
	if not friends.has(friend_id):
		return false
	friends.erase(friend_id)
	_save()
	friends_updated.emit()
	return true


func get_friend_stats(friend_id: String) -> Dictionary:
	return friends[friend_id].duplicate() if friends.has(friend_id) else {}



func refresh_all() -> void :
	var c: Node = Network.cloud
	if c == null or not c.is_signed_in() or friends.is_empty():
		return
	for fid in friends.keys():
		if not friends.has(fid):
			continue
		var stats: Dictionary = await _fetch_stats(c, str(friends[fid].get("uid", "")))
		if friends.has(fid):
			friends[fid]["name"] = stats["name"]
			friends[fid]["checkpoints"] = stats["checkpoints"]
			friends[fid]["best_time"] = stats["best_time"]
	_save()
	friends_updated.emit()







func send_invite(friend_id: String) -> Dictionary:
	if not friends.has(friend_id):
		return _result(false, "Not in your friends list")
	var c: Node = Network.cloud
	if c == null or not c.is_signed_in():
		return _result(false, "Sign in first (ACCOUNT / RANKING)")
	if not Network.in_room() or Network.mode != Network.Mode.ONLINE or Network.room_code == "":
		return _result(false, "Invites work in online rooms only")
	var friend: Dictionary = friends[friend_id]
	var fields: = {
		"from_uid": {"stringValue": c.uid}, 
		"from_name": {"stringValue": Network.player_name}, 
		"code": {"stringValue": Network.invite_code}, 
	}
	var r: Dictionary = await c.doc_set("invites/" + str(friend.get("uid", "")), fields)
	if r["ok"]:
		return _result(true, tr("Invite sent to %s") % friend.get("name", "friend"))

	var code: = int(r.get("code", 0))
	push_warning("send_invite failed: HTTP %d  %s" % [code, c._error_text(r)])
	return _result(false, tr("Could not send the invite") + " (%s)" % (str(code) if code > 0 else tr("no internet")))


func _poll_invites() -> void :
	if _polling:
		return
	var c: Node = Network.cloud
	if c == null or not c.is_signed_in() or friends.is_empty():
		return
	_polling = true
	var path: = "invites/" + str(c.uid)
	var r: Dictionary = await c.doc_get(path)
	if r["ok"] and r["data"] is Dictionary and r["data"].has("fields"):
		var from_uid: = _str_field(r["data"], "from_uid")
		var from_name: = _str_field(r["data"], "from_name")
		var code: = _str_field(r["data"], "code")
		var age: = 9999.0
		var stamp: = str(r["data"].get("updateTime", ""))
		if stamp.length() >= 19:
			age = Time.get_unix_time_from_system() - Time.get_unix_time_from_datetime_string(stamp.substr(0, 19))
		await c.doc_delete(path)
		var from_friend: = false
		for fid in friends:
			if str(friends[fid].get("uid", "")) == from_uid:
				from_friend = true
				from_name = str(friends[fid].get("name", from_name))
		if from_friend and code.length() == 4 and age <= INVITE_MAX_AGE and not Network.in_room():
			invite_received.emit(from_name, code)
			_show_invite_popup(from_name, code)
	_polling = false


func _show_invite_popup(from_name: String, code: String) -> void :
	if _popup != null and is_instance_valid(_popup):
		_popup.queue_free()
	_popup = CanvasLayer.new()
	_popup.layer = 100
	add_child(_popup)

	var panel: = PanelContainer.new()
	_popup.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.offset_top = 40
	var margin: = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)
	col.add_child(UI.label("%s invited you to play" % from_name, 16))
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var join: = UI.button("JOIN", 16, 44.0)
	join.pressed.connect( func(): _accept_invite(code))
	row.add_child(join)
	var dismiss: = UI.button("LATER", 16, 44.0)
	dismiss.pressed.connect(_close_popup)
	row.add_child(dismiss)

	get_tree().create_timer(25.0).timeout.connect(_auto_close_popup.bind(_popup))


func _accept_invite(code: String) -> void :
	pending_join_code = code
	_close_popup()
	get_tree().change_scene_to_file("res://sence/online_menu.tscn")


func _auto_close_popup(ref: CanvasLayer) -> void :
	if is_instance_valid(ref) and ref == _popup:
		_close_popup()


func _close_popup() -> void :
	if _popup != null and is_instance_valid(_popup):
		_popup.queue_free()
	_popup = null




func _fetch_stats(c: Node, uid: String) -> Dictionary:
	var out: = {"name": "Player", "checkpoints": 0, "best_time": 0.0}
	if uid == "":
		return out
	var r: Dictionary = await c.doc_get("players/" + uid)
	if r["ok"] and r["data"] is Dictionary:
		var f: Dictionary = r["data"].get("fields", {})
		out["name"] = str(c._fv(f, "name", "Player"))
		out["checkpoints"] = int(c._fv(f, "best_checkpoint", 0))
		out["best_time"] = float(c._fv(f, "play_time", 0.0))
	return out


func _str_field(data: Variant, key: String) -> String:
	if data is Dictionary and data.has("fields"):
		var f: Variant = data["fields"].get(key, {})
		if f is Dictionary and f.has("stringValue"):
			return str(f["stringValue"])
	return ""


func _random_id() -> String:
	return str(MIN_PUBLIC_ID + randi() % 90000)


func _result(ok: bool, message: String) -> Dictionary:
	return {"ok": ok, "message": message}


func _load() -> void :
	var cfg: = ConfigFile.new()
	if cfg.load(FRIENDS_FILE) != OK:
		return
	player_id = str(cfg.get_value("player", "id", ""))
	if cfg.has_section("friends"):
		for fid in cfg.get_section_keys("friends"):
			var data: Variant = cfg.get_value("friends", fid, {})
			if data is Dictionary:
				friends[fid] = data


func _save() -> void :
	var cfg: = ConfigFile.new()
	cfg.set_value("player", "id", player_id)
	for fid in friends:
		cfg.set_value("friends", fid, friends[fid])
	cfg.save(FRIENDS_FILE)
