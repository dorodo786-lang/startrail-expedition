extends Control
## Dialogue over the live battle actors. No separate illustrations or combat simulation.
signal finished
signal line_changed(speaker: int, emotion: String)
signal framing_changed(dialog_top: float)
const Type := preload("res://ui_typography.gd")
const Art := preload("res://illustrated_ui.gd")
const NAMES := ["루메아", "세린", "시엘라", "로젤", "거대한 고목 정령"]
const INTRO := [
	[4,"멈춰라! 여긴 못 지나간다!","shout"],
	[0,"왜? 우리 저쪽으로 가야 하는데.","ask"],
	[4,"이 길을 지나려면 통행료를 내라.","proud"],
	[1,"얼마야? 금화 몇 개?","ask"],
	[4,"10달러.","proud"],
	[2,"……달러?","ask"],
	[3,"금화는 있는데, 달러는 없는데?","ask"],
	[4,"그럼 못 지나간다.","proud"],
	[0,"근처에 환전소라도 있어?","ask"],
	[4,"없다.","proud"],
	[1,"그럼 어떻게 내라는 거야!","shout"],
	[4,"어쩔 수 없군! 힘으로 해결하자!","shout"],
	[2,"그 말은 우리가 해야 하는 거 아냐?!","shout"]
]
const OUTRO := [
	[4,"아프잖아! 잠깐! 나뭇가지 부러지겠다!","hurt"],
	[1,"그러니까 금화로 받으면 됐잖아.","ask"],
	[4,"크흠! 오늘은 특별히 무료로 해 주지!","proud"],
	[2,"방금까지 못 지나간다며.","ask"],
	[4,"지금부터 무료야! 빨리 가!","shout"],
	[0,"오예! 얘들아, 가자!","cheer"],
	[3,"고마워! 다음엔 금화로 받아!","cheer"],
	[4,"……환전소부터 차려야 하나.","hurt"]
]
const CANYON_INTRO := [
	[0,"저기, 길 좀 비켜 줄래?","ask"],
	[4,"싫다. 움직이기 귀찮다.","lazy"],
	[1,"딱 한 걸음만 옆으로 가면 되잖아.","ask"],
	[4,"그 한 걸음이 귀찮다.","lazy"],
	[3,"그럼 우리가 옆으로 지나갈게!","cheer"],
	[4,"거긴 내 발 뻗을 자리다.","lazy"],
	[2,"싸움 나면 훨씬 많이 움직여야 할 텐데?","ask"],
	[4,"내가? 너희 때문에?","proud"],
	[0,"진짜 안 비켜 줄 거야?","ask"],
	[4,"응. 말하기도 귀찮으니 이제 돌아가라.","lazy"],
	[1,"그럼 직접 비키게 해 주는 수밖에!","shout"],
	[4,"잠깐, 내 자리 건드리지 마라!","shout"]
]
const CANYON_OUTRO := [
	[4,"아이고, 허리야…… 팔도 아프고……","hurt"],
	[2,"그러니까 한 걸음만 비키라니까.","ask"],
	[4,"이렇게 움직일 거면 처음부터 비킬걸……","hurt"],
	[1,"이제 비켜 줄 거지?","ask"],
	[4,"알았다, 알았어. 딱 한 걸음만이다.","lazy"],
	[0,"오예! 길 뚫렸다!","cheer"],
	[3,"고마워! 이번엔 길 옆에서 쉬어!","cheer"],
	[4,"저쪽이 그늘인데…… 아, 거기까진 귀찮다.","lazy"]
]
const CRYSTAL_INTRO := [
	[4,"수정은 못 준다! 돌아가!","shout"],
	[0,"수정? 우린 그냥 지나가려는데.","ask"],
	[4,"흥! 그 말에 속을 줄 알고!","proud"],
	[1,"진짜 그냥 지나간다고.","ask"],
	[3,"우리 저쪽 길로 가는 중이야!","cheer"],
	[4,"내 수정을 노리는 게 다 보인다!","shout"],
	[2,"저기, 남의 말 좀 끝까지 들어.","ask"],
	[4,"수정에는 손 하나 못 댄다!","shout"],
	[0,"안 댄다고! 길만 비켜 줘!","shout"],
	[4,"말은 그럴듯하군! 덤벼라!","shout"],
	[1,"아니, 대체 뭘 들은 거야?!","shout"]
]
const CRYSTAL_OUTRO := [
	[4,"아야야! 집게 떨어지겠네!","hurt"],
	[4,"그래도 수정은 못 준다……!","hurt"],
	[0,"수정 필요 없고! 그냥 지나간다고!","shout"],
	[4,"……뭐? 그냥 지나가는 거였어?","ask"],
	[1,"그래!","shout"],
	[4,"그냥 지나가는 거면 말을 하지……","ask"],
	[2,"말했다고!!","shout"]
]
const HIGHLAND_INTRO := [
	[4,"인간이 왜 여기까지 와!","shout"],
	[0,"지나갈 수도 있지!","shout"],
	[4,"여긴 내 영역이다!","proud"],
	[1,"그럼 잠깐만 비켜 줘. 금방 지나갈게.","ask"],
	[4,"안 된다! 한 발짝도 못 지나간다!","shout"],
	[2,"그냥 지나가는 게 그렇게 어렵냐고!","shout"]
]
const HIGHLAND_OUTRO := [
	[4,"아야야…… 잠깐! 잠깐!","hurt"],
	[1,"그러니까 그냥 지나가겠다고 했잖아.","ask"],
	[4,"……흠.","ask"],
	[4,"생각해 보니 지나갈 수도 있지……","ask"]
]
const DRAGON_INTRO := [
	[0,"찾았다! 별 내놔!","shout"],
	[4,"못 준다.","proud"],
	[1,"네가 우리 마을에서 훔쳐 갔잖아!","shout"],
	[4,"아무튼 못 준다!","shout"],
	[2,"아무튼이 이유가 되냐?!","shout"],
	[4,"말로는 안 되겠군! 덤벼라!","shout"]
]
const DRAGON_OUTRO := [
	[4,"으윽…… 잠깐! 그 별 말인데……","hurt"],
	[0,"이제 돌려줄 거지?","ask"],
	[4,"당근에 팔았다.","ask"],
	[2,"뭐?!","shout"],
	[1,"그래서 못 준다는 거였어?!","shout"],
	[4,"저 너머 당근왕국. 왕당근이 사 갔다.","hurt"],
	[3,"이번엔 당근을 찾아가야 하는 거야?","ask"],
	[0,"얘들아, 가자! 별부터 찾아오자!","shout"]
]
const CARROT_INTRO := [
	[0,"그 별! 돌려줘!","shout"],
	[4,"난 정당하게 거래해서 산 거다!","proud"],
	[1,"그래도 돌려놔야지! 우리 마을 별이야!","shout"],
	[4,"내 금화 주고 산 내 물건이다!","proud"],
	[2,"말로는 도통 안 통하네……","ask"],
	[4,"내 별에 손대지 마라!","shout"]
]
const CARROT_OUTRO := [
	[4,"크흑…… 가져갈 거면 돈은 지불하고 가져가라!","hurt"],
	[0,"얼만데?","ask"],
	[4,"금화 2개.","proud"],
	[2,"고작 2개라고?!","shout"],
	[1,"그 얘기를 먼저 했어야지!","shout"],
	[0,"여기, 금화 두 개! 별은 우리가 가져간다!","trade"],
	[4,"좋다…… 거래 성립이다.","hurt"],
	[3,"찾았다! 이제 돌아가자!","cheer"]
]
var ui := Control.new()
var panel := Panel.new()
var speaker_label := Label.new()
var body := Label.new()
var next_button := Button.new()
var skip_button := Button.new()
var lines: Array = []
var line_index := 0
var elapsed := 0.0
var outro := false
var leaving := false
var leave_time := 0.0
var boss_name := "거대한 고목 정령"

