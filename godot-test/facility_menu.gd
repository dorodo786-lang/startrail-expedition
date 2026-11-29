extends Control

signal purchase_requested(index: int)

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const SHARED_BUTTON_ART := "res://assets/bathhouse/ui/%s.png"
const PartyProgress := preload("res://party_progress.gd")
const FacilityEvents := preload("res://facility_events.gd")
const EventText := preload("res://event_text.gd")
const ServiceButton := preload("res://facility_service_button.gd")
const GoldBadge := preload("res://facility_gold_badge.gd")
const CREAM := Color("#fff5de")
const GOLD := Color("#f0d6a1")
const LONG_PRESS := 0.46
const TOUCH_SLOP := 28.0
const COURSE_GAP := 12

var _facility_name: String
var _courses: GDScript
var _entrance_path: String
var _entrance_focus: Vector2
var _entrance_position: Vector2
var _course_button_art: String
var _course_name_size: int
var _use_course_thumbnails: bool

var progress: PartyProgress
var boost_button: Button
var _menu: VBoxContainer
var _course_row: GridContainer
var _result: Control
var _result_content: VBoxContainer
var _result_panel: PanelContainer
var _story_scroll: ScrollContainer
var _result_context: Label
var _result_narration: Label
var _dialogue_rows: VBoxContainer
var _balance: Label
var _gold_badge: GoldBadge
var _status: Label
var _host_source: Texture2D
var _host_crop := AtlasTexture.new()
var _host_art: TextureRect
var _event_art: TextureRect
var _result_caption: Label
var _result_summary: Label
var _short_summary: Label
var _close_button: Button
var _back_button: Button
var _course_buttons: Array[ServiceButton] = []
var _course_prices: Array[Label] = []
var _details: PanelContainer
var _detail_text: Label
var _touch_timer: Timer
var _hover_timer: Timer
var _hover_course := -1
var _touch_index := -1
var _touch_course := -1
var _touch_origin := Vector2.ZERO
var _touch_explained := false
var _consume_mouse_emulation := false


func _init(facility_name: String, courses: GDScript, entrance_path: String, entrance_focus: Vector2,
		entrance_position: Vector2, course_button_art: String, course_name_size: int,
		use_course_thumbnails := true) -> void:
	_facility_name = facility_name
	_courses = courses
	_entrance_path = entrance_path
	_entrance_focus = entrance_focus
	_entrance_position = entrance_position
	_course_button_art = course_button_art
	_course_name_size = course_name_size
	_use_course_thumbnails = false


func _ready() -> void:
	name = _facility_name
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	var backdrop := ColorRect.new()
	backdrop.color = Color("#f8f2e9")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_menu()
	_build_result()
	_build_controls()
	_build_details()
	boost_button.toggled.connect(func(_pressed):
		if progress != null: update_gold(progress.gold)
	)
	resized.connect(_layout)
	hide()


func open(gold: int) -> void:
	if _host_source == null:
		if ResourceLoader.exists(_entrance_path):
			_host_source = load(_entrance_path) as Texture2D
			_host_crop.atlas = _host_source
			_host_art.texture = _host_crop
		if _use_course_thumbnails:
			_load_course_thumbnails()
	update_gold(gold)
	show()
	_show_menu()
	_layout()


func can_purchase() -> bool:
	return is_visible_in_tree() and _menu.visible and get_tree().get_nodes_in_group("ui_information").is_empty()


func update_gold(gold: int) -> void:
	if boost_button != null and progress != null:
		boost_button.disabled = progress.star_total() < 3
		if boost_button.disabled: boost_button.button_pressed = false
		boost_button.text = "별사탕 3개 · 사용 중" if boost_button.button_pressed else "별사탕 3개 사용"
	_gold_badge.update_gold(gold)
	for i in _course_buttons.size():
		var cost: int = _courses.cost(i)
		_course_buttons[i].set_price(cost, gold >= cost)


