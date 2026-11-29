extends Node3D

const Rules := preload("res://skirmish.gd")
const EffectFraming := preload("res://effect_framing.gd")
const POOL_SIZE := Rules.ENEMY_COUNT
const TEXTURE_SIZE := 96
const DURATION := 0.68
const GOLD := Color("#ffd557")
const CANDY_COLORS := Rules.STAR_CANDY_COLORS
const CANDY_WIDTH := 1.30
# The table is translucent. The triangular faces on each point reflect light at different angles.
const FACET_LIGHT := [
	0.49,
	0.96, 0.27, 0.56,
	0.69, 0.19, 0.73,
	0.49, 0.25, 0.18,
	0.35, 0.74, 0.34,
	0.87, 0.41, 0.94,
]

class Drop:
	var coin: Sprite3D
	var candy: Sprite3D
	var glint: Sprite3D
	var tween: Tween
	var origin: Vector3
	var has_coin: bool
	var candy_index: int


var coin_texture: ImageTexture
var candy_textures: Array[ImageTexture] = []
var glint_texture: ImageTexture
var drops: Array[Drop] = []
var cursor := 0


func _ready() -> void:
	_create_textures()
	for i in POOL_SIZE:
		var drop := Drop.new()
		drop.coin = _sprite(coin_texture, 0.86)
		drop.candy = _sprite(candy_textures[0], CANDY_WIDTH)
		drop.glint = _sprite(glint_texture, 0.70)
		drops.append(drop)


func play(at: Vector3, coins: int, candy: int) -> void:
	if coins <= 0 and (candy < 0 or candy >= candy_textures.size()):
		return
	var drop := drops[cursor]
	cursor = (cursor + 1) % drops.size()
	_reset_drop(drop)
	drop.origin = at
	drop.has_coin = coins > 0
	drop.candy_index = candy if candy >= 0 and candy < candy_textures.size() else -1
	if drop.candy_index >= 0:
		drop.candy.texture = candy_textures[drop.candy_index]
	_animate(0.0, drop)
	drop.tween = create_tween()
	drop.tween.tween_method(_animate.bind(drop), 0.0, 1.0, DURATION)
	drop.tween.tween_callback(_hide_drop.bind(drop))


func clear() -> void:
	for drop in drops:
		_reset_drop(drop)
	cursor = 0


func _reset_drop(drop: Drop) -> void:
	if drop.tween != null:
		drop.tween.kill()
		drop.tween = null
	_hide_drop(drop)


func _hide_drop(drop: Drop) -> void:
	drop.coin.hide()
	drop.candy.hide()
	drop.glint.hide()


func _sprite(texture: Texture2D, width: float) -> Sprite3D:
	var item := Sprite3D.new()
	item.texture = texture
	item.pixel_size = width / TEXTURE_SIZE
	item.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.render_priority = 3
	item.hide()
	add_child(item)
	return item


