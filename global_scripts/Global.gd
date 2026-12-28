extends Node

## Estado global del juego, enums, balance y reproduccion de SFX.

enum CardType { SLIME, RAT, OGRE, DRAGON, SWORD, SHIELD, POTION, GOLD, MIMIC, GHOST, WITCH, NECRO }

enum ShopKind { HEAL, PEEK }

enum RewardKind { GOLD, ARMOR, POWER, HEAL }

enum Amulet { REVIVE, VISION, GREED, THORNS, SMITH, MEMORY, HEART }

const COLS := 5
const ROWS := 5
const CELL := 68          # tamaño de carta (64) + separacion

const START_LIFE := 5
const LAST_FLOOR := 18  # al pasarlo termina el juego
const MAX_FLEES := 3  # huidas para toda la partida
const SHIELD_BLOCK := 1  # daño que frena un escudo
const ARMOR_GAIN := 3     # vida extra que da escudo + escudo
const COIN_VALUE := 10    # valor de cada carta de oro
const GOLD_MULTIPLIER := 3
const GOLD_PAIR := COIN_VALUE * 2 * GOLD_MULTIPLIER  # lo que da oro + oro

const KILL_GOLD := 2  # monedas por cada punto de vida del enemigo que matas

## Tienda: precio inicial y cuanto sube cada vez que se usa
const SHOP_PRICE := { ShopKind.HEAL: 30, ShopKind.PEEK: 20 }
const SHOP_PRICE_STEP := { ShopKind.HEAL: 30, ShopKind.PEEK: 20 }

## Premio de oro por limpiar un piso: sube con el piso, como los precios
const REWARD_GOLD := 50
const REWARD_GOLD_PER_FLOOR := 10

## Amuletos: se ofrecen al salir de cada piso multiplo de AMULET_FLOORS. El
## precio es por piso, porque mas abajo llegás con mas oro.
const AMULET_FLOORS := 3
const MAX_HEARTS := 3  # cuantas veces se puede comprar el de corazon
const AMULET_PRICE_PER_FLOOR := {
	Amulet.REVIVE: 60,
	Amulet.VISION: 80,
	Amulet.GREED: 40,
	Amulet.THORNS: 60,
	Amulet.SMITH: 100,
	Amulet.MEMORY: 40,
	Amulet.HEART: 50,
}
const AMULET_NAME := {
	Amulet.REVIVE: "Amuleto de vida",
	Amulet.VISION: "Amuleto de visión",
	Amulet.GREED: "Amuleto codicioso",
	Amulet.THORNS: "Amuleto de espinas",
	Amulet.SMITH: "Amuleto herrero",
	Amulet.MEMORY: "Amuleto de memoria",
	Amulet.HEART: "Amuleto de corazón",
}
const AMULET_TEXT := {
	Amulet.REVIVE: "Si morís, revivís con la mitad de la vida. Se gasta al usarse.",
	Amulet.VISION: "Los enemigos tapados se ven con el dorso rojo.",
	Amulet.GREED: "Los enemigos que matás dan el doble de oro.",
	Amulet.THORNS: "El primer golpe de cada piso no te hace daño.",
	Amulet.SMITH: "Empezás cada piso con una espada fuerte más.",
	Amulet.MEMORY: "Al repartir, los enemigos muestran su cara real.",
	Amulet.HEART: "Un corazón más de vida máxima.",
}
const AMULET_ANIM := {
	Amulet.REVIVE: "revive",
	Amulet.VISION: "vision",
	Amulet.GREED: "greed",
	Amulet.THORNS: "thorns",
	Amulet.SMITH: "smith",
	Amulet.MEMORY: "memory",
	Amulet.HEART: "heart",
}

