class_name Hud
extends CanvasLayer

## Paneles laterales, mensajes, efectos que salen de los contadores y carteles
## de fin de tablero.

const SHIELD_FX := preload("res://scenes/ShieldFx.tscn")
const SWORD_FX := preload("res://scenes/SwordFx.tscn")
const FLOAT_TEXT := preload("res://scenes/FloatText.tscn")
const AMULET_ICON := preload("res://scenes/AmuletIcon.tscn")
const AMULET_FX := preload("res://scenes/AmuletFx.tscn")
const LOG_LINE := preload("res://scenes/LogLine.tscn")
const LOG_HEIGHT := 312.0
const AMULET_GAP := 17
const HEART_GAP := 20.0
const HEARTS_WIDTH := 98.0  # con corazones extra se aprietan para entrar

const RED := Color("ff4200")
const BLUE := Color("64a5ff")
const YELLOW := Color("ffde00")
const GREEN := Color("7bff30")
const SHIELD_GAP := 24  # separacion entre los escudos que te cubren

@onready var hearts: Node2D = $left/hearts
@onready var armor_icon: AnimatedSprite2D = $left/armor
@onready var armor_label: Label = $left/armor_label
@onready var power_icon: AnimatedSprite2D = $left/power
@onready var power_label: Label = $left/power_label
@onready var gold_label: Label = $left/gold_label
@onready var floor_label: Label = $left/floor_label
@onready var log_box: VBoxContainer = $right/log
@onready var heal_item: ShopItem = $left/heal
@onready var peek_item: ShopItem = $left/peek
@onready var flee_button: Flee = $left/flee
@onready var ending: Ending = $ending
@onready var amulet_shop: AmuletShop = $amulet_shop
@onready var amulets_node: Node2D = $left/amulets
@onready var flash_rect: ColorRect = $flash
@onready var banner: Control = $banner
@onready var banner_title: Label = $banner/title
@onready var banner_text: Label = $banner/text
@onready var effects: Node2D = $effects
@onready var reward_panel: Control = $reward_panel
@onready var reward_title: Label = $reward_panel/title
@onready var rewards: Array[Reward] = [$reward_panel/reward_1, $reward_panel/reward_2]

var lines: Array[LogLine] = []  # lo que paso en este turno
var shown := {}  # ultimo valor mostrado de cada contador


func _ready():
	Global.hud = self
	banner.hide()


## Partida nueva: los contadores cambian sin mostrar la diferencia
func forget():
	shown.clear()


func refresh():
	show_change("life", Global.life, Vector2(134, hearts.global_position.y - 12), GREEN)
	show_change("armor", Global.armor, armor_icon.global_position + Vector2(38, 1), BLUE)
	show_change("power", Global.power, power_icon.global_position + Vector2(40, 1), YELLOW)
	show_change("gold", Global.gold, gold_label.global_position + Vector2(56, 4), YELLOW)
	show_change("flees", Global.flees, flee_button.global_position + Vector2(37, -20), GREEN)
	var gap := minf(HEART_GAP, HEARTS_WIDTH / (Global.max_life - 1))
	hearts.position.x = roundf(73 - gap * (Global.max_life - 1) / 2)
	for i in hearts.get_child_count():
		var heart: AnimatedSprite2D = hearts.get_child(i)
		heart.visible = i < Global.max_life
		heart.position.x = roundf(i * gap)
		var anim := "full" if i < Global.life else "empty"
		if heart.animation != anim:
			heart.play(anim)
			pop(heart)
	set_counter(armor_icon, armor_label, Global.armor)
	set_counter(power_icon, power_label, Global.power)
	floor_label.text = "PISO %d/%d" % [Global.dungeon_floor, Global.LAST_FLOOR]
	gold_label.text = str(Global.gold)
	heal_item.refresh()
	peek_item.refresh()
	flee_button.refresh()
	refresh_amulets()


## Si el valor cambio, sale un +N o -N flotando del contador
func show_change(key: String, value: int, pos: Vector2, color: Color):
	var change: int = value - shown.get(key, value)
	shown[key] = value
	if change != 0:
		float_text("%+d" % change, pos, color if change > 0 else RED)


func float_text(text: String, pos: Vector2, color: Color, big := false):
	var node: FloatText = FLOAT_TEXT.instantiate()
	effects.add_child(node)
	node.launch(text, pos, color, big)


# --- Efectos ----------------------------------------------------------------

## Los escudos acumulados salen del panel y se plantan delante del golpe. El que
## llama los rompe con shatter() cuando el golpe llega.
func raise_shields(amount: int, pos: Vector2, direction: Vector2) -> Array[ShieldFx]:
	var shields: Array[ShieldFx] = []
	if amount <= 0:
		return shields
	var side := direction.orthogonal()
	# Que la fila entera entre en la pantalla
	var half := side.abs() * (amount - 1) * SHIELD_GAP / 2.0 + Vector2(16, 16)
	pos = pos.clamp(half, Vector2(640, 360) - half)
	for i in amount:
		var shield: ShieldFx = SHIELD_FX.instantiate()
		effects.add_child(shield)
		shields.append(shield)
		shield.fly(armor_icon.global_position, pos + side * (i - (amount - 1) / 2.0) * SHIELD_GAP, i * 0.06)
	pop(armor_icon)
	Global.play_sfx("armor", 1.5)
	await wait(ShieldFx.FLY_TIME + amount * 0.06 + 0.12)
	return shields


