extends SceneTree

# Prueba automática de la pausa segura (tarea 1.8):
#   godot --headless --path . --script res://herramientas/prueba_pausa.gd
# Usa archivos de ajustes y de telemetría de prueba y los borra al terminar.

const CARPETA_TELEMETRIA := "user://prueba_pausa"
const AJUSTES_PRUEBA := "user://prueba_ajustes.cfg"

var fallas := 0
var total := 0
var escena: Node
var jugador: CharacterBody3D
var pausa: CanvasLayer
var telemetria: Node
var cierres := 0


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	jugador = escena.get_node("jugador")
	pausa = escena.get_node("pausa")
	# que "cerrar el juego" no cierre la prueba: solo cuenta las veces
	pausa.al_cerrar = func(): cierres += 1
	_probar.call_deferred()


func _probar() -> void:
	# ajustes y telemetría en archivos de prueba. Va aquí y no en _initialize():
	# la telemetría se apaga sola al arrancar si detecta una prueba, y eso pasa después.
	root.get_node("Ajustes").ruta = AJUSTES_PRUEBA
	telemetria = root.get_node("Telemetria")
	telemetria.activa = true
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.iniciar()
	await _esperar(10)

	print("Al empezar")
	comprobar(pausa.aviso.text == "Esc: pausa" and pausa.aviso.modulate.a > 0.9, "se ve el aviso \"Esc: pausa\"")
	comprobar(not paused and not pausa.esta_en_pausa(), "el juego no empieza en pausa")
	comprobar(not auto_accept_quit, "cerrar la ventana no cierra el juego de golpe")

	print("Esc pausa y reanuda")
	await _esc()
	comprobar(paused and pausa.esta_en_pausa(), "con Esc el juego se detiene y aparece el menú")
	comprobar(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "aparece el mouse para usar el menú")
	var antes := jugador.global_position
	Input.action_press("forward")
	await _esperar(30)
	Input.action_release("forward")
	comprobar(jugador.global_position.distance_to(antes) < 0.001, "en pausa el jugador no se mueve")
	await _esc()
	comprobar(not paused and not pausa.esta_en_pausa(), "con Esc otra vez, el juego sigue")
	pausa.pausar()
	pausa.boton_continuar.pressed.emit()
	await _esperar(2)
	comprobar(not paused and not pausa.esta_en_pausa(), "el botón Continuar también reanuda")

	print("Volumen: solo el general, nunca el de los pensamientos")
	# las barras de desplazamiento (del chat, por ejemplo) no son controles de volumen
	var controles := escena.find_children("*", "Range", true, false).filter(func(c): return not c is ScrollBar)
	comprobar(controles.size() == 1 and controles[0] == pausa.volumen,
			"en todo el juego hay un solo control de volumen (%d)" % controles.size())
	var master := AudioServer.get_bus_index("Master")
	var pensamientos := AudioServer.get_bus_index("Pensamientos")
	comprobar(pensamientos > 0, "existe el canal de sonido de los pensamientos")
	var pensamientos_antes := AudioServer.get_bus_volume_db(pensamientos)
	pausa.volumen.value = 50
	comprobar(abs(AudioServer.get_bus_volume_db(master) - linear_to_db(0.5)) < 0.1,
			"el volumen general a la mitad baja todo (%.1f dB)" % AudioServer.get_bus_volume_db(master))
	pausa.volumen.value = 0
	comprobar(AudioServer.is_bus_mute(master), "en cero, el juego queda en silencio")
	comprobar(AudioServer.get_bus_volume_db(pensamientos) == pensamientos_antes and not AudioServer.is_bus_mute(pensamientos),
			"el canal de los pensamientos no cambia con el volumen general")
	pausa.volumen.value = 80
	var guardado := ConfigFile.new()
	guardado.load(AJUSTES_PRUEBA)
	comprobar(is_equal_approx(guardado.get_value("sonido", "volumen_general", -1.0), 0.8),
			"el volumen general se guarda para la próxima vez")
	pausa.volumen.value = 100

	print("La calidad gráfica")
	var ajustes: Node = root.get_node("Ajustes")
	var calidad_antes: String = ajustes.calidad
	comprobar(pausa.calidad.item_count == 3 and pausa.calidad.get_item_text(pausa.calidad.selected).to_lower() == ajustes.calidad,
			"el menú tiene baja, media y alta, con la elegida marcada")
	pausa.calidad.select(0)
	pausa.calidad.item_selected.emit(0)
	guardado.load(AJUSTES_PRUEBA)
	comprobar(ajustes.calidad == "baja" and guardado.get_value("pantalla", "calidad", "") == "baja",
			"elegir Baja cambia la calidad y se guarda")
	ajustes.cambiar_calidad(calidad_antes)

	print("Salir: pantalla de recursos de ayuda")
	pausa.pausar()
	pausa.boton_salir.pressed.emit()
	await _esperar(2)
	var texto: String = pausa.recursos.texto_completo()
	comprobar(pausa.recursos.visible and paused and not pausa.esta_en_pausa(), "Salir muestra la pantalla de recursos, sin preguntar")
	comprobar(cierres == 0, "el juego todavía no se cierra")
	comprobar(texto.contains("9-1-1") and texto.contains("800-2737869"), "muestra el 911 y la línea Aquí Estoy")
	comprobar(texto.contains("Lunes a viernes de 2:00 p.m. a 10:00 p.m.") and texto.contains("sábados"),
			"muestra el horario de la línea Aquí Estoy")
	await _esc()
	comprobar(pausa.recursos.visible, "Esc no esconde la pantalla de recursos")
	pausa.recursos.boton_cerrar.pressed.emit()
	comprobar(cierres == 1, "el botón \"Cerrar el juego\" cierra el juego")

	print("Cerrar la ventana (la X)")
	pausa.recursos.visible = false
	paused = false
	pausa.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	comprobar(pausa.recursos.visible and cierres == 1, "la primera vez muestra la pantalla de recursos")
	pausa.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	comprobar(cierres == 2, "la segunda vez se cierra sin más")

	print("Telemetría")
	var eventos: Array = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta)).eventos
	var nombres := eventos.map(func(e): return e.evento)
	comprobar(nombres.count("pausa") >= 4, "anota cuando se abre y se cierra la pausa")
	var salidas := eventos.filter(func(e): return e.evento == "salida")
	comprobar(salidas.size() == 2 and salidas[0].datos.acto == 1, "anota la salida y en qué acto estaba")

	print("Números de ayuda")
	var viejo := _archivos_con("800-800-1010")
	comprobar(viejo.is_empty(), "el número sin confirmar (800-800-1010) no está en el juego %s" % [viejo])

	_terminar()


func _terminar() -> void:
	telemetria.activa = false
	telemetria.id = ""
	for archivo in DirAccess.get_files_at(CARPETA_TELEMETRIA):
		DirAccess.remove_absolute(CARPETA_TELEMETRIA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA_TELEMETRIA)
	DirAccess.remove_absolute(AJUSTES_PRUEBA)
	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


# Simula presionar y soltar Esc.
func _esc() -> void:
	var tecla := InputEventAction.new()
	tecla.action = "quit"
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await _esperar(2)
	tecla = tecla.duplicate()
	tecla.pressed = false
	Input.parse_input_event(tecla)
	await _esperar(2)


# Busca un texto en los scripts y escenas del juego.
func _archivos_con(buscado: String) -> Array[String]:
	var encontrados: Array[String] = []
	for carpeta in ["res://scripts", "res://escenas"]:
		for archivo in DirAccess.get_files_at(carpeta):
			var ruta: String = carpeta.path_join(archivo)
			if FileAccess.get_file_as_string(ruta).contains(buscado) and not archivo.begins_with("recursos_ayuda"):
				encontrados.append(ruta)
	return encontrados


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame
