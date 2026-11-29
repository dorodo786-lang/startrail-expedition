extends Control

signal departure_requested
signal craft_requested
signal workshop_requested

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const Skills := preload("res://skills.gd")
const Loot := preload("res://skirmish.gd")
const VillageLayout := preload("res://village_layout.gd")
const VillageWorld := preload("res://village_world.gd")
const VillageHUD := preload("res://village_hud.gd")
const VillageNavigation := preload("res://village_navigation.gd")
const PartyProgress := preload("res://party_progress.gd")
const Bathhouse := preload("res://bathhouse.gd")
const FlowerShop := preload("res://flower_shop.gd")
const Bakery := preload("res://bakery.gd")
const Tearoom := preload("res://tearoom.gd")
const Inn := preload("res://inn.gd")
const Restaurant := preload("res://restaurant.gd")
const Garden := preload("res://garden.gd")
const FruitStall := preload("res://fruit_stall.gd")
const DrinkStall := preload("res://drink_stall.gd")
const YakitoriStall := preload("res://yakitori_stall.gd")
const SnackStall := preload("res://snack_stall.gd")
const IDLE_ART: Array[Texture2D] = [
	preload("res://assets/party/lumea.png"), preload("res://assets/party/serin.png"),
	preload("res://assets/party/ciela.png"), preload("res://assets/party/rosel.png"),
]
const STOPS := VillageLayout.STOPS
const SPAWN := Vector2(0.0, 4.2)
const FORMATION := [Vector2.ZERO, Vector2(-1.6, 1.25), Vector2(1.6, 1.25), Vector2(-0.15, 2.75)]
const AWAKENED_FORMATION := [Vector2.ZERO, Vector2(-3.1,1.25), Vector2(3.1,1.25), Vector2(6.2,2.5)]
const SPEED := 4.4
const GUIDED_SPEED := 6.2
const NO_VISIT := -1
const DRAG_DEAD_ZONE := 22.0
const DRAG_FULL_SPEED := 108.0
const INK := Color("#62483d")
const MUTED := Color("#806c62")
const PAPER := Color("#f5f7ef")
const ACCENT := Color("#9b6c58")
const CRAFT := Color("#574478")

var _map_slot: Control
var _map: Control
var _world: VillageWorld
var _world_viewport: SubViewport
var _navigation := VillageNavigation.new()
var _route := PackedVector2Array()
var _follower_routes: Array[PackedVector2Array] = []
var _repath_time := 0.0
var _dialog_panels: Array[PanelContainer] = []
var _subtitle: Label
var _district_label: Label
var _markers: Array[Button] = []
var _hud: VillageHUD
var _left_button: Button
var _right_button: Button
var _up_button: Button
var _down_button: Button
var _directory_overlay: Control
var _stats_overlay: Control
var _party_level_label: Label
var _experience_bar: ProgressBar
var _stat_values: Array[Label] = []
var workshop: Control
var journey_menu: Control
var _party_progress := PartyProgress.new()
var bathhouse: Bathhouse
var flower_shop: FlowerShop
var bakery: Bakery
var tearoom: Tearoom
var inn: Inn
var restaurant: Restaurant
var garden: Garden
var fruit_stall: FruitStall
var drink_stall: DrinkStall
var yakitori_stall: YakitoriStall
var snack_stall: SnackStall
var _gold := 0
var _facility_overlay: Control
var _facility_title: Label
var _facility_detail: Label
var _craft_panel: VBoxContainer
var _craft_counts: Array[Label] = []
var _craft_stock: Label
var _craft_button: Button
var _actors: Array[Node3D] = []
var _feet := PackedVector2Array()
var _animation := PackedFloat32Array()
var _destination := SPAWN
var _pending_visit := NO_VISIT
var _district := VillageLayout.District.PLAZA
var _party_size := 4
var _touch_index := -1
var _touch_origin := Vector2.ZERO
var _touch_direction := Vector2.ZERO
var _touch_dragged := false
var _map_mouse_emulation := false
var story_controlled := false


