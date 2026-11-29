extends RefCounted
## Purpose-made standalone PNGs, displayed whole with their original transparency.
const IDS := ["bakery", "tearoom", "inn", "restaurant", "yakitori-stall", "fruit-stall", "drink-stall", "snack-stall", "workshop", "flower-shop", "garden", "bathhouse", "forest-gate"]
# Stall counters now sit around the party's waist, with canopy clearance above heads.
const WIDTHS := [7.2, 6.6, 8.4, 7.6, 4.9, 4.9, 4.9, 4.9, 7.8, 6.8, 6.0, 8.8, 5.0]
const DEPTH := [2.6, 2.6, 3.0, 2.6, 1.75, 1.75, 1.75, 1.75, 3.0, 2.6, 2.4, 3.0, 0.0]
const ENTRANCE_U := [0.50, 0.60, 0.50, 0.43, 0.50, 0.50, 0.50, 0.50, 0.50, 0.37, 0.66, 0.50, 0.50]
static var _metrics: Dictionary = {}

static func path(index: int) -> String:
	return "res://assets/village/courtyard/%s.png" % IDS[index]

static func bounds(index: int) -> Rect2:
	if _metrics.is_empty():
		_metrics = JSON.parse_string(FileAccess.get_file_as_string("res://assets/village/courtyard/metrics.json"))
	var rect: Array = _metrics[IDS[index]]["visible_rect"]
	return Rect2(rect[0], rect[1], rect[2], rect[3])

static func height(index: int) -> float:
	var rect := bounds(index)
	return rect.size.y * WIDTHS[index] / rect.size.x

static func center_offset(index: int) -> float:
	var rect := bounds(index)
	var dimensions: Array = _metrics[IDS[index]]["size"]
	return (rect.get_center().x-dimensions[0]*ENTRANCE_U[index])*WIDTHS[index]/rect.size.x
