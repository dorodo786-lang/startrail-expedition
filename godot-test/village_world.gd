extends Node3D
const OutfitArt := preload("res://outfit_art.gd")
const AwakenedAura := preload("res://awakened_aura.gd")
const AwakenedMotion := preload("res://awakened_motion.gd")
var equipped_outfit := "base"
## Continuous village square with complete illustrated facades and grouped forecourts.
## Game movement and facility menus remain in village.gd.

const Layout := preload("res://village_layout.gd")
const Art := preload("res://village_facade_art.gd")
const BuildingArt := preload("res://village_building_art.gd")
const Dressing := preload("res://village_dressing.gd")
const SANCTUARY := preload("res://village_sanctuary.tscn")
const BOUNDARY := preload("res://village_boundary.gd")
const CREEK := preload("res://village_creek.gd")
const FACADE := preload("res://village_facade.gdshader")
const FOREST := preload("res://village_forest_backdrop.gdshader")
const GROUND := preload("res://village_art_ground.gdshader")
const SKY := preload("res://village_art_sky.gdshader")
const CONTACT := preload("res://contact_shadow.gdshader")
const ASSET_ROOT := "res://assets/village/courtyard/"
const IDLE := [preload("res://assets/party/lumea.png"), preload("res://assets/party/serin.png"), preload("res://assets/party/ciela.png"), preload("res://assets/party/rosel.png")]
const RUN := [preload("res://assets/party/lumea-run.png"), preload("res://assets/party/serin-run.png"), preload("res://assets/party/ciela-run.png"), preload("res://assets/party/rosel-run.png")]
const CAMERA_OFFSET := Vector3(0.0, 6.0, 30.0) # 11.3 degrees down, no horizontal rotation.
const CAMERA_MIN_WIDTH := 16.5
const CAMERA_MIN_HEIGHT := 16.0

var camera: Camera3D
var sun: DirectionalLight3D
var environment: Environment
var actors: Array[Node3D] = []
var sprites: Array[Sprite3D] = []
var actor_shadows: Array[Sprite3D] = []
var focus := Vector3(0, 2.5, 0.2)
var elapsed := 0.0
var destination_ring: MeshInstance3D
var static_instance_count := 0
var art_boards: Array[MeshInstance3D] = []
var facade_opacities: Array[float] = []
var facade_masks: Array[BitMap] = []
var decor_boards: Array[MeshInstance3D] = []
var decor_masks: Array[BitMap] = []
var decor_opacities: Array[float] = []
var _decor_mask_cache: Dictionary = {}
var _occlusion_hold: Dictionary = {}
var sanctuary: Node3D
var story_camera_active := false

func _ready() -> void:
	name = "VillageWorld"
	_lighting()
	_illustrated_stage()
	_party()
	camera = Camera3D.new()
	camera.name = "VillageCamera"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 30.0
	camera.near = 0.3
	camera.far = 160.0
	add_child(camera)
	camera.current = true
	# Keep the illustrated facades sharp; distant woodland gets only mild depth blur.
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 48.0
	lens.dof_blur_far_transition = 20.0
	lens.dof_blur_amount = 0.035
	camera.attributes = lens
	_position_camera()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.24
	ring.outer_radius = 0.29
	ring.rings = 24
	ring.ring_segments = 6
	var marker := StandardMaterial3D.new()
	marker.albedo_color = Color("#f3d397")
	marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	destination_ring = _mesh(self, ring, Vector3.ZERO, marker)
	destination_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	destination_ring.hide()

func _lighting() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY
	sky_material.set_shader_parameter("sky_art", load(ASSET_ROOT+"forest-backdrop.png"))
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#f1f5fa")
	environment.ambient_light_energy = 0.65
	# A neutral transform preserves the original painted palette.
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.glow_enabled = true
	environment.glow_intensity = 0.20
	environment.glow_hdr_threshold = 1.4
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.name = "AfternoonSun"
	sun.rotation_degrees = Vector3(-48, -130, 0)
	sun.light_color = Color("#fff4df")
	sun.light_energy = 0.90
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.3
	sun.shadow_opacity = 0.82
	sun.shadow_bias = 0.018
	sun.shadow_normal_bias = 0.5
	add_child(sun)

