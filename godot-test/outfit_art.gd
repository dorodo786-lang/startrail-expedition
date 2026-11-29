extends RefCounted
const NAMES := ["lumea","serin","ciela","rosel"]
const ROWS := ["balanced","assault","ward","bloom","top"]
const EXPANDED_A := ["ember","tide","grove","frost"]
const EXPANDED_B := ["storm","moon","dawn","dusk"]
static var cache: Dictionary = {}
static var ui_material: ShaderMaterial

static func portrait_material() -> ShaderMaterial:
	if ui_material == null:
		var shader := Shader.new()
		shader.code = "shader_type canvas_item; void fragment(){ vec4 tex = texture(TEXTURE, UV); if(tex.a < 0.35){discard;} COLOR = vec4(tex.rgb,1.0); }"
		ui_material = ShaderMaterial.new()
		ui_material.shader = shader
	return ui_material
static func data(role: int, outfit: String = "balanced") -> Dictionary:
	var group := "original"
	var path := "res://assets/outfits/%s-v1.png" % NAMES[role]
	var metadata := "res://assets/outfits/frames.json"
	if outfit == "top_awakened":
		group = "awakened"
		path = "res://assets/outfits/awakened/%s-v1.png" % NAMES[role]
		metadata = "res://assets/outfits/awakened/frames.json"
	elif outfit in EXPANDED_A or outfit in EXPANDED_B:
		group = "a" if outfit in EXPANDED_A else "b"
		path = "res://assets/outfits/expanded/%s-%s-v1.png" % [NAMES[role],group]
		metadata = "res://assets/outfits/expanded/frames-%s.json" % group
	var key := "%s-%d" % [group,role]
	if not cache.has(key):
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(metadata))[NAMES[role]]
		var texture := load(str(info.get("texture",path))) as Texture2D
		var frames: Array = []
		for item in info.frames:
			var frame := AtlasTexture.new()
			frame.atlas = texture
			frame.region = Rect2(item.region[0],item.region[1],item.region[2],item.region[3])
			frame.filter_clip = true
			frames.append(frame)
		cache[key] = {"frames":frames,"info":info}
	return cache[key]

static func row_for(outfit: String) -> int:
	if outfit == "top_awakened": return 0
	if outfit in EXPANDED_A: return EXPANDED_A.find(outfit)
	if outfit in EXPANDED_B: return EXPANDED_B.find(outfit)
	return ROWS.find(outfit)

static func apply(sprite: Sprite3D, role: int, outfit: String, pose: int, height: float) -> void:
	var row := row_for(outfit)
	if row < 0: return
	var animation := data(role,outfit)
	var index := row * 8 + clampi(pose,0,7)
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.texture = animation.frames[index]
	# Use each set's idle drawing as its scale reference, never resize on a stride.
	var reference: Dictionary = animation.info.frames[row*8]
	sprite.pixel_size = height / float(reference.get("body_height",reference.region[3]))
	sprite.offset.x = float(animation.info.frames[index].offset_x) * (-1.0 if sprite.flip_h else 1.0)
	sprite.position.y = sprite.texture.get_height() * sprite.pixel_size * .5
	sprite.set_meta("outfit",outfit)
	sprite.set_meta("outfit_pose",pose)

static func portrait(role: int, outfit: String) -> Texture2D:
	var row := row_for(outfit)
	return data(role,outfit).frames[row*8] if row >= 0 else null