func set_story_controlled(active: bool) -> void:
	story_controlled = active
	_clear_touch()
	_pending_visit = NO_VISIT
	_route.clear()
	_hud.close_controls()
	_hud.visible = not active
	_district_label.visible = not active
	_subtitle.visible = not active
	set_process_input(not active)
	set_process_unhandled_input(not active)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE if active else Control.MOUSE_FILTER_STOP
	_refresh_markers()


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#233e42")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_map(layout)
	_build_panel(layout)
	_build_facility_overlay()
	_build_directory()
	_build_stats_overlay()
	bathhouse = Bathhouse.new()
	add_child(bathhouse)
	flower_shop = FlowerShop.new()
	add_child(flower_shop)
	bakery = Bakery.new()
	add_child(bakery)
	tearoom = Tearoom.new()
	add_child(tearoom)
	inn = Inn.new()
	add_child(inn)
	restaurant = Restaurant.new()
	add_child(restaurant)
	garden = Garden.new()
	add_child(garden)
	fruit_stall = FruitStall.new()
	add_child(fruit_stall)
	drink_stall = DrinkStall.new()
	add_child(drink_stall)
	yakitori_stall = YakitoriStall.new()
	add_child(yakitori_stall)
	snack_stall = SnackStall.new()
	add_child(snack_stall)
	_party_progress.changed.connect(_refresh_party_stats)
	_refresh_party_stats()
	update_party(1 if "--party-one" in OS.get_cmdline_user_args() else 4)
	var empty_candies := PackedInt32Array()
	empty_candies.resize(Loot.STAR_CANDY_COLORS.size())
	update_loot(0, empty_candies, 0)
	_reset_position(SPAWN)
	get_viewport().size_changed.connect(_layout_readable_ui)
	_layout_readable_ui.call_deferred()
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_clear_touch()
	)


func _build_map(parent: VBoxContainer) -> void:
	_map_slot = Control.new()
	_map_slot.name = "VillageView"
	_map_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_slot.clip_contents = true
	parent.add_child(_map_slot)
	var container := SubViewportContainer.new()
	container.name = "WorldContainer"
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_slot.add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_viewport = SubViewport.new()
	_world_viewport.name = "WorldViewport"
	_world_viewport.size = Vector2i(1080, 1400)
	_world_viewport.own_world_3d = true
	_world_viewport.gui_disable_input = true
	_world_viewport.msaa_3d = Viewport.MSAA_2X
	container.add_child(_world_viewport)
	_world = VillageWorld.new()
	_world_viewport.add_child(_world)
	_actors = _world.actors
	_map = Control.new()
	_map.name = "VillageMap"
	_map_slot.add_child(_map)
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.gui_input.connect(_on_map_input)
	_map_slot.resized.connect(_layout_map)
	for i in IDLE_ART.size():
		_feet.append(SPAWN + FORMATION[i])
		_animation.append(float(i))
		_follower_routes.append(PackedVector2Array())
	for i in STOPS.size():
		var marker := _button(STOPS[i].name, Color("#f0e6cd"), Color("#344b42"), 25)
		marker.name = "MapMarker%d" % i
		marker.custom_minimum_size.y = 54
		marker.focus_mode = Control.FOCUS_NONE
		marker.pressed.connect(_visit.bind(i))
		_map.add_child(marker)
		_markers.append(marker)
	_district_label = _label("중앙 광장", 42, Color("#fff4d9"))
	_district_label.position = Vector2(40, 35)
	_district_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_district_label.add_theme_color_override("font_outline_color", Color("#344a43"))
	_district_label.add_theme_constant_override("outline_size", 8)
	_map_slot.add_child(_district_label)
	_subtitle = _label("숲길 마을 · 햇살이 머무는 길", 23, Color("#fff0d1"))
	_subtitle.position = Vector2(42, 91)
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.add_theme_color_override("font_outline_color", Color("#344a43"))
	_subtitle.add_theme_constant_override("outline_size", 5)
	_map_slot.add_child(_subtitle)

