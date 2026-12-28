extends Control

const UI = preload("res://demo/demo_ui.gd")
const BATTLE_DOCK_HEIGHT := 195.0
const HealthMeter = preload("res://demo/health_meter.gd")
const BattleSession = preload("res://demo/battle_session.gd")
const Workshop = preload("res://demo/workshop.gd")
const ProgressionScreen = preload("res://demo/progression_screen.gd")
const FOREST_ART = preload("res://assets/prototype/forest-road.webp")
const COMBAT_MOTION = preload("res://assets/prototype/combat-motion.webp")
const HERO_CUTINS = preload("res://assets/prototype/hero-skill-cutins.webp")
const ENEMY_ATLAS = preload("res://assets/prototype/enemies-projectiles.png")
const ENEMY_COLUMNS := {"r": 0, "v": 1, "a": 2, "b": 3}
const ENEMY_ART_OFFSET := 7
const ATTACK_ROW := 11
const DEFEAT_ROW := 22
const MOTION_CELL := Vector2(128, 112)
const MOTION_PIVOT := Vector2(64, 95)
const ENEMY_FEET_OFFSET := 10.0
const HERO_FEET_OFFSET := 3.0
const FLIGHT_SECONDS := 0.28
const SKILL_FLASH_SECONDS := 0.72
const SKILL_WINDUP := 0.32
const SPECIAL_TRAVEL := 0.24
const SPECIAL_LIFETIME := 1.12
const FALL_SECONDS := 0.36
const MAX_STRIDE_CYCLES_PER_SECOND := 2.5
const SKILL_COLORS := [
	Color("#ffd17a"), Color("#91f0a0"), Color("#ff8353"), Color("#8edaff"), Color("#b5ffce"), Color("#ffb67a"), Color("#d5b6f3"),
]

var battle := BattleSession.new()
var workshop := Workshop.new()
var roster: Dictionary
var status: Label
var clock_label: Label
var gold_label: Label
var ore_label: Label
var notice_label: Label
var auto_toggle: Button
var restart_dialog: ConfirmationDialog
var retry: Button
var skill_buttons: Array[Button] = []
var skill_portraits: Array[TextureRect] = []
var skill_captions: Array[Label] = []
var skill_status: Array[Label] = []
var hero_bars: Array[HealthMeter] = []
var last_notice := ""
var notice_time := 0.0
var projectiles: Array[Dictionary] = []
var skill_effects: Array[Dictionary] = []
var skill_splash: Dictionary = {}
var shown_wave_attempt := 0
var skill_hint := ""
var skill_hint_time := 0.0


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
	theme = UI.make_theme()
	var title := UI.label("Forest Road", 23, UI.PAPER_INK)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.position = Vector2(25, 12)
	add_child(title)
	status = UI.label("", 13, UI.GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	status.position = Vector2(17, 64)
	add_child(status)
	var wallet := HBoxContainer.new()
	wallet.position = Vector2(171, 19)
	wallet.add_theme_constant_override("separation", 4)
	add_child(wallet)
	gold_label = _header_chip(wallet, "coin")
	ore_label = _header_chip(wallet, "ore")
	var timer := HBoxContainer.new()
	timer.alignment = BoxContainer.ALIGNMENT_END
	add_child(timer)
	timer.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	timer.offset_left = -103
	timer.offset_right = -16
	timer.offset_top = 62
	clock_label = _header_chip(timer, "clock")

	var quests := Button.new()
	quests.tooltip_text = "Quests and achievements"
	quests.text = "Quests"
	UI.decorate(quests, "quests", true, 17)
	UI.paper_button(quests)
	quests.add_theme_color_override("icon_normal_color", Color("#685333"))
	add_child(quests)
	quests.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quests.offset_left = -74
	quests.offset_right = -17
	quests.offset_top = 10
	quests.offset_bottom = 49
	quests.pressed.connect(_open_screen.bind("Quests"))

	var controls := VBoxContainer.new()
	add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 16
	controls.offset_right = -16
	controls.offset_top = -BATTLE_DOCK_HEIGHT + 4
	controls.offset_bottom = -8
	controls.add_theme_constant_override("separation", 4)
	var toolbar := HBoxContainer.new()
	controls.add_child(toolbar)
	notice_label = UI.label("", 11, UI.GOLD)
	notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notice_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	toolbar.add_child(notice_label)
	auto_toggle = Button.new()
	auto_toggle.toggle_mode = true
	auto_toggle.custom_minimum_size = Vector2(62, 42)
	auto_toggle.button_pressed = battle.auto_cast
	UI.decorate(auto_toggle, "autocast", true, 23)
	auto_toggle.toggled.connect(_set_auto_cast)
	toolbar.add_child(auto_toggle)
	_set_auto_cast(battle.auto_cast)
	retry = Button.new()
	retry.custom_minimum_size = Vector2(62, 42)
	retry.text = "Restart"
	retry.pressed.connect(_request_restart)
	UI.decorate(retry, "retry", true, 23)
	toolbar.add_child(retry)
	restart_dialog = ConfirmationDialog.new()
	restart_dialog.title = "Restart Forest Road?"
	restart_dialog.dialog_text = "The current attempt and its pending loot will be lost."
	restart_dialog.ok_button_text = "Restart"
	restart_dialog.confirmed.connect(_restart)
	add_child(restart_dialog)
	var heroes := HBoxContainer.new()
	controls.add_child(heroes)
	for index in range(battle.heroes.size()):
		var card := VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heroes.add_child(card)
		_build_skill_button(card, index)
		var hp := HealthMeter.new()
		card.add_child(hp)
		hero_bars.append(hp)
	var nav := HBoxContainer.new()
	controls.add_child(nav)
	for section: String in ["Shop", "Dungeon", "Base", "Team", "Forge"]:
		var tab := Button.new()
		tab.text = section
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 12)
		tab.custom_minimum_size.y = 51
		UI.navigation_tab(tab, section.to_lower())
		tab.pressed.connect(_open_screen.bind(section))
		nav.add_child(tab)