const FLIP_TIME := 0.16
const DEAL_TIME := 0.16   # vuelo de cada carta al repartir
const DEAL_DELAY := 0.045 # separacion entre carta y carta
const PEEK_TIME := 5.0    # cuanto se ve el tablero completo antes de taparse
const LOOK_TIME := 0.7    # cuanto se ven las dos cartas antes de resolver
const PEEK_CARD_TIME := 1.0  # cuanto se ve la carta espiada con el ojo
const MOVE_TIME := 0.45
const LUNGE_HIT_TIME := 0.17   # desde que arranca la embestida hasta el golpe
const LUNGE_BACK_TIME := 0.18  # vuelta a su lugar despues del golpe

## Vida del enemigo = daño que hace
const ENEMY_LIFE := {
	CardType.SLIME: 1,
	CardType.RAT: 2,
	CardType.OGRE: 3,
	CardType.DRAGON: 5,
	CardType.MIMIC: 2,
	CardType.GHOST: 1,
	CardType.WITCH: 3,
	CardType.NECRO: 4,
}

const ENEMY_NAME := {
	CardType.SLIME: "slime",
	CardType.RAT: "rata",
	CardType.OGRE: "ogro",
	CardType.DRAGON: "dragón",
	CardType.MIMIC: "mímico",
	CardType.GHOST: "fantasma",
	CardType.WITCH: "bruja",
	CardType.NECRO: "nigromante",
}

const SFX := {
	"hover": preload("res://sfx/hover.wav"),
	"flip": preload("res://sfx/flip.wav"),
	"deal": preload("res://sfx/deal.wav"),
	"nothing": preload("res://sfx/nothing.wav"),
	"hit": preload("res://sfx/hit.wav"),
	"kill": preload("res://sfx/kill.wav"),
	"block": preload("res://sfx/block.wav"),
	"coin": preload("res://sfx/coin.wav"),
	"steal": preload("res://sfx/steal.wav"),
	"potion": preload("res://sfx/potion.wav"),
	"power": preload("res://sfx/power.wav"),
	"armor": preload("res://sfx/armor.wav"),
	"rat": preload("res://sfx/rat.wav"),
	"smash": preload("res://sfx/smash.wav"),
	"roar": preload("res://sfx/roar.wav"),
	"win": preload("res://sfx/win.wav"),
	"lose": preload("res://sfx/lose.wav"),
}

# Referencias: cada objeto se registra solo en su _ready
var main: Main
var board: Board
var hud: Hud

# Estado de la partida
var max_life := START_LIFE  # sube con el amuleto de corazon
var life := START_LIFE
var thorns := false  # las espinas todavia no frenaron un golpe en este piso
var armor := 0   # vida extra: se consume antes que la vida y no se cura
var power := 0   # espadas fuertes: cada una hace gratis la proxima muerte
var gold := 0
var flees := MAX_FLEES
var amulets: Array[Amulet] = []
var stats := {}  # estadisticas para el final, ver new_run()
var dungeon_floor := 1
var shop_uses := { ShopKind.HEAL: 0, ShopKind.PEEK: 0 }  # en toda la partida


## Partida nueva: se pierde el oro y se vuelve al primer piso
func new_run():
	gold = 0
	dungeon_floor = 1
	for kind in shop_uses:
		shop_uses[kind] = 0
	max_life = START_LIFE
	life = START_LIFE
	thorns = false
	armor = 0
	power = 0
	flees = MAX_FLEES
	amulets.clear()
	stats = {
		"kills": {},
		"turns": 0,
		"gold": 0,
		"life_lost": 0,
		"armor_used": 0,
		"power_used": 0,
		"start": Time.get_ticks_msec(),
	}
	for type in ENEMY_LIFE:
		stats.kills[type] = 0


## La vida, los escudos, las espadas fuertes y las huidas se conservan entre pisos
func next_floor():
	dungeon_floor += 1


func has_amulet(kind: Amulet) -> bool:
	return amulets.has(kind)


func amulet_price(kind: Amulet) -> int:
	return AMULET_PRICE_PER_FLOOR[kind] * dungeon_floor


