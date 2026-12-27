extends RefCounted

const WAVE_SECONDS := 60.0
const POSITIONS := [130.0, 108.0, 81.0, 55.0, 36.0]
const COOLDOWNS := [8.0, 9.0, 10.0, 9.0, 10.0]
const RANGES := [26.0, 36.0, 108.0, 136.0, 130.0]
const ATTACK_INTERVAL := 1.4
const ADVANCE_SECONDS := 0.9
const CAMERA_TRAVEL := 280.0
const ENEMY_HEALTH_SCALE := 1.5
const ZONES := {"front": 0, "middle": 1, "back": 2}
const ZONE_GAP := 12.0
const STAGE := [
	["rr", "rrr", "rrv"],
	["rra", "aar", "vaa"],
	["vv", "rraa", "vva"],
	["vvaa", "rrraa", "vvaaa"],
	["rraa", "vvaa", "b"],
]
const ENEMY_STATS := {
	"r": [72.0, 11.0, 3.0, 22.0, 4],
	"v": [118.0, 15.0, 6.0, 24.0, 7],
	"a": [65.0, 13.0, 2.0, 110.0, 5],
	"b": [430.0, 26.0, 8.0, 35.0, 25],
}

var heroes: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var projectile_events: Array[Dictionary] = []
var remaining := WAVE_SECONDS
var outcome := ""
var auto_cast := true
var wave := 0
var subwave := 0
var farming := false
var gold := 0
var ore := 0
var pending_gold := 0
var pending_ore := 0
var transition := 0.0
var advancing := false
var road_distance := 0.0
var camera_offset := 0.0
var advance_origins: Array[float] = []
var notice := ""


func start(roster: Dictionary) -> void:
	heroes.clear()
	enemies.clear()
	projectile_events.clear()
	outcome = ""
	remaining = WAVE_SECONDS
	auto_cast = roster.auto_cast_default
	wave = 0
	road_distance = 0.0
	farming = false
	gold = int(roster.starting_wallet.gold)
	ore = int(roster.starting_wallet.iron_ore)
	for index in range(roster.active_squad.size()):
		var hero_id: String = roster.active_squad[index]
		for definition in roster.heroes:
			if definition.id != hero_id:
				continue
			var unit := _unit(POSITIONS[index], float(definition.stats.max_hp),
				float(definition.stats.atk), float(definition.stats.def), RANGES[index])
			unit["name"] = definition.name
			unit["skill"] = definition.active
			unit["row"] = index
			unit["zone"] = ZONES[definition.zone]
			unit["projectile"] = {"ember": 1, "wren": 0, "briar": 2}.get(hero_id, -1)
			heroes.append(unit)
			break
	_start_wave()


func continue_main_stage() -> void:
	if farming:
		farming = false
		_start_wave()


func _start_wave() -> void:
	outcome = ""
	transition = 0.0
	advancing = false
	camera_offset = 0.0
	subwave = 0
	remaining = WAVE_SECONDS
	pending_gold = 0
	pending_ore = 0
	for index in range(heroes.size()):
		var hero := heroes[index]
		hero.hp = hero.max_hp
		hero.x = POSITIONS[index]
		hero.attack_wait = 0.0
		hero.skill_wait = 0.0
		hero.flash = 0.0
	_spawn_group()


func _spawn_group() -> void:
	enemies.clear()
	var group: String = "rr" if farming else STAGE[wave][subwave]
	for index in range(group.length()):
		var kind := group.substr(index, 1)
		var stats: Array = ENEMY_STATS[kind]
		var enemy := _unit(264.0 + index * 19.0, stats[0] * ENEMY_HEALTH_SCALE, stats[1], stats[2], stats[3])
		enemy["kind"] = kind
		enemy["row"] = index
		enemy["enemy"] = true
		enemy["projectile"] = 3 if kind == "a" else -1
		enemy["gold"] = stats[4]
		enemies.append(enemy)


func _unit(x: float, hp: float, atk: float, defense: float, reach: float) -> Dictionary:
	return {"x": x, "hp": hp, "max_hp": hp, "atk": atk, "defense": defense,
		"reach": reach, "attack_wait": 0.0, "skill_wait": 0.0, "flash": 0.0}


func advance(delta: float) -> void:
	if transition > 0.0:
		transition = maxf(0.0, transition - delta)
		if advancing:
			var progress := 1.0 - transition / ADVANCE_SECONDS
			var follow := smoothstep(0.0, 1.0, progress) * CAMERA_TRAVEL
			road_distance += follow - camera_offset
			camera_offset = follow
			for index in range(heroes.size()):
				var hero := heroes[index]
				if hero.hp > 0.0:
					hero.x = lerpf(advance_origins[index], POSITIONS[index] + CAMERA_TRAVEL, progress)
		if transition == 0.0:
			if advancing:
				for index in range(heroes.size()):
					heroes[index].x = POSITIONS[index]
				camera_offset = 0.0
			advancing = false
			_finish_transition()
		return
	if not outcome.is_empty():
		return
	remaining = maxf(0.0, remaining - delta)
	for index in range(heroes.size()):
		var hero := heroes[index]
		hero.skill_wait = maxf(0.0, hero.skill_wait - delta)
		_tick_unit(hero, enemies, delta)
		if auto_cast:
			_cast_skill(index)
	for enemy in enemies:
		_tick_unit(enemy, heroes, delta)
	_resolve_outcome()


