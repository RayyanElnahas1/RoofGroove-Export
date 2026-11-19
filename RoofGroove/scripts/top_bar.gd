extends CanvasLayer
## Top toolbar shown on menu screens: avatar, account name, tokens and gems.
## Gems are READ-ONLY here: they are added from Firebase (players/{uid}.gems) only.

const UI: = preload("res://scripts/ui_kit.gd")
const HEIGHT: = 56.0
const MENU_SCENES: = ["main_menu", "account_hub", "account_menu", "shop_menu", "friends_menu", "profile_menu",
	"settings_menu", "play_menu", "online_menu", "worlds_menu", "information", "checkpoint_selector"]

var _bar: PanelContainer
var _avatar: PanelContainer
var _avatar_style: StyleBoxFlat
var _avatar_label: Label
var _name_label: Label
var _tokens_label: Label
var _gems_label: Label
var _accum: = 0.0


func _ready() -> void :
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	Economy.tokens_changed.connect(_refresh)
	get_viewport().size_changed.connect(_layout)
	_refresh()
	_layout()


func _build() -> void :
	_bar = PanelContainer.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var style: = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.09, 0.94)
	style.border_color = Color("#3b3f5c")
	style.border_width_bottom = 3
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	_bar.add_theme_stylebox_override("panel", style)
	add_child(_bar)
	_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_bar.custom_minimum_size = Vector2(0, HEIGHT)

	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_bar.add_child(row)

	_avatar = PanelContainer.new()
	_avatar.custom_minimum_size = Vector2(40, 40)
	_avatar.mouse_filter = Control.MOUSE_FILTER_STOP
	_avatar_style = StyleBoxFlat.new()
	_avatar_style.border_color = Color("#d9e7ff")
	_avatar_style.set_border_width_all(3)
	_avatar.add_theme_stylebox_override("panel", _avatar_style)
	var center: = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar.add_child(center)
	_avatar_label = UI.label("A", 20)
	_avatar_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_avatar_label)
	_avatar.gui_input.connect(_on_avatar_input)
	row.add_child(_avatar)

	_name_label = UI.label("", 14)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.clip_text = true
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_name_label)

	_tokens_label = UI.label("", 13, Color(1, 0.85, 0.4))
	_tokens_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_tokens_label)
	_gems_label = UI.label("", 13, Color("#5fe3ff"))
	_gems_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_gems_label)


func _process(delta: float) -> void :
	_accum += delta
	if _accum < 0.4:
		return
	_accum = 0.0
	var scene: Node = get_tree().current_scene
	var show_bar: = false
	if scene != null:
		show_bar = MENU_SCENES.has(scene.scene_file_path.get_file().get_basename())
	_bar.visible = show_bar
	if show_bar:
		_refresh()


func _refresh() -> void :
	if _bar == null:
		return
	_name_label.text = Network.player_name
	_tokens_label.text = "%s %d" % [tr("TOKENS"), Economy.balance()]
	_gems_label.text = "%s %d" % [tr("GEMS"), Economy.gem_balance()]
	var colors: Array[Color] = FriendsSystem.PROFILE_COLORS
	_avatar_style.bg_color = colors[clampi(FriendsSystem.profile_color, 0, colors.size() - 1)]
	_avatar_label.text = FriendsSystem.profile_letter.to_upper()


func _layout() -> void :
	if _bar == null:
		return
	var top: = 0.0
	if OS.has_feature("mobile"):
		var vp: = get_viewport().get_visible_rect().size
		var win: = Vector2(DisplayServer.window_get_size())
		var safe: = Rect2(DisplayServer.get_display_safe_area())
		if win.y > 0.0:
			top = maxf(0.0, safe.position.y) * vp.y / win.y
	_bar.offset_top = top
	_bar.offset_bottom = top + HEIGHT


func _on_avatar_input(event: InputEvent) -> void :
	var pressed: = false
	if event is InputEventMouseButton:
		pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		pressed = event.pressed
	if not pressed:
		return
	var scene: Node = get_tree().current_scene
	if scene != null and scene.scene_file_path.get_file().get_basename() == "profile_menu":
		return
	if Network.cloud != null and Network.cloud.is_signed_in():
		Network.set_meta("profile_target_uid", Network.cloud.uid)
		Network.set_meta("profile_can_add", false)
	else:
		Network.set_meta("profile_target_uid", "")
	get_tree().change_scene_to_file("res://sence/profile_menu.tscn")
