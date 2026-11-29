extends CanvasLayer
## One non-interactive tooltip in viewport pixels, independent of owner scale.

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
var _surface: Control
var _panel: PanelContainer
var _label: Label
var _timer: Timer
var _owner: WeakRef
var _revision := 0

func _ready() -> void:
	layer = 100
	_surface = Control.new()
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_surface)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.panel(_panel,"chip",14)
	_surface.add_child(_panel)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_color_override("font_color", Art.INK)
	Type.bind(_label, Type.SMALL_PX)
	_panel.add_child(_label)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = .45
	_timer.timeout.connect(_show_pending)
	add_child(_timer)
	get_viewport().size_changed.connect(_reset)
	_reset()

func schedule(control: Control) -> void:
	_reset()
	_owner = weakref(control)
	_timer.start()

func dismiss(control: Control) -> void:
	if _owner != null and _owner.get_ref() == control:
		_reset()

func _reset() -> void:
	_revision += 1
	_timer.stop()
	_panel.hide()
	_owner = null
	set_process(false)

func _show_pending() -> void:
	var revision := _revision
	var control = _owner.get_ref() if _owner != null else null
	if not is_instance_valid(control) or not control.is_visible_in_tree():
		_reset()
		return
	_label.text = str(control.get_meta("ui_tooltip_text", ""))
	if _label.text.is_empty():
		_reset()
		return
	var unit := 1.0 / get_viewport().get_screen_transform().get_scale().y
	_surface.scale = Vector2.ONE * unit
	_surface.size = get_viewport().get_visible_rect().size / unit
	Type.refresh(_label)
	var width := 0.0
	for line in _label.text.split("\n"):
		width = maxf(width, _label.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.get_theme_font_size("font_size")).x)
	var padding := _panel.get_theme_stylebox("panel").get_minimum_size().x
	_panel.size = Vector2(clampf(ceilf(width) + padding + 2, 60, minf(280, _surface.size.x - 24)), 0)
	_panel.modulate.a = 0
	_panel.show()
	# Container wrapping and minimum-height updates settle on successive frames.
	await get_tree().process_frame
	if revision != _revision:
		return
	_panel.size.y = 0
	await get_tree().process_frame
	if revision != _revision:
		return
	_place()
	_panel.modulate.a = 1
	set_process(true)

func _place() -> void:
	var control = _owner.get_ref() if _owner != null else null
	if not is_instance_valid(control):
		return
	# The first minimum height was measured before wrapping at the new width.
	_panel.size.y = 0
	var transform: Transform2D = get_viewport().get_screen_transform() * control.get_global_transform_with_canvas()
	var rect: Rect2 = transform * Rect2(Vector2.ZERO, control.size)
	var top := rect.end.y + 8
	if top + _panel.size.y > _surface.size.y - 12:
		top = rect.position.y - _panel.size.y - 8
	_panel.position = Vector2(clampf(rect.position.x, 12, _surface.size.x - _panel.size.x - 12), maxf(12, top)).round()

func _process(_delta: float) -> void:
	var control = _owner.get_ref() if _owner != null else null
	if not is_instance_valid(control) or not control.is_visible_in_tree() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_reset()
	elif _label.text != str(control.get_meta("ui_tooltip_text", "")):
		_show_pending()
