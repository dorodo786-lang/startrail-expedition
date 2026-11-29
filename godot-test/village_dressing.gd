extends RefCounted
## Shared visual placement and collision for the market, lawns and boundary planting.
const ROOT := "res://assets/village/courtyard/decor/"
const SOUTH_ROOT := "res://assets/village/south/"
const PLANTING_ROOT := "res://assets/village/planting/"
const WALK_THROUGH_PLANTS := ["cottage-flower-border", "round-garden-shrub", "flowerbed", "hedge"]
const PLANTS := ["cottage-flower-border", "round-garden-shrub"]
static var _metrics: Dictionary = {}
static var _south_metrics: Dictionary = {}
static var _planting_metrics: Dictionary = {}

static func metrics(id: String) -> Dictionary:
	if id in PLANTS:
		if _planting_metrics.is_empty():
			_planting_metrics = JSON.parse_string(FileAccess.get_file_as_string(PLANTING_ROOT+"metrics.json"))
		return _planting_metrics[id]
	if id.begins_with("boundary-"):
		if _south_metrics.is_empty():
			_south_metrics = JSON.parse_string(FileAccess.get_file_as_string(SOUTH_ROOT+"metrics.json"))
		return _south_metrics[id]
	if _metrics.is_empty():
		_metrics = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"metrics.json"))
	return _metrics[id]

static func asset_path(id: String) -> String:
	if id in PLANTS:
		return PLANTING_ROOT+id+".png"
	return (SOUTH_ROOT if id.begins_with("boundary-") else ROOT)+id+".png"

static func garden_beds() -> Array[Vector4]:
	# Center X/Z and ellipse radii, shared with the ground material.
	var beds: Array[Vector4] = []
	for x in [-32.0,-21.5,-11.8,11.8,21.5,32.0]:
		beds.append(Vector4(x,-1.4,2.1,1.35))
	for x in [-7.9,7.9]:
		beds.append(Vector4(x,12.2,2.2,1.15))
	for x in [-3.2,3.2]:
		beds.append(Vector4(x,-1.7,1.45,1.15))
	for x in [-5.9,5.9]:
		beds.append(Vector4(x,6.0,1.4,1.8))
	for x in [57.8,74.2]:
		beds.append(Vector4(x,2.3,1.8,2.0))
		beds.append(Vector4(x,12.3,1.8,1.25))
	return beds

static func _garden_planting() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	# Taller foliage behind flowers; keep the central commons and entrances open.
	for x in [-32.0,-21.5,-11.8,11.8,21.5,32.0]:
		result.append({"id":"round-garden-shrub", "at":Vector2(x-.35,-1.75), "width":2.5, "depth":0.75})
		result.append({"id":"cottage-flower-border", "at":Vector2(x+.25,-0.45), "width":3.1, "depth":0.6})
	for x in [-7.9,7.9]:
		result.append({"id":"round-garden-shrub", "at":Vector2(x,11.8), "width":2.3, "depth":0.65})
		result.append({"id":"cottage-flower-border", "at":Vector2(x,12.9), "width":3.8, "depth":0.55})
	for x in [-3.2,3.2]:
		result.append({"id":"round-garden-shrub", "at":Vector2(x,-2.0), "width":1.9, "depth":0.7})
		result.append({"id":"cottage-flower-border", "at":Vector2(x,-0.8), "width":2.5, "depth":0.6})
	for x in [-5.9,5.9]:
		result.append({"id":"round-garden-shrub", "at":Vector2(x,5.5), "width":1.9, "depth":0.7})
		result.append({"id":"cottage-flower-border", "at":Vector2(x,7.0), "width":2.5, "depth":0.6})
	# A low planted ribbon softens the inside of the southern stone wall.
	for x in [-29.0,-24.0,-18.0,-12.5,12.5,18.0,24.0,29.0]:
		result.append({"id":"cottage-flower-border", "at":Vector2(x,12.6), "width":3.8, "depth":0.55})
	for x in [57.8,74.2]:
		result.append({"id":"round-garden-shrub", "at":Vector2(x,1.3), "width":2.7, "depth":0.8})
		result.append({"id":"cottage-flower-border", "at":Vector2(x,3.2), "width":2.9, "depth":0.6})
		result.append({"id":"cottage-flower-border", "at":Vector2(x,12.9), "width":3.2, "depth":0.6})
	for x in [39.5,50.5]:
		result.append({"id":"cottage-flower-border", "at":Vector2(x,-.9), "width":2.7, "depth":0.55})
	return result

