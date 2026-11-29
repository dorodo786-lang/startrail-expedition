extends Control
## A live, scripted event in the existing village; no CG or scene replacement.

signal finished

const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const Dragon := preload("res://black_dragon.gd")
const Layout := preload("res://village_layout.gd")
const REACTION_CAMERA_TIME := 1.35
const REACTION_HOLD_TIME := 1.5
const REACTION_FOCUS := Vector3(66.5, 9.3, 0.0)
const REACTION_WIDTH := 22.5
const STAGES := [
	{"id": "peace", "speaker": "", "text": "어느 날…\n성당 지붕 위의 별이 반짝이고 있었다.", "duration": 2.0},
	{"id": "admire", "speaker": "로젤", "text": "오늘은 별이 더 반짝이는 것 같아.", "duration": 1.3},
	{"id": "rest", "speaker": "세린", "text": "바람도 좋네.\n조금만 쉬었다 갈까?", "duration": 0.4},
	{"id": "peaceful_chat", "speaker": "루메아", "text": "좋아. 저 별을 보고 있으면\n괜히 기분이 좋아진단 말이지.", "duration": 0.4},
	{"id": "shadow", "speaker": "시엘라", "text": "…잠깐.\n하늘에 저거, 용 아니야?", "duration": 1.3},
	{"id": "arrival", "speaker": "", "text": "마을 위를 지나가던 검은 용이\n그 별을 발견했다.", "duration": 3.4},
	{"id": "notice", "speaker": "검은 용", "text": "응? 저 반짝이는 건 뭐지?", "duration": 0.4},
	{"id": "inspection", "speaker": "검은 용", "text": "가까이서 보니 더 예쁘잖아.", "duration": 1.1},
	{"id": "claim", "speaker": "검은 용", "text": "오예, 내 거다!", "duration": 0.9},
	{"id": "theft", "speaker": "", "text": "검은 용은 성당 위의 별을\n덥석 집어 들었다.", "duration": 2.5},
	{"id": "protest", "speaker": "루메아", "text": "야! 그걸 가져가면 어떻게 해!", "duration": REACTION_CAMERA_TIME + REACTION_HOLD_TIME},
	{"id": "ask_return", "speaker": "세린", "text": "그 별은 성당에 있던 거예요!\n마음대로 가져가면 안 돼요!", "duration": 0.4},
	{"id": "dragon_answer", "speaker": "검은 용", "text": "아, 누가 달아 둔 거였어?", "duration": 0.4},
	{"id": "insist", "speaker": "루메아", "text": "당연하지!\n얼른 제자리에 놔!", "duration": 0.4},
	{"id": "dragon_choice", "speaker": "검은 용", "text": "흐음… 그래도 마음에 드는데.", "duration": 0.5},
	{"id": "escape", "speaker": "", "text": "검은 용은 별을 움켜쥔 채\n숲 너머로 날아가 버렸다.", "duration": 3.6},
	{"id": "empty_roof", "speaker": "로젤", "text": "가 버렸어…!\n별도 정말 가져가 버렸네.", "duration": 1.3},
	{"id": "trail", "speaker": "시엘라", "text": "저쪽 숲으로 날아갔어.\n방향은 놓치지 않았어.", "duration": 0.4},
	{"id": "decision", "speaker": "세린", "text": "여기서 바라보고만 있어선\n돌려받을 수 없겠네.", "duration": 0.4},
	{"id": "resolve", "speaker": "루메아", "text": "그럼 직접 데리러 가야지.\n아니, 별을 데리러!", "duration": 0.4},
	{"id": "together", "speaker": "로젤", "text": "같이 가자.\n혼자 가면 또 놓칠지도 몰라.", "duration": 0.4},
	{"id": "our_turn", "speaker": "시엘라", "text": "이번엔 우리가 먼저\n발견할 차례네.", "duration": 0.4},
	{"id": "ready", "speaker": "세린", "text": "좋아. 다들 준비됐지?", "duration": 0.4},
	{"id": "departure", "speaker": "루메아", "text": "가자! 저 별을 되찾아야 해!", "duration": 2.8},
]

