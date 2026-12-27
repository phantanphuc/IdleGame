extends Control

const BattleSession = preload("res://demo/battle_session.gd")
const Workshop = preload("res://demo/workshop.gd")
const ProgressionScreen = preload("res://demo/progression_screen.gd")
const HERO_SHEET = preload("res://assets/prototype/hero-attacks-draft.png")
const RUN_SHEET = preload("res://assets/prototype/hero-run-draft.png")
const ENEMY_ATLAS = preload("res://assets/prototype/enemies-projectiles.png")
const ENEMY_MOTION = preload("res://assets/prototype/enemy-motion-draft.png")
const ENEMY_RUN = preload("res://assets/prototype/enemy-run.png")
const HERO_DEFEAT = preload("res://assets/prototype/hero-defeat.png")
const ENEMY_DEFEAT = preload("res://assets/prototype/enemy-defeat.png")
const ENEMY_COLUMNS := {"r": 0, "v": 1, "a": 2, "b": 3}
# The defeat sheet has uneven gutters. These cuts sit between complete poses.
const ENEMY_FALL_X := [0, 420, 840, 1330]
const ENEMY_FALL_Y := [0, 280, 565, 825, 1182]
const ENEMY_FALL_PIVOT_X := [215, 635, 1070]
const ENEMY_FALL_GROUND_Y := [258, 548, 805, 1140]
const FLIGHT_SECONDS := 0.28
const SKILL_FLASH_SECONDS := 0.72
const SKILL_WINDUP := 0.32
const SPECIAL_TRAVEL := 0.24
const SPECIAL_LIFETIME := 1.12
const FALL_SECONDS := 0.36
const SKILL_COLORS := [
	Color("#ffd17a"), Color("#91f0a0"), Color("#ff8353"), Color("#8edaff"), Color("#b5ffce"),
]

var battle := BattleSession.new()
var workshop := Workshop.new()
var roster: Dictionary
var status: Label
var wallet: Label
var notice_label: Label
var auto_toggle: CheckButton
var retry: Button
var skill_buttons: Array[Button] = []
var hero_bars: Array[ProgressBar] = []
var animation_time := 0.0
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
	var battle_theme := Theme.new()
	battle_theme.set_color("font_color", "Label", Color("#f9edcf"))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = {
			"normal": Color("#385648"), "hover": Color("#4a705b"),
			"pressed": Color("#243e33"), "disabled": Color("#293932"),
		}[state]
		style.set_corner_radius_all(6)
		style.content_margin_left = 6
		style.content_margin_right = 6
		style.content_margin_top = 3
		style.content_margin_bottom = 3
		battle_theme.set_stylebox(state, "Button", style)
	theme = battle_theme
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
	notice_label = Label.new()
	notice_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	notice_label.offset_left = 16
	notice_label.offset_right = -16
	notice_label.offset_top = -198
	notice_label.offset_bottom = -178
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.add_theme_font_size_override("font_size", 12)
	notice_label.add_theme_color_override("font_color", Color("#f4d48a"))
	add_child(notice_label)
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
		button.add_theme_color_override("font_color", SKILL_COLORS[index].lightened(0.42))
		button.add_theme_color_override("font_disabled_color", Color("#c4cdc4"))
		button.pressed.connect(_request_skill.bind(index))
		card.add_child(button)
		skill_buttons.append(button)
		var hp := ProgressBar.new()
		hp.custom_minimum_size.y = 5
		hp.show_percentage = false
		hp.add_theme_stylebox_override("background", _bar_style(Color("#182e26")))
		hp.add_theme_stylebox_override("fill", _bar_style(SKILL_COLORS[index]))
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
		tab.custom_minimum_size.y = 31
		tab.pressed.connect(_show_preview.bind(section))
		nav.add_child(tab)


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	return style


func _show_preview(section: String) -> void:
	if section in ["Team", "Forge", "Dungeon"]:
		var screen := ProgressionScreen.new()
		add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.configure(section, battle, workshop)
		return
	var dialog := AcceptDialog.new()
	dialog.title = section
	dialog.dialog_text = "This screen is planned. Battle continues behind this preview."
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(290, 100))