func show_result(index: int, event_art: Texture2D, event: Dictionary, new_level: int, receipt: Dictionary = {}) -> void:
	var course: Dictionary = _courses.OPTIONS[index]
	var cost: int = _courses.cost(index)
	_result_context.text = "%s  ·  %s\n%s" % [PartyProgress.PARTY_NAME, FacilityEvents.facility_name(_facility_name), course.name]
	_result_caption.text = event.title
	_result_narration.text = event.narration
	for row in _dialogue_rows.get_children():
		_dialogue_rows.remove_child(row)
		row.queue_free()
	for line in EventText.lines_for(event):
		var row := _label("%s  “%s”" % [line.speaker, line.text], 37, Art.ACCENT)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_dialogue_rows.add_child(row)
	_story_scroll.scroll_vertical = 0
	_result.set_meta("event_id", event.id)
	_result_summary.text = "−%d금화 · 여행단 경험치 +%d" % [cost, receipt.get("xp",(index+1)*40)]
	if receipt.has("gains"):
		_result_summary.text += "\n%s 증가  루메아 +%d / 세린 +%d / 시엘라 +%d / 로젤 +%d" % [course.stat_label,receipt.gains[0],receipt.gains[1],receipt.gains[2],receipt.gains[3]]
	if receipt.get("boost",false):
		_result_summary.text += "\n별사탕 3개 사용 · 성장/경험치 1.5배 적용"
	if new_level > 0:
		_result_summary.text += "  ·  %s Lv.%d" % [PartyProgress.PARTY_NAME, new_level]
	_short_summary.text = "−%d금화 · 경험치 +%d" % [cost,receipt.get("xp",(index+1)*40)]
	if receipt.get("boost",false): _short_summary.text += " · 별사탕 −3"
	if new_level > 0: _short_summary.text += " · Lv.%d" % new_level
	_event_art.texture = event_art
	_hide_details()
	_host_art.hide()
	_menu.hide()
	_result.show()
	_back_button.grab_focus()
	_layout()
	# Reset after the container has recomputed its minimum size as well.
	_story_scroll.set_deferred("scroll_vertical", 0)


func show_error(message: String) -> void:
	_status.text = message
	_status.show()


func close_or_back() -> void:
	if _details.visible:
		_hide_details()
	elif _result.visible:
		_show_menu()
	else:
		_close()


func _close() -> void:
	_reset_touch()
	_hide_details()
	_event_art.texture = null
	hide()


func _show_menu() -> void:
	_event_art.texture = null
	_result.hide()
	_status.hide()
	_hide_details()
	_host_art.show()
	_menu.show()
	_close_button.grab_focus()


