extends Control


const UI: = preload("res://scripts/ui_kit.gd")
const SAFE_AREA: = preload("res://scripts/safe_area.gd")
const ICON_UP: Texture2D = preload("res://mobile_buttons_png/upbutton.png")
const ICON_RIGHT: Texture2D = preload("res://mobile_buttons_png/rightbutton.png")
const ICON_LEFT: Texture2D = preload("res://mobile_buttons_png/leftbutton.png")
const CONTACT: = preload("res://scripts/contact_links.gd")

var _info_col: VBoxContainer
var _contact_col: VBoxContainer


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg: = ColorRect.new()
	bg.color = Color.BLACK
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

	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 56)
	center.add_child(row)

	var knight_holder: = Control.new()
	knight_holder.custom_minimum_size = Vector2(300, 300)
	row.add_child(knight_holder)
	var knight: = UI.make_knight(9.0)
	Economy.bind(knight)
	knight.position = Vector2(150, 150)
	knight_holder.add_child(knight)

	var col: = VBoxContainer.new()
	_info_col = col
	col.custom_minimum_size = Vector2(560, 0)
	col.add_theme_constant_override("separation", 14)
	row.add_child(col)

	col.add_child(UI.label("CONTROLS", 32))
	col.add_child(_control_row(ICON_UP, "JUMP  -  UP ARROW"))
	col.add_child(_control_row(ICON_RIGHT, "RIGHT  -  RIGHT ARROW"))
	col.add_child(_control_row(ICON_LEFT, "LEFT  -  LEFT ARROW"))
	col.add_child(UI.label("On phones use the buttons on screen", 14, Color(0.8, 0.8, 0.85), 560.0))
	col.add_child(HSeparator.new())
	col.add_child(UI.label("MORE INFORMATION", 24))
	col.add_child(UI.label("Developed in Godot", 16))
	col.add_child(UI.label("Pixel Studio", 16, Color.WHITE, 560.0))
	col.add_child(UI.label("Thanks for playing", 16))
	col.add_child(UI.label(tr("Version %s") % Updater.current_version(), 14, Color(0.8, 0.8, 0.85)))

	var contact_btn: = UI.button("CONTACT US", 20, 52.0)
	contact_btn.pressed.connect(_show_contact.bind(true))
	col.add_child(contact_btn)

	var back: = UI.button("BACK", 22, 56.0)
	back.pressed.connect(_go_back)
	col.add_child(back)

	_build_contact(row)



func _build_contact(row: HBoxContainer) -> void :
	_contact_col = VBoxContainer.new()
	_contact_col.custom_minimum_size = Vector2(560, 0)
	_contact_col.add_theme_constant_override("separation", 14)
	_contact_col.visible = false
	row.add_child(_contact_col)

	_contact_col.add_child(UI.label("CONTACT US", 32))
	var shown: = 0


	var my_links: = [
		{"name": "Offical Site", "url": "https://roofgroove.netlify.app/"}, 
		{"name": "Discord", "url": "https://discord.com/users/1358343291426312217"}, 
		{"name": "Instagram", "url": "https://www.instagram.com/rayyanelnahas"}, 
		{"name": "TikTok", "url": "https://www.tiktok.com/@priv_re1"}
	]

	for item in my_links:
		var link_name: = str(item.get("name", "")).strip_edges()
		var url: = str(item.get("url", "")).strip_edges()
		if link_name == "" or url == "":
			continue
		if not url.contains("://"):
			url = "https://" + url
		var btn: = UI.button(link_name, 20, 52.0)
		btn.pressed.connect( func(): OS.shell_open(url))
		_contact_col.add_child(btn)
		shown += 1
	if shown == 0:
		_contact_col.add_child(UI.label("No contact links yet", 16, Color(0.8, 0.8, 0.85), 560.0))

	var contact_back: = UI.button("BACK", 22, 56.0)
	contact_back.pressed.connect(_show_contact.bind(false))
	_contact_col.add_child(contact_back)


func _show_contact(open_contact: bool) -> void :
	_info_col.visible = not open_contact
	_contact_col.visible = open_contact


func _control_row(icon: Texture2D, text: String) -> HBoxContainer:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var rect: = TextureRect.new()
	rect.texture = icon
	rect.custom_minimum_size = Vector2(72, 72)
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.add_child(rect)
	var label: = UI.label(text, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


func _go_back() -> void :
	if _contact_col != null and _contact_col.visible:
		_show_contact(false)
		return
	get_tree().change_scene_to_file("res://sence/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void :
	if event.is_action_pressed("ui_cancel"):
		_go_back()


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()
