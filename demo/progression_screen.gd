extends PanelContainer

var battle
var workshop
var section: String
var wallet: Label
var content: VBoxContainer
var scroller: ScrollContainer
var group: VBoxContainer
var feedback := ""


func configure(page: String, session, forge) -> void:
	section = page
	battle = session
	workshop = forge
	var backdrop := StyleBoxFlat.new()
	backdrop.bg_color = Color("#203b31")
	add_theme_stylebox_override("panel", backdrop)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)
	var heading := Label.new()
	heading.text = page.to_upper()
	heading.add_theme_font_size_override("font_size", 24)
	layout.add_child(heading)
	wallet = Label.new()
	wallet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wallet.add_theme_font_size_override("font_size", 13)
	wallet.add_theme_color_override("font_color", Color("#f4d48a"))
	layout.add_child(wallet)
	scroller = ScrollContainer.new()
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroller)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroller.add_child(content)
	var back := Button.new()
	back.text = "Back to battle"
	back.custom_minimum_size.y = 40
	back.pressed.connect(queue_free)
	layout.add_child(back)
	_render()
	_process(0.0)


func _process(_delta: float) -> void:
	if wallet != null:
		wallet.text = "%d Gold  ·  %d Ore  ·  %d Gems  ·  %d XP Scrolls" % [
			battle.gold, battle.ore, battle.gems, battle.scrolls]


func _render() -> void:
	var scroll_position := scroller.scroll_vertical
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	group = content
	if not feedback.is_empty():
		_label(feedback)
	match section:
		"Team":
			_label("Active squad · formations are automatic")
			for index in range(battle.heroes.size()):
				var hero: Dictionary = battle.heroes[index]
				_card("%s · Lv %d · %s" % [hero.name, hero.level, ["Front", "Middle", "Back"][hero.zone]])
				_label("Max HP %d · ATK %.1f · DEF %.1f · Speed %.2f" %
					[hero.max_hp, hero.atk, hero.defense, hero.speed])
				_button("Level up · 20 Gold + 1 XP Scroll", func() -> String: return battle.level_hero(index), hero.level >= 5)
		"Forge":
			_forge()
		"Dungeon":
			_card("Forest Road")
			_label("5 waves · 3 groups per wave\nBattle continues while this screen is open.")
			if battle.farming:
				_button("Retry failed wave", func() -> String:
					battle.continue_main_stage()
					queue_free()
					return "")
			_button("Restart Forest Road from Wave 1", func() -> String:
				battle.restart_stage()
				queue_free()
				return "")
	scroller.set_deferred("scroll_vertical", scroll_position)


func _forge() -> void:
	_card("Craft a weapon")
	for kind: String in workshop.WEAPONS:
		_button("Craft %s · 40 Gold + 2 Ore" % kind, workshop.craft.bind(battle, kind))
	group = content
	if workshop.weapons.is_empty():
		_label("Craft a weapon to equip or reforge it.")
		return
	_label("Equipment changes interrupt the current fight and discard pending loot.")
	for index in range(workshop.weapons.size()):
		var weapon: Dictionary = workshop.weapons[index]
		var is_equipped: bool = workshop.equipped.get(weapon.kind, -1) == index
		_card("%s · Lv %d%s" % [weapon.kind, weapon.level, " · Equipped" if is_equipped else ""])
		_label("+%.1f ATK · +%.1f DEF" % [workshop.attack(weapon), workshop.defense(weapon)])
		_button("Equip on matching hero", workshop.equip.bind(battle, index), is_equipped)
		_button("Reforge · 25 Gold + 1 Gem", workshop.roll.bind(battle, index),
			weapon.level >= workshop.LEVEL_CAP or not workshop.candidate.is_empty())
		if workshop.candidate.get("index", -1) == index:
			_label("Candidate · ATK %+.1f%% → %+.1f%% · DEF %+.1f%% → %+.1f%%" % [
				weapon.atk_bp / 100.0, workshop.candidate.atk_bp / 100.0,
				weapon.def_bp / 100.0, workshop.candidate.def_bp / 100.0])
			_button("Accept · +1 item level", workshop.accept.bind(battle))
			_button("Decline · cost stays spent", func() -> String:
				workshop.candidate.clear()
				return "Candidate declined.")


func _card(title: String) -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#2c493d")
	style.set_corner_radius_all(8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", style)
	content.add_child(panel)
	group = VBoxContainer.new()
	panel.add_child(group)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 17)
	group.add_child(heading)


func _label(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	group.add_child(label)


func _button(value: String, action: Callable, disabled := false) -> void:
	var button := Button.new()
	button.text = value
	button.disabled = disabled
	button.custom_minimum_size.y = 38
	button.pressed.connect(func() -> void:
		feedback = action.call()
		_render()
	)
	group.add_child(button)
