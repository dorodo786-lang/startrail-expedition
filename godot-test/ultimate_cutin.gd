extends Control

const Type := preload("res://ui_typography.gd")
const Skills := preload("res://skills.gd")
const Rules := preload("res://skirmish.gd")
const SweepShader := preload("res://ultimate_sweep.gdshader")
# The portrait and sweep arrays match the role order in Skills.
const PORTRAITS := [
	preload("res://assets/cutins/lumea.png"),
	preload("res://assets/cutins/serin.png"),
	preload("res://assets/cutins/ciela.png"),
	preload("res://assets/cutins/rosel.png"),
]
const FLOW_MAPS := [
	preload("res://assets/vfx/flow_gold.png"),
	preload("res://assets/vfx/flow_mint.png"),
	preload("res://assets/vfx/flow_violet.png"),
	preload("res://assets/vfx/flow_rose.png"),
]
const DURATION := 0.58
const MAGE_DURATION := 0.43
const MAGE_BAND_LIFT := 0.12
const MINIMUM_INTERVAL := 8.0

var active_role := -1
var elapsed := 0.0
var portrait: TextureRect
var skill_name: Label

var _character_name: Label
var _interval_left := 0.0
var _sweep: ShaderMaterial
var _art_window: Control


func _ready() -> void:
	_sweep = ShaderMaterial.new()
	_sweep.shader = SweepShader
	var backdrop := ColorRect.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.material = _sweep
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_art_window = Control.new()
	_art_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_window.clip_contents = true
	add_child(_art_window)
	_art_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art_window.anchor_bottom = 0.571
	portrait = TextureRect.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art_window.add_child(portrait)
	_character_name = _make_label()
	skill_name = _make_label()
	resized.connect(_resize_labels)
	_resize_labels()
	hide()


func _make_label() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	Type.bind(label, 18, Type.BOLD)
	label.add_theme_color_override("font_outline_color", Color("#171825"))
	label.add_theme_color_override("font_shadow_color", Color(0.025, 0.025, 0.06, 0.75))
	label.add_theme_constant_override("shadow_offset_y", 3)
	add_child(label)
	return label


func on_skill_cast(role: int, index: int, _origin: Vector2, _aim: Vector2) -> void:
	if index != Skills.ULTIMATE or active_role >= 0 or _interval_left > 0.0:
		return
	_start(role)


func advance(delta: float) -> void:
	_interval_left = maxf(0.0, _interval_left - delta / Engine.time_scale)
	if active_role == -1:
		return
	elapsed += delta
	if elapsed >= _duration():
		clear()
		return
	_layout()


func clear() -> void:
	active_role = -1
	elapsed = 0.0
	hide()


func _start(role: int) -> void:
	active_role = role
	elapsed = 0.0
	_interval_left = MINIMUM_INTERVAL
	portrait.texture = PORTRAITS[role]
	var accent: Color = Skills.COLORS[role]
	# Keep the mage's shorter cut-in above the airborne volley.
	var band_lift := MAGE_BAND_LIFT if role == Rules.Role.MAGE else 0.0
	_art_window.anchor_bottom = 0.571 - band_lift
	_character_name.text = Skills.NAMES[role]
	_character_name.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.55))
	skill_name.text = Skills.SETS[role][Skills.ULTIMATE].name
	_sweep.set_shader_parameter("accent", accent)
	_sweep.set_shader_parameter("flow_map", FLOW_MAPS[role])
	_sweep.set_shader_parameter("band_lift", band_lift)
	_layout()
	show()


func _layout() -> void:
	if active_role < 0:
		return
	var progress := elapsed / _duration()
	var entrance := 1.0 - pow(1.0 - clampf(progress / 0.224, 0.0, 1.0), 3.0)
	var exit := smoothstep(0.707, 1.0, progress)
	var band_lift := MAGE_BAND_LIFT if active_role == Rules.Role.MAGE else 0.0
	var unit := minf(size.x / 1080.0, size.y / 970.0)
	var art_size := minf(size.x * 0.66, size.y * 0.57)
	var portrait_size := art_size * lerpf(0.97, 1.045, progress)
	portrait.size = Vector2.ONE * portrait_size
	portrait.position = Vector2(size.x * (0.22 - (1.0 - entrance) * 0.49 - exit * 0.13) - portrait_size * 0.5,
		size.y * (0.389 - band_lift) - portrait_size * 0.32)
	var text_x := size.x * (0.487 + (1.0 - entrance) * 0.13 + exit * 0.08)
	var text_y := size.y * (0.363 - band_lift)
	_character_name.position = Vector2(text_x, text_y)
	_character_name.size = Vector2(size.x * 0.495, 49.0 * unit)
	skill_name.position = Vector2(text_x, text_y + 49.0 * unit)
	skill_name.size = Vector2(size.x * 0.495, 91.0 * unit)
	modulate.a = entrance * (1.0 - exit)
	_sweep.set_shader_parameter("progress", progress)
	_sweep.set_shader_parameter("reveal", entrance)


func _resize_labels() -> void:
	var unit := minf(size.x / 1080.0, size.y / 970.0)
	Type.set_pixels(_character_name, 18)
	_character_name.add_theme_constant_override("outline_size", maxi(1, roundi(4.0 * unit)))
	Type.set_pixels(skill_name, 24)
	skill_name.add_theme_constant_override("outline_size", maxi(1, roundi(5.0 * unit)))
	_layout()


func _duration() -> float:
	return MAGE_DURATION if active_role == Rules.Role.MAGE else DURATION
