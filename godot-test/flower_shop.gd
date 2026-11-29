extends "res://facility_menu.gd"

const Courses := preload("res://flower_shop_courses.gd")


func _init() -> void:
	super("FlowerShop", Courses, "res://assets/flower-shop/entry.webp",
		Vector2(0.5, 0.5), Vector2(0.5, 0.5), "", 23)


func _load_course_thumbnails() -> void:
	for i in _course_buttons.size():
		var path := Courses.event_path(i, 0)
		if not ResourceLoader.exists(path, "Texture2D"):
			continue
		var source := load(path) as Texture2D
		if source == null:
			continue
		var thumbnail: TextureRect = _course_buttons[i].get_node("Thumbnail")
		var art := source.get_image()
		var art_size := Vector2(art.get_size())
		var side := roundi(minf(art_size.x, art_size.y) * 0.43)
		var crop_size := Vector2.ONE * side
		var focus: Vector2 = art_size * Courses.OPTIONS[i].thumbnail_focus
		var origin := (focus - crop_size * 0.5).clamp(Vector2.ZERO, art_size - crop_size)
		var preview := art.get_region(Rect2i(Vector2i(origin), Vector2i(crop_size)))
		preview.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		thumbnail.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		thumbnail.texture = ImageTexture.create_from_image(preview)
