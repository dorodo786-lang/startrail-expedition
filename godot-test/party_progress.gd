extends RefCounted
## Single persisted ledger for growth, rewards, wardrobe and permanent-pool pity.
signal changed
signal stats_changed
const PARTY_NAME := "별길여행단"
const ROLE_NAMES := ["탱커", "버퍼", "마법 딜러", "힐러"]
const BASE_STATS := [
	{"max_health":1100,"attack":75,"defense":90,"healing_power":0},
	{"max_health":800,"attack":60,"defense":55,"healing_power":0},
	{"max_health":720,"attack":120,"defense":40,"healing_power":0},
	{"max_health":780,"attack":45,"defense":45,"healing_power":110},
]
const OUTFITS := {
	"base":{"name":"기본 의상","values":[1.0,1.0,1.0,1.0]},
	"balanced":{"name":"상위 · 균형형","values":[1.5,1.5,1.5,1.5]},
	"assault":{"name":"상위 · 공격형","values":[1.35,1.65,1.25,1.35]},
	"ward":{"name":"상위 · 수호형","values":[1.65,1.4,1.75,1.4]},
	"bloom":{"name":"상위 · 회복형","values":[1.4,1.45,1.4,1.85]},
	"ember":{"name":"상위 · 잿불기사단","values":[1.50,1.52,1.50,1.37]},
	"tide":{"name":"상위 · 푸른항해자","values":[1.45,1.47,1.45,1.67]},
	"grove":{"name":"상위 · 숲의수호자","values":[1.52,1.42,1.57,1.62]},
	"frost":{"name":"상위 · 서리궁정","values":[1.57,1.45,1.62,1.45]},
	"storm":{"name":"상위 · 폭풍전령","values":[1.42,1.57,1.37,1.42]},
	"moon":{"name":"상위 · 달빛무도회","values":[1.37,1.55,1.32,1.60]},
	"dawn":{"name":"상위 · 여명성가대","values":[1.46,1.43,1.48,1.73]},
	"dusk":{"name":"상위 · 황혼사냥꾼","values":[1.42,1.58,1.37,1.36]},
	"top":{"name":"최상위 · 별의 의상","values":[1.56,1.56,1.56,1.56]},
}
const STATS := ["max_health","attack","defense","healing_power"]
const UPPERS := ["balanced","assault","ward","bloom","ember","tide","grove","frost","storm","moon","dawn","dusk"]
const AWAKENED_NAME := "각성 · 별의 초월자"
const AWAKENING_BONUS := .10
const HARD_PITY := 300
const UPGRADE_COSTS := [10,20,30]
const LAST_PUBLIC_STAGE := 155
var level := 1
var experience := 0
var growth := {"max_health":0.0,"attack":0.0,"defense":0.0,"healing_power":0.0}
var gold := 0
var stars := PackedInt32Array([0,0,0,0,0,0,0])
var rainbow := 0
var thread := 0
var pity := 0
var pulls := 0
var owned := {"base":0}
var equipped := "base"
var cleared: Dictionary = {}
var frontier := 0
var current_stage := 0
var repeat_mode := false
var prologue_completed := false
var event_decks: Dictionary = {}
var last_events: Dictionary = {}
var story_flags: Dictionary = {}
var pending_story := ""
var rng := RandomNumberGenerator.new()
var save_path := ""
var save_error := ""

func _init() -> void:
	rng.randomize()

func experience_needed() -> int:
	return 100 + (level - 1) * 5

func facility_multiplier(stat: String, extra: float = 0.0) -> float:
	var units: float = growth[stat] + extra
	# Early visits matter; the long-term +90% ceiling stays unchanged.
	return 1.0 + 0.90 * units / (units + 2.0)

func stats_for(role: int) -> Dictionary:
	var result: Dictionary = BASE_STATS[role].duplicate()
	for i in STATS.size():
		var stat: String = STATS[i]
		result[stat] = roundi(BASE_STATS[role][stat] * (1.0 + .05 * (level - 1)) * facility_multiplier(stat) * outfit_multiplier(equipped,i))
	return result

