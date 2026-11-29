extends Control
## Illustrated village dock. Art is decorative; all labels and actions stay live.

signal stats_requested
signal directory_requested

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const Skills := preload("res://skills.gd")
const PartyProgress := preload("res://party_progress.gd")
const PANEL_ART := preload("res://assets/hud/village/ribbon-panel.png")
const PARTY_ART := [preload("res://assets/party/lumea.png"), preload("res://assets/party/serin.png"), preload("res://assets/party/ciela.png"), preload("res://assets/party/rosel.png")]
const DESIGN := Vector2(1080, 460.6875)
const INK := Color("#634634")
const ROLE_INK := [Color("#844935"), Color("#325f57"), Color("#63498a"), Color("#8a4858")]

var ui: Control
var party_button: Button
var compass_button: Button
var gold_label: Label
var candy_label: Label
var cards: Array[Button] = []
var portraits: Array[TextureRect] = []
var names: Array[Label] = []
var controls_tray: PanelContainer
var left_button: Button
var right_button: Button
var up_button: Button
var down_button: Button
var directory_button: Button
var craft_hint: Label

func _ready() -> void:
	name = "VillageRibbonHUD"
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Theme.new()
	theme.default_font = Type.BOLD
	var paper := ColorRect.new()
	paper.color = Color("#f6eddb")
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui = Control.new()
	ui.name = "IllustratedDock"
	ui.size = DESIGN
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(ui)
	var art := TextureRect.new()
	art.name = "RibbonPanelArt"
	art.texture = PANEL_ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.size = DESIGN
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(art)
	_build_header()
	_build_cards()
	_build_controls()
	craft_hint = preload("res://rainbow_craft_hint.gd").new()
	ui.add_child(craft_hint)
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	visibility_changed.connect(close_controls)
	_layout.call_deferred()

func _label(parent: Control, text: String, rect: Rect2, font_size: int, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	Type.bind(label, Type.CURRENCY_PX if font_size in [24, 25] else 15 if font_size == 29 else 14, Type.BOLD)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _style(fill: Color, border: Color, radius: int = 22) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	return style

func _hit_button(parent: Control, title: String, rect: Rect2) -> Button:
	var button := Button.new()
	button.name = title
	button.position = rect.position
	button.size = rect.size
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _style(Color(1,1,1,.17), Color("#e5bc6680")))
	button.add_theme_stylebox_override("pressed", _style(Color("#f5ce8b30"), Color("#c99555")))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, Color("#b6813e")))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	parent.add_child(button)
	return button

func _build_header() -> void:
	compass_button = _hit_button(ui, "MovementMenuButton", Rect2(77, 63, 89, 83))
	Type.tooltip(compass_button, "이동 버튼 · 마을 시설")
	compass_button.toggle_mode = true
	compass_button.toggled.connect(func(open: bool) -> void:
		controls_tray.visible = open
		if is_instance_valid(craft_hint): craft_hint.visible = craft_hint.count > 0 and not open
	)
	party_button = _hit_button(ui, "PartyStatsButton", Rect2(168, 62, 251, 94))
	party_button.clip_text = true
	party_button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	party_button.add_theme_color_override("font_focus_color", INK)
	Type.bind(party_button, 12, Type.BOLD)
	Type.tooltip(party_button, "별길여행단 능력치")
	party_button.pressed.connect(stats_requested.emit)
	gold_label = _label(ui, "금화 0", Rect2(664, 82, 126, 58), 25)
	gold_label.name = "GoldAmount"
	candy_label = _label(ui, "별사탕 0", Rect2(861, 82, 140, 58), 24)
	candy_label.name = "StarCandyAmount"
	update_level(1)

func _build_cards() -> void:
	for i in 4:
		var center := 194.5 + i * 231.5
		var card := _hit_button(ui, "VillagePartyCard%d" % i, Rect2(center - 96, 182, 192, 212))
		Type.tooltip(card, "%s · 여행단 능력치" % Skills.NAMES[i])
		card.pressed.connect(stats_requested.emit)
		cards.append(card)
		var frame := AtlasTexture.new()
		frame.atlas = PARTY_ART[i]
		frame.region = Rect2(0, 16, 320, 268)
		frame.filter_clip = true
		var portrait := TextureRect.new()
		portrait.name = "CharacterSprite"
		portrait.texture = frame
		portrait.position = Vector2(22, 16)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.size = Vector2(148, 132)
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(portrait)
		portraits.append(portrait)
		var label := _label(card, Skills.NAMES[i], Rect2(3, 144, 186, 62), 29, ROLE_INK[i])
		label.name = "CharacterName"
		names.append(label)

