extends Node3D

signal ultimate_impact(role: int, focus: Vector2)

const PARTY_ART := [
	preload("res://assets/party/lumea.png"),
	preload("res://assets/party/serin.png"),
	preload("res://assets/party/ciela.png"),
	preload("res://assets/party/rosel.png"),
]
const OutfitArt := preload("res://outfit_art.gd")
const AwakenedAura := preload("res://awakened_aura.gd")
const AwakenedMotion := preload("res://awakened_motion.gd")
const PARTY_RUN := [
	preload("res://assets/party/lumea-run.png"),
	preload("res://assets/party/serin-run.png"),
	preload("res://assets/party/ciela-run.png"),
	preload("res://assets/party/rosel-run.png"),
]
const PARTY_SKILLS := [
	preload("res://assets/party/lumea-skills.png"),
	preload("res://assets/party/serin-skills.png"),
	preload("res://assets/party/ciela-skills.png"),
	preload("res://assets/party/rosel-skills.png"),
]
const CELL_SIZE := 320
const FOOT_Y := 280.0
const RUN_FRAME_COUNT := 8
const PARTY_PIXEL_SIZE := 0.0164
const PARTY_FOOT_OFFSET := (FOOT_Y - CELL_SIZE * 0.5) * PARTY_PIXEL_SIZE
const SLIME_WIDTH := 2.07
const MAGE_LAUNCH_HEIGHT := 2.20
const BASIC_POSE_ROWS := [0, 0, 0, 3]
const SLIME := preload("res://assets/slime-soft.png")
const IMPACT_ATLAS := preload("res://assets/vfx/impact.png")
const CONTACT_SHADOW_SHADER := preload("res://contact_shadow.gdshader")
const WARNING_SHADER := preload("res://battle_warning.gdshader")
const WARNING_TEXTURE := preload("res://assets/vfx/flow_gold.png")
const Skirmish := preload("res://skirmish.gd")
const Stages := preload("res://forest_stages.gd")
const EnemyAnimation := preload("res://enemy_animation.gd")
const Skills := preload("res://skills.gd")
const SkillEffects := preload("res://skill_effects.gd")
const LootEffects := preload("res://loot_effects.gd")
const EnemyHealthBar := preload("res://enemy_health_bar.gd")
const ENEMY_START := -22.0
const ENEMY_STOP := -4.2
const TRAVEL_SPEED := 5.6
const RUN_RATE := 11.5
const RING_SEGMENTS := 40
const RING_LIFT := 0.055
const RING_WIDTH := 0.26
const REFERENCE_VIEW := Vector2(1080.0, 1306.0)
const CAMERA_MIN_WIDTH := 12.35
const CAMERA_MIN_HEIGHT := 7.8

var story_active := false
var story_speaker := 4
var story_emotion := ""
var story_time := 0.0
var story_line_time := 0.0
var story_exit := 0.0
var story_dialog_top := .70
var story_transfer := 0.0
var story_star: Sprite3D

var distance := 0.0
var enemy_depth := ENEMY_START
var walking := true
var animation_time := 0.0
var skirmish := Skirmish.new()
var encounter_count := 0
var party_sprites: Array[Sprite3D] = []
var run_times := PackedFloat32Array()
var enemy_sprites: Array[Sprite3D] = []
var enemy_markers: Array[MeshInstance3D] = []
var enemy_health_bars: Array[EnemyHealthBar] = []
var sparks: Array[GPUParticles3D] = []
var spark_cursor := 0
var skill_effects := SkillEffects.new()
var loot_effects := LootEffects.new()
var ring_directions := PackedVector2Array()
var shadow_mesh := PlaneMesh.new()
var shadow_material := ShaderMaterial.new()
var _camera_rest_position := Vector3.ZERO
var _hud_top := 0.0
var _hud_bottom := 0.0
var stage_data: Dictionary = Stages.entry(0)
var _enemy_animation_times := PackedFloat32Array()
var _map_index := -1

@onready var camera: Camera3D = $Camera3D
@onready var horizon: ColorRect = $BackdropLayer/Horizon
@onready var background_material: ShaderMaterial = horizon.material
@onready var party_root: Node3D = $Party
@onready var enemies_root: Node3D = $Enemies
@onready var effects_root: Node3D = $Effects


