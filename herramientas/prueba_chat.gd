extends SceneTree

# Prueba automática del chat con opciones y de las conversaciones del Compañero:
#   godot --headless --path . --script res://herramientas/prueba_chat.gd

const CARPETA_TELEMETRIA := "user://prueba_chat"
const OESTE := 90.0
# palabras que marcarían género en lo que dice el personaje o el Compañero
const CON_GENERO := ["solo", "sola", "listo", "lista", "cansado", "cansada", "seguro", "segura",
		"perdido", "perdida", "tranquilo", "tranquila", "asustado", "asustada", "juntos", "juntas",
		"bienvenido", "bienvenida", "contento", "contenta", "solito", "solita"]

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var telemetria: Node
var chat: CanvasLayer
var companero: Node3D
var jugador: CharacterBody3D


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	telemetria = root.get_node("Telemetria")
	telemetria.activa = true
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.iniciar()
	escena.get_node("pensamientos").ambiente_activo = false
	chat = escena.get_node("chat")
	chat.velocidad = 0.05
	companero = escena.get_node("companero")
	jugador = escena.get_node("jugador")
	await _cuadros(5)

	_revisar_textos()

	print("Abrir con [E] Hablar")
	companero.ir_a(escena.get_node("superficies/espejo_pasillo"))
	jugador.global_position = Vector3(6.75 - 7.0, 0.05, 6.0 - 9.3)
	jugador.rotation_degrees = Vector3(0, OESTE, 0)
	jugador.get_node("camara_pivot").rotation_degrees.x = 0
	await _segundos(1.0)
	comprobar(jugador.get_node("hud/pista").text == "[E] Hablar", "al mirar su vidrio dice \"[E] Hablar\"")
	await _tecla("interact")
	comprobar(chat.esta_abierto and chat.panel.visible, "con E se abre el chat")
	comprobar(jugador.bloqueado and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "el personaje no camina y aparece el mouse")
	comprobar(chat.escribiendo and chat.aviso_escribiendo.text.begins_with("escribiendo"), "el Compañero está «escribiendo…»")
	comprobar(chat.conversacion == "a1_inicio", "lo primero del Acto I es su saludo")
	await _hasta(func(): return chat.caja_opciones.get_child_count() > 0, 3.0)
	comprobar(chat.mensajes.size() == 1 and chat.mensajes[0].texto == "¿Puedes verme?", "el Compañero escribe, como en la historia: \"¿Puedes verme?\"")
	comprobar(chat.caja_opciones.get_child_count() == 3, "aparecen 3 respuestas para elegir")
	comprobar((chat.lista.get_child(0) as HBoxContainer).get_child(0) is PanelContainer, "el Compañero va a la izquierda")

	print("Elegir con el mouse y con las teclas")
	chat.caja_opciones.get_child(1).pressed.emit()   # "¿Quién eres?"
	await _cuadros(2)
	comprobar(chat.mensajes[-1].de == "persona" and chat.mensajes[-1].texto == "¿Quién eres?", "la respuesta elegida aparece como mensaje del personaje")
	comprobar((chat.lista.get_child(1) as HBoxContainer).get_child(1) is PanelContainer, "el personaje va a la derecha")
	comprobar(chat.caja_opciones.get_child_count() == 0, "mientras el Compañero escribe no hay opciones")
	await _hasta(func(): return chat.caja_opciones.get_child_count() > 0, 3.0)
	comprobar(chat.mensajes[-1].texto == "Alguien que se quedó cerca.", "el Compañero sigue la conversación")
	await _tecla_numero(KEY_2)   # "No te conozco."
	await _hasta(func(): return not chat.escribiendo and chat.conversacion == "", 3.0)
	comprobar(chat.mensajes[-2].texto == "No te conozco." and chat.mensajes[-1].texto == "Está bien. No hace falta todavía.", "la tecla 2 elige la segunda respuesta")
	comprobar(chat.conversacion == "" and chat.caja_opciones.get_child_count() == 0, "la conversación termina")

	print("Cerrar y volver a abrir: un solo hilo")
	await _tecla("quit")
	comprobar(not chat.esta_abierto and not jugador.bloqueado and not paused, "Esc cierra el chat sin abrir la pausa")
	var antes: int = chat.mensajes.size()
	chat.abrir()
	await _hasta(func(): return chat.caja_opciones.get_child_count() > 0, 3.0)
	comprobar(chat.mensajes.size() > antes and chat.lista.get_child_count() == chat.mensajes.size(), "la conversación anterior sigue ahí")
	comprobar(chat.conversacion == "pista:puerta_codigo", "y sale la siguiente: \"¿Necesitas algo?\"")
	chat.cerrar()
	chat.abrir()
	comprobar(chat.conversacion == "pista:puerta_codigo" and chat.caja_opciones.get_child_count() == 2, "si se cierra a la mitad, al volver siguen las mismas opciones")
	chat.elegir(0)   # "¿Me ayudas?"
	await _hasta(func(): return chat.conversacion == "", 3.0)
	comprobar(chat.mensajes[-1].texto == "Mira lo que ya está frente a ti.", "con \"¿Me ayudas?\" da la pista de la historia")
	chat.cerrar()

	print("Qué conversación sale cada vez")
	estado.resolver_puzle("puerta_codigo", "voces_ayudan")   # recuerdo y niebla
	comprobar(chat.respuestas.siguiente() == "recuerdo_puzle:puerta_codigo", "primero, el recuerdo del puzle resuelto")
	await _conversar(0)
	comprobar(chat.mensajes.any(func(m): return m.texto == "Abriste la puerta. No importa cómo: abriste."), "con la frase del camino que siguió")
	comprobar(chat.respuestas.siguiente() == "niebla", "después de seguir a las voces, la de la niebla")
	await _conversar(1)
	comprobar(chat.respuestas.siguiente() == "a1_ventana", "luego siguen las del acto")
	estado.marcar("recuerdo_ultima_salida")
	comprobar(chat.respuestas.siguiente() == "recuerdo", "después del recuerdo del comedor, una vez")
	await _conversar(0)
	estado.empezar_acto(2)
	comprobar(chat.respuestas.siguiente() == "a2_inicio", "al empezar el Acto II, su saludo")
	for i in 10:
		await _conversar(0)
	comprobar(chat.respuestas.siguiente() == "despedida", "si ya no quedan, una despedida corta")
	var despedida: Dictionary = chat.respuestas.conversacion("despedida")
	comprobar(despedida.pasos.inicio.opciones[0].texto == "¿Me ayudas?" and despedida.pasos.ayuda.dice[0] == "Cuéntalos conmigo.", "que ofrece la pista del puzle que falta")
	await _conversar(0)
	comprobar(chat.respuestas.siguiente() == "despedida", "y se puede repetir")
	estado.empezar_acto(3)
	await _conversar(0)
	comprobar(chat.respuestas.siguiente() == "pista:dos_capas", "el Acto III ofrece su propia pista")

	print("Telemetría")
	var contenido := FileAccess.get_file_as_string(telemetria.ruta)
	var eventos: Array = JSON.parse_string(contenido).eventos
	var elegidas: Array = eventos.filter(func(e): return e.evento == "opcion_elegida")
	comprobar(elegidas.size() >= 5, "se anota cada opción elegida (%d)" % elegidas.size())
	var primera: Dictionary = elegidas[0].datos
	comprobar(primera.conversacion == "a1_inicio" and primera.opcion == 1 and primera.actitud == "duda", "con la conversación, la opción y su actitud")
	comprobar(primera.has("segundos_para_elegir"), "y cuánto tardó en elegir")
	var conversaciones: Array = eventos.filter(func(e): return e.evento == "conversacion")
	comprobar(conversaciones.size() >= 5 and conversaciones[0].datos.id == "a1_inicio", "se anota qué conversación salió")
	comprobar(eventos.filter(func(e): return e.evento == "chat").size() >= 4, "y cuándo se abre y se cierra el chat")

	_terminar()


