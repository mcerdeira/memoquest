class_name Restart
extends Area2D

## Boton para empezar la partida de nuevo. Pide un segundo click para no perder
## todo sin querer; si no llega, se cancela solo.

const CONFIRM_TIME := 2.5

var confirming := false
var confirm_tween: Tween

@onready var pivot: Node2D = $pivot
@onready var frame: AnimatedSprite2D = $pivot/frame
@onready var label: Label = $pivot/label


func set_confirming(value: bool):
	confirming = value
	if confirm_tween:
		confirm_tween.kill()
	if confirming:
		confirm_tween = create_tween()
		confirm_tween.tween_interval(CONFIRM_TIME)
		confirm_tween.tween_callback(set_confirming.bind(false))
	label.text = "¿SEGURO?" if confirming else "REINICIAR"
	label.modulate = Color("ffde00") if confirming else Color.WHITE


func set_hovered(hovered: bool):
	if hovered:
		Global.play_sfx("hover")
	frame.play("hover" if hovered else "normal")
	create_tween().tween_property(pivot, "position:y", -2.0 if hovered else 0.0, 0.1)


func press():
	if not Global.main.can_restart():
		return
	Global.play_sfx("flip")
	if confirming:
		set_confirming(false)
		Global.main.new_run()
	else:
		set_confirming(true)


func _on_mouse_entered():
	set_hovered(true)


func _on_mouse_exited():
	set_hovered(false)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		press()
