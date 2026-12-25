extends Control

const Art = preload("res://heroine_art.gd")
const CardHand = preload("res://card_hand.gd")
const Campus = preload("res://campus.gd")
const CREAM := Color("#fff7df")
const GOLD := Color("#ffcb70")
const DARK := Color("#103932")
const MINT := Color("#a1dfc3")

const ABILITY_DESCRIPTIONS := {
	"the-scholar": "Start smarter but physically weaker.",
	"the-athlete": "Start stronger but less book-smart.",
	"high-roller": "Get an extra roll at the start of each turn. Keep the higher one.",
	"one-and-only": "Meet your chosen heroine more often. Only she can be your partner.",
	"social-butterfly": "Make friends faster, but you can’t date.",
	"rich-kid": "Start with more reputation to spend.",
	"king-of-the-hill": "Win fights more easily when defending your property.",
	"school-bully": "Win fights more easily when attacking a rival’s property.",
	"comeback-kid": "Grow stronger and smarter when you lose a fight over a rival’s property.",
	"teachers-pet": "Earn more reputation from school events."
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
var bot_steps: Array[Dictionary] = []
var bot_pause := 0.0
var board_motion: Tween
var auto_pass := ""
var pass_delay := 0.0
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
var profile_origin: Button
var heroine_selected := 0
var wide_encounter := false
var heroine_selector: HBoxContainer
var heroine_entries: VBoxContainer
var prompt_heroine := ""
var card_glint_version := -1
var last_active_seat := -1
var last_roll_signature := ""
var last_roll_room := ""
var last_roll_seat := -1
var last_roll_phase := ""
var last_roll_position := -1
var last_anticlockwise := false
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
func _global_reactions(parent: Control, event: Dictionary, players: Array, heroines: Array, compact := false) -> void:
	var rows := {}
	for result in event.get("Reactions", []):
		var seat := int(result.Player)
		# Announcements show your illustrations and everyone's results.
		# History keeps each player's full set of illustrations.
		if event.has("Viewer") and seat != int(event.Viewer):
			continue
		if not rows.has(seat):
			var group: BoxContainer = HBoxContainer.new() if compact else VBoxContainer.new()
			parent.add_child(group)
			var title := _label(group, players[seat].Name, 17, DARK)
			if compact:
				title.custom_minimum_size.x = 94
				title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			title.add_theme_stylebox_override("normal", _style(MINT))
			var strip := HBoxContainer.new()
			strip.alignment = BoxContainer.ALIGNMENT_CENTER
			strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		Art.picture(cell, art, Vector2(34, 36) if compact else Vector2(48, 84))
		var caption := str(result.Heroine).capitalize()
		for heroine in heroines:
			if heroine.ID == result.Heroine:
				caption = heroine.Config.Name
				break
		if not event.has("Viewer"):
			caption += "\nHeart %d" % count
		if result.Kind == "farewell":
			caption += ("\n+%d" if compact else "\n+%d rep") % result.get("Amount", 0)
		var tag := _label(cell, caption, 15, DARK)
		tag.add_theme_stylebox_override("normal", _style(CREAM))


func _card_shade(parent: Control) -> ColorRect:
	var shade := ColorRect.new()
	shade.color = Color("#08192799")
	shade.hide()
	parent.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visibility_changed.connect(func():
		if shade.is_visible_in_tree():
			shade.create_tween().tween_property(shade, "modulate:a", 1.0, 0.18).from(0.0))
	return shade


# The log uses quantities and item IDs, while the announcement uses display names.
func _described_award(summary: String, outcome: String) -> bool:
	var reward := outcome.to_lower().trim_prefix("+").trim_prefix("moved to ")
	if reward.begins_with("received "):
		reward = reward.trim_prefix("received ").replace("-", " ")
		# Fixed usable cards are named in the summary but hidden in the public log.
		if reward in ["1 action card", "an action card"]:
			return summary.begins_with("everyone receives ") or summary.ends_with(" per member.")
		if reward.begins_with("1 "):
			reward = reward.trim_prefix("1 ")
		elif reward.begins_with("2 "):
			reward = "two " + reward.trim_prefix("2 ")
		elif reward.begins_with("3 "):
			reward = "three " + reward.trim_prefix("3 ")
	return (" " + summary.replace(".", " ") + " ").contains(" " + reward + " ")


func _global_private_text(event: Dictionary, detail: String) -> String:
	var text := detail.strip_edges()
	if not text.begins_with("Received "):
		return text
	var summary := str(event.get("Description", "")).get_slice("\n", 0).to_lower()
	var cards := PackedStringArray()
	for card in text.trim_prefix("Received ").split(" Received ", false):
		if not _described_award(summary, "Received " + card):
			cards.append(card)
	return "" if cards.is_empty() else "Received " + " · ".join(cards)


# Keep individual outcomes together. History retains every original line.
func _global_receipts(front: Control, event: Dictionary, players: Array) -> void:
	var names: Array = players.map(func(player): return player.Name)
	# A player name can be a prefix of someone else's.
	names.sort_custom(func(a, b): return a.length() > b.length())
	var rows := {}
	var summary := str(event.get("Description", "")).get_slice("\n", 0).to_lower()
	var winner := false
	for detail in event.get("Details", []):
		var line := str(detail)
		if line == event.Title:
			continue
		if line.begins_with("Winning "):
			winner = true
			continue
		var owner := ""
		for name in names:
			if line.begins_with(name + " "):
				owner = name
				line = line.trim_prefix(name + " ")
				break
		if not rows.has(owner):
			rows[owner] = []
		rows[owner].append(line)
	# Keep bonuses and exceptions even when the base reward is shared.
	# The sports camp logs a combined total for the shared and winning-house awards.
	if winner and summary == "everyone gains 1 strength. a random house gains another 1 strength per member.":
		for n in names:
			if rows.has(n):
				rows[n].erase("+1 Strength")
				rows[n].erase("+2 Strength")
	var recipients := names
	if winner and summary.ends_with(" per member.") and not summary.begins_with("everyone "):
		recipients = names.filter(func(n): return rows.has(n))
	elif not summary.begins_with("everyone "):
		recipients = []
	if not recipients.is_empty():
		for outcome in rows.get(recipients[0], []).duplicate():
			if _described_award(summary, outcome) and recipients.all(func(n): return rows.get(n, []).has(outcome)):
				for n in recipients:
					rows[n].erase(outcome)
	var list: VBoxContainer
	for owner in rows:
		var rewards := PackedStringArray()
		for outcome in rows[owner]:
			var text := str(outcome).replace("reputation", "rep").replace(" and received an Action card", " · +1 Action card")
			text = text.replace(" non-usable rep from farewell", " rep").trim_prefix("earned ")
			if text.begins_with("received "):
				text = text.trim_prefix("received ").replace("-", " ")
				if text.begins_with("an ") or text.begins_with("one "):
					text = "1 " + text.split(" ", true, 1)[1]
				text = "+" + text
			if event.has("Reactions") and text.begins_with("reached Heart ") and text.contains(" with ") and text.contains(" and gained "):
				text = text.get_slice(" with ", 1).replace(" and gained ", " +")
			if text.begins_with("gained "):
				text = "+" + text.trim_prefix("gained ")
			rewards.append(text.replace(" from Teacher's Pet", " · Teacher’s Pet"))
		if rewards.is_empty():
			continue
		if not list:
			list = VBoxContainer.new()
			front.add_child(list)
		var receipt := _label(list, (owner + "  " + " · ".join(rewards)).strip_edges(), 18, DARK)
		var paper := _style(Color("#dceee8"))
		paper.set_content_margin_all(6)
		receipt.add_theme_stylebox_override("normal", paper)


func _show_next_global_announcement() -> void:
	if (board_motion and board_motion.is_running()) or global_wait_cancel_release or is_instance_valid(global_dialog) or pending_global_announcements.is_empty():
		return
	var event: Dictionary = pending_global_announcements.pop_front()
	global_dialog = AcceptDialog.new()
	global_dialog.borderless = true
	global_dialog.get_label().hide()
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size.x = 420
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	global_dialog.add_child(scroller)
	var front := VBoxContainer.new()
	front.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	front.add_theme_constant_override("separation", 9)
	scroller.add_child(front)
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
	# The calendar and history keep the full competition thresholds.
	var summary := str(event.get("Description", "")).get_slice("\n", 0)
	if event.Title == "Peperiksaan Pertengahan Tahun":
		summary = "Results by Intelligence"
	elif event.Title == "Peperiksaan Akhir Tahun":
		summary = "Eligible players can now use romance cards anywhere."
	if not summary.is_empty():
		_label(front, summary, 20, Campus.NAVY)
	if event.has("Reactions"):
		var reactions := VBoxContainer.new()
		front.add_child(reactions)
		_global_reactions(reactions, event, event.Players, event.Heroines, event.Reactions.size() > 1)
	var private_detail := _global_private_text(event, event.get("PrivateDetail", ""))
	if not private_detail.is_empty():
		var receipt := PanelContainer.new()
		var strip := _style(Color("#dceee8"))
		strip.set_content_margin_all(12)
		receipt.add_theme_stylebox_override("panel", strip)
		front.add_child(receipt)
		var award := VBoxContainer.new()
		receipt.add_child(award)
		_label(award, "Private · " + account_name, 20, Color("#00695f"))
		_label(award, private_detail, 22, Campus.NAVY)
	for route in event.get("Transfers", []):
		_transfer_stream(front, int(route.From), int(route.To))
	_global_receipts(front, event, event.Players)
	var dismiss := global_dialog.get_ok_button()
	dismiss.text = "Dismiss"
	var frame := _style(CREAM)
	frame.set_border_width_all(3)
	frame.border_color = DARK
	frame.set_corner_radius_all(16)
	frame.set_content_margin_all(20)
	global_dialog.add_theme_stylebox_override("panel", frame)
	dismiss.custom_minimum_size = Vector2(196, 72)
	dismiss.add_theme_font_size_override("font_size", 20)
	var face := _style(Color("#00695f"))
	face.set_corner_radius_all(18)
	face.set_content_margin_all(22)
	face.content_margin_left = 53
	face.content_margin_right = face.content_margin_left
	face.border_width_bottom = 5
	face.border_color = DARK
	dismiss.add_theme_stylebox_override("normal", face)
	var hover := face.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#087e70")
	dismiss.add_theme_stylebox_override("hover", hover)
	var down := face.duplicate() as StyleBoxFlat
	down.bg_color = DARK
	down.border_width_bottom = 1
	dismiss.add_theme_stylebox_override("pressed", down)
	dismiss.add_theme_color_override("font_color", Color.WHITE)
	dismiss.add_theme_color_override("font_hover_color", Color.WHITE)
	dismiss.add_theme_color_override("font_pressed_color", Color.WHITE)
	global_blocker = _card_shade(self)
	global_blocker.z_index = 5
	global_blocker.show()
	global_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	global_blocker.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and is_instance_valid(global_dialog):
			global_dialog.grab_focus())
	add_child(global_dialog)
	global_dialog.confirmed.connect(_finish_global_announcement)
	global_dialog.canceled.connect(_finish_global_announcement)
	# Wrap at the final width before fitting the dialog around its content.
	var dialog := global_dialog
	var fit := func():
		if dialog != global_dialog or not dialog.visible:
			return
		scroller.custom_minimum_size.y = minf(405, front.size.y)
		var height := ceili(dialog.get_contents_minimum_size().y)
		if dialog.size.y != height:
			dialog.popup_centered(Vector2i(460, height))
	front.resized.connect(fit, CONNECT_DEFERRED)
	dialog.popup_centered()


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
	if pending_global_announcements.is_empty() and board_motion and board_motion.is_valid() and not board_motion.is_running():
		board_motion.play()
	if pending_global_announcements.is_empty() and is_instance_valid(result_heading):
		_reveal_result(result_heading)
	if pending_global_announcements.is_empty() and is_instance_valid(roll_button) and roll_button.visible and not scroll.visible:
		roll_button.call_deferred("grab_focus")
	call_deferred("_show_next_global_announcement")


func _clear() -> void:
	auto_pass = ""
	if board_motion:
		board_motion.kill()
		board_motion = null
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
		profile_origin = null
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
	_reset_bot_steps()
	_clear_outage()
	status.text = ""
	if busy:
		request.cancel_request()
		busy = false
	_clear()
	room = ""
	profile_origin = null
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
func _entry_paper(with_scroll: bool, setup: bool = false, picker := false) -> VBoxContainer:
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
			scroller.offset_top = 12 if picker else 45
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
	if picker:
		var fit_header := func():
			header_style.content_margin_top = 4 if login_surface.size.y < 900 else 20
			header_style.content_margin_bottom = header_style.content_margin_top
		login_surface.resized.connect(fit_header)
		fit_header.call()
	else:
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


func _save_setup_draft(draft: Dictionary) -> void:
	var config := ConfigFile.new()
	config.set_value("student", "draft", draft)
	if config.save(_setup_path()) != OK:
		status.text = "Keep this page open. Your choices couldn’t be saved on this device."


func _setup_focus(game: Dictionary, draft: Dictionary, id: String) -> void:
	if busy:
		return
	draft.heroine = id
	_save_setup_draft(draft)
	_clear()
	_setup_screen(game, false, draft)


func _setup_screen(game: Dictionary, choosing_focus := false, draft: Dictionary = {}) -> void:
	var actor := int(game.Actor)
	var actions: Array = game.Actions if game.Actions else []
	var category := "ready" if actions.is_empty() else str(actions[0].ID).get_slice(":", 1)
	if game.Players[actor].get("Ability", "") == "" and game.has("SetupStats"):
		var config := ConfigFile.new()
		if draft.is_empty() and config.load(_setup_path()) == OK:
			draft = config.get_value("student", "draft", {})
		draft.erase("step")
		category = "combined"
		if choosing_focus:
			category = "heroine"
			actions = []
			for heroine in (game.Heroines if game.Heroines else []):
				actions.append({"ID": "select:heroine:" + heroine.ID, "Label": heroine.Config.Name,
					"callback": _setup_focus.bind(game, draft, heroine.ID)})
	else:
		# Partially confirmed seats finish their existing server actions.
		actions = actions.duplicate(true)
		for action in actions:
			action.callback = _command.bind(action.ID, version)
	_setup_choice_surface(game, actions, category, draft)
	var footer: Control = screen
	if category in ["combined", "heroine"]:
		footer = HBoxContainer.new()
		footer.add_theme_constant_override("separation", 12)
		screen.add_child(footer)
	var back := _button("Return to menu", _lobby, footer)
	if category in ["combined", "heroine"]:
		_style_command(back)
		back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		back.add_theme_stylebox_override("normal", _style(Color("#e2e9db")))
	_vote_controls(game, footer)


