extends Control

const CREAM := Color("#fff7df")
const GOLD := Color("#ffcb70")
const DARK := Color("#103932")
const MINT := Color("#a1dfc3")

var origin := ""
var token := ""
var account_name := ""
var finished := false
var room := ""
var request := HTTPRequest.new()
var socket := WebSocketPeer.new()
var authorized := false
var busy := false
var pending_path := ""
var games_list: VBoxContainer
var confirmation: ConfirmationDialog
var room_details := ""
var scroll := ScrollContainer.new()
var retry_at := 0
var version := -1
var column := VBoxContainer.new()
var status := Label.new()
var screen := VBoxContainer.new()
var credential: LineEdit
var invite: LineEdit
var show_calendar := false
var show_global_history := false
var last_global_announcement := 0
var pending_global_announcements: Array[Dictionary] = []
var global_dialog: AcceptDialog


func _ready() -> void:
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
	_label(column, "PAIZIN  LAND", 34, GOLD)
	_label(column, "B O A R D    E D I T I O N", 14, MINT)
	column.add_child(status)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", GOLD)
	column.add_child(screen)
	screen.add_theme_constant_override("separation", 9)
	_logout()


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


func _button(caption: String, callback: Callable, parent: Node = screen) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 66
	button.add_theme_font_size_override("font_size", 20)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_stylebox_override("normal", _style(GOLD))
	button.add_theme_stylebox_override("hover", _style(CREAM))
	button.add_theme_color_override("font_color", DARK)
	button.add_theme_color_override("font_hover_color", DARK)
	button.pressed.connect(callback)
	parent.add_child(button)


func _toggle_calendar(game: Dictionary) -> void:
	show_calendar = not show_calendar
	version = -1
	_render(game)


func _toggle_global_history(game: Dictionary) -> void:
	show_global_history = not show_global_history
	version = -1
	_render(game)


func _show_next_global_announcement() -> void:
	if is_instance_valid(global_dialog) or pending_global_announcements.is_empty():
		return
	var event: Dictionary = pending_global_announcements.pop_front()
	global_dialog = AcceptDialog.new()
	global_dialog.title = "GLOBAL %d  •  %s" % [event.Number, event.Title]
	global_dialog.dialog_text = str(event.get("Description", ""))
	for detail in event.get("Details", []):
		if detail != event.Title:
			global_dialog.dialog_text += "\n" + str(detail)
	if event.get("PrivateDetail", "") != "":
		global_dialog.dialog_text += "\n" + str(event.PrivateDetail)
	add_child(global_dialog)
	global_dialog.confirmed.connect(_finish_global_announcement)
	global_dialog.canceled.connect(_finish_global_announcement)
	global_dialog.popup_centered(Vector2i(460, 240))


func _finish_global_announcement() -> void:
	if is_instance_valid(global_dialog):
		global_dialog.hide()
		global_dialog.queue_free()
		global_dialog = null
	call_deferred("_show_next_global_announcement")


func _clear() -> void:
	if is_instance_valid(confirmation):
		confirmation.queue_free()
		confirmation = null
	for child in screen.get_children():
		screen.remove_child(child)
		child.queue_free()


func _logout() -> void:
	token = ""
	account_name = ""
	_lobby()


func _lobby() -> void:
	status.text = ""
	if busy:
		request.cancel_request()
		busy = false
	_clear()
	room = ""
	room_details = ""
	scroll.scroll_vertical = 0
	finished = false
	show_calendar = false
	show_global_history = false
	version = -1
	last_global_announcement = 0
	pending_global_announcements.clear()
	if is_instance_valid(global_dialog):
		global_dialog.queue_free()
		global_dialog = null
	socket.close()
	socket = WebSocketPeer.new()
	authorized = false
	if account_name.is_empty():
		_label(screen, "Use your private account token to play.", 18, MINT)
		credential = LineEdit.new()
		credential.secret = true
		credential.placeholder_text = "Account token"
		credential.custom_minimum_size.y = 50
		screen.add_child(credential)
		_button("Log in", _login)
		return
	_label(screen, "Signed in as " + account_name, 20, MINT)
	_button("Create room", _enter.bind(false))
	invite = LineEdit.new()
	invite.placeholder_text = "Room code"
	invite.custom_minimum_size.y = 50
	screen.add_child(invite)
	_button("Join or resume room", _enter.bind(true))
	_button("Log out", _logout)
	_label(screen, "My Games", 23, GOLD)
	games_list = VBoxContainer.new()
	screen.add_child(games_list)
	_button("Refresh games", _refresh_games)
	_refresh_games()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		_refresh_games()


