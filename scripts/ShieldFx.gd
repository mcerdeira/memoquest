class_name ShieldFx
extends Node2D

## Un escudo acumulado: sale del panel para frenar un golpe y se rompe, o
## vuela hasta el panel cuando lo ganás.

const FLY_TIME := 0.32

@onready var sprite: AnimatedSprite2D = $sprite


func fly(from: Vector2, to: Vector2, delay: float):
	position = from
	scale = Vector2(0.5, 0.5)
	hide()
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(show)
	tween.tween_property(self, "position", to, FLY_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "scale", Vector2.ONE, FLY_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func shatter():
	sprite.play("break")
	await sprite.animation_finished
	queue_free()


func store(from: Vector2, to: Vector2, delay: float):
	position = from
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "position", to, FLY_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "scale", Vector2(0.5, 0.5), FLY_TIME)
	tween.tween_callback(queue_free)
