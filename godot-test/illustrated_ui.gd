extends RefCounted
## Shared, image-backed UI. All text and hit targets remain native controls.
const Type := preload("res://ui_typography.gd")
const PANEL := preload("res://assets/ui/common/floral-panel.png")
const BUTTON := preload("res://assets/ui/common/ivory-button.png")
const CARDS := preload("res://assets/hud/reference-cards/party-frames-v2.png")
const EMBLEMS := preload("res://assets/ui/common/ivory-emblems.png")
const CURRENCY := preload("res://assets/hud/reference-cards/currency.png")
const INK := Color("#62483d")
const MUTED := Color("#806c62")
const ACCENT := Color("#805032")
static var _textures: Dictionary = {}

static func atlas(source: Texture2D, rect: Rect2) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = source
	result.region = rect
	result.filter_clip = true
	return result

static func emblem(index: int) -> Texture2D:
	var factor := EMBLEMS.get_width()/1280.0
	return atlas(EMBLEMS, Rect2(Vector2(20 + (index % 4) * 304, 12 + (index / 4) * 304)*factor,Vector2(304,304)*factor))

static func currency(index: int) -> Texture2D:
	return atlas(CURRENCY, Rect2(index * CURRENCY.get_width() / 2, 0, CURRENCY.get_width() / 2, CURRENCY.get_height()))

static func _texture(kind: String, unit: float) -> Texture2D:
	var key := "%s:%.2f" % [kind, unit]
	if _textures.has(key): return _textures[key]
	var source: Texture2D = BUTTON if kind in ["button","badge","compact"] else PANEL
	if kind.begins_with("card"):
		var index := int(kind.trim_prefix("card"))
		source = atlas(CARDS, Rect2((index % 2) * CARDS.get_width()/2, (index / 2) * CARDS.get_height()/2, CARDS.get_width()/2, CARDS.get_height()/2))
	var pixels := source.get_image()
	if pixels.is_compressed(): pixels.decompress()
	if kind in ["button","badge","compact"]: pixels = pixels.get_region(pixels.get_used_rect())
	var target := Vector2i(320,64) if kind == "button" else Vector2i(64,64) if kind == "compact" else Vector2i(160,40) if kind == "badge" else Vector2i(128,85) if kind == "chip" else Vector2i(256,170)
	pixels.resize(maxi(1,roundi(target.x*unit)),maxi(1,roundi(target.y*unit)),Image.INTERPOLATE_LANCZOS)
	var texture := ImageTexture.create_from_image(pixels)
	if _textures.size() > 64: _textures.clear()
	_textures[key] = texture
	return texture

static func style(kind: String = "panel", unit: float = 1.0, padding: float = 18.0) -> StyleBoxTexture:
	var result := StyleBoxTexture.new()
	result.texture = _texture(kind,unit)
	var corner := Vector2(24,20) if kind == "button" else Vector2(16,16) if kind == "compact" else Vector2(12,12) if kind == "badge" else Vector2(24,22) if kind == "chip" else Vector2(48,44)
	for side in [SIDE_LEFT,SIDE_RIGHT]: result.set_texture_margin(side,corner.x*unit)
	for side in [SIDE_TOP,SIDE_BOTTOM]: result.set_texture_margin(side,corner.y*unit)
	result.set_content_margin_all(padding*unit)
	if kind.begins_with("card"):
		result.content_margin_top = maxf(padding,26)*unit
		result.content_margin_bottom = maxf(padding,34)*unit
	if kind == "button":
		result.content_margin_left = 16*unit
		result.content_margin_right = 16*unit
		result.content_margin_top = 6*unit
		result.content_margin_bottom = 6*unit
	if kind == "compact": result.set_content_margin_all(6*unit)
	return result

