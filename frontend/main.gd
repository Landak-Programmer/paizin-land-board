extends Control

const Art = preload("res://heroine_art.gd")
const Campus = preload("res://campus.gd")
const CREAM := Color("#fff7df")
const GOLD := Color("#ffcb70")
const DARK := Color("#103932")
const MINT := Color("#a1dfc3")

const ABILITY_DESCRIPTIONS := {
	"the-scholar": "Start with 5 Strength and 15 Intelligence.",
	"the-athlete": "Start with 15 Strength and 5 Intelligence.",
	"high-roller": "Roll twice on your first movement throw and keep the higher total.",
	"one-and-only": "Choose one heroine. Triple her encounter weight. Heart 2 needs 12 stat, date needs 2 items, Heart 5 needs 17 stat and awards 900. Others may date her first.",
	"social-butterfly": "First Meet reaches Heart 2. Relationships stop at Heart 3.",
	"rich-kid": "Start with 350 usable reputation.",
	"king-of-the-hill": "+8 defending power in property fights.",
	"school-bully": "+8 attacking power in property fights.",
	"comeback-kid": "Gain 1 Strength and Intelligence after an attacking property loss, up to five times.",
	"teachers-pet": "+50% usable reputation from positive Global rewards."
}

var origin := ""
var account_id := 0
const AI_NOTICE_VERSION := "1"
var ai_assets_accepted := false
var menu_page := ""
var after_name := ""
var invitation := ""
var recovery_code := ""
var saved_games: Array = []
var continue_button: Button
var account_name := ""
var finished := false
var room := ""
var request := HTTPRequest.new()
var socket := WebSocketPeer.new()
var authorized := false
var roll_button: Button
var spinner: TextureRect
var field: Control
var notebook: Control
var tray: Control
var notice: Label
var menu: Button
var categories: GridContainer
var pages: Dictionary = {}
var busy := false:
	set(value):
		busy = value
		if is_instance_valid(roll_button):
			roll_button.disabled = value
			spinner.visible = value
var pending_path := ""
var pending_card_discard := false
var games_list: VBoxContainer
var confirmation: ConfirmationDialog
var room_details := ""
var scroll := ScrollContainer.new()
var outage: Control
var rejoin: Button
var version := -1
var input_serial := 0
var column := VBoxContainer.new()
var masthead := VBoxContainer.new()
var status := Label.new()
var screen := VBoxContainer.new()
var login_surface: Control
var setup_room := ""
var credential: LineEdit
var invite: LineEdit
var card_frame := false
var card_category := ""
var card_inspecting := false
var card_inspect_button: Button
var heroine_selected := 0
var heroine_selector: HBoxContainer
var heroine_entries: VBoxContainer
var prompt_heroine := ""
var game_heroines: Array = []
var card_glint_version := -1
var last_active_seat := -1
var last_roll_signature := ""
var last_roll_room := ""
var last_roll_seat := -1
var last_roll_phase := ""
var last_roll_position := -1
var last_roll_reputation := -1
var last_roll_strength := -1
var last_roll_intelligent := -1
var last_roll_inventory: Dictionary = {}
var last_inventory_modes: Dictionary = {}
var last_inventory_names: Dictionary = {}
var last_positions: Array = []
var last_owners: Array = []
var last_protection: Array = []
var last_status: Dictionary = {}
var last_reputations: Array = []
var last_roll_jailed := false
var last_action_card_used := false
var show_calendar := false
var show_global_history := false
var last_global_announcement := 0
var previous_rules: Array = []
var expired_rules: Array = []
var pending_global_announcements: Array[Dictionary] = []
var result_heading: Label
var global_dialog: AcceptDialog
var global_blocker: Control
var global_wait_cancel_release := false


func _ready() -> void:
	get_viewport().size_changed.connect(_center_global_dialog)
	get_viewport().size_changed.connect(_center_confirmation)
	if OS.has_feature("web"):
		origin = JavaScriptBridge.get_interface("location").origin
	add_child(request)
	request.request_completed.connect(_response)
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	center.add_child(column)
	column.custom_minimum_size.x = 496
	column.add_theme_constant_override("separation", 10)
	column.add_child(masthead)
	_label(masthead, "PAIZIN  LAND", 34, GOLD)
	_label(masthead, "B O A R D    E D I T I O N", 14, MINT)
	column.add_child(status)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", GOLD)
	column.add_child(screen)
	screen.add_theme_constant_override("separation", 9)
	_lobby()
	if OS.has_feature("web"):
		var fragment := str(JavaScriptBridge.get_interface("location").hash)
		if fragment.begins_with("#room="):
			invitation = fragment.trim_prefix("#room=")
		elif fragment.begins_with("#recover="):
			recovery_code = fragment.trim_prefix("#recover=")
		if not invitation.is_empty() or not recovery_code.is_empty():
			JavaScriptBridge.eval("history.replaceState(null, '', location.pathname + location.search)", true)
		_post("/session", {})


func _label(parent: Node, caption: String, size: int = 18, color: Color = CREAM) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(10)
	box.set_content_margin_all(6)
	return box


