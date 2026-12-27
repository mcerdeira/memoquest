class_name AmuletShop
extends Control

## Mercader que aparece cada varios pisos y vende dos amuletos al azar, entre los
## que todavia te sirven.

const CENTER_X := 320.0
const GAP := 80.0

@onready var offers: Array[AmuletOffer] = [$offer_1, $offer_2]


func _ready():
	hide()


func open():
	var kinds := Global.available_amulets()
	kinds.shuffle()
	for i in offers.size():
		offers[i].visible = i < kinds.size()
		offers[i].position.x = CENTER_X + (GAP * (i * 2 - 1) if kinds.size() > 1 else 0.0)
		if i < kinds.size():
			offers[i].setup(kinds[i])
	refresh()
	modulate.a = 0.0
	show()
	await create_tween().tween_property(self, "modulate:a", 1.0, 0.3).finished


func refresh():
	for offer in offers:
		offer.refresh()
