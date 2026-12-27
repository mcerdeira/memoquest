class_name Main
extends Node2D

## Flujo de la partida: arranca tableros, pasa de piso y reinicia.

const R := Global.RewardKind

var music: AudioStreamOggVorbis = preload("res://music/dungeon.ogg")
var waiting_click := false  # termino la partida: un click vuelve a empezar
var trading := false   # con el mercader de amuletos
var choosing := false  # eligiendo el premio del piso

@onready var camera: Camera2D = $Camera2D


func _ready():
	Global.main = self
	music.loop = true
	Music.play(music)
	new_run()


func new_run():
	Global.new_run()
	Global.hud.forget()
	start_board()


func start_board():
	waiting_click = false
	choosing = false
	trading = false
	Global.start_floor()
	Global.hud.hide_banner()
	Global.hud.refresh()
	Global.hud.clear_log()
	Global.hud.say("Mirá bien dónde cae cada carta...")
	await Global.board.deal()
	Global.hud.clear_log()
	Global.hud.say("Levantá dos cartas.")


## Piso limpio: se elige un premio entre dos y se baja. En el ultimo, es el final.
func win():
	if Global.is_last_floor():
		await Global.hud.ending.open()
		waiting_click = true
		return
	Global.play_sfx("win")
	Global.hud.say("¡Limpiaste el piso!")
	await Global.hud.show_rewards("PISO %d SUPERADO" % Global.dungeon_floor, Global.reward_options())
	choosing = true


func take_reward(reward: Reward):
	if not choosing:
		return
	choosing = false
	var from := reward.global_position
	reward.pop()
	match reward.kind:
		R.GOLD:
			Global.add_gold(Global.reward_gold())
			Global.play_sfx("coin")
		R.ARMOR:
			Global.play_sfx("armor")
			await Global.hud.store_armor([from])
			Global.armor += Global.ARMOR_GAIN
		R.POWER:
			Global.play_sfx("power")
			await Global.hud.store_power(from)
			Global.power += 1
		R.HEAL:
			Global.life = Global.max_life
			Global.play_sfx("potion")
	Global.hud.refresh()
	await get_tree().create_timer(0.8).timeout
	descend()


## Se escapa del piso: baja sin premio
func flee():
	Global.play_sfx("steal")
	Global.hud.say("¡Huiste! Bajás sin premio.")
	await get_tree().create_timer(1.0).timeout
	descend()


## Baja al piso siguiente. Cada varios pisos, antes aparece el mercader.
func descend():
	if Global.is_amulet_floor():
		Global.hud.hide_banner()
		Global.hud.clear_log()
		Global.hud.say("Un mercader te ofrece sus amuletos.")
		await Global.hud.amulet_shop.open()
		trading = true
	else:
		Global.next_floor()
		start_board()


func buy_amulet(offer: AmuletOffer):
	if not trading or offer.sold:
		return
	if not Global.buy_amulet(offer.kind):
		Global.play_sfx("nothing")
		Global.hud.say("No te alcanza el oro.", true)
		return
	offer.sold = true
	Global.play_sfx("power")
	Global.hud.say("¡Es tuyo! %s." % Global.AMULET_NAME[offer.kind])
	offer.pop()
	Global.hud.refresh()
	Global.hud.amulet_shop.refresh()


func leave_shop():
	if not trading:
		return
	trading = false
	Global.play_sfx("flip")
	Global.next_floor()
	start_board()


func lose(title: String, reason: String):
	Global.play_sfx("lose")
	await Global.hud.show_banner(title, "%s\n\nLlegaste al piso %d con %d de oro\n\nClick para volver a empezar" % [reason, Global.dungeon_floor, Global.gold], Color("ff4200"))
	waiting_click = true


## No se puede en medio de una animacion
func can_restart() -> bool:
	return waiting_click or choosing or trading or Global.board.can_pick()


func _input(event: InputEvent):
	if event.is_action_pressed("restart") and can_restart():
		new_run()
	elif waiting_click and event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		new_run()


func shake(strength: float):
	var tween := create_tween()
	tween.tween_method(set_shake, strength, 0.0, 0.35)


func set_shake(strength: float):
	camera.offset = Vector2(randf_range(-strength, strength), randf_range(-strength, strength)).round()