var village: Control
var world: Node3D
var dragon: Node3D
var star: MeshInstance3D
var star_socket: Marker3D
var original_star_transform: Transform3D
var star_taken := false
var stage := -1
var stage_time := 0.0
var camera_focus := Vector3(66, 6.0, -1.0)
var camera_width := 17.8
var ui: Control
var panel: Panel
var speaker: Label
var dialogue: Label
var next_button: Button
var skip_button: Button
var chapter: Label
var _tweens: Array[Tween] = []
var _reaction_marks: Array[Label] = []
var _effects: Array[Node3D] = []
var _walk_origins: Array[Vector2] = []
var _reveal := 0.0
var _dialogue_waiting_for_camera := false
var _camera_motion: Tween
var _finishing := false
var _grab_at := Vector3.ZERO


func _ready() -> void:
	name = "Prologue"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	world = village._world
	star = world.sanctuary.rainbow_star
	star_socket = world.sanctuary.star_socket
	original_star_transform = star.transform
	_grab_at = star.global_position
	village.set_story_controlled(true)
	world.story_camera_active = true
	village._reset_position(Vector2(65.5, 3.0))
	for i in 4:
		_walk_origins.append(village._feet[i])
	dragon = Dragon.new()
	world.add_child(dragon)
	dragon.position = Vector3(87, _grab_at.y + 6, -1.0)
	dragon.hide()
	_build_ui()
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_begin_stage(0)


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
	chapter = _label("프롤로그", 14, Type.BOLD)
	chapter.add_theme_color_override("font_color", Color("#fff8ea"))
	chapter.add_theme_color_override("font_outline_color", Color("#51485c"))
	chapter.add_theme_constant_override("outline_size", 4)
	ui.add_child(chapter)
	skip_button = _button("건너뛰기", _finish)
	skip_button.name = "SkipPrologue"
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


func _begin_stage(index: int) -> void:
	_clear_reactions()
	stage = index
	stage_time = 0.0
	_reveal = 0.0
	_dialogue_waiting_for_camera = false
	var beat: Dictionary = STAGES[stage]
	speaker.text = beat.speaker
	speaker.visible = not speaker.text.is_empty()
	dialogue.text = beat.text.replace("\n", " ") if ui.size.x > ui.size.y else beat.text
	dialogue.visible_characters = 0
	next_button.text = "출발" if stage == STAGES.size() - 1 else "다음"
	next_button.disabled = true
	match String(beat.id):
		"peace":
			_camera_to(Vector3(66, 9.0, -1), 17.8, 2.0)
		"admire":
			_camera_to(Vector3(65.5, 5.3, 0), 15.0, 1.25)
		"shadow":
			_camera_to(Vector3(68, 10.5, -1), 20.0, 1.25)
		"arrival":
			dragon.show()
			_camera_to(Vector3(69, 12.3, -1), 22.0, 2.0)
			_tween().tween_property(dragon, "position", Vector3(71, _grab_at.y + 3.7, -0.6), 3.3)
		"inspection":
			_camera_to(Vector3(68.5, _grab_at.y + 1.8, -1), 17.0, 1.0)
		"claim":
			_camera_to(Vector3(68.5, _grab_at.y + 1.8, -1), 15.5, 0.8)
		"theft":
			var tween := _tween()
			tween.tween_property(dragon, "position", _grab_at - dragon.grip.position + Vector3(0, 0, -0.18), 1.1)
			tween.tween_callback(_take_star)
			tween.tween_property(dragon, "position:y", _grab_at.y + 3.2, 1.2)
		"protest":
			_dialogue_waiting_for_camera = true
			speaker.hide()
			# Finish both the pan and zoom before starting the reaction and line.
			_camera_to(REACTION_FOCUS, REACTION_WIDTH, REACTION_CAMERA_TIME).chain().tween_callback(_reveal_reaction)
		"escape":
			_camera_to(Vector3(63, 6.4, -1), 21.0, 2.0)
			_tween().tween_property(dragon, "position", Vector3(38, 24, -10), 3.5)
		"empty_roof":
			_camera_to(Vector3(65.5, 5.3, 0), 15.0, 1.25)
		"departure":
			_camera_to(Vector3(60, 4.2, -1), 17.5, 2.5)


func _reveal_reaction() -> void:
	if _finishing or STAGES[stage].id != "protest":
		return
	_update_camera()
	_react()
	_update_camera()
	_dialogue_waiting_for_camera = false
	_reveal = 0.0
	speaker.show()


