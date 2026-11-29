extends Control
## Reference-inspired illustrated HUD. Measurements are physical display units.

signal margins_changed(top: float, bottom: float)
signal village_requested
signal region_replay_requested

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const Skills := preload("res://skills.gd")
const PORTRAITS := [preload("res://assets/hud/faces/lumea.png"), preload("res://assets/hud/faces/serin.png"), preload("res://assets/hud/faces/ciela.png"), preload("res://assets/hud/faces/rosel.png")]
const CARD_ART := preload("res://assets/hud/reference-cards/party-frames-v2.png")
const PORTRAIT_FLOWER := preload("res://assets/hud/reference-cards/portrait-flower.png")
const EMBLEM_ART := preload("res://assets/hud/reference-cards/character-emblems.png")
const EMBLEM_REGIONS := [Rect2(85,92,486,461),Rect2(741,101,413,465),Rect2(81,692,487,494),Rect2(689,693,489,469)]
const SKILL_ART := [preload("res://assets/hud/reference-cards/lumea-skills.png"), preload("res://assets/hud/reference-cards/serin-skills.png"), preload("res://assets/hud/reference-cards/ciela-skills.png"), preload("res://assets/hud/reference-cards/rosel-skills.png")]
# Visible tile edges measured from the source atlases, excluding uneven cell padding.
# Small transparent gutters preserve the illustrated rim when sampling each tile.
const SKILL_REGIONS := [
	[Rect2(71,79,533,520),Rect2(645,79,531,520),Rect2(71,647,533,528),Rect2(645,647,531,528)],
	[Rect2(66,77,542,531),Rect2(645,77,542,531),Rect2(66,645,542,544),Rect2(645,645,543,544)],
	[Rect2(57,66,549,533),Rect2(645,66,546,533),Rect2(57,645,549,542),Rect2(645,645,546,542)],
	[Rect2(64,66,540,536),Rect2(645,67,539,534),Rect2(63,645,541,545),Rect2(645,645,539,544)],
]
const VILLAGE_ART := preload("res://assets/hud/reference-cards/village-button.png")
const CURRENCY_ART := preload("res://assets/hud/reference-cards/currency.png")
const ROLE_COLORS := [Color("#eaaa58"), Color("#56bba5"), Color("#ac8ce0"), Color("#e58caa")]
const INK := Color("#503d48")
const SKILL_POP_HEIGHT := 7.0

var village_button: Button
var party_cards: Array[PanelContainer] = []
var health_bars: Array[ProgressBar] = []
var name_labels: Array[Label] = []
var character_emblems: Array[TextureRect] = []
var portraits: Array[TextureRect] = []
var portrait_frames: Array[PanelContainer] = []
var portrait_flowers: Array[TextureRect] = []
var skill_icons: Array = []
var skill_status_labels: Array = []
var skill_icon_origins: Array = []
var skill_pop_tweens: Array = []
var card_contents: Array[Control] = []
var ui: Control
var dock: GridContainer
var resource_bar: GridContainer
var resource_rows: Array[Control] = []
var resource_capsules: Array[Panel] = []
var resource_icons: Array[TextureRect] = []
var gold_count_label: Label
var star_count_label: Label
var gold_icon: TextureRect
var top_actions: HBoxContainer
var stage_plate: Panel
var stage_label: Label
var region_panel: Panel
var region_title: Label
var region_replay: Button
var region_return: Button
var craft_hint: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Theme.new()
	theme.default_font = Type.BOLD
	ui = Control.new()
	ui.name = "DisplaySizedUI"
	ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	_build_status()
	_build_region_result()
	_build_cards()
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	visibility_changed.connect(_on_visibility_changed)
	_layout.call_deferred()

