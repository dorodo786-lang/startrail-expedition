extends RefCounted
## Sizes are final viewport pixels, independent of the 1080x1920 design canvas.

const BODY := preload("res://assets/fonts/NanumGothic-Regular.ttf")
const BOLD := preload("res://assets/fonts/NanumGothic-Bold.ttf")
const BODY_PX := 16.0
const SMALL_PX := 14.0
const TITLE_PX := 18.0
const SERVICE_TITLE_PX := 12.0
const SERVICE_CURRENCY_PX := 10.0
const CURRENCY_PX := 13.0
const HEADING_PX := 22.0
const NUMBER_PX := 13.0
static var _font_cache: Dictionary = {}

static func screen_scale(control: CanvasItem) -> float:
	if not control.is_inside_tree():
		return 1.0
	return maxf(.01, (control.get_viewport().get_screen_transform() * control.get_global_transform_with_canvas()).get_scale().y)

static func units(control: CanvasItem, pixels: float) -> float:
	return pixels / screen_scale(control)

static func bind(control: Control, pixels: float = BODY_PX, font: Font = BODY) -> void:
	control.set_meta("ui_text_px", pixels)
	control.set_meta("ui_font_source", font)
	control.add_theme_font_override("font", font)
	control.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Font resources own their sampling policy; node scale is used for sizing only.
	control.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_DISABLED
	# Connect only while this control is alive; dynamic event dialogue is recreated.
	var attach := func() -> void:
		var viewport := control.get_viewport()
		var resize := func() -> void: refresh.call_deferred(control)
		viewport.size_changed.connect(resize)
		control.tree_exiting.connect(func() -> void:
			if viewport.size_changed.is_connected(resize):
				viewport.size_changed.disconnect(resize)
		, CONNECT_ONE_SHOT)
		refresh.call_deferred(control)
	if control.is_inside_tree():
		attach.call()
	else:
		control.ready.connect(attach, CONNECT_ONE_SHOT)

static func refresh(control: Control) -> void:
	if not is_instance_valid(control) or not control.is_inside_tree() or not control.has_meta("ui_text_px"):
		return
	var factor := screen_scale(control)
	var point := maxi(1, ceili(float(control.get_meta("ui_text_px")) / factor))
	var source: Font = control.get_meta("ui_font_source")
	if source is FontFile:
		# Distance fields preserve the edges when fractional layout scales change.
		# Outlined labels retain bitmap rendering so small counters keep solid fills.
		var outlined := control.get_theme_constant("outline_size") > 0
		var sampling := ceilf(factor * 3.0 * 64.0) / 64.0
		var key := "%s:%s" % [source.resource_path, "outline:%.4f" % sampling if outlined else "msdf"]
		if not _font_cache.has(key):
			# Bound resize-history memory; live labels retain any font they still use.
			if _font_cache.size() >= 24:
				_font_cache.erase(_font_cache.keys()[0])
			var raster := source.duplicate() as FontFile
			raster.multichannel_signed_distance_field = not outlined
			raster.msdf_size = 96
			raster.oversampling = sampling if outlined else 0.0
			_font_cache[key] = raster
		if control.get_theme_font("font") != _font_cache[key]:
			control.add_theme_font_override("font", _font_cache[key])
	if control.get_theme_font_size("font_size") != point:
		control.add_theme_font_size_override("font_size", point)

static func refresh_tree(parent: Node) -> void:
	if parent is Control:
		refresh(parent)
	for child in parent.get_children():
		refresh_tree(child)

static func set_pixels(control: Control, pixels: float) -> void:
	control.set_meta("ui_text_px", pixels)
	refresh(control)

static func tooltip(control: Control, text: String) -> void:
	# Embedded native tooltip windows can shrink text in stretched viewports.
	# A shared canvas tooltip uses the same measured-pixel policy as other UI.
	control.tooltip_text = ""
	control.set_meta("ui_tooltip_text", text)
	if control.has_meta("ui_tooltip_bound"):
		return
	control.set_meta("ui_tooltip_bound", true)
	if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		control.mouse_filter = Control.MOUSE_FILTER_PASS
	var attach := func() -> void:
		if not is_instance_valid(control) or not control.is_inside_tree():
			return
		var viewport := control.get_viewport()
		var overlay := viewport.get_node_or_null("ReadableTooltips")
		if overlay == null:
			overlay = load("res://ui_tooltip.gd").new()
			overlay.name = "ReadableTooltips"
			viewport.add_child(overlay)
		control.mouse_entered.connect(overlay.schedule.bind(control))
		control.mouse_exited.connect(overlay.dismiss.bind(control))
		control.tree_exiting.connect(overlay.dismiss.bind(control))
	if control.is_inside_tree():
		attach.call_deferred()
	else:
		control.ready.connect(attach, CONNECT_ONE_SHOT | CONNECT_DEFERRED)

static func from_design(point: int) -> float:
	if point >= 42:
		return HEADING_PX
	if point >= 34:
		return TITLE_PX
	if point >= 29:
		return BODY_PX
	return SMALL_PX

static func amount(value: int) -> String:
	if value < 10000:
		return str(value)
	for pair in [[1000000000000.0,"T"],[1000000000.0,"B"],[1000000.0,"M"],[1000.0,"K"]]:
		# Promote rounded 1000K to 1.0M instead of widening a small HUD slot.
		if value >= pair[0] * .9995:
			var number := float(value) / float(pair[0])
			return ("%.1f" % number if number < 10 else "%.0f" % number) + str(pair[1])
	return str(value)
