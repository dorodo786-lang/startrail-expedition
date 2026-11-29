extends Node3D
## Cosmetic layers only. A bounded, reusable pool keeps overlapping skills finite.
const GlyphShader := preload("res://outfit_vfx.gdshader")
const Framing := preload("res://effect_framing.gd")
const Progress := preload("res://party_progress.gd")
const COLORS := [Color("#ffd77b"), Color("#7fffe2"), Color("#bd9aff"), Color("#ffabd6")]
const PEARL := Color("#fff1c9")
const MAX_VISUALS := 144
var tier := 0
var pool: Array[Dictionary] = []
var quad: QuadMesh
var clock := 0.0
var last_hit := [-10.0, -10.0, -10.0, -10.0]

static func tier_for(outfit: String) -> int:
	if outfit == "top_awakened": return 3
	if outfit == "top": return 2
	return 1 if outfit in Progress.UPPERS else 0

func _ready() -> void:
	quad = QuadMesh.new()
	quad.size = Vector2.ONE

func set_outfit(outfit: String) -> void:
	var next := tier_for(outfit)
	if tier == next: return
	clear()
	tier = next

func clear() -> void:
	for slot in pool:
		slot.active = false
		slot.node.hide()
	last_hit = [-10.0, -10.0, -10.0, -10.0]

func active_count() -> int:
	var count := 0
	for slot in pool:
		if slot.active: count += 1
	return count

func _shape(at: Vector3, color: Color, size: float, seconds: float, kind: int = 0,
	drift: Vector3 = Vector3.ZERO, delay: float = 0.0, ground: bool = false, angle: float = 0.0) -> void:
	var slot: Dictionary = {}
	for candidate in pool:
		if not candidate.active:
			slot = candidate
			break
	if slot.is_empty():
		if pool.size() >= MAX_VISUALS: return
		var item := MeshInstance3D.new()
		item.mesh = quad
		item.custom_aabb = AABB(-Vector3.ONE * .75, Vector3.ONE * 1.5)
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := ShaderMaterial.new()
		material.shader = GlyphShader
		item.material_override = material
		add_child(item)
		slot = {"node":item,"material":material,"active":false}
		pool.append(slot)
	var node: MeshInstance3D = slot.node
	var material: ShaderMaterial = slot.material
	var camera := get_viewport().get_camera_3d()
	if not ground and kind != 0:
		at = Framing.fit_billboard(camera, at, size)
	if not ground and camera != null: at += camera.get_camera_transform().basis.z * .22
	slot.merge({"active":true,"age":-delay,"seconds":seconds,"at":at,"drift":drift,
		"size":size,"kind":kind,"angle":angle},true)
	node.position = at
	node.rotation = Vector3(-PI*.5,0,0) if ground else Vector3.ZERO
	node.scale = Vector3.ONE * size * .36
	material.set_shader_parameter("tint",color)
	material.set_shader_parameter("shape",kind)
	material.set_shader_parameter("face_camera",not ground)
	material.set_shader_parameter("opacity",0.0)
	node.visible = delay <= 0.0

func _process(delta: float) -> void:
	clock += delta
	for slot in pool:
		if not slot.active: continue
		slot.age += delta
		var node: MeshInstance3D = slot.node
		if slot.age < 0.0: continue
		var t := float(slot.age) / float(slot.seconds)
		if t >= 1.0:
			slot.active = false
			node.hide()
			continue
		node.show()
		var ease := 1.0 - pow(1.0-t,2)
		node.position = slot.at + slot.drift * ease
		var expansion := lerpf(.36,1.0,smoothstep(0.0,.34,t))
		if slot.kind == 0 or slot.kind == 3: expansion *= lerpf(1.0,.28,t)
		node.scale = Vector3.ONE * float(slot.size) * expansion
		var material: ShaderMaterial = slot.material
		material.set_shader_parameter("opacity",smoothstep(0.0,.09,t)*(1.0-smoothstep(.38,1.0,t))*.78)
		material.set_shader_parameter("phase",t)
		material.set_shader_parameter("roll",float(slot.angle)+t*(.28 if slot.kind == 1 else -.16))

