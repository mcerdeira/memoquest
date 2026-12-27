class_name SwordFx
extends Node2D

## La espada fuerte: sale del panel, gira hasta el enemigo y lo corta, o vuela
## hasta el panel cuando la ganás.
##  pivot -> la empuñadura, para que el tajo gire desde ahi

const HILT := Vector2(-26, 26)  # empuñadura respecto del enemigo
const RAISED := -1.1            # angulo con la espada levantada
const FLY_TIME := 0.4
const STORE_TIME := 0.5

@onready var pivot: Node2D = $pivot
@onready var slash: AnimatedSprite2D = $slash


## Termina en el momento del corte. Despues se borra sola.
func strike(from: Vector2, target: Vector2):
	position = target
	pivot.position = from - target
	pivot.scale = Vector2(0.3, 0.3)
	pivot.rotation = RAISED - TAU
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(pivot, "position", HILT, FLY_TIME)
	tween.parallel().tween_property(pivot, "scale", Vector2.ONE, FLY_TIME)
	tween.parallel().tween_property(pivot, "rotation", RAISED, FLY_TIME)
	tween.tween_interval(0.15)
	tween.tween_callback(start_slash)
	tween.tween_property(pivot, "rotation", 1.0, 0.12).set_ease(Tween.EASE_IN)
	await tween.finished
	leave()


func start_slash():
	slash.show()
	slash.play()


func leave():
	var tween := create_tween()
	tween.tween_interval(0.15)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)


func store(from: Vector2, to: Vector2):
	position = from
	pivot.position = Vector2(-20, 20)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.15)
	tween.tween_property(self, "position", to, STORE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "scale", Vector2(0.25, 0.25), STORE_TIME)
	await tween.finished
	queue_free()