func _build_menu() -> void:
	_host_art = TextureRect.new()
	_host_art.name = "OwnerArt"
	_host_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_host_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_host_art)
	_host_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_menu = VBoxContainer.new()
	_menu.name = "CourseMenu"
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.alignment = BoxContainer.ALIGNMENT_END
	_menu.add_theme_constant_override("separation", 12)
	add_child(_menu)
	_status = _label("", 29, CREAM)
	_status.name = "PurchaseStatus"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_outline_color", Color("#463535"))
	_status.add_theme_constant_override("outline_size", 8)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.hide()
	_menu.add_child(_status)
	boost_button = Button.new()
	boost_button.toggle_mode = true
	Art.button(boost_button)
	boost_button.name = "StarBoost"
	boost_button.text = "별사탕 3개 사용"
	Type.bind(boost_button,12,Type.BOLD)
	boost_button.add_theme_color_override("font_outline_color",Color("#463535"))
	boost_button.add_theme_constant_override("outline_size",0)
	boost_button.custom_minimum_size.y = 36
	var boost_row:=HBoxContainer.new()
	boost_row.add_theme_constant_override("separation",8)
	_menu.add_child(boost_row)
	boost_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	boost_row.add_child(boost_button)
	Art.help_button(boost_row,"설명","별사탕 추가 사용\n별사탕 3개로 선택한 서비스의 성장과 경험치를 1.5배로 올려요.\n\n많이 가진 색부터 3개를 사용해요.\n서비스 금화는 별도로 필요해요.\n\n사용 중을 다시 누르면 해제돼요. 결제 전에는 별을 소비하지 않아요.").name="BoostInfo"
	_course_row = GridContainer.new()
	_course_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_course_row.add_theme_constant_override("h_separation", COURSE_GAP)
	_course_row.add_theme_constant_override("v_separation", COURSE_GAP)
	_menu.add_child(_course_row)
	for i in _courses.OPTIONS.size():
		var course: Dictionary = _courses.OPTIONS[i]
		var button := ServiceButton.new(_facility_name, i, course.name)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row:=HBoxContainer.new()
		row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation",6)
		_course_row.add_child(row)
		row.add_child(button)
		button.pressed.connect(_request_course.bind(i))
		var info:=Button.new()
		info.name="CourseInfo%d" % i
		info.text="설명"
		info.custom_minimum_size=Vector2(48,44)
		Type.bind(info,12,Type.BOLD)
		row.add_child(info)
		Art.button(info,true)
		info.pressed.connect(func(): Art.help(self,course.name,_course_description(i)))
		_course_buttons.append(button)
		_course_prices.append(button.price)


func _build_controls() -> void:
	_gold_badge = GoldBadge.new()
	add_child(_gold_badge)
	_balance = _gold_badge.amount
	_close_button = _image_button("Close", SHARED_BUTTON_ART % "close")
	Type.tooltip(_close_button, "나가기")
	_close_button.pressed.connect(_close)
	add_child(_close_button)


func _build_result() -> void:
	_result = Control.new()
	_result.name = "CourseResult"
	_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_result)
	_result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_event_art = TextureRect.new()
	_event_art.name = "EventArt"
	_event_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_event_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_event_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result.add_child(_event_art)
	_result_context = _label("", 32, CREAM)
	_result_context.name = "EventContext"
	_result_context.add_theme_color_override("font_outline_color", Color("#463535"))
	_result_context.add_theme_constant_override("outline_size", 8)
	_result.add_child(_result_context)
	_result_panel = PanelContainer.new()
	_result_panel.name = "StoryPanel"
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.045, 0.12, 0.10, 0.96)
	panel.border_color = Color("#a99066")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(24)
	panel.content_margin_left = 32
	panel.content_margin_right = 32
	panel.content_margin_top = 26
	panel.content_margin_bottom = 22
	_result_panel.add_theme_stylebox_override("panel", panel)
	Art.panel(_result_panel,"panel",22)
	_result.add_child(_result_panel)
	# Wrapping text initially measures at a narrow width. Refit after its minimum size settles.
	_result_panel.minimum_size_changed.connect(_layout, CONNECT_DEFERRED)
	var panel_content := VBoxContainer.new()
	panel_content.add_theme_constant_override("separation", 20)
	_result_panel.add_child(panel_content)
	_story_scroll = ScrollContainer.new()
	_story_scroll.name = "StoryScroll"
	_story_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_story_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_content.add_child(_story_scroll)
	_result_content = VBoxContainer.new()
	_result_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_content.add_theme_constant_override("separation", 20)
	_story_scroll.add_child(_result_content)
	_result_caption = _label("", 46, Art.INK)
	_result_caption.name = "ResultCaption"
	_result_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_content.add_child(_result_caption)
	_result_narration = _label("", 36, Art.INK)
	_result_narration.name = "Narration"
	_result_narration.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_content.add_child(_result_narration)
	_dialogue_rows = VBoxContainer.new()
	_dialogue_rows.name = "Dialogue"
	_dialogue_rows.add_theme_constant_override("separation", 14)
	_result_content.add_child(_dialogue_rows)
	_result_summary = _label("", 28, Art.MUTED)
	_result_summary.name = "ResultSummary"
	_result_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_content.add_child(_result_summary)
	_result_summary.hide()
	_short_summary=_label("",28,Art.MUTED)
	_short_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel_content.add_child(_short_summary)
	var actions:=HBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	panel_content.add_child(actions)
	var details:=Button.new()
	details.name="GrowthDetails"
	details.text="성장 내역"
	details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	Type.bind(details,14)
	actions.add_child(details)
	Art.button(details)
	details.pressed.connect(func(): Art.help(self,"이용·성장 내역",_result_summary.text))
	_back_button = _image_button("BackToMenu", SHARED_BUTTON_ART % "back")
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	Type.tooltip(_back_button, "이용 메뉴로 돌아가기")
	_back_button.pressed.connect(_show_menu)
	var back_label := _button_label(_back_button, "돌아가기", 36, Art.INK, 0.0, 1.0)
	back_label.anchor_left = 0.04
	back_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	actions.add_child(_back_button)
	_result.hide()