func _art_material(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("paving", load(ASSET_ROOT+"paving-tile.png"))
	mat.set_shader_parameter("terrain_atlas", load("res://assets/village/terrain/short-grass-atlas.png"))
	var courts: Array[Vector4] = []
	var approaches: Array[Vector4] = []
	for i in 12:
		var court := Layout.footprint(i).grow(0.35)
		court.size.y += 1.5
		courts.append(Vector4(court.get_center().x, court.get_center().y, court.size.x*0.5, court.size.y*0.5))
		var entrance: Vector2 = Layout.WORLD_STOPS[i]
		approaches.append(Vector4(entrance.x,(entrance.y+Layout.MAIN_STREET_Z)*.5,1.15,absf(entrance.y-Layout.MAIN_STREET_Z)*.5+.6))
	mat.set_shader_parameter("courts", courts)
	mat.set_shader_parameter("approaches", approaches)
	mat.set_shader_parameter("garden_beds", Dressing.garden_beds())
	return mat

func _mesh(parent: Node3D, shape: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node

func _group(title: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = at
	add_child(node)
	return node

func _illustrated_stage() -> void:
	var pavement := PlaneMesh.new()
	pavement.size = Vector2(220, 180)
	var ground := _mesh(self, pavement, Vector3(0, 0.10, 20), _art_material(GROUND))
	ground.name = "PaintedVillagePavement"
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var forest_material := ShaderMaterial.new()
	forest_material.shader = FOREST
	forest_material.set_shader_parameter("illustration", load(ASSET_ROOT+"forest-backdrop.png"))
	var forest := QuadMesh.new()
	forest.size = Vector2(320, 44)
	var distant := _mesh(self, forest, Vector3(0, 22.14, -26), forest_material)
	distant.name = "DistantPaintedForest"
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in Layout.WORLD_STOPS.size():
		_build_facade(i)
	_dress_village()
	var creek := CREEK.new()
	creek.ground_material = ground.material_override
	add_child(creek)
	add_child(preload("res://village_ground_detail.gd").new())
	add_child(BOUNDARY.new())
	sanctuary = SANCTUARY.instantiate()
	sanctuary.position = Vector3(Layout.CHAPEL_POSITION.x, 0, Layout.CHAPEL_POSITION.y)
	add_child(sanctuary)
	decor_boards.append(sanctuary.building)
	decor_masks.append(sanctuary.building_mask)
	decor_opacities.append(1.0)
	# Lights follow the real entrances, including the southern houses.
	for i in [0, 1, 2, 3, 8, 9, 11]:
		var point: Vector2 = Layout.WORLD_STOPS[i]
		var light := OmniLight3D.new()
		light.name = "PaintedLanternLight"
		light.position = Vector3(point.x-1.0, 1.8, point.y-0.8)
		light.light_color = Color("#ffd49b")
		light.light_energy = 0.45
		light.omni_range = 3.5
		add_child(light)

func _build_facade(index: int) -> void:
	var texture := load(Art.path(index)) as Texture2D
	var visible_rect := Art.bounds(index)
	var pixel_scale: float = Art.WIDTHS[index] / visible_rect.size.x
	var shape := QuadMesh.new()
	shape.size = texture.get_size()*pixel_scale
	var material := ShaderMaterial.new()
	material.shader = FACADE
	material.set_shader_parameter("illustration", texture)
	var point := Layout.facade_position(index)
	# Align the complete image's visible foot line; keep all PNG pixels and alpha.
	var offset_x: float = (texture.get_width()*0.5-texture.get_width()*Art.ENTRANCE_U[index])*pixel_scale
	var offset_y := (visible_rect.end.y-texture.get_height()*0.5)*pixel_scale
	var board := _mesh(self, shape, Vector3(point.x+offset_x, 0.14+offset_y, point.y), material)
	board.name = "IllustratedFacade_%02d" % index
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	BuildingArt.apply_to(board, Art.IDS[index])
	art_boards.append(board)
	facade_opacities.append(1.0)
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var mask := BitMap.new()
	mask.create_from_image_alpha(image, 0.25)
	facade_masks.append(mask)
	static_instance_count += 1
	if index < 12:
		var footprint := Layout.footprint(index)
		var shadow_shape := PlaneMesh.new()
		shadow_shape.size = Vector2(footprint.size.x+0.8, 2.5)
		var shadow := ShaderMaterial.new()
		shadow.shader = CONTACT
		var patch := _mesh(self, shadow_shape, Vector3(footprint.get_center().x, 0.115, point.y), shadow)
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _dress_village() -> void:
	for prop in Dressing.placements():
		var id: String = prop.id
		var texture := load(Dressing.asset_path(id)) as Texture2D
		var data := Dressing.metrics(id)
		var r: Array = data.visible_rect
		var visible_rect := Rect2(r[0], r[1], r[2], r[3])
		var pixel_scale: float = prop.width / visible_rect.size.x
		var shape := QuadMesh.new()
		shape.size = texture.get_size()*pixel_scale
		var material := ShaderMaterial.new()
		material.shader = FACADE
		material.set_shader_parameter("illustration", texture)
		var at: Vector2 = prop.at
		var offset := (texture.get_size()*0.5-visible_rect.get_center())*pixel_scale
		var foot: float = (visible_rect.end.y-texture.get_height()*0.5)*pixel_scale
		var board := _mesh(self, shape, Vector3(at.x+offset.x, 0.14+foot, at.y), material)
		board.name = "VillageDecor_%s_%02d" % [id, decor_boards.size()]
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id == "lamppost":
			BuildingArt.add_silhouette_shadow(board, texture)
			var contact_plane := PlaneMesh.new()
			contact_plane.size = Vector2(0.8, 0.55)
			var contact_material := ShaderMaterial.new()
			contact_material.shader = CONTACT
			var contact := _mesh(self, contact_plane, Vector3(at.x, 0.115, at.y), contact_material)
			contact.name = "LamppostContactShadow"
			contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not _decor_mask_cache.has(id):
			var image := texture.get_image()
			if image.is_compressed():
				image.decompress()
			var mask := BitMap.new()
			mask.create_from_image_alpha(image, 0.25)
			_decor_mask_cache[id] = mask
		decor_boards.append(board)
		decor_masks.append(_decor_mask_cache[id])
		decor_opacities.append(1.0)
		static_instance_count += 1
		if prop.get("light", false):
			var light := OmniLight3D.new()
			light.name = "LaneLanternLight"
			light.position = Vector3(at.x, 0.14+visible_rect.size.y*pixel_scale*0.84, at.y+0.15)
			light.light_color = Color("#ffd098")
			light.light_energy = 0.8
			light.omni_range = 6.0
			add_child(light)

func _ray_hits_art(board: MeshInstance3D, mask: BitMap, point: Vector3) -> bool:
	if board.global_position.z <= point.z+0.05 or board.global_position.z >= camera.global_position.z:
		return false
	var t := (board.global_position.z-point.z)/(camera.global_position.z-point.z)
	var hit := board.to_local(point.lerp(camera.global_position, t))
	var size: Vector2 = board.mesh.size
	var uv := Vector2(0.5+hit.x/size.x, 0.5-hit.y/size.y)
	if uv.x < 0.0 or uv.x >= 1.0 or uv.y < 0.0 or uv.y >= 1.0:
		return false
	return mask.get_bitv(Vector2i(uv*Vector2(mask.get_size())))

func _fade_occluder(board: MeshInstance3D, mask: BitMap, opacity: float, delta: float) -> float:
	var held: float = maxf(0.0, _occlusion_hold.get(board.get_instance_id(), 0.0)-delta)
	for actor in actors:
		if not actor.visible:
			continue
		# Feet, torso, shoulders and head: transparent space inside an arch is ignored.
		for offset in [Vector3(0,0.4,0), Vector3(0,1.2,0), Vector3(-0.45,1.2,0), Vector3(0.45,1.2,0), Vector3(0,2.2,0)]:
			if _ray_hits_art(board, mask, actor.global_position+offset):
				held = 0.16
				break
		if held == 0.16:
			break
	_occlusion_hold[board.get_instance_id()] = held
	var target := 0.12 if held > 0.0 else 1.0
	var result := lerpf(opacity, target, 1.0-exp(-12.0*delta))
	if board.has_meta("painted_building"):
		BuildingArt.set_visibility(board, result)
	else:
		(board.material_override as ShaderMaterial).set_shader_parameter("visibility", result)
		if board.has_node("PaintedSilhouetteShadow"):
			board.get_node("PaintedSilhouetteShadow").visible = result > 0.45
	return result

func _update_occlusion(delta: float) -> void:
	for i in art_boards.size():
		facade_opacities[i] = _fade_occluder(art_boards[i], facade_masks[i], facade_opacities[i], delta)
	for i in decor_boards.size():
		decor_opacities[i] = _fade_occluder(decor_boards[i], decor_masks[i], decor_opacities[i], delta)


func _party() -> void:
	for i in 4:
		var actor := _group("PartyMember%d" % i, Vector3(0, 0.14, 6))
		var sprite := Sprite3D.new()
		sprite.name = "Sprite"
		sprite.texture = IDLE[i]
		sprite.hframes = 3
		sprite.vframes = 2
		sprite.pixel_size = 0.0105
		sprite.position.y = 120.0 * sprite.pixel_size
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.alpha_scissor_threshold = 0.35
		# Preserve the painted character palette as the sun moves behind the cards.
		sprite.shaded = false
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.add_child(sprite)
		# A fixed card casts a stable silhouette instead of turning toward the
		# light during the shadow pass along with the visible billboard.
		var silhouette := sprite.duplicate() as Sprite3D
		silhouette.name = "DirectionalSilhouetteShadow"
		silhouette.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		silhouette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		actor.add_child(silhouette)
		actor_shadows.append(silhouette)
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.2, 0.7)
		var shadow := ShaderMaterial.new()
		shadow.shader = CONTACT
		var contact := _mesh(actor, plane, Vector3(0, 0.01, 0), shadow)
		contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actors.append(actor)
		sprites.append(sprite)


func update_actor(index: int, point: Vector2, moving: bool, time: float, horizontal: float) -> void:
	actors[index].position = Vector3(point.x, Layout.walk_height(point), point.y)
	var sprite := sprites[index]
	sprite.pixel_size = .0105
	sprite.position.y = 120 * .0105
	sprite.offset = Vector2.ZERO
	sprite.vframes = 2
	var art: Texture2D = RUN[index] if moving else IDLE[index]
	if sprite.texture != art:
		sprite.texture = art
		sprite.hframes = 4 if moving else 3
	sprite.frame = int(time) % 8 if moving else 0
	if absf(horizontal) > 0.0001:
		sprite.flip_h = horizontal < 0.0
	if equipped_outfit == "top_awakened":
		AwakenedMotion.play(sprite,index,2.34,"run" if moving else "idle",get_process_delta_time())
	else:
		AwakenedMotion.disable(sprite)
	if equipped_outfit != "base" and equipped_outfit != "top_awakened":
		OutfitArt.apply(sprite,index,equipped_outfit,2+int(time)%4 if moving else int(Time.get_ticks_msec()/600.0)%2,2.34)
	AwakenedAura.sync_outfit(sprite,index,2.34,equipped_outfit)
	var silhouette := actor_shadows[index]
	silhouette.pixel_size = sprite.pixel_size
	silhouette.offset = sprite.offset
	silhouette.position.y = sprite.position.y
	if silhouette.texture != sprite.texture:
		silhouette.texture = sprite.texture
		silhouette.hframes = sprite.hframes
		silhouette.vframes = sprite.vframes
	silhouette.frame = sprite.frame
	silhouette.flip_h = sprite.flip_h

func follow(point: Vector2, delta: float, snap: bool = false) -> void:
	if story_camera_active:
		return
	# Widen the shot only after leaving the east gate for the separate chapel court.
	var target := Vector3(point.x, 2.5+1.5*smoothstep(46.0,60.0,point.x), point.y-4.0)
	# Center the wider awakened formation so the rightmost wings also fit portrait screens.
	if equipped_outfit == "top_awakened": target.x += 1.55
	focus = target if snap else focus.lerp(target, 1.0-exp(-5.5*delta))
	_position_camera()

func configure_camera(view_size: Vector2) -> void:
	if story_camera_active or view_size.y <= 0.0:
		return
	# Keep character scale readable in portrait and maintain the low shot in landscape.
	var height := CAMERA_MIN_HEIGHT+8.0*smoothstep(46.0,60.0,focus.x)
	# Independent full-spread wings need a little extra portrait margin.
	var minimum_width := 18.5 if equipped_outfit == "top_awakened" else CAMERA_MIN_WIDTH
	var width := maxf(minimum_width, height * view_size.x / view_size.y)
	camera.fov = rad_to_deg(2.0 * atan(width / (2.0 * CAMERA_OFFSET.length())))

func _position_camera() -> void:
	camera.position = focus + CAMERA_OFFSET
	camera.look_at(focus)
	configure_camera(get_viewport().get_visible_rect().size)

func ground_point(screen: Vector2) -> Vector2:
	var hit: Variant = Plane(Vector3.UP, 0.14).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit == null:
		return Vector2.INF
	return Vector2(hit.x, hit.z)

func ground_direction(screen_direction: Vector2) -> Vector2:
	var right := Vector2(camera.global_basis.x.x, camera.global_basis.x.z).normalized()
	var down := Vector2(camera.global_basis.z.x, camera.global_basis.z.z).normalized()
	return right * screen_direction.x + down * screen_direction.y

func marker_position(index: int) -> Vector2:
	var point: Vector2 = Layout.WORLD_STOPS[index]
	var position_3d := Vector3(point.x+Art.center_offset(index), Art.height(index)+0.5, Layout.facade_position(index).y)
	if camera.is_position_behind(position_3d):
		return Vector2(-10000,-10000)
	return camera.unproject_position(position_3d)

func marker_obscured(index: int) -> bool:
	var point := Layout.facade_position(index)
	var target := Vector3(point.x+Art.center_offset(index), Art.height(index)+0.5, point.y)
	for i in art_boards.size():
		if i == index or facade_opacities[i] < 0.45:
			continue
		if _ray_hits_art(art_boards[i], facade_masks[i], target):
			return true
	for i in decor_boards.size():
		if decor_opacities[i] >= 0.45 and _ray_hits_art(decor_boards[i], decor_masks[i], target):
			return true
	return false

func show_destination(point: Vector2, enabled: bool) -> void:
	destination_ring.visible = enabled
	destination_ring.position = Vector3(point.x, Layout.walk_height(point)+.01, point.y)

func _process(delta: float) -> void:
	elapsed += delta
	if camera != null:
		_update_occlusion(delta)
	if destination_ring != null and destination_ring.visible:
		destination_ring.scale = Vector3.ONE * (1.0 + sin(elapsed*4.0)*0.12)