func _restart() -> void:
	if battle.farming:
		battle.continue_main_stage()
	else:
		battle.restart_stage()
	battle.auto_cast = auto_toggle.button_pressed


func _request_skill(index: int) -> void:
	if battle.use_skill(index):
		skill_hint_time = 0.0
		return
	skill_hint = "No injured ally to heal" if index == 4 else "No enemy in skill range"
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
	wallet.text = "%d Gold  ·  %d Iron Ore" % [battle.gold, battle.ore]
	notice_label.text = skill_hint if skill_hint_time > 0.0 else battle.notice
	if not battle.outcome.is_empty():
		status.text = battle.outcome
	elif battle.advancing:
		status.text = "Squad advancing…"
	elif battle.farming:
		status.text = "Infinite farming  ·  %ds" % ceili(battle.remaining)
	else:
		status.text = "Wave %d/5  ·  Group %d/3  ·  %ds" % [battle.wave + 1, battle.subwave + 1, ceili(battle.remaining)]
	retry.text = "Retry current wave" if battle.farming else "Restart Forest Road"
	for index in range(skill_buttons.size()):
		var hero := battle.heroes[index]
		var ready_text := "Ready" if hero.skill_wait <= 0.0 else "%ds" % ceili(hero.skill_wait)
		if hero.hp <= 0.0:
			ready_text = "Down"
		skill_buttons[index].text = "%s\n%s" % [hero.name, ready_text]
		skill_buttons[index].disabled = hero.hp <= 0.0 or hero.skill_wait > 0.0 or battle.transition > 0.0 or not battle.outcome.is_empty()
		hero_bars[index].max_value = hero.max_hp
		hero_bars[index].value = hero.hp


func _process(delta: float) -> void:
	animation_time += delta
	_sync_wave_attempt()
	_update_skill_effects(delta)
	for hero in battle.heroes:
		var running: bool = battle.camera_offset > 0.0 or hero.get("moving", false)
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
		unit["stride"] = fposmod(stride + absf(stride_x - previous_x) / stride_length, 1.0)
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
	draw_rect(Rect2(Vector2.ZERO, size), Color("#263f35"))
	var field_end := size.y - 178.0
	var field_height := maxf(180.0, field_end - 94.0)
	draw_rect(Rect2(0.0, 94.0, size.x, field_height), Color("#91bd70"))
	for index in range(12):
		var x := fposmod(float(index) * size.x / 11.0 - battle.road_distance * 0.6, size.x + 44.0) - 22.0
		draw_circle(Vector2(x, 106.0 + 9.0 * (index % 3)), 27.0, Color("#587f50"))
	var timer_width := maxf(0.0, size.x - 36.0)
	draw_rect(Rect2(18.0, 89.0, timer_width, 4.0), Color("#172d26"))
	draw_rect(Rect2(18.0, 89.0, timer_width * battle.remaining / BattleSession.WAVE_SECONDS, 4.0), Color("#e8bd67"))
	if not notice_label.text.is_empty():
		draw_rect(Rect2(0.0, field_end - 22.0, size.x, 22.0), Color("#263f35"))
	var ground := 94.0 + field_height * 0.57
	draw_rect(Rect2(0.0, ground - 34.0, size.x, 91.0), Color("#d9bb82"))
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
				_draw_ground_shadow(center - Vector2(0, 10), extent)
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
				_draw_defeat(HERO_DEFEAT, hero, index, 5, Vector2.ZERO, 62.0)
				draw_set_transform(Vector2.ZERO)
			else:
				_draw_ground_shadow(center - Vector2(0, 3), 62.0)
				_begin_unit_pose(hero, center, 1.0 if not battle.advancing else 0.0)
				_draw_hero(hero, index, Vector2.ZERO)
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


func _draw_ground_shadow(center: Vector2, extent: float) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, extent * 0.22, Color(0.19, 0.14, 0.08, 0.22), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _begin_unit_pose(unit: Dictionary, center: Vector2, default_facing: float) -> void:
	var mirror := 1.0
	if not is_zero_approx(default_facing):
		mirror = float(unit.get("facing", default_facing)) * default_facing
	draw_set_transform(center, 0.0, Vector2(mirror, 1.0))


