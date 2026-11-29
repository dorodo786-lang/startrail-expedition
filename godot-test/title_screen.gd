extends Control
## Lightweight entry scene. The village is loaded only after starting a journey.

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const KEY_ART := preload("res://assets/title/startrail-key-art.png")
const LOGO_ART := preload("res://assets/title/startrail-logo.png")
const ADVENTURE := "res://adventure.tscn"
const INK := Color("#66506d")
const PAPER := Color("#fff8eb")

var ui: Control
var art: TextureRect
var veil: TextureRect
var logo: TextureRect
var start_button: Button
var status_label: Label
var ornaments: TitleOrnaments
var transition: ColorRect
var _loading := false
var _switching := false
var _fade: Tween


func _ready() -> void:
	# Existing battle smoke tests and benchmark entry points still work.
	for argument in OS.get_cmdline_user_args():
		if argument in ["--battle", "--smoke", "--benchmark"]:
			get_tree().change_scene_to_file.call_deferred(ADVENTURE)
			return
	_build()
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()
	start_button.grab_focus()
	ui.modulate.a = 0.0
	create_tween().tween_property(ui, "modulate:a", 1.0, 0.65)


func _build() -> void:
	ui = Control.new()
	ui.name = "TitleCanvas"
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var paper := ColorRect.new()
	paper.color = PAPER
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art = TextureRect.new()
	art.name = "JourneyKeyArt"
	art.texture = KEY_ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(art)
	veil = TextureRect.new()
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color(PAPER, 0.0), Color(PAPER, 0.82), PAPER])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 32
	texture.height = 256
	veil.texture = texture
	ui.add_child(veil)
	logo = TextureRect.new()
	logo.name = "별길여행단"
	logo.texture = LOGO_ART
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(logo)
	start_button = _button(ui, "여행 시작", 20)
	start_button.name = "StartJourney"
	start_button.pressed.connect(_start_journey)
	start_button.minimum_size_changed.connect(_layout,CONNECT_DEFERRED)
	status_label = _label(ui, "", 14)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.hide()
	ornaments = TitleOrnaments.new()
	ornaments.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(ornaments)
	transition = ColorRect.new()
	transition.name = "JourneyTransition"
	transition.color = PAPER
	transition.modulate.a = 0.0
	transition.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(transition)
	transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _label(parent: Node, text: String, pixels: float, font: Font = Type.BODY) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", INK)
	parent.add_child(label)
	Type.bind(label, pixels, font)
	return label


func _style(fill: Color, border: Color, radius: int = 28) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 18
	style.content_margin_right = 18
	return style


func _button(parent: Node, text: String, pixels: float) -> Button:
	var button := Button.new()
	button.text = text
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(button)
	Type.bind(button, pixels, Type.BOLD)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var fill := Color("#fff8eaf5")
		if state == "hover":
			fill = Color("#fffdf7")
		elif state == "pressed":
			fill = Color("#eed9dd")
		var style := _style(fill, Color("#c6a268"))
		if state != "pressed":
			style.shadow_color = Color("#6c514c30")
			style.shadow_size = 8
			style.shadow_offset = Vector2(0, 3)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override("font_" + state + "_color" if state != "normal" else "font_color", INK)
	var focus := _style(Color.TRANSPARENT, Color("#a67b9c"))
	focus.expand_margin_left = 4
	focus.expand_margin_right = 4
	focus.expand_margin_top = 4
	focus.expand_margin_bottom = 4
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_focus_color", INK)
	Art.button(button)
	return button


