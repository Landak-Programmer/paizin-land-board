extends Control

const NAVY := Color("#203345")
const SEATS := [Color("#57dedc"), Color("#ff8875"), Color("#c598ff"), Color("#ffd245")]
const KIT := preload("res://field-kit.png")
const TILE := Rect2(106, 104, 415, 448)
const GATE := Rect2(625, 126, 600, 384)
const SEAT_MARKS := [preload("res://seat-p1.svg"), preload("res://seat-p2.svg"),
	preload("res://seat-p3.svg"), preload("res://seat-p4.svg")]
const PIECES := [preload("res://piece-p1.svg"), preload("res://piece-p2.svg"),
	preload("res://piece-p3.svg"), preload("res://piece-p4.svg")]
const DICE := Rect2(660, 759, 535, 407)
const CORNERS := [Vector2(70, 439), Vector2(46, 34), Vector2(494, 34), Vector2(494, 463)]
const MARKS := preload("res://marks.png")
const PROPS := preload("res://props.png")
const MINIATURES := {
	"surau-lelaki": preload("res://surau-lelaki.svg"),
	"blok-d": preload("res://blok-d.svg"),
	"ampaian": preload("res://ampaian.svg"),
	"blok-a": preload("res://blok-a.svg"),
	"b-02-03": preload("res://b-02-03.svg"),
	"blok-b": preload("res://blok-b.svg"),
	"dobi": preload("res://dobi.svg"),
	"blok-c": preload("res://blok-c.svg"),
	"koperasi": preload("res://koperasi.svg"),
	"bilik-band": preload("res://bilik-band.svg"),
	"blok-teknikal": preload("res://blok-teknikal.svg"),
	"bilik-gym": preload("res://bilik-gym.svg"),
	"bilik-saka": preload("res://bilik-saka.svg"),
	"rumah-paizin": preload("res://rumah-paizin.svg"),
	"padang-sahara": preload("res://padang-sahara.svg"),
	"padang-oasis": preload("res://padang-oasis.svg"),
	"kolam-kura-kura": preload("res://kolam-kura-kura.svg"),
	"bilik-guru": preload("res://bilik-guru.svg"),
	"bilik-paizin": preload("res://bilik-paizin.svg"),
	"bilik-kaunseling": preload("res://bilik-kaunseling.svg"),
	"blok-usm": preload("res://blok-usm.svg"),
	"galeria-smss": preload("res://galeria-smss.svg"),
	"dataran-perhimpunan": preload("res://dataran-perhimpunan.svg"),
	"dewan": preload("res://dewan.svg"),
}
const OBJECTS := {
	"gazebo": Rect2(165, 50, 360, 355),
	"parking-kereta": Rect2(740, 90, 375, 305),
	"bilik-robotik": Rect2(220, 435, 255, 365),
	"blok-oren": Rect2(745, 460, 365, 335),
	"tangki-air": Rect2(195, 835, 285, 385),
}
const SYMBOLS := {
	"kantin": Rect2(50, 90, 340, 320),
	"grand-stand": Rect2(450, 82, 365, 330),
	"court-basketball": Rect2(922, 65, 250, 350),
	"library": Rect2(55, 495, 330, 305),
	"taman-gallantry": Rect2(460, 490, 330, 310),
	"makmal-sains": Rect2(910, 480, 265, 315),
	"bilik-disiplin": Rect2(80, 890, 275, 310),
	"parking-bas": Rect2(440, 889, 360, 310),
	"bilik-sakit": Rect2(885, 890, 315, 305),
}
var game: Dictionary
var travel_effect := 0
var jumping := false
var step_direction := 1
var step_from := 0
var step_progress := 0.0:
	set(value):
		step_progress = value
		queue_redraw()
var fight_result: Dictionary = {}
var exchange_seats: Array = []
var exchange_from: Array = []
var exchange_progress := 0.0:
	set(value):
		exchange_progress = value
		queue_redraw()
var teleport_seat := -1
var handoff_from := -1
var handoff_to := -1
var property_effect := ""
var effect_position := -1
var effect_seat := -1
var effect_target := -1
var effect_amount := 0
var effect_progress := 0.0:
	set(value):
		effect_progress = value
		queue_redraw()


