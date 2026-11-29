extends Control
## Return the original chapel star in the live village, then release normal play.
signal finished

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const STAGES := [
	{"id":"arrival", "speaker":"", "text":"별길여행단이 마을로 돌아왔다.\n이번에는 별도 함께였다.", "duration":3.2, "actor":-1},
	{"id":"home", "speaker":"루메아", "text":"다 왔다! 이제 원래 있던 곳으로\n돌려놓기만 하면 돼.", "duration":0.5, "actor":0},
	{"id":"magic", "speaker":"시엘라", "text":"높은 데는 내가 맡을게.\n이번엔 떨어뜨리지 말고… 살살!", "duration":0.6, "actor":2},
	{"id":"restore", "speaker":"", "text":"별이 천천히 떠올라\n성당 꼭대기에 다시 자리를 잡았다.", "duration":5.2, "actor":-1},
	{"id":"shine", "speaker":"로젤", "text":"다시 반짝인다!\n이제 진짜 돌아온 것 같아.", "duration":1.5, "actor":3},
	{"id":"bill", "speaker":"세린", "text":"별값은 금화 두 개였지?\n그런데 우리 여행 경비는?", "duration":0.5, "actor":1},
	{"id":"expensive", "speaker":"루메아", "text":"……별보다 우리가 더 비싸졌네.", "duration":0.5, "actor":0},
	{"id":"expenses", "speaker":"시엘라", "text":"시설은 다 돌아다니고\n간식도 먹었으니까.", "duration":0.5, "actor":2},
	{"id":"dinner", "speaker":"로젤", "text":"그럼 돌아온 기념으로\n뭐 먹을까?", "duration":0.5, "actor":3},
	{"id":"accounting", "speaker":"세린", "text":"방금 정산 얘기 했는데?", "duration":0.5, "actor":1},
	{"id":"dismiss", "speaker":"루메아", "text":"정산은 내일!\n오늘은 해산!", "duration":0.7, "actor":0},
	{"id":"ending", "speaker":"별길여행단 · 여행의 끝", "text":"별은 제자리로.\n정산은 내일로.", "duration":2.5, "actor":-1},
]

var village: Control
var world: Node3D
var star: MeshInstance3D
var star_socket: Marker3D
var original_star_transform: Transform3D
var carrier: Marker3D
var star_restored := false
var stage := -1
var stage_time := 0.0
var camera_focus := Vector3(63.5,5.0,1.0)
var camera_width := 17.8
var ui: Control
var panel: Panel
var speaker: Label
var dialogue: Label
var next_button: Button
var skip_button: Button
var chapter: Label
var _tweens: Array[Tween] = []
var _effects: Array[Node3D] = []
var _walk_origins: Array[Vector2] = []
var _targets: Array[Vector2] = [Vector2(63.8,3.4),Vector2(66.2,3.4),Vector2(62.8,5.5),Vector2(67.2,5.5)]
var _reveal := 0.0
var _camera_motion: Tween
var _motion_waiting := false
var _finishing := false
var _wide_party := false

func _ready() -> void:
	name = "VillageEnding"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	world = village._world
	star = world.sanctuary.rainbow_star
	star_socket = world.sanctuary.star_socket
	original_star_transform = star.transform
	_wide_party = village._party_progress.is_awakened()
	if _wide_party:
		_targets = [Vector2(61.5,3.4),Vector2(66.6,3.4),Vector2(60.2,6.5),Vector2(68.4,6.5)]
		camera_width = 23.0
	village.set_story_controlled(true)
	world.story_camera_active = true
	village.update_party(4)
	world.show_destination(Vector2.ZERO,false)
	for i in 4:
		_walk_origins.append(_targets[i]-Vector2(7,0))
		village._feet[i] = _walk_origins[i]
		world.update_actor(i,village._feet[i],true,0,1)
	carrier = Marker3D.new()
	carrier.name = "EndingStarCarrier"
	world.add_child(carrier)
	_update_carrier()
	star.reparent(carrier,false)
	star.transform = original_star_transform
	star.position = Vector3.ZERO
	star.scale = original_star_transform.basis.get_scale() * .65
	star.show()
	star.get_node("StarLight").show()
	_build_ui()
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_begin_stage(0)

func _begin_stage(index: int) -> void:
	stage = index
	stage_time = 0.0
	_reveal = 0.0
	var beat: Dictionary = STAGES[stage]
	speaker.text = beat.speaker
	speaker.visible = not speaker.text.is_empty()
	dialogue.text = beat.text.replace("\n"," ") if ui.size.x > ui.size.y else beat.text
	dialogue.visible_characters = 0
	next_button.text = "계속하기" if stage == STAGES.size()-1 else "다음"
	next_button.disabled = true
	match String(beat.id):
		"arrival":
			_camera_to(Vector3(65,4.8,2.0),23.0 if _wide_party else 16.5,3.0)
		"restore":
			_motion_waiting = true
			# Frame the entire roof before lifting the original world object.
			_camera_to(Vector3(65.5,8.3,0),24.0 if _wide_party else 20.0,1.25).chain().tween_callback(_lift_star)
		"shine":
			_motion_waiting = true
			# Do not start the reaction until the close framing has settled.
			_camera_to(Vector3(65,5.0,3.0),23.0 if _wide_party else 14.8,1.1).chain().tween_callback(func(): _motion_waiting = false)
		"ending":
			_motion_waiting = true
			_camera_to(Vector3(65.5,8.3,0),24.0 if _wide_party else 20.0,2.0).chain().tween_callback(func(): _motion_waiting = false)
			chapter.text = "에필로그"