func _ready() -> void:
	background_material = background_material.duplicate()
	horizon.material = background_material
	camera.position.y = 7.9
	camera.look_at(Vector3(1.20, 1.98, -0.85))
	_camera_rest_position = camera.position
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_canvas_max_layer = horizon.get_parent().layer
	environment.glow_enabled = true
	environment.glow_intensity = 0.30
	environment.glow_hdr_threshold = 1.12
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	shadow_mesh.size = Vector2.ONE
	shadow_material.shader = CONTACT_SHADOW_SHADER
	shadow_material.render_priority = -50
	for i in RING_SEGMENTS:
		ring_directions.append(Vector2.from_angle(TAU * i / RING_SEGMENTS))
	for i in skirmish.allies.size():
		var member := Node3D.new()
		party_root.add_child(member)
		_add_shadow(member, Vector2(0.60, 0.33))
		var sprite := _add_sprite(member, PARTY_ART[i], PARTY_PIXEL_SIZE)
		sprite.hframes = 3
		sprite.vframes = 2
		sprite.position.y = PARTY_FOOT_OFFSET
		sprite.alpha_scissor_threshold = 0.37
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		party_sprites.append(sprite)
		run_times.append(i * 1.75)
	for i in Skirmish.ENEMY_COUNT:
		var actor := Node3D.new()
		enemies_root.add_child(actor)
		var size_factor := 1.0 + 0.045 * (i % 3)
		_add_shadow(actor, Vector2(0.56, 0.32) * size_factor)
		var sprite := _add_sprite(actor, SLIME, SLIME_WIDTH * size_factor / SLIME.get_width())
		sprite.alpha_scissor_threshold = 0.30
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		enemy_sprites.append(sprite)
		_enemy_animation_times.append(i * .13)
		enemy_markers.append(_create_warning())
	_create_enemy_health_bars()
	effects_root.add_child(skill_effects)
	effects_root.add_child(loot_effects)
	_create_spark_pool()
	var star_texture: Texture2D = preload("res://assets/village/south/rainbow-star.png")
	story_star = _add_sprite(self,star_texture,1.65/float(star_texture.get_height()))
	story_star.name = "RecoveredStoryStar"
	story_star.no_depth_test = true
	story_star.alpha_scissor_threshold = .25
	story_star.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	story_star.hide()
	skirmish.impact.connect(_show_hit)
	skirmish.skill_cast.connect(_show_skill)
	skirmish.magic_landed.connect(_show_magic_impact)
	skirmish.basic_attack.connect(_show_basic_attack)
	skirmish.loot_dropped.connect(_show_loot)
	get_viewport().size_changed.connect(_update_camera_framing)
	_update_camera_framing()
	_update_terrain_view()


func set_hud_margins(top: float, bottom: float) -> void:
	_hud_top = clampf(top,0.0,.22)
	_hud_bottom = clampf(bottom,0.0,.52)
	_update_camera_framing()


func _update_camera_framing() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	# A low side view keeps the battle on the painted ledge. Fit the action
	# between HUD regions, with a larger cast than the previous distant view.
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	var usable_height := maxf(.5,1.0-_hud_top-maxf(_hud_bottom,.292))
	var minimum_width := 13.4 if stage_data.boss else CAMERA_MIN_WIDTH
	var minimum_height := 13.2 if stage_data.boss else CAMERA_MIN_HEIGHT
	if stage_data.boss and view.x > view.y:
		# Keep tall wings and the boss health bar below the landscape HUD.
		minimum_height = maxf(minimum_height, float(Stages.MONSTERS[stage_data.enemies[0]].get("wide_camera_height",minimum_height)))
	camera.size = maxf(13.4,15.0*view.aspect()) if story_active else maxf(minimum_width, minimum_height * view.aspect()/usable_height)
	var visible_height := camera.size/view.aspect()
	var front_extent := Skirmish.FIELD_FRONT*absf(camera.basis.y.x)/visible_height
	var field_center := minf(.63, 1.0-_hud_bottom-front_extent-.018)
	camera.position = _camera_rest_position+camera.basis.y*(visible_height*(field_center-.5)-_camera_rest_position.dot(camera.basis.y))
	background_material.set_shader_parameter("camera_width", camera.size)
	# Short portrait displays reserve more height for named skill cards.
	background_material.set_shader_parameter("hud_road_shift",minf(0.0,.40-_hud_bottom))
	# Bars follow projected actor scale, including half-resolution rendering.
	var actor_scale := (view.x / camera.size) / (REFERENCE_VIEW.x / CAMERA_MIN_WIDTH)
	for i in enemy_health_bars.size():
		var species: String = skirmish.enemies[i].species
		var body_scale := clampf(EnemyAnimation.body_width(species) / SLIME_WIDTH, .4, 2.4) if not species.is_empty() else 1.0
		enemy_health_bars[i].set_view_scale(actor_scale * body_scale)
	_update_enemy_health_bars()


