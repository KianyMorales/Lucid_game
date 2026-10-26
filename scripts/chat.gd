extends CanvasLayer

# El chat con el Compañero (tarea 2.1), como una app de mensajería.
#
# - Se abre con "[E] Hablar" al mirar el vidrio donde está el Compañero.
# - Los mensajes del Compañero van a la izquierda y los de la persona a la
#   derecha. Enter envía y Esc cierra. Hasta MAXIMO_LETRAS letras por mensaje.
# - Mientras el Compañero "escribe", se ve «escribiendo…» con puntitos que se
#   mueven despacio; tarda más cuanto más larga es la respuesta.
# - El personaje no camina, pero el mundo sigue: los pensamientos pueden sonar.
# - Es un solo hilo: al cerrar y volver a abrir, la conversación sigue ahí.
# - Las respuestas salen de companero_respuestas.gd (frases fijas hasta la 2.2).
# - Telemetría: NUNCA se guarda el texto que escribe la persona; solo cuándo se
#   abre y se cierra, cuántas letras tiene cada mensaje y cuánto tarda en responder.

signal mensaje_agregado(de: String, texto: String)

const MAXIMO_LETRAS := 200
const ESCRIBIENDO_MINIMO := 0.8         # segundos
const ESCRIBIENDO_POR_LETRA := 0.035
const ESCRIBIENDO_MAXIMO := 4.0
const PUNTOS_CADA := 0.4                 # los puntitos cambian así de lento
const COLOR_COMPANERO := Color(0.16, 0.3, 0.4, 0.95)
const COLOR_PERSONA := Color(0.28, 0.28, 0.3, 0.95)

# el hilo completo: [{"de": "companero" o "persona", "texto": ...}]
var mensajes: Array[Dictionary] = []
var esta_abierto := false
var escribiendo := false
# cuánto tarda en "escribir" (las pruebas lo acortan)
var velocidad := 1.0

var panel: Control
var lista: VBoxContainer
var desplazar: ScrollContainer
var campo: LineEdit
var contador: Label
var aviso_escribiendo: Label
var respuestas: Node

var _desde := 0.0                        # cuándo empezó a esperar a la persona (segundos)
var _tiempo_puntos := 0.0
var _puntos := 0


func _ready() -> void:
	add_to_group("chat")
	layer = 8
	respuestas = Node.new()
	respuestas.name = "respuestas"
	respuestas.set_script(load("res://scripts/companero_respuestas.gd"))
	add_child(respuestas)
	_crear_panel()
	# el Compañero avisa cuando la persona presiona E en su vidrio
	await get_tree().process_frame
	var companero := get_tree().get_first_node_in_group("companero")
	if companero:
		companero.hablar.connect(abrir)


func _input(event: InputEvent) -> void:
	if esta_abierto and event.is_action_pressed("quit"):
		cerrar()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# al volver de la pausa, el mouse sigue libre para escribir
	if esta_abierto and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not escribiendo:
		return
	_tiempo_puntos += delta
	if _tiempo_puntos >= PUNTOS_CADA:
		_tiempo_puntos = 0.0
		_puntos = (_puntos + 1) % 3
		aviso_escribiendo.text = "escribiendo" + ".".repeat(_puntos + 1)


func abrir() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	if esta_abierto or get_tree().paused or (jugador and jugador.bloqueado):
		return
	esta_abierto = true
	panel.visible = true
	if jugador:
		jugador.bloqueado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	campo.grab_focus.call_deferred()
	_desde = _ahora()
	_bajar_al_final()
	_registrar("chat", {"abierto": true, "mensajes_en_el_hilo": mensajes.size()})


func cerrar() -> void:
	if not esta_abierto:
		return
	esta_abierto = false
	panel.visible = false
	campo.release_focus()
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador:
		jugador.bloqueado = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_registrar("chat", {"abierto": false, "mensajes_en_el_hilo": mensajes.size()})


# La persona manda un mensaje y el Compañero contesta.
func enviar(texto: String) -> void:
	texto = texto.strip_edges().left(MAXIMO_LETRAS)
	if texto == "" or escribiendo:
		return
	campo.text = ""
	_actualizar_contador("")
	_registrar("mensaje_persona", {"letras": texto.length(), "segundos_para_escribir": snappedf(_ahora() - _desde, 0.1)})
	_agregar("persona", texto)
	var respuesta: Dictionary = await respuestas.responder(texto, mensajes.duplicate())
	await _escribir(respuesta.texto)
	_registrar("mensaje_companero", {"letras": respuesta.texto.length(), "fuente": respuesta.fuente})