func _update_carrier() -> void:
	carrier.position = world.actors[0].position + Vector3(.85,1.65,.4)

func _lift_star() -> void:
	if _finishing: return
	star.reparent(world,true)
	var target := star_socket.global_transform * original_star_transform.origin
	var tween := _tween().set_parallel(true)
	tween.tween_property(star,"global_position",target,3.2)
	tween.tween_property(star,"scale",original_star_transform.basis.get_scale(),3.2)
	tween.chain().tween_callback(_seat_star)

func _seat_star() -> void:
	if _finishing: return
	_restore_star()
	_motion_waiting = false
	for i in 9:
		var glint := Sprite3D.new()
		glint.texture = preload("res://assets/village/south/rainbow-star.png")
		glint.pixel_size = .00035
		glint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		glint.shaded = false
		world.add_child(glint)
		_effects.append(glint)
		glint.global_position = star.global_position
		var angle := TAU*i/9.0
		var tween := _tween().set_parallel(true)
		tween.tween_property(glint,"position",star.global_position+Vector3(cos(angle)*2,sin(angle)*2,.4),.7)
		tween.tween_property(glint,"modulate:a",0.0,.7)
		tween.chain().tween_callback(glint.queue_free)

func _restore_star() -> void:
	if star.get_parent() != star_socket: star.reparent(star_socket,false)
	star.transform = original_star_transform
	star.show()
	star.get_node("StarLight").show()
	star.set_meta("stolen_by_black_dragon",false)
	star_restored = true

func _process(delta: float) -> void:
	if _finishing or stage < 0: return
	stage_time += delta
	panel.visible = not _motion_waiting
	if not _motion_waiting: _reveal += delta*27.0
	dialogue.visible_characters = mini(int(_reveal),dialogue.text.length())
	next_button.disabled = _motion_waiting or stage_time < float(STAGES[stage].duration)
	for i in 4:
		var point := _targets[i]
		var moving := false
		var direction := 1.0 if i in [0,2] else -1.0
		if STAGES[stage].id == "arrival":
			var amount := smoothstep(0,1,clampf(stage_time/3.0,0,1))
			point = _walk_origins[i].lerp(_targets[i],amount)
			moving = amount < 1.0
			direction = 1.0
		world.update_actor(i,point,moving,stage_time*10.5+i,direction)
		if i == 2 and STAGES[stage].id == "restore" and not star_restored:
			_cast_pose()
		village._feet[i] = point
		# A small speaking hop; the outfit/wing animation continues through it.
		if not _motion_waiting and int(STAGES[stage].actor) == i:
			world.sprites[i].position.y += absf(sin(stage_time*6))* .13
	if star.get_parent() == carrier: _update_carrier()
	_update_camera()

func _cast_pose() -> void:
	var sprite: Sprite3D = world.sprites[2]
	if _wide_party:
		world.AwakenedMotion.play(sprite,2,2.34,"cast",0.0,clampf((stage_time-1.25)/3.2,0,1))
	elif world.equipped_outfit != "base":
		world.OutfitArt.apply(sprite,2,world.equipped_outfit,6,2.34)
	else:
		sprite.texture = preload("res://assets/party/ciela-skills.png")
		sprite.hframes = 3
		sprite.vframes = 5
		sprite.frame = mini(2,int(stage_time*2))

func _finish() -> void:
	if _finishing: return
	_finishing = true
	for tween in _tweens:
		if tween.is_valid(): tween.kill()
	_restore_star()
	for effect in _effects:
		if is_instance_valid(effect): effect.queue_free()
	carrier.queue_free()
	for i in 4: world.sprites[i].position.y = 1.26
	# Both watched and skipped endings restore the same navigable courtyard position.
	village.set_story_controlled(false)
	village._reset_position(Vector2(63,5.0))
	world.focus = world.camera.position-world.CAMERA_OFFSET
	world.story_camera_active = false
	finished.emit()
	queue_free()


func _label(text: String, pixels: float, font: Font = Type.BODY) -> Label:
	var result := Label.new()
	result.text = text
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_color_override("font_color", Color("#65506b"))
	Type.bind(result, pixels, font)
	return result


