extends Control

const UI: = preload("res://scripts/ui_kit.gd")
const SAFE_AREA: = preload("res://scripts/safe_area.gd")

var _friend_list: VBoxContainer
var _player_id_label: Label
var _status: Label
var _id_input: LineEdit
var _add_btn: Button


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg: = ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var safe: = MarginContainer.new()
	safe.set_script(SAFE_AREA)
	add_child(safe)

	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	safe.add_child(scroll)

	var center: = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var col: = VBoxContainer.new()
	col.custom_minimum_size = Vector2(560, 0)
	col.add_theme_constant_override("separation", 12)
	center.add_child(col)

	col.add_child(UI.label("FRIENDS", 32))
	_player_id_label = UI.label("", 16, Color(1, 0.85, 0.4), 560.0)
	col.add_child(_player_id_label)
	col.add_child(HSeparator.new())

	var add_row: = HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 8)
	col.add_child(add_row)
	_id_input = LineEdit.new()
	_id_input.placeholder_text = "Friend ID"
	_id_input.custom_minimum_size = Vector2(300, 44)
	_id_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_id_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_id_input.text_submitted.connect( func(_t): _on_add())
	add_row.add_child(_id_input)
	_add_btn = UI.button("ADD", 16, 44.0)
	_add_btn.pressed.connect(_on_add)
	add_row.add_child(_add_btn)

	_status = UI.label("", 14, Color(0.8, 0.8, 0.85), 560.0)
	col.add_child(_status)
	col.add_child(HSeparator.new())

	_friend_list = VBoxContainer.new()
	_friend_list.add_theme_constant_override("separation", 8)
	col.add_child(_friend_list)

	var refresh: = UI.button("REFRESH", 16, 44.0)
	refresh.pressed.connect(_on_refresh)
	col.add_child(refresh)

	var back: = UI.button("BACK", 18, 48.0)
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://sence/account_hub.tscn"))
	col.add_child(back)

	FriendsSystem.friends_updated.connect(_refresh_list)
	FriendsSystem.id_ready.connect( func(_id): _update_id_label())
	_update_id_label()
	_refresh_list()
	FriendsSystem.refresh_all()


func _update_id_label() -> void :
	_player_id_label.text = tr("Your ID: %s") % FriendsSystem.player_id


func _on_refresh() -> void :
	_status.text = "Updating..."
	await FriendsSystem.refresh_all()
	_status.text = ""


func _on_add() -> void :
	var text: = _id_input.text
	if text.strip_edges() == "":
		return
	_add_btn.disabled = true
	_status.text = "Searching..."
	var r: Dictionary = await FriendsSystem.add_friend(text)
	_add_btn.disabled = false
	_status.text = str(r["message"])
	if r["ok"]:
		_id_input.clear()


func _refresh_list() -> void :
	for child in _friend_list.get_children():
		child.queue_free()

	if FriendsSystem.friends.is_empty():
		_friend_list.add_child(UI.label("No friends yet. Add one by ID!", 16, Color(0.8, 0.8, 0.85)))
		return

	for fid in FriendsSystem.friends:
		var friend: Dictionary = FriendsSystem.friends[fid]
		var row: = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_friend_list.add_child(row)

		var info: = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UI.label("%s  (ID %s)" % [friend.get("name", "Player"), fid], 14))
		info.add_child(UI.label(tr("Checkpoints: %d | Time: %s") % [int(friend.get("checkpoints", 0)), _fmt_time(float(friend.get("best_time", 0.0)))], 12, Color(0.8, 0.8, 0.85)))

		var del_btn: = UI.button("X", 18, 40.0)
		del_btn.custom_minimum_size.x = 48
		del_btn.pressed.connect( func(): FriendsSystem.remove_friend(fid))
		row.add_child(del_btn)


func _fmt_time(seconds: float) -> String:
	var s: = int(seconds)
	return "%dh %02dm" % [s / 3600, (s % 3600) / 60]
