class_name Board
extends Node2D

## El tablero: reparte, recibe los clicks de las cartas y aplica las reglas.

const CARD := preload("res://scenes/Card.tscn")
const DECK_POS := Vector2(0, 260)
const T := Global.CardType

var cards: Array[Card] = []
var picked: Array[Card] = []
var busy := true
var displaced: Array[Card] = []  # cartas que ya movio una rata en esta jugada
var fallen: Array[Card] = []     # enemigos que ya salieron, en orden
var necro_used := false          # el nigromante revive una sola vez por piso
var peeking := false  # se compro el ojo: la proxima carta solo se espia

@onready var cards_node: Node2D = $cards


func _ready():
	Global.board = self


func can_pick() -> bool:
	return not busy


## Tablero nuevo: se reparte boca arriba muy rapido, se ve un instante y se tapa
func deal():
	busy = true
	peeking = false
	necro_used = false
	fallen.clear()
	picked.clear()
	for card in cards:
		card.queue_free()
	cards.clear()

	var deck := Deck.build()
	for i in deck.size():
		var card: Card = CARD.instantiate()
		cards_node.add_child(card)
		card.hide()
		card.setup(deck[i], Vector2i(i % Global.COLS, i / Global.COLS))
		card.set_face(true)
		cards.append(card)

	for card in cards:
		card.deal(DECK_POS)
		await wait(Global.DEAL_DELAY)
	await wait(Global.PEEK_TIME)
	for card in cards:
		card.flip(false)
		await wait(0.02)
	await wait(Global.FLIP_TIME * 2)
	busy = false


func pick(card: Card):
	if busy or not card.is_available():
		return
	if peeking:
		await peek(card)
		return
	busy = true
	card.set_hovered(false)
	if picked.is_empty():
		Global.hud.clear_log()  # empieza otro turno
		Global.stats.turns += 1
	picked.append(card)
	await card.flip(true)
	if card.type == T.DRAGON and not card.asleep:
		Global.play_sfx("roar")
		Global.main.shake(3.0)
	if picked.size() < 2 and cards.any(func(other): return other.is_available()):
		busy = false
		return
	await wait(Global.LOOK_TIME)
	for other in picked:
		if other.mimicking:
			Global.play_sfx("roar", 1.5)
			say("¡Ese oro era un mímico!")
			await other.unmask()
			await wait(0.4)
	if picked.size() == 2:
		await resolve(picked[0], picked[1])
	else:
		await last_enemy(card)
	picked.clear()
	Global.hud.refresh()
	check_end()


# --- Tienda -----------------------------------------------------------------

## Pocion: cura 1 de vida
func buy_heal():
	if busy:
		return
	if Global.life >= Global.max_life:
		refuse("Ya tenés la vida llena.")
	elif Global.pay(Global.ShopKind.HEAL):
		Global.life += 1
		Global.play_sfx("potion")
		say("Un traguito: +1 de vida.")
		Global.hud.heal_item.pop()
		Global.hud.refresh()
	else:
		refuse("No te alcanza el oro.")


## Ojo: el siguiente click espia una carta. Se cobra recien al elegirla, asi que
## otro click en el ojo lo cancela gratis.
func toggle_peek():
	if busy:
		return
	if peeking:
		peeking = false
		say("Mejor no espiar.")
	elif Global.gold >= Global.price(Global.ShopKind.PEEK):
		peeking = true
		Global.play_sfx("flip")
		say("Elegí una carta para espiar.")
		Global.hud.peek_item.pop()
	else:
		refuse("No te alcanza el oro.")
	Global.hud.refresh()


## Muestra una carta y la vuelve a tapar. No cuenta como levantarla: no hay
## efectos ni se despiertan los dragones.
func peek(card: Card):
	busy = true
	peeking = false
	Global.pay(Global.ShopKind.PEEK)
	Global.hud.refresh()
	card.set_hovered(false)
	await card.flip(true)
	await wait(Global.PEEK_CARD_TIME)
	await card.flip(false)
	say("Levantá otra carta." if picked.size() == 1 else "Levantá dos cartas.")
	busy = false


## Gasta una de las huidas de la partida y baja al piso siguiente
func flee():
	if busy:
		return
	if Global.flees <= 0:
		refuse("No te quedan huidas.")
		return
	if Global.is_last_floor():
		refuse("Del último piso no se huye.")
		return
	busy = true
	peeking = false
	Global.flees -= 1
	Global.hud.refresh()
	Global.hud.flee_button.pop()
	Global.main.flee()


