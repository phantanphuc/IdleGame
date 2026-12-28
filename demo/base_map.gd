extends Control

const HERO_RUN = preload("res://assets/prototype/hero-run-draft.png")
const CAMP_ART = preload("res://assets/prototype/woodland-camp.webp")
var lantern := false
var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(CAMP_ART, Rect2(Vector2.ZERO, size), false)
	var cell := HERO_RUN.get_size() / 5.0
	for index in range(3):
		var phase := fposmod(elapsed * 0.19 + index * 0.29, 2.0)
		var walk := 1.0 - absf(phase - 1.0)
		var point := Vector2(24 + walk * (size.x - 48), size.y * 0.82 + index * 3)
		var frame := int(elapsed * 8.0 + index) % 5
		draw_set_transform(point, 0.0, Vector2(1.0 if phase < 1.0 else -1.0, 1.0))
		draw_texture_rect_region(HERO_RUN, Rect2(-17, -32, 34, 34), Rect2(Vector2(frame, index) * cell, cell))
	draw_set_transform(Vector2.ZERO)
	if lantern:
		var point := Vector2(size.x * 0.58, size.y * 0.76)
		draw_circle(point - Vector2(0, 13), 11, Color(1, 0.78, 0.28, 0.38))
		draw_line(point, point - Vector2(0, 19), Color("#694d3a"), 3)
		draw_rect(Rect2(point - Vector2(4, 18), Vector2(8, 8)), Color("#ffdb83"))
