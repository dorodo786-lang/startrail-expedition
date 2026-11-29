extends RefCounted

signal skill_cast(role: int, skill: int, origin: Vector2, aim: Vector2)
signal impact(at: Vector2, role: int)
signal magic_landed(skill: int, aim: Vector2)
signal basic_attack(role: int, origin: Vector2, target: Fighter, flight_time: float)
signal loot_dropped(at: Vector2, coins: int, candy: int)

enum Role { GUARD, BUFFER, MAGE, HEALER }

const Skills := preload("res://skills.gd")
const Balance := preload("res://campaign_balance.gd")
const PartyProgress := preload("res://party_progress.gd")
const FULL_HEALTH := 100
const MAX_CHARGE := 100.0
const ULTIMATE_COOLDOWN := 18.0
const PASSIVE_CHARGE_RATE := 2.2
const DAMAGE_CHARGE_PER_HP := [0.35, 0.25, 0.35, 0.20]
const PROTECTION_CHARGE_PER_HP := 0.50
const HEAL_CHARGE_PER_HP := 0.65
const BUFFER_DAMAGE_CHARGE_PER_HP := 0.45
const BUFFER_HASTE_CHARGE := 2.0
const BUFFER_SHARE_CHARGE_RATE := 0.55
const ENEMY_COUNT := 8
const STAR_CANDY_NAMES := ["빨강", "주황", "노랑", "초록", "파랑", "남색", "보라"]
const STAR_CANDY_COLORS := [
	Color("#ec505f"), Color("#f78733"), Color("#f3cb39"), Color("#4eb969"),
	Color("#459fec"), Color("#565fd1"), Color("#ad61d9"),
]
## X projects onto screen vertical; compensate its low-angle foreshortening.
const MOVE_AXIS_SCALE := Vector2(3.2, 1.35)
const FIELD_BACK := -5.65
const FIELD_FRONT := 9.8
const FIELD_NEAR := 4.25
const FIELD_FAR := -6.15
const ENEMY_REACH := 1.65
const ENEMY_HIT_RADIUS := 0.78
const ENEMY_WINDUP := 0.62
const RANGED_REACH := 6.6
const SKILL_RECOVERY := 0.27
const ULTIMATE_RECOVERY := 0.58
const BASIC_RECOVERY := 0.26
const ENEMY_LANES := [-4.3, -0.9, 2.7, 7.8]
const FORMATION := [
	Vector2(-2.85, -1.74), Vector2(2.83, -0.74),
	Vector2(-3.05, 1.86), Vector2(2.54, 2.97),
]
const FIGHT_STATIONS := [
	Vector2.ZERO, Vector2(4.9, 0.25), Vector2(-3.65, 2.55), Vector2(8.9, 3.60),
]