func _header_chip(parent: Control, glyph: String) -> Label:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI.panel(UI.RAIL if glyph == "clock" else Color("#543e28"), 5, 3))
	parent.add_child(chip)
	return UI.stat_chip(chip, glyph)


func _build_skill_button(card: Control, index: int) -> void:
	var hero := battle.heroes[index]
	var button := Button.new()
	button.custom_minimum_size.y = 70
	button.tooltip_text = "%s · %s" % [hero.name, hero.skill]
	button.pressed.connect(_request_skill.bind(index))
	button.add_theme_stylebox_override("normal", UI.panel(UI.PANEL, 5, 0, SKILL_COLORS[battle.heroes[index].art]))
	card.add_child(button)
	skill_buttons.append(button)
	var portrait := TextureRect.new()
	portrait.texture = UI.portrait(hero.art)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(portrait)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait.offset_left = 2
	portrait.offset_right = -2
	portrait.offset_top = 2
	portrait.offset_bottom = -2
	skill_portraits.append(portrait)
	var footer := PanelContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_stylebox_override("panel", UI.panel(Color(0.05, 0.12, 0.10, 0.9), 3, 0))
	button.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 2
	footer.offset_right = -2
	footer.offset_top = -19
	footer.offset_bottom = -2
	var caption := UI.label(hero.name, 10)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(caption)
	skill_captions.append(caption)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UI.panel(Color("#192823"), 4, 1, UI.PAPER_EDGE))
	button.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -31
	badge.offset_right = -4
	badge.offset_top = 4
	badge.offset_bottom = 19
	var badge_text := UI.label("", 10, UI.GOLD)
	badge_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(badge_text)
	badge.hide()
	skill_status.append(badge_text)


func _set_auto_cast(enabled: bool) -> void:
	battle.auto_cast = enabled
	auto_toggle.text = "Auto: On" if enabled else "Auto: Off"
	auto_toggle.add_theme_color_override("font_pressed_color", Color("#b7ffbd"))
	auto_toggle.add_theme_color_override("icon_normal_color", Color.WHITE if enabled else Color("#9ca6a3"))
	auto_toggle.tooltip_text = "Auto-cast is on" if enabled else "Auto-cast is off"
	auto_toggle.add_theme_font_size_override("font_size", 10)
	auto_toggle.add_theme_stylebox_override("pressed", UI.panel(Color("#284d3f"), 8, 4, UI.GOLD))


func _request_restart() -> void:
	if battle.farming or battle.outcome == "Stage cleared":
		_restart()
	else:
		restart_dialog.popup_centered(Vector2i(290, 0))


