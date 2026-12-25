extends Control

signal play(item: String, actions: Array)

const INK := Color("#203345")
const PAPER := Color("#fff7e5")
const MINT := Color("#98edc7")
const COLORS := ["#97c8b3", "#a5c0d1", "#52cbb2", "#bdd287", "#efc478", "#eea182"]
const PAGE_SIZE := 6
# Captions describe timing. Only the current server offers enable a card.
const TIMING := {
	"second-chance": "First throw", "kasut-sukan": "After roll", "beg-berat": "After roll",
	"double-ticket": "Cross Gate", "semangat-membara": "After loss", "bendera-putih": "After loss",
	"surat-rayuan": "In debt", "buang-sial": "Card draw", "kunci-pendua": "Roll or end",
	"kawasan-larangan": "Roll or end", "surat-kebenaran": "Visit fee",
	"kabel-kuat": "Conquest", "sijil-penyertaan": "Conquest", "hak-istimewa": "Before fight",
	"energy-drink": "Before fight", "nota-bocor": "Before fight", "senior-backup": "Before fight"
}
const PHASES := ["Before roll", "After roll", "Card draw", "Conquest", "Visit fee", "Before fight", "After loss", "In debt", "Roll or end"]
const SPECIAL := {
	"roll:reroll": "second-chance", "card:reject": "buang-sial", "fight:retry": "semangat-membara",
	"fight:reduce-loss": "bendera-putih", "reconcile:appeal": "surat-rayuan"
}

var items: Array
var game: Dictionary
var art: Dictionary
var offers := {}
var selected := -1
var pinned := false
var start := 0
var spread := 0.0
var motion: Tween
var strip := Panel.new()
var title := Label.new()
var effect := Label.new()
var use := Button.new()
var primary: Button
var dice: Control
var resting_dice: Vector2
var pager: Array[Button] = []


static func available_actions(view: Dictionary) -> Dictionary:
	var result := {}
	for action in view.Actions if view.Actions else []:
		var id: String = action.ID
		var key: String = SPECIAL.get(id, "")
		if id.begins_with("basic:") or id.begins_with("move:"):
			key = id.get_slice(":", 1)
		var item := "action-" + key
		if view.get("InventoryModes", {}).get(item) == "usable":
			if not result.has(item):
				result[item] = []
			result[item].append(action)
	return result


func _init(view: Dictionary, textures: Dictionary, button: Button, plate: Control) -> void:
	game = view
	art = textures
	primary = button
	dice = plate
	if dice:
		resting_dice = dice.position
	items = game.InventoryModes.keys().filter(func(id): return game.InventoryModes[id] == "usable")
	items.sort_custom(func(a, b):
		var left := PHASES.find(group(a))
		var right := PHASES.find(group(b))
		return a < b if left == right else left < right)
	offers = available_actions(game)
	for i in items.size():
		if offers.has(items[i]):
			start = i - i % PAGE_SIZE
			break
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	z_index = 2
	accessibility_name = "Action cards"
	resized.connect(_layout)
	visibility_changed.connect(func():
		if not visible:
			_select(-1))
	add_child(strip)
	strip.hide()
	var paper := _box(Color("#102f32"), 20)
	strip.add_theme_stylebox_override("panel", paper)
	for label in [title, effect]:
		strip.add_child(label)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", MINT if label == title else PAPER)
		label.add_theme_font_size_override("font_size", 26 if label == title else 20)
	strip.add_child(use)
	use.custom_minimum_size = Vector2(146, 72)
	use.add_theme_font_size_override("font_size", 21)
	use.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for state in ["normal", "hover", "pressed", "disabled"]:
		use.add_theme_stylebox_override(state, _box(Color("#305152") if state == "disabled" else (MINT if state == "normal" else PAPER), 13))
		use.add_theme_color_override("font_" + state + "_color", PAPER if state == "disabled" else INK)
	use.add_theme_color_override("font_color", INK)
	use.pressed.connect(func():
		if selected >= 0:
			var item: String = items[selected]
			play.emit(item, offers[item]))
	if items.size() > PAGE_SIZE:
		for direction in [-1, 1]:
			var arrow := Button.new()
			arrow.text = "‹" if direction < 0 else "›"
			arrow.accessibility_name = "Previous cards" if direction < 0 else "Next cards"
			arrow.size = Vector2(64, 68)
			arrow.add_theme_font_size_override("font_size", 38)
			arrow.add_theme_stylebox_override("normal", _box(INK, 22))
			arrow.pressed.connect(func():
				_select(-1)
				start += direction * PAGE_SIZE
				_layout())
			pager.append(arrow)
			add_child(arrow)


func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box


func _rest_y() -> float:
	if size.x >= 1080:
		return size.y - (144 if items.size() == 1 else 122)
	if game.Phase in ["location", "fight-loss"]:
		return size.y / 2 + 115
	return size.y / 2 + minf(50, (size.y - 760) * 0.25)


