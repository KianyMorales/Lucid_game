extends CanvasLayer

# El chat con el Compañero, como una app de mensajería (tareas 2.1 a 2.4).
#
# - Se abre con "[E] Hablar" al mirar el vidrio donde está el Compañero.
# - El Compañero escribe y la persona elige entre 2 o 3 respuestas escritas por
#   el equipo, con un clic o con las teclas 1, 2 y 3. No hay modelo de lenguaje:
#   las conversaciones están en companero_dialogos.gd y companero_respuestas.gd
#   decide cuál sale cada vez.
# - Después de cada conversación vuelve el menú ("¿Algo más?"): siempre se puede
#   pedir ayuda ("¿Me ayudas?"), seguir hablando o despedirse ("Nada, gracias.").
# - Los mensajes del Compañero van a la izquierda y los de la persona a la derecha.
# - Mientras el Compañero "escribe", se ve «escribiendo…» con puntitos que se
#   mueven despacio; tarda más cuanto más larga es la frase.
# - El personaje no camina, pero el mundo sigue: los pensamientos pueden sonar.
# - Es un solo hilo: al cerrar y volver a abrir, la conversación sigue ahí. Si se
#   cierra a la mitad, al volver siguen las mismas opciones.
# - Esc cierra.
# - Telemetría: qué conversación salió, qué opción se eligió (con su actitud) y
#   cuánto tardó la persona en elegir. Son frases del equipo: nada personal.
#
# Con la IA (16/11/2026): si hay internet y el servidor del Compañero responde
# (servidor/, en Cloudflare; companero_ia.gd habla con él), la persona escribe libre
# en un cuadro (hasta 300 letras, Enter para enviar) y el Compañero responde con
# Claude. El «escribiendo…» dura lo que tarda de verdad.
# - Al abrir, lo pendiente (companero_respuestas.gd: pendientes_para_ia): las
#   frases de la historia van tal cual; lo demás lo dice la IA.
# - Si la persona real podría estar mal, aparece una tarjeta con las líneas de
#   ayuda (recursos_ayuda.gd).
# - Si tarda más de 10 segundos: «Dame un momento...» y se intenta otra vez. Si
#   vuelve a fallar (o no hay servidor), el Compañero sigue con los diálogos
#   escritos de siempre, con opciones.
# - Lo que escribe la persona NO va a la telemetría (solo cuántas letras).
# - La fila: los mensajes que llegan solos (los cortados del Acto II y los de la
#   historia: los golpes, el celular, el momento 2) no interrumpen una
#   conversación. Esperan a que se cierre el chat o a que pasen 20 segundos sin
#   escribir, y llegan en orden, con unos segundos entre uno y otro.

signal mensaje_agregado(de: String, texto: String)
signal cerrado

const SIN_ESCRIBIR_PARA_LA_FILA := 20.0   # segundos sin escribir: llega lo de la fila
const ENTRE_MENSAJES_DE_LA_FILA := 3.0
const LARGO_MAXIMO := 300                 # letras por mensaje de la persona
const UN_MOMENTO := "Dame un momento..."
const AYUDA_IA := "Enter: enviar · Esc: cerrar"
const ESCRIBE_AQUI := "Escríbele al Compañero…"
# la tarjeta de las líneas de ayuda (BORRADOR, 16/11/2026)
const TITULO_AYUDA := "Si estás pasando por un momento difícil, no tienes que pasarlo sin compañía:"
const TARJETA_CADA := 6                   # no se repite antes de 6 mensajes

# - abrir_para_leer(): solo para leer el hilo, sin opciones ni mensajes nuevos.
#   Lo usa la contraseña del celular (puzle_6.gd, botón «Ver el chat»): frente al
#   celular el Compañero ya no está en ningún vidrio, pero las letras que faltaban
#   siguen en los mensajes cortados (11/11/2026).

const ESCRIBIENDO_MINIMO := 0.8         # segundos
const ESCRIBIENDO_POR_LETRA := 0.035
const ESCRIBIENDO_MAXIMO := 4.0
const PUNTOS_CADA := 0.4                 # los puntitos cambian así de lento
const COLOR_COMPANERO := Color(0.16, 0.3, 0.4, 0.95)
const COLOR_PERSONA := Color(0.28, 0.28, 0.3, 0.95)
const AVISO_NUEVO := "Nuevo mensaje del Compañero"
const AYUDA := "Clic o 1, 2, 3: responder · Esc: cerrar"