class Fighter:
	var position: Vector2
	var aim := Vector2.ZERO
	var movement := Vector2.ZERO
	var health := FULL_HEALTH
	var max_health := FULL_HEALTH
	var interval := 3.0
	var aoe_attack := 0
	var aoe_interval := 0.0
	var aoe_left := 0.0
	var aoe_windup := 0.0
	var archetype := "light"
	var attack := 0
	var defense := 0
	var healing_power := 0
	var windup := 0.0
	var recovery := 0.0
	var cooldown := 0.0
	var stun := 0.0
	var slow := 0.0
	var evade_cooldown := 0.0
	var dodge_lane := 0.0
	var dodging := false
	var guarding := false
	var shield := 0
	var shield_left := 0.0
	var shield_role := -1
	var regen_left := 0.0
	var regen_tick := 0.0
	var regen_amount := 0
	var charge := 0.0
	var ultimate_cooldown := 0.0
	var skills := PackedFloat32Array([0, 0, 0, 0])
	var casting := -1
	var released_skill := -1
	var target_index := -1
	var species := "slime"

	func _init(at: Vector2) -> void:
		position = at

	func tick(delta: float, speed: float = 1.0) -> int:
		cooldown = maxf(cooldown - delta * speed, 0.0)
		recovery = maxf(recovery - delta * speed, 0.0)
		stun = maxf(stun - delta, 0.0)
		slow = maxf(slow - delta, 0.0)
		evade_cooldown = maxf(evade_cooldown - delta, 0.0)
		shield_left = maxf(shield_left - delta, 0.0)
		if shield_left == 0.0:
			shield = 0
			shield_role = -1
		var regenerated := 0
		if regen_left > 0.0:
			regen_left -= delta
			regen_tick -= delta
			if regen_tick <= 0.0:
				regenerated = heal(regen_amount)
				regen_tick += 0.60
		for i in Skills.ULTIMATE:
			skills[i] = maxf(skills[i] - delta * speed, 0.0)
		movement = Vector2.ZERO
		return regenerated

	func move(goal: Vector2, speed: float, delta: float) -> void:
		goal.x = clampf(goal.x, FIELD_BACK, FIELD_FRONT)
		goal.y = clampf(goal.y, FIELD_FAR, FIELD_NEAR)
		var next := (position / MOVE_AXIS_SCALE).move_toward(goal / MOVE_AXIS_SCALE, speed * delta) * MOVE_AXIS_SCALE
		next = next.clamp(Vector2(FIELD_BACK,FIELD_FAR),Vector2(FIELD_FRONT,FIELD_NEAR))
		movement = next - position
		position = next

	func protect(amount: int, seconds: float, role: int) -> void:
		if amount > shield:
			shield = amount
			shield_role = role
		shield_left = maxf(shield_left, seconds)

	func hurt(amount: int) -> int:
		var absorbed := mini(shield, amount)
		shield -= absorbed
		health = maxi(0, health - (amount - absorbed))
		if health == 0:
			windup = 0.0
			casting = -1
			released_skill = -1
			recovery = 0.0
			movement = Vector2.ZERO
		return absorbed

	func heal(amount: int) -> int:
		if health <= 0:
			return 0
		var restored := mini(amount, max_health - health)
		health += restored
		return restored

	func health_ratio() -> float:
		return float(health) / max_health

	func gain_charge(amount: float) -> float:
		if health <= 0:
			return 0.0
		var gained := minf(amount, MAX_CHARGE - charge)
		charge += gained
		return gained


class BasicShot:
	var role: int
	var target: Fighter
	var time_left: float

	func _init(attacker_role: int, enemy: Fighter, flight_time: float) -> void:
		role = attacker_role
		target = enemy
		time_left = flight_time


var allies: Array[Fighter] = []
var enemies: Array[Fighter] = []
var basic_shots: Array[BasicShot] = []
var party_size := 1
var encounter_side := 1.0
var wind_left := 0.0
var power_left := 0.0
var bolt_left := 0.0
var bolt_duration := 0.0
var bolt_from := Vector2.ZERO
var bolt_aim := Vector2.ZERO
var bolt_skill := -1
var recent_role := -1
var recent_skill := -1
var recent_left := 0.0
var attack_window := 0.0
var gold: int:
	get: return party_progress.gold
	set(value): party_progress.gold = value
var star_candies: PackedInt32Array:
	get: return party_progress.stars
	set(value): party_progress.stars = value
var encounter_boss := false
var loot_rng := RandomNumberGenerator.new()
var party_progress := PartyProgress.new()


func _init() -> void:
	loot_rng.randomize()
	for at in FORMATION:
		allies.append(Fighter.new(at))
	for i in ENEMY_COUNT:
		enemies.append(Fighter.new(Vector2.ZERO))
	party_progress.stats_changed.connect(_refresh_ally_stats)
	_refresh_ally_stats()


func use_party_progress(progress: PartyProgress) -> void:
	if party_progress == progress:
		return
	party_progress.stats_changed.disconnect(_refresh_ally_stats)
	party_progress = progress
	party_progress.stats_changed.connect(_refresh_ally_stats)
	_refresh_ally_stats()


func _refresh_ally_stats() -> void:
	for i in allies.size():
		_apply_ally_stats(allies[i], i)


func _apply_ally_stats(member: Fighter, role: int) -> void:
	var ratio := member.health_ratio()
	var stats := party_progress.stats_for(role)
	member.max_health = stats.max_health
	member.health = maxi(1, roundi(ratio * member.max_health)) if ratio > 0.0 else 0
	member.attack = stats.attack
	member.defense = stats.defense
	member.healing_power = stats.healing_power


