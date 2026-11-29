extends CanvasLayer
## Explicit, non-purchasing information surface. Text scrolls; close stays visible.
const Art := preload("res://illustrated_ui.gd")
const Type := preload("res://ui_typography.gd")
var heading := "설명"
var body := ""
var ui: Control
var panel: PanelContainer
var close_button: Button
var previous_focus: WeakRef
var body_label: Label
var header_row: HBoxContainer

func _ready() -> void:
	name = "Information"
	add_to_group("ui_information")
	layer = 110
	previous_focus=weakref(get_viewport().gui_get_focus_owner())
	ui=Control.new()
	add_child(ui)
	var shade:=ColorRect.new()
	shade.color=Color("#30262c66")
	ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=PanelContainer.new()
	panel.name="HelpPanel"
	ui.add_child(panel)
	Art.panel(panel,"panel",24)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",14)
	panel.add_child(stack)
	var header:=HBoxContainer.new()
	header_row=header
	stack.add_child(header)
	var title:=Label.new()
	title.text=heading
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color",Art.INK)
	Type.bind(title,20,Type.BOLD)
	header.add_child(title)
	close_button=Button.new()
	close_button.name="CloseHelp"
	close_button.text="×"
	close_button.accessibility_name="설명 닫기"
	close_button.custom_minimum_size=Vector2(44,44)
	Type.bind(close_button,24)
	header.add_child(close_button)
	Art.button(close_button,true)
	close_button.pressed.connect(_close)
	var scroll:=ScrollContainer.new()
	scroll.name="HelpScroll"
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	var text:=Label.new()
	body_label=text
	text.text=body
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text.add_theme_color_override("font_color",Art.INK)
	text.add_theme_constant_override("line_spacing",5)
	Type.bind(text,16)
	scroll.add_child(text)
	get_viewport().size_changed.connect(_layout)
	if get_parent() is CanvasItem:
		var host:=get_parent()
		var on_hide:=func():
			if not host.is_visible_in_tree(): queue_free()
		host.visibility_changed.connect(on_hide)
		tree_exiting.connect(func():
			if host.visibility_changed.is_connected(on_hide): host.visibility_changed.disconnect(on_hide)
		,CONNECT_ONE_SHOT)
	_layout.call_deferred()
	close_button.grab_focus.call_deferred()

func _layout() -> void:
	var unit:=1.0/get_viewport().get_screen_transform().get_scale().y
	ui.scale=Vector2.ONE*unit
	ui.size=get_viewport().get_visible_rect().size/unit
	panel.size=Vector2(minf(460,ui.size.x-24),minf(500,ui.size.y-32))
	panel.position=(ui.size-panel.size)*.5
	Type.refresh_tree(ui)
	_fit_content.call_deferred()

func _fit_content() -> void:
	await get_tree().process_frame
	if not is_inside_tree(): return
	var desired:=body_label.get_minimum_size().y+header_row.size.y+64
	panel.size.y=minf(maxf(180,desired),minf(500,ui.size.y-32))
	panel.position=(ui.size-panel.size)*.5

func _close() -> void:
	var focus=previous_focus.get_ref() if previous_focus!=null else null
	if is_instance_valid(focus): focus.grab_focus()
	queue_free()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode==KEY_TAB:
		close_button.grab_focus()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
