extends RefCounted
## Drawn animation frames, anchored at the feet and scaled by idle body height.
const Stages := preload("res://forest_stages.gd")
const METADATA := "res://assets/enemies/animated/frames.json"
static var _metadata: Dictionary = {}
static var _cache: Dictionary = {}

static func data(species: String) -> Dictionary:
	if _metadata.is_empty():
		_metadata = JSON.parse_string(FileAccess.get_file_as_string(METADATA))
		for region in ["canyon","crystal","highland","volcano","carrot"]:
			var path := "res://assets/enemies/%s/frames.json" % region
			if FileAccess.file_exists(path): _metadata.merge(JSON.parse_string(FileAccess.get_file_as_string(path)))
	if not _cache.has(species):
		var source := load(Stages.MONSTERS[species].animation) as Texture2D
		var info: Dictionary = _metadata[species]
		var frames: Array[AtlasTexture] = []
		for frame in info.frames:
			var atlas := AtlasTexture.new()
			atlas.atlas = source
			var rect: Array = frame.region
			atlas.region = Rect2(rect[0],rect[1],rect[2],rect[3])
			atlas.filter_clip = true
			frames.append(atlas)
		_cache[species] = {"frames":frames,"info":info}
	return _cache[species]

static func frame_for(mob, moving: bool, elapsed: float) -> int:
	if mob.stun > 0:
		return 0
	if mob.aoe_windup > 0:
		return 8 if mob.aoe_windup > .5 else 9
	if mob.aoe_interval > 0 and mob.aoe_left > mob.aoe_interval-.30:
		return 10 if mob.aoe_left > mob.aoe_interval-.15 else 11
	if mob.windup > 0:
		# The attack's first two drawings anticipate the actual damage moment.
		return 8 if mob.windup > .31 else 9
	if mob.recovery > 0:
		# Skirmish sets this 0.30 second recovery when the attack lands.
		return 10 if mob.recovery > .15 else 11
	if moving:
		var rate: float = Stages.MONSTERS[mob.species].move_fps
		return 4 + int(elapsed * rate) % 4
	return int(elapsed * 3.5) % 4

static func apply(sprite: Sprite3D, species: String, frame: int) -> void:
	var animation := data(species)
	var info: Dictionary = animation.info
	sprite.texture = animation.frames[frame]
	sprite.pixel_size = float(Stages.MONSTERS[species].height) / float(info.reference_height)
	sprite.scale = Vector3.ONE
	sprite.rotation.z = 0.0
	var info_frame: Dictionary = info.frames[frame]
	var offset_x: float = info_frame.offset_x
	sprite.offset.x = -offset_x if sprite.flip_h else offset_x
	var lift: float = Stages.MONSTERS[species].get("hover", .65 if species == "moth" else 0.0)
	if species == "slime" and frame in [5,6]:
		lift = .10 if frame == 5 else .23
	sprite.position.y = sprite.texture.get_height() * sprite.pixel_size * .5 + lift
	sprite.set_meta("animation_frame", frame)
	sprite.set_meta("species", species)

static func body_width(species: String) -> float:
	var info: Dictionary = data(species).info
	return float(Stages.MONSTERS[species].height) * float(info.reference_width) / float(info.reference_height)