func _process(delta: float) -> void:
	if _finishing or stage < 0:
		return
	stage_time += delta
	if not _dialogue_waiting_for_camera:
		_reveal += delta * 27.0
	dialogue.visible_characters = mini(int(_reveal), dialogue.text.length())
	var ready_to_advance := not _dialogue_waiting_for_camera and stage_time >= float(STAGES[stage].duration)
	next_button.disabled = not ready_to_advance
	if STAGES[stage].id == "departure":
		var progress := clampf(stage_time / 2.6, 0.0, 1.0)
		for i in 4:
			var target := _walk_origins[i] + Vector2(-6.5, 0)
			var point := _walk_origins[i].lerp(target, smoothstep(0.0, 1.0, progress))
			village._feet[i] = point
			world.update_actor(i, point, progress < 1.0, stage_time * 10.5 + i, -1)
	_update_camera()


func _update_camera() -> void:
	if world == null or not world.story_camera_active:
		return
	var camera: Camera3D = world.camera
	var viewport_size: Vector2 = world.get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	var width := maxf(camera_width, 21.0 * aspect)
	# Center the live action in the area above the dialogue, not behind it.
	var dialogue_share := (panel.size.y + 12.0) / maxf(ui.size.y, 1.0)
	var focus := camera_focus - Vector3(0, width / aspect * dialogue_share * 0.45, 0)
	camera.position = focus + world.CAMERA_OFFSET
	camera.look_at(focus)
	camera.fov = rad_to_deg(2.0 * atan(width / (2.0 * world.CAMERA_OFFSET.length())))
	for i in _reaction_marks.size():
		var point: Vector2 = camera.unproject_position(world.actors[i].global_position + Vector3(0, 3.0, 0))
		point *= ui.size / Vector2(world.get_viewport().size)
		_reaction_marks[i].position = point - Vector2(11, 34)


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


func _take_star() -> void:
	if star_taken or _finishing:
		return
	star_taken = true
	star.reparent(dragon.grip, true)
	_tween().tween_property(star, "position", Vector3.ZERO, 0.22)
	for i in 9:
		var glint := Sprite3D.new()
		glint.texture = load("res://assets/village/south/rainbow-star.png")
		glint.pixel_size = 0.0004
		glint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		glint.shaded = false
		world.add_child(glint)
		_effects.append(glint)
		glint.global_position = _grab_at
		var angle := TAU * i / 9.0
		var tween := _tween().set_parallel(true)
		tween.tween_property(glint, "position", _grab_at + Vector3(cos(angle) * 1.6, sin(angle) * 1.6, 0.5), 0.65)
		tween.tween_property(glint, "modulate:a", 0.0, 0.65)
		tween.chain().tween_callback(glint.queue_free)


func _react() -> void:
	for i in 4:
		var mark := _label("!", 28, Type.BOLD)
		mark.add_theme_color_override("font_color", Color("#fff4cb"))
		mark.add_theme_color_override("font_outline_color", Color("#ad6b50"))
		mark.add_theme_constant_override("outline_size", 4)
		mark.size = Vector2(22, 38)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ui.add_child(mark)
		_reaction_marks.append(mark)
		var sprite: Sprite3D = world.sprites[i]
		var tween := _tween()
		tween.tween_interval(i * 0.08)
		tween.tween_property(sprite, "position:y", 1.66, 0.15)
		tween.tween_property(sprite, "position:y", 1.26, 0.24)


func _clear_reactions() -> void:
	for mark in _reaction_marks:
		if is_instance_valid(mark):
			mark.queue_free()
	_reaction_marks.clear()


func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_clear_reactions()
	for effect in _effects:
		if is_instance_valid(effect):
			effect.queue_free()
	# Keep the original story object recoverable, but no longer on the roof.
	if star.get_parent() != star_socket:
		star.reparent(star_socket, false)
	star.transform = original_star_transform
	star.hide()
	star.get_node("StarLight").hide()
	star.set_meta("stolen_by_black_dragon", true)
	star_taken = true
	dragon.queue_free()
	for i in 4:
		world.sprites[i].position.y = 1.26
	# Both skipping and watching hand back the same playable position and story state.
	village._reset_position(Vector2(59, 3.0))
	world.focus = world.camera.position - world.CAMERA_OFFSET
	world.story_camera_active = false
	village.set_story_controlled(false)
	finished.emit()
	queue_free()
