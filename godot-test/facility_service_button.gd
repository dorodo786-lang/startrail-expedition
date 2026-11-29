extends Button
## One illustrated service row; labels and affordability remain live controls.

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const VILLAGE_PANEL := preload("res://assets/hud/village/ribbon-panel.png")
const ICONS := {
	"Bakery": [0, 1, 2], "Tearoom": [0, 4, 3], "Inn": [5, 6, 7],
	"Restaurant": [8, 8, 9], "YakitoriStall": [10, 10, 8],
	"FruitStall": [11, 11, 9], "DrinkStall": [12, 3, 0],
	"SnackStall": [0, 1, 6], "FlowerShop": [13, 13, 14],
	"Garden": [4, 13, 4], "Bathhouse": [15, 4, 15],
}
const INK := Color("#794521")

var title: Label
var price: Label
var _visual: Control
var _emblem: TextureRect
var _price_chip: Panel
var _coin: TextureRect

func _init(facility: String, index: int, service_name: String) -> void:
	name = "Course%d" % index
	# Also supplies a readable name to assistive technologies without painting it twice.
	accessibility_name = service_name
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	theme = Theme.new()
	theme.default_font = Type.BOLD
	_visual = Control.new()
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual)
	_visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	panel.name="ServicePanel"
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_visual.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Art.panel(panel,"button",0)
	var icon: int = ICONS[facility][index]
	_emblem = _texture(_visual, "ActivityEmblem", Art.emblem(icon))
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title = _label(_visual, "ServiceTitle", service_name, INK)
	_price_chip = Panel.new()
	_price_chip.name = "PriceChip"
	_price_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip := StyleBoxFlat.new()
	chip.bg_color = Color("#f0dfc6")
	chip.set_corner_radius_all(28)
	_price_chip.add_theme_stylebox_override("panel", chip)
	_visual.add_child(_price_chip)
	_coin = _texture(_price_chip, "GoldCoin", _atlas(VILLAGE_PANEL, Rect2(1104, 155, 75, 78)))
	_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	price = _label(_price_chip, "ServicePrice", "", Color("#665126"))
	resized.connect(_layout)
	# Font metrics settle after viewport resizes; reapply the compact two-line box.
	title.minimum_size_changed.connect(_layout.call_deferred)
	price.minimum_size_changed.connect(_layout.call_deferred)
	for event in [mouse_entered, mouse_exited, button_down, button_up, focus_entered, focus_exited]:
		event.connect(_update_visual)

func _ready() -> void:
	_layout()

func set_price(cost: int, affordable: bool) -> void:
	disabled = not affordable
	price.text = "%d금화%s" % [cost, " 필요" if disabled else ""]
	accessibility_description = price.text
	_layout()
	_update_visual()

func _layout() -> void:
	if not is_inside_tree() or size.x <= 0:
		return
	var unit := Type.units(self, 1)
	var emblem_side := minf(size.y * 1.12, size.x * .205)
	_emblem.position = Vector2(size.x * .16 - emblem_side * .5, (size.y - emblem_side) * .5)
	_emblem.size = Vector2.ONE * emblem_side
	Type.set_pixels(title, Type.SERVICE_TITLE_PX)
	Type.set_pixels(price, Type.SERVICE_CURRENCY_PX)
	var title_height := title.get_theme_font("font").get_height(title.get_theme_font_size("font_size"))
	var chip_height := 16 * unit
	var top := (size.y - title_height - 3 * unit - chip_height) * .5
	# Keep a shared left edge and equal top/bottom breathing room for the pair.
	title.position = Vector2(size.x * .29, top)
	title.size = Vector2(size.x * .66, title_height)
	var text_width := price.get_theme_font("font").get_string_size(price.text, HORIZONTAL_ALIGNMENT_LEFT, -1, price.get_theme_font_size("font_size")).x
	_price_chip.position = Vector2(title.position.x, top + title_height + 3 * unit)
	_price_chip.size = Vector2(minf(title.size.x, maxf(64 * unit, text_width + 26 * unit)), chip_height)
	_coin.position = Vector2(5, 2) * unit
	_coin.size = Vector2.ONE * 12 * unit
	price.position = Vector2(21, 0) * unit
	price.size = Vector2(_price_chip.size.x - 25 * unit, chip_height)

func _update_visual() -> void:
	if disabled:
		_visual.modulate = Color(.85, .81, .78, 1)
	elif is_pressed():
		_visual.modulate = Color(1,.87,.83)
	elif is_hovered() or has_focus():
		_visual.modulate = Color(1.03,1.01,.99)
	else:
		_visual.modulate = Color.WHITE
	queue_redraw()

func _draw() -> void:
	if has_focus() and not disabled:
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = Color("#b98379")
		focus.set_border_width_all(3)
		focus.set_corner_radius_all(roundi(size.y * .5))
		draw_style_box(focus, Rect2(Vector2(2, 2), size - Vector2(4, 4)))

static func _atlas(source: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = region
	atlas.filter_clip = true
	return atlas

static func _texture(parent: Control, node_name: String, art: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = art
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect

static func _label(parent: Control, node_name: String, value: String, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = value
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	Type.bind(label, Type.SERVICE_TITLE_PX if node_name == "ServiceTitle" else Type.SERVICE_CURRENCY_PX, Type.BOLD if node_name == "ServiceTitle" else Type.BODY)
	parent.add_child(label)
	return label

