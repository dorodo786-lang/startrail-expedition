extends Node3D

const Skills := preload("res://skills.gd")
const Rules := preload("res://skirmish.gd")
const EffectFraming := preload("res://effect_framing.gd")
const LightShader := preload("res://skill_light.gdshader")
const SurfaceShader := preload("res://skill_surface.gdshader")
const FlipbookShader := preload("res://skill_flipbook.gdshader")
const WispShader := preload("res://skill_wisp.gdshader")
const OutfitVFX := preload("res://outfit_vfx.gd")
const GOLD := Color("#ffbc5b")
const MINT := Color("#4effcb")
const SKY := Color("#83cfff")
const VIOLET := Color("#ae8cff")
const PINK := Color("#ff7db6")
const CREAM := Color("#fff3cf")
const FIELD_EFFECT_SCALE := 1.28
const FLIPBOOK_SCALE := 1.50
const BILLBOARD_BOUNDS := AABB(-Vector3.ONE * 0.72, Vector3.ONE * 1.44)
const WISP_BOUNDS := AABB(Vector3(-0.75, -3.4, -2.1), Vector3(1.5, 6.8, 4.2))
const PROJECTILE_COUNTS := [3, 4, 5, 6, 8]
const PROJECTILE_SIZES := [Vector2(2.65, 0.61), Vector2(2.50, 0.86), Vector2(2.65, 0.66),
	Vector2(3.38, 1.14), Vector2(3.82, 1.17)]
const PROJECTILE_COLORS := [VIOLET, SKY, VIOLET, GOLD, VIOLET]
const PROJECTILE_CURL := [0.16, 1.0, 0.65, 0.26, 0.48]
const PROJECTILE_FAN := [0.71, 0.98, 1.28, 2.05, 2.26]
const BASIC_COLORS := [GOLD, MINT, VIOLET, PINK]
const BASIC_SIZES := [Vector2.ZERO, Vector2(1.22, 0.43), Vector2(1.19, 0.36), Vector2(0.77, 0.47)]
const BASIC_ARCS := [0.0, 0.45, 0.33, 0.63]
const CONSTELLATION_COLORS := [Color("#b38aff"), Color("#709eff"), Color("#f5a6ff")]
const METEOR_COLORS := [Color("#ff8f34"), Color("#ffc45d"), Color("#ff7567")]
# Textures are indexed by Rules.Role.
const FLOW_MAPS := [
	preload("res://assets/vfx/flow_gold.png"),
	preload("res://assets/vfx/flow_mint.png"),
	preload("res://assets/vfx/flow_violet.png"),
	preload("res://assets/vfx/flow_rose.png"),
]
const FLIPBOOKS := [
	preload("res://assets/vfx/impact.png"),
	preload("res://assets/vfx/wind.png"),
	preload("res://assets/vfx/constellation.png"),
	preload("res://assets/vfx/bloom.png"),
]

var ribbon: ArrayMesh
var petal: ArrayMesh
var crescent: ArrayMesh
var veil: ArrayMesh
var beam: CylinderMesh
var projectile: Array[MeshInstance3D] = []
var flipbook_quad: QuadMesh
var outfit_vfx := OutfitVFX.new()
var outfit_tier := 0
var visual_scale := 1.0
var visual_outfit := "base"


func _ready() -> void:
	add_child(outfit_vfx)
	flipbook_quad = QuadMesh.new()
	flipbook_quad.size = Vector2.ONE
	ribbon = _ribbon()
	petal = _petal()
	veil = _veil()
	beam = CylinderMesh.new()
	beam.top_radius = 0.09
	beam.bottom_radius = 0.19
	beam.height = 1.0
	beam.radial_segments = 10
	crescent = _crescent()
	for i in PROJECTILE_COUNTS[Skills.ULTIMATE] + 6:
		var item := _wisp(Vector3.ZERO, VIOLET, 1.0, Rules.Role.MAGE)
		(item.material_override as ShaderMaterial).set_shader_parameter("projectile", true)
		item.hide()
		projectile.append(item)


func set_outfit(outfit: String) -> void:
	if visual_outfit == outfit: return
	clear()
	visual_outfit = outfit
	outfit_tier = OutfitVFX.tier_for(outfit)
	visual_scale = [1.0,1.08,1.17,1.30][outfit_tier]
	outfit_vfx.set_outfit(outfit)


func play_hit(role: int, at: Vector3) -> void:
	outfit_vfx.hit(role,at)


