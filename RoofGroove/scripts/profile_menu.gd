extends Control

const UI: = preload("res://scripts/ui_kit.gd")
const SAFE_AREA: = preload("res://scripts/safe_area.gd")
const Layout: = preload("res://scripts/menu_layout.gd")
const AvatarFx: = preload("res://scripts/avatar_fx.gd")

var _uid: String = ""
var _profile: Dictionary = {}
var _letter: OptionButton
var _color_index: int = 0
var _avatar_view: PanelContainer
var _status: Label
var _palette_row: HFlowContainer
var _color_buttons: Array[Button] = []
var _is_self: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg: = ColorRect.new()
	bg.color = Color("#14141f")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe: = MarginContainer.new()
	safe.set_script(SAFE_AREA)
	add_child(safe)
	for side in ["left", "right", "top", "bottom"]:
		safe.add_theme_constant_override("margin_" + side, 16 + (Layout.SPACE if side == "top" else 0))
	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	safe.add_child(scroll)
	var center: = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var root: = VBoxContainer.new()
	root.custom_minimum_size = Vector2(minf(get_viewport_rect().size.x - 44.0, 620.0), 0)
	root.add_theme_constant_override("separation", 12)
	center.add_child(root)
	_uid = str(Network.get_meta("profile_target_uid", ""))
	if _uid == "" and Network.cloud != null and Network.cloud.is_signed_in():
		_uid = Network.cloud.uid
	_is_self = Network.cloud != null and Network.cloud.is_signed_in() and _uid == Network.cloud.uid
	root.add_child(UI.label(tr("MY PROFILE" if _is_self else "PLAYER PROFILE"), 28))
	_status = UI.label(tr("Loading profile..."), 13, Color("#ffd666"))
	root.add_child(_status)
	if _is_self:
		_profile = await FriendsSystem.refresh_own_profile()
	else:
		_profile = await FriendsSystem.fetch_profile(_uid)
	if _profile.is_empty():
		_status.text = tr("Could not load this profile. Sign in and try again.")
		root.add_child(_back_button())
		return
	_status.text = ""
	_build_profile(root)


func _build_profile(root: VBoxContainer) -> void:
	var header: = HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	root.add_child(header)
	_avatar_view = _avatar(str(_profile.get("letter", "A")), int(_profile.get("color", 0)), 112, str(_profile.get("badge", "")))
	header.add_child(_avatar_view)
	var identity: = VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(identity)
	identity.add_child(UI.label(str(_profile.get("name", "Player")), 22))
	identity.add_child(UI.label(tr("ID  #%s") % str(_profile.get("player_id", "—")), 14, Color("#c5c8d8")))
	var badge: String = str(_profile.get("badge", ""))
	if badge != "":
		var badge_color: Color = Color("#ffd447") if badge == "VIP" else Color("#48d6c2")
		identity.add_child(UI.label("♛  " + tr(badge), 19, badge_color))
	identity.add_child(UI.label(tr("● ONLINE") if bool(_profile.get("online", false)) else tr("○ OFFLINE"), 13, Color("#60e58a") if bool(_profile.get("online", false)) else Color("#999baa")))
	root.add_child(HSeparator.new())
	root.add_child(UI.label(tr("PLAYER STATISTICS"), 18, Color("#ffd666")))
	var stats: = GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 12)
	stats.add_theme_constant_override("v_separation", 8)
	root.add_child(stats)
	_add_stat(stats, tr("Best checkpoint"), str(_profile.get("checkpoints", 0)))
	_add_stat(stats, tr("Current checkpoint"), str(_profile.get("checkpoint", 0)))
	_add_stat(stats, tr("Play time"), Network.format_time(float(_profile.get("best_time", 0.0))))
	_add_stat(stats, tr("Deaths"), str(_profile.get("deaths", 0)))
	_add_stat(stats, tr("Member since"), _date_text(int(_profile.get("member_since", 0))))
	if not _is_self and bool(Network.get_meta("profile_can_add", false)):
		var add: Button = UI.button(tr("SEND FRIEND REQUEST"), 15, 48.0)
		add.pressed.connect(_send_request)
		root.add_child(add)
	if _is_self:
		root.add_child(HSeparator.new())
		root.add_child(UI.label(tr("PROFILE AVATAR"), 18, Color("#ffd666")))
		var edit_row: = HBoxContainer.new()
		root.add_child(edit_row)
		_letter = OptionButton.new()
		for i in 26:
			_letter.add_item(String.chr(65 + i))
		_letter.select(clampi(str(_profile.get("letter", "A")).unicode_at(0) - 65, 0, 25))
		_letter.item_selected.connect(func(_index): _update_avatar_preview())
		edit_row.add_child(_letter)
		root.add_child(UI.label(tr("Choose a color"), 13, Color("#c5c8d8")))
		_palette_row = HFlowContainer.new()
		_palette_row.add_theme_constant_override("h_separation", 8)
		_palette_row.add_theme_constant_override("v_separation", 8)
		root.add_child(_palette_row)
		_color_index = int(_profile.get("color", 0))
		for i in FriendsSystem.PROFILE_COLORS.size():
			var color_button: Button = UI.button("", 14, 40.0)
			color_button.custom_minimum_size.x = 40
			var style: = StyleBoxFlat.new()
			style.bg_color = FriendsSystem.PROFILE_COLORS[i]
			style.border_color = Color.WHITE if i == _color_index else Color("#313342")
			style.set_border_width_all(3 if i == _color_index else 1)
			color_button.add_theme_stylebox_override("normal", style)
			color_button.add_theme_stylebox_override("hover", style)
			color_button.pressed.connect(_select_color.bind(i))
			_palette_row.add_child(color_button)
			_color_buttons.append(color_button)
		var save: Button = UI.button(tr("SAVE PROFILE"), 15, 48.0)
		save.pressed.connect(_save_profile)
		root.add_child(save)
	if _is_self and not FriendsSystem.inbox_events.is_empty():
		root.add_child(HSeparator.new())
		root.add_child(UI.label(tr("INBOX"), 18, Color("#ffd666")))
		for event in FriendsSystem.inbox_events:
			root.add_child(UI.label("• " + str(event.get("text", "")), 13, Color("#e3e5f1")))
	root.add_child(_back_button())


