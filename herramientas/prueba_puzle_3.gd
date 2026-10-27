extends SceneTree

# Prueba automática del puzle 3, los platos (tarea 3.7):
#   godot --headless --path . --script res://herramientas/prueba_puzle_3.gd

const CENTRO := Vector2(7.0, 6.0)

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var puzle: Node3D
var puerta: Node3D
var jugador: CharacterBody3D


func _initialize() -> void:
	_probar.call_deferred()


func _cargar() -> void:
	if escena:
		escena.queue_free()
		await process_frame
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	puzle = escena.get_node("puzle_3")
	puzle.duracion_ducto = 0.2
	puerta = escena.get_node("puertas/escalera")
	jugador = escena.get_node("jugador")
	await _cuadros(5)


func _probar() -> void:
	await _cargar()

	print("El candado")
	comprobar(puzle.candado.largo == 2 and puzle.candado.texto_pista == "[E] Usar el candado", "la puerta de la escalera tiene un candado de dos números")
	comprobar(puerta.con_llave and not puerta.abierta, "la puerta está cerrada")
	var platos: Node = escena.get_node("capa_real/platos")
	var cuantos := platos.get_children().filter(func(n): return String(n.name).begins_with("plato_")).size()
	comprobar(puzle.CODIGO_COMPANERO == str(cuantos), "la clave del Compañero es la cantidad de platos (%d)" % cuantos)
	comprobar("Cuéntalos conmigo." in CompaneroDialogos.AYUDA.platos, "en la ayuda del chat está la pista de la historia: \"Cuéntalos conmigo.\"")
	_probar_codigo("23")
	comprobar(not puerta.abierta and not puzle.esta_resuelto(), "en el Acto I el candado no abre todavía")
	puzle.candado.cerrar()

	print("Acto II: las voces")
	estado.empezar_acto(2)
	await _cuadros(2)
	var ventana: Node3D = escena.get_node("superficies/ventana_cocina")
	var companero: Node3D = escena.get_node("companero")
	companero.ir_a(ventana)
	await _cuadros(2)
	comprobar(companero.gesto_actual() == "mirar_abajo", "en las ventanas de la cocina el Compañero mira hacia la mesa")
	puzle.candado.abrir()
	await _segundos(puzle.SEGUNDOS_ANTES_DE_LA_VOZ + 0.3)
	comprobar(_sonando("a2_otra_salida"), "\"No mires eso. Hay otra salida.\" (las voces que ayudan)")
	await _segundos(puzle.SEGUNDOS_ENTRE_VOCES)
	comprobar(_sonando("a2_fue_ayer"), "\"Fue solo ayer. Pon cero uno.\" (las voces que confunden)")

	print("Las voces que confunden: 01")
	_probar_codigo("01")
	comprobar(not puerta.abierta and puzle.candado.mensaje.text == "No abre.", "con 01 el candado no abre")
	comprobar(_sonando("a2_ni_eso"), "\"Ni eso te sale.\"")
	comprobar(estado.conteo_confianza[estado.VOCES_CONFUNDEN] == 1, "cuenta como un intento con las voces que confunden")
	comprobar(not puzle.esta_resuelto(), "y se puede volver a intentar")
	_probar_codigo("12")
	comprobar(not puerta.abierta and estado.conteo_confianza[estado.VOCES_CONFUNDEN] == 1, "otro número cualquiera tampoco abre, y no cuenta")

	print("El Compañero: 23")
	_probar_codigo("23")
	await _segundos(1.0)
	comprobar(puerta.abierta, "con 23 la puerta se abre")
	comprobar(puzle.esta_resuelto() and estado.conteo_confianza[estado.COMPANERO] == 1, "el puzle queda resuelto por el camino del Compañero")
	comprobar(companero.gesto_actual() == "ninguno", "y el Compañero deja de mirar la mesa")

	print("Las voces que ayudan: el ducto")
	await _cargar()
	estado.empezar_acto(2)
	await _cuadros(2)
	var rejilla: StaticBody3D = puzle.rejillas.lavado
	comprobar(rejilla.texto_pista == "[E] Mover la rejilla suelta", "en el lavado hay una rejilla suelta junto al suelo")
	comprobar(rejilla.global_position.y < 0.3, "abajo, junto al suelo")
	_ir_a(Vector2(9.9, 7.55))
	rejilla.interactuar()
	await _cuadros(2)
	comprobar(puzle.en_el_ducto and jugador.bloqueado, "al usarla, el personaje entra al ducto y no camina")
	await _hasta(func(): return not puzle.en_el_ducto, 5.0)
	var donde := _en_plano()
	comprobar(donde.x > 10.5 and donde.y > 5.0 and donde.y < 8.0, "sale en el cuarto de la escalera (%.1f, %.1f)" % [donde.x, donde.y])
	comprobar(puzle.esta_resuelto() and estado.conteo_confianza[estado.VOCES_AYUDAN] == 1, "el puzle queda resuelto por las voces que ayudan")
	comprobar(not puerta.abierta, "pero el candado queda cerrado")
	puzle.rejillas.escalera.interactuar()
	await _hasta(func(): return not puzle.en_el_ducto, 5.0)
	donde = _en_plano()
	comprobar(donde.x < 10.5 and donde.x > 7.5, "por la rejilla del otro lado se vuelve al lavado")
	comprobar(estado.conteo_confianza[estado.VOCES_AYUDAN] == 1, "volver no cuenta otra vez")

	_terminar()


func _probar_codigo(codigo: String) -> void:
	puzle.candado.abrir()
	for digito in codigo:
		puzle.candado.escribir(digito)


func _sonando(id: String) -> bool:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return true
	return false


func _ir_a(en_plano: Vector2) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, 0.05, CENTRO.y - en_plano.y)


func _en_plano() -> Vector2:
	return Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)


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
