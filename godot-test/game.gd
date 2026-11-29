extends Control

signal village_requested

enum Phase { TRAVEL, FIGHT, VICTORY, DEFEAT, REGION_CLEAR, STORY }

const Skirmish := preload("res://skirmish.gd")
const Skills := preload("res://skills.gd")
const BattleHUD := preload("res://battle_hud.gd")
const Art := preload("res://illustrated_ui.gd")
const Stages := preload("res://forest_stages.gd")
const NORMAL_SPEED := 1.0
const BATTLE_SPEED := 1.4
const VICTORY_DELAY := 0.62
const DEFEAT_DELAY := 1.1
const SAMPLE_WARMUP_SEC := 3.0
const SAMPLE_DURATION_SEC := 18.0
const IMPACT_WASH_DURATION := 0.46

var phase := Phase.TRAVEL:
	set(value):
		phase = value
		Engine.time_scale = BATTLE_SPEED if phase == Phase.FIGHT else NORMAL_SPEED
var story: Control
var story_after_battle := false
var phase_time := 0.0
var repeat_stage := false
var defeat_panel: Control
var reward_note: Label
var boss_warning: Label
var reward_seconds := 0.0
var fight_seconds := 0.0
var victories := 0
var stage_index := 0
var highest_stage := 0
var region_cleared := false
var rainbow_starlight := 0
var party_count := 1
var paused := false
var hud_delay := 0.0
var village_button: Button
var party_cards: Array[PanelContainer] = []
var hud: BattleHUD
var sample_mode := false
var smoke_mode := false
var screenshot_path := ""
var start_usec := 0
var last_usec := 0
var frame_times := PackedFloat64Array()
var smoke_step := 0
var impact_elapsed := 0.0

@onready var panel: SubViewportContainer = $BattlePanel
@onready var battle_viewport: SubViewport = $BattlePanel/BattleViewport
@onready var world = $BattlePanel/BattleViewport/BattleWorld
@onready var ultimate_cutin = $UltimateCutIn
@onready var ultimate_impact: ColorRect = $UltimateImpact
@onready var impact_material := ultimate_impact.material as ShaderMaterial


func _ready() -> void:
	Engine.time_scale = NORMAL_SPEED
	_build_hud()
	story = preload("res://encounter_story.gd").new()
	add_child(story)
	story.line_changed.connect(world.story_line)
	story.framing_changed.connect(func(top: float): world.story_dialog_top = top)
	story.finished.connect(_finish_story)
	world.skirmish.skill_cast.connect(hud.on_skill_cast)
	world.skirmish.skill_cast.connect(ultimate_cutin.on_skill_cast)
	world.skirmish.loot_dropped.connect(_on_loot_dropped)
	world.ultimate_impact.connect(_show_ultimate_impact)
	ultimate_impact.resized.connect(_update_impact_aspect)
	_update_impact_aspect()
	var args := OS.get_cmdline_user_args()
	sample_mode = "--benchmark" in args
	smoke_mode = "--smoke" in args
	if "--half" in args:
		_toggle_quality()
	_set_party(1 if "--party-one" in args else 4)
	_start_stage(0)
	for arg in args:
		if arg.begins_with("--capture="):
			screenshot_path = arg.trim_prefix("--capture=")
	start_usec = Time.get_ticks_usec()
	last_usec = start_usec
	_refresh_hud()
	refresh_loot()


func _exit_tree() -> void:
	Engine.time_scale = NORMAL_SPEED


func _process(delta: float) -> void:
	if phase == Phase.STORY: return
	if not paused:
		if reward_seconds > 0.0:
			reward_seconds -= delta / Engine.time_scale
			reward_note.visible = reward_seconds > 0.0
		boss_warning.visible = phase == Phase.FIGHT and world.skirmish.enemies.any(func(m): return m.health > 0 and m.aoe_windup > 0.0)
		ultimate_cutin.advance(delta)
		_advance_ultimate_impact(delta)
		# The cooldown uses real seconds at both travel and battle speeds.
		world.skirmish.advance_ultimate_cooldowns(delta / Engine.time_scale)
		_update_battle(delta)
	hud_delay -= delta
	if hud_delay <= 0.0:
		hud_delay = 0.1
		_refresh_hud()
	if sample_mode:
		_sample_performance()
	if smoke_mode:
		_check_smoke()


