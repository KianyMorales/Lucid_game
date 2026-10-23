extends Control

# Pantalla de cierre con recursos de ayuda. Aparece siempre que la persona sale
# del juego, aunque no haya terminado (plan de trabajo, consideraciones éticas).
# Los números vienen de recursos_ayuda.gd.

signal cerrar

const COLOR_FONDO := Color(0.07, 0.08, 0.1, 0.97)
const COLOR_TEXTO := Color(0.92, 0.92, 0.9)
const COLOR_SUAVE := Color(0.7, 0.72, 0.75)

var boton_cerrar: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = COLOR_FONDO
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 620
	columna.add_theme_constant_override("separation", 14)
	centro.add_child(columna)

	_texto(columna, "Antes de irte", 30, COLOR_TEXTO)
	_texto(columna, "Si algo de lo que viviste aquí se parece a lo que sientes, hablarlo con alguien puede ayudar. "
			+ "No tienes que pasarlo sin compañía.", 18, COLOR_SUAVE)
	columna.add_child(HSeparator.new())
	for linea in RecursosAyuda.LINEAS:
		_texto(columna, "%s: %s" % [linea.nombre, linea.numero], 22, COLOR_TEXTO)
		_texto(columna, linea.detalle, 16, COLOR_SUAVE)
	columna.add_child(HSeparator.new())

	boton_cerrar = Button.new()
	boton_cerrar.text = "Cerrar el juego"
	boton_cerrar.custom_minimum_size = Vector2(220, 44)
	boton_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boton_cerrar.pressed.connect(func(): cerrar.emit())
	columna.add_child(boton_cerrar)


# Todo el texto que se ve en la pantalla (lo usan las pruebas).
func texto_completo() -> String:
	var partes: Array[String] = []
	for etiqueta in find_children("*", "Label", true, false):
		partes.append(etiqueta.text)
	return "\n".join(partes)


func _texto(padre: Control, texto: String, tamano: int, color: Color) -> void:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	padre.add_child(etiqueta)
