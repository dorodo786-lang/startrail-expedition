extends Node3D
## Painted timber crossing. Walking bounds and deck height belong to Layout.
const Layout := preload("res://village_layout.gd")
const WOOD_SHADER := preload("res://village_bridge.gdshader")
const WOOD := preload("res://assets/village/bridge/honey-oak.png")
const START := 40.8
const SPAN := 8.4
const CENTER_Z := 2.5

var _mesh_cache: Dictionary = {}

func _ready() -> void:
	name = "ChapelBridge"
	var oak := _wood(Color("#f7e6cc"))
	var post_oak := _wood(Color("#bba68b"))
	var edge_oak := _wood(Color("#d3bb9b"))
	var deck_tints := [Color("#f0dfc6"), Color("#f8e9d3"), Color("#ebd9bf"), Color("#f4e4ce")]
	var deck_materials: Array[ShaderMaterial] = []
	for tint in deck_tints:
		deck_materials.append(_wood(tint))
	var rng := RandomNumberGenerator.new()
	rng.seed = 141145
	for i in 28:
		var x := START + (i + 0.5) * SPAN / 28.0
		var at := Vector3(x, _height(x) - 0.075, CENTER_Z)
		# Local X follows the grain, across the creek's direction of travel.
		var plank := _part("DeckPlank", _beam(4.10, 0.15, 0.289, 0.016, i * 0.173), at, deck_materials[rng.randi_range(0, 3)])
		plank.basis = Basis(Vector3.BACK, _slope(x)) * Basis(Vector3.UP, -PI / 2.0)
	var bolt_transforms: Array[Transform3D] = []
	var band_transforms: Array[Transform3D] = []
	for z: float in [0.43, 4.57]:
		# Unbroken swept rails avoid the old square segments and striped fascia.
		_part("LowerRail", _arched_beam(0.12, 0.14, 0.019, 0.40), Vector3(0, 0, z), oak)
		_part("HandRail", _arched_beam(0.15, 0.20, 0.032, 0.79), Vector3(0, 0, z), oak)
		_part("ArchedStringer", _arched_beam(0.26, 0.20, 0.028, -0.13), Vector3(0, 0, z), edge_oak)
		for i in 8:
			var x := START + i * 1.2
			var height := _height(x)
			var post := _part("RailPost", _beam(1.03, 0.23, 0.23, 0.022), Vector3(x, height + 0.395, z), post_oak)
			post.rotation.z = PI / 2.0
			var cap := _part("PostCap", _beam(0.12, 0.32, 0.32, 0.027), Vector3(x, height + 0.96, z), oak)
			cap.rotation.z = PI / 2.0
			# Modest iron collars and round fasteners at real rail joins.
			band_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, height + 0.06, z)))
			for rise: float in [0.40, 0.79]:
				for side: float in [-1.0, 1.0]:
					bolt_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, height + rise, z + side * 0.122)))
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#645e50")
	iron.roughness = 0.74
	iron.metallic = 0.25
	var bolt := SphereMesh.new()
	bolt.radius = 0.033
	bolt.height = 0.066
	bolt.radial_segments = 8
	bolt.rings = 4
	_instances("RailFasteners", bolt, bolt_transforms, iron)
	_instances("PostCollars", _beam(0.252, 0.065, 0.252, 0.012), band_transforms, iron)
	_mesh_cache.clear()

func _height(x: float) -> float:
	return Layout.walk_height(Vector2(x, CENTER_Z))

func _slope(x: float) -> float:
	return atan(0.48 * PI / SPAN * cos((x - START) / SPAN * PI))

