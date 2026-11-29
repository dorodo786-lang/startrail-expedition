extends Label
## Informational only: collecting a set never interrupts combat or spends stars.
const Type := preload("res://ui_typography.gd")
var count := 0

func _ready() -> void:
	name = "RainbowCraftHint"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Type.bind(self, 14, Type.BOLD)
	add_theme_color_override("font_color", Color("#634025"))
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#fff1c7f2")
	paper.border_color = Color("#cbab67")
	paper.set_border_width_all(1)
	paper.set_corner_radius_all(9)
	add_theme_stylebox_override("normal", paper)
	preload("res://illustrated_ui.gd").panel(self,"badge",0,"normal")
	set_count(count)

func set_count(value: int) -> void:
	count = maxi(0,value)
	text = "무지개별 %s개 제작 가능 · 별빛공작소" % Type.amount(count)
	visible = count > 0
