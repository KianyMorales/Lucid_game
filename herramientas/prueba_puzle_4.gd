extends SceneTree

# Prueba automática del puzle 4, el cuadro que cambia de lugar (tarea 3.8):
#   godot --headless --path . --script res://herramientas/prueba_puzle_4.gd

const CENTRO := Vector2(7.0, 6.0)
const PASILLO := Vector2(6.75, 3.0)
const RELLANO := Vector2(9.0, 6.5)

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var puzle: Node3D
var cuadro: Node3D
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
	puzle = escena.get_node("puzle_4")
	cuadro = escena.get_node("cuadro_movil")
	puerta = escena.get_node("puertas/tv_libros")
	jugador = escena.get_node("jugador")
	await _cuadros(5)
	await _ir_a(RELLANO)


func _probar() -> void:
	await _cargar()

	print("Las cinco puertas iguales")
	var puertas: Array = ["atico", "bano_banera", "tv_libros", "cuarto_vacio", "huespedes"].map(func(n): return escena.get_node("puertas/" + n))
	comprobar(puertas.all(func(p): return p.con_llave and not p.abierta and p.global_position.y > 2.9), "hay cinco puertas cerradas en el pasillo del piso 2")
	var tercera: Vector2 = Vector2(puerta.global_position.x + CENTRO.x, CENTRO.y - puerta.global_position.z)
	comprobar(tercera.distance_to(Vector2(6.0, 10.5)) < 0.1, "la correcta es la tercera a la izquierda (la de la TV y los libros)")
	puertas[0].interactuar()
	await _cuadros(2)
	comprobar(not puertas[0].abierta and escena.get_node("interfaz").aviso.text == "No abre.", "las otras dicen \"No abre.\"")

	print("Acto II: las voces y el Compañero")
	estado.resolver_puzle("platos", "companero")   # el puzle 3 ya está resuelto
	await _cuadros(2)
	estado.empezar_acto(2)
	await _ir_a(PASILLO)
	comprobar(_sonando("a2_linea_piso"), "al entrar al pasillo: \"No hace falta salir de aquí. Sigue la línea del piso.\"")
	await _segundos(puzle.SEGUNDOS_ENTRE_VOCES + 0.3)
	comprobar(_sonando("a2_linea_roja"), "y después: \"Sigue la línea roja.\"")
	var companero: Node3D = escena.get_node("companero")
	companero.ir_a(cuadro.vidrio)
	await _cuadros(2)
	comprobar(companero.gesto_actual() == "mirar_abajo", "sin pedazos, en el vidrio del cuadro el Compañero mira hacia abajo, a la pared")
	comprobar(CompaneroDialogos.AYUDA.cuadro[0] == "Mira lo que hay debajo.", "en el chat, la primera ayuda es la de la historia: \"Mira lo que hay debajo.\"")
	comprobar(puzle.lineas.azul.get_child_count() == puzle.LINEA_AZUL.size() - 1 and puzle.lineas.roja.get_child_count() == puzle.LINEA_ROJA.size() - 1, "en el piso están la línea azul y la línea roja")

	print("Con el Compañero: el plano en cuatro pedazos")
	var lugares: Array = []
	for i in 4:
		lugares.append(cuadro.lugar)
		await _ir_a(RELLANO)
		await _ir_a(PASILLO)
		comprobar(puzle.pedazos == i + 1 and puzle.has_node("pedazo_%d" % (i + 1)), "el cuadro cambia de lugar y donde estuvo aparece el pedazo %d" % (i + 1))
		if i == 0:
			var pedazo: StaticBody3D = puzle.get_node("pedazo_1")
			comprobar(pedazo.texto_pista == "[E] Mirar el pedazo", "el pedazo se puede mirar con E")
			companero.ir_a(cuadro.vidrio)
			await _cuadros(2)
			comprobar(companero.gesto_actual() == puzle.gesto_hacia_el_pedazo() and companero.gesto_actual() != "", "el Compañero mira hacia donde quedó el pedazo (%s)" % companero.gesto_actual())
			pedazo.interactuar()
			await _cuadros(2)
			comprobar(puzle.visor_abierto and jugador.bloqueado and puzle._visor_texto.text == "Pedazos: 1 de 4", "al mirarlo se abre el plano con lo juntado: \"%s\"" % puzle._visor_texto.text)
			comprobar(_rojos(puzle.imagen_juntada()) == 0, "con un pedazo todavía no se ve la marca")
			puzle.cerrar_visor()
	var distintos := {}
	for l in lugares:
		distintos[l] = true
	comprobar(distintos.size() == 4, "los cuatro pedazos quedan en cuatro paredes distintas")
	comprobar(_rojos(puzle.imagen_juntada()) > 50, "con los cuatro, el plano juntado muestra la cruz roja")
	comprobar(_rojos(puzle.imagen_del_pedazo(3)) > 50 and _rojos(puzle.imagen_del_pedazo(0)) == 0, "el último pedazo tiene la marca roja de la puerta")
	await _segundos(1.0)
	comprobar(puzle.esta_resuelto() and estado.conteo_confianza[estado.COMPANERO] == 2, "con el plano completo, el puzle cuenta como del Compañero")
	comprobar(not puerta.con_llave and not puerta.abierta, "la tercera puerta a la izquierda queda sin llave, pero no se abre sola")
	puerta.interactuar()
	await _segundos(1.0)
	comprobar(puerta.abierta, "con E se abre")
	comprobar(companero.gesto_actual() == "ninguno", "el Compañero deja de mirar atrás")
	comprobar(estado.acto == 3, "con los puzles 3 y 4 resueltos empieza el Acto III")

	print("Con las voces que ayudan: la línea azul")
	await _cargar()
	estado.empezar_acto(2)
	await _ir_a(PASILLO)
	await _ir_a(RELLANO)
	comprobar(puzle.pedazos == 1, "antes de seguirla, el cuadro deja un pedazo")
	for punto: Vector2 in puzle.LINEA_AZUL:
		await _ir_a(punto)
	await _segundos(1.0)
	comprobar(puzle.esta_resuelto() and estado.conteo_confianza[estado.VOCES_AYUDAN] == 1, "al seguirla hasta el final, el puzle cuenta como de las voces que ayudan")
	comprobar(not puerta.con_llave, "y llega a la misma puerta, que queda sin llave")
	comprobar(_sonando("aqui_estas_bien"), "\"¿Ves? Aquí estás bien.\"")
	await _ir_a(RELLANO)
	await _ir_a(PASILLO)
	comprobar(puzle.pared_blanca and puzle.pedazos == 1, "desde entonces la pared queda blanca: no aparecen más pedazos")

	print("Con las voces que confunden: la línea roja")
	await _cargar()
	estado.empezar_acto(2)
	await _ir_a(PASILLO)
	var antes: int = cuadro.lugar
	for punto: Vector2 in puzle.LINEA_ROJA:
		await _ir_a(punto)
	comprobar(estado.conteo_confianza[estado.VOCES_CONFUNDEN] == 1 and not puzle.esta_resuelto(), "la línea roja vuelve al comienzo: cuenta el intento y no resuelve")
	comprobar(cuadro.lugar != antes, "y el cuadro ya cambió de lugar otra vez")
	comprobar(not puerta.abierta, "la puerta sigue cerrada")
	for punto: Vector2 in puzle.LINEA_ROJA:
		await _ir_a(punto)
	comprobar(estado.conteo_confianza[estado.VOCES_CONFUNDEN] == 2, "se puede volver a intentar, y cuenta otra vez")

	_terminar()


func _rojos(imagen: Image) -> int:
	var cuantos := 0
	for y in imagen.get_height():
		for x in imagen.get_width():
			var c := imagen.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.6 and c.g < 0.3:
				cuantos += 1
	return cuantos


func _ir_a(en_plano: Vector2) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, 3.05, CENTRO.y - en_plano.y)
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
