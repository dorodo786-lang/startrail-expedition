extends Node3D
## Shallow flowing creek and an arched timber crossing on the chapel lane.
const Bridge := preload("res://village_bridge.gd")
const Layout := preload("res://village_layout.gd")

var ground_material: ShaderMaterial

func _ready() -> void:
	name = "ChapelCreek"
	var water := ShaderMaterial.new()
	water.shader = preload("res://village_creek.gdshader")
	water.set_shader_parameter("terrain_atlas", load("res://assets/village/terrain/bright-terrain-atlas.png"))
	var shape := PlaneMesh.new()
	shape.size = Vector2(8,100)
	_mesh("FlowingWater",shape,Vector3(45,-.20,20),water)
	# Share the lawn/path paint right up to the rim; only the geometry slopes.
	var bank: ShaderMaterial = ground_material.duplicate()
	bank.set_shader_parameter("creek_bank_surface", true)
	var stones := [_bank_material(true, Color("#fff3db")), _bank_material(true, Color("#e3edf8")), _bank_material(true, Color("#f2e9fb"))]
	var rng := RandomNumberGenerator.new()
	rng.seed = 141126
	for side: float in [-1.0, 1.0]:
		var strip := ImmediateMesh.new()
		strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 401:
			# Matches terrain_creek_center()'s piecewise curve in the shaders.
			var z := float(i) * 0.25 - 30.0
			var x := 45.0 + .65 * sin((z - 2.5) * .13)
			strip.surface_set_normal(Vector3.UP)
			var waterline := 2.18 + .10 * sin(z * 1.3 + side * 2.0) + .04 * sin(z * 3.1)
			var wet_edge := Vector3(x + side * waterline, -.22, z)
			var lawn_edge := Vector3(x + side * Layout.CREEK_HALF_WIDTH, .10, z)
			# Opposite banks need opposite winding to both face up.
			strip.surface_add_vertex(wet_edge if side > 0.0 else lawn_edge)
			strip.surface_add_vertex(lawn_edge if side > 0.0 else wet_edge)
		strip.surface_end()
		_mesh("MossyBank", strip, Vector3.ZERO, bank)
		var z := -29.0 + rng.randf_range(0.0, 1.8)
		while z < 69.0:
			# Small irregular groups alternate with open planted shoreline.
			var x := 45.0 + .65 * sin((z - 2.5) * .13) + side * rng.randf_range(2.83, 3.12)
			if z < -.1 or z > 5.1:
				var stone := SphereMesh.new()
				stone.radial_segments = 12
				stone.rings = 6
				stone.radius = rng.randf_range(.22, .43)
				stone.height = rng.randf_range(.25, .45)
				var pebble := _mesh("BankStone", stone, Vector3(x, .06, z), stones[rng.randi_range(0, 2)])
				pebble.scale = Vector3(rng.randf_range(.85, 1.4), 1.0, rng.randf_range(.85, 1.6))
				pebble.rotation.y = rng.randf_range(-PI, PI)
			z += rng.randf_range(1.4, 3.5)
	var bridge := Bridge.new()
	bridge.name = "ChapelBridge"
	add_child(bridge)

func _bank_material(rock: bool, tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://village_bank.gdshader")
	var atlas := "bright-terrain-atlas.png" if rock else "short-grass-atlas.png"
	material.set_shader_parameter("terrain_atlas", load("res://assets/village/terrain/" + atlas))
	material.set_shader_parameter("rock", rock)
	material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	return material

func _mesh(title: String, shape: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = shape
	node.position = at
	node.material_override = material
	add_child(node)
	return node

