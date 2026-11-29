extends Control
## Uses the same painted coin and cream/gold capsule as the village ribbon HUD.

const Type := preload("res://ui_typography.gd")
const VILLAGE_PANEL := preload("res://assets/hud/village/ribbon-panel.png")
const MASK := preload("res://facility_gold_badge.gdshader")
var amount: Label
var _gold := 0

func _init() -> void:
	name = "VillageGoldBadge"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var art := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = VILLAGE_PANEL
	atlas.region = Rect2(1074, 143, 330, 104)
	atlas.filter_clip = true
	art.texture = atlas
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mask := ShaderMaterial.new()
	mask.shader = MASK
	art.material = mask
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	amount = Label.new()
	amount.name = "GoldBalance"
	amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	amount.clip_text = true
	amount.add_theme_color_override("font_color", Color("#634634"))
	Type.bind(amount, Type.SERVICE_CURRENCY_PX, Type.BODY)
	add_child(amount)
	amount.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	amount.anchor_left = .30
	amount.anchor_right = .94
	resized.connect(_fit)

func update_gold(gold: int) -> void:
	_gold = gold
	amount.text = "금화 %d" % gold
	Type.tooltip(self, amount.text)
	_fit()

func _fit() -> void:
	if size.x <= 0 or not is_inside_tree():
		return
	Type.refresh(amount)
	var font := amount.get_theme_font("font")
	if font.get_string_size(amount.text, HORIZONTAL_ALIGNMENT_LEFT, -1, amount.get_theme_font_size("font_size")).x > size.x * .62:
		amount.text = Type.amount(_gold)