func _open_screen(section: String) -> void:
	var screen := ProgressionScreen.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.configure(section, battle, workshop, roster)


func _restart() -> void:
	if battle.outcome == "Stage cleared":
		_open_screen("Battle results")
		return
	if battle.farming:
		battle.continue_main_stage()
	else:
		battle.restart_stage()
	battle.auto_cast = auto_toggle.button_pressed


func _request_skill(index: int) -> void:
	if battle.use_skill(index):
		skill_splash = battle.skill_events.back().duplicate()
		skill_hint_time = 0.0
		return
	skill_hint = "No injured ally to heal" if battle.heroes[index].effect == 4 else "No enemy in skill range"
	skill_hint_time = 1.6


func _physics_process(delta: float) -> void:
	battle.advance(delta)
	_sync_wave_attempt()
	skill_hint_time = maxf(0.0, skill_hint_time - delta)
	for shot in projectiles:
		shot.age += delta
		if shot.age >= FLIGHT_SECONDS:
			shot.target["hit_flash"] = 0.14
	projectiles = projectiles.filter(func(shot: Dictionary) -> bool: return shot.age < FLIGHT_SECONDS)
	if battle.transition > 0.0 and battle.outcome == "Defeat":
		projectiles.clear()
	else:
		projectiles.append_array(battle.projectile_events)
	battle.projectile_events.clear()
	gold_label.text = str(battle.gold)
	ore_label.text = str(battle.ore)
	if battle.notice != last_notice:
		last_notice = battle.notice
		notice_time = 3.0
	notice_time = maxf(0.0, notice_time - delta)
	notice_label.text = skill_hint if skill_hint_time > 0.0 else (last_notice if notice_time > 0.0 else "")
	var seconds := ceili(battle.remaining)
	clock_label.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	clock_label.add_theme_color_override("font_color", UI.TEXT if seconds > 12 else Color("#ff9c7b"))
	if not battle.outcome.is_empty():
		status.text = battle.outcome
	elif battle.farming:
		status.text = "Farming"
	elif battle.advancing:
		status.text = "Advancing"
	else:
		status.text = "Wave %d  ·  Group %d" % [battle.wave + 1, battle.subwave + 1]
	var retry_icon := "retry"
	var retry_hint := "Restart Forest Road"
	var retry_caption := "Restart"
	if battle.outcome == "Stage cleared":
		retry_icon = "results"
		retry_hint = "View battle results"
		retry_caption = "Results"
	elif battle.farming:
		retry_icon = "battle"
		retry_hint = "Retry the main-stage wave"
		retry_caption = "Retry wave"
	if retry.tooltip_text != retry_hint:
		retry.tooltip_text = retry_hint
		retry.text = retry_caption
		UI.decorate(retry, retry_icon, true, 23)
	for index in range(skill_buttons.size()):
		var hero := battle.heroes[index]
		var ready_text := "Ready" if hero.skill_wait <= 0.0 else "%ds" % ceili(hero.skill_wait)
		if hero.hp <= 0.0:
			ready_text = "Down"
		skill_captions[index].text = hero.name
		var ready := ready_text == "Ready"
		var manual := ready and not battle.auto_cast and battle.transition <= 0.0 and battle.outcome.is_empty()
		skill_status[index].text = ("Cast" if battle.can_use_skill(index) else "Wait") if manual else ready_text
		skill_status[index].get_parent().visible = not ready or manual
		skill_portraits[index].modulate = Color("#89918c") if hero.hp <= 0.0 else Color.WHITE
		skill_buttons[index].disabled = hero.hp <= 0.0 or hero.skill_wait > 0.0 or battle.transition > 0.0 or not battle.outcome.is_empty()
		hero_bars[index].set_health(hero.hp, hero.max_hp)


func _process(delta: float) -> void:
	_sync_wave_attempt()
	_update_skill_effects(delta)
	for hero in battle.heroes:
		var running: bool = battle.camera_offset > 0.0 or (battle.transition <= 0.0 and hero.get("moving", false))
		var screen_x: float = hero.x - battle.camera_offset
		_update_stride(hero, screen_x, screen_x + battle.road_distance, 16.0, running, delta)
	for enemy in battle.enemies:
		var stride_length := 23.0 if enemy.kind == "b" else 17.0
		_update_stride(enemy, enemy.x, enemy.x, stride_length, enemy.get("moving", false), delta)
	queue_redraw()