func play(role: int, index: int, origin: Vector3, aim: Vector3, recipients: Array[Vector3]) -> void:
	var forward := Vector3(aim.x - origin.x, 0.0, aim.z - origin.z).normalized()
	if forward.is_zero_approx():
		forward = Vector3.FORWARD
	outfit_vfx.cast(role,index,origin)
	if role != Rules.Role.MAGE:
		outfit_vfx.release(role,index,origin,aim,recipients)
		_tier_signature(role,index,origin,aim,forward)
	match role:
		Rules.Role.GUARD:
			_knight(index, origin, aim, forward)
		Rules.Role.BUFFER:
			_wind(index, origin, recipients)
		Rules.Role.MAGE:
			_cast_magic(index, origin, forward)
		Rules.Role.HEALER:
			_heal(index, origin, aim, recipients)


func play_basic(role: int, origin: Vector3, target: Callable, flight_time: float) -> void:
	outfit_vfx.basic(role,origin)
	if role == Rules.Role.GUARD:
		var aim: Vector3 = target.call()
		var forward := Vector3(aim.x - origin.x, 0.0, aim.z - origin.z).normalized()
		if forward.is_zero_approx():
			forward = Vector3.FORWARD
		var middle := origin.lerp(aim, 0.58) + Vector3.UP * 1.18
		_slash(middle, forward, -0.66, GOLD, 0.79, 0.24)
		if outfit_tier >= 2:
			_slash(middle+Vector3.UP*.17,forward,.68,CREAM,.72+outfit_tier*.1,.32)
		return
	var hand := origin + Vector3.UP * (2.10 if role == Rules.Role.MAGE else 1.70)
	var lanes := [0.0]
	if outfit_tier >= 2: lanes.append(1.0)
	if outfit_tier == 3: lanes.append(-1.0)
	for lane in lanes:
		var item := _wisp(hand, BASIC_COLORS[role].lerp(CREAM,absf(lane)*.35), 0.95, role)
		var material := item.material_override as ShaderMaterial
		material.set_shader_parameter("projectile", role != Rules.Role.HEALER)
		material.set_shader_parameter("curl", 0.84 if role == Rules.Role.BUFFER else 0.20)
		_advance_basic(0.0, item, role, hand, target,lane)
		var motion := item.create_tween()
		motion.tween_method(_advance_basic.bind(item, role, hand, target,lane), 0.0, 1.0, flight_time)
		motion.tween_callback(item.queue_free)


func _advance_basic(progress: float, item: MeshInstance3D, role: int, hand: Vector3, target: Callable, lane: float = 0.0) -> void:
	var aim: Vector3 = target.call() + Vector3.UP * 0.90
	var arc: float = BASIC_ARCS[role]
	var at := hand.lerp(aim, progress) + Vector3.UP * sin(progress * PI) * arc
	var travel := aim - hand + Vector3.UP * cos(progress * PI) * PI * arc
	var camera := get_viewport().get_camera_3d()
	var view := camera.get_camera_transform().basis if camera != null else Basis.IDENTITY
	var dimensions: Vector2 = BASIC_SIZES[role] * visual_scale * (1.0 if lane == 0.0 else .72)
	var size := lerpf(0.65, 1.0, smoothstep(0.0, 0.22, progress))
	item.position = at + view.z * 0.55 - travel.normalized() * dimensions.x * 0.17
	item.position += (view.y*cos(progress*TAU)+view.x*sin(progress*TAU)) * lane * sin(progress*PI) * .48
	item.scale = Vector3(dimensions.x * size, dimensions.y * size, 1.0)
	var material := item.material_override as ShaderMaterial
	var flutter := sin(progress * TAU) * 0.48 if role == Rules.Role.HEALER else 0.0
	material.set_shader_parameter("roll", atan2(travel.dot(view.y), travel.dot(view.x)) + flutter)
	material.set_shader_parameter("phase", progress * 1.35)