func _build_panel(parent: VBoxContainer) -> void:
	_hud = VillageHUD.new()
	parent.add_child(_hud)
	_left_button = _hud.left_button
	_right_button = _hud.right_button
	_up_button = _hud.up_button
	_down_button = _hud.down_button
	_hud.stats_requested.connect(_open_party_stats)
	_hud.directory_requested.connect(func() -> void:
		_pending_visit = NO_VISIT
		_destination = _feet[0]
		_route.clear()
		_show_dialog(_directory_overlay)
	)


func _build_dialog(name_value: String) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.name = name_value
	overlay.color = Color(0.08, 0.14, 0.18, 0.72)
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.hide()
	return overlay


func _show_dialog(overlay: Control) -> void:
	_clear_touch()
	_hud.close_controls()
	overlay.show()
	_layout_readable_ui()
	(overlay.find_child("Close", true, false) as Button).grab_focus()


func _dialog_content(overlay: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = "ReadableDialog"
	var panel_style := _style(PAPER, 18)
	panel_style.set_content_margin_all(0)
	panel.add_theme_stylebox_override("panel", panel_style)
	Art.panel(panel,"panel",10)
	overlay.add_child(panel)
	_dialog_panels.append(panel)
	var inset := MarginContainer.new()
	_set_margins(inset, 16, 16, 16)
	panel.add_child(inset)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	inset.add_child(stack)
	var header := VBoxContainer.new()
	header.name = "FixedHeading"
	stack.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.name = "DialogScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var content := VBoxContainer.new()
	content.name = "DialogBody"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	content.set_meta("dialog_header", header)
	scroll.add_child(content)
	return content

func _layout_readable_ui() -> void:
	if not is_instance_valid(_hud):
		return
	var unit := Type.units(self, 1)
	var physical := size / unit
	for panel in _dialog_panels:
		panel.scale = Vector2.ONE * unit
		panel.size = Vector2(minf(physical.x - 24, 410), maxf(160, minf(physical.y - 32, 580)))
		panel.position = ((size - panel.size * unit) * .5).round()
	Type.refresh_tree(self)
	_district_label.position = Vector2(14, 12) * unit
	_subtitle.position = Vector2(14, 39) * unit
	_district_label.add_theme_constant_override("outline_size", ceili(1.5 * unit))
	_subtitle.add_theme_constant_override("outline_size", ceili(unit))
	for marker in _markers:
		marker.custom_minimum_size.y = 36 * unit
	_refresh_markers()

func _dialog_heading(content: VBoxContainer, title: String, overlay: Control) -> Label:
	var heading := HBoxContainer.new()
	(content.get_meta("dialog_header") as Control).add_child(heading)
	var title_label := _label(title, 45, INK)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title_label)
	var close := _button("닫기", Color("#e7eee4"), INK, 29)
	close.name = "Close"
	close.custom_minimum_size = Vector2(64, 44)
	close.pressed.connect(overlay.hide)
	heading.add_child(close)
	return title_label


func use_party_progress(progress: PartyProgress) -> void:
	if _party_progress == progress:
		return
	_party_progress.changed.disconnect(_refresh_party_stats)
	_party_progress = progress
	_party_progress.changed.connect(_refresh_party_stats)
	_refresh_party_stats()


func _open_party_stats() -> void:
	_pending_visit = NO_VISIT
	_destination = _feet[0]
	_route.clear()
	_show_dialog(_stats_overlay)


