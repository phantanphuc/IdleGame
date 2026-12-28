extends RefCounted

const INK := Color("#142b26")
const PANEL := Color("#234237")
const CARD := Color("#2e5143")
const LINE := Color("#547562")
const TEXT := Color("#fff4da")
const MUTED := Color("#bfd2bf")
const GOLD := Color("#f3cb7b")
const PAPER := Color("#f4dfaf")
const PAPER_EDGE := Color("#c39956")
const PAPER_INK := Color("#30291f")
const RAIL := Color("#132c25")
const PORTRAITS = preload("res://assets/prototype/hero-portraits.webp")
const RESERVE_PORTRAITS = preload("res://assets/prototype/reserve-hero-portraits.webp")
const ICONS = preload("res://assets/prototype/interface-icons.png")
const MAGICAL_NAV = preload("res://assets/prototype/magical-navigation.webp")
const BATTLE_CONTROLS = preload("res://assets/prototype/magical-battle-controls.webp")
const NAV_KEYS := ["shop", "dungeon", "base", "team", "forge"]
const ICON_NAMES := ["shop", "dungeon", "base", "team", "forge", "battle", "quests", "back",
	"retry", "results", "weapon", "level", "roll", "accept", "decline", "lock", "unlock",
	"build", "blessing", "summon", "coin", "ore", "gem", "scroll", "heart", "shield", "speed",
	"inventory", "armour", "clock"]

static func panel(color: Color, radius := 10, padding := 10, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1 if border.a > 0.0 else 0)
	box.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	return box


static func make_theme() -> Theme:
	var ui := Theme.new()
	ui.default_font_size = 14
	ui.set_color("font_color", "Label", TEXT)
	ui.set_color("font_color", "Button", TEXT)
	ui.set_color("font_hover_color", "Button", TEXT)
	ui.set_color("font_pressed_color", "Button", GOLD)
	ui.set_color("font_disabled_color", "Button", MUTED)
	ui.set_stylebox("normal", "Button", panel(CARD, 8, 5, LINE))
	ui.set_stylebox("hover", "Button", panel(LINE, 8, 5))
	ui.set_stylebox("pressed", "Button", panel(INK, 8, 5, GOLD))
	ui.set_stylebox("disabled", "Button", panel(INK, 8, 5))
	var focus := panel(Color.TRANSPARENT, 8, 5, GOLD)
	focus.set_border_width_all(2)
	ui.set_stylebox("focus", "Button", focus)
	return ui


static func label(value: String, font_size := 14, color := TEXT) -> Label:
	var node := Label.new()
	node.text = value
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	return node


static func paper_button(button: Button) -> void:
	button.add_theme_color_override("font_color", PAPER_INK)
	button.add_theme_color_override("font_hover_color", PAPER_INK)
	button.add_theme_color_override("font_pressed_color", PAPER_INK)
	button.add_theme_stylebox_override("normal", panel(Color("#e7c991"), 6, 4, PAPER_EDGE))
	button.add_theme_stylebox_override("hover", panel(Color("#fff0cb"), 6, 4, PAPER_EDGE))
	button.add_theme_stylebox_override("pressed", panel(Color("#d4af72"), 6, 4, PAPER_EDGE))


static func navigation_tab(button: Button, key: String, selected := false) -> void:
	decorate(button, key, true, 22)
	button.add_theme_stylebox_override("normal",
		panel(PANEL, 6, 3, PAPER_EDGE) if selected else StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", panel(PANEL, 6, 3))


static func portrait(index: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = PORTRAITS if index < 5 else RESERVE_PORTRAITS
	atlas.region = Rect2((index if index < 5 else index - 5) * 160, 0, 160, 160)
	atlas.filter_clip = true
	return atlas


static func icon(key: String) -> AtlasTexture:
	if key == "autocast" or key == "retry":
		var control_atlas := AtlasTexture.new()
		control_atlas.atlas = BATTLE_CONTROLS
		control_atlas.region = Rect2(0 if key == "autocast" else 96, 0, 96, 96)
		control_atlas.filter_clip = true
		return control_atlas
	var index := ICON_NAMES.find(key)
	if index < 0:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = ICONS
	atlas.region = Rect2(index * 48, 0, 48, 48)
	atlas.filter_clip = true
	return atlas


static func decorate(button: Button, key: String, stacked := false, icon_size := 20) -> void:
	button.icon = icon(key)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", icon_size)
	button.add_theme_constant_override("h_separation", 6)
	if button.text.is_empty():
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if stacked:
		var nav_index := NAV_KEYS.find(key)
		if nav_index >= 0:
			var atlas := AtlasTexture.new()
			atlas.atlas = MAGICAL_NAV
			atlas.region = Rect2(nav_index * 96, 0, 96, 96)
			atlas.filter_clip = true
			button.icon = atlas
			button.add_theme_constant_override("icon_max_width", 34)
			button.add_theme_stylebox_override("normal", panel(INK, 8, 3, LINE))
			button.add_theme_stylebox_override("hover", panel(PANEL, 8, 3, GOLD))
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_font_size_override("font_size", 11)


static func stat_chip(parent: Control, glyph: String, value := "") -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	match glyph:
		"coin": row.tooltip_text = "Gold"
		"ore": row.tooltip_text = "Iron ore"
		"gem": row.tooltip_text = "Green gems"
		"scroll": row.tooltip_text = "Experience scrolls"
	parent.add_child(row)
	var art := TextureRect.new()
	art.texture = icon(glyph)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.custom_minimum_size = Vector2(16, 16)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(art)
	var number := label(value, 12, GOLD)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(number)
	return number