# Revisa todas las conversaciones: que no falten pasos, que tengan 2 o 3
# opciones, que cada acto tenga su saludo y que nada marque género.
func _revisar_textos() -> void:
	print("Las conversaciones (companero_dialogos.gd)")
	var todas: Dictionary = CompaneroDialogos.CONVERSACIONES.duplicate()
	todas["despedida"] = CompaneroDialogos.despedida("Cuéntalos conmigo.")
	for puzle: String in CompaneroDialogos.PISTAS:
		todas["pista:" + puzle] = CompaneroDialogos.de_pista(CompaneroDialogos.PISTAS[puzle])
	todas["recuerdo_puzle"] = CompaneroDialogos.de_recuerdo("Viste los números. Sabía que podías.")
	var problemas: Array = []
	var frases: Array = []
	for id: String in todas:
		var pasos: Dictionary = todas[id].pasos
		if not pasos.has("inicio"):
			problemas.append("%s no tiene inicio" % id)
		var alcanzados := {"inicio": true}
		for nombre: String in pasos:
			frases.append_array(pasos[nombre].dice)
			var opciones: Array = pasos[nombre].get("opciones", [])
			if not opciones.is_empty() and (opciones.size() < 2 or opciones.size() > 3):
				problemas.append("%s/%s tiene %d opciones" % [id, nombre, opciones.size()])
			for opcion: Dictionary in opciones:
				frases.append(opcion.texto)
				alcanzados[opcion.va] = true
				if not pasos.has(opcion.va):
					problemas.append("%s/%s va a un paso que no existe: %s" % [id, nombre, opcion.va])
				if not opcion.actitud in ["acerca", "duda", "aleja"]:
					problemas.append("%s/%s: actitud desconocida" % [id, nombre])
		for nombre: String in pasos:
			if not alcanzados.has(nombre):
				problemas.append("%s/%s no se alcanza nunca" % [id, nombre])
	comprobar(problemas.is_empty(), "todos los pasos existen, se alcanzan y tienen 2 o 3 opciones %s" % [problemas])
	for acto in [1, 2, 3]:
		var saludo: Array = todas.values().filter(func(c): return c.acto == acto and c.momento == "inicio_acto")
		comprobar(saludo.size() == 1, "el Acto %d tiene su saludo" % acto)
	var con_genero: Array = []
	for frase: String in frases:
		if frase in CompaneroDialogos.DE_LA_HISTORIA:
			continue   # tal cual de la historia
		for palabra: String in frase.to_lower().replace(".", " ").replace(",", " ").replace("?", " ").replace("¿", " ").split(" "):
			if palabra in CON_GENERO:
				con_genero.append(frase)
	comprobar(con_genero.is_empty(), "ninguna frase marca género %s" % [con_genero])
	var faltan: Array = CompaneroDialogos.DE_LA_HISTORIA.filter(func(f): return not f in frases)
	comprobar(faltan.is_empty(), "están todas las frases de la historia %s" % [faltan])
	comprobar(CompaneroDialogos.PISTAS.size() == 6, "hay una pista por cada puzle")


