extends Control

const BASE_SIZE := Vector2(92.0, 11.0)
const TRACK := Color("#32262a")
const EMPTY := Color("#705459")
const FULL := Color("#f87b6c")
const LOW := Color("#ffb76b")

var health_ratio := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_view_scale(1.0)


func place(at: Vector2, ratio: float) -> void:
	position = (at - size * Vector2(0.5, 1.0)).round()
	var visible_area := get_viewport().get_visible_rect()
	visible = visible_area.encloses(get_rect())
	if not is_equal_approx(health_ratio, ratio):
		health_ratio = clampf(ratio, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	var border := maxf(1.0, roundf(size.y * 0.18))
	draw_rect(Rect2(Vector2.ZERO, size), TRACK)
	var inside := size - Vector2.ONE * border * 2.0
	var inset := Vector2.ONE * border
	draw_rect(Rect2(inset, inside), EMPTY)
	var fill_width := inside.x * health_ratio
	if fill_width > 0.0:
		draw_rect(Rect2(inset, Vector2(fill_width, inside.y)), LOW.lerp(FULL, smoothstep(0.12, 0.50, health_ratio)))


func set_view_scale(ratio: float) -> void:
	size = (BASE_SIZE * ratio).round().max(Vector2(8.0, 2.0))
	queue_redraw()