func _sync_wave_attempt() -> void:
	if shown_wave_attempt == battle.wave_attempt:
		return
	shown_wave_attempt = battle.wave_attempt
	for index in range(skill_buttons.size()):
		var hero := battle.heroes[index]
		var color: Color = SKILL_COLORS[hero.art]
		skill_buttons[index].tooltip_text = "%s · %s" % [hero.name, hero.skill]
		skill_buttons[index].add_theme_stylebox_override("normal", UI.panel(UI.PANEL, 5, 0, color))
		skill_portraits[index].texture = UI.portrait(hero.art)
		hero_bars[index].set_health(hero.hp, hero.max_hp, true)
	skill_hint_time = 0.0
	projectiles.clear()
	skill_effects.clear()
	skill_splash.clear()


func _update_stride(unit: Dictionary, target_x: float, stride_x: float, stride_length: float,
		moving: bool, delta: float) -> void:
	var previous_x: float = unit.get("stride_x", stride_x)
	unit["stride_x"] = stride_x
	_update_pose(unit, target_x, delta)
	var stride: float = unit.get("stride", 0.0)
	if moving:
		# The camera covers a long stretch quickly. Keep the sprite cycle readable.
		var cycles := absf(stride_x - previous_x) / stride_length
		unit["stride"] = fposmod(stride + minf(cycles, MAX_STRIDE_CYCLES_PER_SECOND * delta), 1.0)
	unit["stride_weight"] = move_toward(unit.get("stride_weight", 0.0), float(moving and unit.hp > 0.0), delta * 9.0)


func _update_pose(unit: Dictionary, target_x: float, delta: float) -> void:
	unit["visual_x"] = lerpf(unit.get("visual_x", target_x), target_x, 1.0 - exp(-20.0 * delta))
	if unit.has("hit_flash"):
		unit.hit_flash = maxf(0.0, unit.hit_flash - delta)
	if unit.hp <= 0.0:
		unit["fall_time"] = minf(FALL_SECONDS, unit.get("fall_time", 0.0) + delta)


func _update_skill_effects(delta: float) -> void:
	for effect in skill_effects:
		effect.age += delta
	skill_effects = skill_effects.filter(func(effect: Dictionary) -> bool: return effect.age < SPECIAL_LIFETIME)
	if not skill_splash.is_empty():
		skill_splash.age += delta
		if skill_splash.age >= SKILL_FLASH_SECONDS:
			skill_splash = {}
	if not battle.skill_events.is_empty() and skill_splash.is_empty():
		skill_splash = battle.skill_events[0].duplicate()
	skill_effects.append_array(battle.skill_events)
	battle.skill_events.clear()


