extends Control

const BattleSession = preload("res://demo/battle_session.gd")
const HERO_SHEET = preload("res://assets/prototype/hero-attacks-draft.png")
const RUN_SHEET = preload("res://assets/prototype/hero-run-draft.png")
const ENEMY_ATLAS = preload("res://assets/prototype/enemies-projectiles.png")
const ENEMY_MOTION = preload("res://assets/prototype/enemy-motion-draft.png")
const ENEMY_COLUMNS := {"r": 0, "v": 1, "a": 2, "b": 3}
const FLIGHT_SECONDS := 0.28

var battle := BattleSession.new()
var roster: Dictionary
var status: Label
var wallet: Label
var auto_toggle: CheckButton
var retry: Button
var skill_buttons: Array[Button] = []
var hero_bars: Array[ProgressBar] = []
var animation_time := 0.0
var projectiles: Array[Dictionary] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://prototype/starter_roster.json"))
	if not data is Dictionary:
		push_error("Could not load the starter roster.")
		set_physics_process(false)
		return
	roster = data
	battle.start(roster)
	_build_ui()


func _build_ui() -> void:
	var title := Label.new()
	title.text = "FOREST ROAD"
	title.position = Vector2(18, 14)
	title.add_theme_font_size_override("font_size", 25)
	add_child(title)
	status = Label.new()
	status.position = Vector2(18, 46)
	add_child(status)
	wallet = Label.new()
	wallet.position = Vector2(18, 70)
	wallet.add_theme_font_size_override("font_size", 12)
	add_child(wallet)
	var quests := Button.new()
	quests.text = "Quests"
	quests.position = Vector2(280, 14)
	quests.pressed.connect(_show_preview.bind("Quests"))
	add_child(quests)

	var controls := VBoxContainer.new()
	add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 16
	controls.offset_right = -16
	controls.offset_top = -166
	controls.offset_bottom = -12
	controls.add_theme_constant_override("separation", 4)
	auto_toggle = CheckButton.new()
	auto_toggle.text = "Auto-cast"
	auto_toggle.button_pressed = battle.auto_cast
	auto_toggle.toggled.connect(func(enabled: bool) -> void: battle.auto_cast = enabled)
	controls.add_child(auto_toggle)
	var heroes := HBoxContainer.new()
	controls.add_child(heroes)
	for index in range(battle.heroes.size()):
		var card := VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heroes.add_child(card)
		var button := Button.new()
		button.custom_minimum_size.y = 46
		button.add_theme_font_size_override("font_size", 11)
		button.tooltip_text = battle.heroes[index].skill
		button.pressed.connect(battle.use_skill.bind(index))
		card.add_child(button)
		skill_buttons.append(button)
		var hp := ProgressBar.new()
		hp.custom_minimum_size.y = 5
		hp.show_percentage = false
		card.add_child(hp)
		hero_bars.append(hp)
	retry = Button.new()
	retry.text = "Restart encounter"
	retry.custom_minimum_size.y = 32
	retry.pressed.connect(_restart)
	controls.add_child(retry)
	var nav := HBoxContainer.new()
	controls.add_child(nav)
	for section: String in ["Shop", "Dungeon", "Base", "Team", "Forge"]:
		var tab := Button.new()
		tab.text = section
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 12)
		tab.pressed.connect(_show_preview.bind(section))
		nav.add_child(tab)


func _show_preview(section: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = section
	dialog.dialog_text = "This screen is planned. Battle continues behind this preview."
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(290, 100))


func _restart() -> void:
	projectiles.clear()
	if battle.farming:
		battle.continue_main_stage()
	else:
		battle.start(roster)
	battle.auto_cast = auto_toggle.button_pressed


func _physics_process(delta: float) -> void:
	animation_time += delta
	battle.advance(delta)
	for shot in projectiles:
		shot.age += delta
	projectiles = projectiles.filter(func(shot: Dictionary) -> bool: return shot.age < FLIGHT_SECONDS)
	if battle.transition > 0.0 and battle.outcome == "Defeat":
		projectiles.clear()
	else:
		projectiles.append_array(battle.projectile_events)
	battle.projectile_events.clear()
	if not battle.outcome.is_empty():
		status.text = battle.outcome
	elif battle.farming:
		status.text = "Infinite farming  ·  %ds" % ceili(battle.remaining)
	elif battle.advancing:
		status.text = "Squad advancing…"
	else:
		status.text = "Wave %d/5  ·  Group %d/3  ·  %ds" % [battle.wave + 1, battle.subwave + 1, ceili(battle.remaining)]
	wallet.text = "%d Gold  ·  %d Ore  %s" % [battle.gold, battle.ore, battle.notice]
	retry.text = "Continue Main Stage" if battle.farming else "Restart demo"
	for index in range(skill_buttons.size()):
		var hero := battle.heroes[index]
		var ready_text := "Ready" if hero.skill_wait <= 0.0 else "%ds" % ceili(hero.skill_wait)
		if hero.hp <= 0.0:
			ready_text = "Down"
		skill_buttons[index].text = "%s\n%s" % [hero.name, ready_text]
		skill_buttons[index].disabled = hero.hp <= 0.0 or hero.skill_wait > 0.0 or battle.transition > 0.0 or not battle.outcome.is_empty()
		hero_bars[index].max_value = hero.max_hp
		hero_bars[index].value = hero.hp
	queue_redraw()