func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Type.bind(button, 16, Type.BOLD)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#fff8eaf5") if state != "pressed" else Color("#eedde5")
		box.border_color = Color("#c5a166") if state != "focus" else Color("#9276a0")
		box.set_border_width_all(2)
		box.set_corner_radius_all(21)
		if state == "focus":
			box.bg_color = Color.TRANSPARENT
		button.add_theme_stylebox_override(state, box)
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color, Color("#624b67"))
	button.add_theme_color_override("font_disabled_color", Color("#9c909a"))
	button.pressed.connect(callback)
	Art.button(button)
	return button


func _build_ui() -> void:
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	chapter = _label("에필로그", 14, Type.BOLD)
	chapter.add_theme_color_override("font_color", Color("#fff8ea"))
	chapter.add_theme_color_override("font_outline_color", Color("#51485c"))
	chapter.add_theme_constant_override("outline_size", 4)
	ui.add_child(chapter)
	skip_button = _button("건너뛰기", _finish)
	skip_button.name = "SkipEnding"
	ui.add_child(skip_button)
	panel = Panel.new()
	panel.name = "StoryDialogue"
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#fff8eff5")
	box.border_color = Color("#d1b887")
	box.set_border_width_all(2)
	box.set_corner_radius_all(18)
	box.shadow_color = Color("#3f344433")
	box.shadow_size = 10
	panel.add_theme_stylebox_override("panel", box)
	ui.add_child(panel)
	Art.panel(panel)
	speaker = _label("", 16, Type.BOLD)
	panel.add_child(speaker)
	dialogue = _label("", 18)
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.add_theme_constant_override("line_spacing", 6)
	panel.add_child(dialogue)
	next_button = _button("다음", _advance)
	next_button.name = "NextStoryBeat"
	panel.add_child(next_button)
	next_button.grab_focus()
	for button in [next_button,skip_button]: button.minimum_size_changed.connect(_layout,CONNECT_DEFERRED)


func _layout() -> void:
	if ui == null:
		return
	var factor := Type.screen_scale(self)
	ui.scale = Vector2.ONE / factor
	ui.size = size * factor
	var w := ui.size.x
	var h := ui.size.y
	var panel_width := minf(w - 24, 640)
	var landscape := w > h
	panel.size = Vector2(panel_width, 124 if landscape else 182)
	panel.position = Vector2((w - panel_width) * 0.5, h - panel.size.y - 12)
	speaker.position = Vector2(48, 17)
	speaker.size = Vector2(panel_width - 40, 24)
	dialogue.position = Vector2(20, 45)
	dialogue.size = Vector2(panel_width - 150, 66) if landscape else Vector2(panel_width - 40, panel.size.y - 103)
	if stage >= 0:
		dialogue.text = STAGES[stage].text.replace("\n", " ") if landscape else STAGES[stage].text
	Type.set_pixels(dialogue, 16 if w < 360 else 18)
	next_button.position = Vector2(panel_width - 116, panel.size.y - 54)
	next_button.size = Vector2(100, 44)
	chapter.position = Vector2(18, 24)
	chapter.size = Vector2(90, 26)
	skip_button.position = Vector2(w - 124, 14)
	skip_button.size = Vector2(108, 44)
	Type.refresh_tree(ui)
	_update_camera()


func _tween() -> Tween:
	var result := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tweens.append(result)
	return result


func _camera_to(target: Vector3, width: float, duration: float) -> Tween:
	if _camera_motion != null and _camera_motion.is_valid():
		_camera_motion.kill()
	var tween := _tween().set_parallel(true)
	_camera_motion = tween
	tween.tween_property(self, "camera_focus", target, duration)
	tween.tween_property(self, "camera_width", width, duration)
	return tween



func _update_camera() -> void:
	if world == null or not world.story_camera_active:
		return
	var camera: Camera3D = world.camera
	var viewport_size: Vector2 = world.get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	var landscape := ui.size.x > ui.size.y
	var width := maxf(camera_width, (26.0 if landscape else 21.0) * aspect)
	# Center the live action in the area above the dialogue, not behind it.
	var dialogue_share := (panel.size.y + 12.0) / maxf(ui.size.y, 1.0)
	var framed_focus := camera_focus
	if landscape: framed_focus.y = 6.2
	var focus := framed_focus - Vector3(0, width / aspect * dialogue_share * 0.45, 0)
	camera.position = focus + world.CAMERA_OFFSET
	camera.look_at(focus)
	camera.fov = rad_to_deg(2.0 * atan(width / (2.0 * world.CAMERA_OFFSET.length())))

func _advance() -> void:
	if _finishing or next_button.disabled:
		return
	if dialogue.visible_characters < dialogue.text.length():
		_reveal = dialogue.text.length()
		dialogue.visible_characters = -1
		return
	if stage == STAGES.size() - 1:
		_finish()
	else:
		_begin_stage(stage + 1)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_SPACE or event.keycode == KEY_SPACE):
		_advance()
		get_viewport().set_input_as_handled()


