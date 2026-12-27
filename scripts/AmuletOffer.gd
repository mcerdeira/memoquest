class_name AmuletOffer
extends Area2D

## Un amuleto a la venta.

var kind := Global.Amulet.REVIVE
var sold := false

@onready var pivot: Node2D = $pivot
@onready var icon: AnimatedSprite2D = $pivot/icon
@onready var name_label: Label = $pivot/name_label
@onready var text: Label = $pivot/text
@onready var coin: AnimatedSprite2D = $pivot/coin
@onready var price_label: Label = $pivot/price_label


func setup(_kind: Global.Amulet):
	kind = _kind
	sold = false
	icon.play(Global.AMULET_ANIM[kind])
	name_label.text = Global.AMULET_NAME[kind]
	text.text = Global.AMULET_TEXT[kind]


func refresh():
	var can_buy := not sold and Global.gold >= Global.amulet_price(kind)
	coin.visible = not sold
	price_label.text = "TUYO" if sold else str(Global.amulet_price(kind))
	price_label.modulate = Color("7bff30") if sold else Color("ffde00") if can_buy else Color("ff4200")
	icon.modulate = Color.WHITE if can_buy or sold else Color(0.45, 0.45, 0.5)


func pop():
	pivot.scale = Vector2(1.2, 1.2)
	create_tween().tween_property(pivot, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_hovered(hovered: bool):
	if hovered:
		Global.play_sfx("hover")
	create_tween().tween_property(pivot, "position:y", -4.0 if hovered else 0.0, 0.1)


func _on_mouse_entered():
	set_hovered(true)


func _on_mouse_exited():
	set_hovered(false)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Global.main.buy_amulet(self)
