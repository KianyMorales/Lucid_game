extends SceneTree

# Prueba automática de los mensajes cortados del Acto II (tarea 3.2):
#   godot --headless --path . --script res://herramientas/prueba_mensajes_cortados.gd

const CARPETA_TELEMETRIA := "user://prueba_mensajes_cortados"

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var telemetria: Node
var chat: CanvasLayer
var cortados: Node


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
	cortados = escena.get_node("mensajes_cortados")
	await _cuadros(5)

	print("Los cinco mensajes")
	var mensajes: Array = cortados.MENSAJES
	comprobar(mensajes == ["Ya _asi llego", "Sigo aquí, _spérame", "Mi_a la ventana", "Te bus_o desde hace días", "_quí estoy"], "son los de la historia, tal cual")
	var letras := ""
	var completos: Array = []
	for i in mensajes.size():
		var letra: String = cortados.letra_que_falta(i + 1)
		letras += letra
		completos.append(mensajes[i].replace("_", letra.to_lower()))
	comprobar(letras == "CERCA", "las letras que faltan, en orden, forman CERCA")
	comprobar(completos == ["Ya casi llego", "Sigo aquí, espérame", "Mira la ventana", "Te busco desde hace días", "aquí estoy"], "y completan cada mensaje %s" % [completos])

	print("En el Acto I no llegan")
	cortados._process(500.0)
	await _cuadros(2)
	comprobar(cortados.llegados == 0, "nada en el Acto I")

	print("En el Acto II llegan solos, aunque el chat esté cerrado")
	estado.empezar_acto(2)
	cortados._process(cortados.PRIMERO_A_LOS - 1.0)
	comprobar(cortados.llegados == 0, "el primero no llega enseguida")
	cortados._process(2.0)
	comprobar(cortados.llegados == 1, "el primero llega a los %d segundos" % cortados.PRIMERO_A_LOS)
	comprobar(escena.get_node("interfaz").aviso.text == cortados.AVISO, "aparece el aviso \"%s\"" % cortados.AVISO)
	comprobar(_sonando("a2_se_esta_cansando"), "los pensamientos dicen: ¿Ves? Se está cansando.")
	comprobar(chat.escribiendo, "el «escribiendo…» se corta y vuelve antes del mensaje")
	await _hasta(func(): return chat.mensajes.size() == 1, 5.0)
	comprobar(chat.mensajes.size() == 1 and chat.mensajes[0].texto == "Ya _asi llego" and chat.mensajes[0].cortado == 1, "queda en el hilo del chat")
	var burbuja: HBoxContainer = chat.lista.get_child(0)
	var estilo: StyleBoxFlat = (burbuja.get_child(0) as PanelContainer).get_theme_stylebox("panel")
	comprobar(estilo.border_width_top > 0, "con un borde de estática")
	cortados._process(cortados.SEGUNDOS_ENTRE - 1.0)
	comprobar(cortados.llegados == 1, "el siguiente espera su turno")
	cortados._process(2.0)
	comprobar(cortados.llegados == 2, "y llega %d segundos después" % cortados.SEGUNDOS_ENTRE)
	await _hasta(func(): return chat.mensajes.size() == 2, 5.0)

	print("Leerlos")
	chat.abrir()
	await _hasta(func(): return not chat.escribiendo and chat.caja_opciones.get_child_count() > 0, 5.0)
	comprobar(chat.mensajes[0].texto == "Ya _asi llego" and chat.mensajes[1].texto == "Sigo aquí, _spérame", "al abrir el chat están los dos, en orden")
	cortados._process(cortados.SEGUNDOS_ENTRE)
	await _hasta(func(): return chat.mensajes.any(func(m): return m.get("cortado", 0) == 3), 8.0)
	comprobar(chat.mensajes.any(func(m): return m.get("cortado", 0) == 3), "con el chat abierto también llegan, sin mezclarse con la conversación")
	chat.cerrar()

	print("Todos llegan antes del Acto III")
	estado.empezar_acto(3)
	await _hasta(func(): return chat.mensajes.filter(func(m): return m.has("cortado")).size() == 5, 8.0)
	var en_orden: Array = chat.mensajes.filter(func(m): return m.has("cortado")).map(func(m): return m.cortado)
	comprobar(cortados.llegados == 5 and en_orden == [1, 2, 3, 4, 5], "al empezar el Acto III llegan los que faltaban, en orden %s" % [en_orden])
	cortados._process(1000.0)
	comprobar(chat.mensajes.filter(func(m): return m.has("cortado")).size() == 5, "y no se repiten")

	print("Telemetría")
	var eventos: Array = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta)).eventos
	var llegados: Array = eventos.filter(func(e): return e.evento == "mensaje_cortado")
	comprobar(llegados.size() == 5 and llegados[0].datos.numero == 1 and not llegados[0].datos.chat_abierto, "se anota cuándo llega cada uno y si el chat estaba abierto")
	var leidos: Array = eventos.filter(func(e): return e.evento == "mensajes_cortados_leidos")
	comprobar(leidos.size() == 1 and leidos[0].datos.numeros.map(func(n): return int(n)) == [1, 2], "y cuáles leyó al abrir el chat %s" % [leidos[0].datos.numeros if leidos.size() else []])

	_terminar()


func _sonando(id: String) -> bool:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return true
	return false


func _hasta(condicion: Callable, maximo: float) -> void:
	var fin := Time.get_ticks_msec() + int(maximo * 1000)
	while not condicion.call() and Time.get_ticks_msec() < fin:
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