func _animate(progress: float, drop: Drop) -> void:
	var camera := get_viewport().get_camera_3d()
	var view := camera.get_camera_transform().basis if camera != null else Basis.IDENTITY
	var origin := drop.origin + view.z * 0.83
	var linger := smoothstep(0.67, 1.0, progress)
	var separation := smoothstep(0.0, 0.52, progress)
	var glint_at := origin + view.x * 0.19 + Vector3.UP * 1.51
	if drop.has_coin:
		var x := -0.54 * separation + linger * 0.14
		var at := origin + view.x * x + Vector3.UP * _coin_height(progress)
		at = EffectFraming.fit_billboard(camera, at, 0.86)
		var turn := 0.42 + absf(cos(progress * TAU * 1.06)) * 0.58
		var size := lerpf(0.66, 1.08, smoothstep(0.0, 0.15, progress)) * (1.0 - linger * 0.30)
		_place(drop.coin, at, view, (progress - 0.4) * 0.43,
			Vector2(turn * size, size), Color(Color.WHITE, (1.0 - linger) * smoothstep(0.0, 0.10, progress)))
		glint_at = at + view.x * 0.29 + view.y * 0.24
	var glint_tint := GOLD.lightened(0.40)
	if drop.candy_index >= 0:
		var x := 0.88 * separation - linger * 0.29
		var height := 0.72 + sin(progress * PI) * 1.35 + linger * 0.48
		var at := origin + view.x * x + Vector3.UP * height + view.z * 0.22
		at = EffectFraming.fit_billboard(camera, at, CANDY_WIDTH)
		var size := lerpf(0.50, 1.10, smoothstep(0.0, 0.24, progress)) * (1.0 - linger * 0.32)
		var turn := 0.93 + cos(progress * TAU) * 0.07
		_place(drop.candy, at, view, sin(progress * 7.7) * 0.24,
			Vector2(turn, 1.0) * size, Color(Color.WHITE, (1.0 - linger) * smoothstep(0.0, 0.11, progress)))
		var reflection := lerpf(-0.29, 0.31, smoothstep(0.19, 0.62, progress))
		glint_at = at + view.x * reflection + view.y * 0.36
		glint_tint = CANDY_COLORS[drop.candy_index].lightened(0.86)
	var shine := smoothstep(0.20, 0.35, progress) * (1.0 - smoothstep(0.38, 0.63, progress))
	glint_at = EffectFraming.fit_billboard(camera, glint_at, 0.50)
	_place(drop.glint, glint_at + view.z * 0.14, view, progress * 1.1,
		Vector2.ONE * (0.35 + shine * 0.65), Color(glint_tint, shine))


func _coin_height(time: float) -> float:
	if time < 0.52:
		var fall := time / 0.52
		return lerpf(0.63, 0.32, fall) + sin(fall * PI) * 1.05
	if time < 0.76:
		return 0.32 + sin((time - 0.52) / 0.24 * PI) * 0.28
	return 0.32 + smoothstep(0.76, 1.0, time) * 0.76


func _place(item: Sprite3D, at: Vector3, view: Basis, roll: float, size: Vector2, color: Color) -> void:
	item.visible = color.a > 0.005
	if not item.visible:
		return
	item.position = at
	item.basis = view.rotated(view.z, roll).scaled_local(Vector3(size.x, size.y, 1.0))
	item.modulate = color


func _create_textures() -> void:
	var coin := Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var glint := Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var candy: Array[Image] = []
	for color in CANDY_COLORS:
		candy.append(Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8))
	var star := PackedVector2Array()
	for i in 10:
		var radius := 0.86 if i % 2 == 0 else 0.43
		star.append(Vector2.from_angle(-PI * 0.5 + i * PI * 0.20) * radius)
	var facets := _star_facets(star)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var point := (Vector2(x, y) + Vector2.ONE * 0.5) * (2.0 / TEXTURE_SIZE) - Vector2.ONE
			coin.set_pixel(x, y, _coin_color(point))
			var glint_distance := pow(absf(point.x), 0.59) + pow(absf(point.y), 0.59)
			glint.set_pixel(x, y, Color(Color.WHITE, 1.0 - smoothstep(0.27, 1.0, glint_distance)))
			var edge := _star_distance(point, star)
			if edge > -0.025:
				var facet := _facet_at(point, facets)
				for i in candy.size():
					candy[i].set_pixel(x, y, _candy_color(point, edge, facet, CANDY_COLORS[i]))
	coin_texture = ImageTexture.create_from_image(coin)
	glint_texture = ImageTexture.create_from_image(glint)
	for image in candy:
		candy_textures.append(ImageTexture.create_from_image(image))