# El Compañero escribe un mensaje: primero «escribiendo…» y después el texto.
func _escribir(texto: String) -> void:
	escribiendo = true
	_puntos = 0
	_tiempo_puntos = 0.0
	aviso_escribiendo.text = "escribiendo."
	aviso_escribiendo.visible = true
	_bajar_al_final()
	await get_tree().create_timer(tiempo_escribiendo(texto) * velocidad, false).timeout
	aviso_escribiendo.visible = false
	escribiendo = false
	_agregar("companero", texto)
	_desde = _ahora()


func tiempo_escribiendo(texto: String) -> float:
	return clampf(ESCRIBIENDO_MINIMO + texto.length() * ESCRIBIENDO_POR_LETRA, ESCRIBIENDO_MINIMO, ESCRIBIENDO_MAXIMO)


func _agregar(de: String, texto: String) -> void:
	mensajes.append({"de": de, "texto": texto})
	lista.add_child(_burbuja(de, texto))
	_bajar_al_final()
	mensaje_agregado.emit(de, texto)


func _bajar_al_final() -> void:
	await get_tree().process_frame
	desplazar.scroll_vertical = int(desplazar.get_v_scroll_bar().max_value)


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)


# ------------------------------------------------------------------
# la ventana
# ------------------------------------------------------------------

func _crear_panel() -> void:
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	add_child(panel)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.35)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(fondo)

	# como la pantalla de un celular, a la derecha
	var ventana := PanelContainer.new()
	ventana.anchor_left = 1.0
	ventana.anchor_right = 1.0
	ventana.anchor_top = 0.5
	ventana.anchor_bottom = 0.5
	ventana.offset_left = -460
	ventana.offset_right = -40
	ventana.offset_top = -300
	ventana.offset_bottom = 300
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.08, 0.1, 0.92)
	estilo.set_corner_radius_all(18)
	ventana.add_theme_stylebox_override("panel", estilo)
	panel.add_child(ventana)

	var margen := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 14)
	ventana.add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 10)
	margen.add_child(columna)

	var titulo := Label.new()
	titulo.text = "Compañero"
	titulo.add_theme_font_size_override("font_size", 20)
	columna.add_child(titulo)
	columna.add_child(HSeparator.new())

	desplazar = ScrollContainer.new()
	desplazar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desplazar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(desplazar)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	desplazar.add_child(lista)

	aviso_escribiendo = Label.new()
	aviso_escribiendo.add_theme_font_size_override("font_size", 14)
	aviso_escribiendo.modulate = Color(0.7, 0.85, 0.95)
	aviso_escribiendo.visible = false
	columna.add_child(aviso_escribiendo)

	campo = LineEdit.new()
	campo.placeholder_text = "Escribe un mensaje…"
	campo.max_length = MAXIMO_LETRAS
	campo.custom_minimum_size.y = 40
	campo.text_submitted.connect(enviar)
	campo.text_changed.connect(_actualizar_contador)
	columna.add_child(campo)
	var pie := HBoxContainer.new()
	columna.add_child(pie)
	var ayuda := Label.new()
	ayuda.text = "Enter: enviar · Esc: cerrar"
	ayuda.add_theme_font_size_override("font_size", 12)
	ayuda.modulate = Color(1, 1, 1, 0.6)
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(ayuda)
	contador = Label.new()
	contador.add_theme_font_size_override("font_size", 12)
	contador.modulate = Color(1, 1, 1, 0.6)
	pie.add_child(contador)
	_actualizar_contador("")


func _actualizar_contador(texto: String) -> void:
	contador.text = "%d / %d" % [texto.length(), MAXIMO_LETRAS]


func _burbuja(de: String, texto: String) -> Control:
	var fila := HBoxContainer.new()
	fila.name = "mensaje_%d" % mensajes.size()
	var espacio := Control.new()
	espacio.custom_minimum_size.x = 60
	var globo := PanelContainer.new()
	globo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COLOR_COMPANERO if de == "companero" else COLOR_PERSONA
	estilo.set_corner_radius_all(14)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	globo.add_theme_stylebox_override("panel", estilo)
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if de == "companero" else HORIZONTAL_ALIGNMENT_RIGHT
	globo.add_child(etiqueta)
	# el Compañero a la izquierda, la persona a la derecha
	if de == "companero":
		fila.add_child(globo)
		fila.add_child(espacio)
	else:
		fila.add_child(espacio)
		fila.add_child(globo)
	return fila