# Derived from the existing rank: old +3 saves awaken without a migration or a second item.
func is_awakened(id: String = "") -> bool:
	return (equipped if id.is_empty() else id) == "top" and int(owned.get("top",0)) >= 3

func visual_outfit(id: String = "") -> String:
	var selected := equipped if id.is_empty() else id
	return "top_awakened" if is_awakened(selected) else selected

func outfit_name(id: String) -> String:
	return AWAKENED_NAME if is_awakened(id) else str(OUTFITS[id].name)

func outfit_multiplier(id: String, stat: int) -> float:
	return float(OUTFITS[id].values[stat]) + .05 * int(owned.get(id,0)) + (AWAKENING_BONUS if is_awakened(id) else 0.0)

func _grant_xp(amount: int) -> void:
	experience += amount
	while experience >= experience_needed():
		experience -= experience_needed()
		level += 1

func buy_service(tier: int, stat: String, boost: bool = false) -> Dictionary:
	if tier < 1 or tier > 3 or not growth.has(stat):
		return {"error":"선택한 서비스를 확인해 주세요."}
	var cost := tier * 80
	if pending_story == "carrot_trade_outro" and not has_recovered_star() and gold - cost < 2:
		return {"error":"별을 돌려받을 금화 2개는 남겨 둬야 해요."}
	if gold < cost:
		return {"error":"금화가 부족해요."}
	if boost and star_total() < 3:
		return {"error":"별사탕 3개가 필요해요."}
	var before: Array = []
	for role in 4:
		before.append(stats_for(role))
	var used := PackedInt32Array([0,0,0,0,0,0,0])
	if boost:
		for n in 3:
			var color := 0
			for i in 7:
				if stars[i] > stars[color]: color = i
			stars[color] -= 1
			used[color] += 1
	gold -= cost
	var units := tier * (1.5 if boost else 1.0)
	var xp := roundi(units * 40)
	growth[stat] += units
	_grant_xp(xp)
	_commit(true)
	var gains: Array = []
	for role in 4:
		gains.append(int(stats_for(role)[stat]) - int(before[role][stat]))
	return {"cost":cost,"xp":xp,"units":units,"stars":Array(used),"gains":gains,"boost":boost}

func star_total() -> int:
	var total := 0
	for amount in stars: total += amount
	return total

func craft_rainbow() -> int:
	# Craft every complete seven-color set in one transaction; return the actual yield.
	var count := craftable_rainbows()
	if count <= 0: return 0
	for i in 7: stars[i] -= count
	rainbow += count
	_commit()
	return count

func craftable_rainbows() -> int:
	var count := stars[0]
	for amount in stars: count = mini(count, amount)
	return count

func exchange_star(source: int, target: int) -> bool:
	if source < 0 or target < 0 or source >= 7 or target >= 7 or source == target or stars[source] < 3:
		return false
	stars[source] -= 3
	stars[target] += 1
	_commit()
	return true

func draw_outfit() -> Dictionary:
	if rainbow < 1: return {"error":"무지개별 1개가 필요해요."}
	return _resolve_draw(rng.randf())

func draw_outfits(count: int = 10) -> Dictionary:
	if count != 1 and count != 10: return {"error":"1회 또는 10회 뽑기를 선택해 주세요."}
	if rainbow < count: return {"error":"무지개별 %d개가 필요해요." % count}
	var results: Array[Dictionary] = []
	var earned := 0
	# Resolve in order so pity resets and duplicates within this batch match singles.
	# Publish and save the complete batch once, without exposing partial results.
	for i in count:
		var result := _resolve_draw(rng.randf(),false)
		results.append(result)
		earned += int(result.thread)
	_commit()
	return {"results":results,"thread":earned,"count":count}