func _ready() -> void:
	name = "EncounterStory"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(ui)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff4e9f5")
	style.border_color = Color("#aa8055")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	panel.add_theme_stylebox_override("panel",style)
	Art.panel(panel)
	for label in [speaker_label,body]:
		panel.add_child(label)
		label.add_theme_color_override("font_color",Color("#503a32"))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Type.bind(speaker_label,20,Type.BOLD)
	Type.bind(body,18)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(next_button)
	ui.add_child(skip_button)
	for button in [next_button,skip_button]:
		Type.bind(button,16,Type.BOLD)
		button.add_theme_color_override("font_color",Color("#503a32"))
		button.add_theme_stylebox_override("normal",style)
		button.add_theme_stylebox_override("hover",style)
		Art.button(button)
	next_button.pressed.connect(advance_line)
	skip_button.text = "건너뛰기"
	skip_button.pressed.connect(_finish)
	for button in [next_button,skip_button]: button.minimum_size_changed.connect(_layout,CONNECT_DEFERRED)
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	hide()

func start(after_battle: bool, stage: Dictionary = {}) -> void:
	outro = after_battle
	boss_name = stage.get("boss_name",NAMES[4])
	if stage.get("story_key","") == "canyon_lazy":
		lines = CANYON_OUTRO if outro else CANYON_INTRO
	elif stage.get("story_key","") == "crystal_guard":
		lines = CRYSTAL_OUTRO if outro else CRYSTAL_INTRO
	elif stage.get("story_key","") == "highland_passage":
		lines = HIGHLAND_OUTRO if outro else HIGHLAND_INTRO
	elif stage.get("story_key","") == "dragon_sale":
		lines = DRAGON_OUTRO if outro else DRAGON_INTRO
	elif stage.get("story_key","") == "carrot_trade":
		lines = CARROT_OUTRO if outro else CARROT_INTRO
	else:
		lines = OUTRO if outro else INTRO
	line_index = 0
	leaving = false
	show()
	_layout()
	_show_line()

