extends CanvasLayer

# Textos de la interfaz (no son pensamientos): avisos cortos que aparecen un
# momento ("Está cerrada.") y la línea de lo que lleva el personaje.
# Cualquier parte del juego puede usarla con:
#   get_tree().get_first_node_in_group("interfaz").avisar("...")

const SEGUNDOS_AVISO := 2.5

# cómo se nombra cada objeto en pantalla
const NOMBRES_OBJETOS := {
	"copia_llave_sala": "la copia de una llave",
	"gancho": "un gancho de ropa",
	"llave_sala": "una llave",
	"llave_cocina": "la llave de la cocina",
}

var aviso: Label
var llevas: Label
var _tween: Tween


func _ready() -> void:
	add_to_group("interfaz")
	layer = 5
	aviso = _etiqueta(Control.PRESET_CENTER_BOTTOM, 20)
	aviso.offset_top = -120
	aviso.offset_bottom = -80
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.modulate.a = 0.0
	llevas = _etiqueta(Control.PRESET_BOTTOM_LEFT, 15)
	llevas.offset_left = 20
	llevas.offset_top = -44
	llevas.offset_bottom = -20
	var estado := get_node_or_null("/root/GameState")
	if estado:
		estado.objetos_cambio.connect(_actualizar_llevas)
	_actualizar_llevas()


func avisar(texto: String) -> void:
	aviso.text = texto
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(aviso, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(SEGUNDOS_AVISO)
	_tween.tween_property(aviso, "modulate:a", 0.0, 0.6)


static func nombre_de(objeto: String) -> String:
	return NOMBRES_OBJETOS.get(objeto, objeto)


func _actualizar_llevas() -> void:
	var estado := get_node_or_null("/root/GameState")
	var objetos: Array = estado.objetos if estado else []
	llevas.text = "Llevas: " + ", ".join(objetos.map(nombre_de)) if not objetos.is_empty() else ""


func _etiqueta(ancla: int, tamano: int) -> Label:
	var etiqueta := Label.new()
	etiqueta.set_anchors_and_offsets_preset(ancla)
	etiqueta.grow_horizontal = Control.GROW_DIRECTION_BOTH
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	etiqueta.add_theme_constant_override("outline_size", 4)
	add_child(etiqueta)
	return etiqueta