func _build_stats_overlay() -> void:
	_stats_overlay = _build_dialog("PartyStats")
	var content := _dialog_content(_stats_overlay)
	_dialog_heading(content, PartyProgress.PARTY_NAME, _stats_overlay)
	_party_level_label = _label("", 32, ACCENT)
	content.add_child(_party_level_label)
	_experience_bar = ProgressBar.new()
	_experience_bar.custom_minimum_size.y = 8
	_experience_bar.show_percentage = false
	var track := _style(Color("#eee2d8"), 8)
	var fill := _style(Color("#c68b79"), 8)
	for box in [track, fill]:
		box.content_margin_top = 0.0
		box.content_margin_bottom = 0.0
	_experience_bar.add_theme_stylebox_override("background", track)
	_experience_bar.add_theme_stylebox_override("fill", fill)
	content.add_child(_experience_bar)
	var columns := GridContainer.new()
	columns.name = "PartyStatCards"
	columns.columns = 2
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("h_separation", 10)
	columns.add_theme_constant_override("v_separation", 10)
	content.add_child(columns)
	for i in Skills.NAMES.size():
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := _style(Color("#e7eee2"), 12)
		style.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", style)
		Art.panel(card,"card%d" % i,14)
		columns.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 7)
		card.add_child(body)
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation",6)
		body.add_child(header)
		Art.icon(header,preload("res://battle_hud.gd").PORTRAITS[i],Vector2(34,34))
		var identity := VBoxContainer.new()
		header.add_child(identity)
		identity.add_child(_label(Skills.NAMES[i], 36, INK))
		identity.add_child(_label(PartyProgress.ROLE_NAMES[i], 25, MUTED))
		for stat in 4:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			body.add_child(row)
			var caption := _label(["최대 HP", "공격력", "방어력", "회복력"][stat], 25, MUTED)
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(caption)
			var value := _label("", 32, INK)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(value)
			_stat_values.append(value)


func _refresh_party_stats() -> void:
	_world.equipped_outfit = _party_progress.visual_outfit()
	for role in _hud.portraits.size():
		var portrait: TextureRect = _hud.portraits[role]
		if not portrait.has_meta("base_portrait"): portrait.set_meta("base_portrait",portrait.texture)
		portrait.texture = preload("res://outfit_art.gd").portrait(role,_party_progress.visual_outfit()) if _party_progress.equipped != "base" else portrait.get_meta("base_portrait")
		portrait.material = preload("res://outfit_art.gd").portrait_material() if _party_progress.equipped != "base" else null
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_hud.update_level(_party_progress.level)
	var needed := _party_progress.experience_needed()
	_party_level_label.text = "Lv.%d   ·   경험치 %d / %d" % [_party_progress.level, _party_progress.experience, needed]
	_experience_bar.max_value = needed
	_experience_bar.value = _party_progress.experience
	var fields := ["max_health", "attack", "defense", "healing_power"]
	for role in Skills.NAMES.size():
		var stats := _party_progress.stats_for(role)
		for i in fields.size():
			_stat_values[role * fields.size() + i].text = str(stats[fields[i]])


func _build_directory() -> void:
	_directory_overlay = _build_dialog("VillageDirectory")
	var content := _dialog_content(_directory_overlay)
	_dialog_heading(content, "마을 시설", _directory_overlay)
	for district in [VillageLayout.District.NORTH, VillageLayout.District.PLAZA, VillageLayout.District.WEST, VillageLayout.District.EAST]:
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 9)
		content.add_child(section)
		section.add_child(_label(VillageLayout.NAMES[district], 28, MUTED))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 9)
		section.add_child(grid)
		for i in STOPS.size():
			if STOPS[i].district != district:
				continue
			var button := _button(STOPS[i].name, Color("#e6eee7"), INK, 30)
			button.name = "DirectoryStop%d" % i
			button.custom_minimum_size.y = 44
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.icon = Art.emblem([2,0,7,8,10,11,12,1,3,13,4,15,4][i])
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width",22)
			button.pressed.connect(_visit.bind(i))
			grid.add_child(button)