func _build_details() -> void:
	_details = PanelContainer.new()
	_details.name = "CourseDetails"
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.panel(_details,"panel",18)
	_detail_text = _label("", 30, Art.INK)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(_detail_text)
	add_child(_details)
	_layout_details()
	_details.hide()
	_touch_timer = Timer.new()
	_touch_timer.one_shot = true
	_touch_timer.wait_time = LONG_PRESS
	_touch_timer.timeout.connect(_show_touch_details)
	add_child(_touch_timer)
	_hover_timer = Timer.new()
	_hover_timer.one_shot = true
	_hover_timer.wait_time = 0.35
	_hover_timer.timeout.connect(_show_hover_details)
	add_child(_hover_timer)


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if _host_source != null:
		var source_size := _host_source.get_size()
		var scale := maxf(size.x / source_size.x, size.y / source_size.y)
		var crop := size / scale
		var origin := (source_size * _entrance_focus - crop * _entrance_position).clamp(Vector2.ZERO, source_size - crop)
		_host_crop.region = Rect2(origin, crop)

	var unit := Type.units(self, 1)
	boost_button.custom_minimum_size.y = 40 * unit
	var margin := 12 * unit
	Type.refresh_tree(self)
	var portrait := size.y >= size.x
	var row_width := minf(size.x - 2.0 * margin, 520 * unit) if portrait else minf(size.x * .48, 520 * unit)
	_course_row.columns = 1
	var button_height := maxf(row_width / 6.16, 56 * unit)
	var gap := 7 * unit
	_course_row.add_theme_constant_override("v_separation", roundi(gap))
	for button in _course_buttons:
		button.custom_minimum_size = Vector2(0, button_height)
		var info:Button=button.get_parent().get_child(1)
		info.custom_minimum_size=Vector2(48,44)*unit
	var row_height := (button_height + gap) * _course_buttons.size() - gap + 54 * unit
	_menu.size = Vector2(row_width, row_height)
	_menu.position = Vector2((size.x - row_width) * 0.5 if portrait else size.x - margin - row_width, size.y - margin - _menu.size.y)
	if _details.visible:
		_layout_details()

	_close_button.size = Vector2.ONE * 44 * unit
	_close_button.position = Vector2(size.x - margin - _close_button.size.x, margin)
	_gold_badge.size = Vector2(112, 35.3) * unit
	_gold_badge.position = _close_button.position + Vector2(-_gold_badge.size.x - 8 * unit, (_close_button.size.y - _gold_badge.size.y) * .5)

	_back_button.custom_minimum_size = Vector2(136, 44) * unit
	var panel_width := minf(size.x - 2.0 * margin, 560 * unit)
	var panel_height := minf(maxf(260 * unit, size.y * .34), size.y - 142 * unit)
	if portrait:
		_result_panel.position = Vector2((size.x - panel_width) * 0.5, size.y - margin - panel_height)
		_result_panel.size = Vector2(panel_width, panel_height)
		_event_art.position = Vector2.ZERO
		_event_art.size = size
		# Legacy landscape references remain intact until approved portrait art is supplied.
		if _event_art.texture != null and _event_art.texture.get_width() > _event_art.texture.get_height():
			_event_art.position = Vector2(margin, 175)
			_event_art.size = Vector2(size.x - 2.0 * margin, _result_panel.position.y - 195.0)
	else:
		panel_width = minf(size.x * 0.46, 560 * unit)
		var compact_height := minf(340 * unit,size.y - 70 * unit - margin)
		_result_panel.position = Vector2(size.x - margin - panel_width, maxf(70 * unit,(size.y-compact_height)*.5))
		_result_panel.size = Vector2(panel_width, compact_height)
		_event_art.position = Vector2(margin, 78 * unit)
		_event_art.size = Vector2(_result_panel.position.x - margin * 2, size.y - 78 * unit - margin)
	_result_context.position = Vector2(margin, 66 * unit if portrait else margin)
	_result_context.size = Vector2(size.x - 2.0 * margin if portrait else _result_panel.position.x - margin * 2, 52 * unit)
	_result_context.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_scroll.custom_minimum_size.y = 82 * unit
	var panel_style := _result_panel.get_theme_stylebox("panel")
	panel_style.set_content_margin_all(22 * unit)
	_result_content.add_theme_constant_override("separation", roundi(10 * unit))
	_dialogue_rows.add_theme_constant_override("separation", roundi(8 * unit))


