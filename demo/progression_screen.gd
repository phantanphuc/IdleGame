extends PanelContainer

const UI = preload("res://demo/demo_ui.gd")
const FOREST_ART = preload("res://assets/prototype/forest-road.webp")
const CAMP_ART = preload("res://assets/prototype/woodland-camp.webp")
const FOREST_MAP = preload("res://demo/base_map.gd")
const TOP_LEVEL := ["Shop", "Dungeon", "Base", "Team", "Forge"]

var battle
var workshop
var roster: Dictionary
var section := ""
var history: Array[String] = []
var hero_index := 0
var replacement_slot := 0
var item_index := -1
var quest_tab := 2
var forge_tab := 0
var inventory_filter := 0
var inventory_sort := 0
var feedback := ""
var balances: Array[Label] = []
var title: Label
var content: VBoxContainer
var scroller: ScrollContainer
var group: VBoxContainer
var quest_progress := -1
var nav_buttons: Dictionary = {}
var primary_item := -1
var consumed_item := -1
var craft_quantity_index := 0


func configure(page: String, session, forge, definitions: Dictionary) -> void:
	battle = session
	workshop = forge
	roster = definitions
	var is_quest_overlay := page == "Quests"
	add_theme_stylebox_override("panel", UI.panel(
		Color(0.04, 0.10, 0.08, 0.76) if is_quest_overlay else UI.INK, 0, 14))
	var surface: Control = self
	if is_quest_overlay:
		var inset := MarginContainer.new()
		inset.add_theme_constant_override("margin_top", 64)
		inset.add_theme_constant_override("margin_bottom", 64)
		add_child(inset)
		var dialog := PanelContainer.new()
		dialog.add_theme_stylebox_override("panel", UI.panel(UI.INK, 13, 12, UI.LINE))
		inset.add_child(dialog)
		surface = dialog
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	surface.add_child(layout)
	var heading_panel := PanelContainer.new()
	heading_panel.add_theme_stylebox_override("panel", UI.panel(UI.PAPER, 8, 7, UI.PAPER_EDGE))
	layout.add_child(heading_panel)
	var header := HBoxContainer.new()
	heading_panel.add_child(header)
	title = UI.label("", 23, UI.PAPER_INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := _action(header, "", _back, false, Vector2(44, 42))
	back.tooltip_text = "Back"
	UI.decorate(back, "back")
	UI.paper_button(back)
	back.add_theme_color_override("icon_normal_color", Color("#685333"))
	var wallet := HBoxContainer.new()
	wallet.add_theme_constant_override("separation", 14)
	layout.add_child(wallet)
	for glyph in ["coin", "ore", "gem", "scroll"]:
		balances.append(UI.stat_chip(wallet, glyph))
	scroller = ScrollContainer.new()
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.follow_focus = true
	layout.add_child(scroller)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	scroller.add_child(content)
	if not is_quest_overlay:
		var rail := PanelContainer.new()
		rail.add_theme_stylebox_override("panel", UI.panel(UI.RAIL, 7, 3))
		layout.add_child(rail)
		var nav := HBoxContainer.new()
		rail.add_child(nav)
		for destination in ["Battle"] + TOP_LEVEL:
			var tab := _action(nav, destination, _switch_section.bind(destination), false, Vector2(0, 46))
			tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UI.navigation_tab(tab, destination.to_lower())
			nav_buttons[destination] = tab
	_open(page)
	_process(0.0)


func _process(_delta: float) -> void:
	if balances.size() == 4:
		var values: Array = [battle.gold, battle.ore, battle.gems, battle.scrolls]
		for index in range(values.size()):
			var count := str(values[index])
			if balances[index].text != count:
				balances[index].text = count
	if section == "Quests" and quest_tab == 2 and quest_progress != battle.highest_wave_cleared:
		_render()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _switch_section(page: String) -> void:
	history.clear()
	if page == "Battle":
		queue_free()
	else:
		_open(page)


func _back() -> void:
	if history.is_empty():
		queue_free()
	else:
		_open(history.pop_back())


func _go(page: String) -> void:
	history.append(section)
	_open(page)


func _open(page: String) -> void:
	section = page
	feedback = ""
	var current: String = history.front() if not history.is_empty() else section
	for destination: String in nav_buttons:
		var tab: Button = nav_buttons[destination]
		UI.navigation_tab(tab, destination.to_lower(), destination == current)
	_render(false)


func _render(keep_scroll := true) -> void:
	var scroll_position := scroller.scroll_vertical if keep_scroll else 0
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	title.text = section
	group = content
	if not feedback.is_empty():
		_card("")
		_text(feedback, 13, UI.GOLD)
		group = content
	match section:
		"Team": _team()
		"Unit details": _unit()
		"Equipment": _equipment()
		"Forge": _forge()
		"Random forge": _craft(true)
		"Custom forge": _craft(false)
		"Reforge": _reforge()
		"Merge / Promote": _merge()
		"Reset reforges": _reset_preview()
		"Dungeon": _dungeon()
		"Quests": _quests()
		"Base": _base()
		"Build": _build()
		"Blessings": _blessings()
		"Shop", "Summon": _shop()
		"Battle results": _battle_results()
	scroller.set_deferred("scroll_vertical", scroll_position)


func _team() -> void:
	_card("Active squad")
	_text("Select a slot, then choose a reserve. Changing the squad restarts the current wave.", 13, UI.MUTED)
	_hero_picker(true)
	_card("Reserves")
	for hero: Dictionary in battle.owned_heroes:
		if hero in battle.heroes:
			continue
		var entry := _action(group, "Deploy %s · %s" % [hero.name, _zone(hero)],
			_apply.bind(battle.replace_squad_member.bind(replacement_slot, hero.id)))
		_set_hero_icon(entry, hero.art)
	_card("Hero roster")
	for index in range(battle.owned_heroes.size()):
		var member: Dictionary = battle.owned_heroes[index]
		var entry := _action(group, "%s · Lv %d · %s" %
			[member.name, member.level, _zone(member)], _inspect.bind(index))
		_set_hero_icon(entry, member.art)


func _set_hero_icon(button: Button, art: int) -> void:
	button.icon = UI.portrait(art)
	button.expand_icon = true
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	button.add_theme_constant_override("icon_max_width", 32)


func _inspect(index: int) -> void:
	hero_index = index
	_go("Unit details")


func _unit() -> void:
	var hero: Dictionary = battle.owned_heroes[hero_index]
	var definition := _definition(hero.id)
	_card(hero.name)
	var row := HBoxContainer.new()
	group.add_child(row)
	var art := TextureRect.new()
	art.texture = UI.portrait(hero.art)
	art.custom_minimum_size = Vector2(92, 92)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(art)
	var profile := VBoxContainer.new()
	profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(profile)
	profile.add_child(UI.label("Lv %d  /  %s" % [hero.level, _zone(hero)], 17, UI.GOLD))
	profile.add_child(UI.label(String(definition.weapon).capitalize(), 13, UI.MUTED))
	var stats := HBoxContainer.new()
	group.add_child(stats)
	for stat in [["heart", "%d" % hero.max_hp, "Max HP"], ["weapon", "%.1f" % hero.atk, "Attack"],
		["shield", "%.1f" % hero.defense, "Defense"], ["speed", "%.1f" % hero.speed, "Speed"]]:
		var chip := UI.stat_chip(stats, stat[0], stat[1])
		chip.get_parent().tooltip_text = stat[2]
		chip.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mutation("Level up · 20 Gold + 1 XP", battle.level_owned_hero.bind(hero.id), hero.level >= 5)
	_card("Equipment")
	var kind := String(definition.weapon).capitalize()
	var equipped: int = workshop.equipped.get(hero.id, -1)
	var weapon_label := kind + " · Empty"
	if equipped >= 0:
		weapon_label = "%s · Lv %d equipped" % [kind, workshop.weapons[equipped].level]
	_action(group, weapon_label, _go.bind("Equipment"))
	_action(group, "Armour · Unavailable in this demo", Callable(), true)
	_card("Skills")
	_text("Active · " + String(definition.active), 15, UI.GOLD)
	_text("Automatic · %s (planned)\nPassive · %s (planned)" % [definition.automatic, definition.passive], 13, UI.MUTED)
	_card("Switch hero")
	_hero_picker()


func _hero_picker(deploy := false) -> void:
	var row := HBoxContainer.new()
	group.add_child(row)
	var members: Array = battle.heroes if deploy else battle.owned_heroes
	for index in range(members.size()):
		if index == 5:
			row = HBoxContainer.new()
			group.add_child(row)
		var hero: Dictionary = members[index]
		var button := _action(row, hero.name, _choose_hero.bind(index, deploy), false, Vector2(0, 63))
		button.icon = UI.portrait(hero.art)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		button.add_theme_constant_override("icon_max_width", 42)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.expand_icon = true
		button.add_theme_font_size_override("font_size", 10)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if index == (replacement_slot if deploy else hero_index):
			button.add_theme_stylebox_override("normal", UI.panel(UI.PANEL, 8, 4, UI.GOLD))


func _choose_hero(index: int, deploy: bool) -> void:
	if deploy:
		replacement_slot = index
	else:
		hero_index = index
	_render()


func _definition(id: String) -> Dictionary:
	for definition: Dictionary in roster.heroes:
		if definition.id == id:
			return definition
	return {}


func _zone(hero: Dictionary) -> String:
	return ["Front", "Middle", "Back"][hero.zone]


func _equipment() -> void:
	var hero: Dictionary = battle.owned_heroes[hero_index]
	var kind := String(_definition(hero.id).weapon).capitalize()
	var equipped: int = workshop.equipped.get(hero.id, -1)
	_card(hero.name + " · Weapon")
	if not workshop.WEAPONS.has(kind):
		_text("The starter forge has no %s recipe." % kind, 13, UI.MUTED)
		return
	_text("Compare with equipped gear. Changing gear restarts the fight.", 13, UI.MUTED)
	var found := false
	for index in range(workshop.weapons.size()):
		var weapon: Dictionary = workshop.weapons[index]
		if weapon.kind != kind:
			continue
		found = true
		_weapon_card(weapon, index == equipped)
		var old_atk: float = workshop.attack(workshop.weapons[equipped]) if equipped >= 0 else 0.0
		var old_def: float = workshop.defense(workshop.weapons[equipped]) if equipped >= 0 else 0.0
		_text("Change · %+.1f ATK   %+.1f DEF" %
			[workshop.attack(weapon) - old_atk, workshop.defense(weapon) - old_def], 13, UI.GOLD)
		_mutation("Equip", workshop.equip.bind(battle, index, hero.id), index == equipped)
		_action(group, "Reforge", _open_reforge.bind(index))
	if not found:
		_text("No compatible weapons.")
		_action(group, "Open forge", _go.bind("Forge"))


func _forge() -> void:
	_tabs(["Craft", "Inventory"], forge_tab, _select_forge_tab)
	if forge_tab == 0:
		_card("Craft")
		var crafting := HBoxContainer.new()
		group.add_child(crafting)
		_forge_tile(crafting, "Random forge", "roll", "Random forge")
		_forge_tile(crafting, "Custom forge", "forge", "Custom forge")
		_card("Upgrade routes")
		var upgrades := HBoxContainer.new()
		group.add_child(upgrades)
		_forge_tile(upgrades, "Promote", "level", "Merge / Promote")
		_forge_tile(upgrades, "Reset reforges", "retry", "Reset reforges")
	else:
		_inventory()


func _forge_tile(parent: Control, caption: String, glyph: String, page: String) -> void:
	var action := _action(parent, caption, _go.bind(page), false, Vector2(0, 65))
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.decorate(action, glyph, true, 26)
	action.add_theme_font_size_override("font_size", 13)


func _select_forge_tab(index: int) -> void:
	forge_tab = index
	_render(false)


func _craft(random: bool) -> void:
	_card("Starter recipes")
	var quantity: int = [1, 3, 5][craft_quantity_index]
	_option(group, ["1× weapon", "3× weapons", "5× weapons"], craft_quantity_index, _select_quantity)
	_text("Cost · %d Gold + %d Iron Ore" % [40 * quantity, 2 * quantity], 13, UI.GOLD)
	if random:
		_text("Draw a Sword, Lance, or Bow.")
		_mutation("Forge random", workshop.craft_batch.bind(battle, "", quantity))
	else:
		_text("Choose the weapon type.")
		for kind: String in workshop.WEAPONS:
			_mutation("Forge " + kind, workshop.craft_batch.bind(battle, kind, quantity))
	if not workshop.weapons.is_empty():
		var weapon: Dictionary = workshop.weapons.back()
		_card("Latest weapon")
		_text("%s · Lv %d   |   %.1f ATK · %.1f DEF" %
			[weapon.kind, weapon.level, workshop.attack(weapon), workshop.defense(weapon)])


func _select_quantity(index: int) -> void:
	craft_quantity_index = index
	_render()


func _inventory() -> void:
	_card("Item management")
	var row := HBoxContainer.new()
	group.add_child(row)
	_option(row, ["All", "Sword", "Lance", "Bow"], inventory_filter, _select_filter)
	_option(row, ["Newest", "Level"], inventory_sort, _select_sort)
	var indices: Array[int] = []
	for index in range(workshop.weapons.size() - 1, -1, -1):
		var weapon: Dictionary = workshop.weapons[index]
		if inventory_filter == 0 or weapon.kind == workshop.WEAPONS.keys()[inventory_filter - 1]:
			indices.append(index)
	if inventory_sort == 1:
		indices.sort_custom(func(a: int, b: int) -> bool:
			return workshop.weapons[a].level > workshop.weapons[b].level)
	if indices.is_empty():
		_text("No weapons match this filter.", 13, UI.MUTED)
	for index in indices:
		var weapon: Dictionary = workshop.weapons[index]
		_weapon_card(weapon, not workshop.equipped_owner(index).is_empty())
		_action(group, "Reforge", _open_reforge.bind(index))
		_action(group, "Unlock" if weapon.get("locked", false) else "Lock", _toggle_lock.bind(index))


func _toggle_lock(index: int) -> void:
	var weapon: Dictionary = workshop.weapons[index]
	weapon["locked"] = not weapon.get("locked", false)
	_render()


func _select_filter(index: int) -> void:
	inventory_filter = index
	_render()


func _select_sort(index: int) -> void:
	inventory_sort = index
	_render()


func _weapon_card(weapon: Dictionary, equipped: bool) -> void:
	_card("%s · Lv %d" % [weapon.kind, weapon.level])
	var status_text := " · Locked" if weapon.get("locked", false) else ""
	if equipped:
		status_text += " · " + "Equipped"
	_text("%.2f ATK · %.2f DEF%s" % [workshop.attack(weapon), workshop.defense(weapon), status_text], 13, UI.MUTED)


func _open_reforge(index: int) -> void:
	item_index = int(workshop.candidate.get("index", index))
	_go("Reforge")


func _reforge() -> void:
	var weapon: Dictionary = workshop.weapons[item_index]
	_weapon_card(weapon, not workshop.equipped_owner(item_index).is_empty())
	if workshop.candidate.is_empty():
		_text("Review the roll before applying it. The cost is spent when you roll.", 13, UI.MUTED)
		_mutation("Roll · 25 Gold + 1 Gem", workshop.roll.bind(battle, item_index), weapon.level >= workshop.LEVEL_CAP)
		return
	var candidate: Dictionary = weapon.merged(workshop.candidate, true)
	_card("Current → Candidate")
	_text("ATK   %.2f → %.2f   (%+.2f)" % [workshop.attack(weapon), workshop.attack(candidate),
		workshop.attack(candidate) - workshop.attack(weapon)])
	_text("DEF   %.2f → %.2f   (%+.2f)" % [workshop.defense(weapon), workshop.defense(candidate),
		workshop.defense(candidate) - workshop.defense(weapon)])
	_text("Level %d → %d" % [weapon.level, weapon.level + 1], 13, UI.GOLD)
	var row := HBoxContainer.new()
	group.add_child(row)
	_action(row, "Decline", _apply.bind(_decline)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action(row, "Accept", _apply.bind(workshop.accept.bind(battle))).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _decline() -> String:
	workshop.candidate.clear()
	return "Candidate declined. The roll cost was spent."


func _merge() -> void:
	_card("Primary weapon")
	_text("Retains its stats when promoted. Both weapons must be the same type and at max level.", 13, UI.MUTED)
	_merge_picker(primary_item, _select_primary, false)
	_card("Consumed weapon")
	_text("Removed when the merge succeeds. Equipped and locked weapons are protected.", 13, UI.MUTED)
	_merge_picker(consumed_item, _select_consumed, true)
	_action(group, "Promote · Tier rules pending", Callable(), true)


func _merge_picker(selected: int, choose: Callable, consumed: bool) -> void:
	var options := ["Choose a weapon"]
	var ids: Array[int] = [-1]
	for index in range(workshop.weapons.size()):
		var weapon: Dictionary = workshop.weapons[index]
		if weapon.level < workshop.LEVEL_CAP:
			continue
		if consumed and (primary_item < 0 or index == primary_item or
				weapon.kind != workshop.weapons[primary_item].kind or
				not workshop.equipped_owner(index).is_empty() or weapon.get("locked", false)):
			continue
		ids.append(index)
		options.append("%s · Lv %d · #%d" % [weapon.kind, weapon.level, index + 1])
	_option(group, options, maxi(0, ids.find(selected)), func(value: int) -> void: choose.call(ids[value]))


func _select_primary(index: int) -> void:
	primary_item = index
	consumed_item = -1
	_render()


func _select_consumed(index: int) -> void:
	consumed_item = index
	_render()


func _reset_preview() -> void:
	_card("Return a weapon to level 1")
	_text("A reset removes reforge growth and refunds 25% of accepted-reforge spending.", 13, UI.MUTED)
	_action(group, "Reset · Refund tracking pending", Callable(), true)


func _dungeon() -> void:
	_card("Forest Road")
	var panorama := AtlasTexture.new()
	panorama.atlas = FOREST_ART
	panorama.region = Rect2(0, 0, FOREST_ART.get_width(), FOREST_ART.get_height() * 0.44)
	panorama.filter_clip = true
	_banner(panorama, 112.0)
	_text("Wave %d of 5 · 3 enemy groups per wave" % (battle.wave + 1), 13, UI.GOLD)
	if battle.farming:
		_action(group, "Retry current wave", _restart.bind(false))
	_action(group, "Restart Forest Road", _restart.bind(true))
	_card("Daily dungeons")
	for name in ["Gold Rush", "Resource Mine"]:
		var locked := _action(group, name + " · Locked", Callable(), true)
		UI.decorate(locked, "lock")


func _restart(from_start: bool) -> void:
	if from_start:
		battle.restart_stage()
	else:
		battle.continue_main_stage()
	queue_free()


func _quests() -> void:
	quest_progress = battle.highest_wave_cleared
	_tabs(["Daily", "Weekly", "Achievements"], quest_tab, _select_quest_tab)
	if quest_tab < 2:
		_card("No quests available")
		_text("Check Achievements for current goals.", 13, UI.MUTED)
		return
	var raised := 0
	for hero: Dictionary in battle.heroes:
		if hero.level >= 2:
			raised += 1
	_milestone("Apprentice Smith", "Craft a weapon", workshop.weapons.size(), 1)
	_milestone("Growing Squad", "Raise all five heroes to level 2", raised, 5)
	_milestone("Forest Vanguard", "Clear Forest Road", int(battle.highest_wave_cleared), 5)


func _select_quest_tab(index: int) -> void:
	quest_tab = index
	_render(false)


func _battle_results() -> void:
	_card("Forest Road cleared")
	_text("5 of 5 waves completed", 15, UI.GOLD)
	_text("Wave rewards added to your wallet.", 13, UI.MUTED)
	_action(group, "Play Forest Road again", _restart.bind(true))


func _milestone(name: String, description: String, progress: int, target: int) -> void:
	_card(name)
	_text(description, 13, UI.MUTED)
	_text("Completed" if progress >= target else "%d / %d" % [progress, target], 13, UI.GOLD)
	var meter := ProgressBar.new()
	meter.show_percentage = false
	meter.max_value = target
	meter.value = mini(progress, target)
	meter.add_theme_stylebox_override("background", UI.panel(UI.INK, 4, 2))
	meter.add_theme_stylebox_override("fill", UI.panel(UI.GOLD, 4, 2))
	group.add_child(meter)


func _base() -> void:
	_card("Woodland camp")
	var map := FOREST_MAP.new()
	map.custom_minimum_size.y = 148
	map.lantern = workshop.camp_lantern
	group.add_child(map)
	_map_hotspot(map, "Forge", 0.23, "Forge")
	_map_hotspot(map, "Summon", 0.78, "Summon")
	_action(group, "Build", _go.bind("Build"))
	_action(group, "Blessing hall", _go.bind("Blessings"))


func _map_hotspot(map: Control, caption: String, x: float, destination: String) -> void:
	var button := _action(map, caption, _go.bind(destination), false, Vector2(72, 42))
	button.anchor_left = x
	button.anchor_right = x
	button.offset_left = -36
	button.offset_right = 36
	button.offset_top = 58
	button.offset_bottom = 100


func _build() -> void:
	_card("Camp lantern")
	_text("Place a decorative lantern beside the forest trail.", 13, UI.MUTED)
	_mutation("Placed" if workshop.camp_lantern else "Build · 2 Iron Ore", _place_lantern, workshop.camp_lantern)


func _place_lantern() -> String:
	if workshop.camp_lantern or battle.ore < 2:
		return "Building needs 2 Iron Ore and an empty lantern spot."
	battle.ore -= 2
	workshop.camp_lantern = true
	return "Lantern placed."


func _blessings() -> void:
	_card("Active blessings")
	var slots := HBoxContainer.new()
	group.add_child(slots)
	for index in range(3):
		var slot := _action(slots, "Empty %d" % (index + 1), Callable(), true)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card("Available blessings")
	_text("No blessings unlocked.", 13, UI.MUTED)


func _shop() -> void:
	_card("Summon pavilion")
	_banner(CAMP_ART, 124.0)
	if section == "Shop":
		_action(group, "View summon pavilion", _go.bind("Summon"))
	else:
		var locked := _action(group, "Summoning closed", Callable(), true)
		UI.decorate(locked, "lock")
	_card("Purchases")
	_text("No offers available.", 13, UI.MUTED)


func _tabs(names: Array, active: int, choose: Callable) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	for index in range(names.size()):
		var tab := _action(row, names[index], choose.bind(index))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if index == active:
			tab.add_theme_stylebox_override("normal", UI.panel(UI.PANEL, 8, 5, UI.GOLD))


func _option(parent: Control, names: Array, selected: int, change: Callable) -> void:
	var option := OptionButton.new()
	for item: String in names:
		option.add_item(item)
	option.select(selected)
	option.item_selected.connect(change)
	option.custom_minimum_size.y = 42
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(option)


func _card(heading: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel(UI.PANEL, 11, 10, UI.LINE))
	content.add_child(card)
	group = VBoxContainer.new()
	group.add_theme_constant_override("separation", 7)
	card.add_child(group)
	if not heading.is_empty():
		_text(heading, 18)
	return card


func _banner(texture: Texture2D, height: float) -> void:
	var art := TextureRect.new()
	art.texture = texture
	art.custom_minimum_size.y = height
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	group.add_child(art)


func _text(value: String, font_size := 14, color := UI.TEXT) -> void:
	group.add_child(UI.label(value, font_size, color))


func _action_glyph(value: String) -> String:
	var prefix: String = value.split(" ", false, 1)[0].to_lower() if not value.is_empty() else ""
	match prefix:
		"view": return "team"
		"level": return "level"
		"sword", "lance", "bow", "staff", "equip": return "weapon"
		"armour": return "armour"
		"reforge", "roll", "random": return "roll"
		"accept", "placed": return "accept"
		"decline": return "decline"
		"lock", "unlock", "build", "inventory", "forge", "summon": return prefix
		"craft", "custom", "workshop": return "forge"
		"blessing": return "blessing"
		"promote", "merge": return "level"
		"restart", "retry", "play", "reset": return "retry"
		"gold", "resource": return "dungeon"
	return ""


func _action(parent: Control, value: String, action: Callable, disabled := false,
		minimum := Vector2(0, 42)) -> Button:
	var button := Button.new()
	button.text = value
	button.disabled = disabled
	button.custom_minimum_size = minimum
	var glyph := _action_glyph(value)
	if not glyph.is_empty():
		UI.decorate(button, glyph)
	if action.is_valid():
		button.pressed.connect(action)
	parent.add_child(button)
	return button


func _mutation(value: String, action: Callable, disabled := false) -> void:
	_action(group, value, _apply.bind(action), disabled)


func _apply(action: Callable) -> void:
	feedback = action.call()
	_render()