func reset_encounter(depth: float, side: float, lineup: Array = [], balance: Dictionary = {}) -> void:
	if balance.is_empty(): balance = Balance.entry(0)
	encounter_boss = bool(balance.boss)
	encounter_side = side
	wind_left = 0.0
	power_left = 0.0
	bolt_left = 0.0
	basic_shots.clear()
	recent_left = 0.0
	attack_window = 0.0
	for i in ENEMY_COUNT:
		var mob := Fighter.new(_enemy_station(i, depth))
		var data: Dictionary = balance.monsters[i] if i < balance.monsters.size() else {}
		mob.max_health = int(data.get("hp", 1))
		mob.attack = int(data.get("attack", 0))
		mob.defense = int(data.get("defense", 0))
		mob.interval = float(data.get("interval", 3.0))
		mob.archetype = data.get("archetype", "light")
		mob.aoe_attack = int(data.get("aoe_attack", 0))
		mob.aoe_interval = float(data.get("aoe_interval", 0.0))
		mob.aoe_left = mob.aoe_interval
		mob.health = mob.max_health
		mob.species = str(lineup[i]) if i < lineup.size() else "slime"
		if mob.species.is_empty() or data.is_empty():
			mob.health = 0
		mob.cooldown = 0.28 + (i % 4) * 0.21
		enemies[i] = mob
	for i in allies.size():
		var member := Fighter.new(allies[i].position)
		_apply_ally_stats(member, i)
		member.charge = allies[i].charge
		member.ultimate_cooldown = allies[i].ultimate_cooldown
		member.recovery = 0.1 * i
		allies[i] = member


func _enemy_station(index: int, depth: float) -> Vector2:
	var rank := index >> 2
	var lane: float = ENEMY_LANES[index % 4]
	var stagger := encounter_side * (0.45 if rank == 0 else -0.60)
	return Vector2(lane + stagger, depth - rank * 1.68 + absf(lane) * 0.07)


func march(depth: float, delta: float) -> void:
	for i in enemies.size():
		var mob := enemies[i]
		var at := _enemy_station(i, depth)
		var previous := mob.position
		mob.position = at
		mob.movement = at - previous
	for i in party_size:
		allies[i].move(FORMATION[i], 3.4, delta)


func finish_encounter() -> void:
	wind_left = 0.0
	power_left = 0.0
	bolt_left = 0.0
	basic_shots.clear()
	for mob in enemies:
		mob.windup = 0.0
	for member in allies:
		member.windup = 0.0
		member.casting = -1
		member.movement = Vector2.ZERO
		member.guarding = false


func settle(delta: float) -> void:
	for member in allies:
		member.recovery = maxf(member.recovery - delta, 0.0)


func advance_ultimate_cooldowns(elapsed: float) -> void:
	for member in allies:
		member.ultimate_cooldown = maxf(member.ultimate_cooldown - elapsed, 0.0)


func set_party_size(count: int) -> void:
	party_size = count
	if count == 1:
		wind_left = 0.0
		power_left = 0.0
		bolt_left = 0.0
		basic_shots.clear()
		for i in range(1, allies.size()):
			var member := allies[i]
			member.windup = 0.0
			member.casting = -1
			member.released_skill = -1
			member.guarding = false
			member.dodging = false


func party_health() -> int:
	var total := 0
	for i in party_size:
		total += allies[i].health
	return total


func party_max_health() -> int:
	var total := 0
	for i in party_size:
		total += allies[i].max_health
	return total


func enemies_alive() -> int:
	var total := 0
	for mob in enemies:
		total += int(mob.health > 0)
	return total


func enemy_health() -> int:
	var total := 0
	for mob in enemies:
		total += mob.health
	return total


func enemy_max_health() -> int:
	var total := 0
	for mob in enemies:
		total += mob.max_health
	return total


func enemy_attacking() -> bool:
	for mob in enemies:
		if mob.health > 0 and mob.windup > 0.0:
			return true
	return false