func _draw_hero(hero: Dictionary, row: int, center: Vector2) -> void:
	center.x -= _hit_recoil(hero)
	var gait: float = hero.get("stride", 0.0)
	var run_weight: float = hero.get("stride_weight", 0.0)
	var idle := sin(animation_time * 3.0 + row) * 0.7
	var frame := 0.0
	if hero.flash > 0.0:
		var age := 0.36 - float(hero.flash)
		frame = smoothstep(0.0, 0.27, age) * 4.0
		center.x += 5.0 * sin(PI * smoothstep(0.0, 0.36, age))
		run_weight = 0.0
	center.y += lerpf(idle, -absf(sin(gait * TAU)) * 2.4, run_weight)
	var destination := Rect2(center - Vector2(31.0, 58.0), Vector2(62.0, 62.0))
	if run_weight < 1.0:
		_draw_grid_pose(HERO_SHEET, Vector2(5, 5), row, frame, destination, 1.0 - run_weight)
	if run_weight > 0.0:
		_draw_grid_pose(RUN_SHEET, Vector2(5, 5), row, gait * 5.0, destination, run_weight)


func _draw_grid_pose(sheet: Texture2D, grid: Vector2, row: int, phase: float,
		destination: Rect2, opacity := 1.0) -> void:
	var cell := sheet.get_size() / grid
	var first := floori(phase)
	var blend := _pose_blend(phase)
	draw_texture_rect_region(sheet, destination, Rect2(Vector2(first, row) * cell, cell),
		Color(1.0, 1.0, 1.0, opacity * (1.0 - blend)))
	if blend > 0.0:
		var next := posmod(first + 1, int(grid.x))
		draw_texture_rect_region(sheet, destination, Rect2(Vector2(next, row) * cell, cell),
			Color(1.0, 1.0, 1.0, opacity * blend))


func _pose_blend(phase: float) -> float:
	# Hold the readable poses, with two in-between exposures near each change.
	return floorf(smoothstep(0.46, 1.0, fposmod(phase, 1.0)) * 3.0) / 3.0


func _fall_phase(unit: Dictionary) -> float:
	return smoothstep(0.0, FALL_SECONDS, float(unit.get("fall_time", 0.0))) * 2.0


func _draw_defeat(sheet: Texture2D, unit: Dictionary, row: int, rows: int, center: Vector2, height: float) -> void:
	var cell := sheet.get_size() / Vector2(3, rows)
	var width := height * cell.aspect()
	var destination := Rect2(center - Vector2(width * 0.5, height), Vector2(width, height))
	_draw_grid_pose(sheet, Vector2(3, rows), row, _fall_phase(unit), destination)


func _draw_enemy_defeat(enemy: Dictionary, center: Vector2, extent: float) -> void:
	var row: int = ENEMY_COLUMNS[enemy.kind]
	var phase := _fall_phase(enemy)
	var frame := floori(phase)
	var blend := _pose_blend(phase)
	_draw_enemy_fall_frame(row, frame, center, extent, 1.0 - blend)
	if frame < 2 and blend > 0.0:
		_draw_enemy_fall_frame(row, frame + 1, center, extent, blend)


func _draw_enemy_fall_frame(row: int, frame: int, center: Vector2, extent: float, opacity: float) -> void:
	var start := Vector2(ENEMY_FALL_X[frame], ENEMY_FALL_Y[row])
	var end := Vector2(ENEMY_FALL_X[frame + 1], ENEMY_FALL_Y[row + 1])
	var pivot := Vector2(ENEMY_FALL_PIVOT_X[frame], ENEMY_FALL_GROUND_Y[row])
	var ground_offset := [42.0, 40.0, 62.0, 44.0]
	var feet := center - Vector2(0.0, extent * ground_offset[row] / 256.0)
	var pixel_scale := extent / (312.0 if row == ENEMY_COLUMNS["b"] else 304.0)
	draw_texture_rect_region(ENEMY_DEFEAT, Rect2(feet + (start - pivot) * pixel_scale,
		(end - start) * pixel_scale), Rect2(start, end - start), Color(1.0, 1.0, 1.0, opacity))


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
				orb.y -= sin(flight * PI) * (28.0 if effect.hero == 2 else 10.0)
				draw_line(orb.lerp(start, 0.30), orb, Color(color, 0.55), 4.0, true)
				draw_circle(orb, 5.0 if effect.hero == 2 else 3.5, color, true)
				continue
			var progress := (age - SPECIAL_TRAVEL) / (SPECIAL_LIFETIME - SPECIAL_TRAVEL - SKILL_WINDUP)
			color.a = 1.0 - progress
			var radius := lerpf(6.0, 32.0, 1.0 - pow(1.0 - progress, 2.0))
			match int(effect.hero):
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
	var cell: Vector2 = HERO_SHEET.get_size() / 5.0
	draw_texture_rect_region(HERO_SHEET, panel,
		Rect2(Vector2(1, skill_splash.hero) * cell, cell), Color(1.0, 1.0, 1.0, opacity))
	draw_rect(panel, Color(accent, opacity), false, 2.0)