## Devuelve false si no alcanza el oro
func buy_amulet(kind: Amulet) -> bool:
	if gold < amulet_price(kind):
		return false
	gold -= amulet_price(kind)
	amulets.append(kind)
	if kind == Amulet.HEART:
		max_life += 1
		life += 1
	return true


## Los que todavia te sirve comprar: el de corazon se puede repetir
func available_amulets() -> Array:
	return Amulet.values().filter(func(kind): return amulets.count(kind) < (MAX_HEARTS if kind == Amulet.HEART else 1))


## Lo que dan los amuletos al empezar cada piso
func start_floor():
	thorns = has_amulet(Amulet.THORNS)
	if has_amulet(Amulet.SMITH):
		power += 1


## true si al salir de este piso aparece el mercader (y le queda algo por vender)
func is_amulet_floor() -> bool:
	return dungeon_floor % AMULET_FLOORS == 0 and not available_amulets().is_empty()


## Gasta el amuleto y volvés con la mitad de la vida, redondeada para arriba
func revive():
	amulets.erase(Amulet.REVIVE)
	life = ceili(max_life / 2.0)


func is_last_floor() -> bool:
	return dungeon_floor >= LAST_FLOOR


## Lo que dura la partida hasta ahora, como 1:02:03 o 12:34
func run_time() -> String:
	var seconds: int = (Time.get_ticks_msec() - stats.start) / 1000
	if seconds >= 3600:
		return "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]
	return "%d:%02d" % [seconds / 60, seconds % 60]


func is_enemy(type: CardType) -> bool:
	return ENEMY_LIFE.has(type)


## Aplica daño: primero se consume la vida extra. Devuelve cuanto freno. El de un
## fantasma (`pierce`) la atraviesa.
func damage(amount: int, pierce := false) -> int:
	var absorbed := 0 if pierce else mini(armor, amount)
	armor -= absorbed
	stats.armor_used += absorbed
	stats.life_lost += mini(life, amount - absorbed)
	life = maxi(0, life - (amount - absorbed))
	return absorbed


## Dos premios distintos al azar. Con la vida llena no se ofrece la curacion.
func reward_options() -> Array:
	var options := RewardKind.values()
	if life >= max_life:
		options.erase(RewardKind.HEAL)
	options.shuffle()
	return options.slice(0, 2)


func reward_gold() -> int:
	return REWARD_GOLD + REWARD_GOLD_PER_FLOOR * dungeon_floor


func price(kind: ShopKind) -> int:
	return SHOP_PRICE[kind] + SHOP_PRICE_STEP[kind] * shop_uses[kind]


## Cobra el precio y lo sube. Devuelve false si no alcanza el oro.
func pay(kind: ShopKind) -> bool:
	if gold < price(kind):
		return false
	gold -= price(kind)
	shop_uses[kind] += 1
	return true


## Monedas que suelta un enemigo al matarlo
func kill_reward(enemy_life: int) -> int:
	return enemy_life * KILL_GOLD * (2 if has_amulet(Amulet.GREED) else 1)


func add_gold(amount: int):
	gold += amount
	stats.gold += amount


func cell_to_pos(cell: Vector2i) -> Vector2:
	return (Vector2(cell) - Vector2(COLS - 1, ROWS - 1) / 2.0) * CELL


func play_sfx(sfx_name: String, pitch := 1.0):
	play_sound(SFX[sfx_name], {"pitch_scale": pitch})


func play_sound(stream: AudioStream, options := {}) -> AudioStreamPlayer:
	var audio_stream_player := AudioStreamPlayer.new()
	audio_stream_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(audio_stream_player)
	audio_stream_player.stream = stream
	audio_stream_player.bus = "SFX"
	for prop in options.keys():
		audio_stream_player.set(prop, options[prop])
	audio_stream_player.finished.connect(audio_stream_player.queue_free)
	audio_stream_player.play()
	return audio_stream_player