func enemy_is_ranged(index: int) -> bool:
	return enemies[index].archetype == "ranged"


func advance(delta: float) -> void:
	wind_left = maxf(wind_left - delta, 0.0)
	power_left = maxf(power_left - delta, 0.0)
	recent_left = maxf(recent_left - delta, 0.0)
	attack_window = maxf(attack_window - delta, 0.0)
	_advance_bolt(delta)
	_advance_basic_shots(delta)
	for i in party_size:
		var member := allies[i]
		if member.health <= 0:
			continue
		var haste := 1.5 if wind_left > 0.0 and i != Role.BUFFER else 1.0
		var regenerated := member.tick(delta, haste)
		if regenerated > 0 and party_size > Role.HEALER:
			allies[Role.HEALER].gain_charge(regenerated * HEAL_CHARGE_PER_HP)
		member.gain_charge(delta * PASSIVE_CHARGE_RATE)
		_step_ally(member, i, delta, haste)
	for i in enemies.size():
		var mob := enemies[i]
		if mob.health <= 0:
			continue
		mob.tick(delta)
		_step_enemy(mob, i, delta)


func _step_ally(member: Fighter, role: int, delta: float, haste: float) -> void:
	member.guarding = false
	var threat := _incoming_strike(member.position)
	var committed := member.casting == Skills.ULTIMATE or member.recovery > 0.12 or (
		member.windup > 0.0 and member.windup < 0.16
	)
	if threat != null and not committed:
		if role == Role.GUARD and party_size > 1 and member.health_ratio() >= 0.38:
			member.guarding = true
		elif member.evade_cooldown <= 0.0 and not member.dodging:
			member.dodging = true
			member.dodge_lane = _evade_lane(member.position.x, threat.aim.x, 1.12)
			member.evade_cooldown = 1.1
			member.casting = -1
			member.windup = 0.0
	if member.dodging:
		member.move(Vector2(member.dodge_lane, member.position.y), 5.8, delta)
		member.dodging = absf(member.position.x - member.dodge_lane) > 0.05
		return

	if member.casting >= 0:
		member.windup = maxf(member.windup - delta * haste, 0.0)
		if member.windup == 0.0:
			if member.casting == Skills.BASIC_ATTACK:
				_resolve_basic(member, role)
			else:
				_resolve_skill(member, role)
		return
	if member.recovery > 0.0:
		return
	var target := _nearest_enemy(member.position)
	if target == null:
		return
	if _prepare_skill(member, role, target):
		return
	if member.guarding:
		return

	var attack: Dictionary = Skills.BASIC_ATTACKS[role]
	if member.position.distance_to(target.position) <= attack.range:
		if member.cooldown <= 0.0:
			member.casting = Skills.BASIC_ATTACK
			member.aim = target.position
			member.windup = attack.cast
		return

	var station: Vector2 = member.position if role == Role.GUARD else FIGHT_STATIONS[role]
	var goal := target.position.move_toward(station, float(attack.range) - 0.6)
	member.move(goal + _separation(member, allies, party_size, 1.45), 3.45, delta)


func _resolve_basic(member: Fighter, role: int) -> void:
	member.casting = -1
	var target := _nearest_enemy(member.position)
	var attack: Dictionary = Skills.BASIC_ATTACKS[role]
	if target == null or member.position.distance_to(target.position) > attack.range + 0.25:
		return
	member.aim = target.position
	member.released_skill = Skills.BASIC_ATTACK
	member.recovery = BASIC_RECOVERY
	member.cooldown = attack.cooldown
	_credit_haste(role)
	var flight_time := 0.0
	if role != Role.GUARD:
		flight_time = clampf(member.position.distance_to(target.position) / 17.0, 0.15, 0.46)
		basic_shots.append(BasicShot.new(role, target, flight_time))
	basic_attack.emit(role, member.position, target, flight_time)
	if role == Role.GUARD:
		_hit_enemy(target, member.attack, role)


