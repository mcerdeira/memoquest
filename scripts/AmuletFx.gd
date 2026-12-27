class_name AmuletFx
extends Node2D

## El amuleto que se activa: sale del panel, crece en el centro y se deshace.

@onready var sprite: AnimatedSprite2D = $sprite


## Termina cuando el amuleto ya hizo efecto. Despues se borra solo.
func trigger(kind: Global.Amulet, from: Vector2, to: Vector2):
	sprite.play(Global.AMULET_ANIM[kind])
	position = from
	scale = Vector2(0.25, 0.25)
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", to, 0.5)
	tween.parallel().tween_property(self, "scale", Vector2(2, 2), 0.5)
	tween.tween_interval(0.4)
	await tween.finished
	var out := create_tween().set_parallel(true)
	out.tween_property(self, "scale", Vector2(4, 4), 0.4)
	out.tween_property(self, "modulate:a", 0.0, 0.4)
	out.chain().tween_callback(queue_free)