func _draw() -> void:
	if roster.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), UI.INK)
	_draw_header_backdrop()
	var field_end := size.y - BATTLE_DOCK_HEIGHT
	var field_height := maxf(180.0, field_end - 94.0)
	var ground := 94.0 + field_height * 0.57
	_draw_forest(field_height)
	draw_line(Vector2(0.0, field_end), Vector2(size.x, field_end), UI.LINE)
	draw_rect(Rect2(0.0, size.y - 63.0, size.x, 63.0), UI.RAIL)
	draw_line(Vector2(12.0, size.y - 62.0), Vector2(size.x - 12.0, size.y - 62.0), UI.PAPER_EDGE)
	_draw_wave_progress()
	var horizontal_scale := size.x / 360.0
	for index in range(maxi(battle.enemies.size(), battle.heroes.size())):
		var lane_y := ground + (index - 2) * 18.0
		if index < battle.enemies.size():
			var enemy := battle.enemies[index]
			var screen_x: float = enemy.get("visual_x", enemy.x) - battle.camera_offset
			var center := Vector2(screen_x * horizontal_scale, lane_y)
			var extent := 88.0 if enemy.kind == "b" else 60.0
			if enemy.hp <= 0.0:
				_begin_unit_pose(enemy, center, -1.0)
				_draw_enemy_defeat(enemy, Vector2.ZERO, extent)
				draw_set_transform(Vector2.ZERO)
			else:
				_draw_ground_shadow(center - Vector2(0, ENEMY_FEET_OFFSET), extent)
				_begin_unit_pose(enemy, center, -1.0)
				_draw_enemy(enemy, Vector2.ZERO, extent)
				draw_set_transform(Vector2.ZERO)
				_draw_hp(enemy, center - Vector2(0.0, extent + 4.0))
		if index < battle.heroes.size():
			var hero := battle.heroes[index]
			var screen_x: float = hero.get("visual_x", hero.x - battle.camera_offset)
			var center := Vector2(screen_x * horizontal_scale, lane_y)
			if hero.hp <= 0.0:
				_begin_unit_pose(hero, center, 1.0)
				_draw_hero_defeat(hero, hero.art)
				draw_set_transform(Vector2.ZERO)
			else:
				_draw_ground_shadow(center - Vector2(0, HERO_FEET_OFFSET), 62.0)
				_begin_unit_pose(hero, center, 1.0 if not battle.advancing else 0.0)
				_draw_hero(hero, hero.art, Vector2.ZERO)
				draw_set_transform(Vector2.ZERO)
				_draw_hp(hero, center - Vector2(0.0, 62.0))
	for shot in projectiles:
		var origin: Vector2 = shot.from
		var target: Vector2 = shot.to
		var direction := (target - origin) * Vector2(horizontal_scale, 1.0)
		var position := origin.lerp(target, clampf((float(shot.age) + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second) / FLIGHT_SECONDS, 0.0, 1.0))
		position = Vector2((position.x - battle.camera_offset) * horizontal_scale, ground + position.y)
		draw_set_transform(position, direction.angle())
		draw_texture_rect_region(ENEMY_ATLAS, Rect2(-21.0, -21.0, 42.0, 42.0), _atlas_cell(shot.sprite, 1))
		draw_set_transform(Vector2.ZERO)
	_draw_skill_effects(ground, horizontal_scale)


func _draw_wave_progress() -> void:
	var track_width := maxf(0.0, size.x - 32.0)
	draw_rect(Rect2(16, 89, track_width, 3), Color("#355142"))
	var clock_color := UI.GOLD if battle.remaining > 12.0 else Color("#ee987c")
	draw_rect(Rect2(16, 89, track_width * battle.remaining / BattleSession.WAVE_SECONDS, 3), clock_color)
	if battle.farming:
		return
	for index in range(BattleSession.STAGE.size()):
		var x := 156.0 + index * 23.0
		var band := Rect2(x, 69.0, 19.0, 8.0)
		var cleared: bool = index < battle.wave or battle.outcome == "Stage cleared"
		draw_rect(band, Color("#122b24"))
		draw_rect(band, UI.LINE, false, 1.0)
		if cleared:
			draw_rect(band.grow(-2.0), UI.GOLD)
		if index == battle.wave and not cleared:
			for subwave in range(3):
				var pip := Rect2(x + 2.0 + subwave * 5.0, 71.0, 4.0, 4.0)
				draw_rect(pip, UI.GOLD if subwave <= battle.subwave else UI.CARD)


func _draw_header_backdrop() -> void:
	var right := size.x - 12.0
	var banner := PackedVector2Array([Vector2(12, 15), Vector2(20, 7), Vector2(right - 8, 7),
		Vector2(right, 15), Vector2(right, 46), Vector2(right - 8, 54),
		Vector2(20, 54), Vector2(12, 46)])
	draw_colored_polygon(banner, UI.PAPER)
	var edge := banner.duplicate()
	edge.append(banner[0])
	draw_polyline(edge, UI.PAPER_EDGE, 2.0, true)
	draw_line(Vector2(25, 48), Vector2(right - 70, 48), Color("#d5b983"))
	draw_rect(Rect2(12, 61, size.x - 24, 23), UI.RAIL)


func _draw_forest(field_height: float) -> void:
	var tile_width := maxf(size.x, field_height) * 1.20
	var scroll := fposmod(battle.road_distance * 0.72, tile_width * 2.0)
	var first := floori(scroll / tile_width)
	for tile in range(first, first + 2):
		var x := tile * tile_width - scroll
		var mirrored := tile % 2 == 1
		draw_set_transform(Vector2(x + (tile_width if mirrored else 0.0), 94.0),
			0.0, Vector2(-1.0 if mirrored else 1.0, 1.0))
		draw_texture_rect(FOREST_ART, Rect2(0.0, 0.0, tile_width, field_height), false)
	draw_set_transform(Vector2.ZERO)