func _process(delta: float) -> void:
	animation_time += delta
	skill_effects.set_outfit(skirmish.party_progress.visual_outfit())
	if story_active:
		_animate_story(delta)
		return
	for i in skirmish.party_size:
		var sprite := party_sprites[i]
		var member := skirmish.allies[i]
		sprite.modulate = Color.WHITE if member.health > 0 else Color("#737383")
		sprite.position.y = PARTY_FOOT_OFFSET
		sprite.pixel_size = .0164
		sprite.offset = Vector2.ZERO
		sprite.rotation.z = 0.0
		if not walking and member.casting >= 0:
			var is_basic := member.casting == Skills.BASIC_ATTACK
			var row := int(BASIC_POSE_ROWS[i]) if is_basic else member.casting
			_set_party_frame(sprite, PARTY_SKILLS[i], 3, 5, row * 3)
			_face_movement(sprite, member.aim - member.position)
			var duration := float(Skills.BASIC_ATTACKS[i].cast if is_basic else Skills.SETS[i][member.casting].cast)
			var load := clampf(1.0 - member.windup / duration, 0.0, 1.0)
			sprite.rotation.z = (-1.0 if sprite.flip_h else 1.0) * load * 0.075
		elif not walking and member.recovery > 0.0 and member.released_skill >= 0:
			var ultimate := member.released_skill == Skills.ULTIMATE
			var is_basic := member.released_skill == Skills.BASIC_ATTACK
			var duration := Skirmish.ULTIMATE_RECOVERY if ultimate else Skirmish.SKILL_RECOVERY
			if is_basic:
				duration = Skirmish.BASIC_RECOVERY
			var row := int(BASIC_POSE_ROWS[i]) if is_basic else member.released_skill
			var progress := 1.0 - clampf(member.recovery / duration, 0.0, 1.0)
			var pose := 1 if progress < 0.55 else 2
			_set_party_frame(sprite, PARTY_SKILLS[i], 3, 5, row * 3 + pose)
			_face_movement(sprite, member.aim - member.position)
			if ultimate:
				sprite.position.y += sin(progress * PI) * 0.36
		elif not walking and member.guarding:
			_set_party_frame(sprite, PARTY_SKILLS[i], 3, 5, 7)
		else:
			var moving := walking or member.movement.length_squared() > 0.00001
			if moving and member.health > 0:
				run_times[i] = fposmod(run_times[i] + delta * RUN_RATE, RUN_FRAME_COUNT)
				_set_party_frame(sprite, PARTY_RUN[i], 4, 2, int(run_times[i]))
			else:
				_set_party_frame(sprite, PARTY_ART[i], 3, 2, 0)
			var motion := member.movement + (Vector2(0.0, -0.08) if walking else Vector2.ZERO)
			_face_movement(sprite, motion)
		if skirmish.party_progress.is_awakened():
			var state := "idle"
			var progress := 0.0
			if member.health <= 0:
				state = "dead"
			elif not walking and member.casting >= 0:
				state = "cast"
				var duration := float(Skills.BASIC_ATTACKS[i].cast if member.casting == Skills.BASIC_ATTACK else Skills.SETS[i][member.casting].cast)
				progress = clampf(1.0-member.windup/duration,0,1)
			elif not walking and member.recovery > 0 and member.released_skill >= 0:
				state = "strike"
				var duration := Skirmish.BASIC_RECOVERY if member.released_skill == Skills.BASIC_ATTACK else (Skirmish.ULTIMATE_RECOVERY if member.released_skill == Skills.ULTIMATE else Skirmish.SKILL_RECOVERY)
				progress = clampf(1.0-member.recovery/duration,0,1)
			elif not walking and member.guarding: state = "guard"
			elif walking or member.movement.length_squared() > .00001: state = "run"
			AwakenedMotion.play(sprite,i,3.65,state,delta,progress)
		else:
			AwakenedMotion.disable(sprite)
		if skirmish.party_progress.equipped != "base" and not skirmish.party_progress.is_awakened():
			var pose := int(animation_time*2.0)%2
			if not walking and (member.casting >= 0 or member.guarding): pose = 6
			elif not walking and member.recovery > 0.0 and member.released_skill >= 0: pose = 7
			elif walking or member.movement.length_squared() > .00001: pose = 2 + int(run_times[i]) % 4
			OutfitArt.apply(sprite,i,skirmish.party_progress.visual_outfit(),pose,3.65)
		AwakenedAura.sync_outfit(sprite,i,3.65,skirmish.party_progress.visual_outfit(),member.health > 0)

	for i in enemy_sprites.size():
		var mob := skirmish.enemies[i]
		var sprite := enemy_sprites[i]
		if mob.health <= 0:
			continue
		var moving := walking or mob.movement.length_squared() > 0.00001
		_enemy_animation_times[i] += delta
		if mob.windup > 0 or mob.recovery > 0:
			_face_movement(sprite, mob.aim - mob.position)
		elif moving:
			_face_movement(sprite, mob.movement)
		var frame := EnemyAnimation.frame_for(mob, moving, _enemy_animation_times[i])
		EnemyAnimation.apply(sprite, mob.species, frame)
		var base_color := Color("#bbd3f2") if mob.species == "slime" and skirmish.enemy_is_ranged(i) else Color.WHITE
		sprite.modulate = Color("#ffc16d") if mob.aoe_windup > 0.0 else Color("#ffcead") if mob.windup > 0.0 else Color("#c6c3f6") if mob.stun > 0.0 else base_color

	_update_enemy_health_bars()


