class_name Continue
extends Area2D

## Boton para irse del mercader y bajar al piso siguiente.

@onready var pivot: Node2D = $pivot
@onready var frame: AnimatedSprite2D = $pivot/frame


func set_hovered(hovered: bool):
	if hovered:
		Global.play_sfx("hover")
	frame.play("hover" if hovered else "normal")
	create_tween().tween_property(pivot, "position:y", -2.0 if hovered else 0.0, 0.1)


func _on_mouse_entered():
	set_hovered(true)


func _on_mouse_exited():
	set_hovered(false)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Global.main.leave_shop()