func refuse(text: String):
	Global.play_sfx("nothing")
	Global.hud.say(text, true)


# --- Reglas -----------------------------------------------------------------

func resolve(a: Card, b: Card):
	# Si hay un enemigo, siempre es `a`
	if b.is_enemy() and not a.is_enemy():
		var aux := a
		a = b
		b = aux

	if a.is_enemy() and b.is_enemy():
		await enemy_vs_enemy(a, b)
	elif a.is_enemy():
		match b.type:
			T.SWORD: await strike(a, b)
			T.SHIELD: await block(a, b)
			T.GOLD: await steal_gold(a, b)
			T.POTION: await take_hit(a, b)
	elif a.type == b.type:
		match a.type:
			T.SWORD: await merge_swords(a, b)
			T.SHIELD: await merge_shields(a, b)
			T.POTION: await drink_potions(a, b)
			T.GOLD: await collect_gold(a, b)
	else:
		await nothing(a, b)


## La espada siempre mata, pero el enemigo te saca su vida. Con una espada
## fuerte, o si es un dragon dormido, lo matás sin que llegue a pegarte.
func strike(enemy: Card, sword: Card):
	var hit: int = Global.ENEMY_LIFE[enemy.type]
	var coins := Global.kill_reward(hit)
	if enemy.asleep:
		say("¡Matás al dragón mientras duerme! +%d de oro." % coins)
		await sword.lunge(direction_to(sword, enemy))
	elif Global.power > 0:
		say("¡Espadazo fuerte! Matás %s sin un rasguño. +%d de oro." % [to_enemy(enemy), coins])
		sword.lunge(direction_to(sword, enemy))
		await slay(enemy)
		await sword.vanish()
		return
	else:
		if Global.thorns:
			say("Matás %s. +%d de oro." % [to_enemy(enemy), coins])
		else:
			say("Matás %s, pero perdés %s. +%d de oro." % [to_enemy(enemy), loss(enemy, hit), coins])
		await clash(sword, enemy, direction_to(enemy, sword), hit)
	Global.play_sfx("kill")
	if Global.life > 0:
		Global.stats.kills[enemy.type] += 1
	sword.vanish()
	await enemy.vanish(Color(1, 0.3, 0.3))
	if Global.life > 0:
		Global.add_gold(coins)
		Global.play_sfx("coin", 1.3)


## El enemigo ataca, el escudo frena 1 de daño y el enemigo se va
func block(enemy: Card, shield: Card):
	if enemy.asleep:
		say("El dragón duerme: guardás el escudo.")
		await cover(enemy, shield)
		return
	var ghost := enemy.type == T.GHOST
	var hit: int = Global.ENEMY_LIFE[enemy.type] - (0 if ghost else Global.SHIELD_BLOCK)
	if ghost:
		say("El fantasma atraviesa el escudo: te saca %s y se va." % loss(enemy, hit))
	elif hit > 0:
		say("El escudo frena %d, pero %s te saca %s y se va." % [Global.SHIELD_BLOCK, the_enemy(enemy), loss(enemy, hit)])
	else:
		say("¡El escudo frena todo! Se va %s." % the_enemy(enemy))
	await clash(enemy, enemy, direction_to(enemy, shield), hit)
	Global.play_sfx("block")
	shield.vanish()
	await leave(enemy)


## Despues de atacar el enemigo se va, salvo que te haya matado
func leave(enemy: Card):
	await wait(0.3)
	if Global.life > 0:
		await enemy.vanish()


## El enemigo se escapa con el oro: perdés el oro, pero te lo sacás de encima
func steal_gold(enemy: Card, gold_card: Card):
	if enemy.asleep:
		say("El dragón duerme: tu oro se salva.")
		await cover(enemy, gold_card)
		return
	await enemy.lunge(direction_to(enemy, gold_card))
	Global.play_sfx("steal")
	say("¡Robo! Te quedás sin oro, pero se va %s." % the_enemy(enemy))
	gold_card.vanish()
	await enemy.vanish()


