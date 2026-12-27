class_name Reward
extends Area2D

## Uno de los premios a elegir por limpiar un piso.

const ICONS := {
	Global.RewardKind.GOLD: "gold",
	Global.RewardKind.ARMOR: "armor",
	Global.RewardKind.POWER: "power",
	Global.RewardKind.HEAL: "heal",
}

var kind := Global.RewardKind.GOLD

@onready var pivot: Node2D = $pivot
@onready var icon: AnimatedSprite2D = $pivot/icon
@onready var label: Label = $label


func setup(_kind: Global.RewardKind):
	kind = _kind
	icon.play(ICONS[kind])
	match kind:
		Global.RewardKind.GOLD: label.text = "+%d de oro" % Global.reward_gold()
		Global.RewardKind.ARMOR: label.text = "+%d escudos" % Global.ARMOR_GAIN
		Global.RewardKind.POWER: label.text = "+1 espada fuerte"
		Global.RewardKind.HEAL: label.text = "Curación completa"


func pop():
	pivot.scale = Vector2(1.35, 1.35)
	create_tween().tween_property(pivot, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_hovered(hovered: bool):
	if hovered:
		Global.play_sfx("hover")
	label.modulate = Color("ffde00") if hovered else Color.WHITE
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(pivot, "scale", Vector2(1.1, 1.1) if hovered else Vector2.ONE, 0.15)
	tween.tween_property(pivot, "position:y", -4.0 if hovered else 0.0, 0.15)


func _on_mouse_entered():
	set_hovered(true)


func _on_mouse_exited():
	set_hovered(false)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Global.main.take_reward(self)
