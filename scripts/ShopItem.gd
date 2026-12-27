class_name ShopItem
extends Area2D

## Icono de la tienda: se paga con oro y sube de precio con cada uso.

@export var kind := Global.ShopKind.HEAL

var hovered := false

@onready var pivot: Node2D = $pivot
@onready var frame: AnimatedSprite2D = $pivot/frame
@onready var icon: AnimatedSprite2D = $pivot/icon
@onready var price_label: Label = $price_label


func _ready():
	icon.play("potion" if kind == Global.ShopKind.HEAL else "eye")


func refresh():
	var can_pay := Global.gold >= Global.price(kind)
	price_label.text = str(Global.price(kind))
	price_label.modulate = Color("ffde00") if can_pay else Color("943a3a")
	pivot.modulate = Color.WHITE if can_pay or is_active() else Color(0.45, 0.45, 0.5)
	if is_active():
		frame.play("active")
	else:
		frame.play("hover" if hovered else "normal")


## El ojo queda activo mientras se elige la carta a espiar
func is_active() -> bool:
	return kind == Global.ShopKind.PEEK and Global.board != null and Global.board.peeking


func pop():
	pivot.scale = Vector2(1.35, 1.35)
	create_tween().tween_property(pivot, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_hovered(value: bool):
	hovered = value
	if hovered:
		Global.play_sfx("hover")
	refresh()
	create_tween().tween_property(pivot, "position:y", -2.0 if hovered else 0.0, 0.1)


func _on_mouse_entered():
	set_hovered(true)


func _on_mouse_exited():
	set_hovered(false)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if kind == Global.ShopKind.HEAL:
			Global.board.buy_heal()
		else:
			Global.board.toggle_peek()