func _update_battle(delta: float) -> void:
	match phase:
		Phase.TRAVEL:
			if world.advance(delta):
				if not _story_key().is_empty() and not world.skirmish.party_progress.story_flags.get(_story_key()+"_intro",false):
					_begin_story(false)
				else: phase = Phase.FIGHT
		Phase.FIGHT:
			fight_seconds += delta / BATTLE_SPEED
			world.fight(delta)
			if world.skirmish.enemies_alive() == 0:
				world.finish_fight()
				victories += 1
				if not _story_key().is_empty() and not world.skirmish.party_progress.story_flags.get(_story_key()+"_outro",false):
					world.skirmish.party_progress.pending_story = _story_key()+"_outro"
				var receipt: Dictionary = world.skirmish.party_progress.settle_clear(Stages.entry(stage_index).balance)
				reward_note.text = "%s · 금화 +%d · 별사탕 +%d%s" % ["첫 승리" if receipt.first else "승리",receipt.gold,int(receipt.stars.reduce(func(a,b): return a+b,0))," · 무지개별 +%d" % receipt.rainbow if receipt.rainbow > 0 else ""]
				reward_note.show()
				reward_seconds = 4.0
				var coin_shown := false
				for color in receipt.stars.size():
					for count in int(receipt.stars[color]):
						world.skirmish.loot_dropped.emit(world.skirmish.enemies[color % 8].position,receipt.gold if not coin_shown else 0,color)
						coin_shown = true
				if not coin_shown: world.skirmish.loot_dropped.emit(world.skirmish.enemies[0].position,receipt.gold,-1)
				refresh_loot()
				phase = Phase.VICTORY
				phase_time = VICTORY_DELAY
			elif world.skirmish.party_health() == 0:
				world.finish_fight()
				phase = Phase.DEFEAT
				phase_time = DEFEAT_DELAY
				defeat_panel.show()
		Phase.VICTORY, Phase.DEFEAT:
			world.skirmish.settle(delta)
			phase_time -= delta
			if phase_time <= 0:
				if phase == Phase.DEFEAT:
					return
				else:
					if world.skirmish.party_progress.pending_story_stage() == stage_index:
						_begin_story(true)
						return
					_advance_after_victory()


func _start_stage(index: int) -> void:
	assert(index >= 0 and index < Stages.COUNT)
	story.cancel()
	world.end_story()
	hud.ui.show()
	stage_index = index
	highest_stage = maxi(highest_stage, stage_index)
	phase_time = 0.0
	fight_seconds = 0.0
	defeat_panel.hide()
	phase = Phase.TRAVEL
	world.skirmish.party_progress.repeat_mode = repeat_stage
	world.skirmish.party_progress.current_stage = index
	world.skirmish.party_progress.save_game()
	ultimate_cutin.clear()
	ultimate_impact.hide()
	hud.region_panel.hide()
	var stage := Stages.entry(stage_index)
	world.load_stage(stage)
	hud.update_stage(stage)
	boss_warning.text = stage.boss_warning
	if world.skirmish.party_progress.pending_story_stage() == index:
		# Restore the already-settled victory without a new fight or reward.
		for enemy in world.skirmish.enemies: enemy.health = 0
		world.finish_fight()
		_begin_story(true)


func _restart_region() -> void:
	repeat_stage = false
	_start_stage(Stages.region_start(stage_index))