func _draw() -> void:
	if roster.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#263f35"))
	var field_end := size.y - 178.0
	var field_height := maxf(180.0, field_end - 94.0)
	draw_rect(Rect2(0.0, 94.0, size.x, field_height), Color("#91bd70"))
	for index in range(12):
		var x := fposmod(float(index) * size.x / 11.0 - battle.road_distance * 0.6, size.x + 44.0) - 22.0
		draw_circle(Vector2(x, 106.0 + 9.0 * (index % 3)), 27.0, Color("#587f50"))
	var ground := 94.0 + field_height * 0.57
	draw_rect(Rect2(0.0, ground - 34.0, size.x, 91.0), Color("#d9bb82"))
	var horizontal_scale := size.x / 360.0
	for index in range(battle.enemies.size()):
		var enemy := battle.enemies[index]
		if battle.advancing and enemy.hp <= 0.0:
			continue
		var center := Vector2(enemy.x * horizontal_scale, ground + (index - 2) * 18.0)
		var extent := 88.0 if enemy.kind == "b" else 60.0
		var tint := Color.WHITE if enemy.hp > 0.0 else Color(0.5, 0.5, 0.5, 0.4)
		_draw_enemy(enemy, center, extent, tint)
		_draw_hp(enemy, center - Vector2(0.0, extent + 4.0))
	for index in range(battle.heroes.size()):
		var hero := battle.heroes[index]
		var screen_x: float = hero.x - battle.camera_offset
		var center := Vector2(screen_x * horizontal_scale, ground + (index - 2) * 18.0)
		var running: bool = hero.hp > 0.0 and (battle.advancing or (battle.transition <= 0.0 and hero.get("moving", false) and battle.outcome.is_empty()))
		var sheet: Texture2D = RUN_SHEET if running else HERO_SHEET
		var cell: Vector2 = sheet.get_size() / 5.0
		var frame := clampi(5 - ceili(hero.flash / 0.072), 0, 4) if hero.flash > 0.0 else 0
		if running:
			frame = int(animation_time * 11.0 + index) % 5
		var source := Rect2(Vector2(frame, index) * cell, cell)
		var tint := Color.WHITE if hero.hp > 0.0 else Color(0.5, 0.5, 0.5, 0.45)
		draw_texture_rect_region(sheet, Rect2(center - Vector2(31.0, 58.0), Vector2(62.0, 62.0)), source, tint)
		_draw_hp(hero, center - Vector2(0.0, 62.0))
	for shot in projectiles:
		var origin: Vector2 = shot.from
		var target: Vector2 = shot.to
		var direction := (target - origin) * Vector2(horizontal_scale, 1.0)
		var position := origin.lerp(target, float(shot.age) / FLIGHT_SECONDS)
		position = Vector2((position.x - battle.camera_offset) * horizontal_scale, ground + position.y)
		draw_set_transform(position, direction.angle())
		draw_texture_rect_region(ENEMY_ATLAS, Rect2(-21.0, -21.0, 42.0, 42.0), _atlas_cell(shot.sprite, 1))
		draw_set_transform(Vector2.ZERO)


func _draw_enemy(enemy: Dictionary, center: Vector2, extent: float, tint: Color) -> void:
	var row: int = ENEMY_COLUMNS[enemy.kind]
	var frame := -1
	if enemy.hp > 0.0 and battle.transition <= 0.0 and battle.outcome.is_empty():
		if enemy.flash > 0.0:
			frame = 3 if enemy.flash > 0.18 else 2
		elif enemy.get("moving", false):
			frame = int(animation_time * 9.0 + enemy.row) % 2
		elif enemy.attack_wait > 0.0 and enemy.attack_wait < 0.16:
			frame = 2
	if frame < 0:
		draw_texture_rect_region(ENEMY_ATLAS, Rect2(center - Vector2(extent * 0.5, extent), Vector2(extent, extent)),
			_atlas_cell(row, 0), tint)
		return
	var cell: Vector2 = ENEMY_MOTION.get_size() / 4.0
	var width := extent * cell.aspect()
	draw_texture_rect_region(ENEMY_MOTION, Rect2(center - Vector2(width * 0.5, extent), Vector2(width, extent)),
		Rect2(Vector2(frame, row) * cell, cell), tint)


func _atlas_cell(column: int, row: int) -> Rect2:
	var cell := ENEMY_ATLAS.get_size() / Vector2(4.0, 2.0)
	return Rect2(Vector2(column, row) * cell, cell)


func _draw_hp(unit: Dictionary, position: Vector2) -> void:
	var start := position - Vector2(15.0, 0.0)
	draw_rect(Rect2(start, Vector2(30.0, 4.0)), Color("#3a3830"))
	draw_rect(Rect2(start, Vector2(30.0 * unit.hp / unit.max_hp, 4.0)), Color("#73e57f"))
