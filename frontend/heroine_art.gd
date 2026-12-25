extends RefCounted

# UI_MASTERPLAN.md, Heroine artwork by screen. IDs stay independent of tab order.
const CAST := {"yaz": 0, "alyaa": 1, "roze": 2, "honey": 3}
const FRAMES := {"portrait": 3, "chibi": 5, "meet": 6, "item": 7, "friendship": 8, "date": 9}
const EXPRESSIONS := ["laugh", "settled-smile", "wink", "surprise", "worry", "affection"]
const STANDING := ["neutral", "neutral", "neutral", "settled-smile", "wink", "affection"]


static func texture(id: String, pose: String, fallback: Texture2D = null) -> Texture2D:
	if not CAST.has(id):
		return fallback
	var index: int = CAST[id]
	var number := index * 10
	var suffix := ""
	if FRAMES.has(pose):
		number += int(FRAMES[pose])
	elif pose in EXPRESSIONS:
		number += 4
		suffix = "-" + pose
	elif pose in ["listening", "received"]:
		number += 10
		suffix = "-" + pose
	elif pose in ["neutral", "ordinary", "special"]:
		number = 96 + index * 3 + ["neutral", "ordinary", "special"].find(pose)
		if pose == "neutral":
			suffix = "-neutral"
	else:
		return fallback
	var path := "res://heroines/C%03d%s.webp" % [number, suffix]
	return load(path) if ResourceLoader.exists(path) else fallback


static func picture(parent: Control, art: Texture2D, bounds: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture = art
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.custom_minimum_size = bounds
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.visible = art != null
	parent.add_child(image)
	return image


static func illustration(parent: Control, id: String, pose: String, width: float) -> TextureRect:
	var well := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#dceee8")
	paper.set_corner_radius_all(10)
	paper.set_content_margin_all(5)
	well.add_theme_stylebox_override("panel", paper)
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(well)
	return picture(well, texture(id, pose, preload("res://selected.svg")), Vector2(width, width * 1.5))