func _card_back(category: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var colors := {"action": Color("#00695f"), "heroine": Color("#874b68"), "global": Color("#683f52")}
	var box := _style(colors[category])
	box.set_border_width_all(4)
	box.border_color = MINT
	box.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", box)
	_label(panel, "PAIZIN LAND\n" + category.to_upper() + "\n•     •     •", 20, CREAM)
	return panel


func _card_art(texture: Texture2D, border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := _style(Color("#e8d6c7"))
	box.set_border_width_all(2)
	box.border_color = border
	panel.add_theme_stylebox_override("panel", box)
	var scene := TextureRect.new()
	scene.texture = texture
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	scene.custom_minimum_size.y = 80
	panel.add_child(scene)
	return panel


func _button(caption: String, callback: Callable, parent: Node = screen) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 66
	button.add_theme_font_size_override("font_size", 20)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_stylebox_override("normal", _style(GOLD))
	button.add_theme_stylebox_override("hover", _style(CREAM))
	button.add_theme_color_override("font_color", DARK)
	button.add_theme_color_override("font_hover_color", DARK)
	if field:
		var focus := _style(Color.TRANSPARENT)
		focus.set_border_width_all(3)
		focus.border_color = Color("#56cbb7")
		focus.set_corner_radius_all(30 if parent == tray else 10)
		button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _toggle_calendar(game: Dictionary) -> void:
	show_calendar = not show_calendar
	if game.Phase == "finished":
		show_global_history = false
	version = -1
	_render(game)


func _toggle_global_history(game: Dictionary) -> void:
	show_global_history = not show_global_history
	if game.Phase == "finished":
		show_calendar = false
	version = -1
	_render(game)


func _school_bell(art: Control) -> void:
	var bell := Control.new()
	bell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(bell)
	bell.draw.connect(func():
		var center := bell.size / 2
		var ink := Color("#874b68")
		bell.draw_circle(center, 28, CREAM)
		bell.draw_circle(center + Vector2(0, -5), 11, ink)
		bell.draw_colored_polygon([center + Vector2(-11, -5), center + Vector2(11, -5), center + Vector2(15, 10), center + Vector2(-15, 10)], ink)
		bell.draw_circle(center + Vector2(0, 14), 3, ink)
		for side in [0.0, PI]:
			for radius in [18, 24]:
				bell.draw_arc(center, radius, side - 0.5, side + 0.5, 12, DARK, 2.5, true))
	var ring := bell.create_tween()
	ring.tween_interval(0.55)
	ring.tween_property(bell, "modulate:a", 0.0, 0.35)
	ring.tween_callback(bell.queue_free)


func _calendar_rule(parent: Control, effect: Dictionary, expired := false) -> void:
	var effect_label := str(effect.Type).replace("-", " ").capitalize()
	if effect.Type == "visit-payment-multiplier":
		effect_label = "Visit payments ×%d" % int(effect.Amount)
	elif effect.Type == "conquest-discount":
		effect_label = "Conquest discount %d%%" % int(effect.Amount)
	elif effect.Type == "payment-suspension":
		effect_label = "No visit payments at %s" % str(effect.Item).replace("-", " ").capitalize()
	elif effect.Type == "attack-power":
		effect_label = "+%d attacking power" % int(effect.Amount)
	elif effect.Type == "romance-location-exemption":
		effect_label = "Romance anywhere"
	var caption := "Expired · " + effect_label if expired else "%s · until %d" % [effect_label, effect.ExpiresAtGlobal]
	var ribbon := _label(parent, caption, 19, DARK)
	var face := _style(CREAM if expired else MINT)
	face.content_margin_left = 40
	ribbon.draw.connect(func():
		var down: bool = expired or effect.Type in ["reverse-movement", "payment-suspension"]
		var height := -7 if down else 7
		var ink := Color("#923b32") if down else Color("#00695f")
		for offset in [-5, 5]:
			var tip := Vector2(22, ribbon.size.y / 2 + offset - height / 2.0)
			ribbon.draw_polyline([tip + Vector2(-9, height), tip, tip + Vector2(9, height)], ink, 4, true))
	ribbon.add_theme_stylebox_override("normal", face)


# Use public snapshots from the event, never today's relationship or private rewards.
func _global_reactions(parent: Control, event: Dictionary, players: Array, heroines: Array) -> void:
	var rows := {}
	for result in event.get("Reactions", []):
		var seat := int(result.Player)
		if not rows.has(seat):
			var group := VBoxContainer.new()
			parent.add_child(group)
			var title := _label(group, players[seat].Name, 17, DARK)
			title.add_theme_stylebox_override("normal", _style(MINT))
			var strip := HBoxContainer.new()
			strip.alignment = BoxContainer.ALIGNMENT_CENTER
			group.add_child(strip)
			rows[seat] = strip
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows[seat].add_child(cell)
		var count := int(result.Hearts)
		var pose := "friendship"
		if result.Kind == "farewell":
			pose = ["portrait", "friendship", "friendship", "friendship", "date", "received"][count]
		var art: Texture2D = INVENTORY_ICONS.get(result.Item) if result.Kind == "item" else Art.texture(result.Heroine, pose)
		Art.picture(cell, art, Vector2(48, 84))
		var caption := str(result.Heroine).capitalize()
		for heroine in heroines:
			if heroine.ID == result.Heroine:
				caption = heroine.Config.Name
				break
		caption += "\nHeart %d" % count
		if result.Kind == "farewell":
			caption += "\n+%d rep" % result.get("Amount", 0)
		var tag := _label(cell, caption, 15, DARK)
		tag.add_theme_stylebox_override("normal", _style(CREAM))


func _show_next_global_announcement() -> void:
	if global_wait_cancel_release or is_instance_valid(global_dialog) or pending_global_announcements.is_empty():
		return
	var event: Dictionary = pending_global_announcements.pop_front()
	global_dialog = AcceptDialog.new()
	global_dialog.borderless = true
	global_dialog.get_label().hide()
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size = Vector2(400, 190)
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	global_dialog.add_child(scroller)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(content)
	var front := VBoxContainer.new()
	front.add_theme_constant_override("separation", 16)
	content.add_child(front)
	var heading := HBoxContainer.new()
	front.add_child(heading)
	var art := _card_art(preload("res://calendar.svg"), Color("#874b68"))
	art.custom_minimum_size.x = 70
	art.get_child(0).custom_minimum_size.y = 56
	heading.add_child(art)
	_school_bell(art)
	var title := VBoxContainer.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_label(title, "Global %d / %d" % [event.Number, event.Total], 21, Color("#00695f"))
	_label(title, event.Title, 25, Campus.NAVY)
	for detail in event.get("Details", []):
		if str(detail).begins_with("Winning "):
			var winner := _label(front, detail, 21, Color.WHITE)
			winner.add_theme_stylebox_override("normal", _style(Color("#00695f")))
			winner.draw.connect(func():
				for side in [-1, 1]:
					var start := winner.size / 2 + Vector2(side * (winner.size.x / 2 - 24), 0)
					for angle in [-0.65, 0.0, 0.65]:
						var ray := Vector2(side, 0).rotated(angle)
						winner.draw_line(start + ray * 4, start + ray * 15, MINT, 3, true))
	_label(front, event.get("Description", ""), 21, Campus.NAVY)
	_global_reactions(front, event, event.Players, event.Heroines)
	if event.get("PrivateDetail", "") != "":
		var receipt := PanelContainer.new()
		var strip := _style(Color("#dceee8"))
		strip.set_content_margin_all(12)
		receipt.add_theme_stylebox_override("panel", strip)
		front.add_child(receipt)
		var award := VBoxContainer.new()
		receipt.add_child(award)
		_label(award, "Private · " + account_name, 20, Color("#00695f"))
		_label(award, event.PrivateDetail.strip_edges(), 22, Campus.NAVY)
	for route in event.get("Transfers", []):
		_transfer_stream(front, int(route.From), int(route.To))
	for detail in event.get("Details", []):
		# The common opening award is already described above. History keeps each receipt.
		if detail != event.Title and not str(detail).begins_with("Winning ") and not (int(event.Number) == 1 and str(detail).ends_with(" received an Action card")):
			_label(front, detail, 19, DARK)
	var reverse := _card_back("global")
	content.add_child(reverse)
	reverse.hide()
	var flip := global_dialog.add_button("Card back", false, "flip")
	var dismiss := global_dialog.get_ok_button()
	dismiss.text = "Dismiss"
	var frame := _style(CREAM)
	frame.set_border_width_all(3)
	frame.border_color = DARK
	frame.set_corner_radius_all(16)
	frame.set_content_margin_all(20)
	global_dialog.add_theme_stylebox_override("panel", frame)
	for control in [flip, dismiss]:
		control.custom_minimum_size = Vector2(196, 72)
		control.add_theme_font_size_override("font_size", 20)
		var face := _style(Color("#00695f") if control == dismiss else Color("#e8d6c7"))
		face.set_corner_radius_all(18)
		face.set_content_margin_all(22)
		face.content_margin_left = 44 if control == flip else 53
		face.content_margin_right = face.content_margin_left
		face.border_width_bottom = 5
		face.border_color = DARK if control == dismiss else Color("#bb9c83")
		control.add_theme_stylebox_override("normal", face)
		var hover := face.duplicate() as StyleBoxFlat
		hover.bg_color = Color("#087e70")
		control.add_theme_stylebox_override("hover", hover)
		var down := face.duplicate() as StyleBoxFlat
		down.bg_color = DARK
		down.border_width_bottom = 1
		control.add_theme_stylebox_override("pressed", down)
		control.add_theme_color_override("font_color", Color.WHITE if control == dismiss else Campus.NAVY)
		control.add_theme_color_override("font_hover_color", Color.WHITE)
		control.add_theme_color_override("font_pressed_color", Color.WHITE)
	global_dialog.custom_action.connect(func(action: String):
		if action == "flip":
			var showing_back := front.visible
			front.visible = not showing_back
			reverse.visible = showing_back
			scroller.scroll_vertical = 0
			flip.text = "Card front" if showing_back else "Card back")
	global_blocker = Control.new()
	global_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	global_blocker.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and is_instance_valid(global_dialog):
			global_dialog.grab_focus())
	add_child(global_blocker)
	global_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(global_dialog)
	global_dialog.confirmed.connect(_finish_global_announcement)
	global_dialog.canceled.connect(_finish_global_announcement)
	global_dialog.popup_centered(Vector2i(460, 550 if event.has("Reactions") else 412))


func _center_global_dialog() -> void:
	if is_instance_valid(global_dialog) and global_dialog.visible:
		global_dialog.popup_centered(global_dialog.size)


func _finish_global_announcement() -> void:
	if Input.is_action_pressed("ui_cancel") or Input.is_action_just_pressed("ui_cancel"):
		global_wait_cancel_release = true
	if is_instance_valid(global_dialog):
		global_dialog.hide()
		global_dialog.queue_free()
		global_dialog = null
	if is_instance_valid(global_blocker):
		global_blocker.queue_free()
		global_blocker = null
	if pending_global_announcements.is_empty() and is_instance_valid(result_heading):
		_reveal_result(result_heading)
	if pending_global_announcements.is_empty() and is_instance_valid(roll_button):
		roll_button.call_deferred("grab_focus")
	call_deferred("_show_next_global_announcement")


func _clear() -> void:
	result_heading = null
	if is_instance_valid(login_surface):
		if screen.get_parent() != column:
			screen.reparent(column)
		status.reparent(column)
		column.move_child(status, 1)
		login_surface.queue_free()
		login_surface = null
		scroll.show()
		status.add_theme_color_override("font_color", GOLD)
	if field != null:
		field.queue_free()
		roll_button = null
		spinner = null
		pages.clear()
		card_inspecting = false
		column.custom_minimum_size.x = 496
		scroll.follow_focus = false
		scroll.scale = Vector2.ONE
		status.show()
		field = null
		scroll.show()
		scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		scroll.remove_theme_stylebox_override("panel")
	masthead.show()
	RenderingServer.set_default_clear_color(Color("#0c302e"))
	screen.add_theme_constant_override("separation", 9)
	if is_instance_valid(confirmation):
		confirmation.queue_free()
		confirmation = null
	for child in screen.get_children():
		screen.remove_child(child)
		child.queue_free()


func _logout() -> void:
	account_id = 0
	saved_games.clear()
	account_name = ""
	_lobby()


func _lobby() -> void:
	_clear_outage()
	status.text = ""
	if busy:
		request.cancel_request()
		busy = false
	_clear()
	room = ""
	card_inspecting = false
	card_glint_version = -1
	last_active_seat = -1
	room_details = ""
	scroll.scroll_vertical = 0
	finished = false
	show_calendar = false
	show_global_history = false
	version = -1
	last_global_announcement = 0
	previous_rules = []
	expired_rules = []
	pending_global_announcements.clear()
	if is_instance_valid(global_dialog):
		global_dialog.queue_free()
		global_dialog = null
	if is_instance_valid(global_blocker):
		global_blocker.queue_free()
		global_blocker = null
	socket.close()
	socket = WebSocketPeer.new()
	authorized = false
	invitation = ""
	recovery_code = ""
	after_name = ""
	_main_menu()
	_refresh_games()


# The login and entry screens share the campus, paper and raised controls.
func _entry_paper(with_scroll: bool, setup: bool = false) -> VBoxContainer:
	scroll.hide()
	login_surface = Control.new()
	add_child(login_surface)
	login_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := TextureRect.new()
	background.texture = preload("res://field.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	login_surface.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.18, 0.16, 0.25)
	login_surface.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	if with_scroll:
		var scroller := ScrollContainer.new()
		scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroller.follow_focus = true
		login_surface.add_child(scroller)
		scroller.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if setup:
			scroller.offset_left = 22
			scroller.offset_right = -22
			scroller.offset_top = 45
			scroller.offset_bottom = -12
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		center.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroller.add_child(center)
	else:
		login_surface.add_child(center)
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := PanelContainer.new()
	paper.custom_minimum_size = Vector2(490, 0 if with_scroll else 600)
	if setup:
		paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var paper_style := _entry_paper_style()
	paper.add_theme_stylebox_override("panel", paper_style)
	center.add_child(paper)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	paper.add_child(body)
	var header := PanelContainer.new()
	var header_style := _style(Color("#174d43"))
	header_style.content_margin_top = 12
	header_style.content_margin_bottom = 12
	header.add_theme_stylebox_override("panel", header_style)
	body.add_child(header)
	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	header.add_child(brand)
	_label(brand, "PAIZIN LAND", 27 if setup else 33, Color("#fff4d6"))
	_label(brand, "SETUP" if setup else "B O A R D   E D I T I O N", 13, Color("#b7d8c6"))
	body.set_meta("brand", brand)
	return body


func _entry_surface() -> VBoxContainer:
	masthead.hide()
	var body := _entry_paper(true)
	var inset := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 24)
	body.add_child(inset)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	inset.add_child(content)
	status.reparent(content)
	status.add_theme_color_override("font_color", Color("#a33b2e"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.reparent(content)
	screen.add_theme_constant_override("separation", 8)
	return body.get_meta("brand")



# Before confirmation the choices belong to this browser, account and room.
func _setup_path() -> String:
	return "user://setup-%s-%s.cfg" % [account_id, room.validate_filename()]


func _setup_steps(draft: Dictionary) -> Array:
	var steps := ["ability", "house", "class", "confirm"]
	if draft.get("ability") == "one-and-only":
		steps.insert(1, "heroine")
	return steps


func _setup_navigate(game: Dictionary, draft: Dictionary, step: String) -> void:
	if busy:
		return
	draft.step = step
	var config := ConfigFile.new()
	config.set_value("student", "draft", draft)
	var saved := config.save(_setup_path())
	_clear()
	_setup_screen(game, draft)
	if saved != OK:
		status.text = "Keep this page open. Your choices couldn’t be saved on this device."


func _setup_pick(game: Dictionary, draft: Dictionary, category: String, id: String) -> void:
	draft[category] = id
	if category == "ability" and id != "one-and-only":
		draft.erase("heroine")
	var steps := _setup_steps(draft)
	_setup_navigate(game, draft, steps[steps.find(category) + 1])


func _setup_screen(game: Dictionary, draft: Dictionary = {}) -> void:
	var actor := int(game.Actor)
	var player: Dictionary = game.Players[actor]
	var actions: Array = game.Actions if game.Actions else []
	var category := "ready"
	if not actions.is_empty():
		category = str(actions[0].ID).get_slice(":", 1)
	if player.get("Ability", "") == "" and game.has("SetupStats"):
		if draft.is_empty():
			var config := ConfigFile.new()
			if config.load(_setup_path()) == OK:
				draft = config.get_value("student", "draft", {})
		category = draft.get("step", "ability")
		if category not in _setup_steps(draft):
			category = "ability"
		draft.step = category
		actions = []
		if category == "heroine":
			for heroine in (game.Heroines if game.Heroines else []):
				actions.append({"ID": "select:heroine:" + heroine.ID, "Label": heroine.Config.Name})
		else:
			for choice in game.PlayerChoices:
				if choice.Category == category:
					actions.append({"ID": "select:" + category + ":" + choice.ID, "Label": "Choose " + category + ": " + choice.Name})
		for action in actions:
			action.callback = _setup_pick.bind(game, draft, category, str(action.ID).get_slice(":", 2))
	else:
		# Existing partially selected seats finish their original server steps.
		actions = actions.duplicate(true)
		for action in actions:
			action.callback = _command.bind(action.ID, version)
	_setup_choice_surface(game, actions, category, draft)
	_button("Return to menu", _lobby)
	_vote_controls(game)


func _setup_review(content: VBoxContainer, game: Dictionary, draft: Dictionary) -> void:
	_entry_label("Review your student profile", 25, content)
	var piece := TextureRect.new()
	piece.texture = Campus.PIECES[int(game.Actor)]
	piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	piece.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	piece.custom_minimum_size.y = 96
	content.add_child(piece)
	var stats: Dictionary = game.SetupStats[draft.ability]
	_entry_label("%d reputation  ·  %d Strength  ·  %d Intelligence" % [stats.Reputation, stats.Strength, stats.Intelligent], 18, content)
	_entry_label(ABILITY_DESCRIPTIONS.get(draft.ability, ""), 17, content)
	for step in _setup_steps(draft):
		if step == "confirm":
			continue
		var selected := str(draft[step])
		if step == "heroine":
			selected = _buff_name(game, selected)
		else:
			for choice in game.PlayerChoices:
				if choice.Category == step and choice.ID == selected:
					selected = choice.Name
					break
		_entry_button("Edit %s  ·  %s" % [step, selected], _setup_navigate.bind(game, draft, step), content, true)
	_entry_label("Your ability and focus are locked once you confirm." if draft.has("heroine") else "Your ability is locked once you confirm.", 17, content)
	var choices := [draft.ability, draft.get("heroine", ""), draft.house, draft["class"]]
	_entry_button("Confirm & Ready", _command.bind("setup:" + JSON.stringify(choices), version), content)


func _setup_choice_surface(game: Dictionary, actions: Array, category: String, draft: Dictionary) -> void:
	masthead.hide()
	var body := _entry_paper(true, true)
	var brand: VBoxContainer = body.get_meta("brand")
	var identity := HBoxContainer.new()
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_child(identity)
	var actor := int(game.Actor)
	var mark := _seat_mark(actor)
	mark.custom_minimum_size = Vector2(30, 30)
	identity.add_child(mark)
	var seat_name := _label(identity, "%s · You" % game.Players[actor].Name, 17, CREAM)
	seat_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	var inset := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 18)
	body.add_child(inset)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	inset.add_child(content)
	if not draft.is_empty():
		var step := "ability" if category == "heroine" else category
		var progress: Array[String] = []
		for item in ["ability", "house", "class", "confirm"]:
			progress.append(item.to_upper() if item == step else item.capitalize())
		_entry_label("   ›   ".join(progress), 17, content)
		if category != "ability" and category != "confirm":
			var steps := _setup_steps(draft)
			_entry_button("Back", _setup_navigate.bind(game, draft, steps[steps.find(category) - 1]), content, true)
	if category == "confirm":
		_setup_review(content, game, draft)
	elif category == "ready":
		_entry_label("Setup complete", 27, content)
		_setup_selection_summary(content, game, actor, true)
		_entry_label("Waiting for the other seats", 19, content)
		for seat in game.Players.size():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			content.add_child(row)
			var seat_icon := _seat_mark(seat)
			seat_icon.custom_minimum_size = Vector2(30, 30)
			row.add_child(seat_icon)
			var waiting := false
			for decision_seat in game.get("DecisionMakers", []):
				if int(decision_seat) == seat:
					waiting = true
					break
			var label := _entry_label("%s%s  ·  %s" % [game.Players[seat].Name, " (You)" if seat == actor else "", "Choosing" if waiting else "Ready"], 17, row)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if not waiting:
				_setup_ready_check(row)
	elif category == "heroine":
		_entry_label("Choose your focus", 27, content)
		if draft.is_empty():
			_setup_selection_summary(content, game, actor)
		_entry_label("One and Only increases your chances of meeting her. Only she can become your partner.", 18, content)
		var cards := GridContainer.new()
		cards.columns = 2
		cards.add_theme_constant_override("h_separation", 10)
		cards.add_theme_constant_override("v_separation", 10)
		content.add_child(cards)
		for action in actions:
			if str(action.ID).begins_with("select:heroine:"):
				var id := str(action.ID).get_slice(":", 2)
				var pick := _entry_button(_buff_name(game, id), action.callback, cards)
				pick.accessibility_name = action.Label
				pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pick.custom_minimum_size.y = 158
				pick.icon = Art.texture(id, "portrait")
				pick.expand_icon = true
				pick.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				pick.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
				pick.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	elif category in ["house", "class"]:
		_entry_label("Choose your " + category, 27, content)
		var selected_names: Array[String] = []
		for previous in (["ability"] if category == "house" else ["ability", "house"]):
			var selected: String = draft.get(previous, game.Players[actor].get(previous.capitalize(), ""))
			for option in game.get("PlayerChoices", []):
				if option.Category == previous and option.ID == selected:
					selected_names.append(previous.capitalize() + ": " + str(option.Name))
					break
		_entry_label("  •  ".join(selected_names), 16, content)
		var contest := "Compete together at Sports Day." if category == "house" else "Compete together in the final exam."
		_entry_label(contest + " You can share a %s and change it before rolling." % category, 18, content)
		for action in actions:
			var prefix := "select:" + category + ":"
			if str(action.ID).begins_with(prefix):
				var choice_id := str(action.ID).trim_prefix(prefix)
				var choice_name := str(action.Label)
				for option in game.get("PlayerChoices", []):
					if option.Category == category and option.ID == choice_id:
						choice_name = str(option.Name)
						break
				var matches: Array[String] = []
				for heroine in (game.Heroines if game.Heroines else []):
					var modifiers = heroine.Config.get(category.capitalize() + "Modifiers")
					if modifiers and modifiers.get(choice_id, 0) > 0:
						matches.append(heroine.Config.Name)
				var hint := "Meet %s more often" % ", ".join(matches) if matches else ""
				_setup_school_tile(content, action, category, choice_id, choice_name, hint)
	else:
		_entry_label("Choose your ability", 27, content)
		_entry_label("New here? Try Rich Kid for extra reputation or High Roller for better rolls.", 18, content)
		for action in actions:
			_setup_ability_tile(content, str(action.ID).get_slice(":", 2), action)

	var backing := PanelContainer.new()
	var dark_face := _style(Color("#103932"))
	dark_face.set_content_margin_all(14)
	backing.add_theme_stylebox_override("panel", dark_face)
	content.add_child(backing)
	var existing := VBoxContainer.new()
	existing.add_theme_constant_override("separation", 9)
	backing.add_child(existing)
	status.reparent(existing)
	screen.reparent(existing)


func _setup_selection_summary(content: VBoxContainer, game: Dictionary, actor: int, complete: bool = false) -> void:
	var panel := PanelContainer.new()
	var face := _style(Color("#fffdf6"))
	face.set_border_width_all(1)
	face.border_color = Color("#93b4a4")
	face.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", face)
	content.add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	var ability_id := str(game.Players[actor].get("Ability", ""))
	var ability_name := ability_id
	for option in game.get("PlayerChoices", []):
		if option.Category == "ability" and option.ID == ability_id:
			ability_name = str(option.Name)
			break
	var selected := _entry_label("Ability: " + ability_name, 18, details)
	selected.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if complete:
		for category in ["house", "class"]:
			var choice_id := str(game.Players[actor].get(category.capitalize(), ""))
			var choice_name := choice_id
			for option in game.get("PlayerChoices", []):
				if option.Category == category and option.ID == choice_id:
					choice_name = str(option.Name)
					break
			var choice := _entry_label(category.capitalize() + ": " + choice_name, 16, details)
			choice.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var focus_id := str(game.Players[actor].get("PreferredHeroine", ""))
		if focus_id != "":
			var focus_name := focus_id.capitalize()
			for heroine in game.get("Heroines", []):
				if heroine.ID == focus_id:
					focus_name = str(heroine.Config.Name)
					break
			var focus := _entry_label("Focus: " + focus_name, 16, details)
			focus.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var ready_row := HBoxContainer.new()
		details.add_child(ready_row)
		_setup_ready_check(ready_row)
		var ready := _entry_label("Ready", 17, ready_row)
		ready.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ready.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		var next := _entry_label("Focus now  ·  House and class next", 15, details)
		next.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var lock := Control.new()
	lock.custom_minimum_size = Vector2(28, 32)
	lock.draw.connect(func():
		var ink := Color("#31574e")
		lock.draw_arc(Vector2(14, 12), 6, PI, TAU, 16, ink, 2, true)
		lock.draw_rect(Rect2(7, 12, 14, 12), ink, false, 2)
		lock.draw_circle(Vector2(14, 18), 1.5, ink))
	row.add_child(lock)


func _setup_ready_check(parent: Node) -> void:
	var check := Control.new()
	check.custom_minimum_size = Vector2(26, 26)
	check.draw.connect(func():
		check.draw_circle(Vector2(13, 13), 11, Color("#087566"))
		check.draw_polyline(PackedVector2Array([Vector2(7, 13), Vector2(11, 17), Vector2(19, 9)]), Color.WHITE, 2.5, true))
	parent.add_child(check)


func _setup_school_tile(content: VBoxContainer, action: Dictionary, category_id: String, choice_id: String, choice_name: String, effect: String) -> void:
	var tile := PanelContainer.new()
	var face := _style(Color("#fffdf6"))
	face.set_border_width_all(1)
	face.border_color = Color("#93b4a4")
	face.set_content_margin_all(16)
	tile.add_theme_stylebox_override("panel", face)
	content.add_child(tile)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	tile.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	body.add_child(row)
	var roof := Control.new()
	roof.custom_minimum_size = Vector2(78, 78)
	roof.draw.connect(func():
		roof.draw_rect(Rect2(0, 0, 78, 78), Color("#dcece2"))
		var ink := Color("#174d43")
		if category_id == "class":
			roof.draw_colored_polygon(PackedVector2Array([Vector2(10, 35), Vector2(63, 35), Vector2(70, 43), Vector2(16, 43)]), Color("#ba7957"))
			roof.draw_polyline(PackedVector2Array([Vector2(10, 35), Vector2(63, 35), Vector2(70, 43), Vector2(16, 43), Vector2(10, 35)]), ink, 2, true)
			roof.draw_line(Vector2(18, 43), Vector2(18, 66), ink, 2)
			roof.draw_line(Vector2(64, 43), Vector2(64, 66), ink, 2)
			roof.draw_colored_polygon(PackedVector2Array([Vector2(23, 25), Vector2(38, 22), Vector2(51, 27), Vector2(36, 30)]), Color("#fff7e5"))
			return
		roof.draw_colored_polygon(PackedVector2Array([Vector2(9, 32), Vector2(39, 10), Vector2(69, 32)]), Color("#ba6049"))
		roof.draw_polyline(PackedVector2Array([Vector2(9, 32), Vector2(39, 10), Vector2(69, 32)]), ink, 2, true)
		roof.draw_rect(Rect2(16, 32, 46, 32), Color("#fff7e5"))
		roof.draw_rect(Rect2(16, 32, 46, 32), ink, false, 2)
		roof.draw_line(Vector2(39, 35), Vector2(39, 64), ink, 2))
	row.add_child(roof)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	var category := _entry_label(category_id.to_upper(), 14, details)
	category.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var name_label := _entry_label(choice_name, 23, details)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var hint := _entry_label(effect, 15, details)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var shield := Control.new()
	shield.custom_minimum_size = Vector2(90, 78) if category_id == "class" else Vector2(55, 78)
	shield.draw.connect(func():
		var ink := Color("#174d43")
		if category_id == "class":
			var plaque_color := Color("#d2ac69")
			if choice_id == "usaha":
				plaque_color = Color("#a9bfa8")
			elif choice_id == "jaya":
				plaque_color = Color("#b7c8ca")
			elif choice_id == "maju":
				plaque_color = Color("#cba99d")
			shield.draw_rect(Rect2(0, 12, 90, 44), plaque_color)
			shield.draw_rect(Rect2(0, 12, 90, 44), ink, false, 2)
			shield.draw_rect(Rect2(5, 20, 80, 28), Color("#fff7e5"))
			if choice_id == "usaha":
				for x in [12, 24, 36, 48, 60, 72]:
					shield.draw_line(Vector2(x, 15), Vector2(x + 4, 19), ink, 1)
			elif choice_id == "jaya":
				for x in [14, 30, 46, 62, 78]:
					shield.draw_circle(Vector2(x, 17), 2, ink)
			elif choice_id == "maju":
				shield.draw_line(Vector2(8, 16), Vector2(82, 16), ink, 1)
				shield.draw_line(Vector2(8, 52), Vector2(82, 52), ink, 1)
			shield.draw_string(ThemeDB.fallback_font, Vector2(5, 40), choice_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 80, 18, ink)
			return
		var outer := PackedVector2Array([Vector2(5, 7), Vector2(50, 7), Vector2(50, 40), Vector2(45, 54), Vector2(27, 69), Vector2(10, 54), Vector2(5, 40)])
		var shield_color := Color("#d2ac69")
		if choice_id == "panglima":
			shield_color = Color("#9bbac4")
		elif choice_id == "pendekar":
			shield_color = Color("#b5c6a1")
		elif choice_id == "pewira":
			shield_color = Color("#d2b3a5")
		shield.draw_colored_polygon(outer, shield_color)
		shield.draw_polyline(outer + PackedVector2Array([outer[0]]), ink, 2, true)
		if choice_id == "panglima":
			for x in [18, 27, 36]:
				shield.draw_line(Vector2(x, 18), Vector2(x, 49), ink, 3)
		elif choice_id == "pendekar":
			shield.draw_circle(Vector2(27, 34), 13, Color("#5c8069"))
			shield.draw_circle(Vector2(27, 34), 6, Color("#e3ebd9"))
		elif choice_id == "pewira":
			shield.draw_colored_polygon(PackedVector2Array([Vector2(27, 18), Vector2(40, 34), Vector2(27, 50), Vector2(14, 34)]), Color("#946a68"))
			shield.draw_line(Vector2(20, 34), Vector2(34, 34), Color("#fff7e5"), 3)
		else:
			shield.draw_polyline(PackedVector2Array([Vector2(13, 25), Vector2(27, 36), Vector2(42, 25)]), Color("#ba6049"), 4, true)
			shield.draw_polyline(PackedVector2Array([Vector2(13, 37), Vector2(27, 48), Vector2(42, 37)]), Color("#ba6049"), 4, true))
	row.add_child(shield)
	_entry_button(action.Label, action.callback, body)


func _setup_ability_tile(content: VBoxContainer, ability_id: String, action: Dictionary) -> void:
	var tile := PanelContainer.new()
	var face := _style(Color("#fffdf6"))
	face.set_border_width_all(1)
	face.border_color = Color("#93b4a4")
	face.set_content_margin_all(16)
	tile.add_theme_stylebox_override("panel", face)
	content.add_child(tile)
	var tile_body := VBoxContainer.new()
	tile_body.add_theme_constant_override("separation", 12)
	tile.add_child(tile_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	tile_body.add_child(row)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(78, 78)
	mark.draw.connect(func():
		mark.draw_rect(Rect2(0, 0, 78, 78), Color("#dcece2"))
		var ink := Color("#174d43")
		if ability_id == "the-scholar":
			mark.draw_polyline(PackedVector2Array([Vector2(14, 55), Vector2(14, 22), Vector2(29, 18), Vector2(39, 23), Vector2(49, 18), Vector2(64, 22), Vector2(64, 55), Vector2(49, 51), Vector2(39, 56), Vector2(29, 51), Vector2(14, 55)]), ink, 2.5, true)
			mark.draw_line(Vector2(39, 23), Vector2(39, 56), ink, 2.5)
		elif ability_id == "the-athlete":
			mark.draw_texture_rect(preload("res://ball.svg"), Rect2(8, 8, 62, 62), false)
		elif ability_id == "high-roller":
			mark.draw_rect(Rect2(17, 17, 44, 44), ink, false, 3)
			for point in [Vector2(27, 27), Vector2(51, 27), Vector2(39, 39), Vector2(27, 51), Vector2(51, 51)]:
				mark.draw_circle(point, 3, ink)
		elif ability_id == "one-and-only":
			mark.draw_polyline(PackedVector2Array([Vector2(39, 58), Vector2(17, 38), Vector2(17, 28), Vector2(22, 22), Vector2(30, 22), Vector2(39, 30), Vector2(48, 22), Vector2(56, 22), Vector2(61, 28), Vector2(61, 38), Vector2(39, 58)]), ink, 3, true)
		elif ability_id == "rich-kid":
			mark.draw_polyline(PackedVector2Array([Vector2(19, 31), Vector2(31, 23), Vector2(51, 27)]), ink, 2, true)
			mark.draw_rect(Rect2(16, 30, 46, 30), Color("#d0a65a"))
			mark.draw_rect(Rect2(16, 30, 46, 30), ink, false, 2)
			mark.draw_rect(Rect2(46, 40, 19, 11), Color("#ebd49c"))
			mark.draw_rect(Rect2(46, 40, 19, 11), ink, false, 2)
			mark.draw_circle(Vector2(56, 45), 2, ink)
		elif ability_id == "king-of-the-hill":
			mark.draw_colored_polygon(PackedVector2Array([Vector2(16, 52), Vector2(39, 25), Vector2(62, 52)]), Color("#a8c6a8"))
			mark.draw_polyline(PackedVector2Array([Vector2(16, 52), Vector2(39, 25), Vector2(62, 52)]), ink, 3, true)
			mark.draw_line(Vector2(39, 25), Vector2(39, 13), ink, 3)
			mark.draw_colored_polygon(PackedVector2Array([Vector2(40, 13), Vector2(56, 17), Vector2(40, 22)]), Color("#d0a65a"))
		elif ability_id == "school-bully":
			mark.draw_line(Vector2(22, 57), Vector2(55, 24), ink, 5)
			mark.draw_colored_polygon(PackedVector2Array([Vector2(48, 20), Vector2(62, 16), Vector2(58, 30)]), Color("#d0a65a"))
			mark.draw_line(Vector2(25, 40), Vector2(38, 53), ink, 4)
		elif ability_id == "comeback-kid":
			mark.draw_arc(Vector2(39, 40), 21, PI * 0.15, PI * 1.75, 32, ink, 4, true)
			mark.draw_colored_polygon(PackedVector2Array([Vector2(45, 14), Vector2(59, 15), Vector2(55, 29)]), ink)
		elif ability_id == "teachers-pet":
			mark.draw_circle(Vector2(34, 43), 14, Color("#c77c5c"))
			mark.draw_circle(Vector2(45, 43), 14, Color("#c77c5c"))
			mark.draw_line(Vector2(39, 30), Vector2(42, 20), ink, 3)
			mark.draw_colored_polygon(PackedVector2Array([Vector2(42, 23), Vector2(54, 19), Vector2(50, 27)]), ink)
		else:
			mark.draw_circle(Vector2(29, 29), 8, ink, false, 3)
			mark.draw_circle(Vector2(50, 29), 8, ink, false, 3)
			mark.draw_arc(Vector2(29, 54), 14, PI, TAU, 20, ink, 3, true)
			mark.draw_arc(Vector2(50, 54), 14, PI, TAU, 20, ink, 3, true))
	row.add_child(mark)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	var name_label := _entry_label(str(action.Label).trim_prefix("Choose ability: "), 23, details)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var description := _entry_label(ABILITY_DESCRIPTIONS.get(ability_id, ""), 17, details)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_entry_button(action.Label, action.callback, tile_body)


func _entry_paper_style() -> StyleBoxFlat:
	var face := _style(Color("#f7efd9"))
	face.set_content_margin_all(0)
	face.shadow_color = Color(0.05, 0.16, 0.12, 0.3)
	face.shadow_size = 8
	face.shadow_offset = Vector2(5, 8)
	return face


func _entry_label(caption: String, font_size: int = 18, parent: Node = screen) -> Label:
	return _label(parent, caption, font_size, Color("#24493e"))


func _entry_input(input: LineEdit) -> void:
	input.custom_minimum_size.y = 58
	var face := _style(Color("#fffdf6"))
	face.set_border_width_all(1)
	face.border_color = Color("#759083")
	face.content_margin_left = 18
	input.add_theme_stylebox_override("normal", face)
	input.add_theme_stylebox_override("read_only", face)
	input.add_theme_color_override("font_color", DARK)
	input.add_theme_color_override("font_placeholder_color", Color("#687d73"))
	input.add_theme_color_override("font_uneditable_color", DARK)
	input.add_theme_font_size_override("font_size", 20)


func _entry_button(caption: String, callback: Callable, parent: Node = screen, quiet: bool = false) -> Button:
	var button := _button(caption, callback, parent)
	button.custom_minimum_size.y = 66
	var face := _style(Color("#4c7666") if quiet else Color("#00695f"))
	face.border_width_bottom = 6
	face.border_color = Color("#004b44")
	button.add_theme_stylebox_override("normal", face)
	button.add_theme_stylebox_override("hover", _style(Color("#087e70")))
	button.add_theme_stylebox_override("pressed", _style(Color("#004b44")))
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color.WHITE)
	return button


func _main_menu() -> void:
	_entry_surface()
	menu_page = "home"
	screen.add_theme_constant_override("separation", 15)
	if not account_name.is_empty():
		_entry_label("Welcome, " + account_name, 23)
	_entry_label("Earn the most reputation\nbefore the school year ends!", 22).custom_minimum_size.y = 78
	var solo := _entry_button("Play Solo", _menu_action.bind("solo"))
	var friends := _entry_button("Play with Friends", _menu_action.bind("friends"))
	for play in [solo, friends]:
		play.custom_minimum_size.y = 75
		play.add_theme_font_size_override("font_size", 22)
	_entry_label("Play solo against three bots.", 18).custom_minimum_size.y = 56
	continue_button = _entry_button("Continue Game", _menu_action.bind("games"))
	continue_button.visible = not saved_games.is_empty()
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", 18)
	screen.add_child(links)
	_entry_button("How to Play", _menu_action.bind("help"), links, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry_button("Settings", _menu_action.bind("settings"), links, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _accept_ai_assets(action: String) -> void:
	ai_assets_accepted = true
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.setItem('paizin.aiAssets', '%s') } catch (_) {}" % AI_NOTICE_VERSION, true)
	_menu_action(action)


func _menu_action(action: String) -> void:
	if busy:
		return
	if action in ["solo", "friends", "games"] and not ai_assets_accepted:
		var saved := ""
		if OS.has_feature("web"):
			saved = str(JavaScriptBridge.eval("(() => { try { return localStorage.getItem('paizin.aiAssets') || '' } catch (_) { return 'blocked' } })()", true))
		if saved != AI_NOTICE_VERSION:
			menu_page = "disclosure"
			status.text = ""
			_clear()
			_entry_surface()
			screen.add_theme_constant_override("separation", 18)
			_entry_label("AI-generated assets", 28).custom_minimum_size.y = 46
			_entry_label("All game assets in Paizin Land\nwere created using AI.", 22).custom_minimum_size.y = 76
			var hint := "This browser will remember your agreement." if saved != "blocked" else "Your agreement lasts until you close or reload this page."
			_entry_label(hint, 19).custom_minimum_size.y = 62
			_entry_button("I agree and continue", _accept_ai_assets.bind(action)).custom_minimum_size.y = 74
			_entry_button("Go Back", _lobby, screen, true).custom_minimum_size.y = 74
			return
		ai_assets_accepted = true
	if action in ["solo", "friends"] and account_name.is_empty():
		after_name = action
		action = "nickname"
	if action == "solo":
		_post("/rooms/solo", {})
		return
	status.text = ""
	menu_page = action
	_clear()
	_entry_surface()
	match action:
		"nickname", "rename":
			_entry_label("Choose a nickname", 26)
			_entry_label("Other players will see this name. You can change it later in Settings.")
			credential = LineEdit.new()
			_entry_input(credential)
			credential.text = account_name
			credential.max_length = 24
			credential.placeholder_text = "Nickname"
			screen.add_child(credential)
			credential.text_submitted.connect(func(_value): _save_name())
			if action == "nickname":
				_entry_label("This browser remembers your games. Clearing site data can remove access.", 17)
			else:
				_entry_label("Matches already in progress keep your previous name.", 17)
			_entry_button("Continue" if action == "nickname" else "Save nickname", _save_name)
		"friends":
			_entry_label("Play with Friends", 26)
			if invitation.is_empty():
				_entry_button("Create Room", _post.bind("/rooms", {}))
				_entry_label("Or enter a room code to join", 18)
			else:
				_entry_label("You’re invited to this room. Join when you’re ready.")
			invite = LineEdit.new()
			invite.placeholder_text = "Room code"
			invite.text = invitation
			_entry_input(invite)
			screen.add_child(invite)
			invite.text_submitted.connect(func(_value): _join_room())
			_entry_button("Join Room", _join_room)
		"games":
			_entry_label("Continue Game", 26)
			games_list = VBoxContainer.new()
			games_list.add_theme_constant_override("separation", 8)
			screen.add_child(games_list)
			_show_games(saved_games)
			_entry_button("Refresh games", _refresh_games, screen, true)
		"settings":
			_entry_label("Settings", 26)
			if account_name.is_empty():
				_entry_label("Choose a nickname when you start playing. This browser will remember your games.")
				_entry_button("Restore an existing account", _menu_action.bind("legacy"))
			else:
				_entry_label(account_name, 22)
				_entry_button("Change nickname", _menu_action.bind("rename"))
				var prefs := ConfigFile.new()
				prefs.load(_guide_path())
				var skip := bool(prefs.get_value("display", "skip_intro", false))
				_entry_button("Match introduction  ·  " + ("Off" if skip else "On"), func():
					prefs.set_value("display", "skip_intro", not skip)
					prefs.save(_guide_path())
					_menu_action("settings")
				, screen, true)
				_entry_label("Your games are saved automatically. To keep access on another device, create a private link before clearing site data.")
				_entry_button("Create recovery link", _post.bind("/recovery", {}))
			_entry_button("Replay tutorial", _replay_guide, screen, true)
		"legacy":
			_entry_label("Restore an existing account", 24)
			_entry_label("Only for returning players with a private Paizin Land account token. Never enter a room code here.")
			credential = LineEdit.new()
			credential.secret = true
			credential.placeholder_text = "Account token"
			_entry_input(credential)
			screen.add_child(credential)
			_entry_button("Restore account", _login)
		"recovery":
			_entry_label("Private recovery link", 26)
			_entry_label("Open this link on your other device within 15 minutes. It works once and gives access to all your games. Keep it private.")
			_entry_button("Copy private link", _copy.bind(origin + "/#recover=" + recovery_code))
		"claim":
			_entry_label("Restore saved games", 26)
			if account_name.is_empty():
				_entry_label("Only continue if you created this private link on your other device.")
				_entry_button("Restore my games", _post.bind("/recovery/claim", {"Code": recovery_code}))
			else:
				_entry_label("This browser already remembers " + account_name + ". Open the link in a different browser to keep your saved games here.")
		"help":
			_show_guide()
	_entry_button("Back to main menu", _lobby, screen, true)


func _show_guide() -> void:
	_entry_label("How to Play", 26)
	for lesson in [
		[preload("res://piece-p1.svg"), "Goal", "Finish the school year with the most reputation."],
		[preload("res://command.svg"), "Movement", "Roll two dice. Doubles add another throw. Pass Gate to gain 200 reputation."],
		[preload("res://canteen.svg"), "Locations", "Conquer open spaces. On a rival’s property, pay or fight if eligible."],
		[preload("res://bas-sekolah.svg"), "Actions", "Cards can take effect immediately, trigger later or stay in your hand for you to use."],
		[preload("res://flower.svg"), "Friendships", "Meet heroines to gain hearts, reputation and special abilities."],
		[preload("res://calendar.svg"), "School calendar", "Global events advance the school year. Event 25 ends the game."],
		[preload("res://history.svg"), "Final score", "Add usable, claimable and non-usable reputation. Tied leaders share the win."]
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		screen.add_child(row)
		var icon := TextureRect.new()
		icon.texture = lesson[0]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(62, 62)
		row.add_child(icon)
		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(copy)
		_entry_label(lesson[1], 21, copy).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_entry_label(lesson[2], 18, copy).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_entry_button("Replay tutorial", _replay_guide)


func _replay_guide() -> void:
	_enable_tutorial()
	_lobby()
	status.text = "Guidance will appear on your next turn."


func _copy(text: String) -> void:
	DisplayServer.clipboard_set(text)
	status.text = "Copied to clipboard."


func _save_name() -> void:
	var nickname := credential.text.strip_edges()
	if nickname.is_empty():
		status.text = "Enter a nickname."
		return
	_post("/guest" if account_name.is_empty() else "/profile", {"Name": nickname})


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		_refresh_games()


func _refresh_games() -> void:
	if menu_page in ["home", "games"] and not account_name.is_empty() and room.is_empty() and not busy:
		_post("/games", {})


func _seat_names(names: Array, seats: Array) -> String:
	var selected := PackedStringArray()
	for seat in seats:
		selected.append(names[int(seat)])
	return ", ".join(selected)


func _show_games(games: Array) -> void:
	for child in games_list.get_children():
		games_list.remove_child(child)
		child.queue_free()
	if games.is_empty():
		_entry_label("Create a room or join with a code to get started.", 16, games_list)
		return
	var sections := ["Your turn", "Waiting for others", "Waiting rooms", "Completed", "Abandoned"]
	for section in sections:
		var heading := false
		for game in games:
			var group := "Your turn" if game.YourTurn else "Waiting for others"
			var detail := str(game.Phase).replace("-", " ").capitalize()
			match game.Phase:
				"waiting":
					group = "Waiting rooms"
					detail = "%d/4  •  Host %s" % [game.Names.size(), game.Names[0]]
				"finished":
					group = "Completed"
					detail = "Won by " + _seat_names(game.Names, game.Winners)
				"abandoned":
					group = "Abandoned"
					detail = "Ended without a winner"
				_:
					if not game.YourTurn and game.DecisionMakers:
						detail += "  •  Waiting for " + _seat_names(game.Names, game.DecisionMakers)
			if group != section:
				continue
			if not heading:
				_entry_label(section, 19, games_list)
				heading = true
			if int(game.get("Round", 0)) > 0:
				detail = "Round %d · %s" % [int(game.Round), detail]
			_entry_label(", ".join(game.Names), 16, games_list)
			_entry_button(detail + "\n" + game.Room, _open_room.bind(game.Room), games_list)


func _open_room(id: String) -> void:
	if busy:
		return
	card_inspecting = false
	card_glint_version = -1
	last_active_seat = -1
	room = id
	scroll.scroll_vertical = 0
	_clear()
	_label(screen, "Connecting…")
	_connect_room()


func _confirm_action(caption: String, message: String, path: String, body: Dictionary) -> void:
	if busy or is_instance_valid(confirmation):
		return
	confirmation = ConfirmationDialog.new()
	if not masthead.visible:
		var confirm := confirmation.get_ok_button()
		confirmation.add_theme_constant_override("buttons_min_height", 66)
		confirm.add_theme_stylebox_override("normal", _style(Color("#9b1330")))
		confirm.add_theme_stylebox_override("hover", _style(Color("#bc1a3d")))
	if is_instance_valid(login_surface) or path.ends_with("/abandon"):
		confirmation.add_theme_constant_override("buttons_min_width", 100)
		var panel := _entry_paper_style()
		panel.set_content_margin_all(18)
		confirmation.add_theme_stylebox_override("panel", panel)
		confirmation.add_theme_color_override("font_color", DARK)
		confirmation.get_label().add_theme_color_override("font_color", DARK)
		for control in [confirmation.get_ok_button(), confirmation.get_cancel_button()]:
			var face := _style(Color("#00695f"))
			face.border_width_bottom = 6
			face.border_color = Color("#004b44")
			control.add_theme_stylebox_override("normal", face)
			control.add_theme_stylebox_override("hover", _style(Color("#087e70")))
			control.add_theme_color_override("font_color", Color.WHITE)
			control.add_theme_color_override("font_hover_color", Color.WHITE)
		confirmation.cancel_button_text = "Keep room" if caption == "Cancel room" else "Keep seat"
		if path.ends_with("/bots"):
			confirmation.cancel_button_text = "Keep waiting"
		else:
			var destructive := confirmation.get_ok_button()
			var danger := _style(Color("#a52332"))
			danger.border_width_bottom = 6
			danger.border_color = Color("#711725")
			destructive.add_theme_stylebox_override("normal", danger)
			destructive.add_theme_stylebox_override("hover", _style(Color("#c02e3d")))
			destructive.add_theme_stylebox_override("pressed", _style(Color("#711725")))
	if path.ends_with("/abandon"):
		confirmation.cancel_button_text = "Keep playing"
	confirmation.title = caption
	confirmation.ok_button_text = caption
	confirmation.dialog_text = message
	confirmation.confirmed.connect(_post.bind(path, body))
	confirmation.visibility_changed.connect(func():
		if is_instance_valid(confirmation) and not confirmation.visible:
			confirmation.queue_free()
			confirmation = null)
	add_child(confirmation)
	confirmation.popup_centered(Vector2i(460, 180))
	if is_instance_valid(login_surface):
		_center_confirmation()


func _center_confirmation() -> void:
	if is_instance_valid(confirmation) and confirmation.visible:
		if is_instance_valid(login_surface):
			_center_entry_confirmation.call_deferred()
		else:
			confirmation.popup_centered(confirmation.size)


func _center_entry_confirmation() -> void:
	if is_instance_valid(login_surface) and is_instance_valid(confirmation) and confirmation.visible:
		confirmation.popup_centered(confirmation.size)


func _vote_controls(game: Dictionary) -> void:
	var voters: Array = game.Voters
	var voted := voters.has(game.Players[int(game.Actor)].Name)
	var path := "/rooms/" + room + "/abandon"
	var required := int(game.VotesRequired)
	var progress := _label(screen, "%d/%d votes to abandon" % [voters.size(), required], 19, CREAM)
	progress.draw.connect(func():
		for i in required:
			var point := Vector2(18 + i * 17, progress.size.y / 2)
			progress.draw_circle(point, 6, MINT, i < voters.size(), 2, true))
	if not voters.is_empty():
		_label(screen, ", ".join(voters), 17, MINT)
		_label(screen, "A game action clears all votes.", 16)
	var vote: Button
	if voted:
		vote = _button("Withdraw my vote", _post.bind(path, {"Version": version, "Approve": false}))
	else:
		var message := "End this game without a winner?" if required == 1 else "%d votes end this game without a winner.\nThe next game action clears all votes." % required
		vote = _button("Vote to abandon", _confirm_action.bind("Vote to abandon", message, path, {"Version": version, "Approve": true}))
	_style_command(vote)
	vote.draw.connect(func():
		var box := Rect2(18, vote.size.y / 2 - 9, 19, 19)
		vote.draw_rect(box, DARK, false, 2)
		if voted:
			vote.draw_polyline([box.position + Vector2(3, 8), box.position + Vector2(8, 14), box.position + Vector2(20, 0)], Color("#00695f"), 3, true))


func _login() -> void:
	if credential.text.strip_edges().is_empty():
		status.text = "Enter your existing account token."
		return
	_post("/login", {})


func _join_room() -> void:
	var code := invite.text.strip_edges().to_lower()
	if code.length() != 16 or not code.is_valid_hex_number():
		status.text = "Check your room code."
		return
	_post("/rooms/" + code + "/join", {})


func _command(action: String, observed: int) -> void:
	if authorized and not busy:
		pending_card_discard = action == "card:reject"
		_post("/rooms/" + room + "/commands", {"Version": observed, "Command": action})


func _post(path: String, body: Dictionary) -> void:
	if busy or outage:
		return
	if not origin.begins_with("https://"):
		status.text = "An HTTPS connection is required."
		return
	busy = true
	pending_path = path
	if path not in ["/games", "/session"]:
		status.text = "Contacting server…"
	var headers := ["Content-Type: application/json"]
	var method := HTTPClient.METHOD_POST
	if path == "/session":
		method = HTTPClient.METHOD_GET
	elif path == "/profile":
		method = HTTPClient.METHOD_PATCH
	elif path == "/login":
		headers.append("Authorization: Bearer " + credential.text.strip_edges())
		credential.clear()
	if request.request(origin + "/api" + path, headers, method, "" if method == HTTPClient.METHOD_GET else JSON.stringify(body)) != OK:
		busy = false
		status.text = "Cannot contact server."


func _response(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	var discarded := pending_card_discard and result == HTTPRequest.RESULT_SUCCESS and code == 200
	pending_card_discard = false
	if discarded:
		_discard_feedback()
	if result != HTTPRequest.RESULT_SUCCESS or code == 0:
		status.text = "Connection lost. Check the latest turn."
		return
	var payload = JSON.parse_string(body.get_string_from_utf8())
	if code != 200:
		status.text = str(payload) if payload is String else "Request failed."
		if code == 409 and (pending_path.ends_with("/commands") or pending_path.ends_with("/abandon")):
			status.text = "Action rejected. Check the latest turn."
		if code == 401:
			if pending_path == "/login":
				status.text = "Check your account token and try again."
			else:
				_logout()
				status.text = "Your sign-in expired. Restore your account in Settings."
		elif code == 403 and pending_path.ends_with("/join"):
			status.text = "This room is full, closed or unavailable. Check the code with your host."
		return
	status.text = ""
	if pending_path in ["/session", "/login", "/guest", "/profile", "/recovery/claim"]:
		account_name = payload.name
		account_id = int(payload.get("id", 0))
		if pending_path == "/session" and not recovery_code.is_empty():
			_menu_action("claim")
		elif pending_path == "/session" and not invitation.is_empty():
			_menu_action("friends")
		elif pending_path == "/guest":
			_menu_action(after_name)
		else:
			_lobby()
	elif pending_path == "/recovery":
		recovery_code = payload.code
		_menu_action("recovery")
	elif pending_path == "/games":
		saved_games = payload.Games
		if menu_page == "home":
			continue_button.visible = not saved_games.is_empty()
		elif menu_page == "games":
			_show_games(saved_games)
	elif pending_path.ends_with("/leave") or pending_path.ends_with("/cancel"):
		_lobby()
	elif room.is_empty():
		_open_room(payload.room)


func _clear_outage() -> void:
	if outage:
		outage.queue_free()
		outage = null
		rejoin = null
		focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED


func _disconnected() -> void:
	if outage:
		if rejoin.disabled:
			rejoin.text = "Rejoin"
			rejoin.disabled = false
			rejoin.grab_focus()
		return
	if is_instance_valid(confirmation):
		confirmation.hide()
	outage = Control.new()
	add_child(outage)
	outage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	outage.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
	var panel := PanelContainer.new()
	outage.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -244
	panel.offset_right = 244
	panel.anchor_top = 0.866
	panel.anchor_bottom = 0.866
	panel.offset_top = -56
	panel.offset_bottom = 56
	var face := _entry_paper_style()
	var red := Color("#a1372b")
	face.border_color = red
	face.set_border_width_all(3)
	face.set_content_margin_all(17)
	panel.add_theme_stylebox_override("panel", face)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	var title := _label(words, "    Disconnected", 24, red)
	title.draw.connect(func():
		var center := Vector2(20, title.size.y / 2)
		for side in [-1, 1]:
			var pos: Vector2 = center + Vector2(10, -7) * side
			var angle := -0.68 if side == 1 else PI - 0.68
			title.draw_arc(pos, 8, angle - PI/2, angle + PI/2, 14, red, 4, true)
			for offset in [-1, 1]:
				var start: Vector2 = pos + Vector2(0, 8 * offset).rotated(angle)
				title.draw_line(start, start - Vector2(8, 0).rotated(angle), red, 4, true)
		title.draw_line(center - Vector2(10, 17), center + Vector2(10, 17), red, 4, true))
	_label(words, "Your choice is still open." if field and last_roll_phase == "choose" and card_frame else "Check the latest turn.", 19, Campus.NAVY)
	rejoin = _entry_button("Rejoin", _connect_room, row)
	rejoin.custom_minimum_size.x = 154
	rejoin.add_theme_font_size_override("font_size", 23)
	rejoin.grab_focus()


func _connect_room() -> void:
	if rejoin:
		rejoin.disabled = true
		rejoin.text = "Rejoining…"
	authorized = false
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 1048576
	socket.connect_to_url("wss://" + origin.trim_prefix("https://") + "/api/watch")


func _process(delta: float) -> void:
	if global_wait_cancel_release and not Input.is_action_pressed("ui_cancel") and not Input.is_action_just_pressed("ui_cancel"):
		global_wait_cancel_release = false
		_show_next_global_announcement()
	if is_instance_valid(global_dialog) and global_dialog.visible and Input.is_action_just_pressed("ui_cancel"):
		_finish_global_announcement()
	if room.is_empty():
		return
	if field:
		notice.visible = not status.text.is_empty()
		notice.text = status.text
	if busy and is_instance_valid(spinner):
		spinner.rotation += delta * 5
	socket.poll()
	if finished:
		return
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN and not authorized:
		socket.send_text(JSON.stringify({"Room": room}))
		authorized = true
	# The server closes the stream immediately after sending the final view.
	while socket.get_available_packet_count() > 0:
		var data = JSON.parse_string(socket.get_packet().get_string_from_utf8())
		if data is Dictionary and data.get("Closed", false):
			_lobby()
			return
		if data is Dictionary:
			_clear_outage()
			if not busy:
				status.text = ""
			finished = data.get("Phase", "") in ["finished", "abandoned"]
			if finished:
				scroll.scroll_vertical = 0
			_render(data)
			if finished:
				return
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		authorized = false
		if socket.get_close_code() == 1008:
			if socket.get_close_reason() == "Invalid token":
				_logout()
				status.text = "Your sign-in expired. Restore your account in Settings."
			else:
				_lobby()
		else:
			_disconnected()


func _reveal_result(heading: Label) -> void:
	# Keep the score readable while the last bell fades. Only winners get confetti.
	var reveal := heading.create_tween()
	reveal.tween_property(heading, "modulate", Color.WHITE, 0.85).from(Color("#ffbb91"))
	if not heading.get_meta("winner"):
		return
	var paper := Control.new()
	heading.add_child(paper)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.draw.connect(func():
		var t := float(paper.get_meta("time", 0.0))
		var colors := [MINT, CREAM, Color("#ff9d76")]
		for i in 30:
			var phase := t - (i % 5) * 0.05
			if phase < 0:
				continue
			var x := 8 + (i * 43) % 65 + 10 * sin(phase * 9 + i)
			if i % 2 == 0:
				x = paper.size.x - x
			var point := Vector2(x, -48 + 180 * phase * phase)
			var strip := Vector2(0, 9).rotated(phase * 10 + i)
			paper.draw_line(point, point + strip, colors[i % 3], 5, true))
	reveal.parallel().tween_method(func(t: float):
		paper.set_meta("time", t)
		paper.modulate.a = minf(1, (1 - t) * 4)
		paper.queue_redraw(), 0.0, 1.0, 1.55)
	reveal.tween_callback(paper.queue_free)


func _results(game: Dictionary) -> void:
	var brand := _entry_surface()
	for child in brand.get_children():
		child.queue_free()
	var leaders := PackedStringArray()
	for seat in game.Winners:
		leaders.append(game.Players[int(seat)].Name)
	var local_win: bool = game.Actor in game.Winners
	var outcome := "You won!" if local_win else "You lost"
	if leaders.size() > 1 and local_win:
		outcome = "Shared victory"
	_label(brand, "Habis Sekolah · Global %d/%d" % [game.GlobalProgress, game.GlobalTotal], 20, MINT)
	var heading := _label(brand, outcome, 34, CREAM)
	result_heading = heading
	heading.set_meta("winner", local_win)
	if leaders.size() > 1:
		heading.draw.connect(func():
			for side in [-1, 1]:
				var origin := heading.size / 2 + Vector2(155 * side, 20)
				for leaf in 5:
					var tip := origin + Vector2(side * (leaf * 9 - leaf * leaf), -leaf * 9)
					heading.draw_line(origin, tip, MINT, 2, true)
					heading.draw_line(tip, tip + Vector2(side * (10 if leaf % 2 == 0 else -8), -6), MINT, 5, true))
	var prefix := "" if local_win else ("Winners · " if leaders.size() > 1 else "Winner · ")
	_label(brand, "%s%s · %d total" % [prefix, " & ".join(leaders), game.TotalReputation[int(game.Winners[0])]], 23, MINT)
	if int(game.get("GlobalProgress", 0)) > last_global_announcement:
		var sunset := ColorRect.new()
		sunset.color = Color("#d56443", 0.54)
		sunset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		login_surface.add_child(sunset)
		sunset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var dusk := sunset.create_tween()
		dusk.tween_property(sunset, "modulate:a", 0.0, 1.6)
		dusk.tween_callback(sunset.queue_free)
	if not show_calendar and not show_global_history:
		_entry_label("Final standings · Round %d" % game.Round, 24)
		var standings: Array = range(game.Players.size())
		standings.sort_custom(func(a, b):
			if int(game.TotalReputation[a]) == int(game.TotalReputation[b]):
				return a < b
			return int(game.TotalReputation[a]) > int(game.TotalReputation[b]))
		var rank := 1
		for i in standings.size():
			var seat: int = standings[i]
			var player: Dictionary = game.Players[seat]
			if i > 0 and game.TotalReputation[seat] != game.TotalReputation[standings[i-1]]:
				rank = i + 1
			var panel := PanelContainer.new()
			var face := _style(Color("#cfe9df") if rank == 1 else Color("#fffdf6"))
			face.set_content_margin_all(14)
			panel.add_theme_stylebox_override("panel", face)
			screen.add_child(panel)
			var row := VBoxContainer.new()
			panel.add_child(row)
			var line := HBoxContainer.new()
			row.add_child(line)
			var who := _label(line, "%d  %s%s" % [rank, player.Name, " · You" if seat == int(game.Actor) else ""], 22, Campus.NAVY)
			who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var total := _label(line, "%d total" % game.TotalReputation[seat], 22, Color("#00695f"))
			total.autowrap_mode = TextServer.AUTOWRAP_OFF
			_label(row, "%d usable · %d claimable · %d non-usable" % [player.Reputation, game.ClaimableReputation[seat], player.get("NonUsableReputation", 0)], 17, Campus.NAVY)
	_entry_button("Return to menu", _lobby)
	var tabs := HBoxContainer.new()
	screen.add_child(tabs)
	var calendar := _entry_button("Standings" if show_calendar else "Calendar", _toggle_calendar.bind(game), tabs, true)
	var history := _entry_button("Standings" if show_global_history else "Global history", _toggle_global_history.bind(game), tabs, true)
	for tab in [calendar, history]:
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_stylebox_override("normal", _style(Color("#dfede4")))
		tab.add_theme_color_override("font_color", Campus.NAVY)


func _result_details() -> VBoxContainer:
	var panel := PanelContainer.new()
	var face := _style(Color("#174d43"))
	face.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", face)
	screen.add_child(panel)
	var details := VBoxContainer.new()
	panel.add_child(details)
	return details


func _render(game: Dictionary) -> void:
	var previous_version := version
	var revision := int(game.get("Version", -2 - int(game.get("JoinedPlayers", 0))))
	var details := JSON.stringify([game.get("Online"), game.get("Bots"), game.get("Names"), game.get("Voters"), game.get("Actor"), game.get("Phase")])
	if revision == version and details == room_details:
		return
	var keep_room: bool = revision == version and pages.has("Room") and pages.Room.is_visible_in_tree()
	room_details = details
	version = revision
	_clear()
	if previous_version == -1:
		setup_room = ""
	if game.get("Phase") == "setup":
		setup_room = room
	if game.get("Waiting", false):
		_entry_surface()
		_entry_label("Waiting room", 26)
		_entry_label("Invite friends with the code or link below.", 17)
		var code := LineEdit.new()
		code.text = room
		code.editable = false
		code.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_entry_input(code)
		screen.add_child(code)
		var names: Array = game.get("Names", [])
		var share := HBoxContainer.new()
		share.add_theme_constant_override("separation", 10)
		screen.add_child(share)
		_entry_button("Copy Code", _copy.bind(room), share, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_entry_button("Share Link", _copy.bind(origin + "/#room=" + room), share, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bots := int(game.get("Bots", 0))
		var seated := names.size() + bots
		_entry_label("%d/%d seats filled" % [seated, game.RequiredPlayers], 18)
		for seat in int(game.RequiredPlayers):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			screen.add_child(row)
			var mark := _seat_mark(seat)
			mark.custom_minimum_size = Vector2(42, 42)
			row.add_child(mark)
			if seat == 0 and seat < names.size():
				var crown := Control.new()
				crown.custom_minimum_size = Vector2(24, 42)
				crown.draw.connect(func():
					crown.draw_line(Vector2(12, 25), Vector2(12, 36), Color("#6e5133"), 2)
					crown.draw_colored_polygon(PackedVector2Array([Vector2(3, 13), Vector2(7, 24), Vector2(19, 24), Vector2(22, 13), Vector2(17, 17), Vector2(13, 10), Vector2(9, 17)]), Color("#d5a33c")))
				row.add_child(crown)
			var player_name: String = names[seat] if seat < names.size() else "Open seat"
			if seat < names.size() and seat < game.get("Online", []).size():
				player_name += "  ·  " + ("Online" if game.Online[seat] else "Away")
			elif seat >= names.size() and seat < seated:
				player_name = "Bot %d" % (seat - names.size() + 1)
			var name_label := _entry_label(player_name + ("  •  Host" if seat == 0 and seat < names.size() else "") + ("  •  You" if seat == int(game.Actor) else ""), 18, row)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if int(game.Actor) == 0:
			var route := "/rooms/" + room
			var controls := HBoxContainer.new()
			controls.add_theme_constant_override("separation", 10)
			screen.add_child(controls)
			if seated < int(game.RequiredPlayers):
				_entry_button("Add bot", _post.bind(route + "/bots", {"Bots": bots + 1}), controls, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if bots > 0:
				_entry_button("Remove bot", _post.bind(route + "/bots", {"Bots": bots - 1}), controls, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if seated == int(game.RequiredPlayers):
				_entry_button("Start Game", _post.bind(route + "/start", {}))
			else:
				_entry_label("Invite friends or add bots to fill the seats.", 17)
		else:
			_entry_label("Waiting for the host to start.", 17)
		_entry_label("Returning to the menu keeps your seat.", 16)
		_entry_button("Return to menu", _lobby, screen, true)
		if int(game.Actor) == 0:
			_entry_button("Cancel room", _confirm_action.bind("Cancel room", "Close this waiting room for everyone?", "/rooms/" + room + "/cancel", {}), screen, true)
		else:
			_entry_button("Leave room", _confirm_action.bind("Leave room", "Release your seat in this room?", "/rooms/" + room + "/leave", {}))
		return
	if game.Phase == "setup":
		_setup_screen(game)
		return
	var code := LineEdit.new()
	code.text = room
	code.editable = false
	code.add_theme_color_override("font_uneditable_color", CREAM)
	code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(code)
	if game.Phase == "abandoned":
		code.hide()
		_entry_surface()
		_entry_label("Game abandoned", 29)
		_entry_label("The players voted to end this game. No winner was declared.", 21)
		_entry_label(" · ".join(game.Names), 19)
		_entry_button("Return to menu", _lobby)
		return
	if setup_room == room and FileAccess.file_exists(_setup_path()):
		DirAccess.remove_absolute(_setup_path())
	var scored: bool = game.Phase == "finished"
	var playing: bool = game.Phase not in ["setup", "finished"]
	if playing:
		masthead.hide()
		RenderingServer.set_default_clear_color(Color("#090f20"))
		screen.add_theme_constant_override("separation", 4)
		if revision != previous_version and previous_version >= 0:
			scroll.scroll_vertical = 0
		_field(game, previous_version >= 0 and revision == previous_version + 1)
	elif scored:
		code.hide()
		_results(game)
	if playing:
		_category("Calendar")
		_category("History")
	if not playing and not scored:
		_label(screen, "School calendar  %d / %d" % [game.GlobalProgress, game.GlobalTotal], 17, MINT)
	if not scored and game.get("PrivateGlobalResult", "") != "":
		_label(screen, game.PrivateGlobalResult, 15, MINT)
	if not scored and game.get("PendingGlobalSingleDie", false):
		_label(screen, "Your next ordinary roll uses one die.", 15, MINT)
	# Show the expiry for one draw, only when observed in this room.
	if int(game.GlobalProgress) > last_global_announcement:
		expired_rules = previous_rules.filter(func(rule): return rule.ExpiresAtGlobal == game.GlobalProgress)
	previous_rules = game.get("ActiveGlobalEffects", [])
	var global_events: Array = game.get("GlobalEvents", [])
	if not global_events.is_empty():
		var latest: Dictionary = global_events[-1]
		if last_global_announcement == 0 and global_events.size() > 1:
			last_global_announcement = int(global_events[-2].Number)
		for global_event in global_events:
			if int(global_event.Number) > last_global_announcement:
				last_global_announcement = int(global_event.Number)
				pending_global_announcements.append(global_event.merged({"Total": game.GlobalTotal, "Players": game.Players, "Heroines": game.get("Heroines", [])}))
		_show_next_global_announcement()
		if not scored:
			_label(screen, "GLOBAL %d  •  %s" % [latest.Number, latest.Title], 18, GOLD)
			_label(screen, str(latest.get("Description", "")), 15, MINT)
			for detail in latest.get("Details", []):
				if detail != latest.Title:
					_label(screen, str(detail), 15)
	if not playing and int(game.get("NextScheduledOrder", 0)) > 0:
		_label(screen, "Next  •  %s  ·  event %d" % [game.NextScheduledGlobal, game.NextScheduledOrder], 15)
	if not playing and not scored:
		_button("Hide school calendar" if show_calendar else "Show school calendar", _toggle_calendar.bind(game))
	if playing or show_calendar:
		var calendar_page := _category("Calendar") if playing else (_result_details() if scored else screen)
		var rail := ProgressBar.new()
		rail.show_percentage = false
		rail.max_value = game.GlobalTotal
		rail.value = game.GlobalProgress
		rail.custom_minimum_size.y = 8
		rail.add_theme_stylebox_override("background", _style(DARK))
		rail.add_theme_stylebox_override("fill", _style(MINT))
		_label(calendar_page, "Global draws  ·  %d / %d" % [game.GlobalProgress, game.GlobalTotal], 19)
		calendar_page.add_child(rail)
		for effect in previous_rules:
			_calendar_rule(calendar_page, effect)
		for effect in expired_rules:
			_calendar_rule(calendar_page, effect, true)
		for milestone in game.get("GlobalSchedule", []):
			var upcoming := int(milestone.Number) == int(game.get("NextScheduledOrder", 0))
			var status := "Next  " if upcoming else ("Done  " if milestone.Number <= game.GlobalProgress else "")
			var node := _label(calendar_page, "%s%d  ·  %s" % [status, milestone.Number, milestone.Title], 17, DARK if upcoming else CREAM)
			if upcoming:
				node.add_theme_stylebox_override("normal", _style(MINT))
			_label(calendar_page, str(milestone.Description), 16)
	if not playing and not scored:
		_button("Hide Global history" if show_global_history else "Show Global history", _toggle_global_history.bind(game))
	if playing or show_global_history:
		var history_page := _category("History") if playing else (_result_details() if scored else screen)
		if global_events.is_empty():
			_label(history_page, "No Global events yet.", 17, MINT)
		for i in range(global_events.size() - 1, -1, -1):
			var event: Dictionary = global_events[i]
			var headline := _label(history_page, "%d  ·  %s" % [event.Number, event.Title], 18, DARK)
			headline.add_theme_stylebox_override("normal", _style(CREAM))
			_label(history_page, str(event.get("Description", "")), 16)
			_global_reactions(history_page, event, game.Players, game.get("Heroines", []))
			if event.get("PrivateDetail", "") != "":
				_label(history_page, "Private · " + str(event.PrivateDetail).strip_edges(), 17, MINT)
			for detail in event.get("Details", []):
				if detail != event.Title:
					_label(history_page, str(detail), 16)
	if scored:
		return
	var roll: Dictionary = game.get("Roll", {})
	var candidates: Array = roll.get("Candidates", [])
	if candidates.size() == 2:
		_label(screen, "High Roller: %s vs %s • kept %s" % [_roll_pair(candidates[0], roll.get("SingleDie", false)), _roll_pair(candidates[1], roll.get("SingleDie", false)), _roll_pair(roll.Throws[0], roll.get("SingleDie", false))], 16, MINT)
	var throws = roll.get("Throws")
	if throws:
		_label(screen, "Throws  " + _throws(roll), 20, GOLD)
		for message in _roll_notes(game):
			_label(screen, message.text, 17, MINT)
		if game.Phase == "first-throw":
			_label(screen, "First throw awaiting your choice", 16, MINT)
		elif roll.Jailed:
			_label(screen, "Last roll  •  Three doubles canceled movement" if game.Phase in ["roll", "inspection"] else "Three doubles  •  Movement canceled", 16, MINT)
		else:
			var final_dice: Array = roll.Final
			if roll.get("SingleDie", false):
				_label(screen, "Final die %d  •  %d spaces" % [final_dice[0], roll.Distance], 16, MINT)
			else:
				_label(screen, "Final dice %d + %d  •  %d spaces" % [final_dice[0], final_dice[1], roll.Distance], 16, MINT)
	var first_player: Control
	for i in game.Players.size():
		var p: Dictionary = game.Players[i]
		var who: String = p.Name + (" (you)" if i == game.Actor else "")
		if playing:
			var identity := HBoxContainer.new()
			screen.add_child(identity)
			var emblem := _seat_mark(i)
			emblem.custom_minimum_size = Vector2(23, 24)
			identity.add_child(emblem)
			var player_name := _label(identity, who, 17, Campus.NAVY)
			player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			player_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		else:
			_label(screen, who, 17, GOLD)
		var stats := [
			["Usable", p.Reputation, 0], ["Claimable", game.ClaimableReputation[i], 1],
			["Non-usable", p.get("NonUsableReputation", 0), 2], ["Total", game.TotalReputation[i], 3],
			["Strength", p.Strength, 4], ["Intelligence", p.Intelligent, 5],
		]
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 2)
		screen.add_child(grid)
		if i == 0:
			first_player = grid
		for stat in stats:
			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 4)
			grid.add_child(row)
			var icon := Control.new()
			icon.custom_minimum_size = Vector2(22, 22)
			icon.draw.connect(_draw_stat_icon.bind(icon, int(stat[2])))
			row.add_child(icon)
			var caption := _label(row, "%s: %s" % [stat[0], int(stat[1])], 15, Campus.NAVY if playing else CREAM)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var public_passives: Array = game.get("PublicPassives", [])
		if i < public_passives.size():
			for passive in public_passives[i]:
				_label(screen, "%s × %d" % [passive, public_passives[i][passive]], 15, MINT)
		var armed_keys: Array = game.get("ArmedKeys", [])
		if i < armed_keys.size() and armed_keys[i]:
			_label(screen, "Kunci Pendua armed", 15, MINT)
		var counts: Array = game.get("UsableCardCounts", [])
		if i < counts.size():
			_label(screen, "%d usable Action cards" % counts[i], 15, MINT)
		var selections := PackedStringArray()
		for category in ["Ability", "House", "Class"]:
			var selected: String = p.get(category, "")
			for option in game.get("PlayerChoices", []):
				if option.Category == category.to_lower() and option.ID == selected:
					selections.append(category + ": " + option.Name)
					break
		if not selections.is_empty():
			_label(screen, "   •   ".join(selections), 16, MINT)
		if p.get("PreferredHeroine", "") != "":
			_label(screen, "Preferred heroine: " + str(p.PreferredHeroine), 15, MINT)
		if p.get("Ability", "") == "comeback-kid":
			_label(screen, "Comeback Kid: %d/5" % int(p.get("ComebackCount", 0)), 15, MINT)
	var heroines: Array = game.get("Heroines", [])
	game_heroines = heroines
	var heroine_panel: VBoxContainer
	var selector: HBoxContainer
	var entries: VBoxContainer
	if not heroines.is_empty() and playing:
		heroine_panel = VBoxContainer.new()
		heroine_panel.add_theme_constant_override("separation", 2)
		screen.add_child(heroine_panel)
		selector = HBoxContainer.new()
		selector.add_theme_constant_override("separation", 3)
		heroine_panel.add_child(selector)
		heroine_selector = selector
		entries = VBoxContainer.new()
		heroine_panel.add_child(entries)
		heroine_entries = entries
		for i in heroines.size():
			var button := _button(str(heroines[i].Config.Name), _select_heroine.bind(i, selector, entries), selector)
			button.icon = Art.texture(heroines[i].ID, "portrait")
			button.expand_icon = true
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			button.custom_minimum_size.y = 80
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_command(button)
			button.add_theme_font_size_override("font_size", 14)
	if not heroines.is_empty():
		if not playing:
			_label(screen, "Heroines", 18, GOLD)
		_label(screen if not playing else heroine_panel, "Meet cards advance friendship through Heart 3. If you cannot advance, choose a reward. Hearts 1–4 each add 100 points to your final score. Heart 5 adds 600, or 900 for One and Only’s preferred heroine.", 15, Campus.NAVY if playing else MINT)
		for heroine in heroines:
			var destination: Node = screen
			if playing:
				destination = VBoxContainer.new()
				destination.add_theme_constant_override("separation", 0)
				entries.add_child(destination)
			var config: Dictionary = heroine.Config
			var lines := PackedStringArray()
			if playing:
				_heroine_identity(destination, game, heroine)
			else:
				lines.append(str(config.Name))
				for i in game.Players.size():
					lines.append("%s: Heart %d" % [game.Players[i].Name, heroine.Hearts[i]])
				var partner := int(heroine.Partner)
				lines.append("Romance: " + (game.Players[partner].Name if partner >= 0 else "unclaimed"))
			lines.append("Heart 2 requires %d Strength" % config.Strength if config.Strength else "Heart 2 requires %d Intelligence" % config.Intelligence)
			lines.append("Heart 4 requires %d × %s" % [config.Heart4ItemCount, str(config.Heart4Item).replace("-", " ").capitalize()])
			lines.append("Heart 5 requires %d Strength" % config.Heart5Strength if config.Heart5Strength else "Heart 5 requires %d Intelligence" % config.Heart5Intelligence)
			if playing:
				var requirements := _label(destination, "\n".join(lines), 15, Campus.NAVY)
				requirements.add_theme_constant_override("line_spacing", 0)
				var rule := _style(Color.TRANSPARENT)
				rule.border_width_top = 2
				rule.border_color = Color("#c49d68")
				requirements.add_theme_stylebox_override("normal", rule)
				lines.clear()
				var stats_button := _button("Player stats", func(): scroll.ensure_control_visible(first_player), destination)
				_style_command(stats_button)
			for stage in [3, 4, 5]:
				lines.append("Heart %d locations: %s" % [stage, ", ".join(PackedStringArray(config.get("Heart%dLocations" % stage, [])))])
			for kind in ["House", "Class", "Location"]:
				if not config.get(kind + "Modifiers"):
					continue
				var modifiers: Dictionary = config[kind + "Modifiers"]
				for key in modifiers:
					lines.append("%s affinity · %s +%d draw weight" % [kind, str(key).capitalize(), modifiers[key]])
			lines.append("Mini: %s%s" % [config.get("MiniBuff", ""), " (unlocked)" if heroine.MiniActive else ""])
			lines.append("Major: %s%s" % [config.get("MajorBuff", ""), " (unlocked)" if heroine.MajorActive else ""])
			if int(heroine.Hearts[int(game.Actor)]) < 3:
				lines.append("Friendship: " + (heroine.NextReason if heroine.NextReason else "available on the next Meet card"))
			if heroine.DateReason:
				lines.append("Date: " + heroine.DateReason)
			if heroine.ConfessionReason:
				lines.append("Confession: " + heroine.ConfessionReason)
			_label(destination, "\n".join(lines), 15, Campus.NAVY if playing else MINT)
		if playing:
			_select_heroine(clampi(heroine_selected, 0, heroines.size() - 1), selector, entries)
	if playing:
		var current := int(game.Players[int(game.Active)].Position)
		var current_owner := int(game.Owners[current])
		var owner_text := "Unowned" if current_owner < 0 else str(game.Players[current_owner].Name)
		_label(screen, "Current location: %s • %s" % [game.Locations[current].Name, owner_text], 16, DARK)
	_board(game)
	_label(screen, "\n".join(game.Log if game.Log else []), 16, MINT)
	if int(game.get("ProjectedPropertyIncome", 0)) > 0:
		_perk_line(screen, "roze", "Property Empire · Projected income %d" % game.ProjectedPropertyIncome)
	if game.has("PropertyIncomeResult"):
		var income: Dictionary = game.PropertyIncomeResult
		_perk_line(screen, "roze", "%s · Property Empire +%d" % [game.Players[int(income.Player)].Name, income.Amount])
	var fight = game.get("FightPreview")
	if fight != null and not (pages.has("Actions") and pages.Actions.has_meta("fight_sheet")):
		_label(_category("Actions") if playing and game.Actions else screen, "Fight: Strength ×%d, Intelligence ×%d • Your power %d • Owner power %d • Win chance %d%% • Win: pay %d and take ownership • Lose: pay %d reputation" % [fight.StrengthMultiplier, fight.IntelligenceMultiplier, fight.AttackerPower, fight.DefenderPower, fight.Chance, fight.WinCost, fight.LossCost], 16, DARK if playing and game.Actions else CREAM)
	if game.Phase != "finished":
		if playing:
			screen.move_child(code, -1)
		var back := _button("Return to menu", _lobby)
		if playing:
			back.icon = preload("res://back.svg")
			_style_command(back)
		_vote_controls(game)


	if playing:
		var details_page := _category("Details")
		if heroine_panel:
			heroine_panel.reparent(details_page)
			details_page.move_child(heroine_panel, 1)
		var room_page := _category("Room")
		_inventory_page(game)
		var room_info := false
		for child in screen.get_children():
			if child == categories or pages.values().has(child):
				continue
			if child == code:
				room_info = true
			if not room_info and child is Label:
				child.add_theme_color_override("font_color", Campus.NAVY)
			child.reparent(room_page if room_info else details_page)
		if keep_room:
			scroll.show()
			menu.text = "Close"
			_section("Room")
		if revision != previous_version:
			_first_day(game)


func _guide_path() -> String:
	return "user://guide-%s.cfg" % account_id


func _enable_tutorial() -> void:
	var guide := ConfigFile.new()
	guide.load(_guide_path())
	if guide.has_section("tips"):
		guide.erase_section("tips")
	guide.set_value("tips", "replay", true)
	guide.save(_guide_path())


func _opening_card() -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color("#aa092c29")
	tray.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	card.custom_minimum_size.x = 478
	var face := _style(Color("#fff7e5"))
	face.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", face)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	card.add_child(content)
	content.set_meta("shade", shade)
	return content


func _first_day(game: Dictionary) -> void:
	if setup_room != room or game.Phase != "roll" or int(game.Round) != 1:
		_turn_tip(game)
		return
	setup_room = ""
	var prefs := ConfigFile.new()
	prefs.load(_guide_path())
	if prefs.get_value("display", "skip_intro", false):
		_turn_tip(game)
		return
	var content := _opening_card()
	var shade: Control = content.get_meta("shade")
	_entry_label("First day of school", 29, content)
	_entry_label("Turn order  ·  The host rolls first", 18, content)
	var names := {}
	for option in game.PlayerChoices:
		names[option.Category + ":" + option.ID] = option.Name
	for i in game.Players.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		content.add_child(row)
		var mark := _seat_mark(i)
		mark.custom_minimum_size = Vector2(44, 44)
		row.add_child(mark)
		var p: Dictionary = game.Players[i]
		var profile := "%d. %s%s\n%s  ·  %s  ·  %s" % [i+1, p.Name, " (you)" if i == int(game.Actor) else "", names.get("ability:"+p.Ability,p.Ability), names.get("house:"+p.House,p.House), names.get("class:"+p.Class,p.Class)]
		var info := _entry_label(profile, 18, row)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry_label("Most reputation at Habis Sekolah wins.\nWatch the calendar for Global event 25.", 19, content)
	var finish := func():
		if is_instance_valid(shade) and not shade.is_queued_for_deletion():
			shade.queue_free()
			_turn_tip(game)
	_entry_button("Skip to board", finish, content)
	shade.create_tween().tween_interval(5.0).finished.connect(finish)


func _turn_tip(game: Dictionary) -> void:
	if not game.Actions or is_instance_valid(global_dialog):
		return
	var tips := {
		"roll": "Find your seat mark on the board. Tap Roll to move. Grow your reputation before the calendar reaches Global event 25.",
		"choose": "Read the card, then pick one available outcome. Your choice takes effect immediately.",
		"location": "Check the owner and price. Conquer an open location or skip it. At a rival’s location, compare the visit fee with any available fight.",
		"end": "Review the outcome and any remaining actions. End turn passes play to the next student."
	}
	var phase := str(game.Phase)
	var guide := ConfigFile.new()
	guide.load(_guide_path())
	if int(game.Round) != 1 and not guide.get_value("tips", "replay", false):
		return
	if not tips.has(phase) or guide.get_value("tips", "disabled", false) or guide.get_value("tips", phase, false):
		return
	guide.set_value("tips", phase, true)
	guide.save(_guide_path())
	var content := _opening_card()
	var shade: Control = content.get_meta("shade")
	var mark := _seat_mark(int(game.Actor))
	mark.custom_minimum_size.y = 46
	content.add_child(mark)
	_entry_label("%s  ·  %d reputation" % [game.Players[int(game.Actor)].Name, game.Players[int(game.Actor)].Reputation], 23, content)
	_entry_label(tips[phase], 20, content)
	_entry_button("Got it", shade.queue_free, content)
	_entry_button("Turn off tips", func():
		guide.set_value("tips", "disabled", true)
		guide.save(_guide_path())
		shade.queue_free()
	, content, true)


func _seat_mark(seat: int, hud := false) -> TextureRect:
	var mark := TextureRect.new()
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if hud:
		# Keep the original name slot and use the gap beside it for the round mark.
		mark.draw.connect(func():
			mark.draw_texture_rect(Campus.SEAT_MARKS[seat], Rect2(1, mark.size.y / 2 - 13, 25, 26), false))
		return mark
	mark.texture = Campus.SEAT_MARKS[seat]
	return mark


func _select_heroine(index: int, selector: HBoxContainer, entries: VBoxContainer) -> void:
	heroine_selected = index
	for i in entries.get_child_count():
		entries.get_child(i).visible = i == index
		var button: Button = selector.get_child(i)
		button.add_theme_stylebox_override("normal", _style(MINT if i == index else CREAM))
		button.accessibility_name = button.text + (", selected" if i == index else "")


func _heroine_identity(parent: Node, game: Dictionary, heroine: Dictionary) -> void:
	var entry := VBoxContainer.new()
	entry.add_theme_constant_override("separation", 0)
	parent.add_child(entry)
	var profile := HBoxContainer.new()
	entry.add_child(profile)
	var viewer_hearts := int(heroine.Hearts[int(game.Actor)])
	Art.picture(profile, Art.texture(heroine.ID, Art.STANDING[viewer_hearts]), Vector2(106, 164))
	var summary := VBoxContainer.new()
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.alignment = BoxContainer.ALIGNMENT_CENTER
	profile.add_child(summary)
	var heading := HBoxContainer.new()
	summary.add_child(heading)
	var title := _label(heading, str(heroine.Config.Name), 22, Campus.NAVY)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var partner := int(heroine.Partner)
	var romance := _label(heading, "Romance: " + (game.Players[partner].Name if partner >= 0 else "unclaimed"), 13, Campus.NAVY)
	romance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 0)
	inset.add_theme_constant_override("margin_right", 7)
	summary.add_child(inset)
	var seats := GridContainer.new()
	seats.columns = 2
	seats.add_theme_constant_override("h_separation", 10)
	seats.add_theme_constant_override("v_separation", 0)
	inset.add_child(seats)
	for i in game.Players.size():
		var seat := VBoxContainer.new()
		seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seat.add_theme_constant_override("separation", 0)
		seats.add_child(seat)
		var row := HBoxContainer.new()
		seat.add_child(row)
		var mark := _seat_mark(i)
		mark.custom_minimum_size = Vector2(18, 20)
		row.add_child(mark)
		var local: bool = i == int(game.Actor)
		var player := _label(row, str(game.Players[i].Name) + (" (you)" if local else ""), 14, Campus.NAVY)
		player.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if local:
			var highlight := _style(Color("#addecd"))
			highlight.set_content_margin_all(2)
			player.add_theme_stylebox_override("normal", highlight)
		var count := int(heroine.Hearts[i])
		var hearts := _label(seat, "%d/5" % count, 13, Campus.NAVY)
		hearts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hearts.accessibility_name = "%s, %d of 5 hearts" % [game.Players[i].Name, count]
		hearts.draw.connect(_draw_hearts.bind(hearts, count))


func _draw_stat_icon(icon: Control, kind: int) -> void:
	var ink := Color("#314e48")
	var gold := Color("#d3a656")
	var paper := Color("#f1dfad")
	match kind:
		0: # Open crest purse
			icon.draw_colored_polygon(PackedVector2Array([Vector2(4, 8), Vector2(18, 8), Vector2(17, 19), Vector2(5, 19)]), gold)
			icon.draw_polyline(PackedVector2Array([Vector2(4, 8), Vector2(7, 4), Vector2(15, 4), Vector2(18, 8)]), ink, 1.5, true)
			icon.draw_circle(Vector2(11, 13), 2, paper)
		1: # Property deed
			icon.draw_rect(Rect2(5, 3, 12, 17), paper)
			icon.draw_rect(Rect2(5, 3, 12, 17), ink, false, 1.5)
			icon.draw_line(Vector2(8, 8), Vector2(14, 8), ink, 1)
			icon.draw_line(Vector2(8, 11), Vector2(14, 11), ink, 1)
			icon.draw_circle(Vector2(13, 16), 2, gold)
		2: # Sealed medal
			icon.draw_circle(Vector2(11, 11), 8, gold)
			icon.draw_arc(Vector2(11, 11), 8, 0, TAU, 24, ink, 1.5, true)
			icon.draw_line(Vector2(7, 7), Vector2(15, 15), ink, 2)
			icon.draw_line(Vector2(15, 7), Vector2(7, 15), ink, 2)
		3: # Laurel crest
			icon.draw_arc(Vector2(11, 10), 8, 0.4, PI - 0.4, 16, ink, 2, true)
			icon.draw_arc(Vector2(11, 10), 8, PI + 0.4, TAU - 0.4, 16, ink, 2, true)
			icon.draw_colored_polygon(PackedVector2Array([Vector2(11, 5), Vector2(16, 8), Vector2(14, 15), Vector2(11, 17), Vector2(8, 15), Vector2(6, 8)]), gold)
		4: # Flexed arm guard
			icon.draw_polyline(PackedVector2Array([Vector2(4, 16), Vector2(5, 10), Vector2(9, 10), Vector2(9, 5), Vector2(14, 5), Vector2(14, 9), Vector2(18, 11), Vector2(18, 17), Vector2(4, 17)]), ink, 2, true)
			icon.draw_line(Vector2(6, 14), Vector2(16, 14), gold, 3)
		5: # Open book and rays
			icon.draw_colored_polygon(PackedVector2Array([Vector2(3, 7), Vector2(8, 7), Vector2(11, 9), Vector2(14, 7), Vector2(19, 7), Vector2(19, 17), Vector2(14, 17), Vector2(11, 19), Vector2(8, 17), Vector2(3, 17)]), paper)
			icon.draw_polyline(PackedVector2Array([Vector2(3, 7), Vector2(8, 7), Vector2(11, 9), Vector2(14, 7), Vector2(19, 7), Vector2(19, 17), Vector2(14, 17), Vector2(11, 19), Vector2(8, 17), Vector2(3, 17), Vector2(3, 7)]), ink, 1.5, true)
			icon.draw_line(Vector2(11, 9), Vector2(11, 19), ink, 1)
			icon.draw_line(Vector2(11, 2), Vector2(11, 5), gold, 2)


func _draw_hearts(label: Label, count: int, large: bool = false, earned: bool = false) -> void:
	var red := Color("#ae3728")
	var progress := float(label.get_meta("progress", 1.0))
	if progress < 1:
		for i in 8:
			var side := -1 if i % 2 == 0 else 1
			var p := Vector2(label.size.x / 2 + side * (80 + 14 * (i / 2) + 20 * progress), -22 + 64 * progress + 12 * sin(i + 4 * progress))
			label.draw_line(p, p + Vector2(side * 6, 4), Color("#e97e89", sin(progress * PI)), 6, true)

	for i in 5:
		var points := PackedVector2Array()
		var center := Vector2((label.size.x - 46) * (i + 0.5) / 5, 18) if large else Vector2(11 + 20 * i, 10)
		if earned and i == count - 1:
			var flight := clampf((progress - 0.2) / 0.45, 0, 1)
			center += Vector2((38 if count == 5 else 80) * (1 - flight), -6 * sin(flight * PI))
			if progress > 0.65 and progress < 1:
				var bloom := (progress - 0.65) / 0.35
				label.draw_arc(center, 19 + 18 * bloom, 0, TAU, 36, Color("#eaa635", 1 - bloom), 5, true)
		for step in 33:
			var t := TAU * step / 32
			var x := 6 * pow(sin(t), 3) + 2 * sin(t)
			var y := -6.5 * cos(t) + 2.5 * cos(2 * t) + cos(3 * t) + 0.5 * cos(4 * t)
			points.append(center + Vector2(x, y) * (1.75 if large else 1.0))
		if i < count:
			if earned and count == 5 and progress < 1:
				var light := maxf(0, 1 - absf(progress - (0.39 + 0.1 * i)) * 5)
				label.draw_circle(center, 17, Color("#ffd35f", light), true, -1, true)
			label.draw_colored_polygon(points, red)
		label.draw_polyline(points, red, 2, true)
		if earned and i == count - 1:
			var glint := center + Vector2(6, -5)
			label.draw_line(glint - Vector2(5, 0), glint + Vector2(5, 0), CREAM, 3, true)
			label.draw_line(glint - Vector2(0, 5), glint + Vector2(0, 5), CREAM, 3, true)


func _draw_notebook() -> void:
	var cover := _style(DARK)
	cover.set_corner_radius_all(18)
	notebook.draw_style_box(cover, Rect2(-6, -22, notebook.size.x + 12, notebook.size.y + 38))
	var paper := _style(Color("#ffefd2"))
	paper.set_corner_radius_all(16)
	paper.shadow_color = Color("#bb945f")
	paper.shadow_offset = Vector2(0, 5)
	paper.shadow_size = 1
	notebook.draw_style_box(paper, Rect2(-1, -17, notebook.size.x + 2, notebook.size.y + 21))
	for y in range(11, int(notebook.size.y), 19):
		notebook.draw_line(Vector2(0, y), Vector2(notebook.size.x, y), Color("#776c5724"))
	notebook.draw_line(Vector2(12, -16), Vector2(12, notebook.size.y + 4), Color("#c25b4955"))
	for i in 8:
		var pin := Vector2(40 + 36 * i, -7)
		notebook.draw_circle(pin, 5, Color("#624623"), true, -1, true)
		notebook.draw_line(pin, pin - Vector2(2, 16), Color("#554839"), 6, true)
		notebook.draw_line(pin - Vector2(1, 1), pin - Vector2(3, 16), CREAM, 3, true)


func _roll_pair(dice: Array, single: bool) -> String:
	return str(dice[0]) if single else "%d + %d" % [dice[0], dice[1]]


func _throws(roll: Dictionary) -> String:
	var results := PackedStringArray()
	for dice in roll.Throws:
		results.append(str(int(dice[0])) if roll.get("SingleDie", false) else "%d + %d" % [dice[0], dice[1]])
	return "  /  ".join(results)


func _style_command(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _style(CREAM))
	button.add_theme_stylebox_override("hover", _style(MINT))
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_focus_color", DARK)


func _float(parent: Control, rect: Rect2, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var face := _style(color)
	face.set_corner_radius_all(16)
	face.set_content_margin_all(2)
	face.shadow_color = Color(0, 0, 0, 0.23)
	face.shadow_size = 2
	face.shadow_offset = Vector2(1, 3)
	panel.add_theme_stylebox_override("panel", face)
	panel.position = rect.position
	panel.size = rect.size
	parent.add_child(panel)
	return panel


func _ink(rect: Rect2, caption: String, font_size: int) -> Label:
	var label := _label(tray, caption, font_size, Campus.NAVY)
	label.position = rect.position
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size = rect.size
	label.add_theme_color_override("font_outline_color", Color("#fff7dfce"))
	label.add_theme_constant_override("outline_size", 4)
	return label


func _toggle_menu() -> void:
	card_inspecting = false
	scroll.visible = not scroll.visible
	menu.text = ("× Close" if card_frame else "Close") if scroll.visible else "Menu"
	if scroll.visible:
		_section("")
	else:
		notebook.hide()
		menu.grab_focus()


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) and event.is_pressed() and not event.is_echo():
		input_serial += 1


func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(global_dialog) and global_dialog.visible and event.is_action_pressed("ui_cancel"):
		_finish_global_announcement()
		get_viewport().set_input_as_handled()
		return
	if not outage and field and scroll.visible and event.is_action_pressed("ui_cancel"):
		_toggle_menu()
		get_viewport().set_input_as_handled()


func _inventory_page(game: Dictionary) -> void:
	var page := _category("Inventory")
	page.add_theme_constant_override("separation", 6)
	var back: Button = page.get_child(0)
	var header := HBoxContainer.new()
	page.add_child(header)
	var bag := TextureRect.new()
	bag.texture = preload("res://satchel.svg")
	bag.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(bag)
	var title := _label(header, "Your inventory", 24, Campus.NAVY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.reparent(header)
	back.text = "‹ Menu"
	back.custom_minimum_size.x = 94
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.add_theme_font_size_override("font_size", 21)
	back.add_theme_stylebox_override("normal", _style(Color("#dce9da")))
	var inventory: Dictionary = game.get("Inventory", {})
	if inventory.is_empty():
		var line := ColorRect.new()
		line.color = Color("#d6cbb2")
		line.custom_minimum_size.y = 2
		page.add_child(line)
		var slot := TextureRect.new()
		slot.texture = preload("res://empty-hand.svg")
		slot.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		page.add_child(slot)
		_label(page, "Empty", 27, Campus.NAVY)
		_label(page, "No items or cards yet.\nYour pickups will appear here.", 20, Campus.NAVY)
	else:
		var list := ScrollContainer.new()
		list.follow_focus = true
		list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		list.custom_minimum_size.y = 206
		page.add_child(list)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(rows)
		var modes: Dictionary = game.get("InventoryModes", {})
		var items := inventory.keys()
		items.sort()
		# Group items, public passives and private usable cards.
		for mode in ["", "passive", "usable"]:
			for item in items:
				if modes.get(item, "") == mode:
					_inventory_slot(list, rows, game, item, mode)
	if int(game.Actor) == int(game.Active):
		var reserved: String = game.get("ReservedAction", "")
		var allowance := "Action card used this turn" if game.get("ActionCardUsed", false) else "Action card use left this turn · 1"
		_label(page, "Reserved · " + reserved if reserved != "" else allowance, 20, DARK)


const ACTION_ART := {
	"action-bantu-junior": preload("res://bantu-junior.svg"),
	"action-pelajar-contoh": preload("res://pelajar-contoh.svg"),
	"action-wakil-sekolah": preload("res://wakil-sekolah.svg"),
	"action-kantoi-tidur": preload("res://kantoi-tidur.svg"),
	"action-ponteng-prep": preload("res://ponteng-prep.svg"),
	"action-kantoi-bawa-phone": preload("res://kantoi-bawa-phone.svg"),
	"action-anugerah-pengetua": preload("res://anugerah-pengetua.svg"),
	"action-kebanggaan-sekolah": preload("res://kebanggaan-sekolah.svg"),
	"action-kes-disiplin-berat": preload("res://kes-disiplin-berat.svg"),
	"action-skandal-satu-sekolah": preload("res://skandal-satu-sekolah.svg"),
	"action-workout-petang": preload("res://workout-petang.svg"),
	"action-study-sampai-malam": preload("res://study-sampai-malam.svg"),
	"action-kem-motivasi": preload("res://kem-motivasi.svg"),
	"action-pilih-aktiviti-kokurikulum": preload("res://pilih-aktiviti-kokurikulum.svg"),
	"action-kad-kebal": preload("res://kad-kebal.svg"),
	"action-surat-doktor": preload("res://surat-doktor.svg"),
	"action-geng-dorm": preload("res://geng-dorm.svg"),
	"action-nama-baik": preload("res://nama-baik.svg"),
	"action-hak-istimewa": preload("res://hak-istimewa.svg"),
	"action-energy-drink": preload("res://energy-drink.svg"),
	"action-nota-bocor": preload("res://nota-bocor.svg"),
	"action-cuti-kecemasan": preload("res://cuti-kecemasan.svg"),
	"action-tukar-dorm": preload("res://tukar-dorm.svg"),
	"action-ajak-sparring": preload("res://ajak-sparring.svg"),
	"action-kawasan-larangan": preload("res://kawasan-larangan.svg"),
	"action-kunci-pendua": preload("res://kunci-pendua.svg"),
	"action-peta-sekolah": preload("res://peta-sekolah.svg"),
	"action-slow-and-steady": preload("res://slow-and-steady.svg"),
	"action-kasut-sukan": preload("res://kasut-sukan.svg"),
	"action-beg-berat": preload("res://beg-berat.svg"),
	"action-double-ticket": preload("res://double-ticket.svg"),
	"action-semangat-membara": preload("res://semangat-membara.svg"),
	"action-bendera-putih": preload("res://bendera-putih.svg"),
	"action-second-chance": preload("res://second-chance.svg"),
	"action-langkah-terancang": preload("res://langkah-terancang.svg"),
	"action-sabotaj": preload("res://sabotaj.svg"),
	"action-copy-homework": preload("res://copy-homework.svg"),
	"action-walkie-talkie": preload("res://walkie-talkie.svg"),
	"action-surat-rayuan": preload("res://surat-rayuan.svg"),
	"action-buang-sial": preload("res://buang-sial.svg"),
	"action-peluang-kedua": preload("res://peluang-kedua.svg"),
	"action-nasib-berganda": preload("res://nasib-berganda.svg"),
	"action-senior-backup": preload("res://senior-backup.svg"),
	"action-kabel-kuat": preload("res://kabel-kuat.svg"),
	"action-surat-kebenaran": preload("res://surat-kebenaran.svg"),
	"action-sijil-penyertaan": preload("res://sijil-penyertaan.svg"),
}

const INVENTORY_ICONS := {
	"date-invitation": preload("res://selected.svg"), "confession": preload("res://commitment.svg"),
	"pensil": preload("res://pensil.svg"), "bola": preload("res://ball.svg"),
	"buku-nota": preload("res://buku-nota.svg"), "nasi-goreng": preload("res://nasi-goreng.svg"),
	"summon-kamal": preload("res://summon-kamal.svg"), "passive": preload("res://passive.svg"),
	"usable": preload("res://usable.svg"), "instant": preload("res://instant.svg")
}


const TARGET_CARDS := {
	"action-walkie-talkie": ["Private snapshot of usable cards", "Inspect"],
	"action-copy-homework": ["Copy one public effect", "Copy"],
	"action-sabotaj": ["Remove one public effect", "Sabotage"],
	"action-tukar-dorm": ["Swap board positions", "Swap"],
	"action-ajak-sparring": ["Spar for 50 reputation", "Spar"]
}


func _target_picker(game: Dictionary, item: String, title: String, origin: Button) -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	screen.add_child(page)
	page.hide()
	pages[item] = page
	var header := HBoxContainer.new()
	page.add_child(header)
	var icon := TextureRect.new()
	icon.texture = INVENTORY_ICONS.usable
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(icon)
	var heading := _label(header, title, 24, Campus.NAVY)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var back := _button("‹ Back", func():
		_section("Inventory")
		origin.grab_focus()
	, header)
	_style_command(back)
	back.custom_minimum_size.x = 94
	back.add_theme_font_size_override("font_size", 21)
	back.add_theme_stylebox_override("normal", _style(Color("#dce9da")))
	_label(page, TARGET_CARDS[item][0], 18, Campus.NAVY)
	var list := ScrollContainer.new()
	list.custom_minimum_size.y = 198
	list.follow_focus = true
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(list)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 0)
	list.add_child(rows)
	for action in game.Actions:
		if not action.ID.begins_with("basic:" + item.trim_prefix("action-") + ":"):
			continue
		var seat := int(action.ID.get_slice(":", 2))
		var pick := _button("", _command.bind(action.ID, version), rows)
		pick.accessibility_name = action.Label
		_style_command(pick)
		pick.add_theme_stylebox_override("normal", _style(Color("#eee5cc")))
		pick.add_theme_stylebox_override("pressed", _style(Color("#88c9af")))
		var row := HBoxContainer.new()
		pick.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 12
		row.offset_right = -6
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 14)
		var mark := _seat_mark(seat)
		mark.custom_minimum_size.x = 36
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(mark)
		var caption: String = game.Players[seat].Name
		var effect: String = action.ID.get_slice(":", 3)
		if effect.begins_with("property-"):
			var source := int(effect.trim_prefix("property-"))
			caption += " · " + game.Locations[source].Name
			if action.ID.get_slice_count(":") == 5:
				caption += " to " + game.Locations[int(action.ID.get_slice(":", 4))].Name
		elif not effect.is_empty():
			var effect_name: String = action.Label.trim_prefix("Copy ").trim_prefix("Sabotage ").trim_prefix(caption + "'s ")
			caption += "\n" + effect_name
		var player := _label(row, caption, 23 if effect.is_empty() else 19, Campus.NAVY)
		player.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		player.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		player.minimum_size_changed.connect(func(): pick.custom_minimum_size.y = maxf(66, player.get_combined_minimum_size().y + 6))
		var inspect := _label(row, TARGET_CARDS[item][1], 21, Color.WHITE)
		inspect.custom_minimum_size.x = 126
		inspect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inspect.add_theme_stylebox_override("normal", _style(Color("#00695f")))
	_label(page, "Uses 1 copy and this turn’s Action", 18, DARK)


func _inventory_slot(list: ScrollContainer, rows: VBoxContainer, game: Dictionary, item: String, mode: String) -> void:
	var item_name: String = game.get("InventoryNames", {}).get(item, item.replace("-", " ").capitalize())
	var kind := "Item"
	if mode == "passive":
		kind = "Passive · Public"
	elif mode == "usable":
		kind = "Usable · Private"
	elif item in ["date-invitation", "confession"]:
		kind = "Romantic · Private"
	var details := VBoxContainer.new()
	var button := _button("", func():
		if item in TARGET_CARDS and pages.has(item):
			_section(item)
			return
		details.visible = not details.visible
		if details.visible:
			# Let wrapped descriptions and command buttons settle before scrolling.
			await get_tree().process_frame
			await get_tree().process_frame
			if is_instance_valid(list) and details.visible:
				list.ensure_control_visible(details)
	, rows)
	_style_command(button)
	button.add_theme_stylebox_override("normal", _style(Color("#eee5cc")))
	button.add_theme_stylebox_override("pressed", _style(Color("#88c9af")))
	var row := HBoxContainer.new()
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -8
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = INVENTORY_ICONS.get(mode if mode != "" else item, preload("res://empty-hand.svg"))
	icon.custom_minimum_size.x = 50
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	_label(words, item_name, 21, Campus.NAVY).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label(words, kind, 18, DARK).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var quantity := _label(row, "×%d" % game.Inventory[item], 21)
	quantity.autowrap_mode = TextServer.AUTOWRAP_OFF
	quantity.custom_minimum_size.x = 62
	quantity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quantity.add_theme_stylebox_override("normal", _style(Color("#24594f")))
	words.minimum_size_changed.connect(func(): button.custom_minimum_size.y = maxf(66, words.get_combined_minimum_size().y + 6))
	rows.add_child(details)
	details.hide()
	var description: String = game.get("InventoryDescriptions", {}).get(item, "")
	if item in ["date-invitation", "confession"]:
		var available := false
		var reasons := PackedStringArray()
		for heroine in (game.Heroines if game.Heroines else []):
			var id: String = "romance:" + item + ":" + heroine.ID
			var reason: String = heroine.DateReason if item == "date-invitation" else heroine.ConfessionReason
			if pages.has(id):
				available = true
				reason = "Ready in Actions"
			elif reason.is_empty():
				reason = "Unavailable now"
			elif item == "confession" and int(heroine.Partner) == int(game.Actor):
				var config: Dictionary = heroine.Config
				var me: Dictionary = game.Players[int(game.Actor)]
				reason += "\n" + _confession_stats(config, me)
			reasons.append("%s · %s" % [heroine.Config.Name, reason])
		var status := HBoxContainer.new()
		details.add_child(status)
		var badge := TextureRect.new()
		badge.texture = preload("res://commitment.svg") if available else preload("res://locked-heart.svg")
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.custom_minimum_size.x = 42
		status.add_child(badge)
		_label(status, "%s · %s" % [item_name, "Ready" if available else "Unavailable"], 19, DARK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description = "Your location or end phase\n" + "\n".join(reasons)
	elif description == "":
		description = "%s · %d in your private inventory" % [item_name, game.Inventory[item]]
	_label(details, description, 18, Campus.NAVY).add_theme_constant_override("line_spacing", 0)
	if mode == "usable" and game.Actions:
		for action in game.Actions:
			if item in TARGET_CARDS and action.ID.begins_with("basic:" + item.trim_prefix("action-") + ":"):
				_target_picker(game, item, item_name, button)
				break
			if action.ID == "basic:" + item.trim_prefix("action-"):
				var use := _button(action.Label, _command.bind(action.ID, version), details)
				_style_command(use)
				use.add_theme_stylebox_override("normal", _style(MINT))


# The Global event exposes the route to everyone. Only PrivateDetail names the card.
func _transfer_stream(parent: Control, source: int, recipient: int) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	for seat in [source, recipient]:
		var mark := _seat_mark(seat)
		mark.custom_minimum_size = Vector2(42, 48)
		row.add_child(mark)
	var stream := Control.new()
	stream.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stream)
	row.move_child(stream, 1)
	stream.draw.connect(func():
		var t := float(stream.get_meta("progress", 0.0))
		var tip := Vector2(stream.size.x - 12, 24)
		stream.draw_line(Vector2(8, 24), tip, DARK, 3, true)
		stream.draw_polyline([tip - Vector2(10, 9), tip, tip + Vector2(-10, 9)], DARK, 3, true)
		for i in range(3, -1, -1):
			var u := clampf(t - i * 0.08, 0, 1)
			var pos := Vector2(4 + u * (tip.x - 66), 4 - sin(PI * u) * 6)
			stream.draw_texture_rect(INVENTORY_ICONS.usable, Rect2(pos, Vector2(40, 40)), false, Color(1, 1, 1, 1.0 if i == 0 else 0.36 * (1.0 - t))))
	var tween := stream.create_tween()
	tween.tween_method(func(t: float):
		stream.set_meta("progress", t)
		stream.queue_redraw(), 0.0, 1.0, 1.1)


func _property_notice(message: String) -> void:
	var label := _label(tray, message, 19)
	label.add_theme_stylebox_override("normal", _style(DARK))
	label.position = Vector2(54, 405)
	label.size = Vector2(432, 46)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.draw.connect(func():
		var t := float(label.get_meta("progress", 0.0))
		for i in 12:
			label.draw_circle(Vector2(18 + 36 * i, -t * (12 + i % 3 * 10)), (1 - t) * 4, CREAM))
	var motion := label.create_tween()
	motion.tween_method(func(t: float):
		label.set_meta("progress", t)
		label.queue_redraw(), 0.0, 1.0, 0.75)
	motion.tween_interval(1.25)
	motion.tween_property(label, "modulate:a", 0.0, 0.2)
	motion.tween_callback(label.queue_free)


func _buff_name(game: Dictionary, id: String) -> String:
	for heroine in game.get("Heroines", []):
		if heroine.ID == id:
			return heroine.Config.Name
	return id.capitalize()


func _perk_line(parent: Control, id: String, message: String, compact := false) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	Art.picture(row, Art.texture(id, "chibi" if compact else "portrait"), Vector2(42, 52 if compact else 42))
	var label := _label(row, message, 18, DARK)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _roll_notes(game: Dictionary) -> Array[Dictionary]:
	var roll: Dictionary = game.Roll
	var notes: Array[Dictionary] = []
	if game.Phase in ["roll", "inspection"] or not roll.get("Throws"):
		return notes
	if roll.get("SuratDoktor", "") != "":
		notes.append({"id": "", "text": "−1 %s  ·  Discipline blocked" % roll.SuratDoktor})
		notes.append({"id": "", "text": "Third double counts toward movement"})
	var bonus := int(roll.get("HoneyExtraThrow", 0))
	var earned := int(roll.get("HoneyReputation", 0))
	if bonus or earned:
		var rewards := PackedStringArray()
		if bonus:
			rewards.append("%s gave an extra throw" % _roll_pair(roll.Throws[bonus - 2], false))
		if earned:
			rewards.append("+%d rep from doubles" % earned)
		notes.append({"id": "honey", "text": "%s  ·  %s" % [_buff_name(game, "honey"), "\n".join(rewards)]})
	var natural := _roll_pair(roll.Throws.back(), roll.SingleDie)
	var final_pair := _roll_pair(roll.Final, roll.SingleDie)
	if game.Phase == "adjust":
		notes.append({"id": "yaz", "text": "%s  ·  Natural %s" % [_buff_name(game, "yaz"), natural]})
	elif final_pair != natural:
		notes.append({"id": "yaz", "text": "Natural %s  ·  %s set %s" % [natural, _buff_name(game, "yaz"), final_pair]})
	return notes


# The drawer survives a new projection. Its board controls do not.
func _watch_drawer(control: Control, update: Callable) -> void:
	scroll.visibility_changed.connect(update)
	control.tree_exiting.connect(scroll.visibility_changed.disconnect.bind(update), CONNECT_ONE_SHOT)


func _roll_note_panel(plate: Panel) -> VBoxContainer:
	var note := _float(plate, Rect2(-35, 100, 380, 0), CREAM)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.visible = not scroll.visible
	_watch_drawer(note, func(): note.visible = not scroll.visible)
	plate.resized.connect(func(): note.position.y = plate.size.y + 14)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.size.x = note.size.x - 4
	note.add_child(lines)
	note.minimum_size_changed.connect(func(): note.size.y = note.get_combined_minimum_size().y)
	return lines


func _movement_feedback(plate: Panel, game: Dictionary, animate: bool) -> void:
	var roll: Dictionary = game.Roll
	var messages := _roll_notes(game)
	if messages.is_empty() and not (roll.Jailed and game.Phase == "end"):
		return
	var lines := _roll_note_panel(plate)
	if roll.Jailed:
		var player: Dictionary = game.Players[int(game.Active)]
		_discipline_feedback(lines, player, game.Locations[int(player.Position)], animate)
	elif roll.has("SuratDoktor"):
		var art := Control.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.custom_minimum_size.y = 58
		lines.add_child(art)
		art.draw.connect(func():
			var c := art.size / 2
			art.draw_texture_rect(INVENTORY_ICONS.passive, Rect2(c - Vector2(22, 22), Vector2(44, 44)), false)
			art.draw_arc(c, 32, PI - 0.88, PI + 0.88, 18, Color("#00695f"), 4, true))
		if animate:
			art.modulate.a = 0
			art.create_tween().tween_property(art, "modulate:a", 1.0, 0.25)
	for message in messages:
		if message.id:
			_perk_line(lines, message.id, message.text, true)
		else:
			_label(lines, message.text, 19, DARK)
	if game.Phase == "adjust":
		_label(lines, "Keep the roll or adjust one die", 18, Campus.NAVY)


func _discipline_feedback(lines: VBoxContainer, player: Dictionary, space: Dictionary, animate: bool) -> void:
	lines.custom_minimum_size.y = 155
	lines.add_theme_constant_override("separation", 1)
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.custom_minimum_size.y = 65
	lines.add_child(art)
	var warning := Color("#873829")
	_label(lines, "Movement canceled", 22, Campus.NAVY)
	var where := "%s sent to %s" if space.ID == "bilik-disiplin" else "%s stays at %s"
	_label(lines, where % [player.Name, space.Name], 19, Campus.NAVY)
	_label(lines, "No movement or Gate reward", 18, warning)
	art.draw.connect(func():
		var t := float(art.get_meta("progress", 1.0))
		var c := art.size / 2
		var impact := sin(PI * t)
		var red := Color("#ba503b")
		art.draw_set_transform(c + Vector2(-23 - 64 * maxf(0, 1 - t * 3) + 8 * impact, 0))
		art.draw_rect(Rect2(-42, -6, 26, 12), DARK)
		art.draw_colored_polygon([Vector2(-17, -15), Vector2(0, 0), Vector2(-17, 15)], DARK)
		art.draw_set_transform(c + Vector2(27, 0))
		art.draw_colored_polygon([Vector2(-20, -16), Vector2(0, -21), Vector2(20, -16), Vector2(15, 7), Vector2(0, 23), Vector2(-15, 7)], red)
		art.draw_line(Vector2(0, -11), Vector2(0, 3), CREAM, 5)
		art.draw_circle(Vector2(0, 10), 3, CREAM)
		if t >= 0.3:
			art.draw_set_transform(c, 0, Vector2.ONE * (1 + impact * 0.32))
			art.draw_polyline([Vector2(-7, -21), Vector2(-17, -2), Vector2(-6, -4), Vector2(-16, 22)], red, 4, true))
	if animate:
		art.set_meta("progress", 0.0)
		art.create_tween().tween_method(func(t: float):
			art.set_meta("progress", t)
			art.queue_redraw(), 0.0, 1.0, 0.8)


func _target_feedback(game: Dictionary) -> void:
	var result: Dictionary = game.TargetResult
	if game.has("FightResult") and result.Kind == "ajak-sparring":
		var fight: Dictionary = game.FightResult
		var payer := int(fight.Defender if fight.AttackerWon else fight.Attacker)
		var badge := _float(tray, Rect2(192, 292, 156, 44), CREAM)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var loss := _label(badge, "P%d  -%d rep" % [payer + 1, fight.Payment], 20, Color("#982936"))
		var pulse := loss.create_tween().set_loops(2)
		pulse.tween_property(loss, "modulate", Color("#fa9696"), 0.24)
		pulse.tween_property(loss, "modulate", Color.WHITE, 0.24)
		pulse.finished.connect(badge.queue_free)
		return
	var blocked: bool = result.Blocker != ""
	var source := int(result.Source)
	var target := int(result.Target)
	var route := "P%d to P%d" % [source + 1, target + 1]
	var cost := "P%d −1 %s" % [source + 1, result.Card]
	var outcome: String = result.Card
	if blocked:
		outcome = "Blocked · " + result.Card
		if result.Kind == "draw":
			route = "P%d" % [target + 1]
			cost = ""
		else:
			cost += "  ·  "
		cost += "P%d −1 %s" % [target + 1, result.Blocker]
	elif result.Kind == "copy-homework":
		route = "P%d to P%d" % [target + 1, source + 1]
		outcome = "Copied · " + result.Effect
	elif result.Kind == "sabotaj":
		outcome = "Removed · " + result.Effect
	var note := _float(tray, Rect2(80, 310, 380, 140), CREAM)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(lines)
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.custom_minimum_size.y = 62
	lines.add_child(art)
	_label(lines, route + "   " + outcome, 21, Campus.NAVY)
	_label(lines, cost, 18, DARK)
	art.draw.connect(func():
		var t := float(art.get_meta("progress", 0.0))
		var c := art.size / 2
		var icon: Texture2D = INVENTORY_ICONS.passive
		if blocked:
			var hit := minf(t * 2.0, 1.0)
			var recoil := maxf(t * 2.0 - 1.0, 0.0)
			var start := c + Vector2(-144 + 84 * hit - recoil * 40, -23)
			art.draw_texture_rect(INVENTORY_ICONS.usable, Rect2(start, Vector2(46, 46)), false, Color(1, 1, 1, 1 - recoil))
			art.draw_texture_rect(icon, Rect2(c + Vector2(-18, -28), Vector2(56, 56)), false)
			if recoil > 0:
				art.draw_arc(c + Vector2(10, 0), 30 + recoil * 18, PI - 0.78, PI + 0.78, 18, Color("#00695f"), 4, true)
		elif result.Kind == "copy-homework":
			for i in 2:
				var pos := c + Vector2(-26 + (i * 2 - 1) * 62 * t, -26)
				art.draw_texture_rect(icon, Rect2(pos, Vector2(52, 52)), false)
				art.draw_arc(pos + Vector2(26, 26), 25, TAU * t, TAU * t + PI * 1.45, 24, Color("#00695f"), 3, true)
		elif result.Kind == "sabotaj":
			for i in 2:
				var pos := c + Vector2((i - 1) * 26 + (i * 2 - 1) * 29 * t, -26)
				art.draw_texture_rect_region(icon, Rect2(pos, Vector2(26, 52)), Rect2(i * 25, 0, 25, 50))
			art.draw_polyline([c + Vector2(7, -22), c + Vector2(-7, 2), c + Vector2(7, -2), c + Vector2(-7, 22)], Color("#9d402e"), 4, true)
		else:
			art.draw_texture_rect(INVENTORY_ICONS.usable, Rect2(c - Vector2(26, 26), Vector2(52, 52)), false)
		if not blocked and result.Kind in ["copy-homework", "sabotaj"]:
			for i in 10:
				var angle := TAU * i / 10
				var p := c + Vector2(cos(angle) * 124, sin(angle) * 23) * (0.4 + t * 0.6)
				art.draw_circle(p, 4.0 - t * 3.5, Color("#965540") if result.Kind == "sabotaj" else Color("#00695f")))
	var motion := note.create_tween()
	motion.tween_method(func(t: float):
		art.set_meta("progress", t)
		art.queue_redraw(), 0.0, 1.0, 0.95)
	motion.tween_interval(1.85)
	motion.tween_property(note, "modulate:a", 0.0, 0.2)
	motion.tween_callback(note.queue_free)


# Compare adjacent owner views only. A decrease can also be a transfer.
func _inventory_feedback(game: Dictionary) -> void:
	var held: Dictionary = game.get("Inventory", {})
	var ids := last_roll_inventory.duplicate()
	ids.merge(held)
	var changes: Array[String] = []
	for item in ids:
		if int(held.get(item, 0)) != int(last_roll_inventory.get(item, 0)):
			changes.append(item)
	if changes.is_empty():
		return
	changes.sort()
	var date: bool = changes.size() == 2 and changes.has("date-invitation") and game.get("EncounterResult", {}).get("Mode") == "romantic"
	var id := "date-invitation" if date else changes[0]
	var delta := int(held.get(id, 0)) - int(last_roll_inventory.get(id, 0))
	var mode: String = game.get("InventoryModes", {}).get(id, last_inventory_modes.get(id, ""))
	var caption: String = game.get("InventoryNames", {}).get(id, last_inventory_names.get(id, id.replace("-", " ").capitalize()))
	var message := "%+d %s" % [delta, caption]
	if date:
		var item: String = changes[1] if changes[0] == id else changes[0]
		message += " · -%d %s" % [int(last_roll_inventory.get(item, 0)) - int(held.get(item, 0)), item.capitalize()]
	elif changes.size() > 1:
		message += "  ·  %d more" % (changes.size() - 1)
	var strip := Control.new()
	tray.add_child(strip)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(35, 777 if field.size.y >= 900 else 618)
	strip.size = Vector2(470, 46)
	var text := _label(strip, message, 19, CREAM)
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var paper := _style(DARK)
	paper.content_margin_left = 102
	text.add_theme_stylebox_override("normal", paper)
	text.size = strip.size
	var texture: Texture2D = INVENTORY_ICONS.get(mode if mode != "" else id, preload("res://satchel.svg"))
	strip.draw.connect(func():
		var t := float(strip.get_meta("progress", 0.0))
		if delta > 0:
			for i in range(3, -1, -1):
				var u := clampf(t - i * 0.09, 0, 1)
				var point := Vector2(4 + u * 51, 5 - sin(PI * u) * 14)
				var alpha := 1.0 if i == 0 else 0.35 * (1 - t)
				strip.draw_texture_rect(texture, Rect2(point, Vector2(36, 36)), false, Color(1, 1, 1, alpha))
		else:
			if id in ["date-invitation", "confession"]:
				strip.draw_texture_rect(preload("res://selected.svg"), Rect2(29, 5, 36, 36), false)
			else:
				strip.draw_rect(Rect2(32, 5, 30, 36), CREAM, false, 2)
			strip.draw_texture_rect(texture, Rect2(29, 5 - 8 * t, 36, 36), false, Color(1, 1, 1, 1 - t))
			if mode == "passive":
				for ray in 8:
					var direction := Vector2.RIGHT.rotated(ray * PI / 4)
					var origin := Vector2(47, 23) + direction * (18 + 9 * t)
					strip.draw_line(origin, origin + direction * (13 - 10 * t), MINT, 3, true))
	text.show_behind_parent = true
	var motion := strip.create_tween()
	motion.tween_method(func(value: float):
		strip.set_meta("progress", value)
		strip.queue_redraw(), 0.0, 1.0, 0.55)
	motion.tween_interval(0.95)
	motion.tween_property(strip, "modulate:a", 0.0, 0.2)
	motion.tween_callback(strip.queue_free)


func _fit_drawer() -> void:
	var zoom := 1.3 if field.size.x >= 1500 else 1.0
	if field.size.x >= 1210:
		# The side drawer is centered between the 540-unit board and the edge.
		var available := (field.size.x - 540) / 2 - 16
		zoom = minf(zoom, available / scroll.size.x)
	scroll.scale = Vector2.ONE * zoom


func _section(key: String) -> void:
	var romance := key.begins_with("romance:")
	if key == "Details" and pages.has(key):
		var header: Node = pages[key].get_child(0)
		var back: Button = header.get_child(0) if header is HBoxContainer else header
		back.text = "‹ Back" if card_inspecting else ("‹ Menu" if card_frame else "‹  Menu   ·   Details")
	notebook.visible = key == "Details"
	var height := 235 if key == "Actions" and card_frame else (158 if key == "Actions" and pages.has(key) and pages[key].has_meta("location_plate") else 122)
	var property_sheet: bool = key == "Actions" and pages.has(key) and pages[key].has_meta("property_sheet")
	var inventory_sheet := property_sheet or key == "Inventory" or key in TARGET_CARDS
	column.custom_minimum_size.x = 358 if inventory_sheet else 306
	var half_width := 195 if inventory_sheet else 166
	if key == "Actions" and pages[key].has_meta("partners") and not property_sheet:
		height = clampi(pages[key].get_child_count() * 35 + 12, 122, 199)
	if key in ["Calendar", "History", "Room"]:
		height = 204
		half_width = 192
		column.custom_minimum_size.x = 350
	if notebook.visible:
		height = 215
		half_width = 219
		column.custom_minimum_size.x = 406
	if romance or (key == "Actions" and card_frame and prompt_heroine != ""):
		height = 237
		half_width = 208
		column.custom_minimum_size.x = 384
	var center := (scroll.offset_left + scroll.offset_right) / 2
	scroll.offset_left = center - half_width
	scroll.offset_right = center + half_width
	scroll.pivot_offset.x = half_width
	_fit_drawer()
	if inventory_sheet:
		height = 174 if property_sheet else 171
		if property_sheet and pages[key].has_meta("fight_sheet"):
			height = pages[key].get_meta("fight_sheet")
	elif key.is_empty() and categories.get_child_count() > 6:
		height = 148
	scroll.offset_top = -height
	scroll.offset_bottom = height
	scroll.pivot_offset.y = height
	var card := romance or (key == "Actions" and card_frame)
	var cover := _style(CREAM if card else Color("#426554f5"))
	if card:
		cover.set_border_width_all(4)
		cover.border_color = Color("#00695f")
		cover.shadow_color = Color("#173b3080")
		cover.shadow_size = 4
		cover.shadow_offset = Vector2(0, 3)
	if inventory_sheet:
		cover = _style(Color("#fff7e5"))
		cover.set_border_width_all(3)
		cover.set_corner_radius_all(22)
		cover.set_content_margin_all(12)
		cover.border_color = Color("#174b42")
		cover.border_width_bottom = 7
		cover.shadow_color = Color("#21392e55")
		cover.shadow_size = 3
		cover.shadow_offset = Vector2(0, 4)
	if notebook.visible:
		cover.bg_color = Color.TRANSPARENT
		cover.content_margin_top = 0
		cover.content_margin_bottom = 0
	scroll.add_theme_stylebox_override("panel", cover)
	categories.visible = key.is_empty()
	for section in pages:
		pages[section].visible = section == key
	scroll.scroll_vertical = 0
	var target: Control = categories if key.is_empty() else pages[key]
	var first: Control = target.get_child(0)
	if first is HBoxContainer:
		first = first.get_child(-1 if inventory_sheet else 0)
	first.grab_focus()


func _category(key: String) -> VBoxContainer:
	if pages.has(key):
		return pages[key]
	var entry := _button(key, _section.bind(key), categories)
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_command(entry)
	var page := VBoxContainer.new()
	screen.add_child(page)
	page.hide()
	pages[key] = page
	var header: Control = page
	if key in ["Actions", "Details"] and card_frame:
		var row := HBoxContainer.new()
		page.add_child(row)
		header = row
	var back := _button("‹ Back" if key in ["Actions", "Details"] and card_frame else "‹  Menu   ·   " + key, func():
		if key == "Details" and card_inspecting:
			card_inspecting = false
			_section(card_inspect_button.get_meta("return_page", "Actions"))
			card_inspect_button.grab_focus()
		else:
			_section("")
			entry.grab_focus(), header)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if key == "Calendar":
		back.icon = preload("res://calendar.svg")
		back.expand_icon = true
		back.add_theme_constant_override("icon_max_width", 30)
	if key == "History":
		entry.draw.connect(func():
			var p := Vector2(14, entry.size.y / 2)
			entry.draw_arc(p, 7, 0, TAU, 20, DARK, 2, true)
			entry.draw_polyline([p + Vector2(0, -4), p, p + Vector2(3, 2)], DARK, 2, true))
	_style_command(back)
	if key in ["Actions", "Details"] and card_frame:
		var card_tab := _button(card_category.capitalize(), func():
			card_inspecting = false
			_section("Actions")
			card_inspect_button.grab_focus(), header)
		card_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_command(card_tab)
		if key == "Actions":
			card_tab.add_theme_stylebox_override("normal", _style(MINT))
		var inspect_tab := _button("  Inspect", func():
			card_inspecting = true
			if card_category == "heroine" and prompt_heroine != "":
				for i in game_heroines.size():
					if str(game_heroines[i].ID) == prompt_heroine:
						_select_heroine(i, heroine_selector, heroine_entries)
						break
			_section("Details"), header)
		inspect_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inspect_tab.tooltip_text = "Open Details; return here"
		_style_command(inspect_tab)
		inspect_tab.add_theme_font_size_override("font_size", 15)
		inspect_tab.draw.connect(func():
			var p := Vector2(12, inspect_tab.size.y / 2 - 3)
			inspect_tab.draw_arc(p, 5, 0, TAU, 20, DARK, 2.0, true)
			inspect_tab.draw_line(p + Vector2(4, 4), p + Vector2(8, 8), DARK, 2.0, true))
		if key == "Actions":
			card_inspect_button = inspect_tab
		else:
			inspect_tab.add_theme_stylebox_override("normal", _style(MINT))

	return page


func _field(game: Dictionary, live_transition: bool) -> void:
	field = Control.new()
	add_child(field)
	move_child(field, scroll.get_index())
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Extend the grass into wide margins without stretching the school.
	var lawn := preload("res://field.png")
	field.draw.connect(func():
		var width := minf(field.size.x, 620)
		var margin := (field.size.x - width) / 2
		field.draw_texture_rect(lawn, Rect2(margin, 0, width, field.size.y), false)
		# Mirror the outer tree and grass strips only, keeping one chalk pitch.
		var strip := width * 0.2
		for side in [-1, 1]:
			var source := Rect2(0 if side < 0 else lawn.get_width() * 0.8, 0, lawn.get_width() * 0.2, lawn.get_height())
			for i in ceili(margin / strip):
				var x := margin - (i + 1) * strip if side < 0 else margin + width + i * strip
				var dest := Rect2(x, 0, -strip if i % 2 == 0 else strip, field.size.y)
				field.draw_texture_rect_region(lawn, dest, source))
	tray = Control.new()
	tray.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	field.add_child(tray)
	tray.custom_minimum_size = Vector2(540, 760)
	tray.set_anchors_preset(Control.PRESET_CENTER)
	tray.offset_left = -270
	tray.offset_right = 270
	tray.offset_top = -380
	tray.offset_bottom = 380
	var board_view := Control.new()
	tray.add_child(board_view)
	board_view.position = Vector2(0, 139)
	board_view.size = Vector2(540, 496)
	board_view.clip_contents = true
	board_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var presentation := game
	var incoming_roll: Dictionary = game.get("Roll", {})
	var incoming_throws: Array = incoming_roll.get("Throws", []) if incoming_roll.get("Throws") else []
	var incoming_signature := JSON.stringify([room, game.Active, incoming_throws]) if not incoming_throws.is_empty() else "no-roll"
	var rerolled := last_roll_phase == "first-throw" and bool(game.get("ActionCardUsed", false)) and not last_action_card_used
	var animate_roll := live_transition and last_roll_room == room and last_roll_seat == int(game.Active) and last_roll_signature != "" and (incoming_signature != last_roll_signature or (last_roll_phase == "roll" and str(game.Phase) not in ["roll", "inspection"]) or rerolled) and not incoming_throws.is_empty()
	var distance := int(incoming_roll.get("Distance", 0))
	var destination := int(game.Players[int(game.Active)].Position)
	var count: int = game.Locations.size()
	var forward := count > 0 and distance > 0 and last_roll_position >= 0 and (last_roll_position + distance) % count == destination
	var backward := count > 0 and distance > 0 and last_roll_position >= 0 and posmod(last_roll_position - distance, count) == destination
	var animate_travel := live_transition and last_roll_room == room and last_roll_seat == int(game.Active) and last_roll_phase in ["roll", "first-throw", "adjust", "movement"] and destination != last_roll_position and (forward != backward)
	# Only consecutive projections can establish an exchange or a relocation.
	var changed: Array = []
	if live_transition and last_roll_room == room and last_roll_seat == int(game.Active) and last_positions.size() == game.Players.size():
		for seat in game.Players.size():
			if int(last_positions[seat]) != int(game.Players[seat].Position):
				changed.append(seat)
	var exchange := changed.size() == 2 and int(game.Active) in changed and int(last_positions[changed[0]]) == int(game.Players[changed[1]].Position) and int(last_positions[changed[1]]) == int(game.Players[changed[0]].Position)
	if exchange:
		animate_travel = false
	var teleported := changed.size() == 1 and int(changed[0]) == int(game.Active) and bool(incoming_roll.get("Jailed", false)) and not last_roll_jailed
	var skipped := live_transition and last_roll_room == room and last_roll_seat == int(game.Active) and int(game.Actor) == int(game.Active) and changed.is_empty() and last_roll_phase == "roll" and str(game.Phase) == "end" and int(last_roll_inventory.get("action-cuti-kecemasan", 0)) > int(game.get("Inventory", {}).get("action-cuti-kecemasan", 0))
	if (animate_roll or animate_travel) and last_roll_position >= 0:
		presentation = game.duplicate(true)
		presentation.Players[int(game.Active)].Position = last_roll_position
	var campus := Campus.new(presentation)
	board_view.add_child(campus)
	campus.size = Vector2(540, 496)
	if live_transition and last_roll_room == room:
		campus.animate_status(last_status)
	# Compare consecutive server projections; never infer outcomes from a click.
	if live_transition and last_roll_room == room and last_owners.size() == count and last_reputations.size() == game.Players.size() and last_roll_seat >= 0:
		var old_seat := last_roll_seat
		var old_pos := last_roll_position
		var effect := ""
		var target := -1
		var amount := 0
		if old_pos >= 0 and old_pos < count and old_seat == int(game.Active) and last_roll_phase == "location" and str(game.Phase) == "end":
			var old_owner := int(last_owners[old_pos])
			if old_owner < 0 and int(game.Owners[old_pos]) == old_seat:
				effect = "conquer"
			elif old_owner >= 0 and old_owner != old_seat:
				amount = int(game.Players[old_owner].Reputation) - int(last_reputations[old_owner])
				if amount > 0 and int(game.Players[old_seat].Reputation) < int(last_reputations[old_seat]):
					effect = "pay"
					target = old_owner
		elif last_roll_phase == "end" and old_seat != int(game.Active):
			amount = int(game.Players[old_seat].Reputation) - int(last_reputations[old_seat])
			if amount > 0:
				effect = "income"
				target = old_seat
				for i in count:
					if int(game.Owners[i]) == old_seat:
						old_pos = i
						break
			campus.handoff_from = old_seat
			campus.handoff_to = int(game.Active)
		if game.get("DebtResult", {}).get("Kind") == "surrender":
			effect = "surrender"
			old_pos = int(game.DebtResult.Position)
			old_seat = int(game.DebtResult.Player)
		campus.fight_result = game.get("FightResult", game.get("BlockedFight", {}))
		if effect != "" or campus.handoff_from >= 0 or not campus.fight_result.is_empty():
			campus.property_effect = effect
			campus.effect_position = old_pos
			campus.effect_seat = old_seat
			campus.effect_target = target
			campus.effect_amount = amount
			var property_motion := create_tween().bind_node(campus)
			property_motion.tween_property(campus, "effect_progress", 1.0, 1.6)
			property_motion.tween_callback(func(): campus.property_effect = ""; campus.handoff_from = -1; campus.queue_redraw())
	if exchange:
		campus.exchange_seats = changed
		campus.exchange_from = [last_positions[changed[0]], last_positions[changed[1]]]
		var motion := create_tween().bind_node(campus)
		motion.tween_property(campus, "exchange_progress", 1.0, 0.8)
		motion.tween_callback(func(): campus.exchange_seats = []; campus.queue_redraw())
	elif teleported and not animate_roll:
		campus.teleport_seat = int(game.Active)
		var column_motion := create_tween().bind_node(campus)
		column_motion.tween_interval(0.8)
		column_motion.tween_callback(func(): campus.teleport_seat = -1; campus.queue_redraw())
	if skipped:
		var skip_label := Label.new()
		skip_label.text = "Movement skipped"
		skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skip_label.add_theme_font_size_override("font_size", 20)
		skip_label.add_theme_color_override("font_color", DARK)
		skip_label.add_theme_stylebox_override("normal", _style(CREAM))
		skip_label.position = Vector2(175, 240)
		skip_label.size = Vector2(190, 36)
		tray.add_child(skip_label)
		var skip_motion := create_tween().bind_node(skip_label)
		skip_motion.tween_interval(1.2)
		skip_motion.tween_callback(skip_label.queue_free)
	var focus := Button.new()
	tray.add_child(focus)
	focus.visible = not scroll.visible
	_watch_drawer(focus, func(): focus.visible = not scroll.visible)
	var settled := game.has("FightResult") or game.has("BlockedFight")
	if settled:
		_fight_receipt(game, campus, not incoming_throws.is_empty())
	elif game.Phase == "reconcile" or game.has("DebtResult"):
		_debt_receipt(game, campus, live_transition)
	elif game.has("EncounterResult") and not (animate_roll or animate_travel):
		_encounter_receipt(game, campus, live_transition)
	elif game.has("PropertyIncomeResult"):
		var income: Dictionary = game.PropertyIncomeResult
		var receipt := _float(tray, Rect2(100, 310, 340, 64), CREAM)
		_perk_line(receipt, "roze", "%s · Property Empire +%d" % [game.Players[int(income.Player)].Name, income.Amount], true)
		receipt.create_tween().tween_callback(receipt.queue_free).set_delay(2.5)
	var overview_focus := Vector2(402, 201)
		# Occupants near the upper-right corner can expand under the default control.
	for player in game.Players:
		if game.has("EncounterResult"):
			break
		if int(player.Position) >= 16 and int(player.Position) <= 23:
			if settled:
				overview_focus = Vector2(330, 503)
				break
			overview_focus = Vector2(330, 360)
			if bool(incoming_roll.get("Jailed", false)) or not _roll_notes(game).is_empty():
				overview_focus = Vector2(330, 480)
			break
	focus.position = overview_focus
	focus.size = Vector2(68, 68)
	focus.tooltip_text = "Zoom to active player or return to overview"
	var focus_style := _style(CREAM)
	focus_style.set_corner_radius_all(34)
	focus_style.set_border_width_all(2)
	focus_style.border_color = Color("#00695f")
	focus.add_theme_stylebox_override("normal", focus_style)
	focus.add_theme_stylebox_override("hover", focus_style)
	var focus_pressed := focus_style.duplicate()
	focus_pressed.bg_color = MINT
	focus.add_theme_stylebox_override("pressed", focus_pressed)
	var focus_outline := _style(Color.TRANSPARENT)
	focus_outline.set_corner_radius_all(34)
	focus_outline.set_border_width_all(4)
	focus_outline.border_color = Color("#56cbb7")
	focus.add_theme_stylebox_override("focus", focus_outline)
	focus.draw.connect(func():
		var center := focus.size / 2
		var ink := Color("#00695f")
		focus.draw_arc(center, 10, 0, TAU, 32, ink, 2, true)
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			focus.draw_line(center + direction * 11, center + direction * 17, ink, 2, true))
	focus.pressed.connect(func():
		if campus.scale.x == 1.0:
			focus.position = Vector2(402, 201)
			campus.scale = Vector2.ONE * 1.6
			var active_position := int(game.Players[int(game.Active)].Position)
			var point := campus._point(active_position) * campus.size / Vector2(540, 504)
			campus.position = board_view.size / 2 - point * campus.scale
		else:
			focus.position = overview_focus
			campus.scale = Vector2.ONE
			campus.position = Vector2.ZERO
		campus.queue_redraw())
	var names: Array[Label] = []
	for seat in game.Players.size():
		var x := [8, 86, 377, 455][seat] as int
		var chip := _float(tray, Rect2(x, 74, 77, 44), CREAM if seat != int(game.Active) else Campus.NAVY)
		if seat == int(game.Active):
			var active_face := chip.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			active_face.set_border_width_all(3)
			active_face.border_color = Color("#56cbb7")
			chip.add_theme_stylebox_override("panel", active_face)
		var group := HBoxContainer.new()
		chip.add_child(group)
		var emblem := _seat_mark(seat, true)
		emblem.custom_minimum_size.x = 18
		group.add_child(emblem)
		var tag := "You" if seat == int(game.Actor) else "P%d" % [seat + 1]
		var name_label := _label(group, "%s\n%s" % [tag, game.Players[seat].Name], 14, CREAM if seat == int(game.Active) else Campus.NAVY)
		name_label.max_lines_visible = 2
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if game.get("ArmedKeys") and seat < game.ArmedKeys.size() and game.ArmedKeys[seat]:
			chip.draw.connect(func():
				var center := Vector2(chip.size.x - 11, -5)
				chip.draw_circle(center, 14, Campus.NAVY)
				for side in [-1, 1]:
					var start := center + Vector2(side * 5, -6)
					var end := center + Vector2(-side * 7, 8)
					chip.draw_arc(start, 3.3, 0, TAU, 16, CREAM, 2.4, true)
					chip.draw_line(start.lerp(end, 0.2), end, CREAM, 2.6, true)
					chip.draw_line(end, end + Vector2(side * 3, 2), CREAM, 2.6, true))
		if live_transition and int(game.get("GlobalProgress", 0)) > last_global_announcement:
			var glow := chip.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			glow.shadow_color = Color("#72ffdd")
			chip.add_theme_stylebox_override("panel", glow)
			var wave := chip.create_tween()
			wave.tween_property(glow, "shadow_size", 13, 0.35)
			wave.tween_property(glow, "shadow_size", 0, 0.55)
		names.append(name_label)
	# Seat-directed effects must be outside the clipped board and follow the HUD.
	if campus.property_effect in ["pay", "income"] or campus.handoff_from >= 0:
		var overlay := Control.new()
		tray.add_child(overlay)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.draw.connect(func():
			var inverse := overlay.get_global_transform_with_canvas().affine_inverse()
			var progress := campus.effect_progress
			var fade := sin(PI * progress)
			if campus.handoff_from >= 0 and campus.handoff_to >= 0:
				var from_chip := names[campus.handoff_from].get_parent().get_parent() as Control
				var to_chip := names[campus.handoff_to].get_parent().get_parent() as Control
				var a: Vector2 = inverse * (from_chip.get_global_transform_with_canvas() * Vector2(from_chip.size.x / 2, 0))
				var b: Vector2 = inverse * (to_chip.get_global_transform_with_canvas() * Vector2(to_chip.size.x / 2, 0))
				var p := a.lerp(b, progress)
				overlay.draw_line(a, p, Color(0.1, 0.65, 0.54, 0.8 * fade), 4, true)
				overlay.draw_circle(p, 6, Color(0.1, 0.65, 0.54, fade))
			if campus.property_effect in ["pay", "income"] and campus.effect_target >= 0:
				var chip := names[campus.effect_target].get_parent().get_parent() as Control
				var target: Vector2 = inverse * (chip.get_global_transform_with_canvas() * Vector2(chip.size.x / 2, chip.size.y))
				var origin: Vector2 = inverse * (campus.get_global_transform_with_canvas() * (campus._point(campus.effect_position) * campus.size / Vector2(540, 504)))
				for n in 5:
					var t := clampf(progress * 1.5 - n * 0.1, 0.0, 1.0)
					var point := origin.lerp(target, t) + Vector2(0, -35 * sin(PI * t))
					overlay.draw_circle(point, 4, Color(1, 0.75, 0.18, fade))
				var badge := target + Vector2(0, 9)
				overlay.draw_rect(Rect2(badge + Vector2(-22, -9), Vector2(44, 20)), Color(0.12, 0.2, 0.25, fade))
				overlay.draw_string(ThemeDB.fallback_font, badge + Vector2(-22, 6), "+%d" % campus.effect_amount, HORIZONTAL_ALIGNMENT_CENTER, 44, 16, Color(1, 0.94, 0.67, fade)))
		campus.draw.connect(func(): overlay.queue_redraw())
	if last_active_seat != int(game.Active):
		last_active_seat = int(game.Active)
		var active_chip := names[last_active_seat].get_parent().get_parent() as Control
		active_chip.modulate = Color(0.72, 1.0, 0.91)
		create_tween().tween_property(active_chip, "modulate", Color.WHITE, 0.25)
	var active_chip := names[int(game.Active)].get_parent().get_parent() as Control
	active_chip.draw.connect(func():
		var p := Vector2(active_chip.size.x / 2, active_chip.size.y)
		var pointer := PackedVector2Array([p + Vector2(-7, 0), p + Vector2(7, 0), p + Vector2(0, 9)])
		active_chip.draw_colored_polygon(pointer, Color("#b4fff0"))
		active_chip.draw_polyline(PackedVector2Array([pointer[0], pointer[2], pointer[1]]), Campus.NAVY, 2, true))
	var active: Dictionary = game.Players[int(game.Active)]
	var turn := _ink(Rect2(163, 72, 214, 27), "%s’s turn" % active.Name, 21)
	var round_text := "Round %d" % game.Round
	round_text += "  ·  Global %d/%d" % [game.GlobalProgress, game.GlobalTotal]
	var progress := _ink(Rect2(163, 99, 214, 22), round_text, 15)
	var next: Label
	if int(game.get("NextScheduledOrder", 0)) > 0:
		next = _ink(Rect2(10, 121, 520, 22), "Next %d · %s" % [game.NextScheduledOrder, game.NextScheduledGlobal], 15)
	var me: Dictionary = game.Players[int(game.Actor)]
	var location: String = game.Locations[int(me.Position)].Name
	var shown_rep := int(me.Reputation)
	if (animate_roll or animate_travel) and int(game.Actor) == int(game.Active) and last_roll_reputation >= 0:
		shown_rep = last_roll_reputation
		location = game.Locations[last_roll_position].Name
	var balance := _ink(Rect2(35, 628, 470, 31), "You  •  %d usable rep  •  %s  •  %s" % [shown_rep, location, me.Name], 16)
	balance.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	balance.autowrap_mode = TextServer.AUTOWRAP_OFF
	var paper := _style(CREAM)
	paper.set_content_margin_all(1)
	paper.set_corner_radius_all(15)
	balance.add_theme_stylebox_override("normal", paper)
	balance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var roll := incoming_roll
	var throws := incoming_throws
	var signature := incoming_signature
	var result_plate: Panel
	var fixed_settled := [false]
	var request_choices: Callable = _choices
	if not throws.is_empty() or animate_travel:
		var dice: Array = roll.get("Final", throws.back()) if not throws.is_empty() else []
		var single := bool(roll.get("SingleDie", false))
		var plate := Panel.new()
		result_plate = plate
		tray.add_child(plate)
		plate.position = Vector2(115, 210)
		plate.size = Vector2(280, 86)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var face := _style(Color("#f7edd2"))
		face.set_corner_radius_all(12)
		face.set_border_width_all(2)
		face.border_color = Color("#bba577")
		face.shadow_color = Color("#866f4f")
		face.shadow_offset = Vector2(0, 4)
		face.shadow_size = 2
		plate.add_theme_stylebox_override("panel", face)
		var dice_controls: Array[Control] = []
		for index in (1 if single and not dice.is_empty() else mini(2, dice.size())):
			var die := Control.new()
			dice_controls.append(die)
			plate.add_child(die)
			die.position = Vector2(12 + index * 67, 12)
			die.size = Vector2(60, 60)
			die.set_meta("value", int(throws[0][index] if animate_roll else dice[index]))
			die.draw.connect(func():
				var value := int(die.get_meta("value"))
				var box := StyleBoxFlat.new()
				box.bg_color = Color("#fffbee")
				box.set_corner_radius_all(9)
				box.set_border_width_all(2)
				box.border_color = Color("#c3ac80")
				die.draw_style_box(box, Rect2(Vector2.ZERO, die.size))
				var points := []
				if value % 2 == 1:
					points.append(Vector2(30, 30))
				if value >= 2:
					points.append_array([Vector2(15, 15), Vector2(45, 45)])
				if value >= 4:
					points.append_array([Vector2(45, 15), Vector2(15, 45)])
				if value == 6:
					points.append_array([Vector2(15, 30), Vector2(45, 30)])
				for point in points:
					die.draw_circle(point, 4, Color("#285d50")))
		var previous: bool = game.Phase in ["roll", "inspection"]
		var caption_text := "Choose" if game.Phase == "first-throw" else ("Last %d" if previous else "Total %d") % int(roll.get("Distance", 0))
		if roll.Jailed and previous:
			caption_text = "Last · jailed"
		var discipline: bool = bool(roll.get("Jailed", false)) and game.Phase == "end"
		if discipline:
			caption_text = "3rd double"
		if not animate_roll and not previous:
			_movement_feedback(plate, game, false)
		var caption := _label(plate, "Rolling" if animate_roll else caption_text, 20, Color("#873829") if discipline and not animate_roll else DARK)
		caption.position = Vector2(150, 18)
		caption.size = Vector2(140, 55)
		var reward_label := _label(plate, "", 16, DARK)
		reward_label.hide()
		var effect := Control.new()
		plate.add_child(effect)
		effect.size = plate.size
		effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effect.set_meta("kind", "")
		effect.draw.connect(func():
			var kind: String = effect.get_meta("kind")
			var ink := Color("#d4a547")
			if kind == "launch":
				for row in 3:
					effect.draw_line(Vector2(-12, 15 + row * 9), Vector2(-2, 15 + row * 9), ink, 3.0, true)
			elif kind == "dust":
				for i in 5:
					effect.draw_circle(Vector2(10 + i * 30, 79), 3 + i % 2, Color("#d5c5a1"))
			elif kind == "doubles":
				for x in [30, 105]:
					var center := Vector2(x, -5)
					effect.draw_line(center + Vector2(-7, 0), center + Vector2(7, 0), ink, 3.0, true)
					effect.draw_line(center + Vector2(0, -7), center + Vector2(0, 7), ink, 3.0, true)
			elif kind == "reward":
				# Reserve a separate icon row so pickup marks never touch the text.
				var icon_y: float = effect.get_meta("icon_y", 82.0)
				if effect.get_meta("strength", false):
					var p := Vector2(plate.size.x / 2 - 40, icon_y)
					for i in 8:
						var a := TAU * i / 8.0
						effect.draw_line(p + Vector2(cos(a), sin(a)) * 4, p + Vector2(cos(a), sin(a)) * 9, ink, 2, true)
				if effect.get_meta("intelligent", false):
					var p := Vector2(plate.size.x / 2, icon_y - 2)
					effect.draw_line(p + Vector2(-7, 0), p + Vector2(7, 0), ink, 2, true)
					effect.draw_line(p + Vector2(0, -7), p + Vector2(0, 7), ink, 2, true)
					effect.draw_circle(p, 2, Color("#805b21"))
				if effect.get_meta("item", false):
					var p := Vector2(plate.size.x / 2 + 40, icon_y)
					effect.draw_rect(Rect2(p + Vector2(-7, -3), Vector2(14, 10)), ink, false, 2)
					effect.draw_arc(p + Vector2(0, -3), 4, PI, TAU, 12, ink, 2, true)
			elif kind == "reroll":
				var spiral := PackedVector2Array()
				for i in 25:
					var angle := float(i) * TAU * 1.5 / 24.0
					var radius := 2.0 + float(i) * 0.45
					spiral.append(Vector2(155, 6) + Vector2(cos(angle), sin(angle)) * radius)
				effect.draw_polyline(spiral, ink, 2.0, true))
		var update_plate := func():
			if is_instance_valid(plate):
				var compact := scroll.visible
				plate.size = Vector2(220, 42) if compact else Vector2(280, 86)
				for index in dice_controls.size():
					var die: Control = dice_controls[index]
					die.position = Vector2(6 + index * 39, 4) if compact else Vector2(12 + index * 67, 12)
					die.scale = Vector2.ONE * (0.56 if compact else 1.0)
				caption.position = Vector2(0, 8) if dice_controls.is_empty() else (Vector2(90, 8) if compact else Vector2(150, 30))
				caption.size = Vector2(plate.size.x, 28) if dice_controls.is_empty() else Vector2(125, 28)
		if game.Phase == "adjust":
			_watch_drawer(plate, func(): plate.visible = not scroll.visible or field.size.x >= 1210)
		_watch_drawer(plate, update_plate)
		update_plate.call()
		if animate_roll or animate_travel:
			var sequence := create_tween().bind_node(plate)
			if rerolled:
				sequence.tween_callback(func(): effect.set_meta("kind", "reroll"); effect.queue_redraw())
				sequence.tween_interval(0.2)
			for throw_index in (throws.size() if animate_roll else 0):
				var confirmed: Array = throws[throw_index]
				var last_throw: bool = throw_index == throws.size() - 1
				var honey_extra: bool = throw_index + 2 == int(roll.get("HoneyExtraThrow", 0))
				sequence.tween_callback(func():
					for index in dice_controls.size():
						dice_controls[index].set_meta("value", int(confirmed[index]))
						dice_controls[index].queue_redraw()
					caption.text = "Rolling"
					plate.scale = Vector2.ONE * 0.8
					effect.set_meta("kind", "launch")
					effect.queue_redraw())
				sequence.tween_property(plate, "scale", Vector2.ONE * 1.06, 0.16)
				sequence.tween_property(plate, "scale", Vector2.ONE, 0.14)
				sequence.tween_callback(func():
					if last_throw:
						_movement_feedback(plate, game, true)
					if last_throw and (discipline or roll.has("SuratDoktor")):
						effect.set_meta("kind", "")
						caption.text = caption_text
						if discipline:
							caption.add_theme_color_override("font_color", Color("#873829"))
					elif honey_extra:
						effect.set_meta("kind", "dust")
						caption.text = _buff_name(game, "honey") + " +1"
					else:
						effect.set_meta("kind", "doubles" if not single and int(confirmed[0]) == int(confirmed[1]) else "dust")
					effect.queue_redraw())
				sequence.tween_interval(0.35)
			sequence.tween_callback(func():
				effect.set_meta("kind", "")
				effect.queue_redraw()
				caption.text = caption_text
				for index in dice_controls.size():
					dice_controls[index].set_meta("value", int(dice[index]))
					dice_controls[index].queue_redraw())
			# Only animate the server-confirmed ordinary route when its distance
			# reaches the confirmed destination. Other transitions settle directly.
			var start := last_roll_position
			var prior_strength := last_roll_strength
			var prior_intelligent := last_roll_intelligent
			var prior_inventory := last_roll_inventory.duplicate()
			var route_ok: bool = animate_travel
			if route_ok:
				for step in range(1, distance + 1):
					var position: int = posmod(start + step * (1 if forward else -1), count)
					sequence.tween_callback(func():
						campus.step_from = int(presentation.Players[int(game.Active)].Position)
						campus.step_direction = 1 if step % 2 else -1
						campus.jumping = step == distance
						campus.step_progress = 0
						presentation.Players[int(game.Active)].Position = position
						campus.travel_effect = 4 if str(game.Locations[position].ID) == "gate" else (1 if forward else 3)
						campus.queue_redraw()
						if int(game.Actor) == int(game.Active):
							balance.text = "You  •  %d usable rep  •  %s  •  %s" % [shown_rep, game.Locations[position].Name, me.Name])
					sequence.tween_property(campus, "step_progress", 1.0, 0.27 if step == distance else 0.12).from(0.0)
			var arrived := [false]
			var arrive := func():
				arrived[0] = true
				campus.game = game
				if teleported:
					campus.teleport_seat = int(game.Active)
					var teleport_end := create_tween().bind_node(campus)
					teleport_end.tween_interval(0.8)
					teleport_end.tween_callback(func(): campus.teleport_seat = -1; campus.queue_redraw())
				campus.travel_effect = 2 if route_ok else 0
				if route_ok:
					campus.step_progress = 0
					create_tween().bind_node(campus).tween_property(campus, "step_progress", 1.0, 0.28)
				campus.queue_redraw()
				balance.text = "You  •  %d usable rep  •  %s  •  %s" % [me.Reputation, game.Locations[int(me.Position)].Name, me.Name]
				if int(game.Actor) == int(game.Active) and prior_strength >= 0:
					var strength_delta := int(me.Strength) - prior_strength
					var rep_delta := int(me.Reputation) - shown_rep
					var changes: Array[String] = []
					if strength_delta != 0:
						changes.append("%+d Strength" % strength_delta)
					var intelligent_delta := int(me.Intelligent) - prior_intelligent
					if prior_intelligent >= 0 and intelligent_delta != 0:
						changes.append("%+d Intelligence" % intelligent_delta)
					if rep_delta != 0:
						changes.append("%+d rep" % rep_delta)
					for item in game.get("Inventory", {}):
						var gained := int(game.Inventory[item]) - int(prior_inventory.get(item, 0))
						if gained > 0:
							changes.append("+%d %s" % [gained, game.get("InventoryNames", {}).get(item, str(item).replace("-", " ").capitalize())])
					if not changes.is_empty():
						effect.set_meta("kind", "reward")
						effect.set_meta("rep", rep_delta > 0)
						effect.set_meta("strength", strength_delta > 0)
						effect.set_meta("intelligent", intelligent_delta > 0)
						effect.set_meta("item", changes.size() > int(strength_delta != 0) + int(intelligent_delta != 0) + int(rep_delta != 0))
						effect.queue_redraw()
						if rep_delta > 0:
							balance.modulate = Color("#f5c35c")
							create_tween().bind_node(balance).tween_property(balance, "modulate", Color.WHITE, 0.8)
						var reward_top := 96.0 if not dice_controls.is_empty() else 34.0
						effect.set_meta("icon_y", reward_top - 14.0)
						plate.size = Vector2(280, reward_top + 4)
						caption.visible = not dice_controls.is_empty()
						reward_label.position = Vector2(10, reward_top)
						reward_label.text = "\n".join(changes)
						reward_label.size = Vector2(260, 1)
						var text_height := reward_label.get_theme_font("font").get_multiline_string_size(reward_label.text, HORIZONTAL_ALIGNMENT_CENTER, 260, 16).y
						reward_label.size.y = text_height + 4
						plate.size.y = reward_top + text_height + 8
						reward_label.show()
			var settle := func():
				campus.travel_effect = 0
				campus.queue_redraw()
				effect.set_meta("kind", "")
				effect.queue_redraw()
				if dice_controls.is_empty():
					fixed_settled[0] = true
					plate.hide()
				reward_label.hide()
				caption.show()
				caption.text = caption_text
				update_plate.call()
				if game.has("EncounterResult") and game.Phase != "reconcile":
					_encounter_receipt(game, campus, true)
			sequence.tween_callback(arrive)
			if route_ok:
				sequence.tween_interval(0.8)
			sequence.tween_callback(settle)
			var choice_requested := [false]
			request_choices = func():
				if arrived[0]:
					_choices()
					return
				if choice_requested[0]:
					return
				choice_requested[0] = true
				sequence.kill()
				plate.scale = Vector2.ONE
				effect.set_meta("kind", "")
				effect.queue_redraw()
				for index in dice_controls.size():
					dice_controls[index].set_meta("value", int(dice[index]))
					dice_controls[index].queue_redraw()
				arrive.call()
				if not route_ok:
					settle.call()
					_choices()
					return
				var requested_input := input_serial
				var requested_version := version
				var wait := create_tween().bind_node(plate)
				wait.tween_interval(0.8)
				wait.tween_callback(func():
					settle.call()
					if input_serial == requested_input and version == requested_version and not scroll.visible:
						_choices())
	if live_transition and last_roll_room == room:
		if campus.property_effect == "conquer" and game.get("PropertyStatus", {}).get(str(campus.effect_position), {}).get("CompletedBlock"):
			_property_notice("Blok A–D complete · visit and loss ×2")
		if last_roll_phase == "end" and last_roll_seat != int(game.Active) and last_protection.size() == count:
			for index in count:
				if int(last_protection[index]) == int(game.Active) and int(game.ProtectedLocations[index]) < 0:
					_property_notice("Protection expired · " + game.Locations[index].Name)
					break
		if game.has("TargetResult"):
			_target_feedback(game)
		elif not (animate_roll and roll.has("SuratDoktor")):
			_inventory_feedback(game)
	last_inventory_modes = game.get("InventoryModes", {})
	last_inventory_names = game.get("InventoryNames", {})
	last_roll_signature = signature
	last_roll_room = room
	last_roll_seat = int(game.Active)
	last_roll_phase = str(game.Phase)
	last_roll_position = int(game.Players[int(game.Active)].Position)
	last_roll_reputation = int(me.Reputation)
	last_roll_strength = int(me.Strength)
	last_roll_intelligent = int(me.Intelligent)
	last_roll_inventory = game.get("Inventory", {}).duplicate()
	last_owners = game.Owners.duplicate()
	last_status = game.get("PropertyStatus", {})
	last_protection = game.get("ProtectedLocations", []).duplicate()
	last_reputations = []
	for player in game.Players:
		last_reputations.append(int(player.Reputation))
	last_positions = []
	for player in game.Players:
		last_positions.append(int(player.Position))
	last_roll_jailed = bool(incoming_roll.get("Jailed", false))
	last_action_card_used = bool(game.get("ActionCardUsed", false))
	notice = _label(field, "", 19, CREAM)
	notice.add_theme_stylebox_override("normal", _style(DARK))
	notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notice.offset_left = -220
	notice.offset_right = 220
	notice.offset_top = 8
	notice.offset_bottom = 48
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice.hide()
	column.custom_minimum_size.x = 306
	status.hide()
	# Keep the binding and cover outside the clipped scrolling text.
	notebook = Control.new()
	field.add_child(notebook)
	notebook.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notebook.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	notebook.size = Vector2(438, 430)
	notebook.pivot_offset = notebook.size / 2
	notebook.draw.connect(_draw_notebook)
	notebook.hide()
	if result_plate:
		notebook.visibility_changed.connect(func():
			if is_instance_valid(result_plate):
				result_plate.visible = not notebook.visible and not fixed_settled[0])
	scroll.follow_focus = true
	scroll.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	scroll.offset_left = -166
	scroll.offset_right = 166
	scroll.offset_top = -122
	scroll.offset_bottom = 122
	scroll.add_theme_stylebox_override("panel", _style(Color("#426554f5")))
	scroll.hide()
	menu = _button("Menu", _toggle_menu, tray)
	menu.position = Vector2(374, 670)
	menu.custom_minimum_size = Vector2(84, 62)
	for state in ["normal", "hover", "pressed"]:
		var face := _style(CREAM if state == "normal" else Color("#e5d6b8"))
		face.set_corner_radius_all(30)
		face.shadow_color = Color("#966f48")
		face.shadow_offset = Vector2(0, 2 if state == "pressed" else 4)
		face.shadow_size = 2
		menu.add_theme_stylebox_override(state, face)
	menu.add_theme_color_override("font_focus_color", DARK)
	categories = GridContainer.new()
	categories.columns = 2
	screen.add_child(categories)
	if live_transition and game.get("PromptHeroine", "") != "":
		tray.set_meta("entrance", true)
	_decisions(game)
	if not roll_button:
		if game.Actions:
			roll_button = _primary("Cover debt" if game.Phase == "reconcile" else "Your choices", request_choices)
			if card_frame:
				roll_button.draw.connect(func():
					var p := Vector2(roll_button.size.x - 27, roll_button.size.y / 2 - 3)
					roll_button.draw_line(p, p + Vector2(7, 7), Color.WHITE, 2.5, true)
					roll_button.draw_line(p + Vector2(7, 7), p + Vector2(14, 0), Color.WHITE, 2.5, true))
			if not animate_roll and not animate_travel and game.get("EncounterResult", {}).get("Mode") != "romantic":
				_choices()
		else:
			var actors := PackedStringArray()
			for seat in game.DecisionMakers if game.DecisionMakers else []:
				actors.append(game.Players[int(seat)].Name)
			var waiting: String = "Waiting for " + (", ".join(actors) if actors else active.Name)
			if game.Phase == "reconcile":
				waiting += " · %d rep owed" % game.ReconciliationDebt
			var waiting_label := _ink(Rect2(40, 686, 325, 35), waiting, 20)
			waiting_label.draw.connect(func():
				var p := Vector2(-16, 17)
				waiting_label.draw_polyline([p + Vector2(-5, -7), p + Vector2(5, -7), p + Vector2(-5, 7), p + Vector2(5, 7), p + Vector2(-5, -7)], DARK, 2, true))
	if game.has("FightOffers") or (game.Phase == "reconcile" and game.Actions):
		var sheet: Control = pages.Actions
		var update_balance := func():
			if is_instance_valid(balance):
				balance.visible = field.size.x >= 1210 or not sheet.is_visible_in_tree() or sheet.get_meta("fight_sheet") < 248
		sheet.visibility_changed.connect(update_balance)
		field.resized.connect(update_balance)
		update_balance.call()
	var fit := func():
		var extra := clampf((field.size.y - 760) / 2, 0, 75)
		var spread := minf(240, (field.size.x - 540) / 2)
		var zoom := 1 + spread / 480
		var landscape := field.size.x >= 1500
		var side_drawer := field.size.x >= 1210
		if game.Phase == "adjust" and result_plate:
			result_plate.visible = not notebook.visible and (side_drawer or not scroll.visible)
		var offset := field.size.x / 4 + 135 if side_drawer else 0.0
		var half_width := scroll.size.x / 2
		scroll.offset_left = offset - half_width
		scroll.offset_right = offset + half_width
		scroll.pivot_offset = Vector2(half_width, scroll.size.y / 2)
		_fit_drawer()
		notebook.position = field.size / 2 - notebook.pivot_offset + Vector2(offset, 0)
		notebook.scale = Vector2.ONE * minf(1.3, (field.size.x - 540 - 32) / (2 * notebook.size.x)) if side_drawer else Vector2.ONE
		menu.position.x = (offset - 75 if landscape and card_frame else 228 + offset) if side_drawer else 374
		if landscape and (game.has("FightOffers") or game.Phase == "reconcile"):
			menu.position.x = 438
		for i in names.size():
			var label := names[i]
			var chip := label.get_parent().get_parent() as Control
			chip.scale = Vector2.ONE * zoom
			chip.position.x = 8 - spread + i * 78 * zoom if i < 2 else 532 + spread - (4 - i) * 78 * zoom
			chip.position.y = 74 - extra
			if landscape and (card_frame or game.has("PendingFight") or game.Phase == "reconcile"):
				chip.position.x = 8 - spread + (i - 2) * 78 * zoom
			chip.set_deferred("size", Vector2(77, 44))
			label.add_theme_font_size_override("font_size", 14 + int(extra / 15))
		turn.position = Vector2(4, 69) if landscape else Vector2(163, 72 - extra)
		turn.add_theme_font_size_override("font_size", 26 if landscape else 21)
		var turn_text: String = "%s’s turn" % active.Name
		if turn.get_theme_font("font").get_string_size(turn_text, HORIZONTAL_ALIGNMENT_LEFT, -1, turn.get_theme_font_size("font_size")).x > turn.size.x:
			turn_text = "Turn: %s" % active.Name
		turn.text = turn_text
		progress.position.x = 220 if landscape else 163
		progress.size.x = 330 if landscape else 214
		progress.position.y = 72 if landscape else 99 - extra * 0.75
		progress.add_theme_font_size_override("font_size", 23 if landscape else 15 + int(extra / 20))
		while progress.get_theme_font("font").get_string_size(progress.text, HORIZONTAL_ALIGNMENT_LEFT, -1, progress.get_theme_font_size("font_size")).x > progress.size.x - 4 and progress.get_theme_font_size("font_size") > 14:
			progress.add_theme_font_size_override("font_size", progress.get_theme_font_size("font_size") - 1)
		if next:
			next.position.y = 106 if landscape else 118 - extra * 0.55
			next.add_theme_font_size_override("font_size", 21 if landscape else 15 + int(extra / 15))
		balance.add_theme_font_size_override("font_size", 21 if landscape else 16 + int(extra / 15))
		while balance.get_theme_font("font").get_string_size(balance.text, HORIZONTAL_ALIGNMENT_LEFT, -1, balance.get_theme_font_size("font_size")).x > 462 and balance.get_theme_font_size("font_size") > 13:
			balance.add_theme_font_size_override("font_size", balance.get_theme_font_size("font_size") - 1)
		menu.position.y = 670 + extra * 0.45
		menu.pivot_offset = Vector2(42, 62)
		menu.scale = Vector2.ONE * (1.3 if landscape else 1.0)
		if is_instance_valid(roll_button):
			roll_button.position.x = 133 if side_drawer else 82
			roll_button.position.y = 665 + extra * 0.45
	field.resized.connect(fit)
	fit.call()


func _choices() -> void:
	scroll.show()
	menu.text = "× Close" if card_frame else "Close"
	_section("Actions")
	if card_frame and card_glint_version != version:
		card_glint_version = version
		var glint := ColorRect.new()
		glint.color = Color("#c8fff2")
		glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(glint)
		glint.position = scroll.position + Vector2(36, 0) * scroll.scale
		glint.size = Vector2(90, 4) * scroll.scale
		var tween := create_tween()
		tween.tween_property(glint, "modulate:a", 0.0, 0.18)
		tween.tween_callback(glint.queue_free)
		_card_feedback(false)


func _card_feedback(flipping: bool) -> void:
	# These short, nonblocking accents never cover input or delay a decision.
	var accent := Control.new()
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(accent)
	accent.position = scroll.position
	accent.size = scroll.size * scroll.scale
	accent.draw.connect(func():
		var bounds := Rect2(Vector2.ZERO, accent.size)
		if flipping:
			var center := Vector2(bounds.size.x - 18, bounds.size.y / 2)
			accent.draw_arc(center, 14, -1.15, 1.15, 24, Color("#b4fff0"), 3.0, true)
		else:
			accent.draw_rect(bounds.grow(-3), Color("#c8fff21c"), true)
			accent.draw_rect(bounds.grow(-3), Color("#a8f5d988"), false, 5.0)
	)
	var tween := create_tween()
	tween.tween_property(accent, "modulate:a", 0.0, 0.16 if flipping else 0.18)
	tween.tween_callback(accent.queue_free)


func _discard_feedback() -> void:
	var accent := Control.new()
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(accent)
	accent.position = scroll.position
	accent.size = scroll.size * scroll.scale
	accent.draw.connect(func():
		var center := accent.size / 2
		for i in range(3):
			var x := float(i - 1) * 22.0
			accent.draw_arc(center + Vector2(x, -150), 12.0, -2.6, -0.4, 16, Color("#d6fff0"), 3.0, true))
	var tween := create_tween().set_parallel(true)
	tween.tween_property(accent, "position:y", accent.position.y - 20, 0.45)
	tween.tween_property(accent, "modulate:a", 0.0, 0.45)
	tween.chain().tween_callback(accent.queue_free)


func _primary(caption: String, callback: Callable) -> Button:
	var primary := _button(caption, callback, tray)
	primary.position = Vector2(82, 665)
	primary.custom_minimum_size = Vector2(274, 66)
	primary.add_theme_font_size_override("font_size", 28)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var face := _style(Color("#00695f") if state == "normal" else Color("#09544c"))
		face.set_border_width_all(2)
		face.border_color = Color("#408f80")
		face.content_margin_left = 32
		face.content_margin_right = 24
		face.set_corner_radius_all(32)
		face.shadow_color = Color("#073f39")
		face.shadow_offset = Vector2(0, 1 if state == "pressed" else 5)
		face.shadow_size = 2
		primary.add_theme_stylebox_override(state, face)
	primary.add_theme_color_override("font_color", Color.WHITE)
	primary.add_theme_color_override("font_hover_color", Color.WHITE)
	spinner = TextureRect.new()
	spinner.texture = preload("res://spinner.svg")
	spinner.position = Vector2(10, 15)
	spinner.pivot_offset = Vector2(18, 18)
	spinner.visible = busy
	primary.disabled = busy
	primary.add_child(spinner)
	return primary


func _location_mark(mark: Control, kind: String) -> void:
	var c := mark.size / 2
	var ink := Color("#79533b")
	match kind:
		"academic":
			mark.draw_colored_polygon(PackedVector2Array([c + Vector2(-23, -7), c + Vector2(0, -17), c + Vector2(23, -7), c + Vector2(0, 3)]), ink)
			mark.draw_line(c + Vector2(-13, 0), c + Vector2(-13, 11), ink, 3)
			mark.draw_line(c + Vector2(-13, 11), c + Vector2(13, 11), ink, 3)
		"sports":
			for radius in [22, 16, 10]:
				var points := PackedVector2Array()
				for i in 33:
					var angle := TAU * i / 32
					points.append(c + Vector2(cos(angle) * radius, sin(angle) * radius * 0.55))
				mark.draw_polyline(points, ink, 2, true)
		"special":
			mark.draw_arc(c, 19, 0, TAU, 32, ink, 2, true)
			mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -17), c + Vector2(4, -4), c + Vector2(17, 0), c + Vector2(4, 4), c + Vector2(0, 17), c + Vector2(-4, 4), c + Vector2(-17, 0), c + Vector2(-4, -4)]), ink)
		_:
			for stone in [Vector2(-14, 11), Vector2(0, 2), Vector2(14, -8)]:
				mark.draw_circle(c + stone, 7, ink)
				mark.draw_circle(c + stone + Vector2(-1, -2), 5, Color("#c5a077"))


func _location_action_mark(button: Button, action: String) -> void:
	var c := Vector2(23, button.size.y / 2)
	if action == "pay":
		button.draw_line(c + Vector2(-10, 0), c + Vector2(10, 0), CREAM, 3)
		button.draw_polyline(PackedVector2Array([c + Vector2(3, -7), c + Vector2(10, 0), c + Vector2(3, 7)]), CREAM, 3, true)
	else:
		button.draw_circle(c + Vector2(0, 5), 7, DARK)
		button.draw_line(c + Vector2(-5, 7), c + Vector2(-12, 1), DARK, 4)
		for x in [-6, -2, 2, 6]:
			button.draw_line(c + Vector2(x, 2), c + Vector2(x, -8 + absi(x) / 2), DARK, 3)


func _property_notes(game: Dictionary, index: int) -> PackedStringArray:
	var notes := PackedStringArray()
	var status: Dictionary = game.get("PropertyStatus", {}).get(str(index), {})
	if status.get("CompletedBlock"):
		notes.append("Blok A–D · visit and fight loss ×2")
	if status.get("Flooded"):
		notes.append("Flood · no visit payment")
	if status.get("Protected"):
		notes.append("Protected · no attacks")
	var owner := int(game.Owners[index])
	if not game.has("FightOffers") and owner >= 0 and game.get("ArmedKeys") and owner < game.ArmedKeys.size() and game.ArmedKeys[owner]:
		notes.append("Kunci Pendua armed · blocks takeover")
	return notes


func _property_header(page: VBoxContainer, game: Dictionary, notes: PackedStringArray) -> void:
	page.set_meta("property_sheet", true)
	page.add_theme_constant_override("separation", 7)
	var back: Button = page.get_child(0)
	var row := HBoxContainer.new()
	page.add_child(row)
	var player: Dictionary = game.Players[int(game.Actor)]
	var location: Dictionary = game.Locations[int(player.Position)]
	var owner := int(game.Owners[int(player.Position)])
	var perk_id := "roze" if game.get("RozeDiscount", false) else ("alyaa" if game.get("AlyaaBonus", 0) else "")
	if perk_id:
		Art.picture(row, Art.texture(perk_id, "chibi"), Vector2(50, 72))
	elif location.Name.length() <= 14:
		var book := TextureRect.new()
		var book_crop := AtlasTexture.new()
		book_crop.atlas = preload("res://tertinggal-buku.svg")
		book_crop.region = Rect2(75, 14, 150, 78)
		book.texture = book_crop if str(location.Name) == "Library" else null
		if book.texture == null:
			book.draw.connect(_location_mark.bind(book, str(location.Kind)))
		book.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		book.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		book.custom_minimum_size = Vector2(50, 58)
		row.add_child(book)
	var details := VBoxContainer.new()
	row.add_child(details)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 1)
	var compact: bool = game.get("ConquestCosts", {}).size() > 2 or notes.size() > 2
	page.set_meta("compact", compact)
	page.set_meta("discount", game.get("Discounted", false))
	if compact:
		page.add_theme_constant_override("separation", 4)
	_label(details, location.Name, 19 if location.Name.length() > 12 or compact else 24, Campus.NAVY)
	var ownership: String = ("     Owner · " + game.Players[owner].Name) if owner >= 0 else "Unowned · " + str(location.Kind).capitalize()
	var subtitle := _label(details, ownership, 17, DARK)
	if game.has("FightOffers") or game.has("PendingFight"):
		subtitle.autowrap_mode = TextServer.AUTOWRAP_OFF
		subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if owner >= 0:
		subtitle.draw.connect(func():
			var seal := Vector2(8, subtitle.size.y / 2)
			subtitle.draw_circle(seal, 8, Campus.NAVY)
			subtitle.draw_circle(seal, 5, Campus.SEATS[owner]))
	if perk_id:
		var effect := "Discount" if perk_id == "roze" else "+%d attack" % game.AlyaaBonus
		_label(details, "%s · %s" % [_buff_name(game, perk_id), effect], 15, Color("#00695f"))
	_label(details, "%d usable rep" % player.Reputation, 19, DARK)
	for line in details.get_children():
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.reparent(row)
	back.text = "‹ Menu"
	back.custom_minimum_size.x = 108
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	back.add_theme_stylebox_override("normal", _style(Color("#d6eee3")))
	if not notes.is_empty():
		var info := _label(page, "\n".join(notes), 17, Campus.NAVY)
		info.add_theme_stylebox_override("normal", _style(Color("#d6eee3")))
	var reason: String = game.get("ConquestReason", "")
	if reason:
		var warning := PanelContainer.new()
		page.add_child(warning)
		var surface := _style(Color("#f3dac5"))
		if compact:
			surface.content_margin_top = 1
			surface.content_margin_bottom = 1
		warning.add_theme_stylebox_override("panel", surface)
		var caption := "Conquer · %d rep" % game.ConquestCosts.conquer if owner < 0 else "Fight unavailable"
		_label(warning, caption + "\n" + reason, 16 if compact else 18, Color("#733628"))
		warning.draw.connect(func():
			var c := Vector2(20, warning.size.y / 2)
			warning.draw_arc(c, 7, PI, TAU, 12, DARK, 3, true)
			warning.draw_rect(Rect2(c - Vector2(10, 0), Vector2(20, 14)), DARK)
			warning.draw_circle(c + Vector2(0, 6), 2, CREAM))


