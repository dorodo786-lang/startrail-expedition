extends Control

const VillageScreen := preload("res://village.gd")
const BattleScreen := preload("res://game.gd")
const PartyProgress := preload("res://party_progress.gd")
const BathCourses := preload("res://bathhouse_courses.gd")
const FlowerShopCourses := preload("res://flower_shop_courses.gd")
const BakeryCourses := preload("res://bakery_courses.gd")
const TeaCourses := preload("res://tearoom_courses.gd")
const InnCourses := preload("res://inn_courses.gd")
const RestaurantCourses := preload("res://restaurant_courses.gd")
const GardenCourses := preload("res://garden_courses.gd")
const FruitStallCourses := preload("res://fruit_stall_courses.gd")
const DrinkStallCourses := preload("res://drink_stall_courses.gd")
const YakitoriStallCourses := preload("res://yakitori_stall_courses.gd")
const SnackStallCourses := preload("res://snack_stall_menu.gd")
const FacilityMenu := preload("res://facility_menu.gd")
const FacilityEvents := preload("res://facility_events.gd")
const Art := preload("res://illustrated_ui.gd")

var workshop: Control
var journey_menu: Control
var battle: BattleScreen
var rainbow_starlight := 0
var party_progress := PartyProgress.new()
var prologue: Control
var ending: Control
var prologue_completed := false
var _event_decks: Dictionary = {}
var _last_events: Dictionary = {}
@onready var village: VillageScreen = $Village


func _ready() -> void:
	var profile := "main"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="): profile = arg.trim_prefix("--profile=").validate_filename()
	var test_run := "--test-no-save" in OS.get_cmdline_user_args() or Array(OS.get_cmdline_args()).any(func(arg): return "/tests/" in arg and arg.ends_with(".gd"))
	if not test_run: party_progress.load_game("user://progress-v2-%s.json" % profile)
	_event_decks = party_progress.event_decks
	_last_events = party_progress.last_events
	prologue_completed = party_progress.prologue_completed
	village.use_party_progress(party_progress)
	village.departure_requested.connect(_open_journey)
	village.craft_requested.connect(_craft_starlight)
	village.bathhouse.purchase_requested.connect(_buy_facility_course.bind(village.bathhouse, BathCourses))
	village.flower_shop.purchase_requested.connect(_buy_facility_course.bind(village.flower_shop, FlowerShopCourses))
	village.bakery.purchase_requested.connect(_buy_facility_course.bind(village.bakery, BakeryCourses))
	village.tearoom.purchase_requested.connect(_buy_facility_course.bind(village.tearoom, TeaCourses))
	village.inn.purchase_requested.connect(_buy_facility_course.bind(village.inn, InnCourses))
	village.restaurant.purchase_requested.connect(_buy_facility_course.bind(village.restaurant, RestaurantCourses))
	village.garden.purchase_requested.connect(_buy_facility_course.bind(village.garden, GardenCourses))
	village.fruit_stall.purchase_requested.connect(_buy_facility_course.bind(village.fruit_stall, FruitStallCourses))
	village.drink_stall.purchase_requested.connect(_buy_facility_course.bind(village.drink_stall, DrinkStallCourses))
	village.yakitori_stall.purchase_requested.connect(_buy_facility_course.bind(village.yakitori_stall, YakitoriStallCourses))
	village.snack_stall.purchase_requested.connect(_buy_facility_course.bind(village.snack_stall, SnackStallCourses))
	for facility in _facilities(): facility.progress = party_progress
	workshop = load("res://star_workshop.gd").new()
	village.add_child(workshop)
	workshop.use_progress(party_progress)
	village.workshop = workshop
	village.workshop_requested.connect(workshop.open)
	_build_journey_menu()
	party_progress.changed.connect(_sync_village_loot)
	_sync_village_loot()
	var args := OS.get_cmdline_user_args()
	var requested := bool(get_tree().get_meta("play_prologue", false)) or "--prologue" in args
	get_tree().remove_meta("play_prologue")
	if party_progress.needs_village_ending():
		_start_village_ending()
	elif "--battle" in args or "--smoke" in args or "--benchmark" in args:
		_enter_battle()
	elif requested and (not prologue_completed or "--prologue" in args):
		prologue = load("res://prologue.gd").new()
		prologue.village = village
		prologue.finished.connect(func() -> void:
			prologue_completed = true
			party_progress.prologue_completed = true
			party_progress._commit()
			prologue = null
		)
		add_child(prologue)

	elif prologue_completed:
		_sync_story_star()
	if party_progress.pending_story == "carrot_trade_outro":
		party_progress.current_stage = 155
		_enter_battle()


