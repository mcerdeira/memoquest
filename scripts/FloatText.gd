class_name FloatText
extends Node2D

## Texto que salta, sube y se desvanece (daño, monedas, bloqueos).

@onready var label: Label = $label


## `big` es para los golpes sobre el tablero; los del panel van chicos
func launch(text: String, pos: Vector2, color: Color, big := false):
	label.text = text
	label.add_theme_font_size_override("font_size", 16 if big else 8)
	# Que no se corte contra los bordes de la pantalla
	var half := text.length() * (8.0 if big else 4.0) + 2
	position = Vector2(clampf(pos.x, half, 640 - half), maxf(pos.y, 32)).round()
	modulate = color
	scale = Vector2(1.6, 1.6)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "position:y", position.y - (26 if big else 12), 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.35).set_delay(0.75)
	tween.tween_callback(queue_free)