var previous_status: Dictionary = {}
var status_progress := 1.0:
	set(value):
		status_progress = value
		queue_redraw()


func animate_status(previous: Dictionary) -> void:
	if previous == game.get("PropertyStatus", {}):
		return
	previous_status = previous
	status_progress = 0.0
	create_tween().tween_property(self, "status_progress", 1.0, 1.1)


func _modifiers(index: int, tile: Vector2, occupied: bool) -> void:
	var status: Dictionary = game.get("PropertyStatus", {}).get(str(index), {})
	var before: Dictionary = previous_status.get(str(index), {})
	var pulse := sin(PI * status_progress)
	if status.get("Flooded"):
		var water := tile + Vector2(0, 10)
		var crest := pulse if not before.get("Flooded") else 0.0
		for row in 2:
			var wave := PackedVector2Array()
			for x in range(-16, 17):
				wave.append(water + Vector2(x, row * 6 + 2 * sin(x * 0.42 + crest * PI)))
			draw_polyline(wave, Color("#185775"), 6, true)
			draw_polyline(wave, Color("#93edff"), 3, true)
		if crest > 0:
			draw_arc(water, 13 + status_progress * 20, 0, TAU, 36, Color(0.2, 0.83, 1, crest), 4, true)
	if status.get("CompletedBlock"):
		var link := tile + (Vector2(16, -10) if occupied else Vector2(-8, -11))
		for offset in [0, 10]:
			draw_arc(link + Vector2(offset, 0), 7, 0, TAU, 24, NAVY, 6, true)
			draw_arc(link + Vector2(offset, 0), 7, 0, TAU, 24, Color("#90ffdf"), 3, true)
		if not before.get("CompletedBlock") and pulse > 0:
			draw_arc(link + Vector2(5, 0), 13 + 10 * status_progress, 0, TAU, 28, Color(0, 0.55, 0.43, pulse), 4, true)
	var badge := tile + Vector2(21 if occupied else 14, 9 if status.get("CompletedBlock") else -10)
	if status.get("Protected"):
		var dome := pulse if not before.get("Protected") else 0.0
		draw_arc(tile, 19 + 9 * dome, PI, TAU, 28, Color("#126d6c"), 4, true)
		draw_arc(tile, 18 + 9 * dome, PI, TAU, 28, Color("#a5ffe7"), 2, true)
		var shield := PackedVector2Array()
		for point in [Vector2(-10,-8), Vector2(0,-11), Vector2(10,-8), Vector2(9,4), Vector2(0,12), Vector2(-9,4)]:
			shield.append(badge + point)
		draw_colored_polygon(shield, NAVY)
		draw_line(badge - Vector2(6,0), badge + Vector2(6,0), Color("#a5ffe7"), 4)
	elif before.get("Protected") and status_progress < 1:
		for side in [-1, 1]:
			var shard := badge + Vector2(side * 16 * status_progress, 18 * status_progress * status_progress)
			draw_colored_polygon(PackedVector2Array([shard + Vector2(0,-10), shard + Vector2(10 * side,-6), shard + Vector2(2 * side,10)]), Color(0.03, 0.43, 0.39, 1 - status_progress))


func _init(view: Dictionary) -> void:
	game = view
	custom_minimum_size = Vector2(496, 460)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE


static func location_art(id: String) -> Texture2D:
	if SYMBOLS.has(id):
		return MARKS
	if OBJECTS.has(id):
		return PROPS
	return MINIATURES.get(id)


static func location_region(id: String, texture: Texture2D) -> Rect2:
	return SYMBOLS.get(id, OBJECTS.get(id, Rect2(Vector2.ZERO, texture.get_size())))


func _point(index: int) -> Vector2:
	var side: float = 4.0 * index / game.Locations.size()
	var edge := int(side)
	var t := fmod(side, 1.0)
	if t == 0:
		return CORNERS[edge]
	# Reserve a double footprint for the shared starting space.
	var start: Vector2 = Vector2(46, 390) if edge == 0 else CORNERS[edge]
	var end: Vector2 = Vector2(103, 463) if edge == 3 else CORNERS[(edge + 1) % 4]
	return start.lerp(end, t)