func _build_facility_overlay() -> void:
	_facility_overlay = _build_dialog("Facility")
	var content := _dialog_content(_facility_overlay)
	_facility_title = _dialog_heading(content, "", _facility_overlay)
	_facility_detail = _label("", 29, MUTED)
	_facility_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_facility_detail)

	_craft_panel = VBoxContainer.new()
	_craft_panel.add_theme_constant_override("separation", 16)
	content.add_child(_craft_panel)
	var ingredients := GridContainer.new()
	ingredients.columns = 4
	ingredients.add_theme_constant_override("h_separation", 8)
	ingredients.add_theme_constant_override("v_separation", 8)
	_craft_panel.add_child(ingredients)
	for color in Loot.STAR_CANDY_COLORS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var chip_style := _style(color.lerp(PAPER, 0.82), 14)
		chip_style.set_content_margin_all(6)
		card.add_theme_stylebox_override("panel", chip_style)
		ingredients.add_child(card)
		var column := VBoxContainer.new()
		card.add_child(column)
		var star := _label("★", 34, color.darkened(0.16))
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(star)
		var count := _label("", 25, INK)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(count)
		_craft_counts.append(count)
	_craft_stock = _label("", 31, CRAFT)
	_craft_panel.add_child(_craft_stock)
	_craft_button = _button("무지개별 모두 만들기", CRAFT, Color.WHITE, 34)
	_craft_button.name = "Craft"
	_craft_button.custom_minimum_size.y = 48
	_craft_button.pressed.connect(craft_requested.emit)
	_craft_panel.add_child(_craft_button)
	_facility_overlay.hide()


func _open_facility(place: Dictionary) -> void:
	if place.get("craft", false):
		_clear_touch()
		workshop_requested.emit()
		return
	if place.get("inn", false):
		_clear_touch()
		inn.open(_gold)
		return
	if place.get("restaurant", false):
		_clear_touch()
		restaurant.open(_gold)
		return
	if place.get("flower_shop", false):
		_clear_touch()
		flower_shop.open(_gold)
		return
	if place.get("bakery", false):
		_clear_touch()
		bakery.open(_gold)
		return
	if place.get("tearoom", false):
		_clear_touch()
		tearoom.open(_gold)
		return
	if place.get("bathhouse", false):
		_clear_touch()
		bathhouse.open(_gold)
		return
	if place.get("garden", false):
		_clear_touch()
		garden.open(_gold)
		return
	if place.get("fruit_stall", false):
		_clear_touch()
		fruit_stall.open(_gold)
		return
	if place.get("drink_stall", false):
		_clear_touch()
		drink_stall.open(_gold)
		return
	if place.get("yakitori_stall", false):
		_clear_touch()
		yakitori_stall.open(_gold)
		return
	if place.get("snack_stall", false):
		_clear_touch()
		snack_stall.open(_gold)
		return
	_facility_title.text = place.name
	_craft_panel.visible = place.get("craft", false)
	_facility_detail.text = place.detail
	_show_dialog(_facility_overlay)


func update_party(count: int) -> void:
	_party_size = count
	for i in _actors.size():
		_actors[i].visible = i < count
	_hud.update_party(count)


func update_loot(gold: int, candies: PackedInt32Array, rainbow: int) -> void:
	_gold = gold
	bathhouse.update_gold(gold)
	flower_shop.update_gold(gold)
	bakery.update_gold(gold)
	tearoom.update_gold(gold)
	inn.update_gold(gold)
	restaurant.update_gold(gold)
	garden.update_gold(gold)
	fruit_stall.update_gold(gold)
	drink_stall.update_gold(gold)
	yakitori_stall.update_gold(gold)
	snack_stall.update_gold(gold)
	var total := 0
	for i in _craft_counts.size():
		var count := candies[i]
		total += count
		_craft_counts[i].text = "%s\n%d개" % [Loot.STAR_CANDY_NAMES[i], count]
	var craftable := candies[0]
	for count in candies: craftable = mini(craftable,count)
	_hud.update_resources(gold, total, craftable)
	_craft_stock.text = "보유한 무지개별빛  %d개" % rainbow
	_craft_button.disabled = craftable <= 0
	_craft_button.text = "무지개별 %d개 모두 만들기" % craftable if craftable > 0 else "일곱 색 별사탕이 필요해요"