func magic_landed(index: int, aim: Vector3) -> void:
	outfit_vfx.release(Rules.Role.MAGE,index,aim,aim,[])
	_tier_signature(Rules.Role.MAGE,index,aim,aim,Vector3.FORWARD)
	var role := Rules.Role.GUARD if index == 3 else Rules.Role.MAGE
	if index < Skills.ULTIMATE:
		_flipbook(role, aim + Vector3.UP * 1.30, 2.85 if index == 3 else 2.55, 0.54)
	match index:
		0:
			_burst(aim + Vector3.UP * 1.15, VIOLET, 9, 1.15, 0.55, Rules.Role.MAGE)
			_pulse(aim + Vector3.UP * 0.38, VIOLET, 1.10, 0.43, Rules.Role.MAGE)
		1:
			for i in 3:
				_pulse(aim + Vector3.UP * (0.30 + 0.26 * i), SKY.lerp(VIOLET, i * 0.3), 1.70, 0.54 + i * 0.12, Rules.Role.MAGE)
		2:
			for i in 3:
				var at := aim + Vector3(cos(i * TAU / 3.0), 0, sin(i * TAU / 3.0)) * 0.9
				_column(at, VIOLET, 1.8, 0.29, 0.59, Rules.Role.MAGE)
				_burst(at + Vector3.UP * 0.65, SKY, 5, 1.05, 0.54, Rules.Role.MAGE)
		3:
			_burst(aim + Vector3.UP * 0.80, GOLD, 17, 2.6, 0.78, Rules.Role.GUARD)
			_pulse(aim + Vector3.UP * 0.31, Color("#ff885c"), 2.22, 0.65)
			_column(aim, Color("#ff976b"), 3.2, 0.72, 0.55)
		4:
			var center := aim + Vector3.UP * 1.35
			var side := _camera_right()
			_signature(Rules.Role.MAGE, center, 7.55, 0.94, 0.04)
			_signature(Rules.Role.MAGE, center + side * 1.72 + Vector3.UP * 0.92, 3.75, 0.76, 0.64, 0.68, 0.20)
			_signature(Rules.Role.MAGE, center - side * 1.57 - Vector3.UP * 0.40, 3.35, 0.72, -0.79, 0.65, 0.30)
			_pulse(aim + Vector3.UP * 0.45, VIOLET, 3.45, 1.07, Rules.Role.MAGE)
			_column(aim, VIOLET, 4.3, 1.43, 0.92, Rules.Role.MAGE)
			_burst(aim + Vector3.UP * 1.8, VIOLET, 18, 3.8, 1.09, Rules.Role.MAGE)


func show_projectile(index: int, origin: Vector3, aim: Vector3, ratio: float) -> void:
	var count: int = PROJECTILE_COUNTS[index] + outfit_tier * 2
	var color: Color = PROJECTILE_COLORS[index]
	var dimensions: Vector2 = PROJECTILE_SIZES[index] * visual_scale
	var role := Rules.Role.GUARD if index == 3 else Rules.Role.MAGE
	var camera := get_viewport().get_camera_3d()
	var view := camera.basis if camera != null else Basis.IDENTITY
	var travel_axis := aim - origin
	var screen_side := Vector2(-travel_axis.dot(view.y), travel_axis.dot(view.x)).normalized()
	if screen_side.y < 0.0:
		screen_side = -screen_side
	var side := view.x * screen_side.x + view.y * screen_side.y
	if side.is_zero_approx():
		side = view.y
	for i in projectile.size():
		var item := projectile[i]
		var delay := 0.30 * float(i) / float(count - 1)
		item.visible = i < count and ratio >= delay
		if not item.visible:
			continue
		var progress := clampf((ratio - delay) / (1.0 - delay), 0.0, 1.0)
		var lane := lerpf(-1.0, 1.0, float(i) / float(count - 1))
		var spread: Vector3 = side * lane * PROJECTILE_FAN[index] * (1.0+outfit_tier*.12)
		var at := _flight_point(index, origin, aim, progress, spread, i)
		var travel := _flight_point(index, origin, aim, progress + 0.035, spread, i) - at
		var flight_size := lerpf(0.57, 1.0, smoothstep(0.0, 0.23, progress))
		var length_scale := dimensions.x * flight_size * (0.89 + 0.11 * cos(float(i) * 2.4))
		var width_scale := dimensions.y * flight_size * (0.90 + 0.10 * sin(float(i) * 2.4))
		var center := at + view.z * 0.36 - travel.normalized() * length_scale * 0.25
		if absf(lane) >= 0.54:
			var fitted := EffectFraming.fit_billboard(camera, center, length_scale * 0.70)
			var correction := smoothstep(0.04, 0.24, progress) * (1.0 - smoothstep(0.78, 1.0, progress))
			center = center.lerp(fitted, correction)
		item.position = center
		item.scale = Vector3(length_scale, width_scale, 1.0)
		var material := item.material_override as ShaderMaterial
		var tone := color.lerp(CREAM, 0.09 + (i % 3) * 0.11)
		if index == Skills.ULTIMATE:
			tone = CONSTELLATION_COLORS[i % CONSTELLATION_COLORS.size()]
		elif index == 3:
			tone = METEOR_COLORS[i % METEOR_COLORS.size()]
		material.set_shader_parameter("flow_map", FLOW_MAPS[role])
		material.set_shader_parameter("tint", tone)
		material.set_shader_parameter("opacity", 1.0 - 0.24 * smoothstep(0.78, 1.0, progress))
		material.set_shader_parameter("phase", ratio * 2.8 + i * 0.31)
		material.set_shader_parameter("roll", atan2(travel.dot(view.y), travel.dot(view.x)))
		material.set_shader_parameter("curl", PROJECTILE_CURL[index] * (-1.0 if i % 2 else 1.0))


