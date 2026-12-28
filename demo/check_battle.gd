extends SceneTree

const Battle = preload("res://demo/battle_session.gd")
const Workshop = preload("res://demo/workshop.gd")


func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prototype/starter_roster.json"))
	var battle := Battle.new()
	battle.start(data)
	battle.auto_cast = false
	var starting_gold: int = battle.gold
	battle.heroes[0].hp = 12.0
	battle.heroes[0].skill_wait = 4.0
	for group in range(3):
		for enemy in battle.enemies:
			enemy.hp = 0.0
		if group == 2:
			battle.remaining = 0.0
		battle.advance(0.0)
		if group < 2 and battle.gold != starting_gold:
			_fail("Subwave granted loot before the wave cleared.")
			return
		battle.advance(2.0)
		if group < 2 and (battle.heroes[0].hp != 12.0 or battle.heroes[0].skill_wait != 4.0):
			_fail("Subwave reset health or cooldowns.")
			return
	if battle.wave != 1 or battle.subwave != 0 or battle.gold <= starting_gold:
		_fail("Clear did not beat the timer or grant rewards.")
		return
	if battle.heroes[0].hp != battle.heroes[0].max_hp or battle.heroes[0].skill_wait != 0.0:
		_fail("Next wave did not restore the squad.")
		return
	battle.pending_gold = 99
	battle.remaining = 0.0
	battle.advance(0.0)
	battle.advance(1.0)
	if not battle.farming or battle.pending_gold != 0:
		_fail("Defeat did not discard loot and enter farming.")
		return
	battle.continue_main_stage()
	if battle.farming or battle.wave != 1 or battle.subwave != 0:
		_fail("Continue did not restart the failed wave.")
		return
	battle.start(data)
	var shots_seen := false
	for tick in range(60 * 300):
		battle.advance(1.0 / 60.0)
		shots_seen = shots_seen or not battle.projectile_events.is_empty()
		battle.projectile_events.clear()
		if battle.transition == 0.0:
			for hero in battle.heroes:
				for ally in battle.heroes:
					if hero.hp > 0.0 and ally.hp > 0.0 and hero.zone > ally.zone and hero.x > ally.x:
						_fail("A hero moved ahead of a living hero in a forward zone.")
						return
		if battle.outcome == "Stage cleared" or battle.outcome == "Defeat":
			break
	if not shots_seen:
		_fail("No ranged attack emitted a projectile.")
		return
	if battle.outcome != "Stage cleared":
		_fail("Starter squad could not clear the stage with auto-cast (wave %d, group %d)." %
			[battle.wave + 1, battle.subwave + 1])
		return
	battle.start(data)
	var workshop := Workshop.new()
	battle.level_hero(0)
	workshop.craft(battle, "Sword")
	workshop.roll(battle, 0)
	if battle.gold != 115 or battle.ore != 6 or battle.gems != 1 or battle.scrolls != 5:
		_fail("Progression charged the wrong resource amounts.")
		return
	workshop.accept(battle)
	battle.pending_gold = 50
	workshop.equip(battle, 0)
	if workshop.weapons[0].level != 2 or battle.heroes[0].level != 2 or not battle.farming or battle.pending_gold != 0:
		_fail("Reforge, leveling, or equip interruption did not apply.")
		return
	battle.restart_stage()
	if battle.farming or battle.heroes[0].atk <= battle.heroes[0].base_atk or battle.gold != 115:
		_fail("Restart lost the current demo profile.")
		return
	battle.pending_gold = 99
	battle.replace_squad_member(2, "alder")
	battle.replace_squad_member(4, "lark")
	var ids := battle.heroes.map(func(hero: Dictionary) -> String: return hero.id)
	if ids != ["rowan", "fern", "alder", "wren", "lark"] or battle.pending_gold != 0 or battle.subwave != 0:
		_fail("Squad editing did not keep five unique heroes in formation or restart the wave.")
		return
	battle.replace_squad_member(0, "lark")
	if battle.heroes[0].id != "rowan" or battle.find_hero("rowan").level != 2:
		_fail("Squad editing allowed a duplicate or lost owned progression.")
		return
	battle.heroes[0].x = 100.0
	battle.heroes[4].x = 150.0
	battle.enemies[0].x = 180.0
	if not battle.use_skill(4) or battle.skill_events.back().hero != 6 or battle.skill_events.back().effect != 3:
		_fail("Lark's skill or portrait was tied to the squad slot.")
		return
	workshop.equip(battle, 0, "alder")
	if workshop.equipped_owner(0) != "alder" or battle.find_hero("rowan").gear_atk != 0.0:
		_fail("A shared weapon was equipped by more than one hero.")
		return
	print("Forest battle checks passed.")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
