extends Node3D
## Eight-frame flight sprite with a stable grip for the real chapel star.

const FLIGHT := preload("res://assets/prologue/black-dragon-flight.png")
const CONTACT := preload("res://contact_shadow.gdshader")
const WIDTH := 8.8
var sprite: Sprite3D
var grip: Marker3D
var rig: Node3D
var shadow: MeshInstance3D
var elapsed := 0.0

func _ready() -> void:
	name = "BlackDragon"
	rig = Node3D.new()
	add_child(rig)
	sprite = Sprite3D.new()
	sprite.name = "FlightSprite"
	sprite.texture = FLIGHT
	sprite.hframes = 4
	sprite.vframes = 2
	sprite.pixel_size = WIDTH / (FLIGHT.get_width() / 4.0)
	sprite.flip_h = true
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.25
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(sprite)
	grip = Marker3D.new()
	grip.name = "StarGrip"
	grip.position = Vector3(-2.72, -2.12, 0.18)
	rig.add_child(grip)
	shadow = MeshInstance3D.new()
	shadow.name = "FlyingDragonShadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(7.0, 3.0)
	shadow.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = CONTACT
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(shadow)

func _process(delta: float) -> void:
	elapsed += delta
	sprite.frame = int(elapsed * 9.0) % 8
	rig.position.y = sin(elapsed * TAU * 1.125) * 0.10
	shadow.position = Vector3(position.x, 0.17, position.z + 4.0)
	shadow.visible = visible and position.x > 51 and position.x < 78
	shadow.scale = Vector3.ONE * clampf(1.4 - position.y * 0.025, 0.6, 1.1)

func _exit_tree() -> void:
	if is_instance_valid(shadow):
		shadow.queue_free()