func _facilities() -> Array:
	return [village.bathhouse,village.flower_shop,village.bakery,village.tearoom,village.inn,village.restaurant,village.garden,village.fruit_stall,village.drink_stall,village.yakitori_stall,village.snack_stall]


func _enter_battle() -> void:
	if not village.visible or village.story_controlled:
		return
	if battle == null:
		var scene := load("res://game.tscn") as PackedScene
		battle = scene.instantiate() as BattleScreen
		add_child(battle)
		battle.world.skirmish.use_party_progress(party_progress)
		battle.repeat_stage = party_progress.repeat_mode
		battle._start_stage(party_progress.current_stage)
		battle.enable_village_return()
		battle.village_requested.connect(_return_to_village)
	village.hide()
	village.process_mode = Node.PROCESS_MODE_DISABLED
	battle.set_rainbow_starlight(rainbow_starlight)
	battle.set_adventure_active(true)


func _return_to_village() -> void:
	if not battle.visible:
		return
	battle.set_adventure_active(false)
	village.update_party(battle.party_count)
	_sync_village_loot()
	village.arrive_from_battle()
	village.process_mode = Node.PROCESS_MODE_INHERIT
	village.show()
	_start_village_ending()


func _start_village_ending() -> void:
	if ending != null or prologue != null or not village.visible or not party_progress.needs_village_ending(): return
	ending = preload("res://village_ending.gd").new()
	ending.village = village
	ending.finished.connect(func() -> void:
		ending = null
		party_progress.complete_village_ending()
	)
	add_child(ending)


func _craft_starlight() -> void:
	if village.visible: party_progress.craft_rainbow()


func _sync_village_loot() -> void:
	rainbow_starlight = party_progress.rainbow
	if battle != null:
		battle.set_rainbow_starlight(rainbow_starlight)
		battle.refresh_loot()
	village.update_loot(party_progress.gold, party_progress.stars, party_progress.rainbow)
	_sync_story_star()

func _sync_story_star() -> void:
	if ending != null: return # The live ending owns the star until it is seated.
	var star = village._world.get_node_or_null("EasternSanctuary/RoofStarSocket/RainbowStar")
	if star == null: return
	var stolen := (party_progress.prologue_completed or party_progress.has_recovered_star()) and not party_progress.has_completed_ending()
	star.visible = not stolen
	star.get_node("StarLight").visible = not stolen
	star.set_meta("stolen_by_black_dragon",stolen)


func _buy_facility_course(index: int, facility: FacilityMenu, courses: GDScript) -> void:
	if not village.visible or not facility.can_purchase() or index < 0 or index >= courses.OPTIONS.size():
		return
	var cost: int = courses.cost(index)
	if party_progress.gold < cost:
		facility.show_error("금화가 부족해요.")
		return
	var option: Dictionary = courses.OPTIONS[index]
	var course_key := "%s/%s" % [facility.name, option.id]
	var events: Array = FacilityEvents.events_for(facility.name, index)
	var frame := _next_event(course_key, events.size())
	var event: Dictionary = events[frame]
	var legacy_path: String = courses.event_path(index, event.legacy_frame)
	var art_path := FacilityEvents.resolve_art(event, legacy_path)
	var event_art := load(art_path) as Texture2D if ResourceLoader.exists(art_path) else null
	if event_art == null:
		facility.show_error("이벤트 그림을 불러오지 못했어요.")
		return
	var previous_level := party_progress.level
	var receipt := party_progress.buy_service(index+1, option.stat, facility.boost_button.button_pressed)
	if receipt.has("error"):
		facility.show_error(receipt.error)
		return
	_event_decks[course_key].pop_back()
	_last_events[course_key] = frame
	party_progress.save_game()
	_sync_village_loot()
	var new_level := party_progress.level if party_progress.level != previous_level else 0
	facility.show_result(index, event_art, event, new_level, receipt)