static func placements() -> Array[Dictionary]:
	var result: Array[Dictionary] = _garden_planting()
	# One east-west street connects the two compact facility rows.
	for x in [-32.8,-21.5,-11.8,11.8,21.5,32.8]:
		result.append({"id":"lamppost", "at":Vector2(x,2.5), "width":1.0, "depth":0.35, "light":true})
	for x in [-5.3,5.3]:
		result.append({"id":"bench", "at":Vector2(x,10.8), "width":2.5, "depth":0.7})
	for x in [-32.0,32.0]:
		for z in [-7.5,10.5]:
			result.append({"id":"flowerbed", "at":Vector2(x,z), "width":2.0, "depth":0.7})
	for x in [-19.2,19.2]:
		result.append({"id":"provisions", "at":Vector2(x,7.1), "width":1.2, "depth":0.6})
	for x in [-22.0,22.0]:
		result.append({"id":"hedge", "at":Vector2(x,12.3), "width":3.0, "depth":0.7})
	for x in [-2.8,2.8]:
		result.append({"id":"lamppost", "at":Vector2(x,-10.4), "width":0.95, "depth":0.35, "light":true})
	# A short forest lane separates the chapel court from the town's east edge.
	for x in [39.0,51.0]:
		for z in [-0.8,5.8]:
			result.append({"id":"lamppost", "at":Vector2(x,z), "width":0.95, "depth":0.35, "light":true})
	result.append({"id":"signpost", "at":Vector2(33.1,5.8), "width":1.1, "depth":0.3})
	for x in [57.0,75.0]:
		result.append({"id":"lamppost", "at":Vector2(x,6), "width":1.1, "depth":0.35, "light":true})
		for z in [0.0,11.5]:
			result.append({"id":"flowerbed", "at":Vector2(x,z), "width":2.3, "depth":0.7})
	for x in [61.0,71.0]:
		result.append({"id":"bench", "at":Vector2(x,11.8), "width":2.5, "depth":0.7})
	# Keep trees outside the new horizontal boundary and away from the east passage.
	for row in 2:
		for i in 12:
			result.append({"id":"boundary-oak" if (i+row)%2==0 else "boundary-birch", "at":Vector2(-42+i*11+row*3,-19-row*5), "width":9.0+row, "depth":0.0})
	for row in 3:
		for i in 4:
			result.append({"id":"boundary-oak" if (i+row)%2==0 else "boundary-birch", "at":Vector2(-48-row*11,-20+i*15), "width":10.0+row, "depth":0.0})
	for x in [39.5,51.0,55.0]:
		result.append({"id":"boundary-birch", "at":Vector2(x,-10.0), "width":7.0, "depth":0.0})
	for z in [-20.0,-4.0,12.0,28.0]:
		result.append({"id":"boundary-oak", "at":Vector2(91,z), "width":10.0, "depth":0.0})
	for i in 12:
		result.append({"id":"boundary-oak" if i%2==0 else "boundary-birch", "at":Vector2(-42+i*12,42), "width":10.0, "depth":0.0})
	return result

static func obstacles() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for prop in placements():
		if prop.depth <= 0.0 or prop.id in WALK_THROUGH_PLANTS:
			continue
		var at: Vector2 = prop.at
		var width: float = prop.width * (0.35 if prop.id in ["lamppost", "signpost"] else 0.85)
		result.append(Rect2(at.x-width*0.5, at.y-prop.depth, width, prop.depth+0.15))
	return result