func _advance_basic_shots(delta: float) -> void:
	for i in range(basic_shots.size() - 1, -1, -1):
		var shot := basic_shots[i]
		shot.time_left -= delta
		if shot.time_left > 0.0:
			continue
		basic_shots.remove_at(i)
		if shot.target.health > 0:
			_hit_enemy(shot.target, allies[shot.role].attack, shot.role)


func _prepare_skill(member: Fighter, role: int, target: Fighter) -> bool:
	var gap := member.position.distance_to(target.position)
	var injured := _injured_ally(member.position, Skills.HEAL_REACH) if role == Role.HEALER else -1
	var wounded := _wounded_count(0.86)
	var best_skill := -1
	var best_score := 0
	var best_aim := member.position
	var ultimate_ready := member.charge >= MAX_CHARGE and member.ultimate_cooldown <= 0.0
	for index in Skills.ULTIMATE + 1:
		var ready := ultimate_ready if index == Skills.ULTIMATE else member.skills[index] <= 0.0
		if not ready:
			continue
		var data: Dictionary = Skills.SETS[role][index]
		var aim := target.position if role == Role.GUARD or role == Role.MAGE else member.position
		if role == Role.MAGE:
			if bolt_left > 0.0:
				continue
			aim = _best_enemy_center(member.position, data.range, data.radius, target.position)
		if role == Role.HEALER and index != Skills.ULTIMATE:
			if injured < 0:
				continue
			aim = allies[injured].position
		if data.range > 0.0 and member.position.distance_to(aim) > data.range:
			continue
		var score := _skill_score(member, role, index, target, aim, gap, wounded)
		if score > best_score:
			best_skill = index
			best_score = score
			best_aim = aim
	if best_skill < 0:
		return false
	member.casting = best_skill
	member.target_index = injured
	member.aim = best_aim
	member.windup = Skills.SETS[role][best_skill].cast
	return true


func _skill_score(member: Fighter, role: int, index: int, target: Fighter, aim: Vector2, gap: float, wounded: int) -> int:
	if index == Skills.ULTIMATE:
		if role == Role.HEALER and wounded == 0 and _fallen_ally() < 0:
			return 0
		return 100
	match role:
		Role.GUARD:
			match index:
				0: return 15
				1: return 47 if target.windup > 0.0 else 23
				2: return 52 if member.health_ratio() < 0.76 or (member.shield == 0 and _enemy_count_at(member.position, 2.3) >= 2) else 0
				3: return 42 if _enemy_count_at(aim, 1.85) >= 2 else 0
		Role.BUFFER:
			match index:
				0: return 36 if wind_left < 0.5 else 0
				1: return 31 if power_left < 0.5 else 0
				2: return 47 if wounded > 0 else 24
				3: return 27
		Role.MAGE:
			match index:
				0: return 15 if gap <= 8.4 else 0
				1: return 33 if _enemy_count_at(aim, 1.7) >= 2 else 0
				2: return 38 if _enemy_count_at(aim, 2.4) >= 2 else 0
				3: return 43 if _enemy_count_at(aim, 2.15) >= 3 else 0
		Role.HEALER:
			match index:
				0: return 28
				1: return 48 if _wounded_count(0.92, aim, 2.9) >= 2 else 0
				2: return 39 if wounded == 1 and gap > ENEMY_REACH else 25
				3: return 41 if _enemy_count_at(aim, 2.2) > 0 else 22
	return 0