func _draw_enemy(enemy: Dictionary, center: Vector2, extent: float) -> void:
	center.x += _hit_recoil(enemy)
	var row: int = ENEMY_COLUMNS[enemy.kind]
	var stride: float = enemy.get("stride", 0.0)
	var stride_weight: float = enemy.get("stride_weight", 0.0)
	var frame := 0.0
	var offset := Vector2.ZERO
	var windup_weight := 0.0
	if enemy.windup_left > 0.0:
		frame = 2
		var windup := 1.0 - float(enemy.windup_left) / float(BattleSession.ENEMY_WINDUP[enemy.kind])
		windup_weight = smoothstep(0.0, 0.38, windup)
		offset.x = smoothstep(0.0, 1.0, windup) * (5.0 if enemy.kind == "b" else 2.5)
	elif enemy.flash > 0.0:
		var recovery := 0.36 - float(enemy.flash)
		frame = 3.0 + smoothstep(0.08, 0.26, recovery)
		frame = fposmod(frame, 4.0)
		var lunge := 2.0 if enemy.kind == "a" else (13.0 if enemy.kind == "b" else 7.0)
		offset.x = -lunge * (1.0 - smoothstep(0.04, 0.36, recovery))
	elif stride_weight > 0.30:
		var run_frame := mini(5, floori(stride * 6.0))
		var run_cell := ENEMY_RUN.get_size() / Vector2(6, 4)
		var destination := Rect2(center - Vector2(extent * 0.5, extent), Vector2(extent, extent))
		draw_texture_rect_region(ENEMY_RUN, destination, Rect2(Vector2(run_frame, row) * run_cell, run_cell))
		return
	var cell: Vector2 = ENEMY_MOTION.get_size() / 4.0
	var width := extent * cell.aspect()
	var destination := Rect2(center + offset - Vector2(width * 0.5, extent), Vector2(width, extent))
	if enemy.windup_left > 0.0 and windup_weight < 1.0:
		_draw_grid_pose(ENEMY_MOTION, Vector2(4, 4), row, 0.0, destination, 1.0 - windup_weight)
		_draw_grid_pose(ENEMY_MOTION, Vector2(4, 4), row, frame, destination, windup_weight)
	else:
		_draw_grid_pose(ENEMY_MOTION, Vector2(4, 4), row, frame, destination)


func _atlas_cell(column: int, row: int) -> Rect2:
	var cell := ENEMY_ATLAS.get_size() / Vector2(4.0, 2.0)
	return Rect2(Vector2(column, row) * cell, cell)


func _draw_hp(unit: Dictionary, position: Vector2) -> void:
	var start := position - Vector2(15.0, 0.0)
	draw_rect(Rect2(start, Vector2(30.0, 4.0)), Color("#3a3830"))
	var hit: float = clampf(float(unit.get("hit_flash", 0.0)) / 0.14, 0.0, 1.0)
	draw_rect(Rect2(start, Vector2(30.0 * unit.hp / unit.max_hp, 4.0)), Color("#73e57f").lerp(Color("#ffc381"), hit))


func _hit_recoil(unit: Dictionary) -> float:
	var remaining: float = unit.get("hit_flash", 0.0)
	return sin(PI * clampf(remaining / 0.14, 0.0, 1.0)) * 2.5
