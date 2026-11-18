extends Control

const UI: = preload("res://scripts/ui_kit.gd")
const SAFE_AREA: = preload("res://scripts/safe_area.gd")

var _content: VBoxContainer
var _status: Label
var _tabs: Dictionary = {}
var _tab: String = "all"
var _search_input: LineEdit
var _search_kind: OptionButton
var _search_results: Array = []
var _search_list: VBoxContainer
var _busy: = false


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
		safe.add_theme_constant_override("margin_" + side, 14)
	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	safe.add_child(scroll)
	var center: = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var root: = VBoxContainer.new()
	root.custom_minimum_size = Vector2(minf(get_viewport_rect().size.x - 36.0, 760.0), 0)
	root.add_theme_constant_override("separation", 10)
	center.add_child(root)
	root.add_child(UI.label(tr("FRIENDS"), 30))
	root.add_child(UI.label(tr("Your ID: %s") % FriendsSystem.player_id, 14, Color("#ffd666")))
	var tab_row: = GridContainer.new()
	tab_row.columns = 3
	tab_row.add_theme_constant_override("h_separation", 6)
	tab_row.add_theme_constant_override("v_separation", 6)
	root.add_child(tab_row)
	for item in [["all", "ALL"], ["online", "ONLINE"], ["offline", "OFFLINE"], ["requests", "REQUESTS"], ["add", "ADD"]]:
		var key: String = item[0]
		var button: Button = UI.button(tr(item[1]), 13, 42.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_tab.bind(key))
		tab_row.add_child(button)
		_tabs[key] = button
	_status = UI.label("", 13, Color("#ffd666"))
	root.add_child(_status)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	root.add_child(_content)
	root.add_child(UI.button(tr("REFRESH"), 14, 42.0))
	var refresh_button: Button = root.get_child(root.get_child_count() - 1)
	refresh_button.pressed.connect(_refresh)
	var back: Button = UI.button(tr("BACK"), 16, 46.0)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://sence/account_hub.tscn"))
	root.add_child(back)
	FriendsSystem.friends_updated.connect(_redraw)
	FriendsSystem.requests_updated.connect(_redraw)
	FriendsSystem.profile_updated.connect(_redraw)
	_select_tab("all")
	_refresh()


func _exit_tree() -> void:
	if FriendsSystem.friends_updated.is_connected(_redraw):
		FriendsSystem.friends_updated.disconnect(_redraw)
	if FriendsSystem.requests_updated.is_connected(_redraw):
		FriendsSystem.requests_updated.disconnect(_redraw)
	if FriendsSystem.profile_updated.is_connected(_redraw):
		FriendsSystem.profile_updated.disconnect(_redraw)


func _select_tab(key: String) -> void:
	_tab = key
	for tab_key in _tabs:
		var button: Button = _tabs[tab_key]
		button.modulate = Color("#ffd666") if tab_key == key else Color.WHITE
	_draw_tab()


func _draw_tab() -> void:
	for child in _content.get_children():
		child.queue_free()
	if _tab == "add":
		_draw_add_tab()
	elif _tab == "requests":
		_draw_requests_tab()
	else:
		_draw_friends_tab()


func _draw_friends_tab() -> void:
	var ids: Array = FriendsSystem.friends.keys()
	ids.sort_custom(func(a, b): return str(FriendsSystem.friends[a].get("name", "")).to_lower() < str(FriendsSystem.friends[b].get("name", "")).to_lower())
	var shown: int = 0
	for fid in ids:
		var person: Dictionary = FriendsSystem.friends[fid]
		var online: bool = bool(person.get("online", false))
		if _tab == "online" and not online:
			continue
		if _tab == "offline" and online:
			continue
		_content.add_child(_player_row(person, str(fid), true))
		shown += 1
	if shown == 0:
		_content.add_child(UI.label(tr("No players in this list yet."), 15, Color("#c3c5d4")))


func _draw_add_tab() -> void:
	_content.add_child(UI.label(tr("Find players by display name or player ID"), 15, Color("#d6d9ec")))
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_content.add_child(row)
	_search_kind = OptionButton.new()
	_search_kind.add_item(tr("NAME"))
	_search_kind.add_item(tr("ID"))
	row.add_child(_search_kind)
	_search_input = LineEdit.new()
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_input.placeholder_text = tr("Type a name or ID")
	_search_input.custom_minimum_size.y = 42
	_search_input.text_submitted.connect(func(_text): _search())
	row.add_child(_search_input)
	var search_button: Button = UI.button(tr("SEARCH"), 12, 42.0)
	search_button.pressed.connect(_search)
	row.add_child(search_button)
	_search_list = VBoxContainer.new()
	_search_list.add_theme_constant_override("separation", 8)
	_content.add_child(_search_list)
	_render_search_results()