func _inward_mark(index: int, point: Vector2) -> Vector2:
	var inward := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	var edge := floori(4.0 * index / game.Locations.size())
	if (4 * index) % game.Locations.size() == 0:
		return point + (inward[edge] + inward[edge - 1]) * 52
	return point + inward[edge] * 42


func _occupied_mark(index: int, point: Vector2, count: int) -> Vector2:
	var mark := _inward_mark(index, point)
	if count == 2 and mark.y == point.y:
		mark.x += signf(mark.x - point.x) * 17
	return mark


func _caption(center: Vector2, value: String, color: Color, font_size := 14) -> void:
	draw_string(ThemeDB.fallback_font, center + Vector2(-80, font_size * 0.35),
		value, HORIZONTAL_ALIGNMENT_CENTER, 160, font_size, color)


func _piece(center: Vector2, extent: Vector2, seat: int, side := 0) -> void:
	# Shoe contact and shadow are at SVG (30, 91), just above its y=96 bottom.
	var cap := center - Vector2(0, extent.y * 0.6)
	if side:
		cap = center + Vector2(side * 18, -10)
	elif cap.y < 11:
		cap = Vector2(center.x - 14, 11)
	if seat == int(game.Active) and travel_effect:
		var stride := sin(step_progress * PI)
		var lift := stride * (14 if jumping else 4)
		var crouch := sin(PI * step_progress) if travel_effect == 2 else 0.0
		if travel_effect == 2:
			lift = -crouch * 7
			stride = 0
		lift = minf(lift, center.y - extent.y * 0.4)
		var swing := stride * step_direction
		var hip := center + Vector2(0, extent.y * 0.25 - lift)
		_shadow(center + Vector2(0, extent.y * 0.45), extent.x * 0.44)
		for leg in [-1, 1]:
			var shoe := center + Vector2(leg * (4 + absf(swing) * 4 + crouch * 3), extent.y * 0.41)
			shoe.y -= maxf(0, lift) + (5 * stride if jumping else maxf(0, leg * swing) * 5)
			draw_line(hip + Vector2(leg * 2, -2), shoe, NAVY, 4, true)
			draw_circle(shoe, 2.6, NAVY)
		var body := center - Vector2(0, lift)
		draw_texture_rect_region(PIECES[seat], Rect2(body - extent / 2, extent * Vector2(1, 0.79)), Rect2(0, 0, 240, 303))
		cap.y = maxf(11, cap.y - lift)
	else:
		draw_texture_rect(PIECES[seat], Rect2(center - extent / 2, extent), false)
	draw_texture_rect(SEAT_MARKS[seat], Rect2(cap - Vector2(10, 10), Vector2(20, 21)), false)


func _shadow(foot: Vector2, radius: float) -> void:
	draw_line(foot - Vector2(radius, 0), foot + Vector2(radius, 0), Color("#182c264d"), 5, true)