func _flight_point(index: int, origin: Vector3, aim: Vector3, progress: float, spread: Vector3, shot: int) -> Vector3:
	var fan := smoothstep(0.0, 0.36, progress) * (1.0 - smoothstep(0.76, 1.0, progress))
	var arc := sin(progress * PI)
	var lift := arc * (0.47 + 0.12 * sin(shot * 2.4 + progress * TAU))
	if index == 3:
		lift += (1.0 - progress) * (3.55 + 0.12 * shot)
	elif index == Skills.ULTIMATE:
		lift += arc * (0.69 + 0.19 * cos(shot * 2.4))
	return origin.lerp(aim, progress) + spread * fan + Vector3.UP * lift


func hide_projectile() -> void:
	for item in projectile:
		item.hide()


func clear() -> void:
	hide_projectile()
	outfit_vfx.clear()
	for item in get_children():
		if item != outfit_vfx and item not in projectile:
			item.hide()
			item.queue_free()


func _tier_signature(role: int, index: int, origin: Vector3, aim: Vector3, forward: Vector3) -> void:
	if outfit_tier == 0: return
	var ultimate := index == Skills.ULTIMATE
	var color: Color = BASIC_COLORS[role]
	var seconds := .58 + outfit_tier*.12 + (.22 if ultimate else 0.0)
	match role:
		Rules.Role.GUARD:
			if index == 2:
				_orbits(origin+Vector3.UP*1.4,color,1.4,seconds,outfit_tier,role)
			elif outfit_tier >= 2:
				_slash(aim+Vector3.UP*1.5,-forward,.95,CREAM,2.3 if ultimate else 1.3,seconds)
				if outfit_tier == 3:
					_column(aim,color,5.0 if ultimate else 3.3,.46,seconds,role)
		Rules.Role.BUFFER:
			_orbits(origin+Vector3.UP*1.8,color,2.8 if ultimate else 1.5,seconds,outfit_tier,role)
		Rules.Role.MAGE:
			if outfit_tier >= 2:
				for i in outfit_tier:
					var angle := TAU*i/outfit_tier
					var at := aim+Vector3(cos(angle),0,sin(angle))*(1.8 if ultimate else .9)
					_column(at,VIOLET.lerp(SKY,i*.25),4.8 if ultimate else 2.7,.44,seconds,role)
		Rules.Role.HEALER:
			_orbits(aim+Vector3.UP*1.4,PINK,2.4 if ultimate else 1.2,seconds,outfit_tier,role)
			if outfit_tier == 3: _blossom(aim+Vector3.UP*1.8,2.6 if ultimate else 1.5)


func _knight(index: int, origin: Vector3, aim: Vector3, forward: Vector3) -> void:
	var middle := origin.lerp(aim, 0.66) + Vector3.UP * 1.36
	if index != 2 and index < Skills.ULTIMATE:
		_flipbook(Rules.Role.GUARD, aim + Vector3.UP * 1.08, 2.35, 0.43)
	match index:
		0:
			_slash(middle, forward, -0.70, GOLD, 1.48, 0.43)
			_burst(aim + Vector3.UP * 0.70, GOLD, 8, 1.15, 0.47, Rules.Role.GUARD)
		1:
			_barrier(middle, forward, GOLD, 0.94, 0.46, true)
			_pulse(aim + Vector3.UP * 0.45, GOLD, 1.38, 0.55)
			_burst(middle, CREAM, 10, 1.6, 0.5, Rules.Role.GUARD)
		2:
			_barrier(origin + Vector3.UP * 1.22, forward, SKY, 1.42, 0.85)
			_orbits(origin + Vector3.UP * 0.73, GOLD, 1.08, 0.75, 2, Rules.Role.GUARD)
		3:
			_slash(middle, forward, -1.28, GOLD, 2.03, 0.59)
			_slash(middle + Vector3.UP * 0.36, -forward, 1.35, CREAM, 1.77, 0.63)
			_burst(middle, GOLD, 12, 2.0, 0.58, Rules.Role.GUARD)
		4:
			var center := aim + Vector3.UP * 1.35
			var side := forward.cross(Vector3.UP)
			_signature(Rules.Role.GUARD, center, 7.65, 0.88, -0.20)
			_signature(Rules.Role.GUARD, center + _camera_right() * 1.40 + Vector3.UP * 0.46, 4.25, 0.68, 0.51, 0.70, 0.20)
			for i in [-1, 1]:
				_barrier(center + side * i * 1.22, forward, GOLD, 1.39, 1.02)
			_slash(center + Vector3.UP * 0.31, forward, -0.70, GOLD, 2.68, 0.75)
			_pulse(aim + Vector3.UP * 0.45, CREAM, 3.02, 0.96)
			_burst(aim + Vector3.UP * 1.64, GOLD, 16, 3.1, 0.98, Rules.Role.GUARD)