# Probability injection is private and used by deterministic boundary tests only.
func _resolve_draw(roll: float, commit: bool = true) -> Dictionary:
	if rainbow < 1: return {"error":"무지개별 1개가 필요해요."}
	rainbow -= 1
	pity += 1
	pulls += 1
	thread += 1
	var id := ""
	var guaranteed := pity >= HARD_PITY
	if guaranteed or roll < .0003:
		id = "top"
		pity = 0
	elif roll < .02:
		id = UPPERS[clampi(int((roll - .0003) / .0197 * UPPERS.size()), 0, UPPERS.size()-1)]
	var duplicate := not id.is_empty() and owned.has(id)
	var earned := 1
	if duplicate:
		earned += 40 if id == "top" else 12
		thread += earned - 1
	elif not id.is_empty():
		owned[id] = 0
	if commit: _commit()
	return {"outfit":id,"duplicate":duplicate,"thread":earned,"guaranteed":guaranteed}

func choice_cost() -> int:
	for id in UPPERS:
		if owned.has(id): return 60
	return 40

func choose_outfit(id: String) -> bool:
	if not id in UPPERS or owned.has(id) or thread < choice_cost(): return false
	thread -= choice_cost()
	owned[id] = 0
	_commit()
	return true

func equip(id: String) -> bool:
	if not owned.has(id): return false
	equipped = id
	_commit(true)
	return true

func upgrade(id: String) -> bool:
	if id == "base" or not owned.has(id): return false
	var rank := int(owned[id])
	if rank >= 3 or thread < UPGRADE_COSTS[rank]: return false
	thread -= UPGRADE_COSTS[rank]
	owned[id] = rank + 1
	_commit(true)
	return true

func boss_damage_multiplier(boss: bool, incoming: bool = false) -> float:
	if not boss or equipped != "top": return 1.0
	if is_awakened(): return .92 if incoming else 1.08
	return .95 if incoming else 1.05

func chapter(index: int) -> int:
	return (index / 26) * 5 + mini((index % 26) / 5, 4)

func pending_story_stage() -> int:
	return {"forest_toll_outro":25,"canyon_lazy_outro":51,"crystal_guard_outro":77,"highland_passage_outro":103,"dragon_sale_outro":129,"carrot_trade_outro":155}.get(pending_story,-1)

func has_recovered_star() -> bool:
	return bool(story_flags.get("carrot_trade_paid",false))

func has_completed_ending() -> bool:
	return bool(story_flags.get("village_ending_complete",false))

func needs_village_ending() -> bool:
	return has_recovered_star() and not has_completed_ending()

func complete_village_ending() -> void:
	if not needs_village_ending(): return
	story_flags["village_ending_complete"] = true
	_commit()

func pay_for_story_star() -> bool:
	# The caller persists payment, story completion and cleared pending state together.
	if has_recovered_star(): return true
	if not cleared.has("155") or gold < 2: return false
	gold -= 2
	story_flags["carrot_trade_paid"] = true
	return true

func settle_clear(stage: Dictionary) -> Dictionary:
	var index := int(stage.index) - 1
	var key := str(index)
	var first := not cleared.has(key)
	var multiplier := 1.0 if first else pow(.85, maxi(0, chapter(frontier) - chapter(index)))
	var coins := int(stage.gold) if first else maxi(1, roundi(int(stage.gold) * .75 * multiplier))
	var added := PackedInt32Array([0,0,0,0,0,0,0])
	var rainbows := 0
	if first and stage.boss:
		added.fill(1)
		rainbows = 2
	else:
		var expected := 4.0 if first else 2.0 * multiplier
		var count := floori(expected) + int(rng.randf() < fmod(expected, 1.0))
		for i in count: added[rng.randi_range(0,6)] += 1
	gold += coins
	for i in 7: stars[i] += added[i]
	rainbow += rainbows
	cleared[key] = true
	frontier = maxi(frontier, mini(index + 1, 156))
	current_stage = pending_story_stage() if pending_story_stage() >= 0 else mini(index if repeat_mode else frontier, LAST_PUBLIC_STAGE)
	_commit()
	return {"first":first,"gold":coins,"stars":Array(added),"rainbow":rainbows}

func _commit(stats: bool = false) -> void:
	save_game()
	if stats: stats_changed.emit()
	changed.emit()