func _refresh_games() -> void:
	if not account_name.is_empty() and room.is_empty() and not busy:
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
		_label(games_list, "Create a room or join with a code to get started.", 16, MINT)
		return
	var sections := ["Your turn", "Waiting for others", "Waiting rooms", "Completed", "Abandoned", "Older version"]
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
				"incompatible":
					group = "Older version"
					detail = "Requires the previous server version"
				_:
					if not game.YourTurn and game.DecisionMakers:
						detail += "  •  Waiting for " + _seat_names(game.Names, game.DecisionMakers)
			if group != section:
				continue
			if not heading:
				_label(games_list, section, 19, MINT)
				heading = true
			_label(games_list, ", ".join(game.Names), 16)
			if group == "Older version":
				_label(games_list, game.Room + "  •  " + detail, 16)
			else:
				_button(detail + "\n" + game.Room, _open_room.bind(game.Room), games_list)


func _open_room(id: String) -> void:
	if busy:
		return
	room = id
	scroll.scroll_vertical = 0
	_clear()
	_label(screen, "Connecting…")
	_connect_room()


func _confirm_action(caption: String, message: String, path: String, body: Dictionary) -> void:
	if busy or is_instance_valid(confirmation):
		return
	confirmation = ConfirmationDialog.new()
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


func _vote_controls(game: Dictionary) -> void:
	var voters: Array = game.Voters
	var voted := voters.has(game.Players[int(game.Actor)].Name)
	var path := "/rooms/" + room + "/abandon"
	if not voters.is_empty():
		_label(screen, "End without a winner  •  %d/3 votes\n%s" % [voters.size(), ", ".join(voters)], 16, GOLD)
		_label(screen, "The next game action clears these votes.", 15, MINT)
	if voted:
		_button("Withdraw my vote", _post.bind(path, {"Version": version, "Approve": false}))
	else:
		_button("Vote to abandon", _confirm_action.bind("Vote to abandon", "Three votes end this game without a winner.\nThe next game action clears all votes.", path, {"Version": version, "Approve": true}))


func _login() -> void:
	if busy:
		return
	token = credential.text.strip_edges()
	if token.is_empty():
		status.text = "Enter your account token."
		return
	_post("/login", {})


func _enter(join: bool) -> void:
	var code := invite.text.strip_edges()
	if join and (code.length() != 16 or not code.is_valid_hex_number()):
		status.text = "Check your room code."
		return
	_post("/rooms/" + code + "/join" if join else "/rooms", {})


func _command(action: String, observed: int) -> void:
	if authorized:
		_post("/rooms/" + room + "/commands", {"Version": observed, "Command": action})


