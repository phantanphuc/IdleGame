extends RefCounted

const WEAPONS := {"Sword": "rowan", "Lance": "fern", "Bow": "wren"}
const LEVEL_CAP := 5

var weapons: Array[Dictionary] = []
var equipped: Dictionary = {}
var candidate: Dictionary = {}
var camp_lantern := false


func craft(battle, kind: String) -> String:
	return craft_batch(battle, kind, 1)


func craft_batch(battle, kind: String, quantity: int) -> String:
	if (not kind.is_empty() and not WEAPONS.has(kind)) or quantity < 1:
		return "Choose a valid recipe and quantity."
	var gold_cost := 40 * quantity
	var ore_cost := 2 * quantity
	if battle.gold < gold_cost or battle.ore < ore_cost:
		return "Crafting needs %d Gold and %d Iron Ore." % [gold_cost, ore_cost]
	battle.gold -= gold_cost
	battle.ore -= ore_cost
	var recipes := WEAPONS.keys()
	var results := PackedStringArray()
	for index in range(quantity):
		var result: String = recipes.pick_random() if kind.is_empty() else kind
		weapons.append({"kind": result, "level": 1, "atk_bp": 0, "def_bp": 0, "locked": false})
		results.append(result)
	return "Crafted " + ", ".join(results) + "."


func roll(battle, index: int) -> String:
	if not candidate.is_empty():
		return "Resolve the pending roll first."
	if index < 0 or index >= weapons.size() or weapons[index].level >= LEVEL_CAP:
		return "This weapon cannot be reforged."
	if battle.gold < 25 or battle.gems < 1:
		return "Reforging needs 25 Gold and 1 Green Gem."
	var weapon := weapons[index]
	var atk_change := randi_range(-1000, 1500)
	var def_change := 500 - atk_change
	var next_atk: int = weapon.atk_bp + atk_change
	var next_def: int = weapon.def_bp + def_change
	if next_atk < -3000 or next_atk > 5000 or next_def < -3000 or next_def > 5000:
		next_atk = weapon.atk_bp + 250
		next_def = weapon.def_bp + 250
		if next_atk > 5000:
			next_atk = 5000
			next_def = weapon.def_bp + 500 - (next_atk - weapon.atk_bp)
		if next_def > 5000:
			next_def = 5000
			next_atk = weapon.atk_bp + 500 - (next_def - weapon.def_bp)
	battle.gold -= 25
	battle.gems -= 1
	candidate = {"index": index, "atk_bp": next_atk, "def_bp": next_def}
	return "Reforge candidate ready."


func accept(battle) -> String:
	if candidate.is_empty():
		return "No pending reforge."
	var index: int = candidate.index
	var weapon := weapons[index]
	weapon.atk_bp = candidate.atk_bp
	weapon.def_bp = candidate.def_bp
	weapon.level += 1
	candidate.clear()
	var owner := equipped_owner(index)
	if not owner.is_empty():
		equip(battle, index, owner)
	return "%s reforged to level %d." % [weapon.kind, weapon.level]


func equipped_owner(index: int) -> String:
	for id: String in equipped:
		if equipped[id] == index:
			return id
	return ""


func equip(battle, index: int, hero_id := "") -> String:
	if index < 0 or index >= weapons.size():
		return "Weapon unavailable."
	var weapon := weapons[index]
	var id: String = WEAPONS[weapon.kind] if hero_id.is_empty() else hero_id
	var hero: Dictionary = battle.find_hero(id)
	if hero.is_empty() or String(hero.weapon).capitalize() != weapon.kind:
		return "No matching hero."
	var previous_owner := equipped_owner(index)
	var affects_squad: bool = hero in battle.heroes
	if not previous_owner.is_empty() and previous_owner != id:
		var previous: Dictionary = battle.find_hero(previous_owner)
		previous.gear_atk = 0.0
		previous.gear_def = 0.0
		battle.refresh_hero_stats(previous)
		affects_squad = affects_squad or previous in battle.heroes
		equipped.erase(previous_owner)
	hero.gear_atk = attack(weapon)
	hero.gear_def = defense(weapon)
	battle.refresh_hero_stats(hero)
	equipped[id] = index
	if affects_squad:
		battle.interrupt_for_gear()
	return "%s equipped by %s." % [weapon.kind, hero.name]


func attack(weapon: Dictionary) -> float:
	return 8.0 * (1.0 + weapon.atk_bp / 10000.0)


func defense(weapon: Dictionary) -> float:
	return 3.0 * (1.0 + weapon.def_bp / 10000.0)