func _resolve_skill(member: Fighter, role: int) -> void:
	var index := member.casting
	var data: Dictionary = Skills.SETS[role][index]
	member.casting = -1
	member.released_skill = index
	member.recovery = ULTIMATE_RECOVERY if index == Skills.ULTIMATE else SKILL_RECOVERY
	if index == Skills.ULTIMATE:
		member.charge = 0.0
		member.ultimate_cooldown = ULTIMATE_COOLDOWN
	else:
		member.skills[index] = data.cooldown
		_credit_haste(role)
	if index == Skills.ULTIMATE or recent_skill != Skills.ULTIMATE or recent_left <= 0.0:
		recent_role = role
		recent_skill = index
		recent_left = 1.5
	var aim := member.aim
	if role == Role.HEALER and member.target_index >= 0 and member.target_index < party_size and index != Skills.ULTIMATE:
		aim = allies[member.target_index].position
		member.aim = aim
	match role:
		Role.GUARD:
			match index:
				0: _strike_area(aim, data.radius, 3.0 if party_size == 1 else 1.9, role)
				1: _strike_area(aim, data.radius, 2.67, role, 1.05)
				2: member.protect(roundi(member.max_health * .12), 5.0, Role.GUARD)
				3: _strike_area(aim, data.radius, 2.78, role)
				4:
					_strike_area(aim, data.radius, 4.44, role, 1.20, 0.0, ENEMY_COUNT, false)
					for i in party_size:
						allies[i].protect(roundi(member.max_health * .08), 4.2, Role.GUARD)
		Role.BUFFER:
			match index:
				0: wind_left = maxf(wind_left, 4.2)
				1: power_left = maxf(power_left, 4.6)
				2:
					for i in party_size:
						allies[i].protect(roundi(member.max_health * .07), 4.2, Role.BUFFER)
				3: member.gain_charge(_share_charge(8.0) * BUFFER_SHARE_CHARGE_RATE)
				4:
					wind_left = 7.0
					power_left = 7.0
					_share_charge(12.0)
		Role.MAGE:
			bolt_from = member.position
			bolt_aim = aim
			bolt_skill = index
			bolt_duration = clampf(bolt_from.distance_to(aim) / 11.5, 0.30, 0.72)
			bolt_left = bolt_duration
		Role.HEALER:
			_resolve_healing(member, index)
	skill_cast.emit(role, index, member.position, aim)


func _credit_haste(role: int) -> void:
	if wind_left > 0.0 and role != Role.BUFFER:
		allies[Role.BUFFER].gain_charge(BUFFER_HASTE_CHARGE)


func _share_charge(amount: float) -> float:
	var granted := 0.0
	for i in party_size:
		if i != Role.BUFFER:
			granted += allies[i].gain_charge(amount)
	return granted


func _resolve_healing(member: Fighter, index: int) -> void:
	if index == Skills.ULTIMATE:
		var fallen := _fallen_ally()
		if fallen >= 0:
			allies[fallen].health = maxi(1, roundi(allies[fallen].max_health * 0.32))
		for i in party_size:
			allies[i].heal(roundi(member.healing_power * 1.31))
		return
	if member.target_index < 0 or member.target_index >= party_size:
		return
	var target := allies[member.target_index]
	if target.health <= 0 or member.position.distance_to(target.position) > Skills.HEAL_REACH:
		return
	match index:
		0: _heal(target, 1.0)
		1:
			for i in party_size:
				if allies[i].position.distance_to(target.position) <= 2.9:
					_heal(allies[i], 0.72)
		2:
			target.regen_left = 3.1
			target.regen_tick = 0.60
			target.regen_amount = roundi(member.healing_power * 0.25)
			_heal(target, 0.31)
		3:
			target.protect(roundi(member.healing_power * 1.0), 4.0, Role.HEALER)
			_heal(target, 0.5)


func _heal(member: Fighter, power: float) -> void:
	var healer := allies[Role.HEALER]
	var restored := member.heal(roundi(healer.healing_power * power))
	healer.gain_charge(restored * HEAL_CHARGE_PER_HP)


func _advance_bolt(delta: float) -> void:
	if bolt_left <= 0.0:
		return
	bolt_left = maxf(bolt_left - delta, 0.0)
	if bolt_left > 0.0:
		return
	var data: Dictionary = Skills.SETS[Role.MAGE][bolt_skill]
	var power: float = [2.42, 1.83, 2.17, 2.75, 4.33][bolt_skill]
	var stun_time := 0.55 if bolt_skill == Skills.ULTIMATE else 0.0
	var slow_time := 2.4 if bolt_skill == 1 else 0.0
	magic_landed.emit(bolt_skill, bolt_aim)
	var limit := 3 if bolt_skill == 2 else ENEMY_COUNT
	_strike_area(bolt_aim, data.radius, power, Role.MAGE, stun_time, slow_time, limit, bolt_skill != Skills.ULTIMATE)