func _draw_requests_tab() -> void:
	_content.add_child(UI.label(tr("INBOX"), 20, Color("#ffd666")))
	for event in FriendsSystem.inbox_events:
		_content.add_child(UI.label("• " + str(event.get("text", "")), 14, Color("#e3e5f1")))
	if FriendsSystem.inbox_events.is_empty():
		_content.add_child(UI.label(tr("No new messages."), 13, Color("#a7a9b8")))
	else:
			var clear_inbox: Button = UI.button(tr("CLEAR INBOX"), 11, 36.0)
		clear_inbox.pressed.connect(_clear_inbox)
		_content.add_child(clear_inbox)
	_content.add_child(HSeparator.new())
	_content.add_child(UI.label(tr("REQUESTS SENT TO YOU"), 17, Color("#ffd666")))
	var incoming_count: int = 0
	for request in FriendsSystem.incoming_requests:
		if str(request.get("status", "")) != "pending":
			continue
		incoming_count += 1
		var row: = HBoxContainer.new()
		_content.add_child(row)
		var profile: Button = UI.button("%s  #%s" % [request.get("name", "Player"), request.get("player_id", "")], 13, 42.0)
		profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		profile.pressed.connect(_open_profile.bind(str(request.get("uid", "")), false))
		row.add_child(profile)
		var accept: Button = UI.button("✓", 16, 42.0)
		accept.pressed.connect(_respond.bind(str(request.get("id", "")), true))
		row.add_child(accept)
		var reject: Button = UI.button("X", 14, 42.0)
		reject.pressed.connect(_respond.bind(str(request.get("id", "")), false))
		row.add_child(reject)
	if incoming_count == 0:
		_content.add_child(UI.label(tr("No pending requests."), 13, Color("#a7a9b8")))
	_content.add_child(HSeparator.new())
	_content.add_child(UI.label(tr("REQUESTS YOU SENT"), 17, Color("#ffd666")))
	for request in FriendsSystem.outgoing_requests:
		var state: String = str(request.get("status", "pending")).to_upper()
		_content.add_child(UI.label("%s  #%s  —  %s" % [request.get("name", "Player"), request.get("player_id", ""), state], 13, Color("#d6d9ec")))


func _player_row(person: Dictionary, fid: String, existing_friend: bool) -> Control:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var online: bool = bool(person.get("online", false))
	var title: String = ("● " if online else "○ ") + str(person.get("name", "Player"))
	var badge: String = str(person.get("badge", ""))
	if badge != "":
		title += "  " + badge
	var info: Button = UI.button(title + "  #%s" % str(person.get("player_id", fid)), 12, 44.0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.pressed.connect(_open_profile.bind(str(person.get("uid", "")), false))
	row.add_child(info)
	if existing_friend:
		var remove: Button = UI.button("X", 13, 42.0)
		remove.pressed.connect(func(): FriendsSystem.remove_friend(fid))
		row.add_child(remove)
	return row


func _render_search_results() -> void:
	if _search_list == null:
		return
	for child in _search_list.get_children():
		child.queue_free()
	for person in _search_results:
		var row: = HBoxContainer.new()
		_search_list.add_child(row)
		var view: Button = UI.button("%s  #%s  %s" % [person.get("name", "Player"), person.get("player_id", ""), person.get("badge", "")], 12, 42.0)
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.pressed.connect(_open_profile.bind(str(person.get("uid", "")), true))
		row.add_child(view)
			var add: Button = UI.button(tr("ADD"), 12, 42.0)
		add.pressed.connect(_send_request.bind(person))
		row.add_child(add)
	if _search_results.is_empty():
		_search_list.add_child(UI.label(tr("Search for a player to see matches."), 13, Color("#a7a9b8")))


func _search() -> void:
	if _busy or _search_input == null:
		return
	var text: String = _search_input.text.strip_edges()
	if text.length() < 2:
		_status.text = tr("Enter at least 2 characters.")
		return
	if Network.cloud == null or not Network.cloud.is_signed_in():
		_status.text = tr("Sign in to search for players.")
		return
	_busy = true
	_status.text = tr("Searching...")
	var by_id: bool = _search_kind.selected == 1
	_search_results = await FriendsSystem.search_players(text, by_id)
	_busy = false
		_status.text = "%d %s" % [_search_results.size(), tr("result(s)")]
	_render_search_results()


func _send_request(person: Dictionary) -> void:
	_status.text = tr("Sending request...")
	var result: Dictionary = await FriendsSystem.send_friend_request(person)
	_status.text = tr(str(result.get("message", "")))


func _respond(request_id: String, accept: bool) -> void:
	_status.text = tr("Updating request...")
	var result: Dictionary = await FriendsSystem.respond_to_request(request_id, accept)
	_status.text = tr(str(result.get("message", "")))


func _clear_inbox() -> void:
	FriendsSystem.inbox_events.clear()
	FriendsSystem._save()
	_draw_tab()


func _open_profile(uid: String, allow_add: bool) -> void:
	if uid == "":
		return
	Network.set_meta("profile_target_uid", uid)
	Network.set_meta("profile_can_add", allow_add)
	get_tree().change_scene_to_file("res://sence/profile_menu.tscn")


func _refresh() -> void:
	if _busy:
		return
	_busy = true
	_status.text = tr("Refreshing...")
	await FriendsSystem.refresh_all()
	_busy = false
	_status.text = ""
	_redraw()


func _redraw() -> void:
	if is_inside_tree():
		_draw_tab()