func _draw_ground_shadow(center: Vector2, extent: float) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, extent * 0.22, Color(0.19, 0.14, 0.08, 0.22), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _begin_unit_pose(unit: Dictionary, center: Vector2, default_facing: float) -> void:
	var mirror := 1.0
	if not is_zero_approx(default_facing):
		mirror = float(unit.get("facing", default_facing)) * default_facing
	draw_set_transform(center, 0.0, Vector2(mirror, 1.0))


func _draw_combat_pose(row: int, frame: int, feet: Vector2, extent: float) -> void:
	var scale := extent / 62.0
	var destination := Rect2(feet - MOTION_PIVOT * scale, MOTION_CELL * scale)
	var source := Rect2(Vector2(frame, row) * MOTION_CELL, MOTION_CELL)
	draw_texture_rect_region(COMBAT_MOTION, destination, source)


func _draw_hero(hero: Dictionary, art: int, center: Vector2) -> void:
	var feet := center - Vector2(_hit_recoil(hero), HERO_FEET_OFFSET)
	var row := ATTACK_ROW + art
	var frame := 0
	if hero.flash > 0.0:
		var age := 0.36 - float(hero.flash)
		var last := 12 if art < 5 else 9
		frame = roundi(smoothstep(0.0, 0.34, age) * last)
		feet.x += 5.0 * sin(PI * smoothstep(0.0, 0.36, age))
	elif hero.get("stride_weight", 0.0) > 0.3:
		row = art
		var frames := 15 if art < 5 else 18
		frame = mini(frames - 1, floori(float(hero.get("stride", 0.0)) * frames))
	_draw_combat_pose(row, frame, feet, 62.0)


func _defeat_frame(unit: Dictionary) -> int:
	return clampi(floori(float(unit.get("fall_time", 0.0)) / FALL_SECONDS * 7.0), 0, 6)


func _draw_hero_defeat(hero: Dictionary, art: int) -> void:
	_draw_combat_pose(DEFEAT_ROW + art, _defeat_frame(hero), Vector2(0, -HERO_FEET_OFFSET), 62.0)


func _draw_enemy_defeat(enemy: Dictionary, center: Vector2, extent: float) -> void:
	var art: int = ENEMY_ART_OFFSET + ENEMY_COLUMNS[enemy.kind]
	_draw_combat_pose(DEFEAT_ROW + art, _defeat_frame(enemy),
		center - Vector2(0, ENEMY_FEET_OFFSET), extent)


func _draw_skill_effects(ground: float, horizontal_scale: float) -> void:
	for effect in skill_effects:
		var age: float = effect.age - SKILL_WINDUP
		if age < 0.0:
			continue
		var color: Color = SKILL_COLORS[effect.hero]
		for impact: Vector2 in effect.impacts:
			var point := Vector2((impact.x - battle.camera_offset) * horizontal_scale, ground + impact.y)
			if age < SPECIAL_TRAVEL:
				var from: Vector2 = effect.origin
				var start := Vector2((from.x - battle.camera_offset) * horizontal_scale, ground + from.y)
				var flight := age / SPECIAL_TRAVEL
				var orb := start.lerp(point, flight)
				orb.y -= sin(flight * PI) * (28.0 if effect.effect == 2 else 10.0)
				draw_line(orb.lerp(start, 0.30), orb, Color(color, 0.55), 4.0, true)
				draw_circle(orb, 5.0 if effect.effect == 2 else 3.5, color, true)
				continue
			var progress := (age - SPECIAL_TRAVEL) / (SPECIAL_LIFETIME - SPECIAL_TRAVEL - SKILL_WINDUP)
			color.a = 1.0 - progress
			var radius := lerpf(6.0, 32.0, 1.0 - pow(1.0 - progress, 2.0))
			match int(effect.effect):
				0:
					draw_arc(point, radius, 0.0, TAU, 20, color, 3.0, true)
				1:
					draw_arc(point, radius, -2.8, 0.3, 16, color, 4.0, true)
				2:
					draw_circle(point, radius, Color(color, color.a * 0.27))
					draw_arc(point, radius, 0.0, TAU, 24, color, 3.0, true)
					for spark in range(8):
						var ray := Vector2.from_angle(spark * TAU / 8.0)
						draw_circle(point + ray * radius * 1.25, 3.0 * color.a, color, true)
				3:
					draw_line(point - Vector2(radius * 1.6, 3.0), point + Vector2(radius * 0.5, 0.0), color, 3.0, true)
				4:
					var lift := point - Vector2(0.0, radius * 0.75)
					draw_line(lift - Vector2(7.0, 0.0), lift + Vector2(7.0, 0.0), color, 3.0, true)
					draw_line(lift - Vector2(0.0, 7.0), lift + Vector2(0.0, 7.0), color, 3.0, true)
	if skill_splash.is_empty():
		return
	var opacity := clampf((SKILL_FLASH_SECONDS - skill_splash.age) / 0.18, 0.0, 1.0)
	var slide := smoothstep(0.0, 0.14, float(skill_splash.age))
	var width := size.x * 0.25
	var x := lerpf(-width, 8.0, slide)
	var y := 102.0
	var accent: Color = SKILL_COLORS[skill_splash.hero]
	var panel := Rect2(x, y, width, width)
	draw_rect(panel, Color(0.08, 0.16, 0.21, opacity * 0.92))
	var art: int = skill_splash.hero
	var source := Rect2(Vector2(art % 4, floori(art / 4.0)) * 220.0, Vector2(220, 220))
	draw_texture_rect_region(HERO_CUTINS, panel, source, Color(1.0, 1.0, 1.0, opacity))
	draw_rect(panel.grow(1.0), Color(accent, opacity), false, 2.0)
	draw_line(panel.end, panel.end - Vector2(width * 0.42, 0.0), Color(UI.GOLD, opacity), 3.0)