func _reset_position(point: Vector2) -> void:
	_destination = _navigation.closest(point)
	_route.clear()
	for i in _feet.size():
		_feet[i] = _navigation.closest(_destination + _formation_offset(i))
		_follower_routes[i].clear()
		_world.update_actor(i, _feet[i], false, 0, 0)
	_world.follow(_feet[0], 0, true)
	_refresh_markers()

func _formation_offset(index: int) -> Vector2:
	return AWAKENED_FORMATION[index] if _party_progress.is_awakened() and not story_controlled else FORMATION[index]

func _layout_map() -> void:
	if _world == null or _map_slot.size.y <= 0:
		return
	_world.configure_camera(_map_slot.size)
	_refresh_markers()

func _refresh_markers() -> void:
	if story_controlled:
		for marker in _markers:
			marker.hide()
		return
	if _world.camera == null:
		return
	for i in _markers.size():
		var marker := _markers[i]
		marker.size = marker.get_combined_minimum_size()
		var screen := _world.marker_position(i)
		marker.position = screen - marker.size * 0.5
		marker.visible = screen.x > -marker.size.x and screen.x < _map.size.x + marker.size.x and screen.y > 130 and screen.y < _map.size.y - 40
		var label_distance := 20.0 if i == 2 else 18.0 # The inn anchors the north frontage.
		marker.visible = marker.visible and _feet[0].distance_to(VillageLayout.WORLD_STOPS[i]) < label_distance and _world.facade_opacities[i] > 0.45
		marker.visible = marker.visible and not _world.marker_obscured(i)
	# Low-angle roofs converge on screen. Keep the closest name when labels overlap.
	var candidates: Array[int] = []
	for i in _markers.size():
		if _markers[i].visible:
			candidates.append(i)
	candidates.sort_custom(func(a: int, b: int) -> bool:
		return _feet[0].distance_squared_to(VillageLayout.WORLD_STOPS[a]) < _feet[0].distance_squared_to(VillageLayout.WORLD_STOPS[b]))
	var occupied: Array[Rect2] = []
	for index in candidates:
		var rect := _markers[index].get_rect().grow(8.0)
		for other in occupied:
			if rect.intersects(other):
				_markers[index].hide()
				break
		if _markers[index].visible:
			occupied.append(rect)
	var x := _feet[0].x
	if x < -21:
		_district = VillageLayout.District.WEST
	elif x > 20:
		_district = VillageLayout.District.EAST
	elif _feet[0].y < 0:
		_district = VillageLayout.District.NORTH
	else:
		_district = VillageLayout.District.PLAZA
	_district_label.text = VillageLayout.NAMES[_district]
	if x > VillageLayout.TOWN_BOUNDS.end.x:
		_district_label.text = "동쪽 별빛길" if x < VillageLayout.CHAPEL_GROUNDS.position.x else "성당 앞뜰"

func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_select_map_point(event.position)
		_map.accept_event()


func _select_map_point(point: Vector2) -> void:
	if story_controlled:
		return
	var ground := _world.ground_point(point)
	if not _navigation.can_walk(ground):
		return
	_pending_visit = NO_VISIT
	_set_destination(ground)