func _create_enemy_health_bars() -> void:
	var overlay := CanvasLayer.new()
	overlay.name = "EnemyHealthBars"
	overlay.layer = 2
	add_child(overlay)
	for i in enemy_sprites.size():
		var bar := EnemyHealthBar.new()
		bar.hide()
		overlay.add_child(bar)
		enemy_health_bars.append(bar)


func _update_enemy_health_bars() -> void:
	for i in enemy_health_bars.size():
		var bar := enemy_health_bars[i]
		var sprite := enemy_sprites[i]
		var mob := skirmish.enemies[i]
		if story_active or mob.health <= 0 or not sprite.is_visible_in_tree():
			bar.hide()
			continue
		var top := sprite.global_position + Vector3.UP * (_enemy_body_height(sprite) * 0.5 + 0.10)
		if camera.is_position_behind(top):
			bar.hide()
			continue
		bar.place(camera.unproject_position(top), float(mob.health) / float(mob.max_health))


func _enemy_body_height(sprite: Sprite3D) -> float:
	return sprite.texture.get_height() * sprite.pixel_size * sprite.scale.y


func _set_party_frame(sprite: Sprite3D, atlas: Texture2D, columns: int, rows: int, index: int) -> void:
	if sprite.texture != atlas:
		sprite.texture = atlas
		sprite.hframes = columns
		sprite.vframes = rows
	sprite.frame = index


func _face_movement(sprite: Sprite3D, motion: Vector2) -> void:
	var screen_x := camera.global_basis.x.dot(Vector3(motion.x, 0.0, motion.y))
	if absf(screen_x) > 0.008:
		sprite.flip_h = screen_x < 0.0


func set_party_size(count: int) -> void:
	skirmish.set_party_size(count)
	for i in party_sprites.size():
		party_sprites[i].get_parent().visible = i < count
	if count == 1:
		skill_effects.clear()
	if not enemy_sprites.is_empty():
		_update_combatants()


func advance(delta: float) -> bool:
	var step := minf(TRAVEL_SPEED * delta, ENEMY_STOP - enemy_depth)
	distance += step
	enemy_depth += step
	skirmish.march(enemy_depth, delta)
	_update_terrain_view()
	walking = enemy_depth < ENEMY_STOP
	return not walking


