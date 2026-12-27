class_name LogLine
extends Label

## Un renglon del log del turno.

const OLD_COLOR := Color(0.62, 0.62, 0.7)  # lo que ya paso queda mas apagado

var tween: Tween


## Escribe el mensaje letra por letra
func write(_text: String):
	text = _text
	visible_ratio = 0.0
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "visible_ratio", 1.0, text.length() * 0.012)


## Llego un mensaje nuevo: este se termina de escribir de golpe y se apaga
func age():
	if tween:
		tween.kill()
	visible_ratio = 1.0
	modulate = OLD_COLOR


## Alto que ocupa el texto. Se mide con la fuente porque recien creado el Label
## todavia no sabe en cuantos renglones se parte.
func height() -> float:
	var font := get_theme_font("font")
	var font_size := get_theme_font_size("font_size")
	var text_height := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, custom_minimum_size.x, font_size).y
	var rows := roundi(text_height / font.get_height(font_size))
	return text_height + rows * get_theme_constant("line_spacing")