func _wood(tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WOOD_SHADER
	material.set_shader_parameter("timber_art", WOOD)
	material.set_shader_parameter("timber_tint", tint)
	return material

func _part(title: String, shape: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = shape
	node.position = at
	node.material_override = material
	add_child(node)
	return node

func _instances(title: String, shape: Mesh, transforms: Array[Transform3D], material: Material) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = batch
	node.material_override = material
	add_child(node)

func _section(height: float, depth: float, bevel: float) -> Array[Vector2]:
	var h := height * 0.5
	var d := depth * 0.5
	return [Vector2(h - bevel, -d), Vector2(h, -d + bevel), Vector2(h, d - bevel), Vector2(h - bevel, d), Vector2(-h + bevel, d), Vector2(-h, d - bevel), Vector2(-h, -d + bevel), Vector2(-h + bevel, -d)]

func _beam(length: float, height: float, depth: float, bevel: float, offset: float = 0.0) -> ArrayMesh:
	var key := str([length, height, depth, bevel, offset])
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section := _section(height, depth, bevel)
	var tip := _section(height - bevel, depth - bevel, bevel * 0.5)
	var rings: Array[Array] = []
	var ends := [-length * 0.5, -length * 0.5 + bevel, length * 0.5 - bevel, length * 0.5]
	for ring in 4:
		var points: Array[Vector3] = []
		var outline: Array[Vector2] = tip if ring == 0 or ring == 3 else section
		for p in outline:
			points.append(Vector3(ends[ring], p.x, p.y))
		rings.append(points)
	for ring in 3:
		_join_rings(surface, rings[ring], rings[ring + 1], ends[ring] / 2.4, ends[ring + 1] / 2.4, offset)
	_end_cap(surface, rings[0], Vector3.LEFT, offset)
	_end_cap(surface, rings[3], Vector3.RIGHT, offset)
	var mesh := surface.commit()
	_mesh_cache[key] = mesh
	return mesh

func _arched_beam(height: float, depth: float, bevel: float, rise: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section := _section(height, depth, bevel)
	var previous: Array[Vector3] = []
	for i in 57:
		var x := START + SPAN * float(i) / 56.0
		var points: Array[Vector3] = []
		for p in section:
			points.append(Vector3(x, _height(x) + rise + p.x, p.y))
		if i == 0:
			_end_cap(surface, points, Vector3.LEFT, 0.0)
		else:
			_join_rings(surface, previous, points, (x - START - SPAN / 56.0) / 2.4, (x - START) / 2.4, 0.0)
		if i == 56:
			_end_cap(surface, points, Vector3.RIGHT, 0.0)
		previous = points
	return surface.commit()

func _join_rings(surface: SurfaceTool, left: Array, right: Array, u0: float, u1: float, offset: float) -> void:
	var perimeter := offset
	var center := Vector3.ZERO
	for p: Vector3 in left:
		center += p / 8.0
	for i in 8:
		var next := (i + 1) % 8
		var width: float = left[i].distance_to(left[next]) / 0.65
		var points := [left[i], right[i], right[next], left[next]]
		var outward: Vector3 = (left[i] + left[next]) * 0.5 - center
		var uv := [Vector2(u0, perimeter), Vector2(u1, perimeter), Vector2(u1, perimeter + width), Vector2(u0, perimeter + width)]
		_triangle(surface, points[0], points[1], points[2], uv[0], uv[1], uv[2], outward)
		_triangle(surface, points[0], points[2], points[3], uv[0], uv[2], uv[3], outward)
		perimeter += width

func _end_cap(surface: SurfaceTool, ring: Array, outward: Vector3, offset: float) -> void:
	var center := Vector3.ZERO
	for p: Vector3 in ring:
		center += p / 8.0
	for i in 8:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 8]
		_triangle(surface, center, a, b, Vector2(0.5, offset), Vector2(a.y - center.y + 0.5, a.z + offset), Vector2(b.y - center.y + 0.5, b.z + offset), outward)

func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uv_a: Vector2, uv_b: Vector2, uv_c: Vector2, outward: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var points := [a, b, c]
	var uv := [uv_a, uv_b, uv_c]
	# Godot front faces use clockwise winding; normals still point outwards.
	if normal.dot(outward) > 0.0:
		points = [a, c, b]
		uv = [uv_a, uv_c, uv_b]
	else:
		normal = -normal
	for i in 3:
		surface.set_normal(normal)
		surface.set_uv(uv[i])
		surface.add_vertex(points[i])