func _layout() -> void:
	var factor := Type.screen_scale(self)
	ui.scale = Vector2.ONE / factor
	ui.size = size * factor
	Type.refresh_tree(ui)
	var landscape := ui.size.x > ui.size.y
	var height := 124.0 if landscape else 182.0
	var width := minf(ui.size.x-28,640)
	panel.position = Vector2((ui.size.x-width)*.5,ui.size.y-height-14)
	panel.size = Vector2(width,height)
	speaker_label.position = Vector2(48,17)
	speaker_label.size = Vector2(panel.size.x-36,28)
	body.position = Vector2(18,50)
	body.size = Vector2(panel.size.x-150,66) if landscape else Vector2(panel.size.x-36,height-110)
	next_button.position = Vector2(panel.size.x-116,height-56)
	next_button.size = Vector2(100,44)
	skip_button.position = Vector2(ui.size.x-124,18)
	skip_button.size = Vector2(110,44)
	framing_changed.emit(panel.position.y/ui.size.y)

func _show_line() -> void:
	elapsed = 0.0
	var row: Array = lines[line_index]
	speaker_label.text = boss_name if int(row[0]) == 4 else NAMES[int(row[0])]
	body.text = row[1]
	body.visible_characters = 0
	next_button.text = ("다음 구역으로" if outro else "전투!") if line_index == lines.size()-1 else "다음"
	if outro and line_index == lines.size()-1: next_button.text = "출발!"
	line_changed.emit(int(row[0]),row[2])

func _process(delta: float) -> void:
	if not visible: return
	if leaving:
		leave_time -= delta
		if leave_time <= 0: _finish()
		return
	elapsed += delta
	body.visible_characters = mini(body.text.length(),int(elapsed*32))

func advance_line() -> void:
	if not visible or leaving: return
	if body.visible_characters >= 0 and body.visible_characters < body.text.length():
		elapsed = body.text.length()/32.0
		body.visible_characters = -1
		return
	if elapsed < .45: return
	line_index += 1
	if line_index >= lines.size():
		if outro:
			leaving = true
			leave_time = 1.0
			panel.hide()
			line_changed.emit(-1,"leave")
		else: _finish()
	else: _show_line()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo() and (event.is_action("ui_accept")):
		advance_line()
		get_viewport().set_input_as_handled()

func cancel() -> void:
	hide()
	panel.show()
	leaving = false

func _finish() -> void:
	if not visible: return
	cancel()
	finished.emit()
