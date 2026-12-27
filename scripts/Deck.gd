class_name Deck

## Arma mazos al azar que se puedan ganar, y sabe decir si un tablero
## todavia tiene solucion. No tiene escena: son solo funciones.

const T := Global.CardType

# El oro saca enemigos sin costo: si sobra, el tablero es demasiado facil
const MAX_GOLD := 6
# Dificultad: enemigos ademas de los 5 fijos (2 dragones, slime, rata y ogro)
const FLOORS_PER_ENEMY := 5  # cada cuantos pisos se suma uno (el maximo llega cerca del 26)
const MAX_EXTRA_ENEMIES := 6
## Cuantos puede haber de cada uno, y desde que piso aparecen los especiales (al
## menos uno de cada tipo ya desbloqueado, ocupando el lugar de un enemigo extra)
const MAX_PER_ENEMY := { T.SLIME: 3, T.RAT: 3, T.OGRE: 3, T.MIMIC: 2, T.GHOST: 2, T.WITCH: 1, T.NECRO: 1 }
const FIRST_FLOOR := { T.MIMIC: 6, T.GHOST: 11, T.WITCH: 16, T.NECRO: 21 }

# El fantasma pega 1 pero atraviesa escudos: en el buscador va con este valor
const GHOST_HIT := 0
# Si la busqueda se alarga, se descarta el mazo y se arma otro: asi no se traba
const MAX_SEARCH := 1500


## Devuelve 25 tipos de carta mezclados. Siempre hay al menos 1 de cada cosa
## y exactamente 2 dragones. Se puede ganar con la vida, los escudos y las
## espadas fuertes con las que llegás al piso.
static func build() -> Array[Global.CardType]:
	while true:
		var count := { T.DRAGON: 2, T.SLIME: 1, T.RAT: 1, T.OGRE: 1 }
		var extra := extra_enemies()
		var options := [T.SLIME, T.RAT, T.OGRE]
		for type in FIRST_FLOOR:
			if Global.dungeon_floor >= FIRST_FLOOR[type]:
				options.append(type)
				count[type] = 1
				extra -= 1
		for i in extra:
			options = options.filter(func(type): return count[type] < MAX_PER_ENEMY[type])
			count[options.pick_random()] += 1
		count[T.SWORD] = randi_range(3, 7)
		count[T.SHIELD] = randi_range(3, 5)
		count[T.POTION] = randi_range(2, 5)

		var total := 0
		for type in count:
			total += count[type]
		count[T.GOLD] = Global.COLS * Global.ROWS - total
		if count[T.GOLD] < 2 or count[T.GOLD] > MAX_GOLD:
			continue

		var deck: Array[Global.CardType] = []
		for type in count:
			for i in count[type]:
				deck.append(type)
		if not can_win(deck, Global.life, Global.armor, Global.power, -1, count[T.DRAGON]):
			continue
		deck.shuffle()
		return deck
	return []


static func extra_enemies() -> int:
	return mini(MAX_EXTRA_ENEMIES, randi_range(1, 2) + (Global.dungeon_floor - 1) / FLOORS_PER_ENEMY)


## true si, conociendo todas las cartas, existe una forma de eliminar a todos
## los enemigos sin morir. `cards` son los tipos que siguen en juego y `money`
## el oro para comprar curaciones (-1 = sin contar la tienda). `sleeping` son los
## dragones que siguen dormidos: una espada los mata sin daño.
static func can_win(cards: Array[Global.CardType], life: int, armor: int, power: int, money := -1, sleeping := 0) -> bool:
	var hits: Array[int] = []
	for type in cards:
		if Global.is_enemy(type):
			hits.append(GHOST_HIT if type == T.GHOST else Global.ENEMY_LIFE[type])
	hits.sort()
	hits.reverse()
	var golds := cards.count(T.GOLD)

	# Se prueba cuantos oros dejar robar: es la unica salida que nunca cuesta
	# vida, asi que conviene darselos a los enemigos mas grandes.
	for stolen in range(mini(golds, hits.size()), -1, -1):
		var purse := money
		if money >= 0:
			purse += (golds - stolen) / 2 * Global.GOLD_PAIR
		if survives(hits.slice(stolen), life, armor, power, cards.count(T.SWORD), cards.count(T.SHIELD), cards.count(T.POTION), purse, Global.price(Global.ShopKind.HEAL), sleeping, {}):
			return true
	return false


## Suma lo que suelta un enemigo muerto (money = -1 es sin tienda)
static func earn(money: int, hit: int) -> int:
	return money + Global.kill_reward(hit) if money >= 0 else money


## Vida (x) y vida extra (y) que quedan despues de un golpe
static func after_hit(life: int, armor: int, hit: int) -> Vector2i:
	if hit == GHOST_HIT:
		return Vector2i(life - 1, armor)
	return Vector2i(life - maxi(0, hit - armor), maxi(0, armor - hit))