func _setup_profile(content: VBoxContainer, game: Dictionary, draft: Dictionary) -> void:
	var observed := version
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	content.add_child(controls)
	var focus := _entry_button("Choose focus", func():
		if not busy:
			_clear()
			_setup_screen(game, true, draft)
	, controls, true)
	focus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var confirm := _entry_button("Confirm & Ready", func():
		var choices := [draft.ability, draft.get("heroine", ""), draft.house, draft["class"]]
		_command("setup:" + JSON.stringify(choices), observed)
	, controls)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var update := func():
		var needs_focus: bool = draft.get("ability") == "one-and-only"
		if not needs_focus:
			draft.erase("heroine")
		focus.visible = needs_focus
		if needs_focus:
			focus.text = "Focus: " + _buff_name(game, draft.heroine) if draft.has("heroine") else "Choose focus"
		confirm.visible = not needs_focus or draft.has("heroine")
	for category in ["ability", "house", "class"]:
		_setup_picker(content, game, category, draft, update)
	content.move_child(controls, -1)
	update.call()


func _setup_choice_surface(game: Dictionary, actions: Array, category: String, draft: Dictionary) -> void:
	masthead.hide()
	var picker := category in ["combined", "heroine"]
	var body := _entry_paper(true, true, picker)
	var brand: VBoxContainer = body.get_meta("brand")
	var identity := HBoxContainer.new()
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_child(identity)
	if picker:
		identity.add_theme_constant_override("separation", 9)
		var heading := _label(identity, "  Choose focus" if category == "heroine" else "  Student setup", 25, CREAM)
		heading.autowrap_mode = TextServer.AUTOWRAP_OFF
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var actor := int(game.Actor)
	var mark := _seat_mark(actor)
	mark.custom_minimum_size = Vector2(30, 30)
	identity.add_child(mark)
	var seat_name := _label(identity, "%s · You" % game.Players[actor].Name, 17, CREAM)
	seat_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	if picker:
		seat_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		seat_name.clip_text = true
		seat_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		seat_name.custom_minimum_size.x = 152
	var inset := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 18)
	body.add_child(inset)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	inset.add_child(content)
	if picker:
		if category == "heroine":
			_setup_focus_choices(content, game, actions, draft)
		else:
			_setup_profile(content, game, draft)
		status.add_theme_color_override("font_color", Color("#893328"))
		status.reparent(content)
		screen.reparent(content)
		var fit := func():
			var compact := login_surface.size.y < 900
			content.add_theme_constant_override("separation", 2 if compact else 10)
			for side in ["top", "bottom"]:
				inset.add_theme_constant_override("margin_" + side, 3 if compact else 14)
		login_surface.resized.connect(fit)
		fit.call()
		return
	if category == "ready":
		_entry_label("Setup complete", 27, content)
		_setup_selection_summary(content, game, actor)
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
	else:
		_entry_label("Choose your " + category, 27, content)
		for action in actions:
			_entry_button(action.Label, action.callback, content)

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


func _setup_focus_choices(content: VBoxContainer, game: Dictionary, actions: Array, draft: Dictionary) -> void:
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
	if not draft.is_empty():
		_entry_button("Back to setup", func():
			_clear()
			_setup_screen(game, false, draft)
		, content, true)


func _setup_selection_summary(content: VBoxContainer, game: Dictionary, actor: int) -> void:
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


func _school_mark(category_id: String, choice_id: String, choice_name: String) -> Control:
	var shield := Control.new()
	shield.custom_minimum_size = Vector2(90, 68) if category_id == "class" else Vector2(49, 68)
	shield.draw.connect(func():
		var ink := Color("#174d43")
		if category_id == "class":
			shield.draw_rect(Rect2(0, 12, 90, 44), Color("#b7c8ca"))
			shield.draw_rect(Rect2(0, 12, 90, 44), ink, false, 2)
			shield.draw_rect(Rect2(5, 20, 80, 28), Color("#fff7e5"))
			shield.draw_string(ThemeDB.fallback_font, Vector2(5, 40), choice_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 80, 17, ink)
			return
		shield.draw_set_transform(Vector2.ZERO, 0, Vector2(0.9, 0.9))
		var outer := PackedVector2Array([Vector2(5, 7), Vector2(50, 7), Vector2(50, 40), Vector2(45, 54), Vector2(27, 69), Vector2(10, 54), Vector2(5, 40)])
		var shield_color := Color("#d2ac69")
		if choice_id == "pewira":
			shield_color = Color("#9bbac4")
		elif choice_id == "pendekar":
			shield_color = Color("#b5c6a1")
		elif choice_id == "pahlawan":
			shield_color = Color("#d2b3a5")
		shield.draw_colored_polygon(outer, shield_color)
		shield.draw_polyline(outer + PackedVector2Array([outer[0]]), ink, 2, true)
		if choice_id == "pewira":
			for x in [18, 27, 36]:
				shield.draw_line(Vector2(x, 18), Vector2(x, 49), ink, 3)
		elif choice_id == "pendekar":
			shield.draw_circle(Vector2(27, 34), 13, Color("#5c8069"))
			shield.draw_circle(Vector2(27, 34), 6, Color("#e3ebd9"))
		elif choice_id == "pahlawan":
			shield.draw_colored_polygon(PackedVector2Array([Vector2(27, 18), Vector2(40, 34), Vector2(27, 50), Vector2(14, 34)]), Color("#946a68"))
			shield.draw_line(Vector2(20, 34), Vector2(34, 34), Color("#fff7e5"), 3)
		else:
			shield.draw_polyline(PackedVector2Array([Vector2(13, 25), Vector2(27, 36), Vector2(42, 25)]), Color("#ba6049"), 4, true)
			shield.draw_polyline(PackedVector2Array([Vector2(13, 37), Vector2(27, 48), Vector2(42, 37)]), Color("#ba6049"), 4, true))
	return shield


func _setup_school_choice(icon: Button, category: String, choice_id: String, choice_name: String) -> void:
	var badge := _school_mark(category, choice_id, choice_name)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.add_child(badge)
	badge.set_anchors_preset(Control.PRESET_CENTER)
	badge.position = (icon.size - badge.custom_minimum_size) / 2
	if category == "class":
		return
	badge.position.y -= 13
	var name_label := _entry_label(choice_name, 17, icon)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	name_label.offset_top = -31
	icon.toggled.connect(func(active: bool):
		name_label.add_theme_color_override("font_color", Color.WHITE if active else Color("#174d43")))


func _school_hint(game: Dictionary, category: String, choice_id: String) -> String:
	var matches: Array[String] = []
	for heroine in (game.Heroines if game.Heroines else []):
		var modifiers = heroine.Config.get(category.capitalize() + "Modifiers")
		if modifiers and modifiers.get(choice_id, 0) > 0:
			matches.append(heroine.Config.Name)
	return "Meet %s more often." % ", ".join(matches) if matches else ""


func _setup_picker(content: VBoxContainer, game: Dictionary, category: String, draft: Dictionary, update: Callable) -> void:
	var ability := category == "ability"
	if not ability:
		var line := ColorRect.new()
		line.color = Color("#c7cbb6")
		line.custom_minimum_size.y = 2
		content.add_child(line)
	var heading := HBoxContainer.new()
	content.add_child(heading)
	var title := _entry_label(category.capitalize(), 21, heading)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var summary := _entry_label("", 21 if ability else 18, heading)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var grid := GridContainer.new()
	grid.columns = 5 if ability else 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)
	var effect: Label
	if ability:
		effect = _entry_label("", 18, content)
		# Reserve both lines so changing abilities never shifts the choices below.
		effect.custom_minimum_size.y = 2 * effect.get_line_height() + effect.get_theme_constant("line_spacing")
	var group := ButtonGroup.new()
	var selected := 0
	var choices: Array = game.PlayerChoices.filter(func(choice): return choice.Category == category)
	var order: Array = {
		"house": ["pahlawan", "pewira", "pendekar", "panglima"],
		"class": ["budi", "maju", "jaya", "usaha"],
	}.get(category, [])
	# Leave any extra catalog choices in their original order after the named ones.
	var position := 0
	for id in order:
		var index := choices.find_custom(func(choice): return choice.ID == id)
		if index >= 0:
			choices.insert(position, choices.pop_at(index))
			position += 1
	for choice in choices:
		var choice_id := str(choice.ID)
		var choice_name := str(choice.Name)
		if choice_id == draft.get(category, ""):
			selected = grid.get_child_count()
		var icon := Button.new()
		icon.accessibility_name = choice_name
		icon.toggle_mode = true
		icon.button_group = group
		icon.custom_minimum_size = Vector2(80, 100 if category == "house" else 80)
		icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var face := _style(Color("#fffdf6"))
		face.set_border_width_all(2)
		face.border_color = Color("#adc7b9")
		icon.add_theme_stylebox_override("normal", face)
		icon.add_theme_stylebox_override("hover", _style(Color("#dcece2")))
		icon.add_theme_stylebox_override("pressed", _style(Color("#00695f")))
		icon.add_theme_stylebox_override("hover_pressed", _style(Color("#00695f")))
		grid.add_child(icon)
		if ability:
			_setup_ability_mark(icon, choice_id)
		else:
			_setup_school_choice(icon, category, choice_id, choice_name)
		icon.toggled.connect(func(active: bool):
			if not active:
				return
			draft[category] = choice_id
			if ability:
				summary.text = choice_name
				effect.text = ABILITY_DESCRIPTIONS.get(choice_id, "")
			else:
				summary.text = _school_hint(game, category, choice_id))
		icon.pressed.connect(func():
			update.call()
			_save_setup_draft(draft))
	grid.get_child(selected).button_pressed = true
	if category != "house":
		var fit_tiles := func():
			for tile in grid.get_children():
				tile.custom_minimum_size.y = 66 if login_surface.size.y < 900 else 80
		login_surface.resized.connect(fit_tiles)
		fit_tiles.call()