func _build_controls() -> void:
	controls_tray = PanelContainer.new()
	controls_tray.name = "VillageTravelControls"
	controls_tray.position = Vector2(35, -112)
	controls_tray.size = Vector2(1010, 104)
	var tray_style := _style(Color("#fff8eb"), Color("#d9bd86"), 25)
	tray_style.set_content_margin_all(12)
	controls_tray.add_theme_stylebox_override("panel", tray_style)
	Art.panel(controls_tray,"panel",6)
	ui.add_child(controls_tray)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	controls_tray.add_child(row)
	for title in ["←", "↑", "마을 시설", "↓", "→"]:
		var button := Button.new()
		button.text = title
		button.custom_minimum_size = Vector2(120, 80)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Type.bind(button, 16 if title == "마을 시설" else 20, Type.BOLD)
		button.add_theme_color_override("font_color", INK)
		button.add_theme_color_override("font_hover_color", INK)
		button.add_theme_color_override("font_pressed_color", INK)
		button.focus_mode = Control.FOCUS_NONE
		row.add_child(button)
		Art.button(button)
		match title:
			"←": left_button = button
			"↑": up_button = button
			"↓": down_button = button
			"→": right_button = button
			_:
				directory_button = button
				button.name = "DirectoryButton"
				button.size_flags_stretch_ratio = 2.5
				button.pressed.connect(func() -> void:
					close_controls()
					directory_requested.emit()
				)
	controls_tray.hide()

func close_controls() -> void:
	if is_instance_valid(controls_tray):
		controls_tray.hide()
		compass_button.set_pressed_no_signal(false)
		if is_instance_valid(craft_hint): craft_hint.visible = craft_hint.count > 0

func update_level(level: int) -> void:
	party_button.text = "%s Lv.%d" % [PartyProgress.PARTY_NAME, level]
	_fit_party_title()

func _fit_party_title() -> void:
	if not is_instance_valid(party_button):
		return
	# Reserve three digits even at Lv.1, so growth never introduces a new line
	# or makes the font jump between levels. Fit the existing illustrated ribbon.
	var reference := "%s Lv.999" % PartyProgress.PARTY_NAME
	var unit_width := Type.BOLD.get_string_size(reference, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
	var factor := Type.screen_scale(party_button)
	var points := maxi(1, floori(minf(12.0 / factor, (party_button.size.x - 10.0) / unit_width)))
	Type.set_pixels(party_button, points * factor - .001)

func update_resources(gold: int, candies: int, craftable: int = 0) -> void:
	gold_label.text = Type.amount(gold)
	candy_label.text = Type.amount(candies)
	Type.tooltip(gold_label, "금화 %d" % gold)
	Type.tooltip(candy_label, "별사탕 %d" % candies)
	Type.refresh(gold_label)
	Type.refresh(candy_label)
	craft_hint.set_count(craftable)
	craft_hint.visible = craftable > 0 and not controls_tray.visible

func update_party(count: int) -> void:
	for i in 4:
		cards[i].disabled = i >= count
		portraits[i].visible = i < count
		names[i].modulate.a = 1.0 if i < count else .35

func _layout() -> void:
	if not is_instance_valid(ui) or size.x <= 0:
		return
	# TextureRect invalidates its texture minimum asynchronously when the atlas is set.
	# Reapply the intended slot after that minimum-size update, not the PNG dimensions.
	for portrait in portraits:
		portrait.set_deferred("size", Vector2(148, 132))
	var screen_scale := maxf(.01, get_viewport().get_screen_transform().get_scale().y)
	var physical_width := size.x * screen_scale
	var physical_art_width := minf(physical_width - 12.0, 500.0)
	var unit := physical_art_width / DESIGN.x / screen_scale
	ui.scale = Vector2.ONE * unit
	# The ribbon overlaps the scene slightly; no extra row is reserved for controls.
	ui.position = Vector2((size.x - DESIGN.x * unit) * .5, -20 * unit)
	var height := (DESIGN.y - 20 + 8) * unit
	if absf(custom_minimum_size.y - height) > .1:
		custom_minimum_size.y = height

	Type.refresh_tree(ui)
	_fit_party_title()
	var pixel := Type.units(ui, 1)
	craft_hint.position = Vector2(0,-30*pixel)
	craft_hint.size = Vector2(DESIGN.x,26*pixel)
	controls_tray.position = Vector2(0, -64 * pixel)
	controls_tray.size = Vector2(DESIGN.x, 56 * pixel)
	var tray := controls_tray.get_theme_stylebox("panel")
	tray.set_content_margin_all(6 * pixel)
	var row := controls_tray.get_child(0) as HBoxContainer
	row.add_theme_constant_override("separation", roundi(4 * pixel))
	for button in [left_button, right_button, up_button, down_button, directory_button]:
		button.custom_minimum_size = Vector2(44 if button != directory_button else 102, 44) * pixel