# el hilo completo: [{"de": "companero" o "persona", "texto": ...}]
var mensajes: Array[Dictionary] = []
var esta_abierto := false
var solo_leer := false                   # abierto con abrir_para_leer()
var escribiendo := false
# cuánto tarda en "escribir" (las pruebas lo acortan)
var velocidad := 1.0
# la conversación en curso ("" = ninguna) y el paso donde está
var conversacion := ""
var paso := ""

var panel: Control
var lista: VBoxContainer
var desplazar: ScrollContainer
var caja_opciones: VBoxContainer
var aviso_escribiendo: Label
var ayuda: Label
var boton_volver: Button
var respuestas: Node

var ia: Node                             # companero_ia.gd
var modo_ia := false                     # la persona escribe libre y responde la IA
var esperando := false                   # esperando la respuesta del servidor
var fila: Array[Dictionary] = []         # los mensajes que esperan a que termine la conversación
var caja_escribir: HBoxContainer
var entrada: LineEdit
var boton_enviar: Button
var partida_id := ""                     # al azar: no dice quién es la persona

var _reloj := 0.0
var _ultima_actividad := 0.0             # cuándo se escribió algo por última vez (en _reloj)
var _proxima_de_la_fila := 0.0
var _ultima_tarjeta := -100              # en qué mensaje salió la última tarjeta de ayuda
var _datos := {}                         # la conversación en curso (companero_dialogos.gd)
var _desde := 0.0                        # desde cuándo están las opciones a la vista (segundos)
var _tiempo_puntos := 0.0
var _puntos := 0
var _cortados_sin_leer: Array[int] = []   # los mensajes cortados que llegaron con el chat cerrado


func _ready() -> void:
	add_to_group("chat")
	layer = 8
	respuestas = Node.new()
	respuestas.name = "respuestas"
	respuestas.set_script(load("res://scripts/companero_respuestas.gd"))
	add_child(respuestas)
	ia = Node.new()
	ia.name = "ia"
	ia.set_script(load("res://scripts/companero_ia.gd"))
	add_child(ia)
	ia.evento.connect(_al_evento_de_la_ia)
	partida_id = "%08x%08x" % [randi(), randi()]
	_crear_panel()
	# el Compañero avisa cuando la persona presiona E en su vidrio
	await get_tree().process_frame
	var companero := get_tree().get_first_node_in_group("companero")
	if companero:
		companero.hablar.connect(abrir)


func _input(event: InputEvent) -> void:
	if not esta_abierto:
		return
	if event.is_action_pressed("quit"):
		cerrar()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and not solo_leer and not modo_ia:
		var numero: int = event.keycode - KEY_1
		if numero >= 0 and numero < caja_opciones.get_child_count():
			elegir(numero)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_reloj += delta
	# al volver de la pausa, el mouse sigue libre para elegir
	if esta_abierto and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_atender_la_fila()
	if not escribiendo and not esperando:
		return
	_tiempo_puntos += delta
	if _tiempo_puntos >= PUNTOS_CADA:
		_tiempo_puntos = 0.0
		_puntos = (_puntos + 1) % 3
		aviso_escribiendo.text = "escribiendo" + ".".repeat(_puntos + 1)


# ¿Se le puede escribir ahora sin interrumpir? (los mensajes que llegan solos y el
# aviso de ayuda lo usan). Nada abierto: el chat, el plano, el teclado, las cartas
# o el inventario bloquean al personaje. Sin pausa, fuera del recuerdo y de la
# niebla de las voces. Con «del_todo», además sin un pensamiento sonando ni otro
# aviso en pantalla (si se espera demasiado, quien llama lo pide sin eso).
# Con «chat_cuenta» en false (los mensajes cortados), el chat abierto no
# impide: el mensaje espera en la fila hasta que termine la conversación.
func persona_libre(del_todo := true, chat_cuenta := true) -> bool:
	if get_tree().paused:
		return false
	if esta_abierto:
		if chat_cuenta or solo_leer:
			return false
	else:
		var jugador := get_tree().get_first_node_in_group("jugador")
		if jugador == null or jugador.bloqueado:
			return false
	var recuerdo := get_tree().get_first_node_in_group("recuerdo")
	if recuerdo and recuerdo.get("activo"):
		return false
	var estado := get_node_or_null("/root/GameState")
	if estado and estado.niebla_activa():
		return false
	if not del_todo or esta_abierto:
		return true
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos and pensamientos.sonando() > 0:
		return false
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	return interfaz == null or interfaz.aviso.modulate.a < 0.05


