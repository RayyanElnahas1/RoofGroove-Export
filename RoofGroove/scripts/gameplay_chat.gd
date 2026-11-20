extends Node

const UI := preload("res://scripts/ui_kit.gd")
const FONT: Font = preload("res://fonts/PixelOperator8.ttf")
const MAX_VISIBLE_MESSAGES := 8

class ToolbarIcon extends Control:
	var glyph_kind := "mic"
	func _draw() -> void:
		var ink := Color(0.96, 0.94, 1.0)
		if glyph_kind == "mic":
			draw_rect(Rect2(13, 5, 8, 15), ink, true)
			draw_arc(Vector2(17, 17), 10, 0.0, PI, 24, ink, 2.0, true)
			draw_line(Vector2(17, 27), Vector2(17, 30), ink, 2.0, true)
			draw_line(Vector2(12, 30), Vector2(22, 30), ink, 2.0, true)
		else:
			draw_rect(Rect2(5, 7, 24, 17), ink, false, 2.0)
			draw_line(Vector2(10, 24), Vector2(7, 29), ink, 2.0, true)
			draw_line(Vector2(7, 29), Vector2(16, 24), ink, 2.0, true)
			draw_line(Vector2(10, 13), Vector2(24, 13), ink, 1.5, true)
			draw_line(Vector2(10, 18), Vector2(21, 18), ink, 1.5, true)

var _panel: PanelContainer
var _feed: Label
var _entry: LineEdit
var _status: Label
var _mic_button: Button
var _mic_icon: Label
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
	toolbar.offset_left = -112.0
	toolbar.offset_right = -14.0
	toolbar.offset_top = 18.0
	toolbar.offset_bottom = 77.0
	toolbar.add_theme_constant_override("separation", 7)
	root.add_child(toolbar)
	var chat_group := _make_toolbar_group(toolbar, "chat", "T")
	var chat_button: Button = chat_group[0]
	chat_button.tooltip_text = tr("CHAT") + (" (T)" if OS.has_feature("pc") else "")
	chat_button.pressed.connect(_toggle_chat)
	var mic_group := _make_toolbar_group(toolbar, "mic", "V")
	_mic_button = mic_group[0]
	_mic_icon = mic_group[1]
	_mic_button.tooltip_text = tr("MIC OFF") + (" (V)" if OS.has_feature("pc") else "")
	_mic_button.pressed.connect(_toggle_mic)
	_status = UI.label("MIC OFF", 10, Color(0.86, 0.87, 0.93), 220.0)
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_status.offset_left = -230.0
	_status.offset_right = -14.0
	_status.offset_top = 80.0
	_status.offset_bottom = 100.0
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_status)
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -322.0
	_panel.offset_right = -12.0
	_panel.offset_top = 108.0
	_panel.offset_bottom = 380.0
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



func _make_toolbar_group(toolbar: HBoxContainer, kind: String, shortcut: String) -> Array:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 1)
	group.custom_minimum_size = Vector2(45, 58)
	toolbar.add_child(group)
	var button := Button.new()
	button.custom_minimum_size = Vector2(45, 38)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.10, 0.20, 0.95)
	normal.border_color = Color(0.55, 0.46, 0.82, 0.96)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.22, 0.17, 0.34, 0.98)
	button.add_theme_stylebox_override("hover", hover)
	group.add_child(button)
	var icon := ToolbarIcon.new()
	icon.glyph_kind = kind
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	var hint := UI.label(shortcut if OS.has_feature("pc") else "", 9, Color(0.76, 0.73, 0.88), 45.0)
	hint.custom_minimum_size = Vector2(45, 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	group.add_child(hint)
	return [button, icon]

func _toggle_mic() -> void:
	VoiceChat.set_mic_enabled(not VoiceChat.is_mic_enabled())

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
	if _mic_button != null and is_instance_valid(_mic_button):
		_mic_button.tooltip_text = tr("MIC ON") if VoiceChat.is_mic_enabled() else tr("MIC OFF")
	if _mic_icon != null and is_instance_valid(_mic_icon):
		_mic_icon.modulate = Color(0.55, 1.0, 0.70) if VoiceChat.is_mic_enabled() else Color.WHITE


func _on_disconnected() -> void:
	if VoiceChat.is_mic_enabled():
		VoiceChat.set_mic_enabled(false)
	queue_free()


func _input(event: InputEvent) -> void:
	if not OS.has_feature("pc") or not (event is InputEventKey):
		return
	if _entry != null and _entry.has_focus():
		return
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_V:
		_toggle_mic()
	elif event.keycode == KEY_T:
		_toggle_chat()
