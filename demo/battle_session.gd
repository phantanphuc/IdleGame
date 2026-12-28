extends RefCounted

const WAVE_SECONDS := 60.0
const POSITIONS := [130.0, 108.0, 81.0, 55.0, 36.0]
const ATTACK_INTERVAL := 1.4
const ENEMY_WINDUP := {"r": 0.18, "v": 0.25, "a": 0.29, "b": 0.34}
const ADVANCE_SECONDS := 0.9
const CLEAR_HOLD_SECONDS := 0.65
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
var owned_heroes: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var projectile_events: Array[Dictionary] = []
var skill_events: Array[Dictionary] = []
var remaining := WAVE_SECONDS
var outcome := ""
var auto_cast := true
var wave := 0
var subwave := 0
var farming := false
var gold := 0
var ore := 0
var scrolls := 0
var gems := 0
var pending_gold := 0
var pending_ore := 0
var transition := 0.0
var advancing := false
var road_distance := 0.0
var camera_offset := 0.0
var advance_origins: Array[float] = []
var wave_attempt := 0
var notice := ""
var highest_wave_cleared := 0


func start(roster: Dictionary) -> void:
	heroes.clear()
	enemies.clear()
	projectile_events.clear()
	skill_events.clear()
	outcome = ""
	remaining = WAVE_SECONDS
	auto_cast = roster.auto_cast_default
	wave = 0
	highest_wave_cleared = 0
	road_distance = 0.0
	farming = false
	gold = int(roster.starting_wallet.gold)
	ore = int(roster.starting_wallet.iron_ore)
	scrolls = int(roster.starting_wallet.experience_scroll)
	gems = int(roster.starting_wallet.green_gem)
	owned_heroes.clear()
	for definition: Dictionary in roster.heroes:
		var unit := _unit(0.0, float(definition.stats.max_hp),
			float(definition.stats.atk), float(definition.stats.def), float(definition.reach))
		unit.merge({
			"name": definition.name, "id": definition.id, "weapon": definition.weapon,
			"level": 1, "base_hp": unit.max_hp, "base_atk": unit.atk, "base_def": unit.defense,
			"gear_atk": 0.0, "gear_def": 0.0, "base_speed": float(definition.stats.speed),
			"speed": float(definition.stats.speed), "skill": definition.active, "art": int(definition.art),
			"effect": int(definition.effect), "cooldown": float(definition.cooldown),
			"zone": ZONES[definition.zone], "projectile": int(definition.projectile),
		})
		owned_heroes.append(unit)
	for id: String in roster.active_squad:
		heroes.append(find_hero(id))
	_start_wave()


func find_hero(id: String) -> Dictionary:
	for hero in owned_heroes:
		if hero.id == id:
			return hero
	return {}


func replace_squad_member(slot: int, id: String) -> String:
	var hero := find_hero(id)
	if slot < 0 or slot >= heroes.size() or hero.is_empty() or hero in heroes:
		return "Choose a reserve hero and an occupied squad slot."
	heroes[slot] = hero
	var formation: Array[Dictionary] = []
	for zone in range(ZONES.size()):
		for member in heroes:
			if member.zone == zone:
				formation.append(member)
	heroes = formation
	farming = false
	notice = "Squad changed · wave restarted"
	_start_wave()
	return "%s joined the active squad." % hero.name


func level_hero(index: int) -> String:
	return level_owned_hero(heroes[index].id)


func level_owned_hero(id: String) -> String:
	var hero := find_hero(id)
	if hero.is_empty():
		return "Hero unavailable."
	if hero.level >= 5:
		return "This hero has reached the demo cap."
	if gold < 20 or scrolls < 1:
		return "Leveling needs 20 Gold and 1 Experience Scroll."
	gold -= 20
	scrolls -= 1
	hero.level += 1
	refresh_hero_stats(hero)
	return "%s reached level %d." % [hero.name, hero.level]


func refresh_hero_stats(hero: Dictionary) -> void:
	var levels: int = hero.level - 1
	hero.max_hp = hero.base_hp + 8.0 * levels
	hero.atk = hero.base_atk + 2.0 * levels + hero.gear_atk
	hero.defense = hero.base_def + levels + hero.gear_def
	hero.speed = hero.base_speed + 0.25 * levels


func interrupt_for_gear() -> void:
	if not outcome.is_empty():
		return
	pending_gold = 0
	pending_ore = 0
	notice = "Gear changed · pending loot lost"
	farming = true
	_start_wave()


func continue_main_stage() -> void:
	if farming:
		farming = false
		_start_wave()


func restart_stage() -> void:
	wave = 0
	farming = false
	notice = ""
	projectile_events.clear()
	_start_wave()


func _start_wave() -> void:
	wave_attempt += 1
	projectile_events.clear()
	skill_events.clear()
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
		hero["row"] = index
		hero.hp = hero.max_hp
		hero.x = POSITIONS[index]
		hero.attack_wait = 0.0
		hero.skill_wait = 0.0
		hero.flash = 0.0
		hero.erase("fall_time")
		hero.erase("visual_x")
		hero.erase("stride")
		hero.erase("stride_weight")
		hero.erase("stride_x")
		hero.erase("hit_flash")
		hero.erase("facing")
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
		enemy["windup_left"] = 0.0
		enemy["projectile"] = 3 if kind == "a" else -1
		enemy["gold"] = stats[4]
		enemies.append(enemy)


