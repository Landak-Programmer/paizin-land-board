extends SceneTree

const Art = preload("res://heroine_art.gd")


func _initialize() -> void:
	# Check every production frame even when the browser fixture skips an outcome.
	var resources := {}
	for id in ["yaz", "alyaa", "roze", "honey"]:
		for pose in ["portrait", "neutral", "settled-smile", "laugh", "wink", "surprise",
				"worry", "affection", "chibi", "meet", "ordinary", "item", "special",
				"friendship", "date", "listening", "received"]:
			var texture := Art.texture(id, pose)
			if texture == null or resources.has(texture.resource_path):
				printerr("Missing or duplicate illustration for %s / %s" % [id, pose])
				quit(1)
				return
			resources[texture.resource_path] = true
	print("Loaded %d distinct heroine textures." % resources.size())
	quit()