func abrir() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	if esta_abierto or get_tree().paused or (jugador and jugador.bloqueado):
		return
	esta_abierto = true
	panel.visible = true
	if jugador:
		jugador.bloqueado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_desde = _ahora()
	_ultima_actividad = _reloj
	_bajar_al_final()
	_registrar("chat", {"abierto": true, "mensajes_en_el_hilo": mensajes.size()})
	if not _cortados_sin_leer.is_empty():
		_registrar("mensajes_cortados_leidos", {"numeros": _cortados_sin_leer.duplicate()})
		_cortados_sin_leer.clear()
	# con el servidor encendido, la persona escribe libre (y se vuelve a
	# preguntar si sigue encendido, para la próxima vez)
	modo_ia = ia.disponible
	ia.comprobar()
	_poner_modo()
	if modo_ia:
		_abrir_con_ia()
		return
	# si no hay una conversación a medias, empieza la que toca. Si quedó el menú
	# esperando y ahora hay algo que decir (un recuerdo, la niebla...), eso va primero.
	var toca: String = respuestas.siguiente()
	if not escribiendo and (conversacion == "" or (conversacion == "menu" and toca != "menu")):
		_mostrar_opciones([])
		empezar(toca)


# Solo para leer lo que ya se escribió: encima de lo que esté abierto (la
# contraseña del celular), sin opciones y sin empezar ninguna conversación. No
# toca al personaje: quien lo abrió ya lo tiene quieto.
func abrir_para_leer() -> void:
	if esta_abierto:
		return
	esta_abierto = true
	solo_leer = true
	layer = 9                                # encima de la contraseña (8)
	caja_opciones.visible = false
	caja_escribir.visible = false
	ayuda.text = "Esc: volver"
	boton_volver.visible = true
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_bajar_al_final()
	_registrar("chat_leido", {"mensajes_en_el_hilo": mensajes.size()})


func cerrar() -> void:
	if not esta_abierto:
		return
	esta_abierto = false
	panel.visible = false
	entrada.release_focus()
	if solo_leer:
		solo_leer = false
		layer = 8
		_poner_modo()
		boton_volver.visible = false
		cerrado.emit()
		return
	cerrado.emit()
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador:
		jugador.bloqueado = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_registrar("chat", {"abierto": false, "mensajes_en_el_hilo": mensajes.size()})


func empezar(id: String) -> void:
	respuestas.empezar(id)
	_datos = respuestas.conversacion(id)
	if _datos.is_empty():
		return
	conversacion = _datos.get("nombre", id)
	_registrar("conversacion", {"id": conversacion, "acto": _acto()})
	_ir_a("inicio")


# La persona elige la opción número "numero" (0, 1 o 2).
func elegir(numero: int) -> void:
	if _datos.is_empty():
		return
	var opciones: Array = _datos.pasos[paso].get("opciones", [])
	if escribiendo or numero < 0 or numero >= opciones.size():
		return
	var opcion: Dictionary = opciones[numero]
	_registrar("opcion_elegida", {"conversacion": conversacion, "paso": paso, "opcion": numero,
			"actitud": opcion.actitud, "segundos_para_elegir": snappedf(_ahora() - _desde, 0.1)})
	respuestas.anotar(opcion)
	_ultima_actividad = _reloj
	_mostrar_opciones([])
	_agregar("persona", opcion.texto)
	if opcion.has("empieza"):
		empezar(opcion.empieza)
	else:
		_ir_a(opcion.va)


# El Compañero dice las frases de ese paso y después aparecen las opciones.
# Sin opciones, la conversación termina y vuelve el menú ("¿Algo más?"), salvo
# que la persona se haya despedido ("fin").
func _ir_a(siguiente: String) -> void:
	paso = siguiente
	var datos: Dictionary = _datos.pasos[paso]
	for frase: String in datos.dice:
		await _escribir(frase)
	var opciones: Array = datos.get("opciones", [])
	_mostrar_opciones(opciones)
	if opciones.is_empty():
		conversacion = ""
		if not datos.get("fin", false):
			empezar("menu_mas")