func _setup_ability_mark(icon: Control, ability_id: String) -> Control:
	var mark := Control.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.add_child(mark)
	mark.size = Vector2(78, 78)
	if icon is Button:
		mark.set_anchors_preset(Control.PRESET_CENTER)
		mark.position = (icon.size - mark.size) / 2
		icon.toggled.connect(func(_active: bool): mark.queue_redraw())
	mark.draw.connect(func():
		var ink := Color.WHITE if icon is Button and icon.button_pressed else Color("#174d43")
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
	return mark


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
				_entry_label("Your games are saved automatically. To keep access on another device, create a private link before clearing site data.")
				_entry_button("Create recovery link", _post.bind("/recovery", {}))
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
		[preload("res://canteen.svg"), "Locations", "Conquer open spaces. On a rival’s property, pay or fight if eligible."],
		[preload("res://bas-sekolah.svg"), "Actions", "Use cards to help yourself or hinder rivals."],
		[preload("res://flower.svg"), "Friendships", "Meet heroines to gain hearts, reputation and special abilities."]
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
		_entry_label("No games in progress.", 16, games_list)
		return
	for section in ["Your turn", "Waiting for others"]:
		var heading := false
		for game in games:
			if game.YourTurn != (section == "Your turn"):
				continue
			var detail := str(game.Phase).replace("-", " ").capitalize()
			if not game.YourTurn and game.DecisionMakers:
				detail += "  •  Waiting for " + _seat_names(game.Names, game.DecisionMakers)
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
	profile_origin = null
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


func _vote_controls(game: Dictionary, footer: Control = null) -> void:
	var voters: Array = game.Voters
	var voted := voters.has(game.Players[int(game.Actor)].Name)
	var path := "/rooms/" + room + "/abandon"
	var required := int(game.VotesRequired)
	var compact := footer != null and footer != screen
	if not compact:
		var progress := _label(screen, "%d/%d votes to abandon" % [voters.size(), required], 19, CREAM)
		progress.draw.connect(func():
			for i in required:
				var point := Vector2(18 + i * 17, progress.size.y / 2)
				progress.draw_circle(point, 6, MINT, i < voters.size(), 2, true))
	if not voters.is_empty():
		_label(screen, ", ".join(voters), 17, DARK if compact else MINT)
		_label(screen, "A game action clears all votes.", 16, DARK if compact else CREAM)
	var vote: Button
	if voted:
		vote = _button("Withdraw my vote", _post.bind(path, {"Version": version, "Approve": false}))
	else:
		var message := "End this game without a winner?" if required == 1 else "%d votes end this game without a winner.\nThe next game action clears all votes." % required
		vote = _button("Vote to abandon", _confirm_action.bind("Vote to abandon", message, path, {"Version": version, "Approve": true}))
	_style_command(vote)
	if compact:
		vote.text += "\n%d/%d votes" % [voters.size(), required]
		vote.reparent(footer)
		vote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vote.add_theme_stylebox_override("normal", _style(Color("#e2e9db")))
		return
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
		saved_games = payload.Games.filter(func(game): return game.Phase not in ["waiting", "finished", "abandoned"])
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
	_reset_bot_steps()
	if rejoin:
		rejoin.disabled = true
		rejoin.text = "Rejoining…"
	authorized = false
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 1048576
	socket.connect_to_url("wss://" + origin.trim_prefix("https://") + "/api/watch")


func _reset_bot_steps() -> void:
	bot_steps.clear()
	bot_pause = 0.0


func _display_view(data: Dictionary) -> void:
	finished = data.get("Phase", "") in ["finished", "abandoned"]
	if finished:
		scroll.scroll_vertical = 0
	_render(data)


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
			# The last packet is the committed, playable view. A refresh of that
			# version can update votes without cutting a moving piece short.
			if not bot_steps.is_empty() and not bot_steps.back().get("BotStep", false):
				if data.get("Version") == bot_steps.back().get("Version") and data.get("Phase") == bot_steps.back().get("Phase"):
					bot_steps[-1] = data
					continue
				_reset_bot_steps()
			if data.get("BotStep", false) or not bot_steps.is_empty():
				bot_steps.append(data)
			else:
				_display_view(data)
				if finished:
					return
	if not bot_steps.is_empty() and not bot_steps.back().get("BotStep", false):
		if socket.get_ready_state() != WebSocketPeer.STATE_CLOSED or bot_steps.back().get("Phase") == "finished":
			if is_instance_valid(global_dialog) or board_motion:
				return
			if bot_pause > 0:
				if not scroll.visible:
					bot_pause -= delta
				return
			_display_view(bot_steps.pop_front())
			return
	if (auto_pass != "" and authorized and not busy and not outage and not board_motion
			and not scroll.visible and not is_instance_valid(global_dialog)
			and pending_global_announcements.is_empty() and get_viewport().get_embedded_subwindows().is_empty()
			and socket.get_ready_state() == WebSocketPeer.STATE_OPEN):
		if pass_delay < 0:
			# Leave a manual retry if the request failed before the next view arrived.
			if not status.text.is_empty():
				auto_pass = ""
				roll_button.show()
		else:
			pass_delay -= delta
			if pass_delay <= 0:
				pass_delay = -1
				_command(auto_pass, version)
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_reset_bot_steps()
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
			_school_awards(row, player, Campus.NAVY)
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
	if setup_room == room:
		setup_room = ""
		if FileAccess.file_exists(_setup_path()):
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
				pending_global_announcements.append(global_event.merged({"Viewer": game.Actor, "Total": game.GlobalTotal, "Players": game.Players, "Heroines": game.get("Heroines", [])}))
		_show_next_global_announcement()
		if not scored:
			_label(screen, "GLOBAL %d  •  %s" % [latest.Number, latest.Title], 18, GOLD)
			_label(screen, str(latest.get("Description", "")), 15, MINT)
			for detail in latest.get("Details", []):
				if str(detail).begins_with("Winning "):
					_label(screen, str(detail), 15)
			var private_result := _global_private_text(latest, game.get("PrivateGlobalResult", ""))
			if not private_result.is_empty():
				_label(screen, private_result, 15, MINT)
			_global_receipts(screen, latest, game.Players)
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
		_player_stats(screen, game, i, playing)
	var heroines: Array = game.get("Heroines", [])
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
			button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if wide_encounter else HORIZONTAL_ALIGNMENT_CENTER
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER if wide_encounter else VERTICAL_ALIGNMENT_TOP
			button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			button.custom_minimum_size.y = 80
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_command(button)
			button.add_theme_font_size_override("font_size", 20 if wide_encounter else 17)
			button.add_theme_constant_override("icon_max_width", 68)
			var destination := VBoxContainer.new()
			entries.add_child(destination)
			_heroine_identity(destination, game, heroines[i])
		_select_heroine(clampi(heroine_selected, 0, heroines.size() - 1), selector, entries)
	elif not heroines.is_empty():
		_label(screen, "Heroines", 18, GOLD)
		_label(screen, "Meet cards advance friendship through Heart 3. If you cannot advance, choose a reward. Hearts 1–4 each add 100 points to your final score. Heart 5 adds 600, or 900 for One and Only’s preferred heroine.", 15, MINT)
		for heroine in heroines:
			var config: Dictionary = heroine.Config
			var lines := PackedStringArray([config.Name])
			for i in game.Players.size():
				lines.append("%s: Heart %d" % [game.Players[i].Name, heroine.Hearts[i]])
			var partner := int(heroine.Partner)
			lines.append("Romance: " + (game.Players[partner].Name if partner >= 0 else "unclaimed"))
			lines.append("Heart 2 requires %d Strength" % config.Strength if config.Strength else "Heart 2 requires %d Intelligence" % config.Intelligence)
			lines.append("Heart 4 requires %d × %s" % [config.Heart4ItemCount, str(config.Heart4Item).replace("-", " ").capitalize()])
			lines.append("Heart 5 requires %d Strength" % config.Heart5Strength if config.Heart5Strength else "Heart 5 requires %d Intelligence" % config.Heart5Intelligence)
			lines.append("Heart 5 also requires %d × %s" % [heroine.Heart5ItemCount, str(config.Heart4Item).replace("-", " ").capitalize()])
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
			_label(screen, "\n".join(lines), 15, MINT)
	if playing:
		var current := int(game.Players[int(game.Active)].Position)
		var current_owner := int(game.Owners[current])
		var owner_text := "Unowned" if current_owner < 0 else str(game.Players[current_owner].Name)
		_label(screen, "Current location: %s • %s" % [game.Locations[current].Name, owner_text], 16, DARK)
	else:
		_board(game)
	_label(screen, "\n".join(game.Log if game.Log else []), 16, MINT)
	if int(game.get("ProjectedPropertyIncome", 0)) > 0:
		_label(screen, "Your projected location income · +%d" % game.ProjectedPropertyIncome, 18, DARK)
	if game.has("PropertyIncomeResult"):
		var income: Dictionary = game.PropertyIncomeResult
		_label(screen, _income_text(game, income), 18, DARK)
	var fight = game.get("FightPreview")
	if fight != null and not playing:
		_label(screen, "Fight: Strength ×%d, Intelligence ×%d • Your power %d • Owner power %d • Win chance %d%% • Win: pay %d and take ownership • Lose: pay %d reputation" % [fight.StrengthMultiplier, fight.IntelligenceMultiplier, fight.AttackerPower, fight.DefenderPower, fight.Chance, fight.WinCost, fight.LossCost], 16, CREAM)
	if game.Phase != "finished":
		if playing:
			screen.move_child(code, -1)
		var back := _button("Return to menu", _lobby)
		if playing:
			back.icon = preload("res://back.svg")
			_style_command(back)
		if not game.get("BotStep", false):
			_vote_controls(game)


	if playing:
		var details_page := _category("Details")
		var room_page := _category("Room")
		_inventory_page(game)
		_board(game)
		if heroine_panel:
			var book := _category("Heroines")
			heroine_panel.reparent(book)
			book.add_theme_constant_override("separation", 12)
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
			_section("Room")


func _player_choice(game: Dictionary, player: Dictionary, category: String) -> String:
	var id := str(player.get(category, ""))
	for option in game.get("PlayerChoices", []):
		if option.Category == category.to_lower() and option.ID == id:
			return option.Name
	return id


func _player_stats(parent: Control, game: Dictionary, i: int, playing: bool) -> GridContainer:
	var p: Dictionary = game.Players[i]
	var ink := Campus.NAVY if playing else MINT
	var font_size := 15
	var stats := [
		["Usable", p.Reputation, 0], ["Claimable", game.ClaimableReputation[i], 1],
		["Non-usable", p.get("NonUsableReputation", 0), 2], ["Total", game.TotalReputation[i], 3],
		["Strength", p.Strength, 4], ["Intelligence", p.Intelligent, 5],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 2)
	parent.add_child(grid)
	for stat in stats:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 4)
		grid.add_child(row)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(22, 22)
		icon.draw.connect(_draw_stat_icon.bind(icon, int(stat[2])))
		row.add_child(icon)
		var caption := _label(row, "%s: %s" % [stat[0], int(stat[1])], font_size, ink if playing else CREAM)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var selections := PackedStringArray()
	for category in ["Ability", "House", "Class"]:
		var selected := _player_choice(game, p, category)
		if selected != "":
			selections.append(category + ": " + selected)
	if not selections.is_empty():
		_label(parent, "   •   ".join(selections), 16, ink)
	_school_awards(parent, p, ink)
	_player_effects(parent, game, i, font_size, ink)
	return grid


func _school_awards(parent: Control, player: Dictionary, ink: Color) -> void:
	for award in player.get("SchoolAwards", []):
		_label(parent, "%s · +%d" % [award.Title, award.Points], 15, ink)


func _player_effects(parent: Control, game: Dictionary, i: int, font_size: int, ink: Color) -> void:
	var p: Dictionary = game.Players[i]
	var public_passives: Array = game.get("PublicPassives", [])
	if i < public_passives.size():
		for passive in public_passives[i]:
			_label(parent, "%s × %d" % [passive, public_passives[i][passive]], font_size, ink)
	var armed_keys: Array = game.get("ArmedKeys", [])
	if i < armed_keys.size() and armed_keys[i]:
		_label(parent, "Kunci Pendua armed", font_size, ink)
	if p.get("PreferredHeroine", "") != "":
		_label(parent, "Preferred heroine: " + _buff_name(game, p.PreferredHeroine), font_size, ink)
	if p.get("Ability", "") == "comeback-kid":
		_label(parent, "Comeback Kid: %d/5" % int(p.get("ComebackCount", 0)), font_size, ink)


func _profile_label(parent: Control, rect: Rect2, caption: String, font_size: int, alignment := HORIZONTAL_ALIGNMENT_LEFT, color := Campus.NAVY) -> Label:
	var label := _label(parent, caption, font_size, color)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.position = rect.position
	label.size = rect.size
	return label


func _profile_header(sheet: Control, game: Dictionary, seat: int) -> void:
	var player: Dictionary = game.Players[seat]
	var header := _style(Color("#174d48"))
	header.set_corner_radius_all(26)
	header.corner_radius_bottom_left = 0
	header.corner_radius_bottom_right = 0
	var badge := _style(Color("#fce9c3"))
	badge.set_corner_radius_all(23)
	sheet.draw.connect(func():
		sheet.draw_style_box(header, Rect2(0, 0, 480, 166))
		for x in range(30, 480, 30):
			sheet.draw_line(Vector2(x, 0), Vector2(x, 166), Color("#8fdbc123"))
		for y in range(30, 166, 30):
			sheet.draw_line(Vector2(0, y), Vector2(480, y), Color("#8fdbc123"))
		sheet.draw_circle(Vector2(87, 87), 66, Color("#a6d4b4"))
		sheet.draw_texture_rect(Campus.PIECES[seat], Rect2(32, -7, 110, 176), false)
		sheet.draw_texture_rect(Campus.SEAT_MARKS[seat], Rect2(18, 16, 40, 42), false)
		sheet.draw_style_box(badge, Rect2(170, 102, 274, 46)))
	var flag := _school_mark("house", player.House, "")
	flag.position = Vector2(401, -6)
	flag.scale = Vector2.ONE * 1.35
	sheet.add_child(flag)
	var name_text := str(player.Name) + (" (you)" if seat == int(game.Actor) else "")
	var title := _profile_label(sheet, Rect2(173, 8, 222, 54), name_text, 36, HORIZONTAL_ALIGNMENT_LEFT, CREAM)
	if title.get_theme_font("font").get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x > 222:
		title.add_theme_font_size_override("font_size", 20)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.max_lines_visible = 2
	_profile_label(sheet, Rect2(173, 61, 228, 32), "%s · %s" % [_player_choice(game, player, "Class"), _player_choice(game, player, "House")], 20, HORIZONTAL_ALIGNMENT_LEFT, CREAM)
	var mark := _setup_ability_mark(sheet, player.Ability)
	mark.position = Vector2(172, 102)
	mark.scale = Vector2.ONE * 0.59
	_profile_label(sheet, Rect2(221, 102, 215, 46), _player_choice(game, player, "Ability"), 21)


func _profile_reputation(sheet: Control, game: Dictionary, seat: int) -> void:
	var player: Dictionary = game.Players[seat]
	var total := int(game.TotalReputation[seat])
	var amounts := [player.Reputation, game.ClaimableReputation[seat], player.get("NonUsableReputation", 0)]
	var captions := ["Usable", "Claimable", "Non-usable"]
	var colors := [Color("#148574"), Color("#557cc1"), Color("#bd6044")]
	_profile_label(sheet, Rect2(28, 177, 265, 53), "Total reputation", 24)
	_profile_label(sheet, Rect2(290, 177, 162, 53), str(total), 36, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := Control.new()
	bar.position = Vector2(28, 239)
	bar.size = Vector2(424, 18)
	bar.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	sheet.add_child(bar)
	var track := _style(Color("#dedacb"))
	bar.draw.connect(func(): bar.draw_style_box(track, Rect2(Vector2.ZERO, bar.size)))
	var x := 0.0
	for i in 3:
		if total > 0 and amounts[i] > 0:
			var segment := ColorRect.new()
			segment.color = colors[i]
			segment.position.x = x
			segment.size = Vector2(bar.size.x * amounts[i] / total, bar.size.y)
			bar.add_child(segment)
			x += segment.size.x
		var center := 94 + i * 146
		_profile_label(sheet, Rect2(center - 69, 265, 138, 38), str(int(amounts[i])), 25, HORIZONTAL_ALIGNMENT_CENTER)
		_profile_label(sheet, Rect2(center - 52, 304, 125, 30), captions[i], 18, HORIZONTAL_ALIGNMENT_CENTER)
		sheet.draw.connect(func():
			sheet.draw_circle(Vector2(center - 55, 319), 7, colors[i])
			if i > 0:
				sheet.draw_line(Vector2(center - 73, 275), Vector2(center - 73, 334), Color("#dfd6bf"), 2))


func _profile_attributes(sheet: Control, player: Dictionary) -> void:
	var strength := _style(Color("#f7dfcd"))
	var intelligence := _style(Color("#dce9ec"))
	var weight := _style(Color("#d37450"))
	weight.set_corner_radius_all(3)
	weight.set_border_width_all(3)
	weight.border_color = Color("#663f37")
	sheet.draw.connect(func():
		sheet.draw_style_box(strength, Rect2(24, 360, 208, 115))
		sheet.draw_style_box(intelligence, Rect2(248, 360, 208, 115))
		sheet.draw_texture_rect(preload("res://buku-nota.svg"), Rect2(254, 381, 72, 72), false)
		sheet.draw_set_transform(Vector2(72, 417), deg_to_rad(-35))
		sheet.draw_line(Vector2(-20, 0), Vector2(20, 0), weight.border_color, 12)
		sheet.draw_line(Vector2(-20, 0), Vector2(20, 0), Color("#ffe8ad"), 6)
		for side in [-1, 1]:
			sheet.draw_style_box(weight, Rect2(side * 19 - 7, -21, 14, 42))
			sheet.draw_style_box(weight, Rect2(side * 30 - 5, -14, 10, 28))
		sheet.draw_set_transform(Vector2.ZERO))
	_profile_label(sheet, Rect2(118, 372, 110, 50), str(int(player.Strength)), 36)
	_profile_label(sheet, Rect2(118, 422, 110, 36), "Strength", 19)
	_profile_label(sheet, Rect2(328, 372, 124, 50), str(int(player.Intelligent)), 36)
	_profile_label(sheet, Rect2(328, 422, 124, 36), "Intelligence", 19)


func _show_player(game: Dictionary, seat: int, origin_button: Button) -> void:
	var popup := PopupPanel.new()
	field.add_child(popup)
	var face := _entry_paper_style()
	face.bg_color = Color("#fff7e5")
	face.set_corner_radius_all(26)
	face.content_margin_bottom = 26
	popup.add_theme_stylebox_override("panel", face)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	popup.add_child(content)
	var scroller := ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.custom_minimum_size.x = 480
	content.add_child(scroller)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 10)
	scroller.add_child(details)
	var sheet := Control.new()
	sheet.custom_minimum_size.y = 486
	details.add_child(sheet)
	_profile_header(sheet, game, seat)
	_profile_reputation(sheet, game, seat)
	_profile_attributes(sheet, game.Players[seat])
	_player_effects(details, game, seat, 19, Campus.NAVY)
	scroller.custom_minimum_size.y = clampf(details.get_combined_minimum_size().y, 494, get_viewport_rect().size.y - 140)
	var close := _entry_button("Close", popup.hide, content)
	close.custom_minimum_size.x = 432
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	popup.popup_hide.connect(func():
		popup.queue_free()
		if is_instance_valid(origin_button):
			origin_button.grab_focus())
	popup.popup_centered(Vector2i(480, int(scroller.custom_minimum_size.y) + 110))
	close.grab_focus()


