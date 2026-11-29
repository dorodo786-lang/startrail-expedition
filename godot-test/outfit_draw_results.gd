extends CanvasLayer
## One receipt for ten sequential draws; retry only on an explicit button press.
const Art := preload("res://illustrated_ui.gd")
const Type := preload("res://ui_typography.gd")
const Progress := preload("res://party_progress.gd")
var progress: Progress
var receipt: Dictionary
var ui: Control
var panel: PanelContainer
var grid: GridContainer
var scroll: ScrollContainer
var summary: Label
var balance: Label
var repeat_button: Button
var close_button: Button
var previous_focus: WeakRef

func _ready() -> void:
	name = "OutfitDrawResults"
	layer = 110
	previous_focus = weakref(get_viewport().gui_get_focus_owner())
	ui = Control.new()
	ui.theme = Art.theme()
	add_child(ui)
	# Bind art and fonts after establishing pixel scale, including on small windows.
	var factor := get_viewport().get_screen_transform().get_scale().y
	ui.scale = Vector2.ONE / factor
	ui.size = get_viewport().get_visible_rect().size * factor
	var shade := ColorRect.new()
	shade.color = Color("#30262ca6")
	ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	ui.add_child(panel)
	Art.panel(panel,"panel",16)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",10)
	panel.add_child(stack)
	var title := _label("10연 뽑기 결과",20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	summary = _label("",16)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(summary)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	scroll.add_child(grid)
	balance = _label("",14)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(balance)
	repeat_button = _button("한 번 더 · 무지개별 10개",_repeat)
	stack.add_child(repeat_button)
	close_button = _button("확인",_close)
	stack.add_child(close_button)
	progress.changed.connect(_refresh_balance)
	get_viewport().size_changed.connect(_layout)
	var host := get_parent() as CanvasItem
	var on_hide := func():
		if not host.is_visible_in_tree(): queue_free()
	host.visibility_changed.connect(on_hide)
	tree_exiting.connect(func():
		if host.visibility_changed.is_connected(on_hide): host.visibility_changed.disconnect(on_hide)
	,CONNECT_ONE_SHOT)
	_show_receipt()
	_layout.call_deferred()
	close_button.grab_focus.call_deferred()

func _label(value: String, pixels: int) -> Label:
	var item := Label.new()
	item.text = value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.add_theme_color_override("font_color",Art.INK)
	Type.bind(item,pixels)
	return item

func _button(value: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = value
	item.custom_minimum_size.y = 44
	Type.bind(item,15,Type.BOLD)
	Art.button(item)
	item.pressed.connect(action)
	return item

func _show_receipt() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var new_outfits := 0
	for i in receipt.results.size():
		var result: Dictionary = receipt.results[i]
		var id: String = result.outfit
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		Art.panel(card,"chip",10)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation",4)
		card.add_child(column)
		var caption := "%02d · 별실 +%d" % [i+1,result.thread]
		if id.is_empty():
			column.add_child(_label(caption,14))
			column.add_child(_label("별빛이 쌓였어요",14))
		else:
			if not result.duplicate: new_outfits += 1
			column.add_child(_label(caption,14))
			var portrait := Art.icon(column,preload("res://outfit_art.gd").portrait(0,progress.visual_outfit(id)),Vector2(44,48))
			portrait.material = preload("res://outfit_art.gd").portrait_material()
			column.add_child(_label(str(Progress.OUTFITS[id].name),14))
			column.add_child(_label(("천장 · " if result.guaranteed else "") + ("중복 → 별실" if result.duplicate else "새 의상!"),14))
	summary.text = "별실 +%d · 새 의상 %d종" % [receipt.thread,new_outfits]
	scroll.scroll_vertical = 0
	_refresh_balance()
	Type.refresh_tree(ui)

func _refresh_balance() -> void:
	balance.text = "남은 무지개별 %d개 · 천장 %d / 300" % [progress.rainbow,progress.pity]
	if not progress.save_error.is_empty(): balance.text += "\n" + progress.save_error
	repeat_button.disabled = progress.rainbow < 10
	# Directional navigation must not move keyboard/controller focus behind the receipt.
	for control in [repeat_button,close_button]:
		control.focus_neighbor_left = control.get_path()
		control.focus_neighbor_right = control.get_path()
		control.focus_neighbor_top = close_button.get_path() if control == repeat_button or repeat_button.disabled else repeat_button.get_path()
		control.focus_neighbor_bottom = control.focus_neighbor_top

func _repeat() -> void:
	if is_queued_for_deletion(): return
	var result := progress.draw_outfits()
	if result.has("error"):
		_refresh_balance()
		return
	receipt = result
	_show_receipt()
	close_button.grab_focus()

func _layout() -> void:
	var factor := get_viewport().get_screen_transform().get_scale().y
	ui.scale = Vector2.ONE / factor
	ui.size = get_viewport().get_visible_rect().size * factor
	panel.size = Vector2(minf(560,ui.size.x-24),minf(700,ui.size.y-24))
	panel.position = (ui.size-panel.size)*.5
	Type.refresh_tree(ui)

func _close() -> void:
	var focus = previous_focus.get_ref() if previous_focus != null else null
	if is_instance_valid(focus): focus.grab_focus()
	queue_free()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		if get_viewport().gui_get_focus_owner() == close_button and not repeat_button.disabled:
			repeat_button.grab_focus()
		else:
			close_button.grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
