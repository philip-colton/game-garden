extends Button
class_name HeartsPlayingCard

const INK := Color("#172728")
const RED := Color("#b83d42")
const SUIT_MARKS := {"C": "♣", "D": "♦", "S": "♠", "H": "♥"}

var card_data: Dictionary = {}
var is_face_down := false

func set_card(card: Dictionary) -> void:
	card_data = card.duplicate()
	is_face_down = false
	text = ""
	var ink: Color = RED if card_data["suit"] in ["H", "D"] else INK
	add_theme_color_override("font_color", ink)
	add_theme_color_override("font_disabled_color", ink)
	queue_redraw()

func set_back() -> void:
	card_data.clear()
	is_face_down = true
	text = ""
	queue_redraw()

func _draw() -> void:
	if is_face_down:
		_draw_back()
		return
	if card_data.is_empty():
		return
	var color: Color = RED if card_data["suit"] in ["H", "D"] else INK
	var font := get_theme_default_font()
	var rank := _card_rank()
	var suit: String = SUIT_MARKS[card_data["suit"]]
	draw_string(font, Vector2(7, 18), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
	draw_string(font, Vector2(7, 34), suit, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)
	draw_string(font, Vector2(size.x - 7, size.y - 23), suit, HORIZONTAL_ALIGNMENT_RIGHT, -1, 13, color)
	draw_string(font, Vector2(size.x - 7, size.y - 7), rank, HORIZONTAL_ALIGNMENT_RIGHT, -1, 14, color)
	var rank_value: int = card_data["rank"]
	if rank_value == 14:
		draw_string(font, Vector2(0, size.y * 0.62), suit, HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, color)
	elif rank_value <= 10:
		_draw_pips(font, suit, color, rank_value)
	else:
		draw_string(font, Vector2(0, size.y * 0.58), rank, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, color)
		draw_string(font, Vector2(0, size.y * 0.78), suit, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, color)

func _draw_pips(font: Font, suit: String, color: Color, rank: int) -> void:
	var positions: Array[Vector2] = []
	match rank:
		2:
			positions = [Vector2(0.5, 0.38), Vector2(0.5, 0.62)]
		3:
			positions = [Vector2(0.5, 0.34), Vector2(0.5, 0.5), Vector2(0.5, 0.66)]
		4, 5:
			positions = [
				Vector2(0.35, 0.38), Vector2(0.65, 0.38),
				Vector2(0.35, 0.62), Vector2(0.65, 0.62)
			]
			if rank == 5:
				positions.append(Vector2(0.5, 0.5))
		6, 7:
			positions = [
				Vector2(0.35, 0.34), Vector2(0.65, 0.34),
				Vector2(0.35, 0.5), Vector2(0.65, 0.5),
				Vector2(0.35, 0.66), Vector2(0.65, 0.66)
			]
			if rank == 7:
				positions.append(Vector2(0.5, 0.26))
		8:
			positions = [
				Vector2(0.35, 0.29), Vector2(0.65, 0.29),
				Vector2(0.35, 0.43), Vector2(0.65, 0.43),
				Vector2(0.35, 0.57), Vector2(0.65, 0.57),
				Vector2(0.35, 0.71), Vector2(0.65, 0.71)
			]
		9:
			for row in [0.34, 0.5, 0.66]:
				for column in [0.3, 0.5, 0.7]:
					positions.append(Vector2(column, row))
		10:
			for row in [0.27, 0.385, 0.5, 0.615, 0.73]:
				positions.append(Vector2(0.35, row))
				positions.append(Vector2(0.65, row))
	for point in positions:
		var x := point.x * size.x
		var y := point.y * size.y
		draw_string(font, Vector2(x - 10, y + 5), suit, HORIZONTAL_ALIGNMENT_CENTER, 20, 16, color)

func _draw_back() -> void:
	var back_rect := Rect2(Vector2(4, 4), size - Vector2(8, 8))
	var border := Color("#d8b15d")
	draw_rect(back_rect, Color("#1d4764"), true)
	draw_rect(back_rect, border, false, 1.0)
	var inner_rect := back_rect.grow(-4)
	draw_rect(inner_rect, border, false, 1.0)
	draw_line(inner_rect.position, inner_rect.position + inner_rect.size, border, 1.0)
	draw_line(
		Vector2(inner_rect.position.x + inner_rect.size.x, inner_rect.position.y),
		Vector2(inner_rect.position.x, inner_rect.position.y + inner_rect.size.y),
		border,
		1.0
	)
	var center := size / 2
	var diamond := PackedVector2Array([
		Vector2(center.x, center.y - 7),
		Vector2(center.x + 5, center.y),
		Vector2(center.x, center.y + 7),
		Vector2(center.x - 5, center.y)
	])
	draw_colored_polygon(diamond, border)

func _card_rank() -> String:
	var rank_names := {11: "J", 12: "Q", 13: "K", 14: "A"}
	return rank_names.get(card_data["rank"], str(card_data["rank"]))