func load_stage(data: Dictionary) -> void:
	stage_data = data.duplicate(true)
	if _map_index != int(data.map_index):
		_map_index = int(data.map_index)
		background_material.set_shader_parameter("stage_art", load(data.background))
		distance = 0.0
	reset_enemy()
	_update_camera_framing()
	_update_terrain_view()


func _apply_enemy_art() -> void:
	for i in enemy_sprites.size():
		var mob := skirmish.enemies[i]
		if mob.species.is_empty():
			continue
		var sprite := enemy_sprites[i]
		sprite.flip_h = false
		_enemy_animation_times[i] = i * .13
		EnemyAnimation.apply(sprite, mob.species, 0)
		var shadow := sprite.get_parent().get_child(0) as MeshInstance3D
		var size_factor := EnemyAnimation.body_width(mob.species) / SLIME_WIDTH
		shadow.scale = Vector3(1.12 * size_factor, 1.0, 0.64 * size_factor)


func reset_enemy() -> void:
	enemy_depth = ENEMY_START
	var side := 1.0 if encounter_count % 2 == 0 else -1.0
	encounter_count += 1
	skirmish.reset_encounter(enemy_depth, side, stage_data.enemies, stage_data.balance)
	_apply_enemy_art()
	skill_effects.clear()
	walking = true
	_update_combatants()


func fight(delta: float) -> void:
	skill_effects.set_outfit(skirmish.party_progress.visual_outfit())
	skirmish.advance(delta)
	_update_combatants()
	if skirmish.bolt_left > 0.0:
		var ratio := 1.0 - skirmish.bolt_left / skirmish.bolt_duration
		var origin := _world_position(skirmish.bolt_from) + Vector3.UP * MAGE_LAUNCH_HEIGHT
		var aim := _world_position(skirmish.bolt_aim) + Vector3.UP * 0.90
		skill_effects.show_projectile(skirmish.bolt_skill, origin, aim, ratio)
	else:
		skill_effects.hide_projectile()


func finish_fight() -> void:
	skirmish.finish_encounter()
	for marker in enemy_markers:
		marker.hide()
	skill_effects.hide_projectile()


func _show_hit(at: Vector2, role: int) -> void:
	skill_effects.play_hit(role,_world_position(at))
	var emitter := sparks[spark_cursor]
	spark_cursor = (spark_cursor + 1) % sparks.size()
	var hit_height := 1.02 if role < 0 else 0.81
	var hit := _world_position(at) + Vector3.UP * hit_height
	emitter.position = hit + camera.basis.z * 0.36
	emitter.restart()


func _show_loot(at: Vector2, coins: int, candy: int) -> void:
	loot_effects.play(_world_position(at), coins, candy)


func _show_basic_attack(role: int, origin: Vector2, target: Skirmish.Fighter, flight_time: float) -> void:
	var target_position := func() -> Vector3: return _world_position(target.position)
	skill_effects.play_basic(role, _world_position(origin), target_position, flight_time)


func _show_skill(role: int, index: int, origin: Vector2, aim: Vector2) -> void:
	var recipients: Array[Vector3] = []
	if role == Skirmish.Role.BUFFER or role == Skirmish.Role.HEALER:
		for i in skirmish.party_size:
			var member := skirmish.allies[i]
			if role == Skirmish.Role.HEALER and index == 1 and member.position.distance_to(aim) > 2.9:
				continue
			if member.health > 0:
				recipients.append(_world_position(member.position))
	var cast_from := _world_position(origin)
	var target := _world_position(aim)
	skill_effects.play(role, index, cast_from, target, recipients)
	if index == Skills.ULTIMATE and role != Skirmish.Role.MAGE:
		_show_ultimate_impact(role, target if role == Skirmish.Role.GUARD else cast_from)


func _show_magic_impact(index: int, aim: Vector2) -> void:
	var target := _world_position(aim)
	skill_effects.magic_landed(index, target)
	if index == Skills.ULTIMATE:
		_show_ultimate_impact(Skirmish.Role.MAGE, target)


func _show_ultimate_impact(role: int, at: Vector3) -> void:
	var area := get_viewport().get_visible_rect().size
	if area.x > 0.0 and area.y > 0.0:
		var center := camera.unproject_position(at + Vector3.UP * 1.5) / area
		ultimate_impact.emit(role, center.clamp(Vector2(0.05, 0.05), Vector2(0.95, 0.95)))


