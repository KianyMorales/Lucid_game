extends SceneTree

# Prueba automática del celular del Acto II (tarea 3.4):
#   godot --headless --path . --script res://herramientas/prueba_celular.gd

const CENTRO := Vector2(7.0, 6.0)
const CARPETA_TELEMETRIA := "user://prueba_celular_telemetria"

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var celular: Node3D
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
	celular = escena.get_node("celular")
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

	print("Cuándo aparece")
	comprobar(not celular.celular.visible and celular.celular.texto_pista == "", "en el Acto I no está")
	estado.empezar_acto(2)
	estado.resolver_puzle("platos", "companero")
	await _ir_a(Vector2(6.75, 3.0), 2)
	comprobar(not celular.celular.visible, "en el Acto II, antes de los golpes, tampoco")
	await _ir_a(Vector2(10.75, 2.5), 2)
	estado.marcar("escucho_golpes")
	await _cuadros(3)
	comprobar(not celular.celular.visible, "después de los golpes no aparece mientras la persona está en el cuarto vacío")
	await _ir_a(Vector2(6.75, 3.0), 2)
	comprobar(celular.celular.visible and estado.tiene("celular_aparecio"), "aparece cuando la persona no está en ese cuarto")
	var en_plano := Vector2(celular.celular.global_position.x + CENTRO.x, CENTRO.y - celular.celular.global_position.z)
	comprobar(celular.CUARTO.has_point(en_plano) and celular.celular.global_position.y > 3.0, "está en el cuarto vacío del piso 2, sobre la silla")
	comprobar(celular.luz.visible, "la pantalla encendida da luz (el cuarto está a oscuras)")
	var textos: Array = celular.celular.find_children("*", "Label3D", true, false).map(func(t): return t.text)
	comprobar("23 llamadas perdidas" in textos and "9 mensajes sin leer" in textos and textos.any(func(t): return t.begins_with("+506")), "la pantalla: llamadas perdidas, mensajes sin leer y un número sin nombre")
	comprobar(celular.celular.texto_pista == "[E] Tomar el celular", "se puede tomar con E")

	print("El tono y el cable")
	comprobar(celular.cable.visible and celular.cable.get_child_count() > 30, "aparece el cable blanco del cargador")
	var tramos: Array = celular.cable.get_children()
	var inicio: Vector3 = tramos[0].global_position
	var fin: Vector3 = tramos[-1].global_position
	comprobar(Rect2(0.0, 9.0, 6.0, 3.0).has_point(Vector2(inicio.x + CENTRO.x, CENTRO.y - inicio.z)), "sale del enchufe del cuarto de TV y libros")
	comprobar(fin.distance_to(celular.celular.global_position) < 0.4, "y llega hasta el celular")
	comprobar(not celular.tono.playing, "el tono no suena enseguida")
	await _segundos(3.3)
	comprobar(celular.tono.playing and estado.tiene("celular_sono"), "justo después suena el tono de llamada")
	comprobar(celular.tono.global_position.distance_to(celular.celular.global_position) < 0.2, "y suena desde el celular, en el cuarto")
	comprobar(is_equal_approx(celular.tono.stream.get_length(), celular.TONOS * celular.SEGUNDOS_POR_TONO), "unas cuatro veces (%.0f s)" % celular.tono.stream.get_length())
	comprobar(celular.llamadas.text == "23 llamadas perdidas", "mientras suena, siguen siendo 23 llamadas perdidas")
	celular.tono.stop()
	celular.tono.finished.emit()
	await _cuadros(2)
	comprobar(celular.llamadas.text == "24 llamadas perdidas", "nadie contesta: 24 llamadas perdidas")

	print("Cuesta acercarse")
	await _ir_a(Vector2(10.4, 2.5), 2)
	comprobar(celular.esta_cerca and celular.veces_cerca == 1 and jugador.freno == celular.FRENO_CERCA, "cerca, camina más lento")
	await _cuadros(2)
	comprobar(_sonando("a2_que_le_vas_a_decir"), "y suena \"¿Y qué le vas a decir después de tanto tiempo?\"")
	await _segundos(0.6)
	comprobar(absf(jugador.camara_pivot.rotation.z) > 0.0001, "la vista se mece")
	await _ir_a(Vector2(6.75, 2.5), 2)
	comprobar(not celular.esta_cerca and jugador.freno == 1.0 and jugador.camara_pivot.rotation.z == 0.0, "al alejarse, todo vuelve a lo normal")
	for vez in 3:
		await _ir_a(Vector2(10.4, 2.5), 2)
		await _ir_a(Vector2(6.75, 2.5), 2)
	comprobar(celular.veces_cerca == 4, "cuenta cada vez que se acerca (%d)" % celular.veces_cerca)
	await _ir_a(Vector2(10.4, 2.5), 2)
	comprobar(jugador.freno == 1.0, "después de tres veces ya no cuesta: nunca bloquea")

	print("Tomar el celular")
	celular.distorsion.material.set_shader_parameter("fuerza", 0.0)
	celular.celular.interactuar()
	await _cuadros(3)
	comprobar(estado.tiene("toco_celular"), "se toma con E")
	comprobar(_sonando("a2_que_le_vas_a_decir") and _sonando("a2_se_esta_cansando") and _sonando("a2_no_abras"), "los pensamientos se aceleran: varias frases a la vez")
	await _segundos(0.5)
	comprobar(celular.distorsion.visible and celular.distorsion.material.get_shader_parameter("fuerza") > 0.2, "la pantalla se distorsiona")
	await _segundos(1.3)
	comprobar(not celular.distorsion.visible and not celular.celular.visible and celular.celular.texto_pista == "", "el celular desaparece y la pantalla vuelve")
	comprobar(celular.cable.visible, "el cable se queda: llega a una silla vacía")
	await _segundos(2.2)
	comprobar(_sonando("a2_hiciste_bien"), "después: \"Mejor así. Hiciste bien en no contestar.\"")
	await _segundos(1.6)
	var superficie: Node3D = celular.superficie_del_companero
	comprobar(superficie != null and companero.actual == superficie, "el Compañero aparece en la superficie más cercana (%s)" % (superficie.name if superficie else "ninguna"))
	comprobar(superficie != null and companero.se_ve(superficie), "una que la persona alcanza a ver")
	await _segundos(0.6)
	comprobar(chat.mensajes.any(func(m): return m.texto == celular.MENSAJE), "y escribe \"Está bien. Lo encontrarás de nuevo.\"")
	celular.celular.interactuar()
	await _cuadros(2)
	comprobar(celular.distorsion.visible == false, "no se puede tomar dos veces")
	celular._con_el_companero = celular.SEGUNDOS_EL_COMPANERO
	await _cuadros(3)
	comprobar(celular.superficie_del_companero == null and companero.modo_automatico, "después de un rato el Compañero vuelve a lo de siempre")

	print("Con \"Reducir parpadeos\"")
	var ajustes := root.get_node("Ajustes")
	ajustes.reducir_parpadeos = true
	celular.distorsionar()
	await _cuadros(2)
	comprobar(celular.distorsion.material.get_shader_parameter("suave") == 1.0, "la distorsión es suave, sin saltos")
	await _segundos(1.7)
	ajustes.reducir_parpadeos = false

	print("Para el estudio y el guardado")
	var nombres: Array = telemetria._eventos.map(func(e): return e.evento)
	comprobar("celular_aparece" in nombres and "celular_cerca" in nombres and "celular_lejos" in nombres and "celular_tocado" in nombres, "se anota cuándo apareció, cada vez que se acercó y se alejó, y cuándo lo tomó")
	comprobar("celular_suena" in nombres and "celular_fue_hacia_el_tono" in nombres, "y cuándo sonó y cuánto tardó en ir hacia el tono")
	var tocado: Dictionary = telemetria._eventos.filter(func(e): return e.evento == "celular_tocado")[0].datos
	comprobar(tocado.veces_que_se_acerco == 5, "con cuántas veces se acercó antes de tomarlo (%d)" % tocado.veces_que_se_acerco)
	var guardado: Dictionary = estado.datos_guardado()
	comprobar(guardado.banderas.has("celular_aparecio") and guardado.banderas.has("celular_sono") and guardado.banderas.has("toco_celular"), "las banderas quedan en la partida guardada")

	print("Si no lo toma, y al continuar")
	await _cargar()
	estado.restaurar({"acto": 2, "lucidez": 40.0, "banderas": {"puzle_platos": true, "escucho_golpes": true, "celular_aparecio": true,
			"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true}})
	await _ir_a(Vector2(10.75, 2.5), 2)
	comprobar(celular.celular.visible and celular.cable.visible, "al continuar una partida, si ya había aparecido, está (con su cable) aunque la persona esté en el cuarto")
	await _segundos(3.3)
	comprobar(not celular.tono.playing, "al continuar no vuelve a sonar de la nada")
	estado.resolver_puzle("cuadro", "companero")
	await _cuadros(3)
	nombres = telemetria._eventos.map(func(e): return e.evento)
	comprobar(not celular.celular.visible and "celular_no_tocado" in nombres, "al empezar el Acto III desaparece y se anota que no lo tomó")
	comprobar(jugador.freno == 1.0, "y la persona camina normal")
	await _cargar()
	estado.restaurar({"acto": 2, "lucidez": 40.0, "banderas": {"puzle_platos": true, "escucho_golpes": true, "celular_aparecio": true, "toco_celular": true}})
	await _ir_a(Vector2(6.75, 3.0), 2)
	comprobar(not celular.celular.visible, "si ya lo había tomado, no vuelve")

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


func _sonando(id: String) -> bool:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return true
	return false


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
