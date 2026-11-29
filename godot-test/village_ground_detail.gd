extends Node3D
## Non-colliding painted accents, grouped by place rather than scattered uniformly.
const ATLAS := preload("res://assets/village/terrain/riverbank-clusters.png")
const SHADER := preload("res://village_ground_detail.gdshader")
var materials: Array[ShaderMaterial] = []

func _ready() -> void:
	name = "PaintedGroundDetails"
	for i in 8:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("clusters", ATLAS)
		mat.set_shader_parameter("quadrant", Vector2(i % 2, (i % 4) >> 1))
		mat.set_shader_parameter("flipped", i >= 4)
		materials.append(mat)
	# Low lawn pockets: white/pink in the west, yellow clover around the garden.
	for patch: Vector4 in [Vector4(-30, 5.8, 1.5, 1), Vector4(-23, 6.0, 1.1, 0), Vector4(-21, 11.7, 1.6, 5), Vector4(-14, 11.6, 1.2, 1), Vector4(-7, -1.3, 1.4, 2), Vector4(13, 5.4, 1.3, 3), Vector4(19, 11.9, 1.7, 7), Vector4(29, 11.2, 1.8, 3), Vector4(32, 6.2, 1.3, 5), Vector4(58, 9.1, 1.5, 0), Vector4(74, 9.0, 1.7, 6)]:
		_cluster(Vector2(patch.x, patch.y), patch.z, int(patch.w))
	# Asymmetric banks: flowers/clover west, mossy boulders and fern fans east.
	var rng := RandomNumberGenerator.new()
	rng.seed = 141127
	for side: float in [-1.0, 1.0]:
		var z := -23.0 + rng.randf_range(0.0, 2.0)
		var index := 0
		while z < 39.0:
			if z < -1.3 or z > 6.4:
				var x := 45.0 + .65 * sin((z - 2.5) * .13)
				x += side * rng.randf_range(2.85, 3.55)
				var frame: int = [0, 1, 3, 5, 7][index % 5] if side < 0 else [2, 6, 1, 0][index % 4]
				_cluster(Vector2(x, z), rng.randf_range(1.45, 2.65), frame)
				index += 1
			z += rng.randf_range(2.4, 4.0)
	# Wider, sparse tufts make the approach lawn different from either waterline.
	for patch: Vector4 in [Vector4(37.5, 8.3, 2.0, 3), Vector4(39.0, 13.1, 2.6, 5), Vector4(36.1, 18.5, 2.1, 7), Vector4(52.9, 7.6, 1.8, 2), Vector4(51.4, 14.8, 2.3, 6), Vector4(54.0, 20.0, 1.9, 1)]:
		_cluster(Vector2(patch.x, patch.y), patch.z, int(patch.w))

func _cluster(at: Vector2, width: float, frame: int) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, width)
	var node := MeshInstance3D.new()
	node.name = "MeadowCluster"
	node.mesh = quad
	node.material_override = materials[frame]
	node.position = Vector3(at.x, .10 + width * .40, at.y)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
