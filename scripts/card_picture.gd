extends Control
## The library and armory use the same illustration and focal point as the card.
const Art = preload("res://scripts/art_library.gd")

var texture: Texture2D
var focus := Vector2(0.5, 0.5)

func present(card: Dictionary) -> void:
	texture = Art.get_texture(str(card.id))
	focus = CardView.art_focus(card)
	queue_redraw()

func _draw() -> void:
	if texture and size.x > 0 and size.y > 0:
		Art.draw_cover(self, texture, Rect2(Vector2.ZERO, size), focus)
