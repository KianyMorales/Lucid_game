extends SceneTree

# Prueba automática del chat con el Compañero (tarea 2.1):
#   godot --headless --path . --script res://herramientas/prueba_chat.gd

const CARPETA_TELEMETRIA := "user://prueba_chat"
const OESTE := 90.0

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
	chat.velocidad = 0.2
	companero = escena.get_node("companero")
	jugador = escena.get_node("jugador")
	await _cuadros(5)

	print("Abrir con [E] Hablar")
	# frente al espejo del pasillo
	companero.ir_a(escena.get_node("superficies/espejo_pasillo"))
	jugador.global_position = Vector3(6.75 - 7.0, 0.05, 6.0 - 9.3)
	jugador.rotation_degrees = Vector3(0, OESTE, 0)
	jugador.get_node("camara_pivot").rotation_degrees.x = 0
	await _segundos(1.0)
	comprobar(jugador.get_node("hud/pista").text == "[E] Hablar", "al mirar su vidrio dice \"[E] Hablar\"")
	await _tecla("interact")
	comprobar(chat.esta_abierto and chat.panel.visible, "con E se abre el chat")
	comprobar(jugador.bloqueado and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "el personaje no camina y aparece el mouse")
	comprobar(chat.campo.max_length == 200, "se escriben hasta 200 letras")

	print("Mandar un mensaje")
	estado.resolver_puzle("puerta_codigo", "companero")
	chat.enviar("   ")
	comprobar(chat.mensajes.is_empty(), "un mensaje vacío no se manda")
	chat.campo.text = "hola"
	chat.campo.text_submitted.emit("hola")
	await _cuadros(2)
	comprobar(chat.mensajes.size() == 1 and chat.mensajes[0].de == "persona", "el mensaje de la persona aparece")
	comprobar(chat.campo.text == "", "el campo queda vacío")
	comprobar(chat.escribiendo and chat.aviso_escribiendo.visible and chat.aviso_escribiendo.text.begins_with("escribiendo"), "el Compañero está «escribiendo…»")
	var fila_persona: HBoxContainer = chat.lista.get_child(0)
	comprobar(fila_persona.get_child(1) is PanelContainer, "la persona va a la derecha")
	await _hasta(func(): return not chat.escribiendo, 3.0)
	comprobar(chat.mensajes.size() == 2 and chat.mensajes[1].de == "companero", "el Compañero contesta")
	comprobar(chat.mensajes[1].texto == "Viste los números. Sabía que podías.", "recuerda el puzle resuelto: \"%s\"" % chat.mensajes[1].texto)
	var fila_companero: HBoxContainer = chat.lista.get_child(1)
	comprobar(fila_companero.get_child(0) is PanelContainer, "el Compañero va a la izquierda")
	chat.enviar("¿sigues ahí?")
	await _hasta(func(): return not chat.escribiendo, 3.0)
	comprobar(chat.mensajes[3].texto in chat.respuestas.FRASES_CALIDAS, "después, una frase cálida: \"%s\"" % chat.mensajes[3].texto)
	comprobar(chat.tiempo_escribiendo("Hola.") < chat.tiempo_escribiendo("Una respuesta bastante más larga que la otra."), "tarda más en escribir una respuesta más larga")
	comprobar(chat.tiempo_escribiendo("x".repeat(500)) <= chat.ESCRIBIENDO_MAXIMO, "pero nunca más de %d s" % chat.ESCRIBIENDO_MAXIMO)

	print("Cerrar y volver a abrir: un solo hilo")
	await _tecla("quit")
	comprobar(not chat.esta_abierto and not jugador.bloqueado, "Esc cierra el chat")
	comprobar(not paused, "y no abre la pausa")
	await _cuadros(3)
	chat.abrir()
	comprobar(chat.mensajes.size() == 4 and chat.lista.get_child_count() == 4, "la conversación sigue ahí")
	chat.cerrar()

	print("Solo en el vidrio donde está")
	var otro: Node3D = escena.get_node("superficies/espejo_bano")
	comprobar(otro.cristal.texto_pista == "", "los otros vidrios no dicen \"[E] Hablar\"")
	companero.ocultar()
	comprobar(escena.get_node("superficies/espejo_pasillo").cristal.texto_pista == "", "si se va, deja de decirlo")

	print("Telemetría: sin el texto")
	var contenido := FileAccess.get_file_as_string(telemetria.ruta)
	comprobar(not contenido.contains("hola") and not contenido.contains("sigues"), "el texto de la persona no se guarda")
	var eventos: Array = JSON.parse_string(contenido).eventos
	var de_la_persona: Array = eventos.filter(func(e): return e.evento == "mensaje_persona")
	comprobar(de_la_persona.size() == 2 and de_la_persona[0].datos.letras == 4, "se guarda cuántas letras tiene cada mensaje")
	comprobar(de_la_persona[0].datos.has("segundos_para_escribir"), "y cuánto tardó en escribir")
	var del_companero: Array = eventos.filter(func(e): return e.evento == "mensaje_companero")
	comprobar(del_companero.size() == 2 and del_companero[0].datos.fuente == "recuerdo", "y de dónde salió la respuesta")
	var aperturas: Array = eventos.filter(func(e): return e.evento == "chat")
	comprobar(aperturas.size() == 4, "cuándo se abre y se cierra (%d)" % aperturas.size())

	_terminar()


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