func _course_description(index: int) -> String:
	var course: Dictionary = _courses.OPTIONS[index]
	var cost: int = _courses.cost(index)
	var units := (index + 1) * (1.5 if boost_button.button_pressed else 1.0)
	var effect := "모든 동료 %s 성장" % course.stat_label
	if progress != null:
		var increase := (progress.facility_multiplier(course.stat, units) / progress.facility_multiplier(course.stat) - 1.0) * 100.0
		effect += " +%.1f%%" % increase
	return "%s\n%d금화 · 경험치 +%d\n%s (레벨업 효과 별도)" % [course.description,cost,roundi(units*40),effect]



func _request_course(index: int) -> void:
	if can_purchase() and not _course_buttons[index].disabled:
		_hide_details()
		_status.hide()
		purchase_requested.emit(index)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not get_tree().get_nodes_in_group("ui_information").is_empty():
		_reset_touch()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device == InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:
			_consume_mouse_emulation = _course_at(event.position) >= 0
		if _consume_mouse_emulation:
			_consume_mouse_emulation = event.pressed
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		_hover_timer.stop()
		_handle_touch(event)
	elif event is InputEventScreenDrag and event.index == _touch_index:
		if event.position.distance_to(_touch_origin) > TOUCH_SLOP:
			_touch_timer.stop()
			_touch_explained = true
		get_viewport().set_input_as_handled()


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed and not event.canceled:
		if _touch_index >= 0:
			return
		_hide_details()
		var course := _course_at(event.position)
		if course < 0:
			return
		_touch_index = event.index
		_touch_course = course
		_touch_origin = event.position
		_touch_explained = false
		_touch_timer.start()
	elif event.index == _touch_index:
		var course := _touch_course
		var tapped := not event.canceled and not _touch_explained and _course_at(event.position) == course
		tapped = tapped and event.position.distance_to(_touch_origin) <= TOUCH_SLOP
		_reset_touch()
		if tapped:
			_request_course(course)
	else:
		return
	get_viewport().set_input_as_handled()


func _course_at(at: Vector2) -> int:
	if can_purchase():
		for i in _course_buttons.size():
			if _course_buttons[i].get_global_rect().has_point(at):
				return i
	return -1