## Dejarse pegar: el enemigo golpea y se va, y si sobrevivis la pocion te
## devuelve la vida que te saco. Con una espada fuerte lo matás antes de que
## pegue, y la pocion te cura lo mismo que te habria sacado.
func take_hit(enemy: Card, potion: Card):
	if enemy.asleep:
		say("El dragón duerme: guardás la poción.")
		await cover(enemy, potion)
		return
	var hit: int = Global.ENEMY_LIFE[enemy.type]
	if Global.power > 0:
		say("¡Tu espada fuerte mata %s y la poción te cura! +%d de oro." % [to_enemy(enemy), Global.kill_reward(hit)])
		await slay(enemy)
		Global.life = mini(Global.max_life, Global.life + hit)
		Global.play_sfx("potion")
		Global.hud.refresh()
		await potion.pop()
		await potion.vanish()
		return
	var life_before := Global.life
	say("Te pega %s: perdés %s..." % [the_enemy(enemy), loss(enemy, hit)])
	await clash(enemy, enemy, direction_to(enemy, potion), hit)
	await wait(0.5)
	if Global.life <= 0:
		return
	Global.life = maxi(Global.life, life_before)  # si te revivio el amuleto, no baja
	Global.play_sfx("potion")
	Global.hud.refresh()
	say("Aguantaste el golpe y la poción te cura.")
	potion.pop()
	enemy.vanish()
	await potion.vanish()


## Atacan los despiertos. Cada espada fuerte mata a uno antes de que pegue,
## empezando por el mas peligroso. Los que quedan vivos se vuelven a tapar.
func enemy_vs_enemy(a: Card, b: Card):
	var attackers: Array[Card] = []
	var sleepers: Array[Card] = []
	for enemy: Card in [a, b]:
		if enemy.asleep:
			sleepers.append(enemy)
		else:
			attackers.append(enemy)
	attackers.sort_custom(func(x, y): return Global.ENEMY_LIFE[x.type] > Global.ENEMY_LIFE[y.type])
	var slain := attackers.slice(0, Global.power)
	attackers = attackers.slice(slain.size())

	if slain.size() == 2:
		say("¡Tus espadas fuertes matan a los dos!")
	elif slain.size() == 1:
		say("¡Tu espada fuerte mata %s!" % to_enemy(slain[0]))
	elif attackers.is_empty():
		say("Los dos dragones duermen. Shhh...")
	for enemy in slain:
		await slay(enemy)

	# Las espinas frenan el primer golpe, que es el mas fuerte
	var total := 0
	var piercing := 0
	for enemy in attackers.slice(1 if Global.thorns else 0):
		if enemy.type == T.GHOST:
			piercing += Global.ENEMY_LIFE[enemy.type]
		else:
			total += Global.ENEMY_LIFE[enemy.type]
	if attackers.size() == 2:
		say("¡Te atacan los dos! Perdés %s." % cost(total, piercing))
	elif attackers.size() == 1:
		say("%s, pero %s te saca %s." % ["Mataste a uno" if slain.size() > 0 else "El dragón duerme", the_enemy(attackers[0]), cost(total, piercing)])
	for enemy in attackers:
		await clash(enemy, enemy, Vector2.DOWN, Global.ENEMY_LIFE[enemy.type])
		await wait(0.2)
		if Global.life <= 0:
			return

	var left := attackers + sleepers
	if left.size() == 2:
		await cover(left[0], left[1])
	elif left.size() == 1:
		await cover(left[0])
	displaced.clear()
	for enemy in attackers:
		await enemy_effect(enemy)


## Es la unica carta que queda, asi que no hay con que hacer pareja: ataca solo
## y se va. Con una espada fuerte lo matás antes.
func last_enemy(enemy: Card):
	if enemy.asleep:
		say("El dragón duerme... pero se va a despertar.")
		await cover(enemy)
	elif Global.power > 0:
		say("¡Tu espada fuerte mata %s!" % to_enemy(enemy))
		await slay(enemy)
	else:
		var hit: int = Global.ENEMY_LIFE[enemy.type]
		say("Es el último: %s te saca %s y se va." % [the_enemy(enemy), loss(enemy, hit)])
		await clash(enemy, enemy, Vector2.DOWN, hit)
		await leave(enemy)


## Gasta una espada fuerte para matar a un enemigo sin que llegue a pegar
func slay(enemy: Card):
	var coins := Global.kill_reward(Global.ENEMY_LIFE[enemy.type])
	Global.power -= 1
	Global.stats.power_used += 1
	Global.stats.kills[enemy.type] += 1
	Global.play_sfx("power", 1.4)
	Global.hud.refresh()
	await Global.hud.super_strike(enemy.global_position)
	Global.play_sfx("kill")
	Global.main.shake(4.0)
	Global.hud.flash(Color("ffde00"), 0.3)
	Global.hud.float_text("¡SIN DAÑO!", enemy.global_position, Color("ffde00"), true)
	await enemy.shake()
	await enemy.vanish(Color(1, 0.3, 0.3))
	Global.add_gold(coins)
	Global.play_sfx("coin", 1.3)
	Global.hud.refresh()


