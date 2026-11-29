extends "res://facility_menu.gd"

const Courses := preload("res://tearoom_courses.gd")
const INTERIOR_ART := "res://assets/village/tearoom-interior.png"


func _init() -> void:
	super("Tearoom", Courses, "res://assets/tearoom/host.webp",
		Vector2(0.5, 0.5), Vector2(0.5, 0.5), "", 26)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	super._ready()

func open(gold: int) -> void:
	super.open(gold)
	if _host_source == null:
		_host_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_host_art.texture = load(INTERIOR_ART) as Texture2D
	else:
		_host_art.stretch_mode = TextureRect.STRETCH_SCALE


func _build_result() -> void:
	super._build_result()
	var backdrop := ColorRect.new()
	backdrop.color = Color("#f8f2e9")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result.add_child(backdrop)
	_result.move_child(backdrop, 0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_caption.add_theme_color_override("font_color", Art.INK)
	var back_label: Label = _back_button.get_child(0)
	back_label.anchor_left = 0.04
	back_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