func _avatar(letter: String, color_index: int, size: int, badge: String = "") -> PanelContainer:
	var panel: = PanelContainer.new()
	panel.custom_minimum_size = Vector2(size, size)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style: = StyleBoxFlat.new()
	style.bg_color = FriendsSystem.PROFILE_COLORS[clampi(color_index, 0, FriendsSystem.PROFILE_COLORS.size() - 1)]
	style.border_color = Color("#d9e7ff")
	style.set_border_width_all(4)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 4
	AvatarFx.decorate_style(style, badge)
	panel.add_theme_stylebox_override("panel", style)
	var center: = CenterContainer.new()
	panel.add_child(center)
	center.add_child(UI.label(letter.to_upper(), maxi(22, size / 2), Color.WHITE))
	AvatarFx.animate(panel, style, badge)
	return panel


func _add_stat(grid: GridContainer, title: String, value: String) -> void:
	var panel: = PanelContainer.new()
	var style: = StyleBoxFlat.new()
	style.bg_color = Color("#20212e")
	style.border_color = Color("#38394c")
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)
	var box: = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	box.add_child(UI.label(title, 11, Color("#9fa3b7")))
	box.add_child(UI.label(value, 15, Color.WHITE))
	grid.add_child(panel)


func _select_color(index: int) -> void:
	_color_index = index
	for i in _color_buttons.size():
		var style: = StyleBoxFlat.new()
		style.bg_color = FriendsSystem.PROFILE_COLORS[i]
		style.border_color = Color.WHITE if i == _color_index else Color("#313342")
		style.set_border_width_all(3 if i == _color_index else 1)
		_color_buttons[i].add_theme_stylebox_override("normal", style)
		_color_buttons[i].add_theme_stylebox_override("hover", style)
	_update_avatar_preview()


func _update_avatar_preview() -> void:
	if _avatar_view == null:
		return
	var style: StyleBoxFlat = _avatar_view.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = FriendsSystem.PROFILE_COLORS[_color_index]
	var center: CenterContainer = _avatar_view.get_child(0)
	var label: Label = center.get_child(0)
	label.text = _letter.get_item_text(_letter.selected) if _letter != null else str(_profile.get("letter", "A"))


func _save_profile() -> void:
	if _letter == null:
		return
	_status.text = tr("Saving...")
	var result: Dictionary = await FriendsSystem.save_profile(_letter.get_item_text(_letter.selected), _color_index)
	_status.text = tr(str(result.get("message", "")))
	if result.get("ok", false):
		_update_avatar_preview()


func _send_request() -> void:
	_status.text = tr("Sending request...")
	var result: Dictionary = await FriendsSystem.send_friend_request(_profile)
	_status.text = tr(str(result.get("message", "")))


func _date_text(unix_time: int) -> String:
	if unix_time <= 0:
		return tr("Unknown")
	var date: Dictionary = Time.get_datetime_dict_from_unix_time(unix_time)
	return "%04d-%02d-%02d" % [date.year, date.month, date.day]


func _back_button() -> Button:
	var back: Button = UI.button(tr("BACK"), 16, 46.0)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://sence/friends_menu.tscn") if not _is_self else get_tree().change_scene_to_file("res://sence/account_hub.tscn"))
	return back
