extends Control

const NAVY := Color("#203345")
const SEATS := [Color("#57dedc"), Color("#ff8875"), Color("#c598ff"), Color("#ffd245")]
const KIT := preload("res://field-kit.png")
const GATE := Rect2(625, 126, 600, 384)
const SEAT_MARKS := [preload("res://seat-p1.svg"), preload("res://seat-p2.svg"),
	preload("res://seat-p3.svg"), preload("res://seat-p4.svg")]
const PIECES := [preload("res://piece-p1.svg"), preload("res://piece-p2.svg"),
	preload("res://piece-p3.svg"), preload("res://piece-p4.svg")]
const DICE := Rect2(660, 759, 535, 407)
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


# Each corner joins two deep rows. The entire route shares one geometry for
# drawing, camera tracking and movement, regardless of who is on a tile.
func _tile(index: int) -> Rect2:
	var side_length: float = game.Locations.size() / 4.0
	var edge := floori(index / side_length)
	var first := ceili(edge * side_length)
	var spaces := ceili((edge + 1) * side_length) - first - 1
	var corner := Vector2(size.x * 0.14, size.y * 0.14)
	var span := size - 2 * corner
	var cell := corner
	var point := corner / 2
	if edge in [2, 3]:
		point.x = size.x - point.x
	if edge in [0, 3]:
		point.y = size.y - point.y
	if index > first:
		var fraction := (index - first - 0.5) / spaces
		if edge in [0, 2]:
			cell.y = span.y / spaces
			point.y = corner.y + span.y * (fraction if edge == 2 else 1 - fraction)
		else:
			cell.x = span.x / spaces
			point.x = corner.x + span.x * (fraction if edge == 1 else 1 - fraction)
	return Rect2(point - cell / 2, cell).grow(-1.2)


func _point(index: int) -> Vector2:
	return _tile(index).get_center()


func _caption(center: Vector2, value: String, color: Color, font_size := 14) -> void:
	draw_string(ThemeDB.fallback_font, center + Vector2(-80, font_size * 0.35),
		value, HORIZONTAL_ALIGNMENT_CENTER, 160, font_size, color)


# Reserve the same part of each face for the name, even when players land.
func _tile_content(face: Rect2, title: String) -> Rect2:
	var area := face
	var caption := face
	if face.size.y < size.y * 0.09:
		area.size.x = face.size.x * 0.35
		caption.position.x += area.size.x
		caption.size.x -= area.size.x
	else:
		caption.size.y = minf(32, face.size.y * 0.44) if title.contains(" ") else 19.0
		area.size.y -= caption.size.y
		caption.position.y += area.size.y
	var font := ThemeDB.fallback_font
	var width := caption.size.x - 4
	var lines := PackedStringArray([title])
	if font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > width:
		lines = title.split(" ", false, 1)
	var height := minf(15, (caption.size.y - 2) / lines.size())
	for i in lines.size():
		var line := lines[i]
		var measured := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var center := caption.get_center() + Vector2(0, (i - (lines.size() - 1) * 0.5) * height)
		var scale_y := minf(1.0, height / 15.0)
		draw_set_transform(center, 0, Vector2(minf(scale_y, width / maxf(1, measured)), scale_y))
		draw_string(font, Vector2(-measured / 2, 5), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, NAVY)
	draw_set_transform(Vector2.ZERO)
	return area


