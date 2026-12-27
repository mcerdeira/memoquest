class_name Card
extends Area2D

## Una tarjeta del tablero.
##  pivot   -> efecto del mouse encima (escala y se levanta)
##  flipper -> giro (escala en x), temblores y golpes

const ICONS := {
	Global.CardType.SLIME: "slime",
	Global.CardType.RAT: "rat",
	Global.CardType.OGRE: "ogre",
	Global.CardType.DRAGON: "dragon_awake",
	Global.CardType.SWORD: "sword",
	Global.CardType.SHIELD: "shield",
	Global.CardType.POTION: "potion",
	Global.CardType.GOLD: "gold",
	Global.CardType.MIMIC: "mimic",
	Global.CardType.GHOST: "ghost",
	Global.CardType.WITCH: "witch",
	Global.CardType.NECRO: "necro",
}

var type := Global.CardType.SLIME
var cell := Vector2i.ZERO
var face_up := false
var resolved := false  # ya no participa (gastada, muerta o se fue)
var asleep := false    # solo dragones: la primera vez que se levantan duermen
var disguised := false # en el reparto los enemigos se ven como una parca generica
var mimicking := false # mimico sin descubrir: boca arriba parece oro
var hovered := false

var hover_tween: Tween

@onready var pivot: Node2D = $pivot
@onready var flipper: Node2D = $pivot/flipper
@onready var frame: AnimatedSprite2D = $pivot/flipper/frame
@onready var icon: AnimatedSprite2D = $pivot/flipper/icon
@onready var damage: Node2D = $pivot/flipper/damage
@onready var damage_label: Label = $pivot/flipper/damage/label


func setup(_type: Global.CardType, _cell: Vector2i):
	type = _type
	cell = _cell
	asleep = type == Global.CardType.DRAGON
	# Los amuletos que muestran enemigos lo delatan
	mimicking = type == Global.CardType.MIMIC and not Global.has_amulet(Global.Amulet.VISION) and not Global.has_amulet(Global.Amulet.MEMORY)
	disguised = is_enemy() and not mimicking and not Global.has_amulet(Global.Amulet.MEMORY)
	refresh()


func is_enemy() -> bool:
	return Global.is_enemy(type)


## true si el jugador la puede levantar
func is_available() -> bool:
	return not face_up and not resolved


func refresh():
	icon.visible = face_up
	damage.visible = face_up and is_enemy() and not resolved and not disguised and not mimicking
	if is_enemy():
		damage_label.text = "-%d" % Global.ENEMY_LIFE[type]
	if face_up:
		frame.play("enemy" if is_enemy() and not mimicking else "front")
		if mimicking:
			icon.play("gold")
		elif disguised:
			icon.play("death")
		else:
			icon.play("dragon_sleep" if asleep else ICONS[type])
	else:
		# Con el amuleto de vision los enemigos tienen el dorso rojo
		var back := "back_enemy" if is_enemy() and Global.has_amulet(Global.Amulet.VISION) else "back"
		frame.play(back + "_hover" if hovered else back)


func flip(to_face_up: bool):
	if face_up == to_face_up:
		return
	Global.play_sfx("flip", 1.0 if to_face_up else 0.8)
	var tween := create_tween()
	tween.tween_property(flipper, "scale", Vector2(0, 1.12), Global.FLIP_TIME / 2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(set_face.bind(to_face_up))
	tween.tween_property(flipper, "scale", Vector2.ONE, Global.FLIP_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await tween.finished


func set_face(to_face_up: bool):
	face_up = to_face_up
	if not face_up:
		disguised = false
	refresh()


## Vuela desde el mazo hasta su lugar
func deal(from: Vector2):
	position = from
	rotation = randf_range(-2.0, 2.0)
	show()
	z_index = 10
	Global.play_sfx("deal", randf_range(0.9, 1.2))
	await fly_to(Global.cell_to_pos(cell), Global.DEAL_TIME)


## Se muda a la celda actual
func move_to_cell():
	z_index = 10
	await fly_to(Global.cell_to_pos(cell), Global.MOVE_TIME)


func fly_to(target: Vector2, time: float):
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target, time)
	tween.tween_property(self, "rotation", 0.0, time)
	await tween.finished
	z_index = 0


## Embiste contra otra direccion y vuelve (atacar)
func lunge(direction: Vector2):
	z_index = 5
	var tween := create_tween()
	tween.tween_property(flipper, "position", -direction * 6, 0.1)
	tween.tween_property(flipper, "position", direction * 22, 0.07)
	tween.tween_property(flipper, "position", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	z_index = 0


func shake():
	var tween := create_tween()
	for i in 6:
		tween.tween_property(flipper, "position:x", 4.0 if i % 2 == 0 else -4.0, 0.035)
	tween.tween_property(flipper, "position:x", 0.0, 0.035)
	await tween.finished


func pop():
	var tween := create_tween()
	tween.tween_property(flipper, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(flipper, "scale", Vector2.ONE, 0.15)
	await tween.finished


## El mimico muestra lo que es
func unmask():
	mimicking = false
	await shake()
	refresh()
	await pop()


## Vuelve al tablero, boca arriba, en el lugar donde habia muerto
func rise():
	resolved = false
	refresh()
	flipper.scale = Vector2(0.2, 0.2)
	flipper.modulate = Color(0.4, 1, 0.3, 0)
	flipper.show()
	var tween := create_tween()
	tween.tween_property(flipper, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(flipper, "modulate:a", 1.0, 0.3)
	tween.tween_property(flipper, "modulate", Color.WHITE, 0.3)
	await tween.finished


## Desaparece del tablero (gastada, muerta o robada)
func vanish(color := Color.WHITE):
	resolved = true
	if is_enemy():
		Global.board.fallen.append(self)
	set_hovered(false)
	flipper.modulate = color
	var tween := create_tween().set_parallel(true)
	tween.tween_property(flipper, "scale", Vector2(1.3, 1.3), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(flipper, "modulate:a", 0.0, 0.3)
	await tween.finished
	flipper.hide()


func set_hovered(value: bool):
	value = value and is_available() and Global.board.can_pick()
	if hovered == value:
		return
	hovered = value
	if hovered:
		Global.play_sfx("hover")
	refresh()
	z_index = 3 if hovered else 0
	if hover_tween:
		hover_tween.kill()
	hover_tween = create_tween().set_parallel(true)
	hover_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(pivot, "scale", Vector2(1.08, 1.08) if hovered else Vector2.ONE, 0.15)
	hover_tween.tween_property(pivot, "position", Vector2(0, -3) if hovered else Vector2.ZERO, 0.15)


func _on_mouse_entered():
	set_hovered(true)


func _on_mouse_exited():
	set_hovered(false)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Global.board.pick(self)
	elif event is InputEventMouseMotion and not hovered:
		# El mouse ya estaba encima cuando el tablero se desbloqueo
		set_hovered(true)
