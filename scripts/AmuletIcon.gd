class_name AmuletIcon
extends AnimatedSprite2D

## Icono de un amuleto que ya tenés, en el panel.

var kind := Global.Amulet.REVIVE


func setup(_kind: Global.Amulet):
	kind = _kind
	play(Global.AMULET_ANIM[kind])
