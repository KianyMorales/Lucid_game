extends CanvasLayer

# Textos de la interfaz (no son pensamientos): avisos cortos que aparecen un
# momento ("Está cerrada.") y la línea de lo que el personaje tiene en la mano.
# Cualquier parte del juego puede usarla con:
#   get_tree().get_first_node_in_group("interfaz").avisar("...")

const SEGUNDOS_AVISO := 2.5

var aviso: Label
var en_mano: Label
var _tween: Tween


func _ready() -> void:
	add_to_group("interfaz")
	layer = 5
	aviso = _etiqueta(20)
	aviso.anchor_left = 0.0
	aviso.anchor_right = 1.0
	aviso.anchor_top = 1.0
	aviso.anchor_bottom = 1.0
	aviso.offset_left = 60
	aviso.offset_right = -60
	aviso.offset_top = -160
	aviso.offset_bottom = -90
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.modulate.a = 0.0
	# abajo a la izquierda, con lugar de sobra para el nombre más largo
	en_mano = _etiqueta(16)
	en_mano.anchor_top = 1.0
	en_mano.anchor_bottom = 1.0
	en_mano.offset_left = 20
	en_mano.offset_right = 700
	en_mano.offset_top = -48
	en_mano.offset_bottom = -18
	en_mano.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var estado := get_node_or_null("/root/GameState")
	if estado:
		estado.en_mano_cambio.connect(func(_objeto): _actualizar())
	_actualizar()


# segundos: cuánto queda en pantalla (los avisos largos, más tiempo).
func avisar(texto: String, segundos := SEGUNDOS_AVISO) -> void:
	aviso.text = texto
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(aviso, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(segundos)
	_tween.tween_property(aviso, "modulate:a", 0.0, 0.6)


func _actualizar() -> void:
	var estado := get_node_or_null("/root/GameState")
	var objeto: String = estado.en_mano if estado else ""
	en_mano.text = "En la mano: " + Objetos.nombre(objeto) if objeto != "" else ""


func _etiqueta(tamano: int) -> Label:
	var etiqueta := Label.new()
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	etiqueta.add_theme_constant_override("outline_size", 4)
	add_child(etiqueta)
	return etiqueta