func _update_terrain_view() -> void:
	background_material.set_shader_parameter("travel", distance)
	_update_combatants()


func _update_combatants() -> void:
	for i in skirmish.party_size:
		var actor := party_sprites[i].get_parent() as Node3D
		actor.position = _world_position(skirmish.allies[i].position)
	for i in enemy_sprites.size():
		var mob := skirmish.enemies[i]
		var actor := enemy_sprites[i].get_parent() as Node3D
		actor.visible = mob.health > 0
		if actor.visible:
			actor.position = _world_position(mob.position)
		_update_warning(enemy_markers[i], mob.aim, mob.windup if actor.visible else 0.0)


func _world_position(at: Vector2) -> Vector3:
	return Vector3(at.x, 0.0, at.y)


func _update_warning(marker: MeshInstance3D, at: Vector2, windup: float) -> void:
	marker.visible = windup > 0.0
	if not marker.visible:
		return
	var material := marker.material_override as ShaderMaterial
	material.set_shader_parameter("intensity", 1.0 - clampf(windup / Skirmish.ENEMY_WINDUP, 0.0, 1.0))
	if marker.get_meta("field_center", Vector2.INF) == at:
		return
	marker.position = _world_position(at)
	marker.set_meta("field_center", at)
	_draw_warning(marker, Skirmish.ENEMY_HIT_RADIUS)


func _create_warning() -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = WARNING_SHADER
	material.set_shader_parameter("wisps", WARNING_TEXTURE)
	var marker := _add_mesh(effects_root, ImmediateMesh.new(), material, Vector3.ZERO)
	marker.hide()
	return marker


func _draw_warning(marker: MeshInstance3D, radius: float) -> void:
	var mesh := marker.mesh as ImmediateMesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var inner_radius := radius - RING_WIDTH
	for i in RING_SEGMENTS + 1:
		var direction := ring_directions[i % RING_SEGMENTS]
		var along := float(i) / RING_SEGMENTS
		mesh.surface_set_uv(Vector2(along, 0.0))
		mesh.surface_add_vertex(Vector3(direction.x * inner_radius, RING_LIFT, direction.y * inner_radius))
		mesh.surface_set_uv(Vector2(along, 1.0))
		mesh.surface_add_vertex(Vector3(direction.x * radius, RING_LIFT, direction.y * radius))
	mesh.surface_end()


func _add_sprite(parent: Node3D, texture: Texture2D, units_per_pixel: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = units_per_pixel
	sprite.position.y = texture.get_height() * units_per_pixel * 0.5
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)
	return sprite


func _add_shadow(parent: Node3D, radii: Vector2) -> void:
	var shadow := _add_mesh(parent, shadow_mesh, shadow_material, Vector3(0.0, 0.045, 0.0))
	shadow.scale = Vector3(radii.x * 2.0, 1.0, radii.y * 2.0)


func _create_spark_pool() -> void:
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3.UP
	motion.spread = 85.0
	motion.initial_velocity_min = 0.9
	motion.initial_velocity_max = 2.1
	motion.gravity = Vector3.DOWN * 1.4
	motion.scale_min = 0.50
	motion.scale_max = 0.88
	motion.angle_min = -180.0
	motion.angle_max = 180.0
	motion.anim_speed_min = 1.0
	motion.anim_speed_max = 1.0

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.particles_anim_h_frames = 4
	material.particles_anim_v_frames = 2
	material.particles_anim_loop = false
	material.albedo_texture = IMPACT_ATLAS
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(1.02, 1.02)
	spark_mesh.material = material

	for i in 5:
		var emitter := GPUParticles3D.new()
		emitter.amount = 3
		emitter.lifetime = 0.36
		emitter.one_shot = true
		emitter.explosiveness = 1.0
		emitter.emitting = false
		emitter.process_material = motion
		emitter.draw_pass_1 = spark_mesh
		emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		effects_root.add_child(emitter)
		sparks.append(emitter)


func _add_mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func begin_story() -> void:
	story_active = true
	_update_camera_framing()
	story_time = 0.0
	story_exit = 0.0
	story_transfer = 0.0
	walking = false
	skill_effects.clear()
	for marker in enemy_markers: marker.hide()
	for bar in enemy_health_bars: bar.hide()
	for particle in sparks: particle.emitting = false
	_animate_story(0.0)

