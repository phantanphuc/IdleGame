extends RefCounted

const WEAPONS := {"Sword": "rowan", "Lance": "fern", "Bow": "wren"}
const LEVEL_CAP := 5

var weapons: Array[Dictionary] = []
var equipped: Dictionary = {}
var candidate: Dictionary = {}


func craft(battle, kind: String) -> String:
	if not WEAPONS.has(kind) or battle.gold < 40 or battle.ore < 2:
		return "Crafting needs 40 Gold and 2 Iron Ore."
	battle.gold -= 40
	battle.ore -= 2
	weapons.append({"kind": kind, "level": 1, "atk_bp": 0, "def_bp": 0})
	return "%s crafted." % kind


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
	if equipped.get(weapon.kind, -1) == index:
		equip(battle, index)
	return "%s reforged to level %d." % [weapon.kind, weapon.level]


func equip(battle, index: int) -> String:
	var weapon := weapons[index]
	for hero: Dictionary in battle.heroes:
		if hero.id == WEAPONS[weapon.kind]:
			hero.gear_atk = attack(weapon)
			hero.gear_def = defense(weapon)
			battle.refresh_hero_stats(hero)
			equipped[weapon.kind] = index
			battle.interrupt_for_gear()
			return "%s equipped by %s." % [weapon.kind, hero.name]
	return "No matching hero."


func attack(weapon: Dictionary) -> float:
	return 8.0 * (1.0 + weapon.atk_bp / 10000.0)


func defense(weapon: Dictionary) -> float:
	return 3.0 * (1.0 + weapon.def_bp / 10000.0)