func enemy_effect(enemy: Card):
	match enemy.type:
		T.RAT: await rat_effect(enemy)
		T.OGRE: await ogre_effect()
		T.WITCH: await witch_effect()
		T.NECRO: await necro_effect()


## La rata cambia de lugar con otra carta tapada al azar, nunca con otra rata:
## el tablero quedaria igual. Tampoco con la que acaba de mover la otra rata,
## porque caeria justo en el lugar que ella dejo.
func rat_effect(rat: Card):
	var others := cards.filter(func(card): return card.type != T.RAT and card.is_available() and not displaced.has(card))
	if others.is_empty():
		return
	var other: Card = others.pick_random()
	displaced.append(other)
	var cell := rat.cell
	rat.cell = other.cell
	other.cell = cell
	Global.play_sfx("rat")
	say("¡La rata se escabulle y cambia de lugar!")
	other.move_to_cell()
	await rat.move_to_cell()


## El ogro destruye un escudo tapado al azar
func ogre_effect():
	var shields := cards.filter(func(card): return card.type == T.SHIELD and card.is_available())
	if shields.is_empty():
		return
	var shield: Card = shields.pick_random()
	say("¡El ogro encuentra un escudo y lo destruye!")
	await shield.flip(true)
	await wait(0.35)
	Global.play_sfx("smash")
	Global.main.shake(5.0)
	await shield.shake()
	await shield.vanish(Color(1, 0.4, 0.3))


## La bruja convierte una pocion tapada al azar en un slime
func witch_effect():
	var potions := cards.filter(func(card): return card.type == T.POTION and card.is_available())
	if potions.is_empty():
		return
	var potion: Card = potions.pick_random()
	say("¡La bruja convierte una poción en un slime!")
	await potion.flip(true)
	await wait(0.35)
	Global.play_sfx("power", 0.6)
	await potion.shake()
	potion.type = T.SLIME
	potion.refresh()
	await potion.pop()
	await wait(0.6)
	await potion.flip(false)


## El nigromante revive, donde estaba, al ultimo enemigo que salio del tablero.
## Una vez por piso, y nunca a un dragon.
func necro_effect():
	var bodies := fallen.filter(func(card): return card.type != T.DRAGON)
	if necro_used or bodies.is_empty():
		return
	necro_used = true
	var body: Card = bodies.back()
	fallen.erase(body)
	say("¡El nigromante revive %s!" % to_enemy(body))
	Global.play_sfx("roar", 0.7)
	await body.rise()
	await wait(0.6)
	await body.flip(false)


func merge_swords(a: Card, b: Card):
	Global.play_sfx("power")
	say("¡Espada fuerte! El próximo enemigo que mates no te lastima.")
	await consume(a, b)
	await Global.hud.store_power((a.global_position + b.global_position) / 2)
	Global.power += 1
	Global.hud.refresh()


func merge_shields(a: Card, b: Card):
	Global.play_sfx("armor")
	say("Ganás %d escudos de vida extra." % Global.ARMOR_GAIN)
	await consume(a, b)
	await Global.hud.store_armor([a.global_position, b.global_position])
	Global.armor += Global.ARMOR_GAIN
	Global.hud.refresh()


func drink_potions(a: Card, b: Card):
	Global.life = Global.max_life
	Global.play_sfx("potion")
	say("¡Glup! Vida al máximo.")
	await consume(a, b)


func collect_gold(a: Card, b: Card):
	var amount := Global.GOLD_PAIR
	Global.add_gold(amount)
	Global.play_sfx("coin")
	say("¡El oro se triplica! +%d" % amount)
	await consume(a, b)


func nothing(a: Card, b: Card):
	Global.play_sfx("nothing")
	say("No pasa nada.")
	await cover(a, b)


# --- Ayudas -----------------------------------------------------------------

## Las cartas usadas saltan y desaparecen
func consume(a: Card, b: Card):
	Global.hud.refresh()
	a.pop()
	await b.pop()
	a.vanish()
	await b.vanish()


## Vuelve a tapar cartas. Un dragon visto una vez ya queda despierto.
func cover(a: Card, b: Card = null):
	if b:
		b.flip(false)
		b.asleep = false
	await a.flip(false)
	a.asleep = false


