extends Node3D
## Shared rarity aura for village and battle; all stars and sigils are reused.
const OutfitVFX := preload("res://outfit_vfx.gd")
const COLORS := [Color("#ffe398"),Color("#a2fff0"),Color("#d5b5ff"),Color("#ffd4e3")]
const ORBIT_COUNT := 8
const TRAIL_COUNT := 16
static var glint_texture: ImageTexture
var body_height := 2.34
var role := 0
var active := false
var clock := 0.0
var next_trail := 0.0
var cursor := 0
var orbit: Array[Sprite3D] = []
var trail: Array[Sprite3D] = []
var ages := PackedFloat32Array()
var rings: Array[MeshInstance3D] = []
var tier := 0
var orbit_limit := 0
var trail_limit := 0

static func sync(sprite: Sprite3D, character: int, height: float, enabled: bool) -> void:
	sync_outfit(sprite,character,height,"top_awakened" if enabled else "base")

static func sync_outfit(sprite: Sprite3D, character: int, height: float, outfit: String, alive: bool = true) -> void:
	var parent := sprite.get_parent()
	var aura := parent.get_node_or_null("AwakenedAura")
	var next := OutfitVFX.tier_for(outfit) if alive else 0
	if aura == null and next > 0:
		aura = new()
		aura.name = "AwakenedAura"
		aura.role = character
		aura.body_height = height
		parent.add_child(aura)
	if aura != null: aura.set_tier(next)

func _ready() -> void:
	if glint_texture == null:
		var image := Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var p := (Vector2(x,y)+Vector2.ONE*.5)/32.0-Vector2.ONE
				var distance := pow(absf(p.x),.60)+pow(absf(p.y),.60)
				image.set_pixel(x,y,Color(1,1,1,1.0-smoothstep(.08,1.0,distance)))
		glint_texture = ImageTexture.create_from_image(image)
	for i in ORBIT_COUNT: orbit.append(_star())
	for i in TRAIL_COUNT:
		var star := _star()
		star.set_as_top_level(true)
		trail.append(star)
		ages.append(2.0)
	for i in 3:
		var ring := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2.ONE * body_height * (.92+i*.23)
		ring.mesh = mesh
		var material := ShaderMaterial.new()
		material.shader = OutfitVFX.GlyphShader
		material.set_shader_parameter("tint",COLORS[role].lerp(Color("#fff1ce"),i*.20))
		material.set_shader_parameter("face_camera",false)
		material.set_shader_parameter("shape",1 if i == 0 else 2)
		material.set_shader_parameter("opacity",.40-i*.08)
		ring.material_override = material
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position.y = .04+i*.025
		ring.rotation.x = -PI*.5
		add_child(ring)
		rings.append(ring)
	visible = false
	set_process(false)

func _star() -> Sprite3D:
	var star := Sprite3D.new()
	star.texture = glint_texture
	star.pixel_size = body_height*.30/64.0
	star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	star.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.modulate = COLORS[role]
	add_child(star)
	return star

func set_tier(value: int) -> void:
	if tier == value: return
	tier = value
	orbit_limit = [0,2,5,8][tier]
	trail_limit = [0,5,10,16][tier]
	for star in orbit: star.hide()
	for star in trail: star.hide()
	for i in rings.size(): rings[i].visible = i < [0,0,1,3][tier]
	cursor = 0
	for i in ages.size(): ages[i] = 2.0
	next_trail = 0.0
	set_active(tier > 0)

func set_active(value: bool) -> void:
	if active == value: return
	active = value
	visible = value
	set_process(value)
	if value:
		clock = role*.39
		next_trail = 0.0
		for i in trail.size():
			ages[i] = 2.0
			trail[i].hide()
	else:
		for star in trail: star.hide()

func _process(delta: float) -> void:
	clock += delta
	for i in orbit_limit:
		orbit[i].show()
		var angle := clock*(.8 if i%2==0 else -.65)+TAU*i/orbit_limit
		orbit[i].position = Vector3(cos(angle)*body_height*(.30+tier*.06),body_height*(.28+.085*i)+sin(angle*1.4)*body_height*.09,sin(angle)*body_height*.20)
		orbit[i].modulate = Color(COLORS[role],.5+.45*sin(clock*3+i*1.3)*sin(clock*3+i*1.3))
		orbit[i].scale = Vector3.ONE*(.40+tier*.13+.25*sin(clock*2.2+i))
	for i in rings.size():
		rings[i].scale = Vector3.ONE*(1.0+.045*sin(clock*1.8+i*PI))
		(rings[i].material_override as ShaderMaterial).set_shader_parameter("roll",clock*(.16 if i%2==0 else -.22))
	next_trail -= delta
	if next_trail <= 0.0:
		next_trail += [.3,.23,.13,.075][tier]
		var star := trail[cursor]
		var angle := clock*5.7+cursor
		star.global_position = global_position+Vector3(cos(angle)*body_height*.36,body_height*(.15+.60*fposmod(clock*.37,1.0)),sin(angle)*body_height*.20)
		ages[cursor] = 0.0
		star.show()
		cursor = (cursor+1)%trail_limit
	for i in trail_limit:
		ages[i] += delta
		var life := ages[i]/1.1
		trail[i].visible = life < 1.0
		if life >= 1.0: continue
		trail[i].global_position.y += delta*body_height*.10
		trail[i].modulate = Color(COLORS[role],sin(life*PI)*.8)
		trail[i].scale = Vector3.ONE*(.8-life*.55)
