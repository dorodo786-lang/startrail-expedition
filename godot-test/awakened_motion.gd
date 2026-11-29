extends Node3D
## Separate body clips and a continuous wing clock. No combat state is advanced here.
const NAMES := ["lumea","serin","ciela","rosel"]
const IDLE_FPS := 12.0
const RUN_FPS := 18.0
const WING_FRAMES := 24
static var cache: Dictionary = {}
var body: Sprite3D
var wings: Sprite3D
var role := 0
var height := 2.34
var enabled := false
var state := "idle"
var body_clock := 0.0
var wing_clock := 0.0
var wing_speed := 13.2
var wing_spread := 1.0
var wing_roll := 0.0
var current_body_frame := 0
var current_wing_frame := 0

static func data(character: int) -> Dictionary:
	if not cache.has(character):
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/outfits/awakened-motion/frames.json"))
		var entry: Dictionary = manifest[NAMES[character]]
		var clips := {}
		for clip in ["idle","run","skill","wings"]:
			var info: Dictionary = entry[clip]
			var atlas := load(str(info.texture)) as Texture2D
			var frames: Array[AtlasTexture] = []
			for item in info.frames:
				var texture := AtlasTexture.new()
				texture.atlas = atlas
				texture.region = Rect2(item.region[0],item.region[1],item.region[2],item.region[3])
				texture.filter_clip = true
				frames.append(texture)
			clips[clip] = {"frames":frames,"info":info}
		cache[character] = clips
	return cache[character]

static func play(sprite: Sprite3D, character: int, body_height: float, next_state: String, delta: float, action_progress: float = 0.0) -> void:
	var parent := sprite.get_parent()
	var motion := parent.get_node_or_null("AwakenedMotion")
	if motion == null:
		motion = new()
		motion.name = "AwakenedMotion"
		motion.body = sprite
		motion.role = character
		parent.add_child(motion)
	motion.advance(body_height,next_state,delta,action_progress)

static func disable(sprite: Sprite3D) -> void:
	var motion := sprite.get_parent().get_node_or_null("AwakenedMotion")
	if motion != null:
		motion.enabled = false
		motion.hide()

func _ready() -> void:
	wings = Sprite3D.new()
	wings.name = "IndependentWings"
	wings.billboard = body.billboard
	wings.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	wings.alpha_scissor_threshold = .35
	wings.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wings.shaded = false
	wings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wings)
	wing_clock = role*4.3

func advance(body_height: float, next_state: String, delta: float, action_progress: float = 0.0) -> void:
	height = body_height
	if not enabled:
		enabled = true
		show()
		body_clock = 0.0
	if next_state != state:
		state = next_state
		body_clock = 0.0
	delta = maxf(0.0,delta)
	if state != "dead": body_clock += delta
	var clip := "idle"
	var index := int(body_clock*IDLE_FPS)%12
	if state == "run":
		clip = "run"
		index = int(body_clock*RUN_FPS)%12
	elif state in ["cast","strike","guard"]:
		clip = "skill"
		if state == "guard": index = 4
		else: index = (0 if state == "cast" else 6)+clampi(int(action_progress*6.0),0,5)
	elif state == "dead": index = 0
	var animation: Dictionary = data(role)[clip]
	var item: Dictionary = animation.info.frames[index]
	body.hframes = 1
	body.vframes = 1
	body.frame = 0
	body.texture = animation.frames[index]
	body.pixel_size = height/float(animation.info.body_height)
	body.offset = Vector2(float(item.offset_x)*(-1.0 if body.flip_h else 1.0),0.0)
	var bounce := absf(sin(body_clock*RUN_FPS/12.0*TAU))*height*.018 if state == "run" else 0.0
	body.position.y = body.texture.get_height()*body.pixel_size*.5+bounce
	current_body_frame = index
	body.set_meta("outfit","top_awakened")
	body.set_meta("outfit_clip",clip)
	body.set_meta("outfit_pose",index)
	# State changes alter speed/spread smoothly without resetting the flap phase.
	var target_speed := 20.0 if state == "run" else (24.0 if state in ["cast","strike"] else 13.2)
	wing_speed = lerpf(wing_speed,target_speed,1.0-exp(-delta*6.0))
	if state != "dead": wing_clock = fposmod(wing_clock+delta*wing_speed,WING_FRAMES)
	current_wing_frame = int(wing_clock)%WING_FRAMES
	var wing_animation: Dictionary = data(role).wings
	var wing_item: Dictionary = wing_animation.info.frames[current_wing_frame]
	wings.texture = wing_animation.frames[current_wing_frame]
	wings.pixel_size = height*1.65/float(wing_animation.info.span)
	wings.offset = Vector2(float(wing_item.offset_x)*(-1.0 if body.flip_h else 1.0),float(wing_item.offset_y))
	wings.flip_h = body.flip_h
	wings.modulate = body.modulate
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var behind: Vector3 = body.get_parent().global_basis.inverse()*camera.global_basis.z if camera != null else Vector3.BACK
	wings.position = Vector3(0,height*.57+bounce,0)-behind*.045
	var target_spread := .88 if state == "run" else (1.10 if state in ["cast","strike"] else 1.0)
	wing_spread = lerpf(wing_spread,target_spread,1.0-exp(-delta*7.0))
	wings.scale = Vector3(wing_spread,1,1)
	wing_roll = lerpf(wing_roll,body.rotation.z,1.0-exp(-delta*5.0))
	wings.rotation.z = wing_roll
	wings.set_meta("wing_frame",current_wing_frame)