func _player_corner(game: Dictionary, seat: int) -> Button:
	var player: Dictionary = game.Players[seat]
	var active := seat == int(game.Active)
	var ink := CREAM if active else Campus.NAVY
	var chip := Button.new()
	tray.add_child(chip)
	chip.size = Vector2(252, 99)
	chip.pressed.connect(_show_player.bind(game, seat, chip))
	var face := _style(Campus.NAVY if active else CREAM)
	face.set_corner_radius_all(15)
	face.shadow_color = Color(0, 0, 0, 0.22)
	face.shadow_size = 3
	face.shadow_offset = Vector2(0, 3)
	if active:
		face.set_border_width_all(3)
		face.border_color = Color("#56cbb7")
	for state in ["normal", "hover", "pressed"]:
		var style := face.duplicate() as StyleBoxFlat
		if state != "normal":
			style.bg_color = face.bg_color.lightened(0.10) if active else Color("#e1f0df")
		if state == "pressed":
			style.shadow_size = 0
		chip.add_theme_stylebox_override(state, style)
	var emblem := _seat_mark(seat)
	emblem.position = Vector2(9, 5)
	emblem.size = Vector2(36, 38)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(emblem)
	var flag := _school_mark("house", player.House, "")
	flag.position = Vector2(9, 44)
	flag.scale = Vector2.ONE * 0.73
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(flag)
	var lines := [player.Name, _player_choice(game, player, "Class"), _player_choice(game, player, "Ability")]
	var local := seat == int(game.Actor)
	chip.accessibility_name = "%s, %s, %s, %s" % [player.Name, lines[1], _player_choice(game, player, "House"), lines[2]]
	for row in lines.size():
		var label := _label(chip, lines[row], 21 if row == 0 else 18, ink)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.position = Vector2(53, 7 + row * 29)
		label.size = Vector2((124 if local else 166) if row == 0 else 194, 29)
	if local:
		var you := _label(chip, "You", 16, MINT if active else Color("#00695f"))
		you.position = Vector2(180, 10)
		you.size = Vector2(42, 25)
		you.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.draw.connect(func():
		chip.draw_polyline(PackedVector2Array([Vector2(229, 18), Vector2(235, 24), Vector2(229, 30)]), ink, 3, true))
	return chip


func _seat_mark(seat: int) -> TextureRect:
	var mark := TextureRect.new()
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.texture = Campus.SEAT_MARKS[seat]
	return mark


func _select_heroine(index: int, selector: HBoxContainer, entries: VBoxContainer) -> void:
	heroine_selected = index
	for i in entries.get_child_count():
		entries.get_child(i).visible = i == index
		var button: Button = selector.get_child(i)
		button.add_theme_stylebox_override("normal", _style(MINT if i == index else CREAM))
		button.accessibility_name = button.text + (", selected" if i == index else "")


func _open_heroine(index: int, origin: Button) -> void:
	profile_origin = origin
	_select_heroine(index, heroine_selector, heroine_entries)
	_section("Heroines")


func _heroine_identity(parent: Node, game: Dictionary, heroine: Dictionary) -> void:
	var local := int(game.Actor)
	var count := int(heroine.Hearts[local])
	var wide := wide_encounter
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	parent.add_child(row)
	var art := Art.picture(row, Art.texture(heroine.ID, Art.STANDING[count]), Vector2(222 if wide else 126, 326))
	row.draw.connect(func(): row.draw_circle(art.position + art.size / 2, art.size.x * 0.48, Color("#d4eadd")))
	var summary := VBoxContainer.new()
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(summary)
	var heading := HBoxContainer.new()
	summary.add_child(heading)
	var title := _label(heading, heroine.Config.Name, 30, Campus.NAVY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var progress := VBoxContainer.new()
	var perks := VBoxContainer.new()
	summary.add_child(progress)
	summary.add_child(perks)
	perks.hide()
	var bonuses := Button.new()
	bonuses.add_theme_color_override("font_color", DARK)
	bonuses.add_theme_color_override("font_hover_color", DARK)
	heading.add_child(bonuses)
	bonuses.text = "Bonuses ›"
	bonuses.custom_minimum_size = Vector2(120, 48)
	_style_command(bonuses)
	bonuses.pressed.connect(func():
		perks.visible = not perks.visible
		progress.visible = not perks.visible
		bonuses.text = "‹ Hearts" if perks.visible else "Bonuses ›")
	for pair in [["Friendship", heroine.Config.MiniBuff], ["Romance", heroine.Config.MajorBuff]]:
		_label(perks, pair[0], 19, DARK).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_label(perks, pair[1], 17, Campus.NAVY).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var mine := HBoxContainer.new()
	progress.add_child(mine)
	var you := _label(mine, "You", 22, DARK)
	you.autowrap_mode = TextServer.AUTOWRAP_OFF
	you.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heart_row(mine, count, false).custom_minimum_size.x = 228
	if count in [1, 2]:
		_next_heart(progress, heroine, game.Players[local], count)
	else:
		var next := "Meet " + str(heroine.Config.Name)
		if count == 3:
			next = "Date · " + (heroine.DateReason if heroine.DateReason else "Ready")
		elif count == 4:
			next = "Confession · " + (heroine.ConfessionReason if heroine.ConfessionReason else "Ready")
		elif count == 5:
			next = "Romance complete"
		_label(progress, next, 19, DARK)
	progress.add_child(HSeparator.new())
	for i in game.Players.size():
		if i == local:
			continue
		var seat := HBoxContainer.new()
		progress.add_child(seat)
		var nameplate := _label(seat, game.Players[i].Name, 20, Campus.NAVY)
		nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nameplate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nameplate.max_lines_visible = 1
		nameplate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var hearts := _label(seat, "", 14, Campus.NAVY)
		hearts.custom_minimum_size = Vector2(164 if wide else 138, 31)
		hearts.accessibility_name = "%s, %d of 5 hearts" % [game.Players[i].Name, heroine.Hearts[i]]
		hearts.draw.connect(_draw_hearts.bind(hearts, int(heroine.Hearts[i])))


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
		var center := Vector2(label.size.x * (i + 0.5) / 5, label.size.y / 2)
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


func _draw_notebook(book: Control) -> void:
	var cover := _style(DARK)
	cover.set_corner_radius_all(18)
	book.draw_style_box(cover, Rect2(-6, -22, book.size.x + 12, book.size.y + 38))
	var paper := _style(Color("#ffefd2"))
	paper.set_corner_radius_all(16)
	paper.shadow_color = Color("#bb945f")
	paper.shadow_offset = Vector2(0, 5)
	paper.shadow_size = 1
	book.draw_style_box(paper, Rect2(-1, -17, book.size.x + 2, book.size.y + 21))
	for y in range(11, int(book.size.y), 19):
		book.draw_line(Vector2(0, y), Vector2(book.size.x, y), Color("#776c5724"))
	book.draw_line(Vector2(12, -16), Vector2(12, book.size.y + 4), Color("#c25b4955"))
	for i in 8:
		var pin := Vector2(book.size.x * (i + 1) / 9, -7)
		book.draw_circle(pin, 5, Color("#624623"), true, -1, true)
		book.draw_line(pin, pin - Vector2(2, 16), Color("#554839"), 6, true)
		book.draw_line(pin - Vector2(1, 1), pin - Vector2(3, 16), CREAM, 3, true)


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


func _match_toolbar(focus: Button) -> HBoxContainer:
	var bar := HBoxContainer.new()
	tray.add_child(bar)
	bar.add_theme_constant_override("separation", 10)
	bar.add_child(focus)
	var toggle := _button("", _toggle_menu, bar)
	menu = toggle
	var settings := _button("", func():
		profile_origin = null
		scroll.show()
		_section("Room"), bar)
	settings.accessibility_name = "Match settings"
	for button in [focus, toggle, settings]:
		button.custom_minimum_size = Vector2(66, 66)
		for state in ["normal", "hover", "pressed", "focus"]:
			var face := _style(Color.TRANSPARENT if state == "focus" else (CREAM if state == "normal" else MINT))
			face.set_corner_radius_all(18)
			if state == "focus":
				face.set_border_width_all(3)
				face.border_color = Color("#00695f")
			elif state != "pressed":
				face.shadow_color = Color("#10393255")
				face.shadow_size = 2
				face.shadow_offset = Vector2(0, 3)
			button.add_theme_stylebox_override(state, face)
	var update_menu := func():
		toggle.accessibility_name = "Close" if scroll.visible else "Menu"
		toggle.queue_redraw()
	_watch_drawer(toggle, update_menu)
	update_menu.call()
	toggle.draw.connect(func():
		var c := toggle.size / 2
		if scroll.visible:
			for direction in [-1, 1]:
				var v := Vector2(12, direction * 12)
				toggle.draw_line(c - v, c + v, DARK, 5, true)
		else:
			for y in [-11, 0, 11]:
				toggle.draw_line(c + Vector2(-16, y), c + Vector2(16, y), DARK, 5, true))
	settings.draw.connect(func():
		var c := settings.size / 2
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8)
			settings.draw_line(c + ray * 12, c + ray * 19, DARK, 8, true)
		settings.draw_arc(c, 11, 0, TAU, 40, DARK, 7, true))
	return bar


func _toggle_menu() -> void:
	profile_origin = null
	scroll.visible = not scroll.visible
	if scroll.visible:
		_section("")
	else:
		notebook.hide()
		menu.grab_focus()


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
		list.custom_minimum_size.y = 330
		page.add_child(list)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(rows)
		var modes: Dictionary = game.get("InventoryModes", {})
		var items := inventory.keys()
		items.sort()
		var offers := CardHand.available_actions(game)
		var groups := {}
		for item in items:
			var group := "Items"
			match modes.get(item, ""):
				"usable":
					group = CardHand.group(item)
				"passive":
					group = "Passive"
			if not groups.has(group):
				groups[group] = []
			groups[group].append(item)
		for group in CardHand.PHASES + ["Passive", "Items"]:
			if not groups.has(group):
				continue
			var heading := _label(rows, group, 19, DARK)
			heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			for item in groups[group]:
				_inventory_slot(list, rows, game, item, modes.get(item, ""), offers.get(item, []))
		if int(game.Actor) == int(game.Active):
			var reserved: String = game.get("ReservedAction", "")
			if reserved != "" or game.get("ActionCardUsed", false):
				_label(page, "Reserved · " + reserved if reserved != "" else "Action card used", 18, DARK)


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


func _play_hand_card(item: String, actions: Array, observed: int) -> void:
	if busy or observed != version or actions.is_empty():
		return
	if item in TARGET_CARDS and pages.has(item):
		scroll.show()
		_section(item)
	elif actions.size() > 1:
		# Distances and owned spaces are separate offers from the server.
		if not pages.has(item):
			var options := VBoxContainer.new()
			screen.add_child(options)
			pages[item] = options
			_style_command(_button("‹ Inventory", _section.bind("Inventory"), options))
			for action in actions:
				_style_command(_button(action.Label, _command.bind(action.ID, observed), options))
		scroll.show()
		_section(item)
	elif pages.has("Actions") and last_roll_phase in ["reconcile", "card-reveal"]:
		# Keep the debt and card reviews.
		_choices()
	else:
		_command(actions[0].ID, observed)


func _target_picker(game: Dictionary, actions: Array, item: String, title: String, origin: Button) -> void:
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
	for action in actions:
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


func _inventory_slot(list: ScrollContainer, rows: VBoxContainer, game: Dictionary, item: String, mode: String, actions: Array) -> void:
	var item_name: String = game.get("InventoryNames", {}).get(item, item.replace("-", " ").capitalize())
	var details := VBoxContainer.new()
	var button := _button("", func():
		details.visible = not details.visible
		if details.visible:
			# Let wrapped descriptions and command buttons settle before scrolling.
			await get_tree().process_frame
			await get_tree().process_frame
			if is_instance_valid(list) and details.visible:
				list.ensure_control_visible(details)
	, rows)
	_style_command(button)
	button.add_theme_stylebox_override("normal", _style(MINT if actions else Color("#eee5cc")))
	button.add_theme_stylebox_override("pressed", _style(Color("#88c9af")))
	var row := HBoxContainer.new()
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -8
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = ACTION_ART.get(item, INVENTORY_ICONS.get(mode if mode != "" else item, preload("res://empty-hand.svg")))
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
				reason += "\n" + _confession_stats(config, me) + " · %d × %s" % [heroine.Heart5ItemCount, str(config.Heart4Item).replace("-", " ").capitalize()]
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
	if not actions.is_empty():
		if item in TARGET_CARDS:
			_target_picker(game, actions, item, item_name, button)
		var preview := CardHand.preview(game, item, actions)
		description = preview.effect
		var use := _button(preview.label, _play_hand_card.bind(item, actions, version), details)
		_primary_face(use)
	var summary := _label(details, description, 18, Campus.NAVY)
	summary.add_theme_constant_override("line_spacing", 0)
	if actions:
		details.move_child(summary, 0)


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


func _income_text(game: Dictionary, income: Dictionary) -> String:
	var message := "%s · Location income +%d" % [game.Players[int(income.Player)].Name, income.Amount]
	if income.RozeBonus > 0:
		message += "\nIncludes +%d from Roze" % income.RozeBonus
	return message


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
	var note := _float(plate, Rect2(80 - plate.position.x, 100, 380, 0), CREAM)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.visible = not scroll.visible
	_watch_drawer(note, func(): note.visible = not scroll.visible)
	plate.resized.connect(func(): note.position = Vector2(80 - plate.position.x, plate.size.y + 14))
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
	if board_motion:
		strip.hide()
		motion.pause()
		board_motion.finished.connect(strip.show, CONNECT_ONE_SHOT)
		board_motion.finished.connect(motion.play, CONNECT_ONE_SHOT)
	motion.tween_method(func(value: float):
		strip.set_meta("progress", value)
		strip.queue_redraw(), 0.0, 1.0, 0.55)
	motion.tween_interval(0.95)
	motion.tween_property(strip, "modulate:a", 0.0, 0.2)
	motion.tween_callback(strip.queue_free)