# El Compañero escribe un mensaje: primero «escribiendo…» y después el texto.
func _escribir(texto: String) -> void:
	# uno a la vez: si ya está escribiendo otro, espera su turno
	while escribiendo:
		await get_tree().process_frame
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


# Un mensaje suelto del Compañero, fuera de una conversación (por ejemplo, después
# de los golpes en la puerta, golpes.gd). Llega aunque el chat esté cerrado: un
# aviso dice que hay un mensaje nuevo. Con una conversación abierta, espera en la fila.
func recibir(texto: String) -> void:
	if _en_conversacion():
		fila.append({"texto": texto})
		return
	await _recibir_ya(texto)


func _recibir_ya(texto: String) -> void:
	await _escribir(texto)
	_registrar("mensaje_companero", {"texto": texto, "chat_abierto": esta_abierto, "acto": _acto()})
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz and not esta_abierto:
		interfaz.avisar(AVISO_NUEVO)


# Un mensaje cortado del Acto II (mensajes_cortados.gd, tarea 3.2). Llega aunque el
# chat esté cerrado. El «escribiendo…» se corta y vuelve, como una señal que falla,
# y la burbuja tiene un borde de estática. de_golpe: sin espera (al empezar el Acto III).
func recibir_cortado(texto: String, numero: int, de_golpe := false) -> void:
	if _en_conversacion():
		fila.append({"texto": texto, "numero": numero, "de_golpe": de_golpe})
		return
	await _recibir_cortado_ya(texto, numero, de_golpe)


func _recibir_cortado_ya(texto: String, numero: int, de_golpe: bool) -> void:
	while escribiendo:
		await get_tree().process_frame
	if not de_golpe:
		escribiendo = true
		for tramo in [0.9, -0.7, 0.6, -0.5, 0.8]:   # positivo: se ve; negativo: se corta
			aviso_escribiendo.text = "escribiendo..."
			aviso_escribiendo.visible = tramo > 0.0
			await get_tree().create_timer(absf(tramo) * velocidad, false).timeout
		aviso_escribiendo.visible = false
		escribiendo = false
	poner_cortado(texto, numero)
	mensaje_agregado.emit("companero", texto)
	if not esta_abierto:
		_cortados_sin_leer.append(numero)
	_registrar("mensaje_cortado", {"numero": numero, "chat_abierto": esta_abierto, "acto": _acto()})


# Pone un mensaje cortado en el hilo (también al continuar una partida guardada,
# para que se puedan volver a leer: son las pistas del celular).
func poner_cortado(texto: String, numero: int) -> void:
	mensajes.append({"de": "companero", "texto": texto, "cortado": numero})
	lista.add_child(_burbuja("companero", texto, true))
	_bajar_al_final()


# ------------------------------------------------------------------
# la fila
# ------------------------------------------------------------------

# ¿Hay una conversación con el Compañero en este momento?
func _en_conversacion() -> bool:
	return esta_abierto and not solo_leer


func _atender_la_fila() -> void:
	if fila.is_empty() or _reloj < _proxima_de_la_fila or escribiendo or esperando:
		return
	if esta_abierto and (solo_leer or _reloj - _ultima_actividad < SIN_ESCRIBIR_PARA_LA_FILA):
		return
	var item: Dictionary = fila.pop_front()
	_proxima_de_la_fila = _reloj + ENTRE_MENSAJES_DE_LA_FILA
	if item.has("numero"):
		_recibir_cortado_ya(item.texto, item.numero, item.de_golpe)
	else:
		_recibir_ya(item.texto)


# ------------------------------------------------------------------
# con la IA
# ------------------------------------------------------------------

func _poner_modo() -> void:
	caja_escribir.visible = modo_ia and not solo_leer
	caja_opciones.visible = not modo_ia and not solo_leer
	if not solo_leer:
		ayuda.text = AYUDA_IA if modo_ia else AYUDA