func _post(path: String, body: Dictionary) -> void:
	if busy:
		return
	if not origin.begins_with("https://"):
		status.text = "An HTTPS connection is required."
		return
	busy = true
	pending_path = path
	status.text = "Contacting server…"
	var headers := ["Content-Type: application/json", "Authorization: Bearer " + token]
	if request.request(origin + "/api" + path, headers, HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		busy = false
		status.text = "Cannot contact server."


func _response(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code == 0:
		status.text = "Connection lost. Check the latest turn."
		return
	var payload = JSON.parse_string(body.get_string_from_utf8())
	if code != 200:
		status.text = str(payload) if payload is String else "Request failed."
		if code == 401:
			_logout()
			status.text = "Invalid or revoked token."
		return
	status.text = ""
	if account_name.is_empty():
		account_name = payload.name
		_lobby()
	elif pending_path == "/games":
		_show_games(payload.Games)
	elif pending_path.ends_with("/leave") or pending_path.ends_with("/cancel"):
		_lobby()
	elif room.is_empty():
		_open_room(payload.room)


func _connect_room() -> void:
	version = -1
	authorized = false
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 1048576
	retry_at = Time.get_ticks_msec() + 2500
	socket.connect_to_url("wss://" + origin.trim_prefix("https://") + "/api/watch")


func _process(_delta: float) -> void:
	if room.is_empty():
		return
	socket.poll()
	if finished:
		return
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN and not authorized:
		socket.send_text(JSON.stringify({"Token": token, "Room": room}))
		authorized = true
	# The server closes the stream immediately after sending the final view.
	while socket.get_available_packet_count() > 0:
		var data = JSON.parse_string(socket.get_packet().get_string_from_utf8())
		if data is Dictionary and data.get("Closed", false):
			_lobby()
			return
		if data is Dictionary and data.has("Error"):
			_lobby()
			status.text = data.Error
			return
		if data is Dictionary:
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
				status.text = "Invalid or revoked token."
			else:
				_lobby()
		elif Time.get_ticks_msec() >= retry_at:
			status.text = "Reconnecting…"
			_connect_room()


func _render(game: Dictionary) -> void:
	var revision := int(game.get("Version", -2 - int(game.get("JoinedPlayers", 0))))
	var details := JSON.stringify([game.get("Names"), game.get("Voters"), game.get("Actor"), game.get("Phase")])
	if revision == version and details == room_details:
		return
	room_details = details
	version = revision
	_clear()
	var code := LineEdit.new()
	code.text = room
	code.editable = false
	code.add_theme_color_override("font_uneditable_color", CREAM)
	code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(code)
	if game.get("Waiting", false):
		_label(screen, "Share the room code with the other players.", 20)
		var names: Array = game.get("Names", [])
		_label(screen, "%d/%d players" % [game.JoinedPlayers, game.RequiredPlayers], 17, MINT)
		for seat in int(game.RequiredPlayers):
			var player_name: String = names[seat] if seat < names.size() else "Waiting for player"
			_label(screen, "Seat %d  •  %s%s" % [seat + 1, player_name, " (you)" if seat == int(game.Actor) else ""], 16)
		_label(screen, "Returning to the lobby keeps your seat.", 16, MINT)
		_button("Return to lobby", _lobby)
		if int(game.Actor) == 0:
			_button("Cancel room", _confirm_action.bind("Cancel room", "Close this waiting room for everyone?", "/rooms/" + room + "/cancel", {}))
		else:
			_button("Leave room", _confirm_action.bind("Leave room", "Release your seat in this room?", "/rooms/" + room + "/leave", {}))
		return
	if game.Phase == "abandoned":
		_label(screen, "Game abandoned", 22, GOLD)
		_label(screen, "Three players voted to end the game without a winner.")
		_label(screen, ", ".join(game.Names), 18, MINT)
		_button("Return to lobby", _lobby)
		return
	var title := "Round %d / %d    •    %s’s turn" % [game.Round, game.Rounds, game.Players[int(game.Active)].Name]
	if int(game.get("GlobalTotal", 0)) > 0:
		title = "Round %d    •    %s’s turn" % [game.Round, game.Players[int(game.Active)].Name]
	if game.Phase == "setup":
		title = "Choose your ability, house and class"
	if game.Phase == "reconcile":
		title = "%s must cover %d reputation by surrendering a location" % [game.Players[int(game.ReconciliationPlayer)].Name, game.ReconciliationDebt]
	if game.Phase == "finished":
		var winners := PackedStringArray()
		for seat in game.Winners:
			winners.append(game.Players[int(seat)].Name)
		title = ("Winner" if winners.size() == 1 else "Winners") + "   •   " + " & ".join(winners)
	_label(screen, title, 21, GOLD)
	if game.Phase == "finished":
		_label(screen, "Final standings  •  Round %d" % int(game.Round), 18, GOLD)
		var standings: Array = range(game.Players.size())
		standings.sort_custom(func(a, b):
			if int(game.TotalReputation[a]) == int(game.TotalReputation[b]):
				return a < b
			return int(game.TotalReputation[a]) > int(game.TotalReputation[b]))
		for seat in standings:
			var player: Dictionary = game.Players[seat]
			_label(screen, "%s  •  %d total\n%d usable  ·  %d claimable  ·  %d non-usable" % [player.Name, game.TotalReputation[seat], player.Reputation, game.ClaimableReputation[seat], player.get("NonUsableReputation", 0)], 18)
		_button("Return to lobby", _lobby)
	if int(game.get("GlobalTotal", 0)) > 0:
		_label(screen, "School calendar  %d / %d" % [game.GlobalProgress, game.GlobalTotal], 17, MINT)
		if game.get("PrivateGlobalResult", "") != "":
			_label(screen, game.PrivateGlobalResult, 15, MINT)
		if game.get("PendingGlobalSingleDie", false):
			_label(screen, "Your next ordinary roll uses one die.", 15, MINT)
		var global_events: Array = game.get("GlobalEvents", [])
		if not global_events.is_empty():
			var latest: Dictionary = global_events[-1]
			if last_global_announcement == 0 and global_events.size() > 1:
				last_global_announcement = int(global_events[-2].Number)
			for global_event in global_events:
				if int(global_event.Number) > last_global_announcement:
					last_global_announcement = int(global_event.Number)
					pending_global_announcements.append(global_event)
			_show_next_global_announcement()
			_label(screen, "GLOBAL %d  •  %s" % [latest.Number, latest.Title], 18, GOLD)
			_label(screen, str(latest.get("Description", "")), 15, MINT)
			for detail in latest.get("Details", []):
				if detail != latest.Title:
					_label(screen, str(detail), 15)
		if int(game.get("NextScheduledOrder", 0)) > 0:
			_label(screen, "Next  •  %s  ·  event %d" % [game.NextScheduledGlobal, game.NextScheduledOrder], 15)
		_button("Hide school calendar" if show_calendar else "Show school calendar", _toggle_calendar.bind(game))
		if show_calendar:
			for milestone in game.get("GlobalSchedule", []):
				_label(screen, "%d  •  %s" % [milestone.Number, milestone.Title], 15, GOLD)
				_label(screen, str(milestone.Description), 14)
		_button("Hide Global history" if show_global_history else "Show Global history", _toggle_global_history.bind(game))
		if show_global_history:
			for event in global_events:
				_label(screen, "%d  •  %s" % [event.Number, event.Title], 15, GOLD)
				if event.get("PrivateDetail", "") != "":
					_label(screen, str(event.PrivateDetail), 14, MINT)
				for detail in event.get("Details", []):
					if detail != event.Title:
						_label(screen, str(detail), 14)
		for effect in game.get("ActiveGlobalEffects", []):
			var effect_label := str(effect.Type).replace("-", " ").capitalize()
			if effect.Type == "visit-payment-multiplier":
				effect_label = "Visit payments ×%d" % int(effect.Amount)
			elif effect.Type == "conquest-discount":
				effect_label = "Conquest discount %d%%" % int(effect.Amount)
			elif effect.Type == "payment-suspension":
				effect_label = "No visit payments at %s" % str(effect.Item).replace("-", " ").capitalize()
			elif effect.Type == "attack-power":
				effect_label = "+%d attacking power" % int(effect.Amount)
			_label(screen, "%s  ·  until event %d" % [effect_label, effect.ExpiresAtGlobal], 15, MINT)
	if game.get("Prompt", "") != "":
		_label(screen, game.Prompt, 19, GOLD)
		if game.get("PromptDescription", "") != "":
			_label(screen, game.PromptDescription, 16, MINT)
	if game.get("InspectedPlayer", "") != "":
		_label(screen, "%s's Action cards" % game.InspectedPlayer, 18, GOLD)
		var inspected: Dictionary = game.get("InspectedCards", {})
		if inspected.is_empty():
			_label(screen, "No usable cards", 16, MINT)
		for card in inspected:
			_label(screen, "%s × %d" % [card, inspected[card]], 16)
	if game.Phase != "finished" and game.Voters:
		_vote_controls(game)
	if game.Actions:
		var ability_descriptions := {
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
		for action in game.Actions:
			var action_id: String = action.ID
			if action_id.begins_with("select:ability:"):
				var ability_id := action_id.trim_prefix("select:ability:")
				if ability_descriptions.has(ability_id):
					_label(screen, ability_descriptions[ability_id], 15, MINT)
			_button(action.Label, _command.bind(action.ID, version))
	elif game.Phase != "finished":
		var actors := PackedStringArray()
		if game.DecisionMakers:
			for seat in game.DecisionMakers:
				actors.append(game.Players[int(seat)].Name)
		_label(screen, "Waiting for " + ", ".join(actors) if not actors.is_empty() else "Waiting for the next decision…")
	var roll: Dictionary = game.get("Roll", {})
	var candidates: Array = roll.get("Candidates", [])
	if candidates.size() == 2:
		_label(screen, "High Roller  •  %s  /  %s" % [str(candidates[0]), str(candidates[1])], 16, MINT)
	var throws = roll.get("Throws")
	if throws:
		var results := PackedStringArray()
		for dice in throws:
			results.append(str(dice[0]) if roll.get("SingleDie", false) else "%d + %d" % [dice[0], dice[1]])
		_label(screen, "Throws  " + "  →  ".join(results), 20, GOLD)
		if game.Phase == "first-throw":
			_label(screen, "First throw awaiting your choice", 16, MINT)
		elif roll.Jailed:
			_label(screen, "Three doubles  •  Movement canceled", 16, MINT)
		else:
			var final_dice: Array = roll.Final
			if roll.get("SingleDie", false):
				_label(screen, "Final die %d  •  %d spaces" % [final_dice[0], roll.Distance], 16, MINT)
			else:
				_label(screen, "Final dice %d + %d  •  %d spaces" % [final_dice[0], final_dice[1], roll.Distance], 16, MINT)
	for i in game.Players.size():
		var p: Dictionary = game.Players[i]
		var who: String = p.Name + (" (you)" if i == game.Actor else "")
		_label(screen, "%s   •   %d total rep   •   %d usable rep   •   %d non-usable rep   •   %d claimable rep   •   Strength: %d   •   Intelligent: %d" % [who, game.TotalReputation[i], p.Reputation, p.get("NonUsableReputation", 0), game.ClaimableReputation[i], p.Strength, p.Intelligent], 16)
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
	_label(screen, "Inventory", 18, GOLD)
	if int(game.get("Actor", -1)) == int(game.get("Active", -2)):
		_label(screen, "Action card used this turn" if game.get("ActionCardUsed", false) else "One Action card available this turn", 15, MINT)
	var inventory: Dictionary = game.get("Inventory", {})
	var items := inventory.keys()
	items.sort()
	if items.is_empty():
		_label(screen, "Empty", 16, MINT)
	for item in items:
		var inventory_names: Dictionary = game.get("InventoryNames", {})
		_label(screen, "%s × %d" % [inventory_names.get(item, item), inventory[item]], 16)
		var inventory_descriptions: Dictionary = game.get("InventoryDescriptions", {})
		if inventory_descriptions.get(item, "") != "":
			_label(screen, inventory_descriptions[item], 15, MINT)
		if item == "date-invitation":
			_label(screen, "Date Invitation: use with an unclaimed Heart 3 heroine at her date location.", 15, MINT)
		elif item == "confession":
			_label(screen, "Confession: use with your Heart 4 partner at her confession location.", 15, MINT)
	var heroines: Array = game.get("Heroines", [])
	if not heroines.is_empty():
		_label(screen, "Heroines", 18, GOLD)
		_label(screen, "Meet cards advance friendship through Heart 3. If you cannot advance, choose a reward. Hearts 1–4 each add 100 points to your final score. Heart 5 adds 600, or 900 for One and Only’s preferred heroine.", 15, MINT)
		for heroine in heroines:
			var config: Dictionary = heroine.Config
			var lines := PackedStringArray([str(config.Name)])
			for i in game.Players.size():
				lines.append("%s: Heart %d" % [game.Players[i].Name, heroine.Hearts[i]])
			var partner := int(heroine.Partner)
			lines.append("Romance: " + (game.Players[partner].Name if partner >= 0 else "unclaimed"))
			lines.append("Heart 2 requires %d Strength" % config.Strength if config.Strength else "Heart 2 requires %d Intelligence" % config.Intelligence)
			lines.append("Heart 4 requires %d × %s" % [config.Heart4ItemCount, str(config.Heart4Item).replace("-", " ").capitalize()])
			lines.append("Heart 5 requires %d Strength" % config.Heart5Strength if config.Heart5Strength else "Heart 5 requires %d Intelligence" % config.Heart5Intelligence)
			for stage in [3, 4, 5]:
				lines.append("Heart %d locations: %s" % [stage, ", ".join(PackedStringArray(config.get("Heart%dLocations" % stage, [])))])
			lines.append("House affinities: " + str(config.get("HouseModifiers", {})))
			lines.append("Class affinities: " + str(config.get("ClassModifiers", {})))
			lines.append("Mini: %s%s" % [config.get("MiniBuff", ""), " (unlocked)" if heroine.MiniActive else ""])
			lines.append("Major: %s%s" % [config.get("MajorBuff", ""), " (unlocked)" if heroine.MajorActive else ""])
			if int(heroine.Hearts[int(game.Actor)]) < 3:
				lines.append("Friendship: " + (heroine.NextReason if heroine.NextReason else "available on the next Meet card"))
			if heroine.DateReason:
				lines.append("Date: " + heroine.DateReason)
			if heroine.ConfessionReason:
				lines.append("Confession: " + heroine.ConfessionReason)
			_label(screen, "\n".join(lines), 15, MINT)
	_board(game)
	_label(screen, "\n".join(game.Log if game.Log else []), 16, MINT)
	if int(game.get("ProjectedPropertyIncome", 0)) > 0:
		_label(screen, "Property Empire  •  Projected income %d" % game.ProjectedPropertyIncome, 16, MINT)
	var fight = game.get("FightPreview")
	if fight != null:
		_label(screen, "Fight: Strength ×%d, Intelligence ×%d • Your power %d • Owner power %d • Win chance %d%% • Win: pay %d and take ownership • Lose: pay %d reputation" % [fight.StrengthMultiplier, fight.IntelligenceMultiplier, fight.AttackerPower, fight.DefenderPower, fight.Chance, fight.WinCost, fight.LossCost], 16)
	if game.Phase != "finished":
		_button("Return to lobby", _lobby)
		if not game.Voters:
			_vote_controls(game)


func _board(game: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	screen.add_child(grid)
	for index in game.Locations.size():
		var location: Dictionary = game.Locations[index]
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(160, 73)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _style(CREAM))
		grid.add_child(tile)
		var lines := PackedStringArray([location.Name, "%s • %d rep" % [location.Kind, location.Price]])
		var owner := int(game.Owners[index])
		if owner >= 0:
			lines.append("Owner: " + game.Players[owner].Name)
		var protected_locations: Array = game.get("ProtectedLocations", [])
		if index < protected_locations.size() and int(protected_locations[index]) >= 0:
			lines.append("Protected")
		for p in game.Players:
			if p.Position == index:
				lines.append("• " + p.Name)
		_label(tile, "\n".join(lines), 15, DARK)
