extends RefCounted
## Whole painted facade with gentle light and silhouette shadows; no guessed roof mesh.
const LIGHTING := preload("res://village_relief.gdshader")
const SHADOW := preload("res://village_relief_shadow.gdshader")

static func apply_to(board: MeshInstance3D, id: String) -> void:
	if id in ["garden", "forest-gate"]:
		return
	var texture: Texture2D = board.material_override.get_shader_parameter("illustration")
	var material := ShaderMaterial.new()
	material.shader = LIGHTING
	material.set_shader_parameter("illustration",texture)
	board.material_override = material
	board.set_meta("painted_building",true)
	add_silhouette_shadow(board, texture)

static func add_silhouette_shadow(board: MeshInstance3D, texture: Texture2D) -> void:
	var shadow_material := ShaderMaterial.new()
	shadow_material.shader = SHADOW
	shadow_material.set_shader_parameter("illustration",texture)
	var shadow := MeshInstance3D.new()
	shadow.name = "PaintedSilhouetteShadow"
	shadow.mesh = board.mesh
	shadow.material_override = shadow_material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	board.add_child(shadow)

static func set_visibility(board: MeshInstance3D, opacity: float) -> void:
	(board.material_override as ShaderMaterial).set_shader_parameter("visibility",opacity)
	board.get_node("PaintedSilhouetteShadow").visible = opacity>.45