func _piece(center: Vector2, extent: Vector2, seat: int) -> void:
	var foot := center + Vector2(0, extent.y * 0.4)
	var base := Rect2(foot - extent * Vector2(0.39, 0.09), extent * Vector2(0.78, 0.18))
	var disc := StyleBoxFlat.new()
	disc.set_corner_radius_all(8)
	disc.bg_color = SEATS[seat]
	disc.set_border_width_all(1)
	disc.border_color = NAVY
	draw_style_box(disc, base)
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
	else:
		draw_texture_rect(PIECES[seat], Rect2(center - extent / 2, extent), false)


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
	var active_seat := int(game.Active)
	var face := StyleBoxFlat.new()
	face.set_corner_radius_all(8)
	face.set_border_width_all(1)
	face.border_color = Color("#fff9e9")
	var rim := StyleBoxFlat.new()
	rim.set_corner_radius_all(8)
	rim.shadow_color = Color("#20334540")
	rim.shadow_size = 3
	rim.shadow_offset = Vector2(0, 3)
	var art_areas: Array[Rect2] = []
	var occupants := {}
	for seat in game.Players.size():
		var position := int(game.Players[seat].Position)
		if not occupants.has(position):
			occupants[position] = []
		occupants[position].append(seat)
	for i in game.Locations.size():
		var tile := _tile(i)
		var loc: Dictionary = game.Locations[i]
		var owner := int(game.Owners[i])
		var active: bool = i == int(game.Players[active_seat].Position)
		var depth := minf(7, tile.size.y * 0.13)
		tile.size.y -= depth
		rim.bg_color = SEATS[owner] if owner >= 0 else Color("#c6a679")
		if loc.Kind == "special":
			rim.bg_color = Color("#b37348")
		face.bg_color = Color("#ffdf9e") if loc.Kind == "special" else Color("#fff3d8")
		if active:
			face.bg_color = Color("#c5f5df")
		face.border_color = Color("#00786c") if active else Color("#fffdf4")
		face.set_border_width_all(2 if active else 1)
		draw_style_box(rim, Rect2(tile.position + Vector2(0, depth), tile.size))
		draw_style_box(face, tile)
		var texture := location_art(loc.ID)
		var gate: bool = loc.ID == "gate"
		if not gate and not texture and not occupants.has(i):
			_caption(tile.get_center(), loc.Name, NAVY, 17)
			art_areas.append(tile)
			continue
		var area := _tile_content(tile, loc.Name)
		art_areas.append(area)
		var center := area.get_center()
		if gate or texture:
			var region := GATE if gate else location_region(loc.ID, texture)
			var limit := area.size * Vector2(0.82, 0.82)
			var extent := region.size * minf(limit.x / region.size.x, limit.y / region.size.y)
			var tint := Color(1, 1, 1, 0.32) if occupants.has(i) else Color.WHITE
			if gate and occupants.has(i):
				tint.a = 0.4
			draw_texture_rect_region(KIT if gate else texture, Rect2(center - extent / 2, extent), region, tint)
	for i in occupants:
		var seats: Array = occupants[i]
		var tile := art_areas[i]
		var anchor := tile.get_center()
		var split := seats.size() >= 3 and tile.size.y > tile.size.x * 0.75
		var columns := 2 if split else seats.size()
		var height_limit := 0.30 if split else 0.59
		var width := minf(33, minf(tile.size.y * height_limit, (tile.size.x - 2) / (1.0 + (columns - 1) * 0.73)))
		for j in seats.size():
			var seat := int(seats[j])
			var offset := (j % columns - (columns - 1) * 0.5) * width * 0.73
			var p := anchor + Vector2(offset, 0)
			if split:
				p.y += tile.size.y * (-0.22 if j < 2 else 0.20)
				if j == 2 and seats.size() == 3:
					p.x = anchor.x
			var pawn_size := Vector2(width, width * 1.55)
			if seat == active_seat and travel_effect in [1, 3, 4]:
				p += (_point(step_from) - anchor) * (1.0 - step_progress)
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
				_piece(p, pawn_size, seat)

	if exchange_seats.size() == 2:
		for j in 2:
			var start := _point(int(exchange_from[j]))
			var end := _point(int(exchange_from[1 - j]))
			var offset := (end - start).normalized().orthogonal() * 18 * sin(PI * exchange_progress)
			var p := start.lerp(end, exchange_progress) + offset + Vector2(0, -5)
			p.x = clampf(p.x, 18, size.x - 18)
			p.y = clampf(p.y, 22, size.y - 22)
			if int(exchange_seats[j]) == active_seat:
				draw_arc(p, 15, 0, TAU, 32, Color("#56cbb7"), 3, true)
			draw_arc(p, 15, PI, TAU, 20, Color("#fff1ca"), 2, true)
			_piece(p, Vector2(26, 40), int(exchange_seats[j]))

	for i in game.Locations.size():
		_modifiers(i, art_areas[i].get_center(), occupants.has(i))
		var owner := int(game.Owners[i])
		var released: bool = property_effect == "surrender" and i == effect_position
		if released:
			owner = effect_seat
		if owner >= 0:
			var tile := _point(i)
			var radius := 6 if occupants.has(i) else 8
			var center := _tile(i).position + Vector2.ONE * (radius + 1)
			var ink := NAVY
			var fabric: Color = SEATS[owner]
			if released:
				var lift := smoothstep(0.12, 0.85, effect_progress)
				center += Vector2(0, -31 * lift)
				ink.a = 1.0 - lift
				fabric.a = ink.a
				var pulse := sin(PI * effect_progress)
				draw_arc(tile, 16 + 14 * lift, 0, TAU, 36, Color(0.8, 1.0, 0.9, pulse), 4, true)
			draw_circle(center, radius, fabric, true, -1, true)
			_caption(center, str(owner + 1), ink, radius + 4)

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
		draw_set_transform(size / 2 - Vector2(270, 252))
		var won := bool(fight_result.AttackerWon)
		_fight_effects(won)
		_spar(int(fight_result.Attacker), true, won)
		_spar(int(fight_result.Defender), false, not won)
		_impact()
		if effect_progress > 0.5:
			var winner := int(fight_result.Attacker if won else fight_result.Defender)
			draw_rect(Rect2(211, 335, 118, 31), NAVY)
			_caption(Vector2(270, 350), "Blocked" if game.has("BlockedFight") else "P%d wins" % (winner + 1), Color("#fff7e5"), 21)