func snapshot() -> Dictionary:
	return {"version":2,"level":level,"experience":experience,"growth":growth.duplicate(),
		"gold":gold,"stars":Array(stars),"rainbow":rainbow,"thread":thread,"pity":pity,"pulls":pulls,
		"owned":owned.duplicate(),"equipped":equipped,"cleared":cleared.duplicate(),
		"frontier":frontier,"current_stage":current_stage,"repeat_mode":repeat_mode,"prologue_completed":prologue_completed,
		"event_decks":event_decks.duplicate(true),"last_events":last_events.duplicate(),
		"story_flags":story_flags.duplicate(),"pending_story":pending_story}

func save_game() -> bool:
	if save_path.is_empty(): return true
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		save_error = "진행 상황을 저장하지 못했어요. 저장 공간을 확인해 주세요."
		return false
	file.store_string(JSON.stringify(snapshot()))
	file.flush()
	file.close()
	if FileAccess.file_exists(save_path):
		DirAccess.copy_absolute(save_path, save_path + ".bak")
	var result := DirAccess.rename_absolute(save_path + ".tmp", save_path)
	save_error = "" if result == OK else "진행 상황을 저장하지 못했어요."
	return result == OK

func load_game(path: String) -> bool:
	save_path = path
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(candidate)) != OK: continue
		var parsed = parser.data
		if typeof(parsed) != TYPE_DICTIONARY or not _valid_save(parsed): continue
		level = int(parsed.level)
		experience = int(parsed.experience)
		growth = parsed.growth.duplicate()
		gold = int(parsed.gold)
		stars = PackedInt32Array(parsed.stars)
		rainbow = int(parsed.rainbow)
		thread = int(parsed.thread)
		pity = int(parsed.pity)
		pulls = int(parsed.pulls)
		owned = parsed.owned.duplicate()
		for id in owned: owned[id] = int(owned[id])
		equipped = parsed.equipped
		cleared = parsed.cleared.duplicate()
		frontier = int(parsed.frontier)
		current_stage = int(parsed.current_stage)
		repeat_mode = bool(parsed.get("repeat_mode",false))
		prologue_completed = bool(parsed.prologue_completed)
		event_decks = parsed.get("event_decks", {}).duplicate(true)
		last_events = parsed.get("last_events", {}).duplicate()
		story_flags = parsed.get("story_flags", {}).duplicate()
		pending_story = parsed.get("pending_story", "")
		return true
	return false

func _valid_save(data: Dictionary) -> bool:
	for key in snapshot():
		if key in ["repeat_mode","story_flags","pending_story"]: continue
		if not data.has(key): return false
	if data.version != 2 or typeof(data.growth) != TYPE_DICTIONARY or typeof(data.owned) != TYPE_DICTIONARY or typeof(data.cleared) != TYPE_DICTIONARY: return false
	for key in ["level","experience","gold","rainbow","thread","pity","pulls","frontier","current_stage"]:
		if typeof(data[key]) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(data[key])) or data[key] < 0: return false
	if data.level < 1 or data.pity >= 300 or data.frontier > 156 or data.current_stage > LAST_PUBLIC_STAGE: return false
	if typeof(data.get("story_flags",{})) != TYPE_DICTIONARY or data.get("pending_story","") not in ["","forest_toll_outro","canyon_lazy_outro","crystal_guard_outro","highland_passage_outro","dragon_sale_outro","carrot_trade_outro"]: return false
	if data.get("pending_story","") == "carrot_trade_outro" and not data.get("story_flags",{}).get("carrot_trade_paid",false) and data.gold < 2: return false
	if typeof(data.stars) != TYPE_ARRAY or data.stars.size() != 7: return false
	for amount in data.stars:
		if typeof(amount) not in [TYPE_FLOAT,TYPE_INT] or amount < 0: return false
	for stat in STATS:
		if not data.growth.has(stat) or typeof(data.growth[stat]) not in [TYPE_FLOAT,TYPE_INT] or data.growth[stat] < 0: return false
	if not data.owned.has("base") or not data.owned.has(data.equipped): return false
	for id in data.owned:
		if not OUTFITS.has(id) or typeof(data.owned[id]) not in [TYPE_FLOAT,TYPE_INT] or data.owned[id] < 0 or data.owned[id] > 3: return false
	return typeof(data.event_decks) == TYPE_DICTIONARY and typeof(data.last_events) == TYPE_DICTIONARY