func _layout() -> void:
	var width := minf(876, size.x - 32)
	title.position = Vector2(18, 10)
	title.size = Vector2(width - 202, 36)
	effect.position = Vector2(18, 49)
	effect.size = Vector2(width - 202, 1)
	var height := maxf(120, 64 + effect.get_minimum_size().y)
	var bottom := size.y - 16 if size.x >= 1080 else minf(size.y - 229, size.y / 2 + 238)
	strip.size = Vector2(width, height)
	strip.position = Vector2((size.x - width) / 2, bottom - height)
	use.size = Vector2(154, 72)
	use.position = Vector2(width - 170, (height - use.size.y) / 2)
	for i in pager.size():
		pager[i].visible = selected < 0 and (start > 0 if i == 0 else start + PAGE_SIZE < items.size())
		var distance := _spacing(false) * _count() / 2 + 35
		pager[i].position = Vector2(size.x / 2 + (-distance if i == 0 else distance) - 32, _rest_y() + 20)
	queue_redraw()


static func timing(item: String) -> String:
	return TIMING.get(item.trim_prefix("action-"), "Before roll")


static func group(item: String) -> String:
	var when := timing(item)
	match when:
		"First throw", "Cross Gate":
			return "After roll"
	return when


static func preview(view: Dictionary, item: String, actions: Array) -> Dictionary:
	var description: String = "Reroll once. Keep the new roll." if item == "action-second-chance" else view.get("InventoryDescriptions", {}).get(item, "")
	var label: String
	if actions.is_empty():
		label = "Not now" if view.get("ActionCardUsed", false) else timing(item)
	elif item == "action-second-chance":
		label = "Reroll"
	elif view.Phase == "location" and view.get("ConquestCosts", {}).has(actions[0].ID):
		label = "Conquer\n%d rep" % view.ConquestCosts[actions[0].ID]
	elif view.Phase in ["location", "fight-loss"]:
		var id: String = actions[0].ID
		if id == "basic:surat-kebenaran":
			label = "Skip pay"
		elif id == "fight:reduce-loss":
			label = "Pay %d rep" % view.ReducedLoss
		else:
			var retry := id == "fight:retry"
			var fight: Dictionary = view.PendingFight.Preview if retry else view.FightOffers[id]
			var owner := int(view.Owners[int(view.Players[int(view.Actor)].Position)])
			var blocked: bool = view.get("ArmedKeys") and owner < view.ArmedKeys.size() and view.ArmedKeys[owner]
			var win := "Blocked" if blocked else "Pay %d rep" % fight.WinCost
			description = "%d vs %d · STR ×%d · INT ×%d\nWin · %s   Lose · Pay %d rep" % [fight.AttackerPower, fight.DefenderPower, fight.StrengthMultiplier, fight.IntelligenceMultiplier, win, fight.LossCost]
			label = "%s · %d%%" % ["Retry" if retry else "Fight", fight.Chance]
	elif view.Phase in ["card-reveal", "reconcile"]:
		label = "Review"
	else:
		label = "Choose" if actions.size() > 1 else "Play"
	return {"label": label, "effect": description}


func _select(index: int) -> void:
	if index < 0:
		pinned = false
	if index == selected:
		return
	var opening := selected < 0
	selected = index
	strip.visible = selected >= 0
	if selected >= 0:
		var item: String = items[selected]
		title.text = game.InventoryNames[item]
		var info := preview(game, item, offers.get(item, []))
		effect.text = info.effect
		accessibility_name = title.text + ". " + effect.text
		use.disabled = not offers.has(item)
		use.text = info.label
	_layout()
	if opening or selected < 0:
		if motion:
			motion.kill()
		motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		motion.tween_method(func(t: float):
			spread = t
			queue_redraw(), spread, 1.0 if selected >= 0 else 0.0, 0.22)
		if is_instance_valid(primary):
			if game.Phase == "end":
				primary.visible = selected < 0
			else:
				primary.z_index = 3 if selected >= 0 or game.Phase == "roll" else 0
		if is_instance_valid(dice):
			dice.z_index = 3 if selected >= 0 else 0
			if game.Phase not in ["movement", "first-throw"]:
				dice.position.y = 110 if selected >= 0 and size.x < 1080 else resting_dice.y
	queue_redraw()


func _count() -> int:
	return mini(PAGE_SIZE, items.size() - start)


func _spacing(expanded: bool) -> float:
	if size.x < 1080:
		if expanded:
			return minf(128, (minf(size.x, 600) - 110) / _count())
		return minf(90, 360.0 / _count())
	return minf(154 if expanded else 117, (size.x - (130 if expanded else (706 if pager else 560))) / _count())


func _preview_height() -> int:
	if items.size() == 1:
		return 178 if size.x >= 1080 else 154
	return 278 if size.x >= 1080 else 198


func _has_point(point: Vector2) -> bool:
	if selected >= 0:
		return not is_instance_valid(primary) or not primary.visible or not primary.get_global_rect().has_point(point + global_position)
	var width := _spacing(false) * _count()
	var height := 122 if size.x >= 1080 else 85
	if items.size() == 1:
		height = 136 if size.x >= 1080 else 96
	var region := Rect2((size.x - width) / 2, _rest_y(), width, height)
	if pager:
		region = region.grow_individual(70, 0, 70, 0)
	return region.has_point(point)