# Abre el chat, elige la opción "numero" en cada paso hasta que termina y lo cierra.
func _conversar(numero: int) -> void:
	chat.abrir()
	while true:
		await _hasta(func(): return not chat.escribiendo and (chat.caja_opciones.get_child_count() > 0 or chat.conversacion == ""), 5.0)
		if chat.conversacion == "":
			break
		chat.elegir(mini(numero, chat.caja_opciones.get_child_count() - 1))
		await _cuadros(1)
	chat.cerrar()


func _tecla(accion: String) -> void:
	var tecla := InputEventAction.new()
	tecla.action = accion
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await _cuadros(2)
	var soltar := InputEventAction.new()
	soltar.action = accion
	Input.parse_input_event(soltar)
	await _cuadros(2)


func _tecla_numero(tecla: Key) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.pressed = true
	Input.parse_input_event(evento)
	await _cuadros(2)


func _hasta(condicion: Callable, maximo: float) -> void:
	var fin := Time.get_ticks_msec() + int(maximo * 1000)
	while not condicion.call() and Time.get_ticks_msec() < fin:
		await process_frame


func _segundos(s: float) -> void:
	var fin := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fin:
		await process_frame


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _terminar() -> void:
	telemetria.activa = false
	telemetria.id = ""
	for archivo in DirAccess.get_files_at(CARPETA_TELEMETRIA):
		DirAccess.remove_absolute(CARPETA_TELEMETRIA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA_TELEMETRIA)
	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)