func _fight_receipt(game: Dictionary, campus: Campus, has_dice: bool) -> void:
	var blocked := game.has("BlockedFight")
	var result: Dictionary = game.BlockedFight if blocked else game.FightResult
	var spar: bool = game.get("TargetResult", {}).get("Kind", "") == "ajak-sparring"
	var won := bool(result.AttackerWon)
	var comeback := bool(result.Comeback)
	var attacker: String = game.Players[int(result.Attacker)].Name
	var owner: String = game.Players[int(result.Defender)].Name
	var location: String = game.Locations[int(result.Position)].Name
	var panel := _float(tray, Rect2(94, 306 if has_dice else 276, 352, 219 if comeback else 192), CREAM)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := panel.get_theme_stylebox("panel") as StyleBoxFlat
	face.set_corner_radius_all(23)
	face.set_border_width_all(3)
	face.border_color = DARK
	var font := panel.get_theme_default_font()
	if font.get_string_size(attacker + owner, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x > 143:
		attacker = "P%d" % (int(result.Attacker) + 1)
		owner = "P%d" % (int(result.Defender) + 1)
	var title := "%s wins %s" % [attacker, location] if won else "%s keeps %s" % [owner, location]
	if spar:
		title = "%s wins the spar" % (attacker if won else owner)
	elif font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 275:
		title = "P%d wins %s" % [int(result.Attacker) + 1, location] if won else "P%d keeps %s" % [int(result.Defender) + 1, location]
	var title_size := 27
	while title_size > 17 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > 275:
		title_size -= 1
	var mint := _style(Color("#dceee8"))
	panel.draw.connect(func():
		var teal := Color("#00695f")
		panel.draw_texture_rect(preload("res://glove.svg") if won else preload("res://shield.svg"), Rect2(19, 10, 44, 44), false)
		panel.draw_string(font, Vector2(63, 41), title, HORIZONTAL_ALIGNMENT_CENTER, 275, title_size, teal)
		panel.draw_style_box(mint, Rect2(14, 60, 324, 45))
		var roll := "Retry" if result.FirstRoll else "Roll"
		panel.draw_string(font, Vector2(18, 90), roll, HORIZONTAL_ALIGNMENT_CENTER, 54, 18 if result.FirstRoll else 21, Campus.NAVY)
		panel.draw_string(font, Vector2(70, 91), "%d" % result.Roll, HORIZONTAL_ALIGNMENT_CENTER, 54, 27, teal)
		panel.draw_line(Vector2(126, 100), Vector2(140, 65), Color("#a3cbbf"), 6, true)
		panel.draw_string(font, Vector2(137, 90), ("Win on %d or less" if won else "Target · %d or less") % result.Chance, HORIZONTAL_ALIGNMENT_CENTER, 200, 20, Campus.NAVY)
		if spar:
			var payment := "%s paid %s %d rep" % [owner if won else attacker, attacker if won else owner, result.Payment]
			var holder := int(game.Owners[int(result.Position)])
			var status := "Ownership unchanged"
			if holder == int(result.Defender) or holder == int(result.Attacker):
				status = "%s keeps %s" % [owner if holder == int(result.Defender) else attacker, location]
				if font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x > 332:
					status = "Ownership unchanged"
			panel.draw_string(font, Vector2(10, 138), payment, HORIZONTAL_ALIGNMENT_CENTER, 332, 22, Campus.NAVY)
			panel.draw_string(font, Vector2(10, 171), status, HORIZONTAL_ALIGNMENT_CENTER, 332, 22, Campus.NAVY)
			return
		if won:
			var previous := "Owner " + owner
			var start := (352 - font.get_string_size(previous + attacker, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x - 36) / 2
			var arrow := Vector2(start + font.get_string_size(previous, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 18, 130)
			panel.draw_string(font, Vector2(start, 138), previous, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Campus.NAVY)
			panel.draw_line(arrow - Vector2(10, 0), arrow + Vector2(10, 0), Campus.NAVY, 3, true)
			panel.draw_polyline([arrow + Vector2(3, -7), arrow + Vector2(10, 0), arrow + Vector2(3, 7)], Campus.NAVY, 3, true)
			panel.draw_string(font, arrow + Vector2(18, 8), attacker, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Campus.NAVY)
		else:
			var reason := "Kunci Pendua · Blocked" if blocked else "%s lost · %s defended" % [attacker, owner]
			if result.ReducedFrom:
				reason = "Loss reduced from %d rep" % result.ReducedFrom
			panel.draw_string(font, Vector2(10, 138), reason, HORIZONTAL_ALIGNMENT_CENTER, 332, 20, Campus.NAVY)
		var paid := "No payment" if blocked else "%s paid %s %d rep" % [attacker, owner, result.Payment]
		panel.draw_string(font, Vector2(10, 171), paid, HORIZONTAL_ALIGNMENT_CENTER, 332, 22, Campus.NAVY)
		if comeback:
			panel.draw_string(font, Vector2(10, 201), "Comeback Kid · +1 STR · +1 INT", HORIZONTAL_ALIGNMENT_CENTER, 332, 19, teal))
	# On a fresh projection show the receipt immediately, without replaying the clash.
	var update := func():
		panel.visible = campus.scale == Vector2.ONE and (campus.fight_result.is_empty() or campus.effect_progress >= 1)
	campus.draw.connect(update)
	update.call()


func _loss_choices(page: VBoxContainer, game: Dictionary) -> void:
	var pending: Dictionary = game.PendingFight
	var preview: Dictionary = pending.Preview
	var notes := PackedStringArray(["Rolled %d · Needed %d or less" % [pending.Roll, preview.Chance], "No payment yet"])
	_property_header(page, game, notes)
	page.set_meta("fight_sheet", 95 + 38 * game.Actions.size())
	for action in game.Actions:
		var caption := "Accept loss · Pay %d rep" % preview.LossCost
		if action.ID == "fight:retry":
			caption = "Semangat Membara · Retry once\n%d%% · Win costs %d / Loss costs %d" % [preview.Chance, preview.WinCost, preview.LossCost]
			if game.get("ArmedKeys") and int(pending.Owner) < game.ArmedKeys.size() and game.ArmedKeys[int(pending.Owner)]:
				caption = "Semangat Membara · Retry once\n%d%% · Blocked win / Loss pays %d" % [preview.Chance, preview.LossCost]
		elif action.ID == "fight:reduce-loss":
			caption = "Bendera Putih · Pay %d rep" % game.ReducedLoss
		var button := _button(caption, _command.bind(action.ID, version), page)
		button.custom_minimum_size.y = 68
		button.add_theme_font_size_override("font_size", 19)
		_property_face(button, 6)


func _fight_comparison(panel: Control, fight: Dictionary, owner: String, defense: int) -> void:
	var font := panel.get_theme_default_font()
	var mid := panel.size.x / 2
	var dial := Vector2(mid, 62)
	var teal := Color("#00695f")
	panel.draw_string(font, Vector2(0, 21), "Strength ×%d · Intelligence ×%d" % [fight.StrengthMultiplier, fight.IntelligenceMultiplier], HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 18, Campus.NAVY)
	for side in [-1, 1]:
		var x: float = mid + side * 115
		var slash := dial + Vector2(side * 43, 0)
		var sweep := float(panel.get_meta("sweep", 1.0))
		var start := slash + Vector2(12, -31)
		panel.draw_line(start, start.lerp(slash + Vector2(-12, 31), sweep), Color("#b6d4c8"), 7, true)
		if side < 0:
			var surge := float(panel.get_meta("surge", 0.0))
			for ray in range(3):
				var tip := Vector2(16 + ray * 16, 97 - surge * 5)
				panel.draw_line(tip, tip + Vector2(18, -44) * surge, Color(0.05, 0.68, 0.49, surge * 0.65), 6, true)
		var role := "Your power" if side < 0 else owner + "’s power"
		if role.length() > 13:
			role = "Owner power"
		if side > 0 and defense:
			role = "Geng Dorm +%d" % defense
		var power := int(fight.AttackerPower if side < 0 else fight.DefenderPower)
		panel.draw_string(font, Vector2(x - 64, 48), role, HORIZONTAL_ALIGNMENT_CENTER, 128, 17, Campus.NAVY)
		panel.draw_texture(preload("res://glove.svg") if side < 0 else preload("res://shield.svg"), Vector2(x - 55, 54))
		panel.draw_string(font, Vector2(x - 12, 86), str(power), HORIZONTAL_ALIGNMENT_CENTER, 62, 32, Campus.NAVY)
	panel.draw_circle(dial, 40, Color("#afcabe"), true, -1, true)
	panel.draw_arc(dial, 36, -PI / 2, TAU * fight.Chance / 100.0 - PI / 2, 64, teal, 8, true)
	panel.draw_circle(dial, 32, Color("#fffdf2"), true, -1, true)
	panel.draw_string(font, dial - Vector2(32, 0), "%d%%" % fight.Chance, HORIZONTAL_ALIGNMENT_CENTER, 64, 23, Campus.NAVY)
	panel.draw_string(font, dial + Vector2(-32, 20), "WIN", HORIZONTAL_ALIGNMENT_CENTER, 64, 15, Campus.NAVY)


func _fight_sheet(page: VBoxContainer, game: Dictionary, pos: int) -> void:
	page.add_theme_constant_override("separation", 5)
	var owner: String = game.Players[int(game.Owners[pos])].Name
	var offers: Dictionary = game.FightOffers
	var costs: Dictionary = game.FightEntryCosts
	var ids: Array = game.Actions.map(func(action): return action.ID)
	var bypass := ids.has("basic:surat-kebenaran")
	var initial := "fight" if offers.has("fight") else "basic:hak-istimewa"
	var fight: Dictionary = offers[initial].duplicate()
	var many := costs.size() > 2
	var short_owner := owner if owner.length() <= 8 else "Owner"
	var seat := int(game.Owners[pos])
	var armed: bool = game.get("ArmedKeys") and seat < game.ArmedKeys.size() and game.ArmedKeys[seat]
	if many:
		page.add_theme_constant_override("separation", 3)
	var height := 276 if costs.size() == 5 else 250 if many else 242
	page.set_meta("fight_sheet", height + 19 * (page.get_child_count() - 1))
	var panel := Panel.new()
	panel.custom_minimum_size.y = 106
	panel.add_theme_stylebox_override("panel", _style(Color("#e1ede3")))
	page.add_child(panel)
	panel.draw.connect(_fight_comparison.bind(panel, fight, owner, int(game.get("GengDormBonus", 0))))
	panel.create_tween().tween_method(func(t: float):
		panel.set_meta("sweep", t)
		panel.queue_redraw(), 0.0, 1.0, 0.4)
	var outcomes := GridContainer.new()
	outcomes.columns = 2
	outcomes.add_theme_constant_override("h_separation", 20)
	outcomes.add_theme_constant_override("v_separation", 1)
	page.add_child(outcomes)
	_label(outcomes, "Win", 19, Color("#00695f"))
	var prize: String = game.Locations[pos].Name if game.Locations[pos].Name.length() <= 12 else "ownership"
	_label(outcomes, "Kunci Pendua · Pay 0 · No gain" if armed else "Pay %d rep · Take %s" % [fight.WinCost, prize], 18, Campus.NAVY)
	_label(outcomes, "Lose", 19, Color("#8d392a"))
	_label(outcomes, "Pay %d rep · %s keeps it" % [fight.LossCost, short_owner], 18, Campus.NAVY)
	for line in outcomes.get_children():
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL if line.get_index() % 2 else Control.SIZE_FILL
		line.custom_minimum_size.x = 50
	_label(page, "Required rep · No fee  /  +Power" if many else "Rep required to enter · No fee", 17, Color("#405663"))
	var selector := GridContainer.new()
	selector.columns = mini(2, costs.size())
	selector.add_theme_constant_override("h_separation", 8)
	var commands := HBoxContainer.new()
	for row in [selector, commands]:
		row.add_theme_constant_override("separation", 10)
		page.add_child(row)
	var group := ButtonGroup.new()
	var observed := version
	var payment := "Pay\n%d rep" % game.VisitCost if bypass else "Pay %s\n%d rep" % [short_owner, game.VisitCost]
	_button(payment, _command.bind("pay", observed), commands)
	if bypass:
		_button("Surat Kebenaran\nSkip pay", _command.bind("basic:surat-kebenaran", observed), commands).size_flags_stretch_ratio = 1.5
	var confirm := _button("Confirm fight\nNo card", func():
		_command(group.get_pressed_button().get_meta("action"), observed), commands)
	confirm.size_flags_stretch_ratio = 1.9 if bypass else 1.3
	for button in commands.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 74
		button.add_theme_font_size_override("font_size", 16 if bypass else 18)
		_property_face(button, 6)
	for id in ["fight", "basic:hak-istimewa", "basic:senior-backup", "basic:energy-drink", "basic:nota-bocor"]:
		if not costs.has(id):
			continue
		var title: String = "No card" if id == "fight" else game.InventoryNames["action-" + id.trim_prefix("basic:")]
		var offer: Dictionary = offers.get(id, {})
		var summary := "%s\n%d rep" % [title, costs[id]]
		if many:
			summary = "%s  %d" % [title, costs[id]] if offer.Bonus == 0 else "%s +%d" % [title, offer.Bonus]
		elif offer.is_empty():
			summary = "No card\nNeed %d rep" % costs[id]
		elif offer.Bonus > 0:
			summary = "%s\n%d rep · +%d" % [title, costs[id], offer.Bonus]
		var caption := "Confirm fight\n" + (title if id == "fight" or bypass else "Use " + title)
		var option := _button(summary, func():
			confirm.text = caption
			if offer.AttackerPower > fight.AttackerPower:
				panel.create_tween().tween_method(func(t: float):
					panel.set_meta("surge", sin(PI * t))
					panel.queue_redraw(), 0.0, 1.0, 0.65)
			fight.merge(offer, true)
			panel.queue_redraw(), selector)
		option.set_meta("action", id)
		option.toggle_mode = true
		option.button_group = group
		option.disabled = offer.is_empty()
		option.button_pressed = id == initial
		if option.button_pressed:
			confirm.text = caption
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option.custom_minimum_size.y = 48 if many else 66
		option.add_theme_font_size_override("font_size", 16 if many else 18)
		option.add_theme_stylebox_override("disabled", _style(Color("#ebdfd4")))
		option.add_theme_color_override("font_disabled_color", Color("#733628"))
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var selected: bool = state.ends_with("pressed")
			var face := _style(Color("#d2f0e2") if selected else Color("#f2e6ce"))
			face.content_margin_left = 20
			face.set_border_width_all(3 if selected else 2)
			face.border_color = Color("#00695f") if selected or state == "hover" else Color("#a79f89")
			option.add_theme_stylebox_override(state, face)
			option.add_theme_color_override("font_" + ("" if state == "normal" else state + "_") + "color", Campus.NAVY)
		option.add_theme_color_override("font_focus_color", Campus.NAVY)
		option.draw.connect(func():
			if option.button_pressed:
				option.draw_polyline([Vector2(10, 22), Vector2(16, 28), Vector2(24, 16)], Color("#00695f"), 4, true))


func _property_face(button: Button, inset: int) -> void:
	for state in ["normal", "hover", "pressed"]:
		var face := _style(Color("#00695f") if state == "normal" else Color("#008578") if state == "hover" else Color("#00443e"))
		face.content_margin_left = inset
		face.content_margin_right = 6
		face.set_corner_radius_all(15)
		face.border_width_bottom = 4
		face.border_color = Color("#144c46")
		button.add_theme_stylebox_override(state, face)
	for ink in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(ink, Color.WHITE)


func _property_button(page: VBoxContainer, action: Dictionary, price: int) -> void:
	var card: bool = action.ID.begins_with("basic:")
	var tag: bool = card or (action.ID == "conquer" and page.get_meta("discount"))
	var compact: bool = page.get_meta("compact")
	var title := "Conquer"
	match action.ID:
		"basic:sijil-penyertaan":
			title = "Sijil Penyertaan" if compact else "Conquer with\nSijil Penyertaan"
		"basic:kabel-kuat":
			title = "Kabel Kuat" if compact else "Conquer with\nKabel Kuat"
		"pay":
			title = "Pay owner"
		"basic:surat-kebenaran":
			title = "Bypass payment\nSurat Kebenaran"
	var button := _button(title, _command.bind(action.ID, version), page)
	button.custom_minimum_size.y = 55 if compact else (79 if card else 70)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.tooltip_text = action.Label
	if action.ID == "pay":
		button.draw.connect(_location_action_mark.bind(button, action.ID))
	_property_face(button, 45 if action.ID == "pay" else 18)
	button.draw.connect(func():
		var font := button.get_theme_font("font")
		var caption := "%d rep" % price if price >= 0 else "Free"
		var w := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		var x := button.size.x - 21 - w
		var y := button.size.y / 2 - 2
		if tag:
			var edge := button.size.x - 12
			button.draw_colored_polygon(PackedVector2Array([Vector2(x - 36, y), Vector2(x - 18, y - 20), Vector2(edge, y - 20), Vector2(edge, y + 20), Vector2(x - 18, y + 20)]), Color("#d6f2df"))
			button.draw_circle(Vector2(x - 19, y), 3.5, Color("#00695f"))
			var t := float(button.get_meta("shimmer", 1.0))
			var glint := Vector2(lerpf(x - 15, edge - 10, t), y - 15)
			button.draw_line(glint, glint + Vector2(-10, 30), Color(1, 1, 1, 0.8 * sin(PI * t)), 8, true)
		button.draw_string(font, Vector2(x, y + 8), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, DARK if tag else Color.WHITE))
	if tag:
		button.create_tween().tween_method(func(t: float):
			button.set_meta("shimmer", t)
			button.queue_redraw(), 0.0, 1.0, 0.85)


func _friendship(game: Dictionary, id: String) -> Dictionary:
	for heroine in (game.Heroines if game.Heroines else []):
		if heroine.ID == id:
			return heroine
	return {}


func _heart_row(parent: Control, count: int, earned: bool) -> Label:
	var hearts := _label(parent, "%d/5" % count, 22, Campus.NAVY)
	hearts.custom_minimum_size.y = 37
	hearts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hearts.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hearts.accessibility_name = "%d of 5 hearts" % count
	hearts.draw.connect(_draw_hearts.bind(hearts, count, true, earned))
	return hearts


func _encounter_heading(parent: VBoxContainer, game: Dictionary, heroine: Dictionary, heading: String, pose: String) -> VBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var reaction := "surprise" if pose == "special" else ""
	if pose == "meet" and int(heroine.Hearts[int(game.Actor)]) < 3:
		reaction = "worry"
	Art.illustration(row, heroine.ID, pose, 112, reaction)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_theme_constant_override("separation", 0)
	row.add_child(identity)
	_label(identity, heading, 19, DARK)
	var partner := int(heroine.Partner)
	var status := HBoxContainer.new()
	status.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_child(status)
	if partner >= 0:
		var badge := TextureRect.new()
		badge.texture = preload("res://commitment.svg")
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.custom_minimum_size.x = 34
		status.add_child(badge)
	var nameplate := _label(status, "Partner · " + game.Players[partner].Name if partner >= 0 else "Unclaimed", 18, Campus.NAVY)
	nameplate.autowrap_mode = TextServer.AUTOWRAP_OFF
	nameplate.custom_minimum_size.x = minf(nameplate.get_minimum_size().x, 184)
	nameplate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return identity


func _encounter_receipt(game: Dictionary, campus: Campus, animate: bool) -> void:
	var result: Dictionary = game.EncounterResult
	var player: Dictionary = game.Players[int(result.Player)]
	var heroine := _friendship(game, result.Heroine)
	var count := int(heroine.Hearts[int(result.Player)])
	var earned := int(result.Amount) > 0
	var romance: bool = result.Mode == "romantic"
	var panel := _float(tray, Rect2(55, 294, 430, 244), CREAM)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := panel.get_theme_stylebox("panel") as StyleBoxFlat
	face.set_border_width_all(3)
	face.border_color = DARK
	face.set_content_margin_all(9)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var pose: String = result.Mode
	var reaction := ""
	if romance:
		pose = "received" if count == 5 else "date"
		reaction = "affection" if count == 5 else "wink"
	elif earned:
		pose = "friendship"
		reaction = "laugh"
	elif pose == "meet" and count < 3:
		reaction = "worry"
	var art := Art.illustration(row, heroine.ID, pose, 122, reaction)
	if animate and pose == "friendship":
		var wave := art.texture
		art.texture = Art.texture(heroine.ID, "meet", wave)
		art.create_tween().tween_callback(art.set_texture.bind(wave)).set_delay(0.35)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lines)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", -1)
	var heading: String = result.Title if result.Mode == "meet" else "%s · %s" % [heroine.Config.Name, str(result.Mode).capitalize()]
	if romance:
		heading = "Romance complete" if count == 5 else "Date · Partners"
	if result.Mode == "item":
		var item_row := HBoxContainer.new()
		lines.add_child(item_row)
		Art.picture(item_row, INVENTORY_ICONS.get(heroine.Config.Heart4Item), Vector2(38, 38))
		_label(item_row, heading, 20, DARK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		_label(lines, heading, 21, Color("#00695f"))
	var hearts := _heart_row(lines, count, earned)
	var actor := _label(lines, "%s earned Heart %d" % [player.Name, count] if earned else "%s · %s" % [player.Name, "Consolation" if result.Mode == "meet" else result.Title], 20, Campus.NAVY)
	if romance:
		actor.text = "%s and %s · Heart %d" % [player.Name, heroine.Config.Name, count]
	actor.max_lines_visible = 1
	actor.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var note: String = result.Reward
	if result.Mode == "item" and int(game.Actor) != int(result.Player):
		note = note.replace(" gives you ", " gives %s " % player.Name)
	if earned:
		var location: Dictionary = game.Locations[int(result.Position)]
		var place := _label(lines, "%s · %s" % [location.Name, str(location.Kind).capitalize()], 18, Campus.NAVY)
		place.max_lines_visible = 1
		place.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var medal := _label(lines, "+%d non-usable rep" % result.Amount, 20, Color("#874b68"))
		if romance:
			note = "Romance perk\n" + heroine.Config.MajorBuff if count == 5 else "Permanent partners\nNext · Confession"
		elif count == 3:
			note = "Friendship perk\n" + heroine.Config.MiniBuff
		elif int(game.Actor) == int(result.Player):
			note = _heart_requirement(heroine, player, count)
		else:
			note = "Friendship advanced"
		if animate:
			medal.modulate = Color("#ffc458")
			medal.create_tween().tween_property(medal, "modulate", Color.WHITE, 0.9)
	var perk := _label(lines, note, 16 if earned else 19, DARK)
	perk.add_theme_constant_override("line_spacing", 0)
	var strip := _style(Color("#dceee8"))
	strip.set_content_margin_all(4)
	if romance:
		strip.bg_color = Color("#f4d9dd") if count == 4 else MINT
		if count == 4:
			perk.draw.connect(func():
				for side in [-1, 1]:
					var tip := Vector2(perk.size.x * (side + 1) / 2, perk.size.y / 2)
					var edge := Vector2(side * -26, 0)
					var rise := Vector2(0, 15)
					perk.draw_colored_polygon([tip - rise, tip + edge - rise, tip + edge * 0.6, tip + edge + rise, tip + rise], Color("#ad4865")))
		if animate:
			var reveal := perk.create_tween()
			perk.modulate.a = 0
			reveal.tween_interval(0.5)
			reveal.tween_property(perk, "modulate:a", 1.0, 0.5)
	perk.add_theme_stylebox_override("normal", strip)
	if animate:
		_friendship_effect(hearts, earned)
	panel.visible = campus.scale == Vector2.ONE
	campus.draw.connect(func(): panel.visible = campus.scale == Vector2.ONE)


func _heart_requirement(heroine: Dictionary, player: Dictionary, count: int) -> String:
	var config: Dictionary = heroine.Config
	if count == 1:
		var stats := PackedStringArray()
		if config.Strength:
			stats.append("Strength %d/%d" % [player.Strength, config.Strength])
		if config.Intelligence:
			stats.append("Intelligence %d/%d" % [player.Intelligent, config.Intelligence])
		return "Heart 2 · " + ", ".join(stats)
	if count == 2:
		return "Heart 3 · " + " or ".join(PackedStringArray(config.Heart3Locations)).replace("-", " ").capitalize()
	return "Friendship complete"


func _friendship_effect(hearts: Label, earned: bool) -> void:
	var motion := hearts.create_tween()
	motion.tween_method(func(t: float):
		hearts.set_meta("progress", t)
		hearts.queue_redraw(), 0.0, 1.0, 1.5 if earned else 0.95)


func _encounter_front(front: VBoxContainer, game: Dictionary, footer: HBoxContainer) -> Button:
	var heroine := _friendship(game, prompt_heroine)
	var count := int(heroine.Hearts[int(game.Actor)])
	var mode: String = game.PromptHeroineMode
	front.add_theme_constant_override("separation", 1)
	var heading := "%s · Consolation" % game.Prompt if mode == "meet" else "%s · %s\n%s" % [heroine.Config.Name, mode.capitalize(), game.Prompt]
	var identity := _encounter_heading(front, game, heroine, heading, mode)
	var hearts := _heart_row(identity, count, false)
	if tray.has_meta("entrance"):
		hearts.visibility_changed.connect(_friendship_effect.bind(hearts, false), CONNECT_ONE_SHOT)
	var description: String = game.PromptDescription
	if mode == "meet" and count in [1, 2]:
		description = _heart_requirement(heroine, game.Players[int(game.Actor)], count) + "\n" + description
	var effect := _label(identity, description, 17, DARK)
	effect.add_theme_constant_override("line_spacing", 0)
	var group := ButtonGroup.new()
	var observed := version
	var confirm := _button("Select one", func():
		var selected := group.get_pressed_button()
		if selected:
			_command(selected.get_meta("command"), observed), footer)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.add_theme_font_size_override("font_size", 18)
	_property_face(confirm, 6)
	confirm.disabled = true
	confirm.add_theme_stylebox_override("disabled", _style(Color("#e2ded3")))
	confirm.add_theme_color_override("font_disabled_color", Color("#506067"))
	for action in game.Actions:
		var choice := _button(action.Label, func():
			confirm.disabled = false
			confirm.text = "Confirm choice", front)
		choice.add_theme_font_size_override("font_size", 17)
		_checked_choice(choice, group, action.ID)
	return confirm


func _confession_stats(config: Dictionary, player: Dictionary) -> String:
	if config.Heart5Strength:
		return "%d/%d Strength" % [player.Strength, config.Heart5Strength]
	return "%d/%d Intelligence" % [player.Intelligent, config.Heart5Intelligence]


func _romance_review(game: Dictionary, command: String, origin: Button) -> void:
	var confession := command.begins_with("romance:confession:")
	var heroine := _friendship(game, command.get_slice(":", 2))
	var config: Dictionary = heroine.Config
	var actor := int(game.Actor)
	var player: Dictionary = game.Players[actor]
	var page := VBoxContainer.new()
	screen.add_child(page)
	page.hide()
	pages[command] = page
	var header := HBoxContainer.new()
	page.add_child(header)
	var back := _button("‹ Back", func():
		_section("Actions")
		origin.grab_focus(), header)
	_style_command(back)
	var private_tag := _label(header, "Private", 19, DARK)
	private_tag.add_theme_stylebox_override("normal", _style(MINT))
	private_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var inspect := _button("Inspect", func():
		card_inspecting = true
		card_inspect_button = header.get_child(-1)
		_select_heroine(game.Heroines.find(heroine), heroine_selector, heroine_entries)
		_section("Details"), header)
	inspect.set_meta("return_page", command)
	_style_command(inspect)
	for tab in header.get_children():
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 60

	var front := VBoxContainer.new()
	page.add_child(front)
	var heading := HBoxContainer.new()
	front.add_child(heading)
	Art.illustration(heading, heroine.ID, "listening" if confession else "date", 116)
	var title := VBoxContainer.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("separation", 4)
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_child(title)
	_label(title, config.Name, 22, Color("#874b68"))
	_label(title, "Confession" if confession else "Date Invitation", 24, Color("#00695f"))
	_label(title, "%s · %s" % [player.Name, game.Locations[int(player.Position)].Name], 18, DARK)
	_heart_row(title, int(heroine.Hearts[actor]), false)
	var cost := "Spend card"
	var commitment := "%s and %s become\npermanent partners." % [player.Name, config.Name]
	if confession:
		cost += " · " + _confession_stats(config, player)
		commitment = "%s and %s · Partners\nUnlock the romance perk." % [player.Name, config.Name]
	elif config.Heart4ItemCount:
		cost += " + %d %s" % [config.Heart4ItemCount, str(config.Heart4Item).replace("-", " ").capitalize()]
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	var confirm := _button("Confess" if confession else "Confirm date", _command.bind(command, version), footer)
	var choice := _button("%s · Next heart %d\n%s" % [config.Name, 5 if confession else 4, cost], func(): confirm.grab_focus(), front)
	_checked_choice(choice, ButtonGroup.new(), command)
	choice.button_pressed = true
	choice.add_theme_font_size_override("font_size", 19)
	_label(front, commitment, 18, Color("#874b68"))
	var reverse := _card_back("heroine")
	reverse.custom_minimum_size.y = 230
	page.add_child(reverse)
	reverse.hide()
	page.add_child(footer)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_property_face(confirm, 6)
	var flip := _button("Card back", func():
		_card_feedback(true)
		front.visible = not front.visible
		reverse.visible = not front.visible
		confirm.visible = front.visible, footer)
	_style_command(flip)
	flip.custom_minimum_size.x = 110
	flip.pressed.connect(func(): flip.text = "Card back" if front.visible else "Card front")


func _debt_change(game: Dictionary) -> String:
	var result: Dictionary = game.DebtResult
	match result.Kind:
		"appeal":
			return "Surat Rayuan · Debt reduced by %d" % result.Amount
		"surrender":
			return "%s released · +%d rep" % [game.Locations[int(result.Position)].Name, result.Amount]
	return "Accepted %d debt" % result.Amount


func _debt_receipt(game: Dictionary, campus: Campus, animate: bool) -> void:
	var pending: bool = game.Phase == "reconcile"
	var seat := int(game.ReconciliationPlayer if pending else game.DebtResult.Player)
	var player: Dictionary = game.Players[seat]
	var negative := int(player.Reputation) < 0
	var panel := _float(tray, Rect2(94, 315, 352, 144), CREAM)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := VBoxContainer.new()
	panel.add_child(lines)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := "Debt settled" if negative else "Debt cleared"
	if pending:
		title = "%d rep owed" % game.ReconciliationDebt
	var head := _label(lines, "P%d · %s" % [seat + 1, title], 25, Color("#923b32") if negative or pending else DARK)
	if game.has("DebtResult"):
		_label(lines, _debt_change(game), 18, Campus.NAVY)
		if animate:
			head.modulate = Color("#73ebbc")
			head.create_tween().tween_property(head, "modulate", Color.WHITE, 0.7)
	var detail := _label(lines, "%s · %d usable rep" % [player.Name, player.Reputation], 21, Campus.NAVY)
	detail.max_lines_visible = 2
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail.add_theme_stylebox_override("normal", _style(Color("#f7ddd1") if negative else Color("#dceee8")))
	campus.draw.connect(func(): panel.visible = campus.scale == Vector2.ONE)


func _debt_sheet(page: VBoxContainer, game: Dictionary) -> void:
	page.set_meta("property_sheet", true)
	page.add_theme_constant_override("separation", 6)
	var seat := int(game.ReconciliationPlayer)
	var debt := int(game.ReconciliationDebt)
	var total := int(game.ClaimableReputation[seat])
	var back: Button = page.get_child(0)
	var row := HBoxContainer.new()
	page.add_child(row)
	var purse := TextureRect.new()
	purse.texture = preload("res://torn-purse.svg")
	purse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(purse)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	_label(text, "You owe %d rep" % debt, 22, Color("#923b32"))
	_label(text, "%d claimable" % total, 18, DARK)
	back.reparent(row)
	back.text = "‹ Menu"
	back.custom_minimum_size.x = 91
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	var meter := ProgressBar.new()
	meter.show_percentage = false
	meter.custom_minimum_size.y = 12
	meter.max_value = debt
	meter.value = total
	meter.add_theme_stylebox_override("background", _style(Color("#d48771")))
	meter.add_theme_stylebox_override("fill", _style(Color("#00695f")))
	page.add_child(meter)
	var height := 120
	if game.has("DebtResult"):
		var relief := _label(page, _debt_change(game), 18, DARK)
		relief.add_theme_stylebox_override("normal", _style(Color("#dceee8")))
		height += 44
	var offers: Dictionary = game.get("SurrenderOffers", {})
	for action in game.Actions:
		if offers.has(action.ID):
			continue
		var caption := "Use Surat Rayuan · Up to 100 off" if action.ID == "reconcile:appeal" else "Keep card · Accept −%d rep" % debt
		_property_face(_button(caption, _command.bind(action.ID, version), page), 6)
		height += 72
	if not offers.is_empty():
		_label(page, "Surrender ends your ownership", 19, Campus.NAVY)
		var list := ScrollContainer.new()
		list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		list.follow_focus = true
		list.custom_minimum_size.y = 72 * mini(2, offers.size())
		page.add_child(list)
		var choices := VBoxContainer.new()
		choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(choices)
		var group := ButtonGroup.new()
		var observed := version
		var confirm := _button("Select a location", func():
			var selected := group.get_pressed_button()
			if selected:
				_command(selected.get_meta("command"), observed), page)
		_property_face(confirm, 6)
		confirm.disabled = true
		confirm.add_theme_stylebox_override("disabled", _style(Color("#e2ded3")))
		confirm.add_theme_color_override("font_disabled_color", Color("#506067"))
		for action in game.Actions:
			if not offers.has(action.ID):
				continue
			var offer: Dictionary = offers[action.ID]
			var space: Dictionary = game.Locations[int(offer.Position)]
			var choice := _button("%s\nClaim %d rep · Price %d" % [space.Name, offer.Claim, space.Price], func():
				confirm.disabled = false
				confirm.text = "Surrender · Claim %d rep" % offer.Claim, choices)
			_checked_choice(choice, group, action.ID)
			choice.custom_minimum_size.y = 68
			choice.add_theme_font_size_override("font_size", 19)
		height += 112 + int(list.custom_minimum_size.y)
	page.set_meta("fight_sheet", ceili(height / 2.0))


func _checked_choice(choice: Button, group: ButtonGroup, command: String) -> void:
	choice.toggle_mode = true
	choice.button_group = group
	choice.set_meta("command", command)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var face := _style(Color("#d2eee4") if "pressed" in state else Color("#f4ecd9"))
		face.content_margin_left = 43
		choice.add_theme_stylebox_override(state, face)
	for ink in ["font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		choice.add_theme_color_override(ink, DARK)
	choice.draw.connect(func():
		var p := Vector2(23, choice.size.y / 2)
		choice.draw_rect(Rect2(p - Vector2(12, 12), Vector2(24, 24)), DARK, false, 2)
		if choice.button_pressed:
			choice.draw_polyline([p + Vector2(-8, 0), p + Vector2(-2, 6), p + Vector2(9, -8)], DARK, 4, true))


func _card_front(front: VBoxContainer, context: VBoxContainer, game: Dictionary) -> void:
	_label(front, game.Prompt, 22, DARK)
	var description: String = game.PromptDescription
	var art_scene: TextureRect
	var illustration: Texture2D = ACTION_ART.get(game.get("PromptCardID", "")) if card_category == "action" else null
	if illustration == null and game.Prompt == "Jalan Pintas":
		var scene := TextureRect.new()
		scene.texture = preload("res://shortcut.svg")
		scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scene.stretch_mode = TextureRect.STRETCH_SCALE
		scene.custom_minimum_size.y = 94
		front.add_child(scene)
	else:
		var texture: Texture2D = preload("res://selected.svg")
		if illustration != null:
			texture = illustration
			var mode: String = game.get("PromptActionMode", "")
			description = "%s · %s" % [mode.capitalize() if mode != "" else "Instant", description]
		else:
			if card_category == "action":
				texture = INVENTORY_ICONS.get(game.get("PromptActionMode", ""), INVENTORY_ICONS.instant)
			match game.Prompt:
				"Bas Sekolah": texture = preload("res://bas-sekolah.svg")
				"Tertinggal Buku": texture = preload("res://tertinggal-buku.svg")
				"Salah Jalan": texture = preload("res://salah-jalan.svg")
		var art := _card_art(texture, Color("#874b68"))
		art_scene = art.get_child(0) as TextureRect
		art_scene.custom_minimum_size.y = 60
		front.add_child(art)
	var effect := _label(front, description, 17, DARK)
	# Measure at the Actions column width before a scrollbar can narrow it.
	if illustration != null and game.get("PromptActionMode", "") != "":
		effect.add_theme_constant_override("line_spacing", 0)
		effect.size.x = 306
		if effect.get_line_count() > 3:
			art_scene.custom_minimum_size.y = 36
		front.add_theme_constant_override("separation", 2)
		context.add_theme_constant_override("separation", 2)


func _decisions(game: Dictionary) -> void:
	if field and game.Phase == "reconcile":
		card_frame = false
		if game.Actions:
			_debt_sheet(_category("Actions"), game)
		return
	var card_actions: Array[Button] = []
	card_category = str(game.get("PromptCategory", ""))
	prompt_heroine = str(game.get("PromptHeroine", ""))
	card_frame = field != null and card_category in ["action", "heroine"] and game.get("Prompt", "") != "" and not game.Actions.is_empty()
	var context := screen
	if field and game.Actions and game.Phase not in ["roll", "end"]:
		context = _category("Actions")
	if field and game.Phase == "adjust" and game.Actions:
		context.set_meta("location_plate", true)
		var natural := HBoxContainer.new()
		context.add_child(natural)
		Art.picture(natural, Art.texture("yaz", "portrait"), Vector2(46, 46))
		_label(natural, "%s  ·  Natural %s" % [_buff_name(game, "yaz"), _roll_pair(game.Roll.Throws.back(), game.Roll.SingleDie)], 20, CREAM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var costs: Dictionary = game.get("ConquestCosts", {})
	var property_sheet: bool = field != null and (not costs.is_empty() or game.has("VisitCost"))
	if property_sheet:
		var pos := int(game.Players[int(game.Actor)].Position)
		var notes := _property_notes(game, pos)
		var entry: Dictionary = game.get("FightEntryCosts", {})
		if not game.has("FightOffers") and not entry.is_empty():
			var need := "Fight requires %d usable rep" % entry.fight
			if entry.has("basic:hak-istimewa"):
				need += "\nWith Hak Istimewa · %d rep" % entry["basic:hak-istimewa"]
			notes.append(need)
		_property_header(context, game, notes)
		if game.has("FightOffers"):
			_fight_sheet(context, game, pos)

	if game.get("Prompt", "") != "":
		if card_frame:
			var front := VBoxContainer.new()
			context.add_child(front)
			var footer: Container = context
			if prompt_heroine != "":
				footer = HBoxContainer.new()
				context.add_child(footer)
				card_actions.append(_encounter_front(front, game, footer))
			else:
				_card_front(front, context, game)
			var reverse := _card_back(card_category)
			context.add_child(reverse)
			reverse.hide()
			var flip_title := "Card back" if prompt_heroine != "" else "Show card back"
			var flip := _button(flip_title, func():
				_card_feedback(true)
				front.visible = not front.visible
				reverse.visible = not front.visible
				for button in card_actions:
					button.visible = front.visible
			, footer)
			_style_command(flip)
			if prompt_heroine != "":
				flip.custom_minimum_size.x = 105
				flip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				flip.size_flags_stretch_ratio = 0.65
			flip.pressed.connect(func(): flip.text = "Show card front" if reverse.visible else flip_title)
		else:
			_label(context, game.Prompt, 19, GOLD)
			if game.get("PromptDescription", "") != "":
				_label(context, game.PromptDescription, 16, MINT)
	if game.get("InspectedPlayer", "") != "":
		_label(context, "Private snapshot · %s" % game.InspectedPlayer, 21, CREAM)
		var inspected: Dictionary = game.get("InspectedCards", {})
		if inspected.is_empty():
			_label(context, "No usable Action cards", 19, Color.WHITE)
		for card in inspected:
			_label(context, "%s × %d" % [card, inspected[card]], 19)
	if game.Actions:
		var actions: Array = game.Actions.duplicate()
		if card_frame and prompt_heroine != "":
			actions.clear()
		elif game.has("PendingFight"):
			_loss_choices(context, game)
			actions.clear()
		elif property_sheet and context.has_meta("fight_sheet"):
			for action in game.Actions:
				if game.FightOffers.has(action.ID) or action.ID in ["pay", "basic:surat-kebenaran"]:
					actions.erase(action)
		elif property_sheet:
			for action in game.Actions:
				if costs.has(action.ID):
					_property_button(context, action, int(costs[action.ID]))
				elif action.ID == "pay":
					_property_button(context, action, int(game.VisitCost))
				elif action.ID == "basic:surat-kebenaran":
					_property_button(context, action, -1)
				else:
					continue
				actions.erase(action)
		for action in actions:
			var action_id: String = action.ID
			if action_id == "end":
				roll_button = _primary(action.Label, _command.bind(action.ID, version))
			elif action_id == "roll":
				roll_button = _primary(action.Label, _command.bind(action.ID, version))
				var dice := AtlasTexture.new()
				dice.atlas = Campus.KIT
				dice.region = Campus.DICE
				roll_button.icon = dice
				spinner.position.x = 1
				roll_button.add_theme_constant_override("icon_max_width", 68)
				roll_button.add_theme_constant_override("h_separation", 12)
				roll_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			else:
				var parent := context
				if field and action_id.begins_with("select:class:"):
					parent = _category("Class")
				elif field and action_id.begins_with("select:house:"):
					parent = _category("House")
				elif field:
					parent = _category("Actions")
				if field and action_id.begins_with("romance:"):
					parent.set_meta("partners", true)
					var invite := _button(action.Label, _section.bind(action_id), parent)
					_style_command(invite)
					_romance_review(game, action_id, invite)
					continue
				var button := _button(action.Label, _command.bind(action.ID, version), parent)
				if property_sheet and action_id == "skip-location":
					button.draw.connect(_location_action_mark.bind(button, action_id))
					_style_command(button)
					button.add_theme_stylebox_override("normal", _style(Color("#ebe4cb")))
					button.add_theme_font_size_override("font_size", 20)
					if context.get_meta("compact"):
						button.custom_minimum_size.y = 55
					continue
				if action_id == "roll:reroll":
					button.draw.connect(func():
						var c := Vector2(20, button.size.y / 2)
						button.draw_arc(c, 12, -2.4, 2.4, 20, DARK, 2.0, true)
						button.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), DARK, false, 1.5)
						button.draw_circle(c, 1.5, DARK))
				if card_frame and parent == context:
					card_actions.append(button)
				if not masthead.visible:
					_style_command(button)
					if card_frame:
						button.add_theme_stylebox_override("normal", _style(Color("#00695f")))
						button.add_theme_stylebox_override("hover", _style(Color("#008578")))
						button.add_theme_color_override("font_color", Color.WHITE)
						button.add_theme_color_override("font_hover_color", Color.WHITE)
						button.add_theme_color_override("font_focus_color", Color.WHITE)
						if card_frame:
							button.add_theme_stylebox_override("pressed", _style(Color("#00443e")))
							var focus := _style(Color.TRANSPARENT)
							focus.set_border_width_all(4)
							focus.border_color = Color.WHITE
							button.add_theme_stylebox_override("focus", focus)
	elif not field and game.Phase not in ["finished", "setup"]:
		var actors := PackedStringArray()
		if game.DecisionMakers:
			for seat in game.DecisionMakers:
				actors.append(game.Players[int(seat)].Name)
		_label(screen, "Waiting for " + ", ".join(actors) if not actors.is_empty() else "Waiting for the next decision…")


func _board(game: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 2 if field else 3
	screen.add_child(grid)
	for index in game.Locations.size():
		var location: Dictionary = game.Locations[index]
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(146 if field else 160, 73)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _style(CREAM))
		grid.add_child(tile)
		var lines := PackedStringArray([location.Name, "%s • %d rep" % [location.Kind, location.Price]])
		var owner := int(game.Owners[index])
		if owner >= 0:
			lines.append("Owner: " + game.Players[owner].Name)
		lines.append_array(_property_notes(game, index))
		for p in game.Players:
			if p.Position == index:
				lines.append("• " + p.Name)
		_label(tile, "\n".join(lines), 15, DARK)