func _build_hud() -> void:
	hud = BattleHUD.new()
	hud.name = "BattleHUD"
	hud.margins_changed.connect(world.set_hud_margins)
	hud.margins_changed.connect(func(_top: float, _bottom: float): _layout_reward_note())
	hud.village_requested.connect(village_requested.emit)
	hud.region_replay_requested.connect(_restart_region)
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	village_button = hud.village_button
	party_cards = hud.party_cards
	reward_note = Label.new()
	reward_note.name = "ClearReward"
	reward_note.add_theme_font_size_override("font_size",14)
	reward_note.add_theme_color_override("font_color",Color("#fff0bb"))
	reward_note.add_theme_color_override("font_outline_color",Color("#203525"))
	reward_note.add_theme_constant_override("outline_size",6)
	reward_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.ui.add_child(reward_note)
	preload("res://ui_typography.gd").bind(reward_note,14)
	reward_note.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	reward_note.offset_top = 102
	reward_note.offset_bottom = 142
	defeat_panel = PanelContainer.new()
	defeat_panel.name = "DefeatMenu"
	hud.ui.add_child(defeat_panel)
	defeat_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	Art.panel(defeat_panel,"panel",24)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation",12)
	defeat_panel.add_child(buttons)
	var title := Label.new()
	title.text = "잠시 쉬어 가요"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",Art.INK)
	preload("res://ui_typography.gd").bind(title,20,preload("res://ui_typography.gd").BOLD)
	buttons.add_child(title)
	var note := Label.new()
	note.custom_minimum_size.x = 240
	note.size.x = 240
	note.add_theme_color_override("font_color",Art.INK)
	note.text = "여행단이 잠시 쉬어야 해요."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preload("res://ui_typography.gd").bind(note,14)
	buttons.add_child(note)
	for label in ["같은 전투 다시 도전","마을로 돌아가기"]:
		var action := Button.new()
		action.text = label
		preload("res://ui_typography.gd").bind(action,16)
		action.custom_minimum_size.y = 44
		buttons.add_child(action)
		Art.button(action)
		if label.begins_with("같은"): action.pressed.connect(func(): _start_stage(stage_index))
		else: action.pressed.connect(village_requested.emit)
	Art.help_button(buttons,"다시 준비하는 방법","마을 시설과 의상으로 여행단을 준비할 수 있어요.\n\n지나온 길을 반복해 금화와 별을 모을 수 있어요.\n패배·귀환에는 새 보상이 없어요.")
	defeat_panel.hide()
	boss_warning = Label.new()
	boss_warning.text = "고목 정령이 뿌리의 힘을 모으고 있어요!"
	boss_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boss_warning.add_theme_color_override("font_color",Color("#ffe39a"))
	boss_warning.add_theme_color_override("font_outline_color",Color("#40291b"))
	boss_warning.add_theme_constant_override("outline_size",6)
	boss_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.ui.add_child(boss_warning)
	preload("res://ui_typography.gd").bind(boss_warning,16)
	boss_warning.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_warning.offset_top = 152
	boss_warning.offset_bottom = 196
	boss_warning.hide()
	var resize_result := func():
		_layout_defeat()
		_layout_reward_note()
	resized.connect(resize_result)
	defeat_panel.minimum_size_changed.connect(_layout_defeat,CONNECT_DEFERRED)
	resize_result.call_deferred()

func _layout_defeat() -> void:
	if not is_instance_valid(defeat_panel): return
	var width := minf(348,hud.ui.size.x-28)
	defeat_panel.size = Vector2(width,defeat_panel.get_combined_minimum_size().y)
	defeat_panel.position = ((hud.ui.size-defeat_panel.size)*.5).round()


func enable_village_return() -> void:
	village_button.show()


func set_adventure_active(active: bool) -> void:
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	battle_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if active else SubViewport.UPDATE_DISABLED
	Engine.time_scale = BATTLE_SPEED if active and phase == Phase.FIGHT else NORMAL_SPEED


func _on_loot_dropped(_at: Vector2, _coins: int, _candy: int) -> void:
	refresh_loot()


func set_rainbow_starlight(amount: int) -> void:
	rainbow_starlight = amount
	refresh_loot()


func refresh_loot() -> void:
	var gold: int = world.skirmish.gold
	hud.update_resources(_short_count(gold),_short_count(rainbow_starlight),world.loot_effects.coin_texture,world.skirmish.party_progress.craftable_rainbows())
	_layout_reward_note()

func _layout_reward_note() -> void:
	if is_instance_valid(reward_note):
		reward_note.offset_top = hud.status_bottom()+6
		reward_note.offset_bottom = hud.status_bottom()+46


func _short_count(count: int) -> String:
	if count < 1000:
		return str(count)
	var units := ["K", "M", "B"]
	var value := float(count) / 1000.0
	for unit in units:
		if value < 999.5:
			return ("%.1f" % value if value < 9.95 else "%.0f" % value) + unit
		value /= 1000.0
	return "999B+"


func _toggle_party() -> void:
	_set_party(4 if party_count == 1 else 1)


func _set_party(count: int) -> void:
	party_count = count
	ultimate_cutin.clear()
	ultimate_impact.hide()
	world.set_party_size(party_count)


func _show_ultimate_impact(role: int, focus: Vector2) -> void:
	impact_elapsed = 0.0
	impact_material.set_shader_parameter("accent", Skills.COLORS[role])
	impact_material.set_shader_parameter("focus", focus)
	impact_material.set_shader_parameter("progress", 0.0)
	ultimate_impact.show()