func _coin_color(point: Vector2) -> Color:
	var radius := point.length()
	var alpha := 1.0 - smoothstep(0.84, 0.885, radius)
	var light := clampf(0.65 - point.y * 0.46 - point.x * 0.20, 0.0, 1.0)
	var metal := Color("#d58b2b").lerp(Color("#fff088"), light)
	var outer_rim := Color("#a24f1a").lerp(Color("#fff7a9"), light)
	metal = metal.lerp(outer_rim, smoothstep(0.66, 0.69, radius))
	metal = metal.lerp(Color("#94531e"), smoothstep(0.79, 0.86, radius))
	metal = metal.lerp(Color("#a86922"), (1.0 - smoothstep(0.022, 0.044, absf(radius - 0.62))) * 0.76)
	var centered := point + Vector2(0.04, 0.01)
	var engraving := pow(absf(centered.x), 0.69) + pow(absf(centered.y), 0.69)
	metal = metal.lerp(Color("#b67024"), (1.0 - smoothstep(0.35, 0.45, engraving)) * 0.74)
	var raised := pow(absf(centered.x + 0.018), 0.69) + pow(absf(centered.y + 0.024), 0.69)
	metal = metal.lerp(Color("#fff6a0"), (1.0 - smoothstep(0.26, 0.39, raised)) * 0.89)
	return Color(metal, alpha)


func _star_distance(point: Vector2, polygon: PackedVector2Array) -> float:
	var nearest := INF
	for i in polygon.size():
		var edge := Geometry2D.get_closest_point_to_segment(point, polygon[i], polygon[(i + 1) % polygon.size()])
		nearest = minf(nearest, point.distance_squared_to(edge))
	return sqrt(nearest) * (1.0 if Geometry2D.is_point_in_polygon(point, polygon) else -1.0)


func _star_facets(star: PackedVector2Array) -> Array[PackedVector2Array]:
	var facets: Array[PackedVector2Array] = []
	var table := PackedVector2Array()
	for i in 5:
		table.append(star[i * 2] * 0.42)
	for i in 5:
		var tip := star[i * 2]
		var before := star[posmod(i * 2 - 1, 10)]
		var after := star[i * 2 + 1]
		var corner := table[i]
		facets.append(PackedVector2Array([before, tip, corner]))
		facets.append(PackedVector2Array([tip, after, corner]))
		facets.append(PackedVector2Array([corner, after, table[(i + 1) % 5]]))
	return facets


func _facet_at(point: Vector2, facets: Array[PackedVector2Array]) -> int:
	for i in facets.size():
		var triangle := facets[i]
		if Geometry2D.point_is_inside_triangle(point, triangle[0], triangle[1], triangle[2]):
			return i + 1
	return 0


func _candy_color(point: Vector2, edge: float, facet: int, tint: Color) -> Color:
	var light: float = FACET_LIGHT[facet]
	var color := tint.darkened(0.39).lerp(tint.lightened(0.46), light)
	var alpha := lerpf(0.57, 0.73, absf(light - 0.5) * 2.0)
	if facet == 0:
		var through := clampf(0.53 - point.y * 0.44 + point.x * 0.51, 0.0, 1.0)
		color = tint.darkened(0.20).lerp(tint.lightened(0.62), through)
		alpha = 0.30 + through * 0.11
	var diagonal := point.y - point.x * 0.69 + 0.21
	var reflection := 1.0 - smoothstep(0.035, 0.11, absf(diagonal))
	reflection *= smoothstep(-0.58, -0.35, point.x) * (1.0 - smoothstep(0.07, 0.34, point.x))
	var rim := (1.0 - smoothstep(0.009, 0.066, edge)) * smoothstep(-0.023, 0.016, edge)
	var rim_light := clampf(0.60 - point.x * 0.52 - point.y * 0.43, 0.0, 1.0)
	var edge_color := tint.darkened(0.46).lerp(Color("#fffdf3"), rim_light)
	color = color.lerp(edge_color, rim * 0.89)
	color = color.lerp(Color("#f8ffff"), reflection * 0.83)
	alpha = maxf(alpha, maxf(rim * 0.85, reflection * 0.88))
	return Color(color, alpha * smoothstep(-0.024, 0.023, edge))
