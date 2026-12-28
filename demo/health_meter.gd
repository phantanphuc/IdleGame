extends Control

const TRACK := Color("#0e201c")
const FRAME := Color("#73907a")
const HEALTH := Color("#83d19a")
const LOW := Color("#ef9874")
const TRAIL := Color("#f4c884")

var ratio := 1.0
var trail := 1.0
var hold := 0.0


func _ready() -> void:
	custom_minimum_size.y = 9.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_health(current: float, maximum: float, immediate := false) -> void:
	var next := clampf(current / maxf(1.0, maximum), 0.0, 1.0)
	if is_equal_approx(ratio, next) and not immediate:
		return
	if immediate or next > ratio:
		trail = next
		hold = 0.0
	else:
		hold = 0.16
	ratio = next
	queue_redraw()


func _process(delta: float) -> void:
	if hold > 0.0:
		hold = maxf(0.0, hold - delta)
	elif trail > ratio:
		trail = move_toward(trail, ratio, delta * 1.25)
		queue_redraw()


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, size)
	draw_style_box(_box(TRACK, FRAME), full)
	var inside := full.grow(-2.0)
	if inside.size.x <= 0.0 or inside.size.y <= 0.0:
		return
	_draw_fill(inside, trail, TRAIL)
	_draw_fill(inside, ratio, HEALTH if ratio > 0.3 else LOW)


func _draw_fill(area: Rect2, fill: float, color: Color) -> void:
	if fill <= 0.0:
		return
	area.size.x *= fill
	draw_style_box(_box(color), area)


func _box(color: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.set_corner_radius_all(3)
	return style