func _unit(x: float, hp: float, atk: float, defense: float, reach: float) -> Dictionary:
	return {"x": x, "hp": hp, "max_hp": hp, "atk": atk, "defense": defense,
		"reach": reach, "attack_wait": 0.0, "skill_wait": 0.0, "flash": 0.0}


func advance(delta: float) -> void:
	if transition > 0.0:
		transition = maxf(0.0, transition - delta)
		for hero in heroes:
			hero.flash = maxf(0.0, hero.flash - delta)
			hero["moving"] = false
		if advancing:
			var progress := clampf(1.0 - transition / ADVANCE_SECONDS, 0.0, 1.0)
			var travel := smoothstep(0.0, 1.0, progress)
			var follow := travel * CAMERA_TRAVEL
			road_distance += follow - camera_offset
			camera_offset = follow
			for index in range(heroes.size()):
				var hero := heroes[index]
				if hero.hp > 0.0:
					hero.x = lerpf(advance_origins[index], POSITIONS[index] + CAMERA_TRAVEL, travel)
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


func can_use_skill(index: int) -> bool:
	if not outcome.is_empty() or transition > 0.0 or index < 0 or index >= heroes.size():
		return false
	var hero := heroes[index]
	return hero.hp > 0.0 and hero.skill_wait <= 0.0 and not _skill_target(hero).is_empty()


func _skill_target(hero: Dictionary) -> Dictionary:
	if hero.effect != 4:
		var target := _closest(hero, enemies)
		if not target.is_empty() and absf(hero.x - target.x) <= hero.reach:
			return target
		return {}
	var patient: Dictionary = {}
	for ally in heroes:
		if ally.hp <= 0.0 or ally.hp >= ally.max_hp:
			continue
		if patient.is_empty() or ally.hp / ally.max_hp < patient.hp / patient.max_hp:
			patient = ally
	return patient


func _cast_skill(index: int) -> bool:
	var hero := heroes[index]
	if hero.hp <= 0.0 or hero.skill_wait > 0.0:
		return false
	var impacts: Array[Vector2] = []
	var effect: int = hero.effect
	var target := _skill_target(hero)
	if target.is_empty():
		return false
	if effect == 4:
		target.hp = minf(target.max_hp, target.hp + target.max_hp * 0.25)
		impacts.append(Vector2(target.x, (target.row - 2) * 18.0 - 22.0))
	else:
		var scale: float = [1.8, 1.4, 1.3, 2.0][effect]
		var impact_x: float = target.x
		impacts.append(Vector2(target.x, (target.row - 2) * 18.0 - 22.0))
		_hit(hero, target, scale)
		if effect == 1 or effect == 2:
			var remaining_targets := 1 if effect == 1 else 2
			for enemy in enemies:
				if remaining_targets == 0:
					break
				if enemy != target and enemy.hp > 0.0 and absf(enemy.x - impact_x) <= 40.0:
					_hit(hero, enemy, scale)
					impacts.append(Vector2(enemy.x, (enemy.row - 2) * 18.0 - 22.0))
					remaining_targets -= 1
	hero.flash = 0.36
	hero.skill_wait = hero.cooldown
	skill_events.append({"hero": hero.art, "effect": effect, "name": hero.skill, "impacts": impacts,
		"origin": Vector2(hero.x, (hero.row - 2) * 18.0 - 26.0), "age": 0.0})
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
	if not is_equal_approx(target.x, unit.x):
		unit["facing"] = 1.0 if target.x > unit.x else -1.0
	var distance := absf(target.x - unit.x)
	var is_enemy: bool = unit.has("kind")
	if distance > unit.reach:
		if is_enemy:
			unit.windup_left = 0.0
		var next_x := move_toward(unit.x, target.x, minf(38.0 * delta, distance - unit.reach))
		if unit.has("zone") and next_x > unit.x:
			for ally in heroes:
				if ally.hp > 0.0 and ally.zone < unit.zone:
					next_x = minf(next_x, maxf(unit.x, ally.x - ZONE_GAP))
		unit["moving"] = not is_equal_approx(next_x, unit.x)
		unit.x = next_x
	elif unit.attack_wait <= 0.0:
		if is_enemy:
			if unit.windup_left <= 0.0:
				unit.windup_left = ENEMY_WINDUP[unit.kind]
				return
			unit.windup_left = maxf(0.0, unit.windup_left - delta)
			if unit.windup_left > 0.0:
				return
		_hit(unit, target, 1.0, true)
		unit.flash = 0.36
		unit.attack_wait = ATTACK_INTERVAL / (1.0 + unit.get("speed", 0.0) * 0.01)
		if is_enemy:
			unit.attack_wait -= ENEMY_WINDUP[unit.kind]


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
			"target": target,
		})
	elif show_projectile:
		target["hit_flash"] = 0.14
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
			if not farming:
				scrolls += 1
				highest_wave_cleared = maxi(highest_wave_cleared, wave + 1)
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
		transition = ADVANCE_SECONDS + CLEAR_HOLD_SECONDS if advancing else 0.65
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