## La espada fuerte sale del panel y corta al enemigo. Vuelve justo en el corte.
func super_strike(target: Vector2):
	var sword: SwordFx = SWORD_FX.instantiate()
	effects.add_child(sword)
	pop(power_icon)
	await sword.strike(power_icon.global_position, target)


## El amuleto de revivir sale del panel y se gasta en el medio del tablero
func revive_effect():
	var fx: AmuletFx = AMULET_FX.instantiate()
	effects.add_child(fx)
	await fx.trigger(Global.Amulet.REVIVE, amulet_icon(Global.Amulet.REVIVE).global_position, Vector2(320, 180))
	flash(Color.WHITE, 0.6)
	float_text("¡REVIVISTE!", Vector2(320, 180), YELLOW, true)


## Los escudos ganados vuelan hasta su contador
func store_armor(from: Array[Vector2]):
	for i in Global.ARMOR_GAIN:
		var shield: ShieldFx = SHIELD_FX.instantiate()
		effects.add_child(shield)
		shield.store(from[i % from.size()], armor_icon.global_position, i * 0.12)
	await wait(ShieldFx.FLY_TIME + (Global.ARMOR_GAIN - 1) * 0.12)


## La espada fuerte ganada vuela hasta su contador
func store_power(from: Vector2):
	var sword: SwordFx = SWORD_FX.instantiate()
	effects.add_child(sword)
	await sword.store(from, power_icon.global_position)


func wait(time: float):
	await get_tree().create_timer(time).timeout


## Un icono por amuleto distinto, en el orden en que los compraste
func refresh_amulets():
	var kinds: Array[Global.Amulet] = []
	for kind in Global.amulets:
		if not kinds.has(kind):
			kinds.append(kind)
	for icon: AmuletIcon in amulets_node.get_children():
		if not kinds.has(icon.kind):
			amulets_node.remove_child(icon)
			icon.queue_free()
	for i in kinds.size():
		var icon := amulet_icon(kinds[i])
		if not icon:
			icon = AMULET_ICON.instantiate()
			amulets_node.add_child(icon)
			icon.setup(kinds[i])
			pop(icon)
		icon.position.x = i * AMULET_GAP
		# Las espinas se apagan cuando ya frenaron el golpe de este piso
		icon.modulate.a = 0.35 if kinds[i] == Global.Amulet.THORNS and not Global.thorns else 1.0


func amulet_icon(kind: Global.Amulet) -> AmuletIcon:
	for icon: AmuletIcon in amulets_node.get_children():
		if icon.kind == kind:
			return icon
	return null


func set_counter(icon: AnimatedSprite2D, label: Label, value: int):
	var text := "x%d" % value
	if label.text != text and value > 0:
		pop(icon)
	label.text = text
	icon.modulate.a = 1.0 if value > 0 else 0.3
	label.modulate.a = icon.modulate.a


func pop(node: Node2D):
	node.scale = Vector2(1.8, 1.8)
	create_tween().tween_property(node, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Agrega un mensaje al log del turno. Con `once`, si es igual al ultimo no se
## repite (para los avisos que salen por insistir con un click).
func say(text: String, once := false):
	var last: LogLine = lines.back() if lines.size() > 0 else null
	if last and once and last.text == text:
		last.write(text)
		return
	if last:
		last.age()
	var line: LogLine = LOG_LINE.instantiate()
	log_box.add_child(line)
	lines.append(line)
	line.write(text)
	# Si no entra todo, se van los mas viejos
	while lines.size() > 1 and log_height() > LOG_HEIGHT:
		remove_line(lines.pop_front())


func clear_log():
	for line in lines:
		remove_line(line)
	lines.clear()


func remove_line(line: LogLine):
	log_box.remove_child(line)
	line.queue_free()


func log_height() -> float:
	var height := (lines.size() - 1) * float(log_box.get_theme_constant("separation"))
	for line in lines:
		height += line.height()
	return height


func flash(color := Color(0.9, 0, 0), strength := 0.45):
	flash_rect.color = Color(color, strength)
	create_tween().tween_property(flash_rect, "color:a", 0.0, 0.35)


func show_banner(title: String, text: String, color: Color):
	banner_title.text = title
	banner_title.modulate = color
	banner_text.text = text
	banner.modulate.a = 0.0
	banner.show()
	await create_tween().tween_property(banner, "modulate:a", 1.0, 0.3).finished


func show_rewards(title: String, options: Array):
	reward_title.text = title
	for i in rewards.size():
		rewards[i].setup(options[i])
	reward_panel.modulate.a = 0.0
	reward_panel.show()
	await create_tween().tween_property(reward_panel, "modulate:a", 1.0, 0.3).finished


func hide_banner():
	banner.hide()
	reward_panel.hide()
	ending.close()
	amulet_shop.hide()