func _unhandled_key_input(event: InputEvent) -> void:
	if selected >= 0 and event.is_action_pressed("ui_cancel"):
		_select(-1)
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var step := -1 if event.is_action_pressed("ui_left") else 1
		var index := start if selected < 0 else posmod(selected + step, items.size())
		start = index - index % PAGE_SIZE
		_select(index)
		accept_event()
		return
	if event.is_action_pressed("ui_cancel"):
		_select(-1)
		accept_event()
		return
	if event.is_action_pressed("ui_accept") and selected >= 0 and not use.disabled:
		use.grab_focus()
		accept_event()
		return
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if not click and (pinned or not event is InputEventMouseMotion or event.device == InputEvent.DEVICE_ID_EMULATION):
		return
	var point: Vector2 = event.position
	if selected >= 0 and point.y >= strip.position.y:
		if click:
			_select(-1)
		return
	if selected >= 0 and point.y < strip.position.y - _preview_height() - 16:
		_select(-1)
		return
	var index := floori((point.x - size.x / 2) / _spacing(selected >= 0) + _count() * 0.5)
	if index >= 0 and index < _count():
		_select(start + index)
		pinned = click
	elif click or point.y < strip.position.y - 85:
		_select(-1)


func _draw() -> void:
	if spread > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.16, 0.18, 0.14 * spread))
	for i in _count():
		if start + i != selected:
			_draw_card(i)
	if selected >= 0:
		_draw_card(selected - start)


func _draw_card(slot: int) -> void:
	var index := start + slot
	var item: String = items[index]
	var active := index == selected
	var ready := offers.has(item)
	var offset := slot - (_count() - 1) * 0.5
	var spacing := lerpf(_spacing(false), _spacing(true), spread)
	var wide := size.x >= 1080
	var raised := strip.position.y - (_preview_height() if active else (224 if wide else 146))
	var origin := Vector2(size.x / 2 + spacing * offset, lerpf(_rest_y(), raised, spread))
	origin.y += offset * offset * lerpf(4 if wide else 1, 7 if wide else 3, spread)
	var zoom := lerpf(1.0, 1.38 if active else 1.18, spread) if wide else lerpf(0.53, 0.96 if active else 0.76, spread)
	if items.size() == 1:
		zoom = lerpf(0.68, 0.88, spread) if wide else lerpf(0.48, 0.75, spread)
	if active:
		origin.x = clampf(origin.x, 76 * zoom, size.x - 76 * zoom)
		if wide and is_instance_valid(primary) and primary.visible and items.size() > 1:
			var button := primary.get_global_rect().grow(10)
			if origin.x + 74 * zoom > button.position.x and origin.x - 74 * zoom < button.end.x:
				if game.Phase == "roll":
					origin.y = minf(origin.y, button.position.y - 194 * zoom)
				else:
					origin.y = maxf(origin.y, button.end.y)
					zoom = minf(zoom, (strip.position.y - origin.y - 8) / 194) if spread > 0.9 else zoom
	draw_set_transform(origin, 0 if active else offset * 0.117, Vector2.ONE * zoom)
	var compact := items.size() > 1 and not wide and spread < 0.1
	var paper := _box(PAPER, 10)
	paper.set_border_width_all(3 if ready else 2)
	paper.border_color = MINT if ready else INK
	paper.shadow_color = Color("#68ffcaaa") if ready else Color("#102f3280")
	paper.shadow_size = 5 if ready else 4
	paper.shadow_offset = Vector2(0, 3)
	draw_style_box(paper, Rect2(-71, 0, 142, 128 if compact else 192))
	var color := Color("#52cbb2") if ready else Color(COLORS[index % COLORS.size()])
	draw_style_box(_box(color, 7), Rect2(-63, 8, 126, 110))
	for i in range(-48, 61, 12):
		draw_line(Vector2(i, 9), Vector2(i, 117), Color("#20334516"))
		draw_line(Vector2(-62, i + 60), Vector2(62, i + 60), Color("#20334516"))
	draw_circle(Vector2(0, 63), 46, Color("#fff7e5b0"))
	draw_texture_rect(art.get(item, preload("res://usable.svg")), Rect2(-72, 29, 144, 62), false)
	var font := ThemeDB.fallback_font
	var name_text: String = game.InventoryNames[item]
	if game.Inventory[item] > 1:
		draw_circle(Vector2(52, 19), 16, INK)
		draw_string(font, Vector2(36, 24), str(int(game.Inventory[item])), HORIZONTAL_ALIGNMENT_CENTER, 32, 15, PAPER)
	if compact:
		draw_set_transform(Vector2.ZERO)
		return
	var font_size := 14 if name_text.length() < 16 else 12
	draw_string(font, Vector2(-65, 140), name_text, HORIZONTAL_ALIGNMENT_CENTER, 130, font_size, INK)
	draw_string(font, Vector2(-62, 172), timing(item), HORIZONTAL_ALIGNMENT_CENTER, 124, 13, Color("#00695f") if ready else INK)
	draw_set_transform(Vector2.ZERO)
