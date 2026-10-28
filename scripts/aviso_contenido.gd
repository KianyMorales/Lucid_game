class_name AvisoContenido
extends Control

# El aviso de contenido (tarea 3.6), antes de jugar. Se muestra al elegir
# "Empezar" en el menú de inicio (menu_inicio.gd), una sola vez por partida:
# de qué trata el juego, que se puede salir cuando se quiera, y los recursos de
# ayuda (recursos_ayuda.gd). Al continuar una partida no se repite.
#
# LUCID no se usa para un estudio (decisión del 28/10/2026): no hay
# consentimiento ni cuestionarios.
#
# Textos aprobados el 28/10/2026.

signal terminado

const ANCHO := 640
const TITULO := "Antes de empezar"
const TEXTO := [
	"LUCID trata sobre la soledad, el aislamiento y la salud mental. Durante el juego hay voces que dicen cosas duras, momentos de angustia y lugares abandonados. No hay violencia ni sustos.",
	"Puedes pausar con Esc en cualquier momento y salir del juego. Al salir verás de nuevo estos recursos de ayuda.",
	"Si en algún momento necesitas hablar con alguien:",
]

var boton_seguir: Button
var boton_salir: Button

# qué hacer con "Salir" (las pruebas lo cambian para no cerrar el juego)
var al_salir: Callable = func(): get_tree().quit()


func _ready() -> void:
	# creado desde código: hay que decirle que ocupe toda la ventana
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.09, 0.1, 0.11)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var pagina := VBoxContainer.new()
	pagina.custom_minimum_size.x = ANCHO
	pagina.add_theme_constant_override("separation", 14)
	centro.add_child(pagina)
	var titulo := _parrafo(pagina, TITULO)
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", Color(1, 1, 1))
	for parrafo in TEXTO:
		_parrafo(pagina, parrafo)
	for linea in RecursosAyuda.LINEAS:
		var caja := VBoxContainer.new()
		caja.add_theme_constant_override("separation", 2)
		pagina.add_child(caja)
		_parrafo(caja, "%s: %s" % [linea.nombre, linea.numero]).add_theme_font_size_override("font_size", 17)
		_parrafo(caja, linea.detalle).add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 12)
	pagina.add_child(botones)
	boton_seguir = _boton(botones, "Seguir", func(): terminado.emit())
	boton_salir = _boton(botones, "Salir", func(): al_salir.call())
	boton_seguir.grab_focus.call_deferred()


func _parrafo(padre: Control, texto: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = ANCHO
	etiqueta.add_theme_font_size_override("font_size", 16)
	etiqueta.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	padre.add_child(etiqueta)
	return etiqueta


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size = Vector2(180, 44)
	# con borde, para que se vea que es un botón (el tema del juego los deja planos)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.04)
	normal.border_color = Color(1, 1, 1, 0.25)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	var encima := normal.duplicate()
	encima.bg_color = Color(1, 1, 1, 0.1)
	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", encima)
	boton.add_theme_stylebox_override("pressed", encima)
	boton.pressed.connect(accion)
	padre.add_child(boton)
	return boton
