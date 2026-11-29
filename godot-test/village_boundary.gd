extends Node3D
## Low masonry follows the town boundary, with a north exit and an east chapel connection.
const SHADER := preload("res://village_boundary_wall.gdshader")
const TEXTURE_PATH := "res://assets/village/boundary/stone-wall-tile.png"
const SIDE_X := 35.4
const NORTH_Z := -10.5
const SOUTH_Z := 14.4
const NORTH_GATE := 2.1
const EAST_GATE_Z := 2.5
const EAST_GATE_HALF := 3.4
const THICKNESS := 0.6
const WALL_HEIGHT := 1.15
const PILLAR_WIDTH := 0.75

static func _vertical(x: float, start: float, finish: float) -> Rect2:
	return Rect2(x-THICKNESS*.5,start,THICKNESS,finish-start)

static func _horizontal(start: float, finish: float, z: float) -> Rect2:
	return Rect2(start,z-THICKNESS*.5,finish-start,THICKNESS)

static func runs() -> Array[Rect2]:
	var upper := EAST_GATE_Z-EAST_GATE_HALF
	var lower := EAST_GATE_Z+EAST_GATE_HALF
	return [
		_vertical(-SIDE_X,NORTH_Z,SOUTH_Z),
		_vertical(SIDE_X,NORTH_Z,upper),
		_vertical(SIDE_X,lower,SOUTH_Z),
		_horizontal(-SIDE_X,-NORTH_GATE,NORTH_Z),
		_horizontal(NORTH_GATE,SIDE_X,NORTH_Z),
		_horizontal(-SIDE_X,SIDE_X,SOUTH_Z),
		# The chapel has its own walled court, entered from the west connector.
		_vertical(53.6,-7.4,upper),
		_vertical(53.6,lower,15.4),
		_vertical(78.4,-7.4,15.4),
		_horizontal(53.6,78.4,-7.4),
		_horizontal(53.6,78.4,15.4),
	]

static func pillars() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for rect in runs():
		var horizontal := rect.size.x>rect.size.y
		var direction := Vector2.RIGHT if horizontal else Vector2.DOWN
		var length := maxf(rect.size.x,rect.size.y)
		var start := rect.get_center()-direction*length*.5
		var sections := maxi(1,int(ceil(length/7.0)))
		for i in sections+1:
			var point := start+direction*length*float(i)/sections
			point = point.snapped(Vector2.ONE*.001)
			if not points.has(point):
				points.append(point)
	return points

static func footprints() -> Array[Rect2]:
	var result := runs()
	for at in pillars():
		result.append(Rect2(at-Vector2.ONE*PILLAR_WIDTH*0.5, Vector2.ONE*PILLAR_WIDTH))
	return result

func _ready() -> void:
	name = "TownStoneBoundary"
	var wall_material := ShaderMaterial.new()
	wall_material.shader = SHADER
	wall_material.set_shader_parameter("masonry", load(TEXTURE_PATH))
	var cap_material := wall_material.duplicate() as ShaderMaterial
	cap_material.set_shader_parameter("stone_tint", Color("#e9e4d7"))
	for rect in runs():
		var at := rect.get_center()
		_box("StoneWall", Vector3(rect.size.x,WALL_HEIGHT,rect.size.y), Vector3(at.x,0.10+WALL_HEIGHT*0.5,at.y), wall_material)
		_box("WallCoping", Vector3(rect.size.x+0.08,0.14,rect.size.y+0.08), Vector3(at.x,0.10+WALL_HEIGHT+0.07,at.y), cap_material)
	for at in pillars():
		_box("StonePier", Vector3(PILLAR_WIDTH,1.4,PILLAR_WIDTH), Vector3(at.x,0.8,at.y), wall_material)
		_box("PierCap", Vector3(0.86,0.16,0.86), Vector3(at.x,1.58,at.y), cap_material)

func _box(title: String, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