func _fit_drawer() -> void:
	var zoom := 1.3 if field.size.x >= 1500 else 1.0
	zoom = minf(zoom, (field.size.y - 236) / scroll.size.y)
	zoom = minf(zoom, (field.size.x - 24) / scroll.size.x)
	scroll.scale = Vector2.ONE * zoom
	notebook.scale = scroll.scale


func _section(key: String) -> void:
	var romance := key.begins_with("romance:")
	var profile := key == "Heroines"
	notebook.visible = profile or key == "Details"
	var height := 235 if key == "Actions" and card_frame else (158 if key == "Actions" and pages.has(key) and pages[key].has_meta("location_plate") else 122)
	var property_sheet: bool = key == "Actions" and pages.has(key) and pages[key].has_meta("property_sheet")
	var inventory_sheet := property_sheet or key in ["Inventory", "Locations"] or key in TARGET_CARDS
	column.custom_minimum_size.x = 358 if inventory_sheet else 306
	var half_width := 195 if inventory_sheet else 166
	if key == "Actions" and pages[key].has_meta("partners") and not property_sheet:
		height = clampi(pages[key].get_child_count() * 35 + 12, 122, 199)
	var free_time: bool = key == "Actions" and pages[key].has_meta("free_time")
	if free_time:
		height = 211
		half_width = 224
		column.custom_minimum_size.x = 416
	if key in ["Calendar", "History", "Room"]:
		height = 204
		half_width = 192
		column.custom_minimum_size.x = 350
	if notebook.visible:
		height = 215
		half_width = 219
		column.custom_minimum_size.x = 406
	if profile:
		height = 254
		half_width = 382 if wide_encounter else 252
		column.custom_minimum_size.x = half_width * 2 - 42
	if notebook.visible:
		notebook.size = Vector2(half_width * 2, height * 2)
		notebook.pivot_offset = notebook.size / 2
		notebook.position = field.size / 2 - notebook.pivot_offset
	var encounter := key == "Actions" and card_frame and prompt_heroine != ""
	if encounter:
		height = 260
		half_width = 370 if wide_encounter else 258
		column.custom_minimum_size.x = half_width * 2 - 52
	elif romance:
		height = 237
		half_width = 208
		column.custom_minimum_size.x = 384
	scroll.offset_left = -half_width
	scroll.offset_right = half_width
	scroll.pivot_offset.x = half_width
	if inventory_sheet:
		height = 174 if property_sheet else (232 if key in ["Inventory", "Locations"] else 171)
		if property_sheet and pages[key].has_meta("fight_sheet"):
			height = pages[key].get_meta("fight_sheet")
	elif key.is_empty() and categories.get_child_count() > 6:
		height = 148
	scroll.offset_top = -height
	scroll.offset_bottom = height
	scroll.pivot_offset.y = height
	_fit_drawer()
	var card := romance or free_time or (key == "Actions" and card_frame)
	var cover := _style(CREAM if card else Color("#426554f5"))
	if card:
		cover.set_border_width_all(4)
		cover.border_color = Color("#00695f")
		cover.shadow_color = Color("#173b3080")
		cover.shadow_size = 4
		cover.shadow_offset = Vector2(0, 3)
	if inventory_sheet or encounter:
		cover = _style(Color("#fff7e5"))
		cover.set_border_width_all(3)
		cover.set_corner_radius_all(22)
		cover.set_content_margin_all(24 if encounter else 12)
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
	if encounter:
		target.get_meta("profile").grab_focus()
		return
	var first: Control = target.get_child(0)
	if first is HBoxContainer:
		first = first.get_child(-1 if inventory_sheet else 0)
	first.grab_focus()


