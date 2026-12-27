class_name Ending
extends Control

## Pantalla final: pasaste el ultimo piso. Muestra las estadisticas de la partida.

const T := Global.CardType

@onready var coins: CPUParticles2D = $coins
@onready var title: Label = $title
@onready var subtitle: Label = $subtitle
@onready var hint: Label = $hint
@onready var stats: Array[Label] = [$names_1, $values_1, $names_2, $values_2]
@onready var enemies := {
	T.SLIME: $enemies/slime,
	T.RAT: $enemies/rat,
	T.OGRE: $enemies/ogre,
	T.DRAGON: $enemies/dragon,
	T.MIMIC: $enemies/mimic,
	T.GHOST: $enemies/ghost,
	T.WITCH: $enemies/witch,
	T.NECRO: $enemies/necro,
}


func _ready():
	hide()


## Aparece todo de a poco. Termina cuando ya se puede hacer click.
func open():
	fill()
	for node: CanvasItem in [title, subtitle, hint] + stats + enemies.values():
		node.modulate.a = 0.0
	modulate.a = 0.0
	show()
	coins.restart()
	await create_tween().tween_property(self, "modulate:a", 1.0, 0.6).finished
	Global.play_sfx("win")
	title.pivot_offset = title.size / 2
	title.scale = Vector2(2, 2)
	create_tween().tween_property(title, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await reveal(title, 0.4)
	await reveal(subtitle, 0.4)
	for enemy in enemies.values():
		Global.play_sfx("kill")
		await reveal(enemy, 0.2)
	Global.play_sfx("coin")
	for label in stats:
		reveal(label, 0.4)
	await get_tree().create_timer(1.0).timeout
	await reveal(hint, 0.3)


func close():
	hide()
	coins.emitting = false


func reveal(node: CanvasItem, time: float):
	await create_tween().tween_property(node, "modulate:a", 1.0, time).finished


func fill():
	subtitle.text = "Limpiaste el piso %d: la mazmorra es tuya" % Global.LAST_FLOOR
	var total := 0
	for type in enemies:
		enemies[type].get_node("count").text = "x%d" % Global.stats.kills[type]
		total += Global.stats.kills[type]
	set_column(0, {
		"Enemigos matados": total,
		"Parejas levantadas": Global.stats.turns,
		"Oro juntado": Global.stats.gold,
		"Tiempo": Global.run_time(),
	})
	set_column(2, {
		"Vida perdida": Global.stats.life_lost,
		"Escudos rotos": Global.stats.armor_used,
		"Espadas fuertes": Global.stats.power_used,
		"Huidas usadas": Global.MAX_FLEES - Global.flees,
	})


func set_column(index: int, values: Dictionary):
	stats[index].text = "\n".join(values.keys())
	stats[index + 1].text = "\n".join(values.values().map(func(value): return str(value)))