func _next_event(course_key: String, event_count: int) -> int:
	var deck: Array = _event_decks.get_or_add(course_key, [])
	if deck.is_empty():
		deck.assign(range(event_count))
		deck.shuffle()
		if deck.back() == _last_events.get(course_key, -1):
			var previous: int = deck.pop_back()
			deck.push_front(previous)
	return deck.back()


func _build_journey_menu() -> void:
	journey_menu = Control.new()
	journey_menu.name = "JourneyMenu"
	village.add_child(journey_menu)
	journey_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	village.journey_menu = journey_menu
	journey_menu.hide()


func _open_journey() -> void:
	if village.story_controlled: return
	for child in journey_menu.get_children():
		journey_menu.remove_child(child)
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color("#34292cf5")
	journey_menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var display := Control.new()
	journey_menu.add_child(display)
	display.theme = Art.theme()
	var paper := Panel.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Art.panel(paper)
	var resize_ui := func():
		var factor := preload("res://ui_typography.gd").screen_scale(journey_menu)
		display.scale = Vector2.ONE / factor
		display.size = journey_menu.size * factor
	journey_menu.resized.connect(resize_ui)
	display.tree_exiting.connect(func(): journey_menu.resized.disconnect(resize_ui),CONNECT_ONE_SHOT)
	resize_ui.call_deferred()
	var margin := MarginContainer.new()
	display.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,28)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	margin.add_child(box)
	var title: Label = workshop.label("여행 떠나기",22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	workshop.button(box,"마을로",journey_menu.hide)
	var next := party_progress.pending_story_stage() if party_progress.pending_story_stage() >= 0 else mini(party_progress.frontier,BattleScreen.Stages.COUNT-1)
	workshop.button(box,"%s 도전 · %s" % [BattleScreen.Stages.entry(next).id,BattleScreen.Stages.entry(next).boss_name if BattleScreen.Stages.entry(next).boss else BattleScreen.Stages.entry(next).map_name],_depart_to.bind(next,false))
	Art.help_button(box,"반복 전투 안내","지나온 길은 다시 도전할 수 있어요.\n보상은 승리할 때 받아요. 패배·귀환에는 새 보상이 없어요.\n\n오래된 구간은 금화와 별사탕 보상이 줄어들어요. 각 전투 버튼에서 현재 보상을 확인할 수 있어요.")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",8)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for i in BattleScreen.Stages.COUNT:
		if party_progress.cleared.has(str(i)):
			var stage := BattleScreen.Stages.entry(i)
			var factor := pow(.85,maxi(0,party_progress.chapter(party_progress.frontier)-party_progress.chapter(i)))
			var action: Button = workshop.button(rows,"%s · %d금화 · 별사탕 평균 %.1f개" % [stage.id,maxi(1,roundi(stage.balance.gold*.75*factor)),2*factor],_depart_to.bind(i,true))
			action.icon = Art.emblem(4)
			action.expand_icon = true
			action.add_theme_constant_override("icon_max_width",24)
	journey_menu.show()


func _depart_to(index: int, repeat: bool) -> void:
	if party_progress.pending_story_stage() >= 0:
		index = party_progress.pending_story_stage()
		repeat = party_progress.repeat_mode
	journey_menu.hide()
	party_progress.current_stage = index
	party_progress.repeat_mode = repeat
	party_progress.save_game()
	_enter_battle()
	battle.repeat_stage = repeat
	battle._start_stage(index)