func _category(key: String) -> VBoxContainer:
	if pages.has(key):
		return pages[key]
	var entry := _button(key, _section.bind(key), categories)
	if board_motion and key in ["Actions", "Inventory", "Details", "Locations"]:
		entry.hide()
		board_motion.finished.connect(entry.show, CONNECT_ONE_SHOT)
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_command(entry)
	var page := VBoxContainer.new()
	screen.add_child(page)
	page.hide()
	pages[key] = page
	if key == "Actions" and card_frame and prompt_heroine != "":
		return page
	var header: Control = page
	if key == "Heroines":
		header = HBoxContainer.new()
		page.add_child(header)
	var section_name := "Match settings" if key == "Room" else key
	var back := _button("‹ Back" if key == "Heroines" else "‹  Menu   ·   " + section_name, func():
		if key == "Heroines" and is_instance_valid(profile_origin):
			var origin := profile_origin
			profile_origin = null
			_section(origin.get_meta("return_page", "Actions"))
			origin.grab_focus()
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
	if key == "Heroines":
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		back.custom_minimum_size = Vector2(110, 54)
		_label(header, "Heroines", 30, Campus.NAVY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var spacer := Control.new()
		spacer.custom_minimum_size.x = 110
		header.add_child(spacer)
	return page


func _board_size() -> Vector2:
	if field.size.x >= 1080:
		return Vector2(minf(field.size.x - 548, 1050), 590)
	return Vector2(clampf(field.size.x - 12, 528, 800) / minf(1.0, (field.size.y - 424) / 506), 506)


func _field(game: Dictionary, live_transition: bool) -> void:
	wide_encounter = get_viewport_rect().size.x >= 764
	var bot_step := bool(game.get("BotStep", false))
	if bot_step:
		bot_pause = 0.65 if game.Phase == "roll" else (2.0 if game.has("EncounterResult") else 1.15)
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
	board_view.size = _board_size()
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
	# The server resolves one landing. Earlier throws are just pauses along that route.
	var throw_stops: Dictionary[int, int] = {}
	var prefix := 0
	for index in range(1, incoming_throws.size()):
		var pair: Array = incoming_throws[index - 1]
		prefix += int(pair[0]) + int(pair[1])
		throw_stops[prefix] = index
	var route_start := last_roll_position
	var preview: bool = prefix > 0 and game.Phase in ["adjust", "movement"]
	if preview:
		# Only the last leg is still subject to a die adjustment or movement card.
		distance = prefix
		destination = posmod(destination + (-prefix if game.get("Anticlockwise", false) else prefix), count)
		presentation = game.duplicate(true)
		presentation.Players[int(game.Active)].Position = destination
	if prefix > 0 and last_roll_phase in ["adjust", "movement"]:
		route_start = posmod(route_start + (-prefix if last_anticlockwise else prefix), count)
		distance = absi(distance - prefix)
	var forward := count > 0 and distance > 0 and route_start >= 0 and (route_start + distance) % count == destination
	var backward := count > 0 and distance > 0 and route_start >= 0 and posmod(route_start - distance, count) == destination
	if forward and backward:
		forward = not last_anticlockwise
	var animate_travel := live_transition and last_roll_room == room and last_roll_seat == int(game.Active) and last_roll_phase in ["roll", "first-throw", "adjust", "movement"] and destination != route_start and (forward or backward)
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
		presentation.Players[int(game.Active)].Position = route_start
	var campus := Campus.new(presentation)
	board_view.add_child(campus)
	campus.size = board_view.size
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
			if bot_step and (effect != "" or not campus.fight_result.is_empty()):
				bot_pause = 2.1 if not campus.fight_result.is_empty() else 1.65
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
	_watch_drawer(focus, func(): focus.disabled = scroll.visible or board_motion != null)
	var receipt: PanelContainer
	var settled := game.has("FightResult") or game.has("BlockedFight")
	if settled:
		_fight_receipt(game, campus, not incoming_throws.is_empty())
	elif game.Phase == "reconcile" or game.has("DebtResult"):
		_debt_receipt(game, campus, live_transition)
	elif game.has("EncounterResult") and not (animate_roll or animate_travel):
		_encounter_receipt(game, campus, live_transition)
	elif game.has("PropertyIncomeResult"):
		var income: Dictionary = game.PropertyIncomeResult
		receipt = _float(tray, Rect2(100, 310, 340, 64), CREAM)
		_label(receipt, _income_text(game, income), 18, DARK).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		receipt.create_tween().tween_callback(receipt.queue_free).set_delay(2.5)
	focus.toggle_mode = true
	focus.accessibility_name = "Zoom to active player or return to overview"
	focus.tooltip_text = focus.accessibility_name
	focus.draw.connect(func():
		var center := focus.size / 2 - Vector2(4, 4)
		var ink := Color("#90a99a") if focus.disabled else DARK
		focus.draw_arc(center, 12, 0, TAU, 32, ink, 4, true)
		focus.draw_line(center + Vector2(8, 8), center + Vector2(20, 20), ink, 5, true)
		focus.draw_line(center - Vector2(6, 0), center + Vector2(6, 0), ink, 3, true)
		if not focus.button_pressed:
			focus.draw_line(center - Vector2(0, 6), center + Vector2(0, 6), ink, 3, true))
	focus.pressed.connect(func():
		if focus.button_pressed:
			campus.scale = Vector2.ONE * 1.6
			var active_position := int(game.Players[int(game.Active)].Position)
			var point := campus._point(active_position)
			campus.position = board_view.size / 2 - point * campus.scale
		else:
			campus.scale = Vector2.ONE
			campus.position = Vector2.ZERO
		focus.queue_redraw()
		campus.queue_redraw())
	var chips: Array[Button] = []
	for seat in game.Players.size():
		var chip := _player_corner(game, seat)
		chips.append(chip)
		if game.get("ArmedKeys") and seat < game.ArmedKeys.size() and game.ArmedKeys[seat]:
			chip.draw.connect(func():
				var center := Vector2(chip.size.x - 18, 53)
				chip.draw_circle(center, 14, Campus.NAVY)
				for side in [-1, 1]:
					var start := center + Vector2(side * 5, -6)
					var end := center + Vector2(-side * 7, 8)
					chip.draw_arc(start, 3.3, 0, TAU, 16, CREAM, 2.4, true)
					chip.draw_line(start.lerp(end, 0.2), end, CREAM, 2.6, true)
					chip.draw_line(end, end + Vector2(side * 3, 2), CREAM, 2.6, true))
		if live_transition and int(game.get("GlobalProgress", 0)) > last_global_announcement:
			var glow := chip.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			glow.shadow_color = Color("#72ffdd")
			chip.add_theme_stylebox_override("normal", glow)
			var wave := chip.create_tween()
			wave.tween_property(glow, "shadow_size", 13, 0.35)
			wave.tween_property(glow, "shadow_size", 0, 0.55)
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
				var from_chip := chips[campus.handoff_from]
				var to_chip := chips[campus.handoff_to]
				var a: Vector2 = inverse * (from_chip.get_global_transform_with_canvas() * Vector2(from_chip.size.x / 2, 0))
				var b: Vector2 = inverse * (to_chip.get_global_transform_with_canvas() * Vector2(to_chip.size.x / 2, 0))
				var p := a.lerp(b, progress)
				overlay.draw_line(a, p, Color(0.1, 0.65, 0.54, 0.8 * fade), 4, true)
				overlay.draw_circle(p, 6, Color(0.1, 0.65, 0.54, fade))
			if campus.property_effect in ["pay", "income"] and campus.effect_target >= 0:
				var chip := chips[campus.effect_target]
				var target: Vector2 = inverse * (chip.get_global_transform_with_canvas() * Vector2(chip.size.x / 2, 0 if campus.effect_target in [0, 3] else chip.size.y))
				var origin: Vector2 = inverse * (campus.get_global_transform_with_canvas() * (campus._point(campus.effect_position)))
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
		var active_chip := chips[last_active_seat]
		active_chip.modulate = Color(0.72, 1.0, 0.91)
		create_tween().tween_property(active_chip, "modulate", Color.WHITE, 0.25)
	var active: Dictionary = game.Players[int(game.Active)]
	var turn_text := "Your turn" if game.Active == game.Actor else "%s’s turn" % active.Name
	var turn := _ink(Rect2(80, 45, 380, 34), turn_text, 22)
	var turn_face := _style(CREAM)
	turn_face.set_content_margin_all(0)
	turn_face.set_corner_radius_all(14)
	turn_face.corner_radius_bottom_left = 0
	turn_face.corner_radius_bottom_right = 0
	turn.add_theme_stylebox_override("normal", turn_face)
	turn.add_theme_color_override("font_color", Color("#00695f"))
	var round_text := "Round %d" % game.Round
	round_text += "  ·  Global %d/%d" % [game.GlobalProgress, game.GlobalTotal]
	var progress := _ink(Rect2(80, 78, 380, 30), round_text, 18)
	var round_face := turn_face.duplicate() as StyleBoxFlat
	round_face.set_corner_radius_all(14)
	round_face.corner_radius_top_left = 0
	round_face.corner_radius_top_right = 0
	progress.add_theme_stylebox_override("normal", round_face)
	var next: Label
	if int(game.get("NextScheduledOrder", 0)) > 0:
		next = _ink(Rect2(10, 121, 520, 22), "Next %d · %s" % [game.NextScheduledOrder, game.NextScheduledGlobal], 15)
	var me: Dictionary = game.Players[int(game.Actor)]
	var shown_rep := int(me.Reputation)
	if (animate_roll or animate_travel) and int(game.Actor) == int(game.Active) and last_roll_reputation >= 0:
		shown_rep = last_roll_reputation
	var roll := incoming_roll
	var throws := incoming_throws
	var signature := incoming_signature
	var result_plate: Panel
	var fixed_settled := [false]
	# The engine retains the previous turn's dice until the next roll.
	if (not throws.is_empty() and game.Phase != "roll") or animate_travel:
		var dice: Array = roll.get("Final", throws.back()) if not throws.is_empty() else []
		var single := bool(roll.get("SingleDie", false))
		var plate := Panel.new()
		result_plate = plate
		tray.add_child(plate)
		plate.position = Vector2(115, 334 if animate_roll else 210)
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
		var caption_text := ""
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
				var extent := Vector2(220, 42) if compact else Vector2(280, 86)
				if caption.text.is_empty() and not dice_controls.is_empty() and not reward_label.visible:
					extent.x = 7 + 39 * dice_controls.size() if compact else 17 + 67 * dice_controls.size()
				plate.position.x = 270 - extent.x / 2
				plate.size = extent
				for index in dice_controls.size():
					var die: Control = dice_controls[index]
					die.position = Vector2(6 + index * 39, 4) if compact else Vector2(12 + index * 67, 12)
					die.scale = Vector2.ONE * (0.56 if compact else 1.0)
				caption.position = Vector2(0, 8) if dice_controls.is_empty() else (Vector2(90, 8) if compact else Vector2(150, 30))
				caption.size = Vector2(plate.size.x, 28) if dice_controls.is_empty() else Vector2(125, 28)
		if game.Phase == "adjust":
			_watch_drawer(plate, func(): plate.visible = not scroll.visible)
		_watch_drawer(plate, update_plate)
		update_plate.call()
		if animate_roll or animate_travel:
			var sequence := create_tween().bind_node(plate)
			board_motion = sequence
			sequence.finished.connect(func(): board_motion = null, CONNECT_ONE_SHOT)
			if bot_step:
				bot_pause = 1.65 if game.has("EncounterResult") or game.get("Prompt", "") != "" else 0.45
			if rerolled:
				sequence.tween_callback(func(): effect.set_meta("kind", "reroll"); effect.queue_redraw())
				sequence.tween_interval(0.2)
			var queue_throw := func(throw_index: int) -> void:
				var confirmed: Array = throws[throw_index]
				var last_throw: bool = throw_index == throws.size() - 1
				var honey_extra: bool = throw_index + 2 == int(roll.get("HoneyExtraThrow", 0))
				sequence.tween_callback(func():
					for index in dice_controls.size():
						dice_controls[index].set_meta("value", int(confirmed[index]))
						dice_controls[index].queue_redraw()
					if throw_index > 0 and animate_travel:
						plate.position.y = 334
						plate.modulate.a = 1
					caption.text = "" if throw_index > 0 else "Rolling"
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
			# A kept first throw was already shown during Second Chance.
			var kept_first := last_roll_phase == "first-throw" and not rerolled
			if animate_roll:
				for index in range(int(kept_first), 1 if animate_travel else throws.size()):
					queue_throw.call(index)
			var clear_throw := func():
				effect.set_meta("kind", "")
				effect.queue_redraw()
				caption.text = caption_text
				update_plate.call()
			sequence.tween_callback(clear_throw)
			var prior_strength := last_roll_strength
			var prior_intelligent := last_roll_intelligent
			var prior_inventory := last_roll_inventory.duplicate()
			var travel_labels := [turn, progress]
			if next:
				travel_labels.append(next)
			if animate_travel:
				# Track the same confirmed tiles as the piece, within the board viewport.
				const ZOOM := 0.18
				var pan := func(tile: int) -> Vector2:
					var point := campus._point(tile)
					return (board_view.size / 2 - 2 * point) * ZOOM
				sequence.tween_callback(func(): board_view.clip_contents = false)
				sequence.tween_property(campus, "scale", Vector2.ONE * (1 + ZOOM), 0.32).set_trans(Tween.TRANS_SINE)
				sequence.parallel().tween_property(campus, "position", pan.call(route_start), 0.32).set_trans(Tween.TRANS_SINE)
				sequence.parallel().tween_property(plate, "modulate:a", 0.0, 0.2)
				for label in travel_labels:
					sequence.parallel().tween_property(label, "self_modulate:a", 0.0, 0.15)
				# Pause on each intermediate tile, keeping the camera close for the next throw.
				for step in range(1, distance + 1):
					var next_throw: int = throw_stops.get(step, 0) if animate_roll else 0
					var stop := step == distance or next_throw > 0
					var position: int = posmod(route_start + step * (1 if forward else -1), count)
					sequence.tween_callback(func():
						campus.step_from = int(presentation.Players[int(game.Active)].Position)
						campus.step_direction = 1 if step % 2 else -1
						campus.jumping = stop
						campus.step_progress = 0
						presentation.Players[int(game.Active)].Position = position
						campus.travel_effect = 4 if str(game.Locations[position].ID) == "gate" else (1 if forward else 3)
						campus.queue_redraw())
					var duration := 0.27 if stop else 0.15
					sequence.tween_property(campus, "step_progress", 1.0, duration).from(0.0)
					sequence.parallel().tween_property(campus, "position", pan.call(position), duration)
					if next_throw > 0:
						sequence.tween_callback(func():
							campus.travel_effect = 0
							campus.queue_redraw())
						sequence.tween_interval(0.15)
						queue_throw.call(next_throw)
						sequence.tween_property(plate, "modulate:a", 0.0, 0.16)
						sequence.tween_callback(clear_throw)
			var arrive := func():
				plate.position.y = 210
				if not preview:
					campus.game = game
				if teleported:
					campus.teleport_seat = int(game.Active)
					var teleport_end := create_tween().bind_node(campus)
					teleport_end.tween_interval(0.8)
					teleport_end.tween_callback(func(): campus.teleport_seat = -1; campus.queue_redraw())
				campus.travel_effect = 2 if animate_travel else 0
				if animate_travel:
					campus.step_progress = 0
					create_tween().bind_node(campus).tween_property(campus, "step_progress", 1.0, 0.28)
				campus.queue_redraw()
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
						var reward_top := 96.0 if not dice_controls.is_empty() else 34.0
						effect.set_meta("icon_y", reward_top - 14.0)
						plate.position.x = 130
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
				plate.modulate.a = 1
				caption.show()
				caption.text = caption_text
				update_plate.call()
				if game.has("EncounterResult") and game.Phase != "reconcile":
					_encounter_receipt(game, campus, true)
				elif (not scroll.visible and not is_instance_valid(global_dialog)
						and pages.has("Actions") and game.Actions and game.Phase not in ["end", "roll", "location"]):
					_choices()
			sequence.tween_callback(arrive)
			if animate_travel:
				sequence.tween_interval(0.16)
				sequence.tween_property(campus, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_SINE)
				sequence.parallel().tween_property(campus, "position", Vector2.ZERO, 0.42).set_trans(Tween.TRANS_SINE)
				for label in travel_labels:
					sequence.parallel().tween_property(label, "self_modulate:a", 1.0, 0.18).set_delay(0.24)
				sequence.tween_callback(func(): board_view.clip_contents = true)
				if not (game.Phase == "location" and game.Actions and _offers_conquest(game)):
					sequence.tween_property(plate, "modulate:a", 1.0, 0.16)
					sequence.tween_interval(0.45)
			sequence.tween_callback(func():
				if not pending_global_announcements.is_empty():
					board_motion.pause()
					_show_next_global_announcement())
			sequence.tween_callback(settle)
	if live_transition and last_roll_room == room:
		if campus.property_effect == "conquer" and game.get("PropertyStatus", {}).get(str(campus.effect_position), {}).get("CompletedBlock"):
			_property_notice("Blok A–D complete · visit and loss ×2")
		if last_roll_phase == "end" and last_roll_seat != int(game.Active) and last_protection.size() == count:
			for index in count:
				if int(last_protection[index]) == int(game.Active) and int(game.ProtectedLocations[index]) < 0:
					_property_notice("Protection expired · " + game.Locations[index].Name)
					break
		if game.has("TargetResult"):
			if board_motion:
				board_motion.finished.connect(_target_feedback.bind(game), CONNECT_ONE_SHOT)
			else:
				_target_feedback(game)
		elif not (animate_roll and roll.has("SuratDoktor")) and game.GlobalProgress <= last_global_announcement:
			_inventory_feedback(game)
	last_inventory_modes = game.get("InventoryModes", {})
	last_inventory_names = game.get("InventoryNames", {})
	last_roll_signature = signature
	last_roll_room = room
	last_roll_seat = int(game.Active)
	last_roll_phase = str(game.Phase)
	last_roll_position = int(game.Players[int(game.Active)].Position)
	last_anticlockwise = game.get("Anticlockwise", false)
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
	notebook.draw.connect(_draw_notebook.bind(notebook))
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
	var toolbar := _match_toolbar(focus)
	categories = GridContainer.new()
	categories.columns = 2
	screen.add_child(categories)
	if live_transition and game.get("PromptHeroine", "") != "":
		tray.set_meta("entrance", true)
	var waiting_label: Label
	var landing: VBoxContainer
	var deed: Control
	var shade: ColorRect
	var hand: CardHand
	# Skip only a forced pass. Optional cards, romance and activities stay playable.
	if game.Actions and game.Actions.size() == 1 and game.Actions[0].ID in ["skip-location", "end"]:
		card_frame = false
		auto_pass = game.Actions[0].ID
		pass_delay = 0.15 if auto_pass == "skip-location" else 1.2
		if settled or game.has("EncounterResult") or game.has("DebtResult") or game.has("PropertyIncomeResult"):
			pass_delay = 2.5
		roll_button = _primary("Continue", _command.bind(auto_pass, version))
		roll_button.hide()
	elif game.Phase in ["location", "fight-loss"] and game.Actions:
		card_frame = false
		if _offers_conquest(game):
			deed = _location_card(game, game.Locations[int(me.Position)])
			shade = _card_shade(tray)
			shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		landing = _landing_controls(game, deed)
	else:
		_decisions(game)
	if not roll_button and not landing:
		if game.Actions:
			roll_button = _primary("Cover debt" if game.Phase == "reconcile" else "Your choices", _choices)
			var choices_button := roll_button
			var action_page: Control = pages.Actions
			_watch_drawer(choices_button, func():
				if is_instance_valid(choices_button):
					choices_button.visible = not board_motion and not scroll.visible)
			if card_frame or action_page.has_meta("free_time"):
				shade = _card_shade(field)
				field.move_child(shade, notebook.get_index())
				var update_shade := func():
					shade.visible = action_page.is_visible_in_tree() or (is_instance_valid(profile_origin) and notebook.is_visible_in_tree())
				action_page.visibility_changed.connect(update_shade)
				notebook.visibility_changed.connect(update_shade)
				choices_button.draw.connect(func():
					var p := Vector2(choices_button.size.x - 27, choices_button.size.y / 2 - 3)
					choices_button.draw_line(p, p + Vector2(7, 7), Color.WHITE, 2.5, true)
					choices_button.draw_line(p + Vector2(7, 7), p + Vector2(14, 0), Color.WHITE, 2.5, true))
			if not animate_roll and not animate_travel and game.get("EncounterResult", {}).get("Mode") != "romantic":
				_choices()
		elif not bot_step:
			var actors := PackedStringArray()
			for seat in game.DecisionMakers if game.DecisionMakers else []:
				actors.append(game.Players[int(seat)].Name)
			var waiting: String = "Waiting for " + (", ".join(actors) if actors else active.Name)
			if waiting.length() > 27 and actors.size() <= 1 and (actors.is_empty() or actors[0] == active.Name):
				waiting = "Waiting for player " + str(int(game.Active) + 1)
			if game.Phase == "reconcile":
				waiting += " · %d rep owed" % game.ReconciliationDebt
			waiting_label = _ink(Rect2(40, 686, 325, 35), waiting, 20)
			waiting_label.draw.connect(func():
				var p := Vector2(-16, 17)
				waiting_label.draw_polyline([p + Vector2(-5, -7), p + Vector2(5, -7), p + Vector2(-5, 7), p + Vector2(5, 7), p + Vector2(-5, -7)], DARK, 2, true))
	if board_motion:
		focus.disabled = true
		board_motion.finished.connect(func(): focus.disabled = scroll.visible, CONNECT_ONE_SHOT)
		if roll_button and auto_pass.is_empty():
			var primary := roll_button
			primary.hide()
			board_motion.finished.connect(func(): primary.visible = not (pages.has("Actions") and pages.Actions.is_visible_in_tree()), CONNECT_ONE_SHOT)
	if auto_pass.is_empty() and game.Actions and game.InventoryModes.values().has("usable"):
		hand = CardHand.new(game, ACTION_ART, roll_button, result_plate)
		field.add_child(hand)
		hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hand.play.connect(_play_hand_card.bind(version))
		hand.visible = not scroll.visible and not board_motion
		if board_motion:
			board_motion.finished.connect(func(): hand.visible = not scroll.visible, CONNECT_ONE_SHOT)
	if landing:
		var show_landing := func():
			if is_instance_valid(landing) and landing.get_parent() == tray:
				landing.visible = not scroll.visible and not (hand and hand.strip.visible) and not board_motion
		_watch_drawer(landing, show_landing)
		if deed and result_plate:
			landing.visibility_changed.connect(func():
				result_plate.visible = not landing.visible and not notebook.visible and not fixed_settled[0])
			if landing.visible:
				result_plate.hide()
		if hand:
			hand.strip.visibility_changed.connect(show_landing)
		landing.visible = not scroll.visible and not board_motion
		if board_motion:
			board_motion.finished.connect(show_landing, CONNECT_ONE_SHOT)
		if deed:
			var update_shade := func():
				shade.visible = landing.visible
				if hand:
					hand.modulate = Color("#787f85") if landing.visible else Color.WHITE
			landing.visibility_changed.connect(update_shade)
			update_shade.call()
		if deed and live_transition:
			if landing.visible:
				_reveal_location(landing, deed)
			else:
				landing.visibility_changed.connect(_reveal_location.bind(landing, deed), CONNECT_ONE_SHOT)
	if game.Phase == "roll" and roll_button and roll_button.icon:
		var dim := ColorRect.new()
		dim.color = Color(0.03, 0.10, 0.15, 0.26)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		field.add_child(dim)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.z_index = 2
		var dice_button := roll_button
		var update_prompt := func():
			dim.visible = dice_button.visible and not scroll.visible and not focus.button_pressed and not (hand and hand.strip.visible)
			turn.z_index = 3 if dim.visible else 0
			progress.z_index = turn.z_index
			dice_button.z_index = turn.z_index
		_watch_drawer(dim, update_prompt)
		focus.pressed.connect(update_prompt)
		dice_button.visibility_changed.connect(update_prompt)
		if hand:
			hand.strip.visibility_changed.connect(update_prompt)
		update_prompt.call()
	# Give the center to the active choice until the board is clear again.
	var show_status := func():
		var clear := not scroll.visible and not deed and not focus.button_pressed
		turn.visible = clear or field.size.x < 1080
		progress.visible = turn.visible
		if next:
			next.visible = clear
	focus.pressed.connect(show_status)
	_watch_drawer(turn, show_status)
	var roll_choice: bool = game.Phase in ["movement", "first-throw"] and hand != null and result_plate != null
	if roll_choice and roll_button:
		var move := roll_button
		_watch_drawer(move, func(): move.visible = not scroll.visible and not board_motion)
	var fit := func():
		var margin := (field.size - tray.size) / 2
		var wide := field.size.x >= 1080
		if game.Phase == "adjust" and result_plate:
			result_plate.visible = not notebook.visible and not scroll.visible
		scroll.pivot_offset = scroll.size / 2
		notebook.position = field.size / 2 - notebook.pivot_offset
		_fit_drawer()
		toolbar.position = Vector2(540 + margin.x - 230, 10 - margin.y)
		if deed:
			shade.position = -margin
			shade.size = field.size
		for i in chips.size():
			var chip := chips[i]
			var right := i >= 2
			var bottom := i == 0 or i == 3
			chip.position.x = 540 + margin.x - 264 if right else 12 - margin.x
			chip.position.y = 760 + margin.y - 111 if bottom else 88 - margin.y
		board_view.size = _board_size()
		campus.size = board_view.size
		var board_scale := 1.0 if wide else minf(1.0, (field.size.y - 424) / board_view.size.y)
		board_view.scale = Vector2.ONE * board_scale
		board_view.position = (tray.size - board_view.size * board_scale) / 2
		board_view.position.y -= 62 if wide else 19
		var top := board_view.position.y
		var resting: bool = game.Phase == "roll"
		show_status.call()
		turn.position = Vector2(80, 265 if resting else 112) if wide else Vector2(12 - margin.x, 10 - margin.y)
		progress.position = turn.position + Vector2(0, 33)
		turn.size.x = 380 if wide else minf(field.size.x - 254, 380)
		progress.size.x = turn.size.x
		if next:
			next.position.y = turn.position.y + 71 if wide else top + board_view.size.y * board_scale * (0.46 if resting else 0.17)
			next.add_theme_font_size_override("font_size", 18)
		if is_instance_valid(receipt):
			receipt.position.y = next.position.y + next.size.y + 24 if next else (turn.position.y + 88 if wide else 310)
		var controls_y := 660.0 if wide else top + board_view.size.y * board_scale + 42
		if landing:
			var comparison: bool = game.has("PendingFight") or game.get("FightOffers", {}).has("fight")
			if deed:
				var short := not wide and field.size.y < 944
				deed.custom_minimum_size = Vector2(262, 350) if wide else (Vector2(183, 236) if short else Vector2(209, 272))
				landing.position.y = 165 if wide else (158 if short else 127)
			else:
				landing.position.y = (302 if wide else 244) if comparison else 344
			if is_instance_valid(result_plate) and comparison:
				result_plate.position.y = 210 if wide else 152
		if is_instance_valid(roll_button):
			var inset := (274 - roll_button.custom_minimum_size.x) / 2
			roll_button.position.x = 133 + inset
			roll_button.position.y = controls_y
			if game.Phase == "end" and wide:
				var has_receipt := settled or game.has("EncounterResult") or game.has("DebtResult") or game.has("PropertyIncomeResult")
				roll_button.position = Vector2(133, 545 if has_receipt else 346)
			elif game.Phase == "roll":
				# Keep the dice beside the track, even as the hand opens or closes.
				if (field.size.x - board_view.size.x * board_scale) / 2 >= 94:
					roll_button.position = Vector2(board_view.position.x + board_view.size.x * board_scale + 10, top + board_view.size.y * board_scale - 84)
				else:
					roll_button.position = Vector2(438, controls_y)
			elif roll_choice and not board_motion and not scroll.visible:
				if wide:
					var row_width := result_plate.size.x + 14 + roll_button.size.x
					result_plate.position = Vector2(270 - row_width / 2, 222)
					roll_button.position = result_plate.position + Vector2(result_plate.size.x + 14, (result_plate.size.y - roll_button.size.y) / 2)
				else:
					result_plate.position = Vector2(270 - result_plate.size.x / 2, 110 if hand.strip.visible else 210)
			elif hand and wide and not scroll.visible:
				roll_button.position = Vector2(270 - roll_button.size.x / 2, 346)
		if is_instance_valid(waiting_label):
			waiting_label.position.y = controls_y + 14
	if roll_choice:
		hand.strip.visibility_changed.connect(fit)
		if board_motion:
			board_motion.finished.connect(fit, CONNECT_ONE_SHOT)
	if hand:
		_watch_drawer(hand, func():
			if is_instance_valid(field) and hand.get_parent() == field:
				hand.visible = not scroll.visible and not board_motion
				fit.call())
	field.resized.connect(fit)
	fit.call()


func _choices() -> void:
	scroll.show()
	_section("Actions")
	if card_frame and card_glint_version != version:
		card_glint_version = version
		var front: Control = pages.Actions
		front.create_tween().tween_property(front, "modulate:a", 1.0, 0.2).from(0.0).set_trans(Tween.TRANS_SINE)
		var glint := ColorRect.new()
		glint.color = Color("#c8fff2")
		glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(glint)
		glint.position = scroll.position + Vector2(36, 0) * scroll.scale
		glint.size = Vector2(90, 4) * scroll.scale
		var tween := create_tween()
		tween.tween_property(glint, "modulate:a", 0.0, 0.18)
		tween.tween_callback(glint.queue_free)
		_card_feedback()


func _card_feedback() -> void:
	# These short, nonblocking accents never cover input or delay a decision.
	var accent := Control.new()
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(accent)
	accent.position = scroll.position
	accent.size = scroll.size * scroll.scale
	accent.draw.connect(func():
		var bounds := Rect2(Vector2.ZERO, accent.size)
		accent.draw_rect(bounds.grow(-3), Color("#c8fff21c"), true)
		accent.draw_rect(bounds.grow(-3), Color("#a8f5d988"), false, 5.0)
	)
	var tween := create_tween()
	tween.tween_property(accent, "modulate:a", 0.0, 0.18)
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
	_primary_face(primary)
	spinner = TextureRect.new()
	spinner.texture = preload("res://spinner.svg")
	spinner.position = Vector2(10, 15)
	spinner.pivot_offset = Vector2(18, 18)
	spinner.visible = busy
	primary.disabled = busy
	primary.add_child(spinner)
	return primary


func _primary_face(primary: Button) -> void:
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


func _offers_conquest(game: Dictionary) -> bool:
	# A base price alone does not mean the server offers conquest.
	var costs: Dictionary = game.get("ConquestCosts", {})
	return game.Actions.any(func(action): return costs.has(action.ID))


func _reveal_location(landing: VBoxContainer, deed: Control) -> void:
	deed.modulate.a = 0
	var reveal := landing.create_tween()
	reveal.tween_property(deed, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	var actions := deed.get_children()
	actions.append(landing.get_child(-1))
	for action in actions:
		action.hide()
		action.modulate.a = 0
	reveal.tween_callback(func():
		for action in actions:
			action.show())
	for action in actions:
		reveal.parallel().tween_property(action, "modulate:a", 1.0, 0.18)


func _location_card(game: Dictionary, location: Dictionary) -> Control:
	var card := Control.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.accessibility_name = "%s · %s · Unowned" % [location.Name, location.Kind]
	var discounts := PackedStringArray()
	for action in game.Actions:
		if action.ID == "conquer":
			discounts.clear()
			break
		if game.ConquestCosts.has(action.ID):
			var item := "action-" + str(action.ID).trim_prefix("basic:")
			discounts.append("%s · %d rep" % [game.InventoryNames[item], game.ConquestCosts[action.ID]])
	card.draw.connect(_draw_location_card.bind(card, location, discounts))
	return card


func _draw_location_card(card: Control, location: Dictionary, discounts: PackedStringArray) -> void:
	var font := card.get_theme_default_font()
	var shadow := _style(Color("#bb925c"))
	shadow.set_corner_radius_all(13)
	shadow.shadow_size = 6
	shadow.shadow_color = Color("#20334555")
	card.draw_set_transform(Vector2.ZERO, 0, card.size / Vector2(164, 219))
	card.draw_style_box(shadow, Rect2(1, 4, 162, 218))
	card.draw_texture_rect(preload("res://location-card.svg"), Rect2(0, 0, 164, 219), false)
	var art := Campus.location_art(location.ID)
	if art:
		var region := Campus.location_region(location.ID, art)
		var extent := region.size
		extent *= 104.0 / maxf(extent.x, extent.y)
		card.draw_texture_rect_region(art, Rect2(Vector2(82, 78) - extent / 2, extent), region)
	card.draw_string(font, Vector2(0, 22), str(location.Kind).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 164, 11, CREAM)
	var title_size := 20
	while title_size > 10 and font.get_string_size(location.Name, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > 150:
		title_size -= 1
	card.draw_string(font, Vector2(7, 152), location.Name, HORIZONTAL_ALIGNMENT_CENTER, 150, title_size, Campus.NAVY)
	for i in discounts.size():
		var y := 189 if discounts.size() == 1 else 180 + i * 18
		card.draw_string(font, Vector2(0, y), discounts[i], HORIZONTAL_ALIGNMENT_CENTER, 164, 11, DARK)


func _landing_controls(game: Dictionary, deed: Control) -> VBoxContainer:
	var stack := VBoxContainer.new()
	tray.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stack.grow_vertical = Control.GROW_DIRECTION_END
	var position_index := int(game.Players[int(game.Actor)].Position)
	var owner := int(game.Owners[position_index])
	var offers: Dictionary = game.get("FightOffers", {})
	var encounter: Dictionary = game.get("EncounterResult", {})
	if int(encounter.get("Amount", 0)) > 0 or encounter.get("Mode") == "item":
		var message: String = encounter.Reward
		if int(encounter.Amount) > 0:
			message = "%s · +%d non-usable rep" % [_buff_name(game, encounter.Heroine), encounter.Amount]
		var reward := _label(stack, message, 18, Campus.NAVY)
		reward.custom_minimum_size.x = 414
		reward.add_theme_stylebox_override("normal", _style(CREAM))
	if deed:
		stack.add_child(deed)
	elif offers.has("fight") or game.has("PendingFight"):
		var panel := Panel.new()
		stack.add_child(panel)
		var face := _style(CREAM)
		face.set_corner_radius_all(32)
		face.shadow_color = Color("#21493b55")
		face.shadow_offset = Vector2(0, 4)
		face.shadow_size = 2
		panel.add_theme_stylebox_override("panel", face)
		var loss := game.has("PendingFight")
		var preview: Dictionary = game.PendingFight.Preview if loss else offers.fight
		panel.custom_minimum_size = Vector2(516, 144)
		panel.draw.connect(_fight_comparison.bind(panel, preview, game.Players[owner].Name, int(game.get("GengDormBonus", 0))))
		var armed: bool = game.get("ArmedKeys") and owner < game.ArmedKeys.size() and game.ArmedKeys[owner]
		var win := "Blocked · No takeover" if armed else "Take over for %d rep" % preview.WinCost
		var result := "Win · %s    Lose · Pay %d rep" % [win, preview.LossCost]
		if loss:
			result = "Rolled %d · Needed %d or less" % [game.PendingFight.Roll, preview.Chance]
		var outcomes := _label(panel, result, 20, Campus.NAVY)
		outcomes.position = Vector2(4, 108)
		outcomes.size = Vector2(508, 32)
	stack.add_theme_constant_override("separation", 14)
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	for action in game.Actions:
		var id: String = action.ID
		if id.begins_with("romance:"):
			_romance_action(game, action)
		elif id == "conquer":
			var buy := _button("Conquer · %d rep" % game.ConquestCosts[id], _command.bind(id, version), deed)
			_primary_face(buy)
			buy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			buy.offset_left = 10
			buy.offset_right = -10
			buy.custom_minimum_size.y = 54
			buy.anchor_top = 0.77
			buy.offset_top = -5
			buy.offset_bottom = -10
			buy.resized.connect(func():
				var size := 23 if buy.size.x > 210 else 18
				buy.add_theme_font_size_override("font_size", size))
			for state in ["normal", "hover", "pressed", "disabled"]:
				var face := buy.get_theme_stylebox(state) as StyleBoxFlat
				face.content_margin_left = 3
				face.content_margin_right = 3
				face.set_corner_radius_all(14)
		elif id == "skip-location":
			_landing_button(row, "Skip", id, false)
		elif id == "pay":
			var name_tag: String = game.Players[owner].Name
			if name_tag.length() > 8:
				name_tag = "P%d" % (owner + 1)
			_landing_button(row, "Pay %s · %d rep" % [name_tag, game.VisitCost], id, not offers.has("fight"))
		elif id == "fight":
			_landing_button(row, "Fight", id, true)
		elif id == "fight:accept-loss":
			_landing_button(row, "Accept loss · Pay %d rep" % game.PendingFight.Preview.LossCost, id, true)
	return stack


func _landing_button(row: HBoxContainer, title: String, id: String, primary: bool) -> void:
	var button := _button(title, _command.bind(id, version), row)
	_primary_face(button)
	var width := 190 if id in ["skip-location", "fight"] else 300
	if id == "fight:accept-loss":
		width = 460
	button.custom_minimum_size = Vector2(width, 72)
	button.add_theme_font_size_override("font_size", 23 if id == "pay" else 25)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var face := button.get_theme_stylebox(state) as StyleBoxFlat
		face.content_margin_left = 8
		face.content_margin_right = 8
		if not primary:
			face.bg_color = CREAM if state == "normal" else Color("#e5d6b8")
			face.shadow_color = Color("#976e48")
			face.set_border_width_all(0)
	if not primary:
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(key, DARK)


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


func _fight_comparison(panel: Control, fight: Dictionary, owner: String, defense: int) -> void:
	var font := panel.get_theme_default_font()
	var mid := panel.size.x / 2
	var dial := Vector2(mid, 62)
	var teal := Color("#00695f")
	panel.draw_string(font, Vector2(0, 21), "Strength ×%d · Intelligence ×%d" % [fight.StrengthMultiplier, fight.IntelligenceMultiplier], HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 18, Campus.NAVY)
	for side in [-1, 1]:
		var x: float = mid + side * 150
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


func _friendship(game: Dictionary, id: String) -> Dictionary:
	for heroine in (game.Heroines if game.Heroines else []):
		if heroine.ID == id:
			return heroine
	return {}


func _heart_row(parent: Control, count: int, earned: bool) -> Label:
	var hearts := _label(parent, "", 22, Campus.NAVY)
	hearts.custom_minimum_size.y = 37
	hearts.accessibility_name = "%d of 5 hearts" % count
	hearts.draw.connect(_draw_hearts.bind(hearts, count, true, earned))
	return hearts


func _encounter_receipt(game: Dictionary, campus: Campus, animate: bool) -> void:
	var result: Dictionary = game.EncounterResult
	var player: Dictionary = game.Players[int(result.Player)]
	var heroine := _friendship(game, result.Heroine)
	var count := int(heroine.Hearts[int(result.Player)])
	var earned := int(result.Amount) > 0
	var romance: bool = result.Mode == "romantic"
	if game.Phase == "location" and game.Actions:
		# A choice already showed the reward. Automatic rewards travel with the landing controls.
		if not earned and result.Mode != "item":
			return
		if game.Actions.size() != 1 or game.Actions[0].ID != "skip-location":
			return
	var panel := _float(tray, Rect2(55, 294, 430, 244), CREAM)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := panel.get_theme_stylebox("panel") as StyleBoxFlat
	face.set_border_width_all(3)
	face.border_color = DARK
	face.set_content_margin_all(9)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var pose: String = result.Mode
	if romance:
		pose = "received" if count == 5 else "date"
	elif earned:
		pose = "friendship"
	var art := Art.illustration(row, heroine.ID, pose, 122)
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
	var actor := _label(lines, "%s · Friendship up" % player.Name if earned else "%s · %s" % [player.Name, "Consolation" if result.Mode == "meet" else result.Title], 20, Campus.NAVY)
	if romance:
		actor.text = "%s and %s" % [player.Name, heroine.Config.Name]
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
	var update_receipt := func():
		panel.visible = campus.scale == Vector2.ONE and not scroll.visible
	campus.draw.connect(update_receipt)
	_watch_drawer(panel, update_receipt)
	update_receipt.call()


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


func _next_heart(parent: VBoxContainer, heroine: Dictionary, player: Dictionary, count: int) -> void:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var caption := _label(line, "Next heart", 20, DARK)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var requirement := _heart_requirement(heroine, player, count).get_slice(" · ", 1)
	var value := _label(line, requirement, 21, DARK)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.size_flags_stretch_ratio = 1.7
	if count == 1:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 14
		bar.max_value = heroine.Config.Strength if heroine.Config.Strength else heroine.Config.Intelligence
		bar.value = player.Strength if heroine.Config.Strength else player.Intelligent
		bar.add_theme_stylebox_override("background", _style(Color("#e1d8bd")))
		bar.add_theme_stylebox_override("fill", _style(Color("#158875")))
		parent.add_child(bar)


func _encounter_front(front: VBoxContainer, game: Dictionary) -> void:
	var heroine := _friendship(game, prompt_heroine)
	var count := int(heroine.Hearts[int(game.Actor)])
	var mode: String = game.PromptHeroineMode
	var page := front.get_parent()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	front.add_child(row)
	var wide := wide_encounter
	row.custom_minimum_size.y = 460
	var profile := Button.new()
	page.set_meta("profile", profile)
	row.add_child(profile)
	profile.custom_minimum_size.x = 276 if wide else 150
	profile.accessibility_name = heroine.Config.Name + " profile"
	profile.pressed.connect(_open_heroine.bind(game.Heroines.find(heroine), profile))
	for state in ["normal", "hover", "pressed"]:
		profile.add_theme_stylebox_override(state, _style(Color("#b8dfd0") if state == "normal" else MINT))
	profile.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT))
	profile.draw.connect(func(): profile.draw_circle(profile.size * Vector2(0.5, 0.42), profile.size.x * 0.38, CREAM))
	var portrait := Art.picture(profile, Art.texture(heroine.ID, mode), Vector2.ZERO)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	var link := _label(profile, "Profile ›", 20, DARK)
	link.mouse_filter = Control.MOUSE_FILTER_IGNORE
	link.add_theme_stylebox_override("normal", _style(CREAM))
	link.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	link.offset_left = -126
	link.offset_top = -58
	link.offset_right = -12
	link.offset_bottom = -12
	link.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var identity := VBoxContainer.new()
	row.add_child(identity)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_theme_constant_override("separation", 11)
	var heading: String = game.Prompt
	if heading.count(heroine.Config.Name) > 1:
		heading = heading.trim_prefix(str(heroine.Config.Name) + " • ")
	var title := _label(identity, heading, 36 if wide else 27, Campus.NAVY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var hearts := _heart_row(identity, count, false)
	hearts.custom_minimum_size.x = 235
	hearts.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if tray.has_meta("entrance"):
		hearts.visibility_changed.connect(_friendship_effect.bind(hearts, false), CONNECT_ONE_SHOT)
	if mode == "meet" and count in [1, 2]:
		_next_heart(identity, heroine, game.Players[int(game.Actor)], count)
	var text := "Choose a reward" if mode == "meet" else ""
	if game.Actions.any(func(action): return action.ID == "choose:move"):
		text = game.PromptDescription
	if text:
		var description := _label(identity, text, 21, DARK)
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for action in game.Actions:
		var caption := str(action.Label).replace("Gain ", "+").replace("Receive ", "+").replace(" reputation", " rep")
		if caption.begins_with("Pay ") and " for " in caption:
			caption = "+" + caption.get_slice(" for ", 1) + "\n" + caption.get_slice(" for ", 0)
		var choice := _button(caption, _command.bind(action.ID, version), identity)
		_primary_face(choice)
		choice.custom_minimum_size.y = 82
		choice.add_theme_font_size_override("font_size", 25 if wide else 21)
		if action.ID == "choose:item":
			choice.icon = INVENTORY_ICONS.get(heroine.Config.Heart4Item)
		elif "Strength" in caption:
			choice.icon = preload("res://bilik-gym.svg")
		elif "Intelligence" in caption:
			choice.icon = preload("res://buku-nota.svg")
		choice.expand_icon = true
		choice.add_theme_constant_override("icon_max_width", 54 if wide else 38)


func _confession_stats(config: Dictionary, player: Dictionary) -> String:
	if config.Heart5Strength:
		return "%d/%d Strength" % [player.Strength, config.Heart5Strength]
	return "%d/%d Intelligence" % [player.Intelligent, config.Heart5Intelligence]


func _romance_action(game: Dictionary, action: Dictionary) -> void:
	var partners := _category("Actions")
	partners.set_meta("partners", true)
	var invite := _button(action.Label, _section.bind(action.ID), partners)
	_style_command(invite)
	_romance_review(game, action.ID, invite)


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
	var profile := Button.new()
	header.add_child(profile)
	profile.text = "Profile"
	profile.add_theme_color_override("font_color", DARK)
	profile.add_theme_color_override("font_hover_color", DARK)
	profile.set_meta("return_page", command)
	profile.pressed.connect(_open_heroine.bind(game.Heroines.find(heroine), profile))
	_style_command(profile)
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
		cost += " · " + _confession_stats(config, player) + "\n+ %d × %s" % [heroine.Heart5ItemCount, str(config.Heart4Item).replace("-", " ").capitalize()]
		commitment = "%s and %s · Partners\nUnlock the romance perk." % [player.Name, config.Name]
	elif config.Heart4ItemCount:
		cost += " + %d %s" % [config.Heart4ItemCount, str(config.Heart4Item).replace("-", " ").capitalize()]
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	var confirm := _button("Confess" if confession else "Confirm date", _command.bind(command, version), footer)
	var choice := _button(cost, func(): confirm.grab_focus(), front)
	_checked_choice(choice, ButtonGroup.new(), command)
	choice.button_pressed = true
	choice.add_theme_font_size_override("font_size", 19)
	_label(front, commitment, 18, Color("#874b68"))
	page.add_child(footer)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_property_face(confirm, 6)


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


func _free_time(page: VBoxContainer, actions: Array) -> void:
	page.set_meta("free_time", true)
	page.add_theme_constant_override("separation", 10)
	var back: Button = page.get_child(0)
	var header := HBoxContainer.new()
	page.add_child(header)
	back.reparent(header)
	back.text = "‹ Menu"
	back.custom_minimum_size = Vector2(84, 58)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_label(header, "Masa Lapang", 24, DARK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	for action in actions:
		var button := _button("", _command.bind(action.ID, version), grid)
		button.custom_minimum_size.y = 99
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.accessibility_name = action.Label
		button.tooltip_text = action.Label
		button.add_theme_stylebox_override("normal", _style(Color("#dceee8")))
		button.add_theme_stylebox_override("hover", _style(MINT))
		# The server supplies the available destinations, names and exact rewards.
		var parts := str(action.Label).split(" · ")
		var id := str(action.ID).trim_prefix("activity:")
		var art: Texture2D
		if parts.size() == 3:
			art = Art.texture(parts[0].to_lower(), "portrait")
		elif Campus.location_art(id):
			var icon := AtlasTexture.new()
			icon.atlas = Campus.location_art(id)
			icon.region = Campus.location_region(id, icon.atlas)
			art = icon
		var row := HBoxContainer.new()
		button.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 6
		row.offset_right = -6
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Art.picture(row, art, Vector2(54, 54))
		var lines := VBoxContainer.new()
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(lines)
		if parts.size() > 1:
			_label(lines, parts[0], 17, Campus.NAVY)
		_label(lines, parts[-1], 17, Color("#00695f"))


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
			if game.get("PromptActionMode", "") not in ["", "instant"]:
				description = "%s · %s" % [str(game.PromptActionMode).capitalize(), description]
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
	# The two movement choices already give the exact directions and distances.
	if game.Phase == "choose" and game.Actions.size() > 1:
		match game.get("PromptCardID", ""):
			"action-bas-sekolah", "action-salah-jalan": return
			"action-pilih-aktiviti-kokurikulum": description = "For this match"
	if description.is_empty():
		return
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
	card_category = str(game.get("PromptCategory", ""))
	prompt_heroine = str(game.get("PromptHeroine", ""))
	card_frame = field != null and card_category in ["action", "heroine"] and game.get("Prompt", "") != "" and not game.Actions.is_empty()
	var context := screen
	if field and game.Actions and game.Phase in ["first-throw", "movement"]:
		for action in game.Actions:
			if action.ID in ["roll:keep", "move:continue"]:
				roll_button = _primary("Keep roll" if action.ID == "roll:keep" else "Move", _command.bind(action.ID, version))
				roll_button.custom_minimum_size.x = 210
				roll_button.reset_size()
				return
	if field and game.Actions and game.Phase not in ["roll", "end"]:
		context = _category("Actions")
	if field and game.Phase == "activity" and game.Actions:
		_free_time(context, game.Actions)
		return
	if field and game.Phase == "adjust" and game.Actions:
		context.set_meta("location_plate", true)
		var natural := HBoxContainer.new()
		context.add_child(natural)
		Art.picture(natural, Art.texture("yaz", "portrait"), Vector2(46, 46))
		_label(natural, "%s  ·  Natural %s" % [_buff_name(game, "yaz"), _roll_pair(game.Roll.Throws.back(), game.Roll.SingleDie)], 20, CREAM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if game.get("Prompt", "") != "":
		if card_frame:
			var front := VBoxContainer.new()
			context.add_child(front)
			if prompt_heroine != "":
				_encounter_front(front, game)
			else:
				_card_front(front, context, game)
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
	if game.Actions and not (card_frame and prompt_heroine != ""):
		for action in game.Actions:
			var action_id: String = action.ID
			if action_id in ["end", "activity"]:
				roll_button = _primary(action.Label, _command.bind(action.ID, version))
				if action_id == "activity":
					roll_button.add_theme_font_size_override("font_size", 21)
			elif action_id == "roll":
				roll_button = _primary("", _command.bind(action.ID, version))
				roll_button.accessibility_name = action.Label
				roll_button.custom_minimum_size = Vector2(80, 80)
				for state in ["normal", "hover", "pressed", "disabled", "focus"]:
					var face := roll_button.get_theme_stylebox(state) as StyleBoxFlat
					face.set_content_margin_all(0)
					face.set_corner_radius_all(40)
					if state not in ["normal", "hover"]:
						continue
					face.border_color = Color("#9bf3cf")
					face.shadow_color = Color("#adffdd38")
					face.shadow_size = 12
					face.shadow_offset = Vector2.ZERO
					var pulse := roll_button.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					pulse.tween_property(face, "shadow_color", Color("#adffddcd"), 1.1)
					pulse.tween_property(face, "shadow_color", face.shadow_color, 1.1)
				var dice := AtlasTexture.new()
				dice.atlas = Campus.KIT
				dice.region = Campus.DICE
				roll_button.icon = dice
				roll_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				roll_button.add_theme_constant_override("icon_max_width", 60)
				roll_button.add_theme_color_override("icon_disabled_color", Color.TRANSPARENT)
				roll_button.reset_size()
				spinner.position = (roll_button.size - spinner.texture.get_size()) / 2
			else:
				var parent := context
				if field and action_id.begins_with("select:class:"):
					parent = _category("Class")
				elif field and action_id.begins_with("select:house:"):
					parent = _category("House")
				elif field:
					parent = _category("Actions")
				if field and action_id.begins_with("romance:"):
					_romance_action(game, action)
					continue
				var button := _button(action.Label, _command.bind(action.ID, version), parent)
				if action_id == "roll:reroll":
					button.draw.connect(func():
						var c := Vector2(20, button.size.y / 2)
						button.draw_arc(c, 12, -2.4, 2.4, 20, DARK, 2.0, true)
						button.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), DARK, false, 1.5)
						button.draw_circle(c, 1.5, DARK))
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
	var page: Control = _category("Locations") if field else screen
	var groups := {}
	for index in game.Locations.size():
		var owner := int(game.Owners[index])
		if owner < 0 and game.Locations[index].Kind == "special":
			owner = -2
		if not groups.has(owner):
			groups[owner] = []
		groups[owner].append(index)
	var owners := range(game.Players.size())
	var actor := int(game.Actor)
	if actor in owners:
		owners.erase(actor)
		owners.push_front(actor)
	for owner in owners + [-1, -2]:
		if owner not in groups:
			continue
		var heading := "Unowned" if owner == -1 else "Other spaces"
		if owner >= 0:
			heading = game.Players[owner].Name
		var bar := HBoxContainer.new()
		page.add_child(bar)
		if owner >= 0:
			var mark := _seat_mark(owner)
			mark.custom_minimum_size = Vector2(32, 36)
			bar.add_child(mark)
		var ink := Campus.NAVY if field else CREAM
		var title := _label(bar, heading, 21, ink)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_label(bar, str(groups[owner].size()), 21, ink).custom_minimum_size.x = 36
		for index in groups[owner]:
			var location: Dictionary = game.Locations[index]
			var tile := PanelContainer.new()
			tile.add_theme_stylebox_override("panel", _style(Color("#eee5cc")))
			page.add_child(tile)
			var row := HBoxContainer.new()
			tile.add_child(row)
			var atlas := Campus.location_art(location.ID)
			if atlas:
				var icon := AtlasTexture.new()
				icon.atlas = atlas
				icon.region = Campus.location_region(location.ID, atlas)
				Art.picture(row, icon, Vector2(50, 50))
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)
			_label(info, location.Name, 19, Campus.NAVY).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var notes := PackedStringArray()
			if location.Kind not in ["neutral", "special"]:
				notes.append(str(location.Kind).capitalize())
			for player in game.Players:
				if int(player.Position) == index:
					notes.append(player.Name)
			notes.append_array(_property_notes(game, index))
			info.alignment = BoxContainer.ALIGNMENT_CENTER
			if not notes.is_empty():
				_label(info, " · ".join(notes), 15, DARK).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			if int(location.Price) > 0:
				var cost := _label(row, "%d rep" % location.Price, 17, DARK)
				cost.custom_minimum_size.x = 74
				cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