func _layout() -> void:
	if ui == null:
		return
	var factor := Type.screen_scale(self)
	ui.scale = Vector2.ONE / factor
	ui.size = size * factor
	var w := ui.size.x
	var h := ui.size.y
	var landscape := w > h
	var content_width := w * 0.44 if landscape else w
	var center := content_width * 0.5
	art.position = Vector2(w * 0.40, 0) if landscape else Vector2.ZERO
	art.size = Vector2(w - art.position.x, h)
	var gradient := veil.texture as GradientTexture2D
	if landscape:
		veil.position = Vector2(w * 0.36, 0)
		veil.size = Vector2(w * 0.18, h)
		gradient.fill_from = Vector2(1, 0)
		gradient.fill_to = Vector2(0, 0)
	else:
		veil.position = Vector2(0, h * 0.76)
		veil.size = Vector2(w, h * 0.24)
		gradient.fill_from = Vector2(0, 0)
		gradient.fill_to = Vector2(0, 1)
	var logo_width := minf(content_width * 0.98, h * 0.76) if landscape else minf(w * 0.94, h * 0.46)
	logo.size = Vector2(logo_width, logo_width * LOGO_ART.get_height() / float(LOGO_ART.get_width()))
	logo.position = Vector2(center - logo_width * 0.5, h * (0.065 if landscape else 0.02))
	var button_width := minf(282, content_width - 40)
	var button_height := 52.0 if h < 600 else 58.0
	start_button.position = Vector2(center - button_width * 0.5, h - 123)
	start_button.size = Vector2(button_width, button_height)
	status_label.position = Vector2(center - 120, h - 62)
	status_label.size = Vector2(240, 52)
	ornaments.size = ui.size
	ornaments.button_rect = start_button.get_rect()
	ornaments.sky_width = content_width
	ornaments.queue_redraw()
	Type.refresh_tree(ui)


func _start_journey() -> void:
	if _loading:
		return
	_loading = true
	start_button.disabled = true
	start_button.text = "여행을 준비하는 중"
	status_label.text = "잠시만 기다려 주세요."
	status_label.show()
	var error := ResourceLoader.load_threaded_request(ADVENTURE)
	if error != OK:
		_loading_failed()


func _process(delta: float) -> void:
	if ornaments != null:
		ornaments.elapsed += delta
		ornaments.queue_redraw()
	if not _loading or _switching:
		return
	var status := ResourceLoader.load_threaded_get_status(ADVENTURE)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_switching = true
		_open_adventure.call_deferred()
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_loading_failed()


func _open_adventure() -> void:
	_fade = create_tween()
	_fade.tween_property(transition, "modulate:a", 1.0, 0.35)
	await _fade.finished
	var packed := ResourceLoader.load_threaded_get(ADVENTURE) as PackedScene
	if packed == null:
		_loading_failed()
		return
	get_tree().set_meta("play_prologue", true)
	if get_tree().change_scene_to_packed(packed) != OK:
		get_tree().remove_meta("play_prologue")
		_loading_failed()


func _loading_failed() -> void:
	_loading = false
	_switching = false
	transition.modulate.a = 0.0
	start_button.disabled = false
	start_button.text = "다시 시작"
	status_label.text = "여행을 불러오지 못했어요.\n다시 눌러 주세요."
	start_button.grab_focus()


class TitleOrnaments extends Control:
	var elapsed := 0.0
	var button_rect := Rect2()
	var sky_width := 0.0

	func star(center: Vector2, radius: float, color: Color) -> void:
		var points := PackedVector2Array()
		for i in 8:
			var angle := -PI * 0.5 + i * PI * 0.25
			points.append(center + Vector2(cos(angle), sin(angle)) * (radius if i % 2 == 0 else radius * 0.28))
		draw_colored_polygon(points, color)

	func _draw() -> void:
		var gold := Color("#c5a05b")
		for side in [-1, 1]:
			star(button_rect.get_center() + Vector2(side * (button_rect.size.x * 0.5 - 25), 0), 7, gold)
		for i in 9:
			var x := sky_width * (0.13 + fmod(i * 0.237, 0.74))
			var y := size.y * (0.03 + fmod(i * 0.073, 0.32)) + sin(elapsed * 0.45 + i) * 3
			var opacity := 0.23 + (sin(elapsed * 0.8 + i * 1.7) + 1.0) * 0.23
			star(Vector2(x, y), 2.0 + (i % 3), Color(1.0, 0.98, 0.86, opacity))
