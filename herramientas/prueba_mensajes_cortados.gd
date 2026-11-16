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
	_dejar_libre()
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

	print("Solo cuando la persona está libre")
	_dejar_libre()
	cortados._process(cortados.SEGUNDOS_ENTRE - 1.0)
	comprobar(cortados.llegados == 1, "el siguiente espera su turno")
	var jugador: Node = escena.get_node("jugador")
	jugador.bloqueado = true   # por ejemplo, armando el plano o escribiendo un código
	cortados._process(2.0)
	cortados._process(cortados.PACIENCIA + 5.0)
	comprobar(cortados.llegados == 1, "si está ocupada (plano, código, carta...), espera, aunque tarde")
	jugador.bloqueado = false
	cortados._process(0.1)
	comprobar(cortados.llegados == 2, "apenas queda libre, llega")
	await _hasta(func(): return chat.mensajes.size() == 2, 5.0)
	escena.get_node("pensamientos").decir("a2_se_esta_cansando")
	cortados._process(cortados.SEGUNDOS_ENTRE + 0.1)
	comprobar(cortados.llegados == 2, "mientras suena un pensamiento, espera")
	cortados._process(cortados.PACIENCIA)
	comprobar(cortados.llegados == 3, "pero si tarda más de %d s, llega igual" % cortados.PACIENCIA)
	await _hasta(func(): return chat.mensajes.size() == 3, 8.0)
	estado.dar_objeto("gancho")
	comprobar(cortados._espera <= cortados.SEGUNDOS_TRAS_AVANZAR, "cuando la persona avanza, el siguiente se adelanta (%.0f s)" % cortados._espera)

	print("Leerlos")
	chat.abrir()
	await _hasta(func(): return not chat.escribiendo and chat.caja_opciones.get_child_count() > 0, 5.0)
	comprobar(chat.mensajes[0].texto == "Ya _asi llego" and chat.mensajes[1].texto == "Sigo aquí, _spérame", "al abrir el chat están, en orden")
	_dejar_libre()
	cortados._process(cortados.SEGUNDOS_ENTRE + cortados.PACIENCIA + 1.0)
	var en_el_hilo := func(): return chat.mensajes.filter(func(m): return m.has("cortado")).size()
	comprobar(cortados.llegados == 4 and chat.fila.size() == 1 and en_el_hilo.call() == 3,
			"con el chat abierto espera en la fila: no interrumpe la conversación")
	chat.cerrar()
	await _hasta(func(): return en_el_hilo.call() == 4, 8.0)
	comprobar(en_el_hilo.call() == 4 and chat.fila.is_empty(), "al cerrarlo, llega")

	print("Los que faltan, de a uno al empezar el Acto III")
	estado.empezar_acto(3)
	_dejar_libre()
	cortados._process(cortados.SEGUNDOS_ENTRE_ACTO_3 + 0.1)
	await _hasta(func(): return chat.mensajes.filter(func(m): return m.has("cortado")).size() == 5, 8.0)
	var en_orden: Array = chat.mensajes.filter(func(m): return m.has("cortado")).map(func(m): return m.cortado)
	comprobar(cortados.llegados == 5 and en_orden == [1, 2, 3, 4, 5], "al empezar el Acto III llega el que faltaba, pronto y en orden %s" % [en_orden])
	cortados._process(1000.0)
	comprobar(chat.mensajes.filter(func(m): return m.has("cortado")).size() == 5, "y no se repiten")

	print("Telemetría")
	var eventos: Array = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta)).eventos
	var llegados: Array = eventos.filter(func(e): return e.evento == "mensaje_cortado")
	comprobar(llegados.size() == 5 and llegados[0].datos.numero == 1 and not llegados[0].datos.chat_abierto, "se anota cuándo llega cada uno y si el chat estaba abierto")
	var leidos: Array = eventos.filter(func(e): return e.evento == "mensajes_cortados_leidos")
	comprobar(leidos.size() == 1 and leidos[0].datos.numeros.map(func(n): return int(n)) == [1, 2, 3], "y cuáles leyó al abrir el chat %s" % [leidos[0].datos.numeros if leidos.size() else []])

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


# Sin avisos en pantalla ni pensamientos sonando: la persona está libre.
func _dejar_libre() -> void:
	escena.get_node("interfaz").aviso.modulate.a = 0.0
	escena.get_node("pensamientos").callar()