static func panel(control: Control, kind: String = "panel", padding: float = 22.0, slot: String = "panel") -> void:
	var update := func():
		if not is_instance_valid(control) or not control.is_inside_tree(): return
		var unit := Type.units(control,1)
		var key := "%s:%.3f:%.1f" % [kind,unit,padding]
		if control.get_meta("illustrated_panel","") == key: return
		control.set_meta("illustrated_panel",key)
		control.add_theme_stylebox_override(slot,style(kind,unit,padding))
	_bind(control,update)

static func button(control: Button, compact: bool = false) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var update := func():
		if not is_instance_valid(control) or not control.is_inside_tree(): return
		var unit := Type.units(control,1)
		if is_equal_approx(float(control.get_meta("illustrated_button_unit",-1)),unit): return
		control.set_meta("illustrated_button_unit",unit)
		for state in ["normal","hover","pressed","disabled"]:
			var box := style("compact" if compact else "button",unit)
			box.modulate_color = Color("#fff6ee") if state == "hover" else Color("#f2d9cf") if state == "pressed" else Color("#ded7d1") if state == "disabled" else Color.WHITE
			control.add_theme_stylebox_override(state,box)
		for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]: control.add_theme_color_override(state,INK)
		control.add_theme_color_override("font_disabled_color",Color("#88796e"))
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = Color("#ae6f30")
		focus.set_border_width_all(maxi(1,roundi(2*unit)))
		focus.set_corner_radius_all(roundi(14*unit))
		control.add_theme_stylebox_override("focus",focus)
	_bind(control,update)

static func _bind(control: Control, update: Callable) -> void:
	var attach := func():
		update.call()
		control.resized.connect(update)
		var viewport := control.get_viewport()
		viewport.size_changed.connect(update,CONNECT_DEFERRED)
		control.tree_exiting.connect(func():
			if viewport.size_changed.is_connected(update): viewport.size_changed.disconnect(update)
		,CONNECT_ONE_SHOT)
		update.call_deferred()
	if control.is_inside_tree(): attach.call()
	else: control.ready.connect(attach,CONNECT_ONE_SHOT)

static func icon(parent: Node, art: Texture2D, pixels: Vector2 = Vector2(28,28)) -> TextureRect:
	var result := TextureRect.new()
	result.texture = art
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = pixels
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result

static func theme() -> Theme:
	var result := Theme.new()
	result.default_font = Type.BODY
	result.default_font_size = 16
	for type in ["Label","Button","OptionButton","CheckBox","TabBar","TabContainer","PopupMenu"]:
		for color in ["font_color","font_hover_color","font_hovered_color","font_pressed_color","font_hover_pressed_color","font_selected_color","font_unselected_color","font_focus_color"]: result.set_color(color,type,INK)
	result.set_stylebox("panel","TabContainer",StyleBoxEmpty.new())
	for state in ["tab_selected","tab_unselected","tab_hovered","tab_disabled"]:
		var box := style("button")
		box.modulate_color = Color("#f4d8cc") if state == "tab_selected" else Color.WHITE
		box.content_margin_left = 24
		box.content_margin_right = 24
		box.content_margin_top = 12
		box.content_margin_bottom = 12
		result.set_stylebox(state,"TabBar",box)
		result.set_stylebox(state,"TabContainer",box)
	result.set_stylebox("panel","PopupMenu",style("panel",1,16))
	result.set_stylebox("hover","PopupMenu",style("button"))
	return result

static func help(parent: Node, title: String, body: String) -> void:
	var old := parent.get_node_or_null("Information")
	if old != null: old.queue_free()
	var dialog = load("res://ui_help.gd").new()
	dialog.heading = title
	dialog.body = body
	parent.add_child(dialog)

static func help_button(parent: Control, title: String, body: String) -> Button:
	var control := Button.new()
	control.text = title
	control.custom_minimum_size.y = 44
	Type.bind(control,14,Type.BOLD)
	parent.add_child(control)
	button(control)
	_bind(control,func(): control.custom_minimum_size.y=44*Type.units(control,1))
	control.pressed.connect(func(): help(parent,title,body))
	return control