# Enlarge the same SVG pieces in the open field for the brief sparring replay.
# Coordinates use the original 60 × 96 artwork with the shoulders at (30, 52).
func _spar(seat: int, attacker: bool, won: bool) -> void:
	var t := effect_progress
	var guard := smoothstep(0, 0.12, t) - smoothstep(0.35, 0.5, t)
	var thrust := smoothstep(0.13, 0.31, t) - smoothstep(0.36, 0.54, t)
	var recoil := 0.0 if won else smoothstep(0.34, 0.43, t) - smoothstep(0.46, 0.62, t)
	var result := 0.0 if game.has("BlockedFight") else smoothstep(0.5, 0.62, t) - smoothstep(0.88, 1, t)
	var direction := 1 if attacker else -1
	var reach := thrust if attacker else 0.0
	var foot := Vector2(270 - direction * 48, 325)
	var lean := direction * (reach * 35 - recoil * 20)
	var drop := guard * 6 - recoil * 6 + result * (-4 if won else 12)
	var shoulder := foot + Vector2(lean, -39 + drop)
	_shadow(foot, 23)
	for side in [-1, 1]:
		var boot := foot + Vector2(side * (11 + guard * 6), -4)
		var hip := shoulder + Vector2(side * 5, 16)
		var knee := hip.lerp(boot, 0.5) + Vector2(side * (guard + recoil) * 6, -guard * 4)
		draw_polyline([hip, knee, boot], NAVY, 9, true)
		draw_circle(boot, 5, NAVY)
		var joint := shoulder + Vector2(side * 10, 2)
		var hand := joint + Vector2(side * 5, 16)
		hand += Vector2(side * 5, -27) * guard
		if side == direction:
			hand += Vector2(side * 18, 8) * reach
		hand += Vector2(side * 15, -10) * recoil
		if won and side == -direction:
			hand += Vector2(side * 13, -48) * result
		draw_line(joint, hand, NAVY, 11, true)
		draw_line(joint, hand, SEATS[seat], 7, true)
		draw_circle(hand, 6, NAVY, true, -1, true)
		draw_circle(hand, 4, Color("#ffd6a1"), true, -1, true)
	draw_texture_rect_region(PIECES[seat], Rect2(shoulder - Vector2(11, 5), Vector2(22, 29)), Rect2(76, 188, 88, 116))
	var head := shoulder + Vector2(lean * 0.22, -21 + (0 if won else result * 4))
	draw_texture_rect_region(PIECES[seat], Rect2(head - Vector2(30, 36), Vector2(60, 50)), Rect2(0, 0, 240, 200))
	if result > 0.35:
		var bend := 3 if won else -3
		draw_polyline([head + Vector2(-5, 6), head + Vector2(0, 6 + bend), head + Vector2(5, 6)], NAVY, 2, true)
	elif guard > 0.4:
		for side in [-1, 1]:
			draw_line(head + Vector2(side * 2, -2), head + Vector2(side * 8, -5), NAVY, 2, true)
	draw_texture_rect(SEAT_MARKS[seat], Rect2(head - Vector2(14, 50), Vector2(28, 30)), false)


func _fight_effects(won: bool) -> void:
	var t := effect_progress
	var charge := smoothstep(0.08, 0.24, t) - smoothstep(0.29, 0.37, t)
	if charge > 0:
		for i in 3:
			var tip := Vector2(188 + 48 * charge, 256 + i * 18)
			draw_line(tip - Vector2(65 - abs(i - 1) * 20, -6) * charge, tip, Color("#fff7df"), 5, true)
	if fight_result.FirstRoll and t < 0.42:
		var rise := t / 0.42
		for i in 5:
			var base := Vector2(186 + i * 15, 318 - 45 * rise)
			var tip := base + Vector2(-9, -38 - 16 * (i % 2))
			draw_colored_polygon([base - Vector2(13, 0), tip, base + Vector2(13, 0)], Color(0.96, 0.39, 0.18, 1 - rise))
			draw_circle(base, 9, Color(1, 0.92, 0.53, 1 - rise))
		_caption(Vector2(222, 343), "Retry", NAVY, 22)
	if not won:
		var wave := smoothstep(0.3, 0.81, t)
		if wave > 0 and wave < 1:
			for radius in [46, 62]:
				draw_arc(Vector2(320, 275), radius + wave * 42, -2.8, 2.8, 48, Color(0.84, 1, 0.96, sin(PI * wave)), 6, true)
		var fade := smoothstep(0.41, 0.59, t) - smoothstep(0.75, 1, t)
		if fade > 0 and not game.has("BlockedFight"):
			for side in [-1, 1]:
				for i in 3:
					var puff := Vector2(222 + side * (28 + 7 * i), 324 - i * 9 - t * 20)
					draw_circle(puff, (16 - i * 3) * fade, Color(0.92, 0.9, 0.81, fade * 0.85))
				if fight_result.ReducedFrom:
					var stem := Vector2(222 + side * (52 + 8 * sin(t * TAU)), 194 + t * 76)
					var feather := PackedVector2Array()
					for point in [Vector2.ZERO, Vector2(-3, -12), Vector2(1, -24), Vector2(4, -17), Vector2(5, -30), Vector2(24, -43), Vector2(22, -25), Vector2(13, -18), Vector2(20, -20), Vector2(14, -8)]:
						feather.append(stem + Vector2(point.x * side, point.y))
					draw_colored_polygon(feather, Color(1, 0.98, 0.9, fade))
					draw_polyline([stem + Vector2(-side * 4, 9), stem + Vector2(side * 6, -13), stem + Vector2(side * 18, -34)], Color(0.08, 0.4, 0.36, fade), 2, true)
		return
	var fan := smoothstep(0.48, 0.66, t) - smoothstep(0.86, 1, t)
	if fan * 95 >= 1.0:
		var origin := Vector2(222, 275)
		for i in 9:
			var ray := Vector2.UP.rotated((i - 4) * 0.36)
			var length := (95 if i % 2 else 111) * fan
			draw_colored_polygon([origin, origin + ray.rotated(-0.09) * length, origin + ray.rotated(0.09) * length], Color(1, 0.94, 0.65, fan * 0.85))


