extends Node

const UI := preload("res://scripts/ui_kit.gd")
const FONT: Font = preload("res://fonts/PixelOperator8.ttf")
const MAX_VISIBLE_MESSAGES := 8

var _panel: PanelContainer
var _feed: Label
var _entry: LineEdit
var _status: Label
var _talk_button: Button
var _messages: Array[String] = []


func _ready() -> void:
	if not Network.in_room():
		queue_free()
		return
	_build_overlay()
	if not Network.chat_received.is_connected(_on_chat_received):
		Network.chat_received.connect(_on_chat_received)
	if not VoiceChat.status_changed.is_connected(_on_voice_status):
		VoiceChat.status_changed.connect(_on_voice_status)
	if not Network.disconnected.is_connected(_on_disconnected):
		Network.disconnected.connect(_on_disconnected)


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 35
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var toolbar := HBoxContainer.new()
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	toolbar.offset_left = -318.0
	toolbar.offset_right = -70.0
	toolbar.offset_top = 58.0
	toolbar.offset_bottom = 104.0
	toolbar.add_theme_constant_override("separation", 8)
	root.add_child(toolbar)

	var chat_button := UI.button("CHAT", 14, 44.0)
	chat_button.custom_minimum_size = Vector2(78, 44)
	chat_button.focus_mode = Control.FOCUS_NONE
	chat_button.pressed.connect(_toggle_chat)
	toolbar.add_child(chat_button)

	_talk_button = UI.button("HOLD TO TALK (V)", 12, 44.0)
	_talk_button.custom_minimum_size = Vector2(160, 44)
	_talk_button.focus_mode = Control.FOCUS_NONE
	_talk_button.button_down.connect(func() -> void: VoiceChat.push_to_talk(true))
	_talk_button.button_up.connect(func() -> void: VoiceChat.push_to_talk(false))
	toolbar.add_child(_talk_button)

	_status = UI.label("MIC OFF", 11, Color(0.86, 0.87, 0.93), 240.0)
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_status.offset_left = -310.0
	_status.offset_right = -12.0
	_status.offset_top = 106.0
	_status.offset_bottom = 128.0
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_status)

	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -322.0
	_panel.offset_right = -12.0
	_panel.offset_top = 132.0
	_panel.offset_bottom = 404.0
	_panel.custom_minimum_size = Vector2(300, 250)
	_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.065, 0.11, 0.94)
	panel_style.border_color = Color(0.45, 0.39, 0.72, 0.95)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(_panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var heading_row := HBoxContainer.new()
	column.add_child(heading_row)
	var heading := UI.label("CHAT", 16, Color(1.0, 0.84, 0.37))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_row.add_child(heading)
	var close_button := UI.button("CLOSE", 10, 32.0)
	close_button.pressed.connect(_toggle_chat)
	heading_row.add_child(close_button)

	_feed = Label.new()
	_feed.add_theme_font_override("font", FONT)
	_feed.add_theme_font_size_override("font_size", 13)
	_feed.add_theme_color_override("font_color", Color(0.94, 0.95, 1.0))
	_feed.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.8))
	_feed.add_theme_constant_override("outline_size", 2)
	_feed.custom_minimum_size = Vector2(275, 150)
	_feed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_feed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feed.text_direction = Control.TEXT_DIRECTION_AUTO
	column.add_child(_feed)

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	column.add_child(input_row)
	_entry = LineEdit.new()
	_entry.placeholder_text = tr("TYPE A MESSAGE")
	_entry.max_length = Network.CHAT_MAX_CHARS
	_entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry.add_theme_font_override("font", FONT)
	_entry.add_theme_font_size_override("font_size", 13)
	_entry.text_submitted.connect(_send_message)
	input_row.add_child(_entry)
	var send_button := UI.button("SEND", 11, 38.0)
	send_button.pressed.connect(func() -> void: _send_message(_entry.text))
	input_row.add_child(send_button)


func _toggle_chat() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		_entry.grab_focus()
	else:
		_entry.release_focus()


func _send_message(raw: String) -> void:
	var message := raw.strip_edges().strip_escapes().replace("\n", " ").replace("\r", " ").left(Network.CHAT_MAX_CHARS)
	if message.is_empty():
		return
	Network.send_chat_message(message)
	_entry.clear()
	_entry.release_focus()


func _on_chat_received(peer_id: int, player_name: String, message: String) -> void:
	_messages.append("%s: %s" % [player_name.left(Network.NAME_MAX), message.left(Network.CHAT_MAX_CHARS)])
	while _messages.size() > MAX_VISIBLE_MESSAGES:
		_messages.pop_front()
	_feed.text = "\n".join(_messages)
	if not _panel.visible:
		_status.text = tr("CHAT") + "  •  " + player_name.left(Network.NAME_MAX)


func _on_voice_status(key: String) -> void:
	_status.text = tr(key)


func _on_disconnected() -> void:
	if _talk_button != null:
		_talk_button.set_pressed_no_signal(false)
	queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_V:
		if event.pressed and not event.echo and (_entry == null or not _entry.has_focus()):
			VoiceChat.push_to_talk(true)
		elif not event.pressed:
			VoiceChat.push_to_talk(false)