func _set_destination(point: Vector2) -> void:
	_destination = _navigation.closest(point)
	_route = _navigation.route(_feet[0], _destination)
	_world.show_destination(_destination, true)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		# The map resolves its own taps after release. Other buttons use normal touch-to-mouse input.
		if event.pressed:
			_map_mouse_emulation = _can_start_touch(event.position)
		if _map_mouse_emulation:
			_map_mouse_emulation = event.pressed
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var offset: Vector2 = event.position - _touch_origin
		var distance := offset.length()
		_touch_dragged = _touch_dragged or distance >= DRAG_DEAD_ZONE
		var strength := clampf(inverse_lerp(DRAG_DEAD_ZONE, DRAG_FULL_SPEED, distance), 0.0, 1.0)
		_touch_direction = offset.normalized() * strength
		get_viewport().set_input_as_handled()


func _can_start_touch(at: Vector2) -> bool:
	return is_visible_in_tree() and not _dialog_open() and _map_slot.get_global_rect().has_point(at)


func _dialog_open() -> bool:
	return (workshop != null and workshop.visible) or (journey_menu != null and journey_menu.visible) or _facility_overlay.visible or _directory_overlay.visible or _stats_overlay.visible or tearoom.visible \
		or bakery.visible or bathhouse.visible or inn.visible or restaurant.visible or flower_shop.visible or garden.visible or fruit_stall.visible \
		or drink_stall.visible or snack_stall.visible or yakitori_stall.visible


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed and not event.canceled:
		if _touch_index >= 0 or not _can_start_touch(event.position):
			return
		_touch_index = event.index
		_touch_origin = event.position
		_pending_visit = NO_VISIT
		_destination = _feet[0]
		_route.clear()
	elif event.index == _touch_index:
		var tapped := not event.canceled and not _touch_dragged and _can_start_touch(event.position) \
			and event.position.distance_to(_touch_origin) < DRAG_DEAD_ZONE
		_clear_touch()
		if tapped:
			for i in _markers.size():
				if _markers[i].visible and _markers[i].get_global_rect().has_point(event.position):
					_visit(i)
					get_viewport().set_input_as_handled()
					return
			_select_map_point(event.position - _map.get_global_rect().position)
	else:
		return
	get_viewport().set_input_as_handled()


func _clear_touch() -> void:
	if _touch_index >= 0:
		_destination = _feet[0]
		_route.clear()
	_touch_index = -1
	_touch_direction = Vector2.ZERO
	_touch_dragged = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_clear_touch()
		_map_mouse_emulation = false
		if is_instance_valid(_hud):
			_hud.close_controls()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _hud.controls_tray.visible:
		_hud.close_controls()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and _dialog_open():
		if workshop != null and workshop.visible:
			workshop.hide()
		elif journey_menu != null and journey_menu.visible:
			journey_menu.hide()
		elif bathhouse.visible:
			bathhouse.close_or_back()
		elif flower_shop.visible:
			flower_shop.close_or_back()
		elif bakery.visible:
			bakery.close_or_back()
		elif tearoom.visible:
			tearoom.close_or_back()
		elif inn.visible:
			inn.close_or_back()
		elif restaurant.visible:
			restaurant.close_or_back()
		elif garden.visible:
			garden.close_or_back()
		elif fruit_stall.visible:
			fruit_stall.close_or_back()
		elif drink_stall.visible:
			drink_stall.close_or_back()
		elif yakitori_stall.visible:
			yakitori_stall.close_or_back()
		elif snack_stall.visible:
			snack_stall.close_or_back()
		else:
			_facility_overlay.hide()
			_directory_overlay.hide()
			_stats_overlay.hide()
		get_viewport().set_input_as_handled()


func _visit(stop: int) -> void:
	if story_controlled or stop < 0 or stop >= STOPS.size():
		return
	_directory_overlay.hide()
	_pending_visit = stop
	_set_destination(VillageLayout.WORLD_STOPS[stop])