func _impact() -> void:
	var burst := smoothstep(0.28, 0.34, effect_progress) - smoothstep(0.38, 0.5, effect_progress)
	# Skip subpixel stars whose vertices can collapse during triangulation.
	if burst * 31 >= 1.0:
		var star := PackedVector2Array()
		for i in 16:
			var radius := 31 if i % 2 == 0 else 12
			star.append(Vector2(297, 289) + Vector2.UP.rotated(i * TAU / 16) * radius * burst)
		draw_colored_polygon(star, Color("#ba6049"))
		draw_circle(Vector2(297, 289), 10 * burst, Color("#fff7df"))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, size / Vector2(540, 504))
	var active_seat := int(game.Active)
	var scale_factor := minf(1, 40.0 / game.Locations.size())
	var occupants := {}
	for seat in game.Players.size():
		var position := int(game.Players[seat].Position)
		if not occupants.has(position):
			occupants[position] = []
		occupants[position].append(seat)
	var order := range(game.Locations.size())
	order.sort_custom(func(a, b): return _point(a).y < _point(b).y)
	for i in order:
		var p := _point(i)
		var gate: bool = game.Locations[i].ID == "gate"
		var footprint := Vector2(48, 55) * scale_factor
		if i * 4 > 3 * game.Locations.size():
			footprint.x *= 0.88
		if i > 0 and i * 4 < game.Locations.size():
			footprint.y *= 0.84
		if gate:
			footprint = Vector2(115, 112)
		var special: bool = game.Locations[i].Kind == "special"
		var tile := Rect2(p - footprint * Vector2(0.5, 0.43), footprint)
		draw_texture_rect_region(KIT, tile, TILE)
		if game.Phase == "location" and game.Actions and i == int(game.Players[int(game.Actor)].Position):
			draw_rect(tile.grow(1), Color("#04584d"), false, 6)
			draw_rect(tile.grow(1), Color("#fff195"), false, 3)
		if gate:
			draw_texture_rect_region(KIT, Rect2(p - Vector2(51, 61), Vector2(102, 65)), GATE)
		var id: String = game.Locations[i].ID
		var texture := location_art(id)
		if texture:
			var region := location_region(id, texture)
			var extent := region.size * (minf(footprint.x, footprint.y) / maxf(region.size.x, region.size.y))
			if i < game.Locations.size() / 4.0 or i > game.Locations.size() / 2.0:
				extent *= 0.84
			var mark := p
			if occupants.has(i):
				if occupants[i].size() < 3 or gate:
					mark = _occupied_mark(i, p, occupants[i].size())
					if int(game.Owners[i]) >= 0 and mark.y == p.y:
						extent *= 0.77
						mark.y -= 4
			draw_texture_rect_region(texture, Rect2(mark - extent * Vector2(0.5, 0.67), extent), region)
		elif i == 36:
			draw_polyline([p + Vector2(4, -5), p + Vector2(-3, 0), p + Vector2(4, 5)], NAVY, 3, true)
		elif i == 1:
			draw_polyline([p + Vector2(-5, 3), p + Vector2(0, -3), p + Vector2(5, 3)], NAVY, 3, true)
		elif special and game.Locations[i].Name.length() <= 3:
			var caption_point := p
			if occupants.has(i) and occupants[i].size() < 3 and (4 * i) % game.Locations.size() == 0:
				caption_point = _inward_mark(i, p)
			_caption(caption_point, game.Locations[i].Name, NAVY, 12)
		elif (i % 5 == 0 and not special):
			var step := (_point((i + 1) % game.Locations.size()) - p).normalized()
			var wing := step.orthogonal() * 5
			draw_polyline([p + wing - step * 3, p + step * 4, p - wing - step * 3], NAVY, 3, true)
	for i in occupants:
		var seats: Array = occupants[i]
		var anchor := _point(i)
		var gate: bool = game.Locations[i].ID == "gate"
		var width := 25.0 if gate else minf(23, 42.0 / seats.size())
		var crowded := not gate and seats.size() >= 3
		var inward := Vector2.ZERO
		var expansion := anchor
		if crowded:
			width = 19.0
			var directions := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
			var edge := floori(4.0 * i / game.Locations.size())
			inward = directions[edge]
			if (4 * i) % game.Locations.size() == 0:
				inward += directions[edge - 1]
			expansion = anchor + inward * 70
			# In overview, clear the dice and the alternate upper-right zoom control.
			# The close-up centers the occupied tile, so keep its short link there.
			if scale.x == 1.0 and expansion.y < 216:
				expansion.y = 216
				expansion.x = clampf(expansion.x, 116, 280)
			draw_line(anchor + inward * 18, expansion, Color("#ead6ad"), 12)
			draw_texture_rect_region(KIT, Rect2(expansion - Vector2(43, 43), Vector2(86, 82)), TILE)
		for j in seats.size():
			var p := anchor + Vector2((j - (seats.size() - 1) * 0.5) * width, 14 if gate else -5)
			if crowded:
				# An anchored two-row expansion keeps shared occupants legible.
				p = expansion + Vector2(-12 if j % 2 == 0 else 12, -20 if j < 2 else 12)
			var seat := int(seats[j])
			var pawn_size := Vector2(width, width * 1.55)
			if seat == active_seat:
				pawn_size *= 1.2
				p.y -= 4
				if travel_effect in [1, 3, 4]:
					p += (_point(step_from) - anchor) * (1.0 - step_progress)
				if seat not in exchange_seats:
					draw_arc(p, pawn_size.x * 0.72, 0, TAU, 32, Color("#56cbb7"), 3, true)
			if seat == active_seat and travel_effect in [1, 3]:
				draw_circle(p + Vector2(-14 if travel_effect == 1 else 14, 16), 5, Color("#fff3d5"))
				draw_circle(p + Vector2(-20 if travel_effect == 1 else 20, 18), 3, Color("#d8c49e"))
			if seat == active_seat and travel_effect == 4:
				draw_arc(p + Vector2(0, 4), 24, PI, TAU, 24, Color("#e8c477"), 4, true)
				draw_circle(p + Vector2(-23, 4), 3, Color("#fff3d5"))
				draw_circle(p + Vector2(23, 4), 3, Color("#fff3d5"))
			if seat == active_seat and travel_effect == 2:
				var ring := PackedVector2Array()
				for k in 33:
					var angle := TAU * k / 32.0
					ring.append(p + Vector2(cos(angle) * 17, 16 + sin(angle) * 6))
				draw_polyline(ring, Color("#6c7351"), 5, true)
				draw_polyline(ring, Color("#fff1ca"), 2.5, true)
			if seat not in exchange_seats:
				if seat == teleport_seat:
					draw_rect(Rect2(p + Vector2(-13, -40), Vector2(26, 55)), Color("#fff1ca80"))
					draw_line(p + Vector2(-13, -40), p + Vector2(-13, 15), Color("#e8c477"), 2)
					draw_line(p + Vector2(13, -40), p + Vector2(13, 15), Color("#e8c477"), 2)
				var vertical_edge := not gate and not crowded and anchor.y > CORNERS[1].y and anchor.y < CORNERS[3].y
				var side := 0
				if crowded or (not gate and seats.size() == 2 and anchor.y == CORNERS[1].y):
					side = -1 if j % 2 == 0 else 1
				elif vertical_edge:
					side = -1 if (j == 0 and (seats.size() == 2 or anchor.x < 270)) else 1
				_piece(p, pawn_size, seat, side)

	if exchange_seats.size() == 2:
		for j in 2:
			var start := _point(int(exchange_from[j]))
			var end := _point(int(exchange_from[1 - j]))
			var offset := (end - start).normalized().orthogonal() * 18 * sin(PI * exchange_progress)
			var p := start.lerp(end, exchange_progress) + offset + Vector2(0, -5)
			p.x = clampf(p.x, 18, 522)
			p.y = clampf(p.y, 22, 472)
			if int(exchange_seats[j]) == active_seat:
				draw_arc(p, 15, 0, TAU, 32, Color("#56cbb7"), 3, true)
			draw_arc(p, 15, PI, TAU, 20, Color("#fff1ca"), 2, true)
			_piece(p, Vector2(26, 40), int(exchange_seats[j]))

	for i in game.Locations.size():
		_modifiers(i, _point(i), occupants.has(i))
		var owner := int(game.Owners[i])
		var released: bool = property_effect == "surrender" and i == effect_position
		if released:
			owner = effect_seat
		if owner >= 0:
			var tile := _point(i)
			var center := tile + Vector2(0, 13)
			if occupants.has(i) and occupants[i].size() < 3:
				# On the short side tiles keep the flag clear of the next face.
				var mark := _occupied_mark(i, tile, occupants[i].size())
				center = mark + Vector2(0, 13) if mark.y == tile.y else tile + Vector2(0, 23)
			var ink := NAVY
			var fabric: Color = SEATS[owner]
			if released:
				var lift := smoothstep(0.12, 0.85, effect_progress)
				center += Vector2(0, -31 * lift)
				ink.a = 1.0 - lift
				fabric.a = ink.a
				var pulse := sin(PI * effect_progress)
				draw_arc(tile, 16 + 14 * lift, 0, TAU, 36, Color(0.8, 1.0, 0.9, pulse), 4, true)
			draw_line(center + Vector2(-12, -11), center + Vector2(-12, 9), ink, 2)
			draw_colored_polygon(PackedVector2Array([center + Vector2(-11, -11), center + Vector2(12, -11), center + Vector2(7, -4), center + Vector2(-11, -4)]), fabric)
			draw_rect(Rect2(center + Vector2(-11, -3), Vector2(22, 13)), fabric)
			_caption(center, "P%d" % (owner + 1), ink, 12)

	if effect_position >= 0 and property_effect != "":
		var origin := _point(effect_position)
		var fade := sin(PI * effect_progress)
		if property_effect == "conquer":
			var color: Color = SEATS[effect_seat]
			draw_rect(Rect2(origin + Vector2(-22, -100), Vector2(44, 105)), Color(color.r, color.g, color.b, 0.32 * fade))
			draw_arc(origin, 12 + 36 * effect_progress, 0, TAU, 36, Color(color.r, color.g, color.b, fade), 4, true)
			for n in 7:
				var angle := TAU * n / 7.0
				var dust := origin + Vector2(cos(angle) * (15 + 28 * effect_progress), sin(angle) * (8 + 14 * effect_progress))
				draw_circle(dust, 4 * fade, Color(0.96, 0.87, 0.66, fade))
			var star := origin + Vector2(8, -15)
			draw_line(star + Vector2(-8, 0), star + Vector2(8, 0), Color(1, 1, 0.8, fade), 2)
			draw_line(star + Vector2(0, -8), star + Vector2(0, 8), Color(1, 1, 0.8, fade), 2)

	if not fight_result.is_empty() and effect_progress < 1:
		var won := bool(fight_result.AttackerWon)
		_fight_effects(won)
		_spar(int(fight_result.Attacker), true, won)
		_spar(int(fight_result.Defender), false, not won)
		_impact()
		if effect_progress > 0.5:
			var winner := int(fight_result.Attacker if won else fight_result.Defender)
			draw_rect(Rect2(211, 335, 118, 31), NAVY)
			_caption(Vector2(270, 350), "Blocked" if game.has("BlockedFight") else "P%d wins" % (winner + 1), Color("#fff7e5"), 21)
