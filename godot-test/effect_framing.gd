extends RefCounted

const EDGE_MARGIN := 0.022


static func fit_billboard(camera: Camera3D, at: Vector3, diameter: float) -> Vector3:
	if camera == null or camera.is_position_behind(at):
		return at
	var area := camera.get_viewport().get_visible_rect()
	if not area.has_area():
		return at
	var center := camera.unproject_position(at)
	var camera_transform := camera.get_camera_transform()
	var radius := diameter * 0.5
	var right_edge := camera.unproject_position(at + camera_transform.basis.x * radius)
	var top_edge := camera.unproject_position(at + camera_transform.basis.y * radius)
	var pixel_radius := Vector2(absf(right_edge.x - center.x), absf(top_edge.y - center.y))
	var padding := minf(area.size.x, area.size.y) * EDGE_MARGIN
	var inset := (pixel_radius + Vector2.ONE * padding).min(area.size * 0.5)
	var safe_center := center.clamp(area.position + inset, area.end - inset)
	if safe_center.is_equal_approx(center):
		return at
	var depth := -(camera_transform.affine_inverse() * at).z
	return camera.project_position(safe_center, depth)
