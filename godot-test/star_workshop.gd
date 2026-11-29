extends Control
const Type := preload("res://ui_typography.gd")
const Progress := preload("res://party_progress.gd")
const Loot := preload("res://skirmish.gd")
const Art := preload("res://illustrated_ui.gd")
var _star_counts: Array[Label] = []
var _pity_bar: ProgressBar
var progress: Progress
var stock: Label
var pity_label: Label
var result_label: Label
var colors: Label
var source: OptionButton
var target: OptionButton
var craft: Button
var exchange: Button
var draw_button: Button
var draw_ten_button: Button
var wardrobe: VBoxContainer
var _content: VBoxContainer
var _receipt: PanelContainer
var _result := ""

func _ready() -> void:
	name = "StarWorkshop"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Art.theme()
	var shade := ColorRect.new()
	shade.color = Color("#34292cf2")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var display := Control.new()
	display.name = "DisplaySizedUI"
	add_child(display)
	var paper := Panel.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Art.panel(paper)
	var resize_ui := func():
		var factor := Type.screen_scale(self)
		display.scale = Vector2.ONE / factor
		display.size = size * factor
	resized.connect(resize_ui)
	get_viewport().size_changed.connect(resize_ui)
	resize_ui.call_deferred()
	var margin := MarginContainer.new()
	display.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_" + edge,24)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation",10)
	margin.add_child(_content)
	var heading := HBoxContainer.new()
	_content.add_child(heading)
	var title := label("별빛공작소",22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	button(heading,"닫기",hide)
	stock = label("")
	_content.add_child(stock)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(tabs)
	Type.bind(tabs.get_tab_bar(),16,Type.BOLD)
	var stars_page := page(tabs,"별 교환")
	colors = label("")
	colors.hide()
	stars_page.add_child(colors)
	var star_grid := GridContainer.new()
	star_grid.columns = 4
	star_grid.add_theme_constant_override("h_separation",8)
	star_grid.add_theme_constant_override("v_separation",8)
	stars_page.add_child(star_grid)
	for i in 7:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		star_grid.add_child(tile)
		Art.panel(tile,"chip",12)
		var column := VBoxContainer.new()
		tile.add_child(column)
		var icon := Art.icon(column,Art.currency(1),Vector2(30,30))
		icon.modulate = Loot.STAR_CANDY_COLORS[i].lightened(.25)
		var count := label("",13)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(count)
		_star_counts.append(count)
	craft = button(stars_page,"무지개별 모두 만들기",func():
		var crafted := progress.craft_rainbow()
		if crafted > 0: _result = "무지개별 %d개를 만들었어요.\n일곱 색 별사탕을 각각 %d개 사용했어요." % [crafted,crafted]
		else: _result = "일곱 색 별사탕이 각각 1개씩 필요해요."
		refresh())
	craft.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	craft.add_theme_constant_override("line_spacing",6)
	craft.custom_minimum_size.y = 60
	source = OptionButton.new()
	target = OptionButton.new()
	for color in Loot.STAR_CANDY_NAMES:
		source.add_item(color)
		target.add_item(color)
	target.select(1)
	var exchange_row := HBoxContainer.new()
	exchange_row.add_theme_constant_override("separation",10)
	stars_page.add_child(exchange_row)
	for box in [source,target]:
		Type.bind(box,16)
		Art.button(box)
		box.get_popup().theme = Art.theme()
		box.custom_minimum_size.y = 44
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		exchange_row.add_child(column)
		column.add_child(label("줄 색 · 3개" if box == source else "받을 색 · 1개",14))
		column.add_child(box)
		box.item_selected.connect(func(_index): refresh())
	exchange = button(stars_page,"선택한 색으로 교환",func():
		_result = "별사탕을 교환했어요." if progress.exchange_star(source.selected,target.selected) else "같은 색은 교환할 수 없어요. 보유 수량도 확인해 주세요."
		refresh())
	Art.help_button(stars_page,"별 사용법","무지개별 제작\n일곱 색 별사탕을 각각 1개씩 사용해 무지개별 1개를 만들어요. ‘모두 만들기’를 누르면 가장 적게 가진 색의 수량만큼 한 번에 만들어요. 버튼에 제작 개수와 색마다 사용할 수량이 표시돼요. 남는 별사탕은 보관돼요.\n\n색 교환\n남는 한 색 3개를 필요한 색 1개로 교환해요. 같은 색끼리는 교환할 수 없어요.\n\n시설에서 사용\n별사탕 3개를 추가하면 서비스의 성장과 경험치가 1.5배가 돼요. 서비스 금화는 별도로 필요해요.")
	var summon_page := page(tabs,"의상 뽑기")
	var preview := HBoxContainer.new()
	preview.alignment = BoxContainer.ALIGNMENT_CENTER
	summon_page.add_child(preview)
	for role in 4:
		var portrait := Art.icon(preview,preload("res://outfit_art.gd").portrait(role,"top"),Vector2(68,100))
		portrait.material = preload("res://outfit_art.gd").portrait_material()
	pity_label = label("")
	summon_page.add_child(pity_label)
	_pity_bar = ProgressBar.new()
	_pity_bar.max_value = 300
	_pity_bar.show_percentage = false
	_pity_bar.custom_minimum_size.y = 12
	summon_page.add_child(_pity_bar)
	draw_button = button(summon_page,"무지개별 1개로 한 번 뽑기",_draw_outfit)
	draw_ten_button = button(summon_page,"10연 뽑기 · 무지개별 10개",_draw_ten_outfits)
	Art.help_button(summon_page,"확률·천장 안내","기본 확률\n최상위 0.03%% · 상위 1.97%%\n상위 %d종은 동일 확률 · 각각 약 %.6f%%\n의상 없음 98%% · 모든 뽑기에 별실 1개\n\n10연 뽑기\n무지개별 10개로 10회를 한 번에 뽑아요. 각 회차의 확률과 보상은 1회 뽑기와 같고, 10연 전용 확정 보상은 없어요. 천장과 중복 보상은 순서대로 적용돼요.\n\n300회 천장\n최상위 미획득 299회 뒤, 300번째에는 반드시 최상위 의상을 얻어요. 최상위 획득 시에만 천장이 초기화돼요. 상위 획득과 재접속으로는 초기화되지 않아요.\n\n중복 보상\n중복 상위는 별실 12개, 중복 최상위는 별실 40개를 추가로 받아요.\n\n각성\n최상위를 +3까지 강화하면 ‘별의 초월자’로 각성해요. 자세한 효과는 옷장에서 확인할 수 있어요." % [Progress.UPPERS.size(),1.97/Progress.UPPERS.size()])
	wardrobe = page(tabs,"옷장")
	result_label = label(_result)
	var receipt := PanelContainer.new()
	_receipt = receipt
	receipt.custom_minimum_size.y = 44
	_content.add_child(receipt)
	Art.panel(receipt,"badge",12)
	receipt.add_child(result_label)
	Type.set_pixels(result_label,14)
	hide()

func page(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",14)
	scroll.add_child(box)
	box.add_theme_constant_override("separation",16)
	return box

func label(value: String, font_size: int = 16) -> Label:
	var item := Label.new()
	item.text = value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Type.bind(item,font_size)
	item.add_theme_color_override("font_color",Art.INK)
	return item

func button(parent: Control, title: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = title
	item.custom_minimum_size.y = 44
	Type.bind(item,15,Type.BOLD)
	item.pressed.connect(action)
	parent.add_child(item)
	Art.button(item)
	return item

func use_progress(value: Progress) -> void:
	progress = value
	progress.changed.connect(refresh)
	refresh()

func open() -> void:
	refresh()
	show()

func _draw_outfit() -> void:
	if get_node_or_null("OutfitDrawResults") != null: return
	var result := progress.draw_outfit()
	if result.has("error"):
		_result = result.error
	elif result.outfit.is_empty():
		_result = "별실 +1 · 최상위를 향한 별빛이 쌓였어요."
	else:
		_result = "%s%s\n%s · 별실 +%d" % ["천장 도달! " if result.guaranteed else "",Progress.OUTFITS[result.outfit].name,"중복 의상을 별실로 바꿨어요" if result.duplicate else "새 의상 획득! 옷장에서 장착해 주세요",result.thread]
	refresh()
	_show_outcome("의상 뽑기", result.get("outfit",""))

func _draw_ten_outfits() -> void:
	if get_node_or_null("OutfitDrawResults") != null or get_node_or_null("WorkshopOutcome") != null: return
	var result := progress.draw_outfits()
	if result.has("error"):
		_result = result.error
		refresh()
		return
	_result = ""
	refresh()
	var outcome := preload("res://outfit_draw_results.gd").new()
	outcome.progress = progress
	outcome.receipt = result
	add_child(outcome)

func _upgrade_outfit(id: String) -> void:
	var awakening := id == "top" and int(progress.owned.get(id,0)) == 2
	if progress.upgrade(id):
		_result = "각성! 별의 초월자\n네 동료의 의상이 변했어요. 모든 능력치 +81% · 보스 피해 +8% / 받는 피해 −8%" if awakening else "%s +%d 강화 완료" % [progress.outfit_name(id),progress.owned[id]]
	else:
		_result = "보유 의상과 별실 수량을 확인해 주세요."
	refresh()
	_show_outcome("의상 강화",id)

func _show_outcome(title: String, outfit: String = "") -> void:
	var overlay := Control.new()
	overlay.name = "WorkshopOutcome"
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("#30262c8c")
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	Art.panel(panel,"panel",24)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	panel.add_child(box)
	var heading := label(title,20)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var portraits := HBoxContainer.new()
	box.add_child(portraits)
	if not outfit.is_empty():
		for role in 4:
			var portrait := Art.icon(portraits,preload("res://outfit_art.gd").portrait(role,progress.visual_outfit(outfit)),Vector2(60,90))
			portrait.material = preload("res://outfit_art.gd").portrait_material()
	else:
		Art.icon(portraits,Art.currency(1),Vector2(48,48))
	var text := label(_result,15)
	box.add_child(text)
	var close := button(box,"확인",overlay.queue_free)
	var layout := func():
		var factor := Type.screen_scale(self)
		center.scale = Vector2.ONE/factor
		center.size = size*factor
		panel.custom_minimum_size.x = minf(360,center.size.x-32)
		for portrait in portraits.get_children(): portrait.custom_minimum_size = Vector2(minf(60,(center.size.x-96)/4),80)
		Type.refresh_tree(center)
	overlay.resized.connect(layout)
	layout.call_deferred()
	close.grab_focus.call_deferred()
	_result = ""
	if progress.save_error.is_empty(): _receipt.hide()

func refresh() -> void:
	if progress == null or stock == null: return
	stock.text = "무지개별 %d  ·  별실 %d  ·  금화 %d" % [progress.rainbow,progress.thread,progress.gold]
	var text_parts := PackedStringArray()
	var craftable := progress.craftable_rainbows()
	for i in 7:
		text_parts.append("%s %s" % [Loot.STAR_CANDY_NAMES[i],Type.amount(progress.stars[i])])
		_star_counts[i].text = "%s\n%s" % [Loot.STAR_CANDY_NAMES[i],Type.amount(progress.stars[i])]
	colors.text = "  ·  ".join(text_parts.slice(0,4)) + "\n" + "  ·  ".join(text_parts.slice(4,7))
	craft.disabled = craftable <= 0
	craft.text = "무지개별 %d개 모두 만들기\n일곱 색 각각 %d개 사용" % [craftable,craftable] if craftable > 0 else "일곱 색 별사탕이 필요해요"
	exchange.disabled = source.selected == target.selected or progress.stars[source.selected] < 3
	draw_button.disabled = progress.rainbow < 1
	draw_ten_button.disabled = progress.rainbow < 10
	pity_label.text = "최상위 천장 %d / 300" % progress.pity
	_pity_bar.value = progress.pity
	result_label.text = _result
	if not progress.save_error.is_empty(): result_label.text += "\n" + progress.save_error
	_receipt.visible = not result_label.text.strip_edges().is_empty()
	for item in wardrobe.get_children():
		wardrobe.remove_child(item)
		item.queue_free()
	Art.help_button(wardrobe,"착용·강화 안내","장착한 한 세트가 네 동료 모두에게 적용돼요.\n레벨과 시설로 성장한 능력치에 의상 비율을 곱해요.\n\n강화하면 모든 능력치가 단계마다 5%p 올라요. 최대 +3까지 강화할 수 있어요.\n\n미소유 상위 의상은 별실로 선택 획득할 수 있어요. 각 버튼에서 필요한 별실을 확인해 주세요.")
	for id in Progress.OUTFITS:
		var rank: int = progress.owned.get(id,0)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation",6)
		var card := PanelContainer.new()
		wardrobe.add_child(card)
		Art.panel(card,"card2" if id == "top" else "card0",16)
		card.add_child(box)
		box.name = "Outfit_" + id
		box.add_child(label("%s%s%s" % [progress.outfit_name(id)," +%d" % rank if rank > 0 else ""," · 장착 중" if progress.equipped == id else ""],18))
		if id != "base":
			var preview := HBoxContainer.new()
			box.add_child(preview)
			for role in 4:
				var portrait := TextureRect.new()
				portrait.texture = preload("res://outfit_art.gd").portrait(role,progress.visual_outfit(id))
				portrait.material = preload("res://outfit_art.gd").portrait_material()
				portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				portrait.custom_minimum_size = Vector2(48,96 if progress.is_awakened(id) else 72)
				portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				preview.add_child(portrait)
		box.add_child(label("HP +%d%% · 공격 +%d%%\n방어 +%d%% · 회복 +%d%%" % [roundi((progress.outfit_multiplier(id,0)-1)*100),roundi((progress.outfit_multiplier(id,1)-1)*100),roundi((progress.outfit_multiplier(id,2)-1)*100),roundi((progress.outfit_multiplier(id,3)-1)*100)]))
		if id == "top":
			Art.help_button(box,"보스 효과·각성 상세","현재 보스 효과\n주는 최종 피해 +8% · 받는 최종 피해 −8%\n각성 효과 적용 중" if progress.is_awakened(id) else "현재 보스 효과\n주는 최종 피해 +5% · 받는 최종 피해 −5%\n\n+3 강화 시 ‘별의 초월자’로 각성해요.\n모든 능력치 +81%\n보스전 최종 피해 +8% · 받는 피해 −8%")
		if progress.owned.has(id):
			var equip_button := button(box,"네 동료에게 장착",func(): progress.equip(id))
			equip_button.disabled = progress.equipped == id
			if id != "base":
				var cost: int = Progress.UPGRADE_COSTS[rank] if rank < 3 else 0
				var caption := "각성 완료" if progress.is_awakened(id) else "최대 강화"
				if rank < 3: caption = "각성 · 별실 30" if id == "top" and rank == 2 else "강화 · 별실 %d · +5%%p" % cost
				var upgrade_button := button(box,caption,func(): _upgrade_outfit(id))
				upgrade_button.disabled = rank == 3 or progress.thread < cost
		elif id in Progress.UPPERS:
			var choose := button(box,"선택 획득 · 별실 %d" % progress.choice_cost(),func(): progress.choose_outfit(id))
			choose.disabled = progress.thread < progress.choice_cost()
		else:
			box.add_child(label("의상 뽑기 또는 300회 천장으로 획득"))
