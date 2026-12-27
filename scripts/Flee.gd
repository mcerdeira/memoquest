class_name Flee
extends Area2D

## Boton para huir: gasta una huida y baja al piso siguiente sin premio.

var hovered := false

@onready var pivot: Node2D = $pivot
@onready var frame: AnimatedSprite2D = $pivot/frame
@onready var count_label: Label = $pivot/count_label


func refresh():
	var can_flee := Global.flees > 0 and not Global.is_last_floor()
	count_label.text = "x%d" % Global.flees
	count_label.modulate = Color.WHITE if can_flee else Color("ff8584")
	pivot.modulate = Color.WHITE if can_flee else Color(0.45, 0.45, 0.5)
	frame.play("hover" if hovered else "normal")


func pop():
	pivot.scale = Vector2(1.35, 1.35)
	create_tween().tween_property(pivot, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_hovered(value: bool):
	hovered = value
	if hovered:
		Global.play_sfx("hover")
	refresh()
	create_tween().tween_property(pivot, "position:y", -2.0 if hovered else 0.0, 0.1)


func _on_mouse_entered():
	set_hovered(true)


func _on_mouse_exited():
	set_hovered(false)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Global.board.flee()