func _show_touch_details() -> void:
	if _touch_course < 0 or not can_purchase():
		return
	_touch_explained = true
	_show_course_details(_touch_course)


func _start_hover(index: int) -> void:
	_hover_course = index
	if _touch_index == -1 and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		_hover_timer.start()


func _end_hover() -> void:
	_hover_course = -1
	_hover_timer.stop()
	if _touch_index == -1:
		_hide_details()


func _show_hover_details() -> void:
	if _hover_course >= 0 and can_purchase() and _touch_index == -1:
		_show_course_details(_hover_course)


func _show_course_details(index: int) -> void:
	_detail_text.text = _course_description(index)
	_layout_details()
	_details.show()


func _layout_details() -> void:
	if size.x <= 56.0:
		return
	var unit := Type.units(self, 1)
	Type.refresh(_detail_text)
	var width := minf(340 * unit, size.x - 24 * unit)
	var panel := _details.get_theme_stylebox("panel")
	_detail_text.size.x = maxf(1.0, width - panel.get_minimum_size().x)
	var height := maxf(150.0, _detail_text.get_line_count() * _detail_text.get_line_height() + panel.get_minimum_size().y)
	_details.size = Vector2(width, height)
	_details.position = Vector2(clampf(_menu.position.x + (_menu.size.x - width) * .5, 12 * unit, size.x - width - 12 * unit), _menu.position.y - _details.size.y - 16.0)


func _hide_details() -> void:
	_details.hide()


func _reset_touch() -> void:
	_touch_timer.stop()
	_touch_index = -1
	_touch_course = -1
	_touch_explained = false
	_consume_mouse_emulation = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(_touch_timer):
		_reset_touch()
		_end_hover()


func _image_button(node_name: String, _art_path: String) -> Button:
	var button := Button.new()
	button.name = node_name
	if node_name=="Close":
		button.text="×"
		button.accessibility_name="시설 닫기"
		Type.bind(button,26)
	Art.button(button,node_name=="Close")
	return button


func _thumbnail_button(node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	Art.button(button)

	if not _use_course_thumbnails:
		return button

	var thumbnail := TextureRect.new()
	thumbnail.name = "Thumbnail"
	thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	button.add_child(thumbnail)
	thumbnail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thumbnail.anchor_right = 0.31
	thumbnail.offset_left = 9
	thumbnail.offset_top = 9
	thumbnail.offset_bottom = -9
	return button


func _load_course_thumbnails() -> void:
	for i in _course_buttons.size():
		var art_path: String = _courses.event_path(i, 0)
		if not ResourceLoader.exists(art_path):
			continue
		var source := load(art_path) as Texture2D
		if source == null:
			continue
		var crop := AtlasTexture.new()
		crop.atlas = source
		var side := minf(source.get_width(), source.get_height()) * 0.57
		var center: Vector2 = source.get_size() * _courses.OPTIONS[i].thumbnail_focus
		var origin := (center - Vector2.ONE * side * 0.5).clamp(Vector2.ZERO, source.get_size() - Vector2.ONE * side)
		crop.region = Rect2(origin, Vector2.ONE * side)
		var thumbnail: TextureRect = _course_buttons[i].get_node("Thumbnail")
		thumbnail.texture = crop


func _add_button_focus(button: Button) -> void:
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("#f0d6a1")
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(15)
	button.add_theme_stylebox_override("focus", focus)


func _button_label(button: Button, value: String, font_size: int, color: Color, top: float, bottom: float) -> Label:
	var label := _label(value, font_size, color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	button.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.anchor_left = 0.34
	label.anchor_right = 0.96
	label.anchor_top = top
	label.anchor_bottom = bottom
	return label


func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Type.bind(label, 20 if font_size >= 42 else 14 if font_size <= 32 else 16, Type.BOLD if font_size >= 42 else Type.BODY)
	label.add_theme_color_override("font_color", color)
	return label