func _strike_area(aim: Vector2, radius: float, power: float, role: int, stun_time: float = 0.0,
		slow_time: float = 0.0, limit: int = ENEMY_COUNT, credit_attacker: bool = true) -> void:
	var amount := roundi(allies[role].attack * power)
	for mob in enemies:
		if mob.health <= 0 or mob.position.distance_to(aim) > radius:
			continue
		_hit_enemy(mob, amount, role, stun_time, slow_time, credit_attacker)
		limit -= 1
		if limit == 0:
			break


func _hit_enemy(mob: Fighter, damage: int, role: int, stun_time: float = 0.0,
		slow_time: float = 0.0, credit_attacker: bool = true) -> void:
	var previous_health := mob.health
	var boosted := roundi(damage * 1.28) if power_left > 0.0 else damage
	boosted = maxi(1, roundi(boosted * 100.0 / (100.0 + mob.defense) * party_progress.boss_damage_multiplier(encounter_boss)))
	mob.hurt(boosted)
	var dealt := previous_health - mob.health
	if credit_attacker:
		allies[role].gain_charge(mini(damage, dealt) * DAMAGE_CHARGE_PER_HP[role])
	if dealt > damage:
		allies[Role.BUFFER].gain_charge((dealt - damage) * BUFFER_DAMAGE_CHARGE_PER_HP)
	mob.slow = maxf(mob.slow, slow_time)
	if stun_time > 0.0:
		mob.stun = maxf(mob.stun, stun_time)
		mob.windup = 0.0
	impact.emit(mob.position, role)
	if mob.health == 0:
		_award_loot(mob.position)


func _award_loot(_at: Vector2) -> void:
	# Reward settlement is owned by Game after victory; kills/retreats grant nothing.
	pass


func _hurt_ally(member: Fighter, raw_damage: int) -> void:
	var base_damage := maxi(1, roundi(raw_damage * 100.0 / (100.0 + member.defense) * party_progress.boss_damage_multiplier(encounter_boss, true)))
	var damage := maxi(1, roundi(base_damage * .45)) if member.guarding else base_damage
	var shield_owner := member.shield_role
	var absorbed := member.hurt(damage)
	if member.guarding:
		member.gain_charge((base_damage - damage) * PROTECTION_CHARGE_PER_HP)
	if absorbed > 0 and shield_owner >= 0 and shield_owner < party_size:
		allies[shield_owner].gain_charge(absorbed * PROTECTION_CHARGE_PER_HP)
	impact.emit(member.position, -1)


func _step_enemy(mob: Fighter, index: int, delta: float) -> void:
	var ranged := enemy_is_ranged(index)
	# A visible one-second charge precedes the boss's field-wide root pulse.
	if mob.aoe_interval > 0.0:
		mob.aoe_left -= delta
		if mob.aoe_windup > 0.0:
			mob.aoe_windup = maxf(0.0, mob.aoe_windup - delta)
			if mob.aoe_windup == 0.0:
				for member in allies:
					if member.health > 0: _hurt_ally(member, mob.aoe_attack)
				mob.aoe_left = mob.aoe_interval
			return
		if mob.aoe_left <= 0.0:
			mob.aoe_windup = 1.0
			return
	if mob.stun > 0.0:
		return
	if mob.windup > 0.0:
		mob.windup = maxf(mob.windup - delta, 0.0)
		if mob.windup == 0.0:
			mob.recovery = 0.30
			mob.cooldown = maxf(.1, mob.interval - ENEMY_WINDUP)
			for i in party_size:
				var member := allies[i]
				if member.health > 0 and member.position.distance_to(mob.aim) <= ENEMY_HIT_RADIUS:
					_hurt_ally(member, mob.attack)
		return
	if mob.recovery > 0.0:
		return
	var target := _enemy_target(mob, index)
	if target == null:
		return
	var gap := mob.position.distance_to(target.position)
	var reach := RANGED_REACH if ranged else ENEMY_REACH
	if (ranged or attack_window <= 0.0) and mob.cooldown <= 0.0 and gap <= reach:
		mob.aim = target.position
		mob.windup = ENEMY_WINDUP + (0.13 if ranged else 0.0)
		if not ranged:
			attack_window = 0.58 if party_size == 1 else 0.27
		return
	if mob.evade_cooldown <= 0.0:
		var guard := allies[Role.GUARD]
		if guard.health > 0 and guard.casting in [0, 1] and guard.aim.distance_to(mob.position) <= 0.84:
			mob.dodge_lane = _evade_lane(mob.position.x, guard.aim.x, 1.0)
			mob.evade_cooldown = 3.4
			mob.dodging = true
	if mob.dodging:
		mob.move(Vector2(mob.dodge_lane, mob.position.y), 4.8, delta)
		mob.dodging = absf(mob.position.x - mob.dodge_lane) > 0.05
		return
	var goal := target.position.move_toward(mob.position, 4.1 if ranged else 1.26)
	var speed := (1.65 + 0.10 * (index % 4)) * (0.55 if mob.slow > 0.0 else 1.0)
	mob.move(goal + _separation(mob, enemies, enemies.size(), 1.55) * 1.65, speed, delta)