func use_skill(index: int) -> bool:
	if not outcome.is_empty() or transition > 0.0 or index < 0 or index >= heroes.size():
		return false
	var cast := _cast_skill(index)
	_resolve_outcome()
	return cast


func _cast_skill(index: int) -> bool:
	var hero := heroes[index]
	if hero.hp <= 0.0 or hero.skill_wait > 0.0:
		return false
	if index == 4:
		var patient: Dictionary = {}
		for ally in heroes:
			if ally.hp <= 0.0 or ally.hp >= ally.max_hp:
				continue
			if patient.is_empty() or ally.hp / ally.max_hp < patient.hp / patient.max_hp:
				patient = ally
		if patient.is_empty():
			return false
		patient.hp = minf(patient.max_hp, patient.hp + patient.max_hp * 0.25)
	else:
		var target := _closest(hero, enemies)
		if target.is_empty() or absf(hero.x - target.x) > hero.reach:
			return false
		var scale: float = [1.8, 1.4, 1.3, 2.0][index]
		var impact_x: float = target.x
		_hit(hero, target, scale, true)
		if index == 1 or index == 2:
			var remaining_targets := 1 if index == 1 else 2
			for enemy in enemies:
				if remaining_targets == 0:
					break
				if enemy != target and enemy.hp > 0.0 and absf(enemy.x - impact_x) <= 40.0:
					_hit(hero, enemy, scale)
					remaining_targets -= 1
	hero.flash = 0.36
	hero.skill_wait = COOLDOWNS[index]
	return true


func _tick_unit(unit: Dictionary, opponents: Array[Dictionary], delta: float) -> void:
	unit["moving"] = false
	unit.flash = maxf(0.0, unit.flash - delta)
	if unit.hp <= 0.0:
		return
	unit.attack_wait = maxf(0.0, unit.attack_wait - delta)
	var target := _closest(unit, opponents)
	if target.is_empty():
		return
	var distance := absf(target.x - unit.x)
	if distance > unit.reach:
		var next_x := move_toward(unit.x, target.x, minf(38.0 * delta, distance - unit.reach))
		if unit.has("zone") and next_x > unit.x:
			for ally in heroes:
				if ally.hp > 0.0 and ally.zone < unit.zone:
					next_x = minf(next_x, maxf(unit.x, ally.x - ZONE_GAP))
		unit["moving"] = not is_equal_approx(next_x, unit.x)
		unit.x = next_x
	elif unit.attack_wait <= 0.0:
		_hit(unit, target, 1.0, true)
		unit.flash = 0.36
		unit.attack_wait = ATTACK_INTERVAL


func _closest(unit: Dictionary, opponents: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var distance := INF
	for opponent in opponents:
		var gap := absf(unit.x - opponent.x)
		if opponent.hp > 0.0 and gap < distance:
			best = opponent
			distance = gap
	return best


func _hit(attacker: Dictionary, target: Dictionary, multiplier: float, show_projectile := false) -> void:
	if show_projectile and attacker.projectile >= 0:
		projectile_events.append({
			"from": Vector2(attacker.x, (attacker.row - 2) * 18.0 - 28.0),
			"to": Vector2(target.x, (target.row - 2) * 18.0 - 28.0),
			"sprite": attacker.projectile, "age": 0.0,
		})
	var damage := maxf(1.0, attacker.atk * multiplier - target.defense)
	target.hp = maxf(0.0, target.hp - damage)


func _resolve_outcome() -> void:
	if enemies.all(func(enemy: Dictionary) -> bool: return enemy.hp <= 0.0):
		for enemy in enemies:
			pending_gold += int(enemy.gold)
		pending_ore += 1
		if farming or subwave == 2:
			gold += pending_gold
			ore += pending_ore
			notice = "+%d Gold · +%d Iron Ore" % [pending_gold, pending_ore]
			pending_gold = 0
			pending_ore = 0
			if not farming and wave == STAGE.size() - 1:
				outcome = "Stage cleared"
				return
		else:
			notice = "Subwave cleared"
		advancing = not farming
		if advancing:
			advance_origins.clear()
			for hero in heroes:
				advance_origins.append(float(hero.x))
		transition = ADVANCE_SECONDS if advancing else 0.65
	elif remaining <= 0.0 or heroes.all(func(hero: Dictionary) -> bool: return hero.hp <= 0.0):
		pending_gold = 0
		pending_ore = 0
		notice = "Defeat · pending loot lost"
		outcome = "Defeat"
		transition = 1.0


func _finish_transition() -> void:
	if outcome == "Defeat":
		farming = true
		_start_wave()
	elif farming:
		_start_wave()
	elif subwave < 2:
		subwave += 1
		_spawn_group()
		# A clear wins the individual encounter. Unresolved wave failure is handled
		# on the next simulation update if all heroes are down or time has expired.
	else:
		wave += 1
		_start_wave()