## Un golpe: tus escudos acumulados se plantan delante de `enemy`, `attacker`
## embiste y al impactar se rompen los escudos y perdés el resto en vida.
## `direction` va del enemigo hacia vos.
func clash(attacker: Card, enemy: Card, direction: Vector2, hit: int):
	var pos := enemy.global_position + direction * 28
	var blocked := Global.thorns and hit > 0
	if blocked:
		hit = 0
	var pierce := enemy.type == T.GHOST
	var shields: Array[ShieldFx] = await Global.hud.raise_shields(0 if pierce else mini(Global.armor, hit), pos, direction)
	attacker.lunge(direction if attacker == enemy else -direction)
	await wait(Global.LUNGE_HIT_TIME)
	for shield in shields:
		shield.shatter()
	if blocked:
		use_thorns(pos)
	else:
		hurt(hit, pos, pierce)
	await wait(Global.LUNGE_BACK_TIME)
	if Global.life <= 0 and Global.has_amulet(Global.Amulet.REVIVE):
		await revive()


## Las espinas anulan el primer golpe de cada piso
func use_thorns(pos: Vector2):
	Global.thorns = false
	Global.play_sfx("block")
	Global.main.shake(2.0)
	Global.hud.flash(Color("008300"), 0.4)
	Global.hud.float_text("¡ESPINAS!", pos, Color("7bff30"), true)
	Global.hud.pop(Global.hud.amulet_icon(Global.Amulet.THORNS))
	Global.hud.refresh()
	say("¡Tus espinas frenan el golpe!")


## El amuleto te salva de la muerte una vez, y la jugada sigue
func revive():
	await wait(0.4)
	Global.play_sfx("power")
	await Global.hud.revive_effect()
	Global.revive()
	Global.play_sfx("potion")
	say("¡Tu amuleto te revive con %d de vida!" % Global.life)
	Global.hud.refresh()
	await wait(0.6)


func hurt(amount: int, pos: Vector2, pierce := false):
	var absorbed := Global.damage(amount, pierce)
	if absorbed > 0:
		Global.play_sfx("smash", 1.5)
	if absorbed < amount:
		Global.play_sfx("hit")
		Global.main.shake(2.0 + amount * 1.5)
		Global.hud.flash()
		Global.hud.float_text("-%d VIDA" % (amount - absorbed), pos, Color("ff4200"), true)
	else:
		Global.main.shake(2.0)
		Global.hud.flash(Color("0163c6"), 0.4)
		Global.hud.float_text("¡BLOQUEADO!", pos, Color("64a5ff"), true)
	Global.hud.refresh()


## Lo que te cuesta un golpe, en palabras: "2 escudos y 1 de vida"
func loss(enemy: Card, hit: int) -> String:
	if Global.thorns:
		return cost(0)
	return cost(0, hit) if enemy.type == T.GHOST else cost(hit)


## `piercing` es el daño que atraviesa los escudos
func cost(hit: int, piercing := 0) -> String:
	var absorbed := mini(Global.armor, hit)
	var parts: Array[String] = []
	if absorbed > 0:
		parts.append("%d escudo%s" % [absorbed, "" if absorbed == 1 else "s"])
	var lost := hit - absorbed + piercing
	if lost > 0 or parts.is_empty():
		parts.append("%d de vida" % lost)
	return " y ".join(parts)


## El piso termina solo si te moris o si no quedan enemigos. Si no, hay que
## seguir levantando cartas (o huir), aunque ya no haya con que defenderse.
func check_end():
	if Global.life <= 0:
		await reveal_all()
		Global.main.lose("MORISTE", "La mazmorra se queda con todo.")
	elif cards.all(func(card): return card.resolved or not card.is_enemy()):
		await reveal_all()
		Global.main.win()
	else:
		busy = false


func reveal_all():
	await wait(0.4)
	for card in cards:
		if card.is_available():
			card.mimicking = false
			card.flip(true)
			await wait(0.03)
	await wait(0.6)


func direction_to(from: Card, to: Card) -> Vector2:
	return from.position.direction_to(to.position)


func the_enemy(card: Card) -> String:
	return ("la " if card.type in [T.RAT, T.WITCH] else "el ") + Global.ENEMY_NAME[card.type]


func to_enemy(card: Card) -> String:
	return ("a la " if card.type in [T.RAT, T.WITCH] else "al ") + Global.ENEMY_NAME[card.type]


func say(text: String):
	Global.hud.say(text)


func wait(time: float):
	await get_tree().create_timer(time).timeout