func _process(delta: float) -> void:
	if story_controlled or not is_visible_in_tree() or _dialog_open() or _map.size.y <= 0.0:
		return
	delta = minf(delta, 0.05)
	var direction := Vector2(
		int((_right_button.is_visible_in_tree() and _right_button.is_pressed()) or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) -
			int((_left_button.is_visible_in_tree() and _left_button.is_pressed()) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		int((_down_button.is_visible_in_tree() and _down_button.is_pressed()) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) -
			int((_up_button.is_visible_in_tree() and _up_button.is_pressed()) or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)),
	)
	direction = direction.normalized() if direction != Vector2.ZERO else _touch_direction
	direction = _world.ground_direction(direction)
	var previous := _feet[0]
	if direction != Vector2.ZERO or _touch_dragged:
		_pending_visit = NO_VISIT
		_route.clear()
		_feet[0] = _navigation.slide(_feet[0], direction * SPEED * delta)
		_destination = _feet[0]
	elif not _route.is_empty():
		var speed := SPEED if _pending_visit == NO_VISIT else GUIDED_SPEED
		_feet[0] = _feet[0].move_toward(_route[0], speed * delta)
		if _feet[0].distance_to(_route[0]) < 0.015:
			_route.remove_at(0)
	_animate_actor(0, previous, delta)
	_repath_time -= delta
	if _repath_time <= 0.0:
		_repath_time = 0.45
		for i in range(1, _party_size):
			var target := _navigation.closest(_feet[0] + _formation_offset(i))
			_follower_routes[i] = _navigation.route(_feet[i], target) if _feet[i].distance_to(target) > 0.18 else PackedVector2Array()
	for i in range(1, _party_size):
		var old := _feet[i]
		if not _follower_routes[i].is_empty():
			_feet[i] = _feet[i].move_toward(_follower_routes[i][0], GUIDED_SPEED * delta)
			if _feet[i].distance_to(_follower_routes[i][0]) < 0.015:
				_follower_routes[i].remove_at(0)
		_animate_actor(i, old, delta)
	_world.follow(_feet[0], delta)
	_world.show_destination(_destination, not _route.is_empty())
	_refresh_markers()
	if _feet[0].y <= VillageLayout.NORTH_EXIT.y+.1 and absf(_feet[0].x-VillageLayout.NORTH_EXIT.x) < 1.4:
		_pending_visit = NO_VISIT
		_route.clear()
		departure_requested.emit()
		return
	if _pending_visit != NO_VISIT and _route.is_empty() and _feet[0].distance_to(_destination) < 0.1:
		var place: Dictionary = STOPS[_pending_visit]
		_pending_visit = NO_VISIT
		_open_facility(place)

func arrive_from_battle() -> void:
	_pending_visit = NO_VISIT
	_reset_position(VillageLayout.BATTLE_RETURN)

func _animate_actor(index: int, previous: Vector2, delta: float) -> void:
	var motion := _feet[index] - previous
	var moving := motion.length_squared() > 0.000001
	if moving:
		_animation[index] = fposmod(_animation[index] + delta * 10.5, 8.0)
	_world.update_actor(index, _feet[index], moving, _animation[index], motion.x)

func _set_margins(inset: MarginContainer, horizontal: int, top: int, bottom: int) -> void:
	inset.add_theme_constant_override("margin_left", horizontal)
	inset.add_theme_constant_override("margin_right", horizontal)
	inset.add_theme_constant_override("margin_top", top)
	inset.add_theme_constant_override("margin_bottom", bottom)


func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	Type.bind(label, Type.from_design(font_size), Type.BOLD if font_size >= 34 else Type.BODY)
	label.add_theme_color_override("font_color", color)
	return label


func _button(value: String, _background: Color, _color: Color, font_size: int) -> Button:
	var button := Button.new()
	button.text = value
	Type.bind(button, Type.from_design(font_size), Type.BOLD)
	Art.button(button)
	return button


func _style(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 22.0
	box.content_margin_right = 22.0
	box.content_margin_top = 9.0
	box.content_margin_bottom = 9.0
	return box