# Al abrir con la IA: una conversación escrita a medias se deja; lo pendiente
# va primero (las frases de la historia tal cual; lo demás, la IA).
func _abrir_con_ia() -> void:
	if conversacion != "":
		conversacion = ""
		_datos = {}
		_mostrar_opciones([])
	entrada.grab_focus()
	if escribiendo or esperando:
		return
	var ideas: Array[Dictionary] = []
	for pendiente: Dictionary in respuestas.pendientes_para_ia():
		if pendiente.has("exacta"):
			respuestas.marcar_dicho(pendiente.id)
			await _escribir(pendiente.exacta)
		else:
			ideas.append(pendiente)
	if ideas.is_empty() or not modo_ia:
		return
	if await _pedir("", ideas, _conversacion_para_ia()) == "ok":
		for pendiente: Dictionary in ideas:
			respuestas.marcar_dicho(pendiente.id)


# La persona envía lo que escribió.
func enviar() -> void:
	if not modo_ia or esperando or escribiendo or solo_leer:
		return
	var texto := entrada.text.strip_edges().left(LARGO_MAXIMO)
	if texto == "":
		return
	entrada.text = ""
	var conversacion_antes := _conversacion_para_ia()
	_agregar("persona", texto)
	_ultima_actividad = _reloj
	_registrar("mensaje_persona", {"letras": texto.length(), "acto": _acto()})   # nunca el texto
	var inicio := _ahora()
	var resultado := await _pedir(texto, [], conversacion_antes)
	respuestas.persona_escribio()   # después: el servidor tenía que saber que era la primera respuesta
	_registrar("respuesta_companero", {"ok": resultado == "ok", "segundos": snappedf(_ahora() - inicio, 0.1)})


# Le pide al servidor que responda. Si tarda demasiado, «Dame un momento...» y
# otra vez; si vuelve a fallar, los diálogos de siempre.
func _pedir(mensaje: String, ideas: Array[Dictionary], conversacion_antes: Array) -> String:
	esperando = true
	_puntos = 0
	_tiempo_puntos = 0.0
	aviso_escribiendo.text = "escribiendo."
	aviso_escribiendo.visible = true
	_bajar_al_final()
	var estado: Dictionary = respuestas.estado_para_ia()
	estado["pendientes"] = ideas.map(func(pendiente): return {"idea": pendiente.idea})
	var datos := {"partida": partida_id, "mensaje": mensaje, "conversacion": conversacion_antes, "estado": estado}
	var resultado: String = await ia.hablar(datos)
	if resultado == "tarde":
		_agregar("companero", UN_MOMENTO)
		resultado = await ia.hablar(datos)
	esperando = false
	if not escribiendo:
		aviso_escribiendo.visible = false
	if resultado != "ok":
		_pasar_a_los_dialogos()
	return resultado


func _al_evento_de_la_ia(dato: Dictionary) -> void:
	_ultima_actividad = _reloj
	match str(dato.get("tipo", "")):
		"mensaje":
			var texto := str(dato.get("texto", "")).strip_edges()
			if texto != "":
				_agregar("companero", texto)
		"riesgo":
			mostrar_lineas_de_ayuda()
		"pista":
			respuestas.pista_dada(int(dato.get("nivel", 0)))
		"marca":
			respuestas.recordar(str(dato.get("marca", "")))


# Sin servidor (o si falló): el Compañero sigue con los diálogos escritos.
func _pasar_a_los_dialogos() -> void:
	if not modo_ia:
		return
	modo_ia = false
	_poner_modo()
	_registrar("companero_sin_ia", {"acto": _acto()})
	if esta_abierto and not solo_leer and conversacion == "":
		empezar(respuestas.siguiente())


# El hilo para el servidor: sin los mensajes cortados (no se completan) ni las
# tarjetas de ayuda.
func _conversacion_para_ia() -> Array:
	var lista: Array = []
	for mensaje: Dictionary in mensajes:
		if mensaje.de in ["companero", "persona"] and not mensaje.has("cortado"):
			lista.append({"de": mensaje.de, "texto": mensaje.texto})
	return lista


# La tarjeta con las líneas de ayuda (recursos_ayuda.gd), en el hilo.
func mostrar_lineas_de_ayuda() -> void:
	if mensajes.size() - _ultima_tarjeta < TARJETA_CADA:
		return
	_ultima_tarjeta = mensajes.size()
	var lineas: Array = []
	for linea: Dictionary in RecursosAyuda.LINEAS:
		lineas.append("%s: %s\n%s" % [linea.nombre, linea.numero, linea.detalle])
	var texto := TITULO_AYUDA + "\n\n" + "\n\n".join(lineas)
	mensajes.append({"de": "ayuda", "texto": texto})
	lista.add_child(_tarjeta(texto))
	_bajar_al_final()
	_registrar("lineas_de_ayuda_mostradas", {"acto": _acto()})