func _wind(index: int, origin: Vector3, recipients: Array[Vector3]) -> void:
	if index < Skills.ULTIMATE:
		_flipbook(Rules.Role.BUFFER, origin + Vector3.UP * 1.45, 2.8, 0.53)
	match index:
		0:
			_orbits(origin + Vector3.UP * 1.1, MINT, 1.45, 0.72, 3)
			for at in recipients:
				_orbits(at + Vector3.UP * 0.65, MINT, 0.80, 0.72, 1)
		1:
			for at in recipients:
				_column(at, GOLD.lerp(MINT, 0.35), 2.9, 0.44, 0.74, Rules.Role.BUFFER)
				_burst(at + Vector3.UP * 1.1, GOLD, 5, 0.90, 0.70, Rules.Role.BUFFER)
		2:
			for at in recipients:
				_dome(at + Vector3.UP * 1.15, MINT, 1.32, 0.93, Rules.Role.BUFFER)
				_orbits(at + Vector3.UP * 1.02, SKY, 1.05, 0.86, 1)
		3:
			_orbits(origin + Vector3.UP * 1.8, SKY, 1.9, 0.85, 3)
			for at in recipients:
				_burst(at + Vector3.UP * 1.34, MINT, 7, 0.92, 0.82, Rules.Role.BUFFER)
		4:
			var center := origin + Vector3.UP * 1.55
			var side := _camera_right()
			_signature(Rules.Role.BUFFER, center, 7.55, 1.00, -0.35)
			_signature(Rules.Role.BUFFER, center + side * 1.58 + Vector3.UP * 1.05, 4.65, 0.84, 0.52, 0.62, 0.17)
			_signature(Rules.Role.BUFFER, center - side * 1.46, 3.90, 0.75, -0.62, 0.52, 0.27)
			_orbits(origin + Vector3.UP * 1.74, MINT, 3.58, 1.18, 3)
			_burst(origin + Vector3.UP * 1.82, SKY, 16, 3.50, 1.09, Rules.Role.BUFFER)
			for at in recipients:
				_column(at, MINT, 3.2, 0.65, 1.04, Rules.Role.BUFFER)


func _cast_magic(index: int, origin: Vector3, forward: Vector3) -> void:
	var tip := origin + forward * 0.67 + Vector3.UP * 2.20
	var color: Color = PROJECTILE_COLORS[index]
	var role := Rules.Role.GUARD if index == 3 else Rules.Role.MAGE
	_flipbook(role, tip, 1.26 + 0.18 * index, 0.33)
	_orbits(tip, color, 0.55 + 0.12 * index, 0.45, 2, role)
	if index >= 3:
		_burst(tip, color, 9, 1.55, 0.62, role)


func _heal(index: int, origin: Vector3, aim: Vector3, recipients: Array[Vector3]) -> void:
	if index < Skills.ULTIMATE:
		_flipbook(Rules.Role.HEALER, aim + Vector3.UP * 1.35, 2.60, 0.63)
	match index:
		0:
			_column(aim, PINK, 2.65, 0.64, 0.68, Rules.Role.HEALER)
			_burst(aim + Vector3.UP * 1.0, CREAM, 9, 1.4, 0.78, Rules.Role.HEALER)
		1:
			for at in recipients:
				_burst(at + Vector3.UP * 2.95, PINK, 9, 1.5, 0.92, Rules.Role.HEALER, false)
			_pulse(aim + Vector3.UP * 0.35, PINK, 2.72, 0.79, Rules.Role.HEALER)
		2:
			_orbits(aim + Vector3.UP * 0.86, MINT.lerp(PINK, 0.25), 0.92, 0.95, 3, Rules.Role.HEALER)
			_burst(aim + Vector3.UP * 1.35, MINT, 12, 1.3, 0.82, Rules.Role.HEALER)
		3:
			_dome(aim + Vector3.UP * 1.10, PINK, 1.40, 0.92, Rules.Role.HEALER)
			_orbits(aim + Vector3.UP * 1.18, PINK, 1.34, 0.86, 2, Rules.Role.HEALER)
			_burst(aim + Vector3.UP * 1.0, PINK, 8, 1.52, 0.76, Rules.Role.HEALER)
		4:
			_signature(Rules.Role.HEALER, origin + Vector3.UP * 1.55, 7.65, 1.09, -0.10)
			_orbits(origin + Vector3.UP * 1.8, PINK, 2.45, 1.16, 3, Rules.Role.HEALER)
			_blossom(origin + Vector3.UP * 1.38, 1.95)
			for i in recipients.size():
				var at := recipients[i]
				if at.distance_squared_to(origin) > 0.36:
					_signature(Rules.Role.HEALER, at + Vector3.UP * 1.0, 2.95, 0.86, 0.31 * (i - 1), 0.69, 0.16 + 0.08 * i)
				_column(at, PINK, 3.6, 0.76, 1.08, Rules.Role.HEALER)
				_burst(at + Vector3.UP * 1.30, PINK.lerp(CREAM, 0.25), 7, 1.65, 1.07, Rules.Role.HEALER)


