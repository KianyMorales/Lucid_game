extends CanvasLayer

# Pausa segura (tarea 1.8). Con Esc el juego se detiene y aparece un menú con
# "Continuar", "Controles" (controles.gd), el volumen general, la calidad gráfica (baja, media o alta),
# "Reducir parpadeos" (tarea 1.7) y "Salir del juego".
#
# - Salir no pide confirmación, para no ponerle obstáculos a quien quiere irse:
#   muestra la pantalla de recursos de ayuda, y desde ahí se cierra el juego.
#   Si la persona cierra la ventana (la X), pasa lo mismo; si la cierra otra vez
#   estando en esa pantalla, el juego se cierra sin más.
# - La persona NO puede cambiar el volumen de los pensamientos: es parte de la
#   experiencia. El volumen general baja todo junto (ver ajustes.gd).

const SEGUNDOS_AVISO := 6.0
const CALIDADES := ["baja", "media", "alta"]   # como en graficos.gd
const NOMBRES_CALIDAD := ["Baja", "Media", "Alta"]

# qué hacer para cerrar el juego (las pruebas lo cambian para no cerrarse solas)
var al_cerrar: Callable = func(): get_tree().quit()

var menu: Control
var boton_continuar: Button
var boton_salir: Button
var boton_controles: Button
var volumen: HSlider
var parpadeos: CheckButton
var calidad: OptionButton
var recursos: Control
var aviso: Label

var _tiempo_aviso := 0.0


func _ready() -> void:
	# la pausa tiene que seguir funcionando con el juego detenido
	add_to_group("pausa")   # final.gd muestra los recursos al terminar
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	get_tree().auto_accept_quit = false
	_crear_menu()
	_crear_aviso()
	recursos = preload("res://escenas/pantalla_recursos.tscn").instantiate()
	recursos.visible = false
	recursos.cerrar.connect(_cerrar_juego)
	add_child(recursos)


func _process(delta: float) -> void:
	# el aviso "Esc: pausa" se ve unos segundos al empezar y se desvanece
	if _tiempo_aviso < SEGUNDOS_AVISO:
		_tiempo_aviso += delta
		aviso.modulate.a = clampf((SEGUNDOS_AVISO - _tiempo_aviso) / 1.5, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("quit") or recursos.visible:
		return
	if menu.visible:
		continuar()
	else:
		pausar()
	get_viewport().set_input_as_handled()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST:
		if recursos.visible:
			_cerrar_juego()
		else:
			salir()


func pausar() -> void:
	_quitar_aviso()
	get_tree().paused = true
	menu.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	boton_continuar.grab_focus()
	_registrar("pausa", {"abierta": true})
	_guardar("pausa")


func continuar() -> void:
	get_tree().paused = false
	menu.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_registrar("pausa", {"abierta": false, "volumen_general": snappedf(_ajustes().volumen_general, 0.01),
			"reducir_parpadeos": _ajustes().reducir_parpadeos})


func salir() -> void:
	_quitar_aviso()
	get_tree().paused = true
	menu.visible = false
	recursos.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	recursos.boton_cerrar.grab_focus()
	var estado := get_node_or_null("/root/GameState")
	_registrar("salida", {"acto": estado.acto if estado else 0,
			"termino_el_juego": estado.tiene("final") if estado else false})
	_guardar("salida")   # también con la X de la ventana (_notification)


# Los controles del juego (controles.gd), encima del menú de pausa.
func abrir_controles() -> void:
	var controles := Controles.abrir_en(self)
	controles.cerrado.connect(func(): boton_controles.grab_focus())


func esta_en_pausa() -> bool:
	return menu.visible


# una vez que la persona ya encontró la pausa, el aviso no hace falta
func _quitar_aviso() -> void:
	_tiempo_aviso = SEGUNDOS_AVISO
	aviso.visible = false


func _cerrar_juego() -> void:
	al_cerrar.call()


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)


# la partida queda guardada tal como está (guardado.gd)
func _guardar(punto: String) -> void:
	var guardado := get_node_or_null("/root/Guardado")
	if guardado:
		guardado.guardar_ahora(punto)


func _ajustes() -> Node:
	return get_node("/root/Ajustes")


# ------------------------------------------------------------------
# el menú y el aviso
# ------------------------------------------------------------------

func _crear_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false
	add_child(menu)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.6)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(centro)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 320
	columna.add_theme_constant_override("separation", 16)
	centro.add_child(columna)

	var titulo := Label.new()
	titulo.text = "Pausa"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 30)
	columna.add_child(titulo)

	boton_continuar = _boton(columna, "Continuar", continuar)
	boton_controles = _boton(columna, "Controles", abrir_controles)

	var etiqueta := Label.new()
	etiqueta.text = "Volumen general"
	columna.add_child(etiqueta)
	volumen = HSlider.new()
	volumen.min_value = 0
	volumen.max_value = 100
	volumen.step = 5
	volumen.value = _ajustes().volumen_general * 100
	volumen.value_changed.connect(func(valor): _ajustes().cambiar_volumen_general(valor / 100.0))
	columna.add_child(volumen)

	# la calidad gráfica (mejora visual, 05/11/2026): se nota al instante, detrás del menú
	var grupo_calidad := VBoxContainer.new()
	grupo_calidad.add_theme_constant_override("separation", 2)
	columna.add_child(grupo_calidad)
	var fila := HBoxContainer.new()
	grupo_calidad.add_child(fila)
	var etiqueta_calidad := Label.new()
	etiqueta_calidad.text = "Calidad gráfica"
	etiqueta_calidad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(etiqueta_calidad)
	calidad = OptionButton.new()
	for nombre in NOMBRES_CALIDAD:
		calidad.add_item(nombre)
	calidad.selected = CALIDADES.find(_ajustes().calidad) if _ajustes().calidad in CALIDADES else 1
	calidad.item_selected.connect(func(i): _ajustes().cambiar_calidad(CALIDADES[i]))
	fila.add_child(calidad)
	grupo_calidad.add_child(_explicacion("Si el juego va lento, elige una más baja. Con alta se ven la luz que rebota y los reflejos."))

	# la opción y su explicación van juntas, más cerca que el resto del menú
	var grupo := VBoxContainer.new()
	grupo.add_theme_constant_override("separation", 2)
	columna.add_child(grupo)
	parpadeos = CheckButton.new()
	parpadeos.text = "Reducir parpadeos"
	parpadeos.button_pressed = _ajustes().reducir_parpadeos
	parpadeos.toggled.connect(func(si): _ajustes().cambiar_reducir_parpadeos(si))
	grupo.add_child(parpadeos)
	grupo.add_child(_explicacion("Si las luces que parpadean te molestan: el Compañero se ve más estable y aparece suave."))

	boton_salir = _boton(columna, "Salir del juego", salir)


# el texto chico y más tenue que va debajo de una opción
func _explicacion(texto: String) -> Label:
	var explicacion := Label.new()
	explicacion.text = texto
	explicacion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explicacion.max_lines_visible = 2
	explicacion.add_theme_font_size_override("font_size", 13)
	explicacion.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	return explicacion


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size.y = 44
	boton.pressed.connect(accion)
	padre.add_child(boton)
	return boton


func _crear_aviso() -> void:
	aviso = Label.new()
	aviso.text = "Esc: pausa"
	aviso.position = Vector2(20, 16)
	aviso.add_theme_font_size_override("font_size", 16)
	aviso.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	aviso.add_theme_constant_override("outline_size", 4)
	add_child(aviso)