## Busca un orden de jugadas en el que no se muera. `failed` recuerda los
## estados que ya se sabe que no sirven.
static func survives(hits: Array[int], life: int, armor: int, power: int, swords: int, shields: int, potions: int, money: int, heal_price: int, sleeping: int, failed: Dictionary) -> bool:
	if hits.is_empty():
		return true
	if swords + shields + potions + power < hits.size():
		return false
	# Si se saco de encima un dragon de otra forma, quedan menos dormidos
	sleeping = mini(sleeping, hits.count(Global.ENEMY_LIFE[T.DRAGON]))
	var key := [hits, life, armor, power, swords, shields, potions, money, heal_price, sleeping]
	if failed.has(key) or failed.size() > MAX_SEARCH:
		return false
	for i in hits.size():
		var hit := hits[i]
		if i > 0 and hits[i - 1] == hit:
			continue  # estan ordenados: ya se probo un golpe igual
		var rest := hits.duplicate()
		rest.remove_at(i)
		var left := after_hit(life, armor, hit)
		if swords > 0:
			if sleeping > 0 and hit == Global.ENEMY_LIFE[T.DRAGON]:
				if survives(rest, life, armor, power, swords - 1, shields, potions, earn(money, hit), heal_price, sleeping - 1, failed):
					return true
			elif power > 0:
				if survives(rest, life, armor, power - 1, swords - 1, shields, potions, earn(money, hit), heal_price, sleeping, failed):
					return true
			elif left.x > 0 and survives(rest, left.x, left.y, power, swords - 1, shields, potions, earn(money, hit), heal_price, sleeping, failed):
				return true
		# Pocion: con espada fuerte mata y cura; si no, devuelve la vida perdida
		if potions > 0 and power > 0:
			if survives(rest, mini(Global.max_life, life + maxi(1, hit)), armor, power - 1, swords, shields, potions - 1, earn(money, hit), heal_price, sleeping, failed):
				return true
		elif potions > 0 and left.x > 0 and survives(rest, life, left.y, power, swords, shields, potions - 1, money, heal_price, sleeping, failed):
			return true
		# El escudo no frena al fantasma. A un slime lo frena del todo.
		var blocked := left
		if hit == Global.SHIELD_BLOCK:
			blocked = Vector2i(life, armor)
		elif hit != GHOST_HIT:
			blocked = after_hit(life, armor, hit - Global.SHIELD_BLOCK)
		if shields > 0 and blocked.x > 0 and survives(rest, blocked.x, blocked.y, power, swords, shields - 1, potions, money, heal_price, sleeping, failed):
			return true
	# Enemigo + enemigo con espadas fuertes
	if power > 0 and hits.size() > 1 and survives_duel(hits, life, armor, power, swords, shields, potions, money, heal_price, sleeping, failed):
		return true
	# Parejas y tienda
	if life < Global.max_life and potions > 1 and survives(hits, Global.max_life, armor, power, swords, shields, potions - 2, money, heal_price, sleeping, failed):
		return true
	if shields > 1 and survives(hits, life, armor + Global.ARMOR_GAIN, power, swords, shields - 2, potions, money, heal_price, sleeping, failed):
		return true
	if swords > 2 and survives(hits, life, armor, power + 1, swords - 2, shields, potions, money, heal_price, sleeping, failed):
		return true
	if life < Global.max_life and money >= heal_price and survives(hits, life + 1, armor, power, swords, shields, potions, money - heal_price, heal_price + Global.SHOP_PRICE_STEP[Global.ShopKind.HEAL], sleeping, failed):
		return true
	failed[key] = true
	return false


## Levantar dos enemigos teniendo espadas fuertes. `hits` esta ordenado de mayor
## a menor, asi que de cada par la primera espada siempre es para `i`.
static func survives_duel(hits: Array[int], life: int, armor: int, power: int, swords: int, shields: int, potions: int, money: int, heal_price: int, sleeping: int, failed: Dictionary) -> bool:
	for i in hits.size():
		for j in range(i + 1, hits.size()):
			var rest := hits.duplicate()
			rest.remove_at(j)
			var other: int = hits[j]
			if power > 1:
				rest.remove_at(i)
				if survives(rest, life, armor, power - 2, swords, shields, potions, earn(earn(money, hits[i]), other), heal_price, sleeping, failed):
					return true
			elif after_hit(life, armor, other).x > 0 and other != Global.ENEMY_LIFE[T.NECRO]:
				# El que queda vivo pega y hace su efecto. Ogro y bruja pegan igual, asi
				# que se cuenta lo peor de los dos: un escudo menos y una pocion que
				# pasa a ser slime. Con el nigromante vivo no se cuenta: revive a otro.
				rest = hits.duplicate()
				rest.remove_at(i)
				var left := after_hit(life, armor, other)
				var shields_left := shields
				var potions_left := potions
				if other == Global.ENEMY_LIFE[T.OGRE]:
					shields_left = maxi(0, shields - 1)
					if potions > 0 and Global.dungeon_floor >= FIRST_FLOOR[T.WITCH]:
						potions_left -= 1
						rest.append(Global.ENEMY_LIFE[T.SLIME])
						rest.sort()
						rest.reverse()
				if survives(rest, left.x, left.y, 0, swords, shields_left, potions_left, earn(money, hits[i]), heal_price, sleeping, failed):
					return true
	# Con un dragon dormido de compañero: muere el otro y el dragon despierta
	if sleeping > 0:
		for i in hits.size():
			if hits.count(hits[i]) > (sleeping if hits[i] == Global.ENEMY_LIFE[T.DRAGON] else 0):
				var rest := hits.duplicate()
				rest.remove_at(i)
				if survives(rest, life, armor, power - 1, swords, shields, potions, earn(money, hits[i]), heal_price, sleeping - 1, failed):
					return true
	return false