func _ribbon() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 31:
		var along := i / 30.0
		var angle := along * TAU * 0.68
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var center := out * (0.91 + 0.13 * sin(along * PI))
		center.y = 0.12 * sin(TAU * along) + (along - 0.50) * 0.42
		var width := 0.25 * sin(along * PI)
		for edge in [-1.0, 1.0]:
			surface.set_uv(Vector2(along, (edge + 1.0) * 0.5))
			surface.add_vertex(center + out * width * edge)
	return surface.commit()


func _crescent() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 35:
		var ratio := i / 34.0
		var angle := lerpf(-1.75, 1.46, ratio)
		var direction := Vector3(cos(angle), sin(angle), sin(angle * 1.5) * 0.12)
		surface.set_uv(Vector2(ratio, 0.0))
		surface.add_vertex(direction)
		surface.set_uv(Vector2(ratio, 1.0))
		surface.add_vertex(direction * (1.0 - pow(maxf(0.0, sin(ratio * PI)), 0.8) * 0.38))
	return surface.commit()


func _veil() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for slice in 24:
		var a := Vector2.from_angle(TAU * slice / 24.0)
		var b := Vector2.from_angle(TAU * (slice + 1) / 24.0)
		for rim in 4:
			var inner := rim / 4.0
			var outer := (rim + 1) / 4.0
			for point: Vector2 in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
				surface.set_uv(point * 0.5 + Vector2.ONE * 0.5)
				surface.add_vertex(Vector3(point.x, 0.35 * (1.0 - point.length_squared()), point.y))
	return surface.commit()


func _petal() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 11:
		var along := i / 10.0
		var width := pow(maxf(0.0, sin(along * PI)), 0.82) * lerpf(0.36, 0.62, along)
		var curl := 0.24 * along * along
		for edge in [-1.0, 1.0]:
			surface.set_uv(Vector2(along, (edge + 1.0) * 0.5))
			surface.add_vertex(Vector3(width * edge + 0.14 * along * along, along - 0.45, curl))
	return surface.commit()


func _wisp(at: Vector3, color: Color, opacity: float, role: int) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = WispShader
	material.set_shader_parameter("flow_map", FLOW_MAPS[role])
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("opacity", opacity)
	material.set_shader_parameter("phase", 0.0)
	var item := _visual(flipbook_quad, at, material)
	# The shader rotates elongated quads in camera space after CPU culling.
	item.custom_aabb = WISP_BOUNDS
	return item


func _camera_right() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.get_camera_transform().basis.x if camera != null else Vector3.RIGHT


func _view_angle(direction: Vector3) -> float:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 0.0
	return atan2(direction.dot(camera.basis.y), direction.dot(camera.basis.x))