func _stars(at: Vector3, role: int, count: int, radius: float, seconds: float, falling: bool = false) -> void:
	var camera := get_viewport().get_camera_3d()
	var right := camera.get_camera_transform().basis.x if camera != null else Vector3.RIGHT
	for i in count:
		var angle := i * 2.39996
		var variation := fposmod(i*.618,1.0)
		var spread := right*cos(angle)*radius + Vector3.UP*(sin(angle)*radius*.6+.25)
		var start := at + spread * (.9 if falling else .18)
		var drift := Vector3.DOWN*(1.1+variation*1.2) if falling else spread
		_shape(start,COLORS[role].lerp(PEARL,variation*.7),.48+variation*.48,seconds,
			3 if role == 3 else 0,drift,i*.016,false,angle)

func basic(role: int, at: Vector3) -> void:
	if tier == 0: return
	_stars(at+Vector3.UP*1.4,role,2+tier,.65+tier*.15,.38+tier*.07)

func hit(role: int, at: Vector3) -> void:
	if tier == 0 or role < 0 or role >= 4: return
	# Area damage can emit many hits in one frame; keep one accent per role / 90ms.
	if clock-float(last_hit[role]) < .09: return
	last_hit[role] = clock
	_stars(at+Vector3.UP,role,2+tier,.7+tier*.2,.4)
	if tier >= 2:
		_shape(at+Vector3.UP,COLORS[role],1.7+tier*.35,.42,2)

func cast(role: int, index: int, at: Vector3) -> void:
	if tier == 0: return
	_stars(at+Vector3.UP*1.4,role,3+tier,1.0+tier*.25,.62)
	if tier >= 2:
		_shape(at+Vector3.UP*.10,COLORS[role],3.4+tier*.6,.88,1,Vector3.ZERO,0,true)
	if tier == 3 and index == 4:
		_shape(at+Vector3.UP*1.7,PEARL,6.2,1.05,2,Vector3.UP*.2)

func release(role: int, index: int, origin: Vector3, aim: Vector3, recipients: Array[Vector3]) -> void:
	if tier == 0: return
	var ultimate := index == 4
	var at := aim if role == 0 or role == 2 else origin
	if role == 0 and index == 2: at = origin
	if role == 3 and not ultimate: at = aim
	var radius := (2.5 if ultimate else 1.35) * (1.0+tier*.17)
	_stars(at+Vector3.UP*1.7,role,3+tier*3+(5 if ultimate else 0),radius,.7+tier*.12)
	if tier >= 2:
		_shape(at+Vector3.UP*1.45,COLORS[role],radius*2.1,1.0,2,Vector3.ZERO,.06)
		_shape(at+Vector3.UP*.13,COLORS[role],radius*2.25,1.08,1,Vector3.ZERO,.07,true)
	if tier == 3:
		# Delayed echoes give awakening a separate silhouette and finish.
		_shape(at+Vector3.UP*1.65,PEARL,radius*2.55,1.15,1,Vector3.UP*.22,.15)
		if ultimate:
			_stars(at+Vector3.UP*3.4,role,12,radius*1.1,1.35,true)
			_shape(at+Vector3.UP*.16,COLORS[role],radius*2.8,1.3,1,Vector3.ZERO,.24,true,.4)
	if tier >= 2 and role in [1,3]:
		for recipient in recipients:
			if recipient.distance_squared_to(at) < .5: continue
			_shape(recipient+Vector3.UP*.12,COLORS[role],2.3+tier*.2,.85,1,Vector3.ZERO,.08,true)
			if tier == 3: _stars(recipient+Vector3.UP*1.5,role,3,1.0,.85)