func _draw_enemy(enemy: Dictionary, center: Vector2, extent: float) -> void:
	var feet := center + Vector2(_hit_recoil(enemy), -ENEMY_FEET_OFFSET)
	var art: int = ENEMY_ART_OFFSET + ENEMY_COLUMNS[enemy.kind]
	var row := ATTACK_ROW + art
	var frame := 0
	if enemy.windup_left > 0.0:
		var windup := 1.0 - float(enemy.windup_left) / float(BattleSession.ENEMY_WINDUP[enemy.kind])
		frame = mini(5, floori(windup * 6.0))
		feet.x += smoothstep(0.0, 1.0, windup) * (5.0 if enemy.kind == "b" else 2.5)
	elif enemy.flash > 0.0:
		var recovery := 0.36 - float(enemy.flash)
		frame = 6 + roundi(smoothstep(0.06, 0.34, recovery) * 3.0)
		var lunge := 2.0 if enemy.kind == "a" else (13.0 if enemy.kind == "b" else 7.0)
		feet.x -= lunge * (1.0 - smoothstep(0.04, 0.36, recovery))
	elif enemy.get("stride_weight", 0.0) > 0.30:
		row = art
		frame = mini(17, floori(float(enemy.get("stride", 0.0)) * 18.0))
	_draw_combat_pose(row, frame, feet, extent)


func _atlas_cell(column: int, row: int) -> Rect2:
	var cell := ENEMY_ATLAS.get_size() / Vector2(4.0, 2.0)
	return Rect2(Vector2(column, row) * cell, cell)


func _draw_hp(unit: Dictionary, position: Vector2) -> void:
	var enemy: bool = unit.get("enemy", false)
	if not enemy and is_equal_approx(float(unit.hp), float(unit.max_hp)):
		return
	var width := 32.0 if unit.get("kind", "") != "b" else 48.0
	var start := position - Vector2(width * 0.5, 0.0)
	draw_rect(Rect2(start, Vector2(width, 6.0)), Color("#19251f"))
	draw_rect(Rect2(start, Vector2(width, 6.0)), Color("#b1ad82"), false, 1.0)
	var hit: float = clampf(float(unit.get("hit_flash", 0.0)) / 0.14, 0.0, 1.0)
	var fill := Color("#e29278") if enemy else Color("#8bd1a3")
	var ratio: float = clampf(unit.hp / unit.max_hp, 0.0, 1.0)
	draw_rect(Rect2(start + Vector2(1.0, 1.0), Vector2((width - 2.0) * ratio, 4.0)),
		fill.lerp(Color("#fff0be"), hit))


func _hit_recoil(unit: Dictionary) -> float:
	var remaining: float = unit.get("hit_flash", 0.0)
	return sin(PI * clampf(remaining / 0.14, 0.0, 1.0)) * 2.5