func _style(color: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	return box

func _image_style(art: Texture2D) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = art
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		box.set_content_margin(side,0)
	return box

func _label(parent: Node, value: String, font_size: int, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = value
	Type.bind(label, maxf(Type.NUMBER_PX, font_size), Type.BOLD)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func _texture(parent: Node, art: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = art
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func _atlas(art: Texture2D, index: int, columns: int, rows: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = art
	var cell := art.get_size()/Vector2(columns,rows)
	texture.region = Rect2(Vector2(index%columns,index/columns)*cell,cell)
	texture.filter_clip = true
	return texture

func _build_status() -> void:
	resource_bar = GridContainer.new()
	resource_bar.columns = 2
	resource_bar.name = "Resources"
	resource_bar.add_theme_constant_override("h_separation",8)
	resource_bar.add_theme_constant_override("v_separation",4)
	ui.add_child(resource_bar)
	for i in 2:
		var row := Control.new()
		row.custom_minimum_size = Vector2(62,32)
		Type.tooltip(row, "보유 금화" if i==0 else "보유 무지개별빛")
		resource_bar.add_child(row)
		resource_rows.append(row)
		var capsule := Panel.new()
		capsule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		capsule.add_theme_stylebox_override("panel",_style(Color("#245888d9"),Color("#5385a140"),12))
		row.add_child(capsule)
		Art.panel(capsule,"badge",0)
		resource_capsules.append(capsule)
		var amount := _label(row,"0",15,Art.INK)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var icon := _texture(row,_atlas(CURRENCY_ART,i,2,1))
		resource_icons.append(icon)
		if i==0:
			gold_icon = icon
			gold_count_label = amount
		else:
			star_count_label = amount
	top_actions = HBoxContainer.new()
	top_actions.name = "BattleActions"
	ui.add_child(top_actions)
	village_button = Button.new()
	village_button.name = "VillageButton"
	village_button.custom_minimum_size = Vector2(160,44)
	for state in ["normal","hover","pressed","disabled"]:
		var style := _image_style(VILLAGE_ART)
		style.modulate_color = Color("#fff3d5") if state=="hover" else Color("#dfcaae") if state=="pressed" else Color.WHITE
		village_button.add_theme_stylebox_override(state,style)
	var focus := _style(Color.TRANSPARENT,Color("#ffda74"),18)
	focus.set_border_width_all(2)
	village_button.add_theme_stylebox_override("focus",focus)
	village_button.pressed.connect(village_requested.emit)
	top_actions.add_child(village_button)
	var text_plate := Panel.new()
	text_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_plate.add_theme_stylebox_override("panel",_style(Color("#ffedcb"),Color("#ffedcb"),4))
	village_button.add_child(text_plate)
	text_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text_plate.anchor_left = .35
	text_plate.anchor_right = .89
	text_plate.anchor_top = .34
	text_plate.anchor_bottom = .78
	var village_label := _label(text_plate,"마을로 가기",16,Color("#634025"))
	village_label.name = "VillageActionText"
	village_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	village_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_plate = Panel.new()
	stage_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_plate.add_theme_stylebox_override("panel", _style(Color("#fff4e3ed"), Color("#c3ab7d"), 12))
	ui.add_child(stage_plate)
	Art.panel(stage_plate,"badge",0)
	stage_label = _label(stage_plate, "1-1 · 숲 입구", 14)
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	craft_hint = preload("res://rainbow_craft_hint.gd").new()
	ui.add_child(craft_hint)


func update_stage(stage: Dictionary) -> void:
	stage_label.text = "%s · %s%s" % [stage.id, stage.map_name, " · 보스" if stage.boss else ""]
	_layout()


func _result_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	Type.bind(button, 16, Type.BOLD)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK)
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, _style(Color("#fff4df") if state != "pressed" else Color("#e6d5b8"), Color("#bca374"), 16))
	button.pressed.connect(callback)
	region_panel.add_child(button)
	Art.button(button)
	return button


func _build_region_result() -> void:
	region_panel = Panel.new()
	region_panel.name = "RegionClear"
	region_panel.add_theme_stylebox_override("panel", _style(Color("#fff5e8f5"), Color("#bdab79"), 20))
	ui.add_child(region_panel)
	Art.panel(region_panel)
	region_title = _label(region_panel, "1구역 돌파", 22)
	region_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	region_replay = _result_button("숲 다시 탐험", region_replay_requested.emit)
	region_return = _result_button("마을로 돌아가기", village_requested.emit)
	region_panel.hide()


func show_region_clear(stage: Dictionary = {}) -> void:
	region_title.text = "%d구역 돌파" % int(stage.get("region",1))
	if stage.get("story_key","") == "carrot_trade": region_title.text = "별을 되찾았다!"
	region_replay.text = "%s 다시 탐험" % stage.get("region_name","숲")
	region_panel.show()
	_layout()
	region_replay.grab_focus()


func update_resources(gold_text: String, star_text: String, _coin: Texture2D, craftable: int = 0) -> void:
	gold_count_label.text = gold_text
	star_count_label.text = star_text
	var changed_hint: bool = craft_hint.count != craftable
	craft_hint.set_count(craftable)
	if region_panel.visible and ui.size.y < 450: craft_hint.hide()
	if is_instance_valid(dock):
		_layout_resources()
		if changed_hint: _layout()

func status_bottom() -> float:
	return craft_hint.get_rect().end.y if craft_hint.visible else stage_plate.get_rect().end.y

func _layout_resources() -> void:
	var compact := ui.size.x<380
	var labels: Array[Label] = [gold_count_label,star_count_label]
	var font_size := int(Type.CURRENCY_PX)
	var icon_side := 28.0 if compact else 32.0
	for i in 2:
		var label := labels[i]
		Type.set_pixels(label, font_size)
		var text_width := label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		var width := maxf(60.0,icon_side+text_width+8)
		resource_rows[i].custom_minimum_size = Vector2(width,32)
		resource_capsules[i].position = Vector2(12,5)
		resource_capsules[i].size = Vector2(width-12,22)
		resource_icons[i].position = Vector2(0,(32-icon_side)*.5)
		resource_icons[i].size = Vector2.ONE*icon_side
		label.position = Vector2(icon_side-2,5)
		label.size = Vector2(width-icon_side,22)
	resource_bar.reset_size()

func _bar(parent: Node, color: Color, border: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_theme_stylebox_override("background",_style(Color("#fff9f3"),border,8))
	bar.add_theme_stylebox_override("fill",_style(color,border,8))
	parent.add_child(bar)
	return bar

func _caption(parent: Control, value: String, font_size: int = 10) -> Label:
	var label := _label(parent,value,font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label

func _build_cards() -> void:
	dock = GridContainer.new()
	dock.name = "PartyDock"
	ui.add_child(dock)
	var portrait_shader := Shader.new()
	portrait_shader.code = "shader_type canvas_item; void fragment(){vec4 c=texture(TEXTURE,UV);float d=length(UV-vec2(.5));c.a*=1.0-smoothstep(.46,.49,d);COLOR=c;}"
	for i in 4:
		var card := PanelContainer.new()
		card.name = "PartyCard%d" % i
		card.add_theme_stylebox_override("panel",_image_style(_atlas(CARD_ART,i,2,2)))
		dock.add_child(card)
		party_cards.append(card)
		var content := Control.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(content)
		card_contents.append(content)
		var frame := PanelContainer.new()
		var rim := _style(ROLE_COLORS[i],Color("#fff8e4"),40)
		rim.set_border_width_all(2)
		frame.add_theme_stylebox_override("panel",rim)
		content.add_child(frame)
		portrait_frames.append(frame)
		var portrait := _texture(frame,PORTRAITS[i])
		var material := ShaderMaterial.new()
		material.shader = portrait_shader
		portrait.material = material
		portraits.append(portrait)
		var flower := _texture(content,PORTRAIT_FLOWER)
		flower.name = "PortraitFlower"
		portrait_flowers.append(flower)
		var name_label := _label(content, Skills.NAMES[i], 16)
		name_label.name = "CharacterName"
		Type.tooltip(name_label, Skills.NAMES[i])
		name_labels.append(name_label)
		var emblem_art := AtlasTexture.new()
		emblem_art.atlas = EMBLEM_ART
		emblem_art.region = EMBLEM_REGIONS[i]
		emblem_art.filter_clip = true
		var emblem := _texture(content,emblem_art)
		emblem.name = "CharacterEmblem"
		character_emblems.append(emblem)
		var health := _bar(content,Color("#52d72b"),Color("#4c9e35"))
		health_bars.append(health)
		# A narrow highlight keeps the HP fill readable as a glossy capsule.
		var shine := Panel.new()
		shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shine.add_theme_stylebox_override("panel",_style(Color("#ffffff80"),Color.TRANSPARENT,3))
		health.add_child(shine)
		shine.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		shine.offset_left = 3
		shine.offset_right = -3
		shine.offset_top = 2
		shine.offset_bottom = 4
		var icons: Array[TextureRect] = []
		var states: Array[Label] = []
		var origins: Array[Vector2] = []
		var tweens: Array = []
		for skill in 4:
			var art := AtlasTexture.new()
			art.atlas = SKILL_ART[i]
			art.region = SKILL_REGIONS[i][skill].grow(6)
			art.filter_clip = true
			var icon := _texture(content,art)
			icon.stretch_mode = TextureRect.STRETCH_SCALE
			icons.append(icon)
			var remaining := _caption(icon,"")
			remaining.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			remaining.add_theme_color_override("font_color",Color.WHITE)
			remaining.add_theme_color_override("font_outline_color",INK)
			remaining.add_theme_constant_override("outline_size",2)
			states.append(remaining)
			origins.append(Vector2.ZERO)
			tweens.append(null)
		skill_icons.append(icons)
		skill_status_labels.append(states)
		skill_icon_origins.append(origins)
		skill_pop_tweens.append(tweens)

func on_skill_cast(role: int, index: int, _origin: Vector2, _aim: Vector2) -> void:
	# Listen to the release event, so interrupted windups never announce a cast.
	if not is_visible_in_tree() or role<0 or role>=skill_icons.size() or index<0 or index>=4:
		return
	_stop_skill_pop(role,index)
	var icon: TextureRect = skill_icons[role][index]
	var home: Vector2 = skill_icon_origins[role][index]
	var tween := create_tween().set_ignore_time_scale(true)
	skill_pop_tweens[role][index] = tween
	tween.tween_property(icon,"position:y",home.y-SKILL_POP_HEIGHT,.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon,"position:y",home.y,.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _stop_skill_pop(role: int, index: int) -> void:
	var tween = skill_pop_tweens[role][index]
	if tween != null and tween.is_valid():
		tween.kill()
	skill_pop_tweens[role][index] = null
	skill_icons[role][index].position = skill_icon_origins[role][index]

func _reset_skill_pops() -> void:
	for role in skill_icons.size():
		for index in 4:
			_stop_skill_pop(role,index)

func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_reset_skill_pops()

func _layout() -> void:
	if not is_instance_valid(dock) or size.x<=0 or size.y<=0:
		return
	_reset_skill_pops()
	var screen_scale := maxf(.01,get_viewport().get_screen_transform().get_scale().y)
	var physical_size := size*screen_scale
	var display_scale := clampf(minf(physical_size.x/1280.0,physical_size.y/720.0),1.0,1.25)
	var unit := display_scale/screen_scale
	ui.scale = Vector2.ONE*unit
	ui.size = size/unit
	var area := ui.size
	var margin := 10.0 if area.x<600 else 16.0
	var button_width := 160.0
	village_button.custom_minimum_size = Vector2(button_width,44)
	top_actions.position = Vector2(area.x-margin-button_width,margin)
	top_actions.size = Vector2(button_width,44)
	resource_bar.position = Vector2(margin,margin+5)
	_layout_resources()
	var resource_width := resource_rows[0].custom_minimum_size.x + resource_rows[1].custom_minimum_size.x + 8
	resource_bar.columns = 1 if resource_width + button_width + margin * 2 + 8 > area.x else 2
	resource_bar.reset_size()
	stage_plate.size = Vector2(minf(area.x - margin * 2, 274), 30)
	stage_plate.position = Vector2((area.x - stage_plate.size.x) * .5, margin + maxf(44, resource_bar.size.y + 5) + 6)
	var hint_width := minf(area.x - margin * 2,340)
	craft_hint.position = Vector2((area.x-hint_width)*.5, stage_plate.get_rect().end.y + 4)
	craft_hint.size = Vector2(hint_width, 26)
	var short_result := area.y < 450
	craft_hint.visible = craft_hint.count > 0 and not (short_result and region_panel.visible)
	region_panel.size = Vector2(minf(300, area.x - 32), 140 if short_result else 200)
	region_panel.position = Vector2((area.x - region_panel.size.x) * .5, maxf(status_bottom() + 8, area.y * .33 - 70))
	region_title.position = Vector2(12, 6 if short_result else 16)
	region_title.size = Vector2(region_panel.size.x - 24, 28 if short_result else 36)
	region_replay.position = Vector2(20, 38 if short_result else 73)
	region_replay.size = Vector2(region_panel.size.x - 40, 44 if short_result else 46)
	region_return.position = Vector2(20, 88 if short_result else 135)
	region_return.size = Vector2(region_panel.size.x - 40, 44 if short_result else 46)
	var portrait_layout := area.y>area.x
	dock.columns = 2 if portrait_layout else 4
	var gap := 8 if portrait_layout else 12
	dock.add_theme_constant_override("h_separation",gap)
	dock.add_theme_constant_override("v_separation",12)
	var width := floorf((area.x-margin*2-gap*(dock.columns-1))/dock.columns)
	var small := width<180
	var height := 94.0 if small else 112.0
	var face := 40.0 if small else 48.0
	var icon_size := minf(38.0,(width-32)/4)
	var icon_y := 44.0 if small else 50.0
	for i in 4:
		party_cards[i].custom_minimum_size = Vector2(width,height)
		portrait_frames[i].position = Vector2(5,-7)
		portrait_frames[i].size = Vector2.ONE*face
		portrait_flowers[i].size = Vector2(18,24)
		portrait_flowers[i].position = Vector2(5,face-20)
		var name_height := 22.0
		name_labels[i].position = Vector2(face+14,8 if small else 10)
		name_labels[i].size = Vector2(width-face-42,name_height)
		var emblem_size := 20.0 if small else 24.0
		character_emblems[i].position = Vector2(width-12-emblem_size,4)
		character_emblems[i].size = Vector2.ONE*emblem_size
		health_bars[i].position = Vector2(face+14,31 if small else 35)
		health_bars[i].size = Vector2(minf(142,width-face-48),6 if small else 7)
		var slot_width := (width-24)/4
		for j in 4:
			var x := 12+j*slot_width
			skill_icons[i][j].position = Vector2(x+(slot_width-icon_size)*.5,icon_y)
			skill_icons[i][j].size = Vector2.ONE*icon_size
			skill_icon_origins[i][j] = skill_icons[i][j].position
			skill_status_labels[i][j].offset_bottom = -2
			Type.set_pixels(skill_status_labels[i][j], Type.NUMBER_PX)
	dock.size = Vector2.ZERO
	dock.reset_size()
	dock.position = Vector2((area.x-dock.size.x)*.5,area.y-margin-dock.size.y)
	Type.refresh_tree(ui)
	margins_changed.emit(status_bottom()/area.y,(margin+dock.size.y+10)/area.y)

func update_party(allies: Array, count: int) -> void:
	for i in 4:
		var member = allies[i]
		var active: bool = i<count and member.health>0
		party_cards[i].modulate = Color.WHITE if active else Color(1,1,1,.5)
		health_bars[i].value = 100.0*member.health/float(member.max_health) if active else 0
		for skill in 4:
			var remaining: float = member.skills[skill]
			var state: Label = skill_status_labels[i][skill]
			var casting: bool = active and member.casting==skill
			state.text = "%.1f" % remaining if active and remaining>.05 else ""
			skill_icons[i][skill].modulate = Color("#ffe5a7") if casting else Color("#c4bfd2") if remaining>.05 else Color.WHITE
			if not active:
				_stop_skill_pop(i,skill)
		Type.tooltip(party_cards[i], Skills.NAMES[i])
