extends Control

# El menú al abrir el juego (tarea 5.0). Si hay una partida guardada: "Continuar"
# y "Empezar de nuevo"; si no, solo "Empezar".
#
# - "Continuar" dice cuándo se empezó la partida: en una computadora compartida,
#   quien no la empezó puede darse cuenta y empezar la suya (así no juega la partida
#   de otra persona).
# - "Empezar de nuevo" pide confirmación antes de borrar la partida.
# - Si la partida guardada está dañada o es de otra versión, no se rompe nada:
#   un mensaje tranquilo y "Empezar".
# - Sin avisos para que la persona vuelva ("¡no terminaste!"): es un juego sobre
#   la soledad y volver tiene que ser una elección libre.
#
# - Al empezar una partida nueva, antes de jugar: el aviso de contenido
#   (aviso_contenido.gd, tarea 3.6).
# Textos aprobados el 27/10/2026.

const MUNDO := "res://escenas/principal.tscn"

const TEXTO_OTRA_PERSONA := "Esta partida se empezó el %s. Si no la empezaste tú, elige «Empezar de nuevo»."
const TEXTO_DANADA := "No se pudo abrir la partida guardada. Puedes empezar de nuevo."
const TEXTO_VIEJA := "La partida guardada es de otra versión del juego y no se puede abrir. Puedes empezar de nuevo."
const TEXTO_CONFIRMAR := "¿Empezar de nuevo? La partida guardada se borra y no se puede recuperar."

var boton_continuar: Button
var boton_empezar: Button
var boton_salir: Button
var boton_controles: Button
var aviso: Label
var confirmar: Control
var boton_si: Button
var boton_volver: Button
var aviso_contenido: Control

var _principal: Control
# qué hacer al elegir (las pruebas lo cambian para no cargar el mundo)
var al_entrar: Callable = func(): get_tree().change_scene_to_file(MUNDO)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_crear()
	mostrar()


# Arma el menú según haya o no una partida guardada.
func mostrar() -> void:
	var guardado := _guardado()
	var datos: Dictionary = guardado.leer()
	var hay: bool = not datos.is_empty() and not datos.get("terminada", false)
	boton_continuar.visible = hay
	boton_empezar.text = "Empezar de nuevo" if hay else "Empezar"
	aviso.text = ""
	if hay:
		var fecha: String = guardado.fecha_de_inicio(datos)
		if fecha != "":
			aviso.text = TEXTO_OTRA_PERSONA % fecha
	elif guardado.problema == guardado.DANADA:
		aviso.text = TEXTO_DANADA
	elif guardado.problema == guardado.VIEJA:
		aviso.text = TEXTO_VIEJA
	aviso.visible = aviso.text != ""
	confirmar.visible = false
	_principal.visible = true
	(boton_continuar if hay else boton_empezar).grab_focus.call_deferred()


func continuar() -> void:
	if _guardado().continuar():
		al_entrar.call()
	else:
		mostrar()   # se dañó entre que se abrió el menú y ahora: el aviso lo dice


# Los controles del juego (controles.gd), encima del menú.
func abrir_controles() -> void:
	var controles := Controles.abrir_en(self)
	controles.cerrado.connect(func(): boton_controles.grab_focus())


func al_tocar_empezar() -> void:
	if boton_continuar.visible:
		_principal.visible = false
		confirmar.visible = true
		boton_volver.grab_focus.call_deferred()
	else:
		empezar()


# Partida nueva: primero el aviso de contenido; con "Seguir", al juego.
func empezar() -> void:
	_principal.visible = false
	confirmar.visible = false
	aviso_contenido = AvisoContenido.new()
	aviso_contenido.name = "aviso_contenido"
	add_child(aviso_contenido)
	aviso_contenido.terminado.connect(_al_seguir)


func _al_seguir() -> void:
	_guardado().empezar_de_nuevo()
	al_entrar.call()


func _guardado() -> Node:
	return get_node("/root/Guardado")


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

func _crear() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.09, 0.1, 0.11)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var pilas := Control.new()
	centro.add_child(pilas)
	pilas.custom_minimum_size = Vector2(380, 360)

	_principal = _columna(pilas)
	var titulo := Label.new()
	titulo.text = "LUCID"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 44)
	_principal.add_child(titulo)
	boton_continuar = _boton(_principal, "Continuar", continuar)
	boton_empezar = _boton(_principal, "Empezar", al_tocar_empezar)
	boton_controles = _boton(_principal, "Controles", abrir_controles)
	boton_salir = _boton(_principal, "Salir", func(): get_tree().quit())
	aviso = _texto(_principal, "")

	confirmar = _columna(pilas)
	_texto(confirmar, TEXTO_CONFIRMAR)
	boton_si = _boton(confirmar, "Sí, empezar de nuevo", empezar)
	boton_volver = _boton(confirmar, "Volver", mostrar)


func _columna(padre: Control) -> VBoxContainer:
	var columna := VBoxContainer.new()
	columna.set_anchors_preset(Control.PRESET_FULL_RECT)
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", 16)
	padre.add_child(columna)
	return columna


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size.y = 44
	boton.pressed.connect(accion)
	padre.add_child(boton)
	return boton


func _texto(padre: Control, texto: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = 380
	etiqueta.add_theme_font_size_override("font_size", 15)
	etiqueta.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	padre.add_child(etiqueta)
	return etiqueta