func _enemy_target(mob: Fighter, index: int) -> Fighter:
	var guard := allies[Role.GUARD]
	if party_size > 1 and not enemy_is_ranged(index) and index % 3 != 2 and guard.health > 0 and mob.position.distance_to(guard.position) < 4.2:
		return guard
	var nearest: Fighter
	var distance := INF
	for i in party_size:
		var member := allies[i]
		var gap := member.position.distance_squared_to(mob.position)
		if member.health > 0 and gap < distance:
			distance = gap
			nearest = member
	return nearest


func _nearest_enemy(at: Vector2) -> Fighter:
	var nearest: Fighter
	var distance := INF
	for mob in enemies:
		var gap := mob.position.distance_squared_to(at)
		if mob.health > 0 and gap < distance:
			distance = gap
			nearest = mob
	return nearest


func _incoming_strike(at: Vector2) -> Fighter:
	for mob in enemies:
		if mob.health > 0 and mob.windup > 0.0 and mob.aim.distance_to(at) < ENEMY_HIT_RADIUS + 0.25:
			return mob
	return null


func _best_enemy_center(from: Vector2, reach: float, radius: float, fallback: Vector2) -> Vector2:
	var best := 0
	var aim := fallback
	for mob in enemies:
		if mob.health <= 0 or mob.position.distance_to(from) > reach:
			continue
		var count := _enemy_count_at(mob.position, radius)
		if count > best:
			best = count
			aim = mob.position
	return aim


func _enemy_count_at(at: Vector2, radius: float) -> int:
	var count := 0
	for mob in enemies:
		if mob.health > 0 and mob.position.distance_to(at) <= radius:
			count += 1
	return count


func _injured_ally(from: Vector2, reach: float) -> int:
	var target := -1
	var lowest := 0.91
	for i in party_size:
		var member := allies[i]
		var ratio := member.health_ratio()
		if ratio > 0.0 and ratio < lowest and from.distance_to(member.position) <= reach:
			lowest = ratio
			target = i
	return target


func _wounded_count(threshold: float, at: Vector2 = Vector2.ZERO, radius: float = INF) -> int:
	var count := 0
	for i in party_size:
		var member := allies[i]
		var ratio := member.health_ratio()
		if ratio > 0.0 and ratio < threshold and at.distance_to(member.position) <= radius:
			count += 1
	return count


func _fallen_ally() -> int:
	for i in party_size:
		if allies[i].health == 0:
			return i
	return -1


func _separation(member: Fighter, group: Array[Fighter], count: int, spacing: float) -> Vector2:
	var offset := Vector2.ZERO
	for i in count:
		var other := group[i]
		if other == member or other.health <= 0:
			continue
		var away := member.position - other.position
		var gap := away.length()
		if gap > 0.01 and gap < spacing:
			offset += away / gap * (spacing - gap)
	return offset


func _evade_lane(current: float, aim: float, clearance: float) -> float:
	var left := aim - clearance
	var right := aim + clearance
	if left < FIELD_BACK:
		return right
	if right > FIELD_FRONT:
		return left
	return left if absf(current - left) < absf(current - right) else right