func _advance_ultimate_impact(delta: float) -> void:
	if not ultimate_impact.visible:
		return
	impact_elapsed += delta
	if impact_elapsed >= IMPACT_WASH_DURATION:
		ultimate_impact.hide()
	else:
		impact_material.set_shader_parameter("progress", impact_elapsed / IMPACT_WASH_DURATION)


func _update_impact_aspect() -> void:
	impact_material.set_shader_parameter("aspect", ultimate_impact.size.aspect() if ultimate_impact.size.y > 0.0 else 1.0)


func _toggle_quality() -> void:
	panel.stretch_shrink = 2 if panel.stretch_shrink == 1 else 1
	_refresh_hud()


func _toggle_pause() -> void:
	paused = not paused
	world.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	_refresh_hud()


func _refresh_hud() -> void:
	hud.update_party(world.skirmish.allies,party_count)


func _sample_performance() -> void:
	var now := Time.get_ticks_usec()
	var elapsed := (now - start_usec) / 1000000.0
	if elapsed >= SAMPLE_WARMUP_SEC:
		frame_times.append((now - last_usec) / 1000.0)
	last_usec = now
	if elapsed < SAMPLE_WARMUP_SEC + SAMPLE_DURATION_SEC:
		return
	frame_times.sort()
	var count := frame_times.size()
	var total_ms := 0.0
	for duration in frame_times:
		total_ms += duration
	var average_ms := total_ms / count
	print("BENCH party=%d viewport=%dx%d frames=%d mean_fps=%.2f median_ms=%.2f p95_ms=%.2f max_ms=%.2f wins=%d draw_calls=%d" % [
		party_count, battle_viewport.size.x, battle_viewport.size.y, count, 1000.0 / average_ms,
		frame_times[count >> 1], frame_times[mini(ceili(count * 0.95) - 1, count - 1)], frame_times[count - 1],
		victories, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
	])
	get_tree().quit(0 if victories >= 1 else 1)


func _check_smoke() -> void:
	var hp: int = world.skirmish.enemy_health()
	if smoke_step == 0 and phase == Phase.FIGHT:
		smoke_step = 1
		print("SMOKE encounter distance=%.2f hp=%d" % [world.distance, hp])
	if phase == Phase.FIGHT and world.skirmish.enemy_attacking() and not screenshot_path.is_empty():
		_refresh_hud()
		_capture_frame(screenshot_path)
		screenshot_path = ""
	if smoke_step == 1 and victories == 1 and phase == Phase.TRAVEL:
		smoke_step = 2
		print("SMOKE resumed hp=%d enemy_depth=%.2f" % [hp, world.enemy_depth])
	if smoke_step == 2 and victories == 2:
		print("SMOKE pass distance=%.2f victories=%d" % [world.distance, victories])
		get_tree().quit()
	if Time.get_ticks_usec() - start_usec > 60000000:
		push_error("Smoke run timed out")
		get_tree().quit(1)


func _capture_frame(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var result := image.save_png(path)
	if result != OK:
		push_error("Unable to save screenshot: %s" % error_string(result))


func _begin_story(after_battle: bool) -> void:
	story_after_battle = after_battle
	phase = Phase.STORY
	hud.ui.hide()
	ultimate_cutin.clear()
	ultimate_impact.hide()
	world.begin_story()
	story.start(after_battle,Stages.entry(stage_index))

func _story_key() -> String:
	return Stages.entry(stage_index).story_key

func _advance_after_victory() -> void:
	var following := stage_index if repeat_stage else Stages.next_index(stage_index)
	if following >= 0:
		_start_stage(following)
	else:
		region_cleared = true
		phase = Phase.REGION_CLEAR
		world.skirmish.party_progress.save_game()
		hud.show_region_clear(Stages.entry(stage_index))

func _finish_story() -> void:
	var p = world.skirmish.party_progress
	if story_after_battle and _story_key() == "carrot_trade" and not p.pay_for_story_star():
		push_error("Carrot victory must retain the two-coin star payment")
		story.start(true,Stages.entry(stage_index))
		return
	world.end_story()
	hud.ui.show()
	if story_after_battle:
		p.story_flags[_story_key()+"_outro"] = true
		p.pending_story = ""
		_advance_after_victory()
		p.changed.emit()
	else:
		p.story_flags[_story_key()+"_intro"] = true
		p.save_game()
		phase = Phase.FIGHT