func story_line(speaker: int, emotion: String) -> void:
	story_speaker = speaker
	story_emotion = emotion
	story_line_time = 0.0
	if emotion == "trade": story_transfer = .001

func _story_ground(at: Vector2) -> Vector3:
	var pixel := get_viewport().get_visible_rect().size * at
	var point = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))
	return point if point != null else Vector3.ZERO

func _animate_story(delta: float) -> void:
	story_time += delta
	story_line_time += delta
	if story_emotion == "leave": story_exit += delta
	if story_transfer > 0: story_transfer += delta
	var shift := minf(0.0,story_dialog_top-.70)
	var feet := [Vector2(.14,.59+shift),Vector2(.31,.60+shift),Vector2(.21,.66+shift),Vector2(.39,.67+shift)]
	for i in skirmish.party_size:
		var sprite := party_sprites[i]
		var actor := sprite.get_parent() as Node3D
		actor.show()
		actor.position = _story_ground(feet[i]+Vector2(story_exit*.65,0))
		sprite.modulate = Color.WHITE
		sprite.flip_h = false
		sprite.rotation.z = 0.0
		sprite.pixel_size = PARTY_PIXEL_SIZE
		sprite.offset = Vector2.ZERO
		sprite.position.y = PARTY_FOOT_OFFSET
		_set_party_frame(sprite,PARTY_RUN[i] if story_exit>0 else PARTY_ART[i],4 if story_exit>0 else 3,2,int(story_time*RUN_RATE)%8 if story_exit>0 else 0)
		if skirmish.party_progress.is_awakened():
			AwakenedMotion.play(sprite,i,3.65,"run" if story_exit>0 else "idle",delta,0)
		else:
			AwakenedMotion.disable(sprite)
			if skirmish.party_progress.equipped != "base":
				OutfitArt.apply(sprite,i,skirmish.party_progress.visual_outfit(),2+int(story_time*8)%4 if story_exit>0 else int(story_time*2)%2,3.65)
		AwakenedAura.sync_outfit(sprite,i,3.65,skirmish.party_progress.visual_outfit())
		if i == story_speaker:
			sprite.position.y += absf(sin(story_line_time*7))* (.32 if story_emotion in ["shout","cheer"] else .09)
	for i in enemy_sprites.size():
		var sprite := enemy_sprites[i]
		var actor := sprite.get_parent() as Node3D
		actor.visible = i==0
		if i>0: continue
		var species: String = stage_data.enemies[0]
		var rest_rate := .8 if story_emotion == "lazy" else 3.5
		var frame := 8+int(story_line_time*3)%2 if story_speaker==4 and story_emotion=="shout" else int(story_time*rest_rate)%4
		if story_exit > 0: frame = 4+int(story_exit*4)%4
		var boss_x := .69 if species == "prism_crab" else (.73 if species == "boulder_king" else .77)
		if species == "gale_griffin": boss_x = .70
		if species == "black_dragon": boss_x = .67
		if species == "king_carrot": boss_x = .72
		actor.position = _story_ground(Vector2(boss_x+minf(story_exit,.3)*.4,.65+shift))
		EnemyAnimation.apply(sprite,species,frame)
		sprite.flip_h = true
		sprite.modulate = Color.WHITE
		sprite.rotation.z = sin(story_line_time*13)*.018 if story_speaker==4 and story_emotion=="hurt" else 0.0
	story_star.visible = stage_data.story_key == "carrot_trade"
	if story_star.visible:
		var from := _story_ground(Vector2(.61,.62+shift)) + Vector3.UP * 2.0
		var to: Vector3 = party_sprites[0].get_parent().position + Vector3.UP * 2.1
		var amount := smoothstep(0.0,1.0,clampf(story_transfer/.8,0.0,1.0))
		story_star.position = from.lerp(to,amount) + Vector3.UP * sin(amount*PI)*.8

func end_story() -> void:
	story_active = false
	if is_instance_valid(story_star): story_star.hide()
	_update_camera_framing()
	for sprite in enemy_sprites: sprite.rotation.z = 0.0
	_update_combatants()
