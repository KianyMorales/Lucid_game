extends SceneTree

# Prueba automática de los golpes en la puerta (tarea 3.3):
#   godot --headless --path . --script res://herramientas/prueba_golpes.gd

const CENTRO := Vector2(7.0, 6.0)
const CARPETA_TELEMETRIA := "user://prueba_golpes_telemetria"

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var golpes: Node3D
var jugador: CharacterBody3D
var companero: Node
var chat: CanvasLayer
var telemetria: Node


func _initialize() -> void:
	_probar.call_deferred()


func _cargar() -> void:
	if escena:
		escena.queue_free()
		await _cuadros(2)
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	golpes = escena.get_node("golpes")
	jugador = escena.get_node("jugador")
	companero = escena.get_node("companero")
	chat = escena.get_node("chat")
	chat.velocidad = 0.05
	await _cuadros(5)


func _probar() -> void:
	telemetria = root.get_node("Telemetria")
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.activa = true
	telemetria.iniciar()
	await _cargar()

	print("La puerta de entrada y los cuartos")
	var puerta: StaticBody3D = golpes.puerta
	comprobar(puerta.texto_pista == "[E] Mirar", "la puerta de entrada se puede mirar")
	puerta.interactuar()
	await _cuadros(2)
	comprobar(_aviso() == "La puerta de entrada.", "y dice \"La puerta de entrada.\"")
	await _ir_a(Vector2(3.0, 2.5))
	comprobar(golpes.cuarto_de_la_persona() == "sala", "la sala cuenta como cuarto")
	await _ir_a(Vector2(6.75, 2.0))
	comprobar(golpes.cuarto_de_la_persona() == "", "el recibidor no")
	await _ir_a(Vector2(12.0, 6.5))
	comprobar(golpes.cuarto_de_la_persona() == "", "la escalera tampoco")
	await _ir_a(Vector2(10.75, 2.5), 2)
	comprobar(golpes.cuarto_de_la_persona() == "cuarto_vacio", "en el piso 2, el cuarto vacío sí")
	var sonido: AudioStreamWAV = golpes.sonido_de_golpes()
	comprobar(is_equal_approx(sonido.get_length(), 1.6) and _volumen(sonido) > 0.3, "los tres golpes se oyen fuerte (%.1f s)" % sonido.get_length())

	print("Cuándo suenan")
	await _ir_a(Vector2(3.0, 2.5))
	golpes._esperando = 100.0
	await _cuadros(3)
	comprobar(not estado.tiene("escucho_golpes"), "en el Acto I no suenan")
	estado.empezar_acto(2)
	golpes._esperando = 0.0
	await _cuadros(3)
	comprobar(not estado.tiene("escucho_golpes") and golpes._esperando == 0.0, "en el Acto II, antes de resolver el puzle 3, tampoco")
	estado.resolver_puzle("platos", "companero")
	await _cuadros(3)
	comprobar(not estado.tiene("escucho_golpes"), "recién resuelto el puzle 3, en un cuarto, todavía no (espera unos segundos)")
	await _ir_a(Vector2(6.75, 2.0))
	golpes._esperando = 20.0
	await _cuadros(3)
	comprobar(not estado.tiene("escucho_golpes"), "en el recibidor no suenan")
	await _ir_a(Vector2(3.0, 2.5))
	await _cuadros(2)
	comprobar(estado.tiene("escucho_golpes") and golpes.sonido.playing, "al entrar a un cuarto, suenan los tres golpes")
	comprobar(golpes.sonido.global_position.distance_to(Vector3(6.75 - CENTRO.x, 1.2, CENTRO.y - 0.1)) < 0.05, "y suenan desde la puerta de entrada")
	await _segundos(2.0)
	comprobar(_sonando("a2_puerta_de_al_lado"), "enseguida: \"Es para la puerta de al lado. No es para ti.\"")
	comprobar(puerta.texto_pista == "[E] Tocar la puerta", "desde ahí la puerta se puede tocar")
	golpes.sonido.stop()
	golpes.golpear()
	await _cuadros(2)
	comprobar(not golpes.sonido.playing, "suenan una sola vez")

	print("Tocar la puerta")
	await _ir_a(Vector2(6.75, 0.8))
	await _cuadros(2)
	comprobar(golpes._se_acerco, "se anota que fue a la puerta")
	jugador.rotation.y = 0.0
	puerta.interactuar()
	await _cuadros(3)
	var ventana: Node3D = golpes.ventana
	comprobar(estado.tiene("toco_la_puerta") and ventana != null and companero.actual == ventana, "el Compañero aparece en una ventana (%s)" % (ventana.name if ventana else "ninguna"))
	comprobar(ventana != null and String(ventana.name) in golpes.VENTANAS, "es una de las ventanas cerca de la puerta")
	comprobar(companero.gesto_actual() == "mano_en_el_vidrio" and companero.cara_actual() == "preocupado", "con la mano en el vidrio y cara de preocupación")
	comprobar(not puerta.get("abierta"), "la puerta no se abre")
	await _segundos(2.0)
	comprobar(companero.peso_del_brazo() > 0.95, "el brazo sube hasta el vidrio")
	comprobar(companero.cara_actual() == "neutral", "después la cara pasa a neutral: el alivio")
	comprobar(chat.mensajes.any(func(m): return m.texto == golpes.MENSAJE), "en el chat: \"¿Me escuchaste? Estoy cerca. No te muevas mucho.\"")
	comprobar(_aviso() == chat.AVISO_NUEVO, "con el chat cerrado, avisa que hay un mensaje nuevo")
	await _segundos(3.0)
	var voz := _voz("a2_no_abras")
	var normal: float = escena.get_node("pensamientos").VOLUMEN_POR_ACTO[2]
	comprobar(voz != null and voz.volume_db > normal + 5.0, "\"No abras...\" suena más fuerte que lo normal (%.0f dB, normal %.0f dB)" % [voz.volume_db if voz else 0.0, normal])
	puerta.interactuar()
	await _cuadros(2)
	comprobar(_aviso() == "Del otro lado, alguien espera.", "después, al mirarla: \"Del otro lado, alguien espera.\"")
	comprobar(companero.gesto_actual() == "mano_en_el_vidrio", "tocarla otra vez no repite nada")
	golpes._en_la_ventana = golpes.SEGUNDOS_EN_LA_VENTANA
	await _cuadros(3)
	comprobar(golpes.ventana == null and companero.modo_automatico and companero.gesto_actual() == "ninguno", "después de un rato el Compañero vuelve a lo de siempre")
	await _segundos(1.5)
	comprobar(companero.peso_del_brazo() < 0.05, "y baja el brazo")

	print("Para el estudio y el guardado")
	var nombres: Array = telemetria._eventos.map(func(e): return e.evento)
	comprobar("golpes" in nombres and "puerta_entrada_cerca" in nombres and "puerta_entrada_tocada" in nombres, "se anota cuándo sonaron, si se acercó y cuándo tocó la puerta")
	var golpe: Dictionary = telemetria._eventos.filter(func(e): return e.evento == "golpes")[0].datos
	comprobar(golpe.cuarto == "sala" and golpe.piso == 1, "y dónde estaba al oírlos (%s, piso %d)" % [golpe.cuarto, golpe.piso])
	var guardado: Dictionary = estado.datos_guardado()
	comprobar(guardado.banderas.has("escucho_golpes") and guardado.banderas.has("toco_la_puerta"), "las banderas quedan en la partida guardada")

	print("Si nunca entra a un cuarto, y si no toca la puerta")
	await _cargar()
	estado.empezar_acto(2)
	estado.resolver_puzle("platos", "companero")
	await _ir_a(Vector2(6.75, 8.0))
	golpes._esperando = golpes.SEGUNDOS_MAXIMOS - 0.01
	await _cuadros(3)
	comprobar(estado.tiene("escucho_golpes"), "al minuto suenan igual, aunque esté en el pasillo")
	estado.restaurar({"acto": 2, "lucidez": 40.0, "banderas": {"puzle_platos": true, "escucho_golpes": true,
			"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true}})
	estado.resolver_puzle("cuadro", "companero")
	await _cuadros(2)
	nombres = telemetria._eventos.map(func(e): return e.evento)
	comprobar("puerta_entrada_no_tocada" in nombres, "si termina el Acto II sin tocarla, se anota")

	print("Al continuar una partida guardada")
	await _cargar()
	estado.restaurar({"acto": 2, "lucidez": 40.0, "banderas": {"puzle_platos": true, "escucho_golpes": true}})
	await _cuadros(3)
	golpes._esperando = 100.0
	await _cuadros(3)
	comprobar(not golpes.sonido.playing, "si ya habían sonado, no se repiten")

	escena.queue_free()
	await _cuadros(2)
	for archivo in DirAccess.get_files_at(CARPETA_TELEMETRIA):
		DirAccess.remove_absolute(CARPETA_TELEMETRIA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA_TELEMETRIA)
	_terminar()


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _ir_a(en_plano: Vector2, piso := 1) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, 0.05 + (3.0 if piso == 2 else 0.0), CENTRO.y - en_plano.y)
	jugador.velocity = Vector3.ZERO
	for i in 3:
		await physics_frame


func _aviso() -> String:
	return escena.get_node("interfaz").aviso.text


func _voz(id: String) -> AudioStreamPlayer3D:
	for voz in escena.get_node("pensamientos").voces:
		if voz.get_meta("frase", "") == id:
			return voz
	return null


func _sonando(id: String) -> bool:
	var voz := _voz(id)
	return voz != null and voz.playing


func _volumen(sonido: AudioStreamWAV) -> float:
	var mayor := 0
	for i in range(0, sonido.data.size(), 2):
		mayor = maxi(mayor, absi(sonido.data.decode_s16(i)))
	return mayor / 32767.0


func _segundos(s: float) -> void:
	var fin := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fin:
		await process_frame


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _terminar() -> void:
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