func tiempo_escribiendo(texto: String) -> float:
	return clampf(ESCRIBIENDO_MINIMO + texto.length() * ESCRIBIENDO_POR_LETRA, ESCRIBIENDO_MINIMO, ESCRIBIENDO_MAXIMO)


func _mostrar_opciones(opciones: Array) -> void:
	for boton in caja_opciones.get_children():
		caja_opciones.remove_child(boton)
		boton.queue_free()
	for i in opciones.size():
		var boton := Button.new()
		boton.name = "opcion_%d" % (i + 1)
		boton.text = "%d. %s" % [i + 1, opciones[i].texto]
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.custom_minimum_size.y = 40
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(elegir.bind(i))
		caja_opciones.add_child(boton)
	_desde = _ahora()
	_bajar_al_final()


func _agregar(de: String, texto: String) -> void:
	mensajes.append({"de": de, "texto": texto})
	lista.add_child(_burbuja(de, texto))
	_bajar_al_final()
	mensaje_agregado.emit(de, texto)


func _bajar_al_final() -> void:
	await get_tree().process_frame
	desplazar.scroll_vertical = int(desplazar.get_v_scroll_bar().max_value)


func _acto() -> int:
	var estado := get_node_or_null("/root/GameState")
	return estado.acto if estado else 1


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

	# las respuestas para elegir
	caja_opciones = VBoxContainer.new()
	caja_opciones.add_theme_constant_override("separation", 6)
	columna.add_child(caja_opciones)
	# para escribir libre (con la IA)
	caja_escribir = HBoxContainer.new()
	caja_escribir.add_theme_constant_override("separation", 6)
	caja_escribir.visible = false
	columna.add_child(caja_escribir)
	entrada = LineEdit.new()
	entrada.max_length = LARGO_MAXIMO
	entrada.placeholder_text = ESCRIBE_AQUI
	entrada.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entrada.custom_minimum_size.y = 40
	entrada.text_submitted.connect(func(_texto): enviar())
	entrada.text_changed.connect(func(_texto): _ultima_actividad = _reloj)
	caja_escribir.add_child(entrada)
	boton_enviar = Button.new()
	boton_enviar.text = "Enviar"
	boton_enviar.custom_minimum_size = Vector2(80, 40)
	boton_enviar.focus_mode = Control.FOCUS_NONE
	boton_enviar.pressed.connect(enviar)
	caja_escribir.add_child(boton_enviar)
	boton_volver = Button.new()
	boton_volver.text = "Volver"
	boton_volver.custom_minimum_size.y = 40
	boton_volver.focus_mode = Control.FOCUS_NONE
	boton_volver.visible = false             # solo al abrirlo para leer
	boton_volver.pressed.connect(cerrar)
	columna.add_child(boton_volver)
	ayuda = Label.new()
	ayuda.text = AYUDA
	ayuda.add_theme_font_size_override("font_size", 12)
	ayuda.modulate = Color(1, 1, 1, 0.6)
	columna.add_child(ayuda)


func _tarjeta(texto: String) -> Control:
	var globo := PanelContainer.new()
	globo.name = "ayuda_%d" % mensajes.size()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.93, 0.93, 0.9, 0.97)
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(12)
	globo.add_theme_stylebox_override("panel", estilo)
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12))
	globo.add_child(etiqueta)
	return globo


func _burbuja(de: String, texto: String, cortado := false) -> Control:
	var fila := HBoxContainer.new()
	fila.name = "mensaje_%d" % mensajes.size()
	var espacio := Control.new()
	espacio.custom_minimum_size.x = 60
	var globo := PanelContainer.new()
	globo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COLOR_COMPANERO if de == "companero" else COLOR_PERSONA
	if cortado:
		# borde de estática: punteado, como una señal que llega a medias (sin parpadear)
		estilo.border_color = Color(0.7, 0.85, 0.95, 0.55)
		estilo.set_border_width_all(2)
		estilo.bg_color = COLOR_COMPANERO.darkened(0.25)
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