func _visual(mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = at
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.material_override = material
	add_child(item)
	return item


func _textured(mesh: Mesh, at: Vector3, color: Color, opacity: float, role: int, tiling: Vector2) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = SurfaceShader
	material.set_shader_parameter("flow_map", FLOW_MAPS[role])
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("opacity", opacity)
	material.set_shader_parameter("phase", 0.0)
	material.set_shader_parameter("texture_scale", tiling)
	return _visual(mesh, at, material)


func _flipbook(role: int, at: Vector3, width: float, seconds: float) -> void:
	_play_flipbook(role, at, width * FLIPBOOK_SCALE * visual_scale, seconds, 0.0, 1.0, 0.0, 0.42)


func _signature(role: int, at: Vector3, width: float, seconds: float, roll: float, opacity: float = 1.0, delay: float = 0.0) -> void:
	_play_flipbook(role, at, width * (1.0 + outfit_tier * .04), seconds, roll, opacity, delay, 2.35)


func _play_flipbook(role: int, at: Vector3, diameter: float, seconds: float, roll: float, opacity: float, delay: float, camera_bias: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		at += camera.get_camera_transform().basis.z * camera_bias
	var margin := 1.25 if absf(roll) > 0.20 else 1.04
	at = EffectFraming.fit_billboard(camera, at, diameter * margin)
	var material := ShaderMaterial.new()
	material.shader = FlipbookShader
	material.set_shader_parameter("flipbook", FLIPBOOKS[role])
	material.set_shader_parameter("opacity", opacity)
	material.set_shader_parameter("roll", roll)
	material.set_shader_parameter("progress", 0.0)
	var item := _visual(flipbook_quad, at, material)
	item.custom_aabb = BILLBOARD_BOUNDS
	item.scale = Vector3.ONE * diameter * 0.86
	var animation := item.create_tween().set_parallel()
	if delay > 0.0:
		item.hide()
		animation.tween_callback(item.show).set_delay(delay)
	animation.tween_method(_shader_progress.bind(material, "progress"), 0.0, 1.0, seconds).set_delay(delay)
	animation.tween_property(item, "scale", Vector3.ONE * diameter, seconds * 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(delay)
	animation.chain().tween_callback(item.queue_free)


func _shader_progress(value: float, material: ShaderMaterial, parameter: String) -> void:
	material.set_shader_parameter(parameter, value)


func _animate(item: MeshInstance3D, seconds: float, from: Vector3, to: Vector3, drift: Vector3 = Vector3.ZERO, spin: Vector3 = Vector3.ZERO) -> void:
	item.scale = from
	var motion := item.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(item, "scale", to, seconds)
	if not drift.is_zero_approx():
		motion.tween_property(item, "position", item.position + drift, seconds)
	if not spin.is_zero_approx():
		motion.tween_property(item, "rotation", item.rotation + spin, seconds)
	var material := item.material_override as ShaderMaterial
	var opacity := float(material.get_shader_parameter("opacity"))
	var phase := float(material.get_shader_parameter("phase"))
	motion.tween_method(_shader_progress.bind(material, "phase"), phase, phase + 1.0, seconds)
	motion.tween_method(_shader_progress.bind(material, "opacity"), opacity, 0.0, seconds * 0.66).set_delay(seconds * 0.34)
	motion.chain().tween_callback(item.queue_free)


func _pulse(at: Vector3, color: Color, radius: float, seconds: float, role: int = Rules.Role.GUARD) -> void:
	var spread := radius * FIELD_EFFECT_SCALE
	var item := _textured(ribbon, at, color, 0.87, role, Vector2(1.55, 0.85))
	item.rotation.y = 0.80
	_animate(item, seconds, Vector3.ONE * 0.30, Vector3(spread, 0.68, spread), Vector3.UP * 0.19,
		Vector3(0.0, 1.35, 0.0))


func _orbits(at: Vector3, color: Color, radius: float, seconds: float, count: int, role: int = Rules.Role.BUFFER) -> void:
	for i in count:
		var item := _textured(ribbon, at, color.lightened(i * 0.10),
			0.86 - i * 0.08, role, Vector2(1.55, 0.82))
		item.rotation = Vector3(0.30 + i * 0.48, i * 0.84, 0.28 - i * 0.42)
		var size := radius * FIELD_EFFECT_SCALE * (1.0 - i * 0.085)
		_animate(item, seconds, Vector3.ONE * (size * 0.46), Vector3.ONE * size,
			Vector3.UP * (0.22 + i * 0.17), Vector3(0.30, 1.60 + i * 0.38, -0.35))


func _slash(at: Vector3, forward: Vector3, tilt: float, color: Color, radius: float, seconds: float) -> void:
	var size := radius * FIELD_EFFECT_SCALE * visual_scale
	var item := _textured(crescent, at, color, 0.97, Rules.Role.GUARD, Vector2(1.4, 0.85))
	item.rotation = Vector3(tilt, atan2(-forward.z, forward.x), 0.34)
	_animate(item, seconds, Vector3.ONE * size * 0.54, Vector3.ONE * size,
		forward * 0.62, Vector3(0.0, 0.26, -0.70))
	var edge := _textured(crescent, at + Vector3.UP * 0.06, color.lightened(0.69), 0.62,
		Rules.Role.GUARD, Vector2(1.10, 1.0))
	edge.rotation = item.rotation + Vector3(0.0, 0.0, 0.18)
	_animate(edge, seconds * 0.8, Vector3.ONE * size * 0.54, Vector3.ONE * size * 0.88, forward * 0.48)


func _barrier(at: Vector3, forward: Vector3, color: Color, radius: float, seconds: float, shove: bool = false) -> void:
	var size := radius * FIELD_EFFECT_SCALE
	var curtain := _textured(veil, at, color, 0.68, Rules.Role.GUARD, Vector2(1.45, 1.30))
	(curtain.material_override as ShaderMaterial).set_shader_parameter("radial", true)
	curtain.quaternion = Quaternion(Vector3.UP, forward)
	var drift := forward * (0.72 if shove else 0.12)
	_animate(curtain, seconds, Vector3.ONE * size * 0.52, Vector3(size, size * 1.08, size * 1.16), drift)


func _column(at: Vector3, color: Color, height: float, width: float, seconds: float, role: int = Rules.Role.GUARD) -> void:
	var reach := height * 1.20
	var spread := width * FIELD_EFFECT_SCALE
	var light := MeshInstance3D.new()
	light.mesh = beam
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position = at + Vector3.UP * reach * 0.50
	light.scale = Vector3(spread, reach * 0.54, spread)
	var material := ShaderMaterial.new()
	material.shader = LightShader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("flow_map", FLOW_MAPS[role])
	material.set_shader_parameter("opacity", 0.95)
	light.material_override = material
	add_child(light)
	var motion := light.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(light, "scale", Vector3(spread * 3.1, reach, spread * 3.1), seconds)
	motion.tween_property(light, "position:y", light.position.y + reach * 0.15, seconds)
	motion.tween_method(func(value: float): material.set_shader_parameter("phase", value), 0.0, 1.0, seconds)
	motion.tween_method(func(value: float): material.set_shader_parameter("opacity", value), 0.95, 0.0, seconds * 0.63).set_delay(seconds * 0.37)
	motion.chain().tween_callback(light.queue_free)


func _blossom(at: Vector3, radius: float) -> void:
	for i in 8:
		var angle := TAU * i / 8.0
		var outward := Vector3(cos(angle), 0.0, sin(angle))
		var tint := PINK.lerp(CREAM, 0.25 + 0.1 * (i % 2))
		var item := _textured(petal, at + outward * 0.35, tint, 0.78, Rules.Role.HEALER, Vector2(0.8, 1.4))
		item.quaternion = Quaternion(Vector3.UP, (outward + Vector3.UP * 0.6).normalized())
		_animate(item, 1.04, Vector3(0.20, 0.42, 0.24), Vector3(0.73, 1.87, 0.39),
			outward * radius * FIELD_EFFECT_SCALE + Vector3.UP * 0.35)


func _dome(at: Vector3, color: Color, radius: float, seconds: float, role: int) -> void:
	var cover := _textured(veil, at, color, 0.50, role, Vector2(1.4, 1.2))
	(cover.material_override as ShaderMaterial).set_shader_parameter("radial", true)
	cover.rotation.z = 0.98
	var size := Vector3(radius, radius * 1.7, radius) * FIELD_EFFECT_SCALE
	_animate(cover, seconds, size * 0.60, size, Vector3.UP * 0.14, Vector3(0.18, 0.34, 0.0))
	_orbits(at, color, radius, seconds, 2, role)


func _burst(at: Vector3, color: Color, count: int, radius: float, seconds: float, role: int, rises: bool = true) -> void:
	for i in count:
		var angle := i * 2.39996
		var variation := fposmod(i * 0.618, 1.0)
		var distance := radius * FIELD_EFFECT_SCALE * (0.44 + 0.56 * variation)
		var shift := Vector3(cos(angle) * distance, 0.44 + variation * 1.00, sin(angle) * distance)
		if not rises:
			shift.y *= -1.55
		var tone := color.lerp(Color.WHITE, 0.12 + variation * 0.40)
		var item := _wisp(at + shift * (0.14 if rises else 0.52), tone, 0.83, role)
		var material := item.material_override as ShaderMaterial
		material.set_shader_parameter("phase", variation)
		material.set_shader_parameter("roll", _view_angle(shift) + (variation - 0.5) * 0.85)
		material.set_shader_parameter("curl", 0.75 if role == Rules.Role.HEALER else 0.25)
		var size := 0.40 + variation * 0.46
		var start := Vector3(size, size * (0.78 if role == Rules.Role.HEALER else 0.54), 1.0)
		_animate(item, seconds * (0.67 + variation * 0.33), start, start * 0.47, shift)
