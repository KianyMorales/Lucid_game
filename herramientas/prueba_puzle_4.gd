extends SceneTree

# Prueba automática del puzle 4, el cuadro que cambia de lugar (tarea 3.8):
#   godot --headless --path . --script res://herramientas/prueba_puzle_4.gd

const CENTRO := Vector2(7.0, 6.0)
const PASILLO := Vector2(6.75, 3.0)
const RELLANO := Vector2(9.0, 6.5)
# el centro de cada cuarto del piso 2 (para ir a buscar el cuadro)
const CENTROS := {
	"pasillo_alto": Vector2(6.75, 3.0), "atico": Vector2(3.0, 2.5), "bano_banera": Vector2(4.5, 7.0),
	"cuarto_vacio": Vector2(10.75, 2.5), "huespedes": Vector2(10.75, 10.0),
}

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
	var laterales: Array = ["atico", "bano_banera", "cuarto_vacio", "huespedes"].map(func(n): return escena.get_node("puertas/" + n))
	comprobar(laterales.all(func(p): return not p.con_llave and p.global_position.y > 2.9), "las cuatro de los cuartos sin salida se abren")
	var tercera: Vector2 = Vector2(puerta.global_position.x + CENTRO.x, CENTRO.y - puerta.global_position.z)
	comprobar(puerta.con_llave and tercera.distance_to(Vector2(6.0, 10.5)) < 0.1, "la que lleva adelante, la tercera a la izquierda, está cerrada")
	puerta.interactuar()
	await _cuadros(2)
	comprobar(not puerta.abierta and escena.get_node("interfaz").aviso.text == "No abre.", "y dice \"No abre.\"")

	print("Acto II: las voces, la oscuridad y el Compañero")
	estado.empezar_acto(2)
	estado.resolver_puzle("platos", "companero")   # el puzle 3 ya está resuelto
	await _cuadros(2)
	comprobar(not escena.get_node("luces/piso_2/atico").encendido and not escena.get_node("luces/piso_2/cuarto_vacio").encendido, "el ático y el cuarto vacío empiezan a oscuras")
	comprobar(escena.get_node("luces/piso_2/huespedes").encendido, "los otros cuartos tienen luz")
	await _ir_a(PASILLO)
	comprobar(_sonando("a2_sigue_mi_voz"), "al entrar al pasillo: \"No hace falta salir de aquí. Sigue mi voz.\"")
	var guia: AudioStreamPlayer3D = await _esperar_voz("a2_por_aqui", puzle.SEGUNDOS_ANTES_DE_GUIAR + 1.0)
	comprobar(guia != null and guia.get_meta("en", Vector3.ZERO).distance_to(puzle.lugar_del_susurro("azul")) < 0.01,
		"la voz que ayuda susurra \"Por aquí...\" desde el próximo punto de su camino")
	comprobar("Por aquí..." in escena.get_node("pensamientos").textos_en_pantalla(), "y se ve escrito en la pantalla")
	comprobar(await _esperar_voz("a2_ven_conmigo", puzle.SEGUNDOS_ENTRE_VOCES) != null, "y después: \"No, por aquí. Ven conmigo.\"")
	var guia_roja: AudioStreamPlayer3D = await _esperar_voz("a2_es_por_aca", puzle.SEGUNDOS_ANTES_DE_GUIAR + 1.0)
	comprobar(guia_roja != null and guia_roja.get_meta("en", Vector3.ZERO).distance_to(puzle.lugar_del_susurro("roja")) < 0.01,
		"la que confunde susurra \"Es por acá...\" desde el suyo")
	var companero: Node3D = escena.get_node("companero")
	companero.ir_a(cuadro.vidrio)
	await _cuadros(2)
	comprobar(cuadro.cuarto() == "pasillo_alto" and companero.gesto_actual() == "mirar_abajo", "el cuadro empieza en el pasillo; el Compañero, en su vidrio, mira hacia abajo")
	comprobar(puzle.get_children().filter(func(n): return n is MeshInstance3D or n.name.begins_with("linea")).is_empty(), "en el piso ya no hay líneas pintadas")

	print("Con el Compañero: buscar el cuadro en los cuartos")
	await _ir_a(RELLANO)
	comprobar(cuadro.cuarto() != "pasillo_alto" and puzle.pedazos == 1 and puzle.has_node("pedazo_1"), "al salir del pasillo, el cuadro se esconde en un cuarto (%s) y deja el pedazo 1" % cuadro.cuarto())
	await _ir_a(CENTROS.pasillo_alto)
	await _ir_a(RELLANO)
	comprobar(puzle.pedazos == 1, "si no se lo encuentra, no se mueve")
	var cuartos: Array = ["pasillo_alto"]
	for i in 3:
		var donde: String = cuadro.cuarto()
		comprobar(not donde in cuartos, "está en un cuarto donde todavía no estuvo (%s)" % donde)
		cuartos.append(donde)
		await _ir_a(CENTROS[donde])   # lo encuentra
		if i < 2:
			comprobar(cuadro.cuarto() == donde and puzle.pedazos == i + 1, "al entrar, el cuadro todavía se ve un momento")
			await _segundos(cuadro.SEGUNDOS_A_LA_VISTA + 0.2)
			comprobar(cuadro.esta_desvaneciendo(), "después se desvanece")
			await _segundos(cuadro.SEGUNDOS_DESVANECER + 0.2)
			comprobar(cuadro.cuarto() != donde and puzle.pedazos == i + 2 and puzle.has_node("pedazo_%d" % (i + 2)),
					"sin salir del cuarto, el cuadro se va y deja el pedazo %d ahí mismo" % (i + 2))
			comprobar(cuadro.cuarto_de_la_persona() == donde, "(la persona sigue en el cuarto)")
			await _ir_a(PASILLO)
		else:
			await _ir_a(PASILLO)      # sale enseguida, antes de que se desvanezca
			comprobar(puzle.pedazos == i + 2, "si sale antes de que se desvanezca, se va igual y deja el pedazo %d" % (i + 2))
	comprobar(cuadro.visitas == 4, "hubo que encontrarlo cuatro veces")
	var pedazo: StaticBody3D = puzle.get_node("pedazo_1")
	comprobar(pedazo.texto_pista == "[E] Tomar el pedazo", "cada pedazo se toma con E")
	comprobar(puzle.gesto_hacia_el_pedazo() in ["mirar_derecha", "mirar_izquierda", "mirar_abajo"], "el Compañero mira hacia donde quedó el último pedazo (%s)" % puzle.gesto_hacia_el_pedazo())
	comprobar(not puzle.esta_resuelto() and puerta.con_llave, "con los cuatro pedazos en la pared todavía no se resuelve")
	comprobar(puzle.tomados() == 0 and not estado.objetos.any(func(o): return o.begins_with("pedazo_plano")),
			"verlos en la pared no alcanza: el inventario no tiene ninguno")

	print("Tomar los pedazos: al inventario, en una sola casilla")
	var inventario: CanvasLayer = escena.get_node("inventario")
	var aviso: Label = escena.get_node("interfaz").aviso
	pedazo.interactuar()
	await _cuadros(2)
	comprobar(puzle.tiene_pedazo(0) and not puzle.has_node("pedazo_1"), "con E el pedazo sale de la pared y queda en el inventario")
	comprobar(aviso.text == "Un pedazo del plano (1/4). " + Objetos.como_usar("pedazo_plano_1"), "dice \"%s\"" % aviso.text)
	puzle.get_node("pedazo_2").interactuar()
	await _cuadros(2)
	comprobar(aviso.text == "Un pedazo del plano (2/4). " + Objetos.como_usar("pedazo_plano_1"), "el contador sube: \"%s\"" % aviso.text)
	inventario.abrir()
	await _cuadros(2)
	var casilla: Button = inventario.grilla.get_node_or_null("pedazo_plano")
	comprobar(casilla != null and inventario.grilla.get_child_count() == 1, "los dos pedazos están en una sola casilla")
	comprobar(casilla != null and casilla.get_node("contador").text == "2/4", "con el contador 2/4")
	comprobar(casilla != null and casilla.get_child(0).get_child(0) is TextureRect, "la casilla muestra un pedazo de verdad")
	comprobar(inventario.boton_usar.text == "Armar el plano" and inventario.detalle_texto.text == "Pedazos de papel con partes de un dibujo.",
			"abajo: \"%s\" y \"%s\"" % [inventario.boton_usar.text, inventario.detalle_texto.text])
	casilla.pressed.emit()
	await _cuadros(2)
	comprobar(puzle.visor_abierto and not inventario.esta_abierto and estado.en_mano == "", "un clic en la casilla abre el plano (no se toma en la mano)")
	comprobar(puzle._sueltos.get_children().filter(func(s): return s.visible).size() == 2, "en el plano solo están los dos que tomó")
	puzle.colocar(2, 0)
	comprobar(puzle.en_hueco[2] == -1, "uno que sigue en la pared no se puede poner")
	puzle.cerrar_visor()
	for numero in [2, 3]:
		puzle.get_node("pedazo_%d" % (numero + 1)).interactuar()
	await _cuadros(2)
	comprobar(puzle.tomados() == 4 and aviso.text == "Un pedazo del plano (4/4). " + Objetos.como_usar("pedazo_plano_1"), "toma los cuatro: \"%s\"" % aviso.text)
	comprobar(not puzle.esta_resuelto() and puerta.con_llave, "con los cuatro en el inventario todavía no se resuelve")

	print("Armar el plano")
	inventario.abrir()
	await _cuadros(2)
	comprobar(inventario.grilla.get_node("pedazo_plano/contador").text == "4/4", "el contador dice 4/4")
	inventario.boton_usar.pressed.emit()
	await _cuadros(2)
	comprobar(puzle.visor_abierto and jugador.bloqueado and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "\"Armar el plano\" abre el plano para armarlo")
	comprobar(puzle._sueltos.get_children().filter(func(s): return s.visible).size() == 4, "los cuatro pedazos están sueltos, abajo")
	# la rueda gira cada pedazo suelto, uno tras otro, sin que se borren y se vuelvan a crear
	var rueda_abajo := InputEventMouseButton.new()
	rueda_abajo.button_index = MOUSE_BUTTON_WHEEL_DOWN
	rueda_abajo.pressed = true
	var giran_todos := true
	for p in 4:
		var suelto: Control = puzle._sueltos.get_child(p)
		var antes: int = puzle.giro[p]
		for vuelta in 4:
			puzle._al_tocar_suelto(rueda_abajo, p)
			if vuelta == 0:
				giran_todos = giran_todos and puzle.giro[p] == (antes + 1) % 4
		giran_todos = giran_todos and puzle.giro[p] == antes and puzle._sueltos.get_child(p) == suelto
	comprobar(giran_todos, "la rueda gira cualquiera de los cuatro pedazos sueltos")
	# con las flechas se elige el pedazo y con R se gira
	comprobar(puzle.seleccionado == 0, "al abrir el plano, el primer pedazo ya está elegido")
	var gira_cada_uno := true
	for p in 4:
		var antes: int = puzle.giro[p]
		_tecla(puzle, KEY_R)
		gira_cada_uno = gira_cada_uno and puzle.seleccionado == p and puzle.giro[p] == (antes + 1) % 4
		for vuelta in 3:
			_tecla(puzle, KEY_R)
		_tecla(puzle, KEY_RIGHT)
	comprobar(gira_cada_uno and puzle.seleccionado == 0, "flecha derecha pasa al siguiente pedazo y R gira el elegido, los cuatro")
	_tecla(puzle, KEY_LEFT)
	comprobar(puzle.seleccionado == 3, "flecha izquierda vuelve al anterior (del primero pasa al último)")
	# el puntero no se esconde mientras se arma: ni con un clic fuera de los pedazos...
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	jugador._unhandled_input(clic)
	comprobar(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "un clic fuera de los pedazos no esconde el puntero")
	# ...ni al volver de la pausa
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _cuadros(2)
	comprobar(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "si algo esconde el puntero con el plano abierto, vuelve a verse")
	comprobar(_rojos(puzle.imagen_juntada()) == 0, "la marca no se ve todavía")
	comprobar(puzle.giro[1] != 0 and puzle.giro[3] != 0, "dos pedazos llegan girados")
	# cada pedazo en un hueco que no es el suyo
	for p in 4:
		puzle.colocar(p, (puzle.HUECOS.find(puzle.ORDEN_DE_PEDAZOS[p]) + 1) % 4)
	comprobar(not puzle.esta_armado() and not puzle.esta_resuelto(), "en los huecos equivocados no se arma")
	for p in 4:
		puzle.colocar(p, puzle.HUECOS.find(puzle.ORDEN_DE_PEDAZOS[p]))
	comprobar(not puzle.esta_armado(), "en su hueco pero girados, tampoco")
	# con el mouse: la rueda gira el pedazo que está debajo, y se arrastra y suelta en su hueco
	var rueda := InputEventMouseButton.new()
	rueda.button_index = MOUSE_BUTTON_WHEEL_UP
	rueda.pressed = true
	var giro_antes: int = puzle.giro[1]
	puzle._al_tocar_hueco(rueda, puzle.en_hueco[1])
	comprobar(puzle.giro[1] == (giro_antes + 1) % 4, "la rueda del mouse gira el pedazo")
	comprobar(puzle._se_puede_soltar(Vector2.ZERO, puzle._arrastrar_desde_hueco(Vector2.ZERO, puzle.en_hueco[2])), "un pedazo puesto se puede arrastrar")
	puzle.soltar(2)
	puzle._soltar_en_hueco(Vector2.ZERO, {"pedazo": 2}, puzle.HUECOS.find(puzle.ORDEN_DE_PEDAZOS[2]))
	comprobar(puzle.en_hueco[2] == puzle.HUECOS.find(puzle.ORDEN_DE_PEDAZOS[2]), "y un pedazo suelto se arrastra a su hueco")
	var planta: StaticBody3D = escena.get_node("acto_1_objetos/planta_marchita")
	comprobar(planta.texto_pista == "[E] Mirar", "antes de armar el plano, la planta no tiene nada")
	for p in 4:
		for vuelta in 4:
			if puzle.giro[p] != 0:
				puzle.girar(p)
	await _cuadros(2)
	comprobar(puzle.esta_armado() and _rojos(puzle.imagen_juntada()) > 50, "derechos y en su hueco: el plano se arma y aparece la cruz roja")
	var completo: Image = puzle.dibujar_plano(true)
	comprobar(_rojos(completo.get_region(Rect2i(0, 256, 256, 256))) > 50 and _rojos(completo.get_region(Rect2i(256, 0, 256, 256))) == 0, "la cruz está en la sala (abajo a la izquierda), sobre la planta")
	comprobar(not puzle.esta_resuelto() and puerta.con_llave, "con el plano armado todavía falta la llave")
	puzle.cerrar_visor()

	print("La llave en la planta marchita")
	comprobar(planta.texto_pista == "[E] Buscar en la tierra", "la planta de la sala ahora dice \"[E] Buscar en la tierra\"")
	planta.interactuar()
	await _cuadros(2)
	comprobar(estado.tiene_objeto("llave_tv") and escena.get_node("interfaz").aviso.text.contains("llave pequeña"), "en la tierra seca hay una llave pequeña (\"%s\")" % escena.get_node("interfaz").aviso.text)
	comprobar(not puzle.esta_resuelto() and estado.acto == 2, "sacar la llave todavía no resuelve el puzle")
	comprobar(planta.texto_pista == "[E] Mirar", "y la planta vuelve a ser una planta")
	puerta.interactuar()
	await _cuadros(2)
	comprobar(not puerta.abierta, "sin la llave en la mano, la puerta no abre")
	estado.tomar_en_mano("llave_tv")
	puerta.interactuar()
	await _segundos(1.0)
	comprobar(puerta.abierta, "con la llave en la mano, la tercera puerta a la izquierda se abre")
	comprobar(not puzle.esta_resuelto() and estado.acto == 2, "abrir la puerta todavía no termina el Acto II")
	await _ir_a(Vector2(3.0, 10.5))
	await _cuadros(3)
	comprobar(puzle.esta_resuelto() and estado.conteo_confianza[estado.COMPANERO] == 2, "al entrar al cuarto de TV y libros, el puzle cuenta como del Compañero")
	comprobar(puzle.tomados() == 0, "los pedazos del plano ya no sirven: salen del inventario")
	comprobar(estado.acto == 3, "con los puzles 3 y 4 resueltos empieza el Acto III")

	print("Con las voces que ayudan: seguir la voz (el camino azul)")
	await _cargar()
	estado.empezar_acto(2)
	await _ir_a(PASILLO)
	await _ir_a(RELLANO)
	comprobar(puzle.pedazos == 1, "antes de seguirla, el cuadro deja un pedazo")
	var primer_lugar: Vector3 = puzle.lugar_del_susurro("azul")
	for i in 3:
		await _ir_a(puzle.LINEA_AZUL[i])
	comprobar(puzle.lugar_del_susurro("azul").distance_to(primer_lugar) > 1.0, "al seguirla, la voz se adelanta al punto siguiente")
	for i in range(3, puzle.LINEA_AZUL.size()):
		await _ir_a(puzle.LINEA_AZUL[i])
	await _segundos(1.0)
	comprobar(not puzle.esta_resuelto() and puzle.camino_elegido == estado.VOCES_AYUDAN, "al seguirla hasta el final, el camino queda como de las voces que ayudan")
	comprobar(not puerta.con_llave, "y llega a la misma puerta, que queda sin llave")
	comprobar(_sonando("aqui_estas_bien"), "\"¿Ves? Aquí estás bien.\"")
	var guio := false
	var hasta := Time.get_ticks_msec() + int(puzle.SEGUNDOS_ENTRE_SUSURROS * 2000)
	while Time.get_ticks_msec() < hasta:
		await create_timer(0.02).timeout
		guio = guio or _voz("a2_por_aqui") != null or _voz("a2_es_por_aca") != null
	comprobar(not guio, "con la puerta abierta, las voces dejan de guiar")
	await _ir_a(CENTROS[cuadro.cuarto()])
	await _ir_a(PASILLO)
	comprobar(puzle.pared_blanca and puzle.pedazos == 1, "desde entonces la pared queda blanca: no aparecen más pedazos")
	await _ir_a(Vector2(6.75, 10.5))
	puerta.interactuar()
	await _segundos(0.8)
	await _ir_a(Vector2(3.0, 10.5))
	await _cuadros(3)
	comprobar(puzle.esta_resuelto() and estado.conteo_confianza[estado.VOCES_AYUDAN] == 1, "al entrar al cuarto, el puzle cuenta como de las voces que ayudan")

	print("Con las voces que confunden: el camino rojo")
	await _cargar()
	estado.empezar_acto(2)
	await _ir_a(PASILLO)
	var antes: int = cuadro.lugar
	for punto: Vector2 in puzle.LINEA_ROJA:
		await _ir_a(punto)
	comprobar(estado.conteo_confianza[estado.VOCES_CONFUNDEN] == 1 and not puzle.esta_resuelto(), "el camino rojo vuelve al comienzo: cuenta el intento y no resuelve")
	comprobar(cuadro.lugar != antes, "y el cuadro ya cambió de lugar otra vez")
	comprobar(puerta.con_llave, "la puerta sigue cerrada")
	for punto: Vector2 in puzle.LINEA_ROJA:
		await _ir_a(punto)
	comprobar(estado.conteo_confianza[estado.VOCES_CONFUNDEN] == 2, "se puede volver a intentar, y cuenta otra vez")

	print("Sin querer, la pared no queda blanca")
	await _cargar()
	estado.empezar_acto(2)
	# pasa por el comienzo de la azul y baja por el pasillo hasta el fondo, sin volver
	for punto: Vector2 in puzle.LINEA_AZUL.slice(0, 3):
		await _ir_a(punto)
	comprobar(puzle.avance("azul") == 3 and not puzle.pared_blanca, "bajar por el pasillo hasta el fondo no alcanza: la pared sigue con pedazos")
	cuadro.cambiar()
	comprobar(puzle.pedazos == 1, "y el cuadro sigue dejando pedazos")
	# empieza la roja (las dos empiezan casi juntas) y después va al fondo del pasillo
	await _cargar()
	estado.empezar_acto(2)
	for punto: Vector2 in puzle.LINEA_ROJA.slice(0, 3):
		await _ir_a(punto)
	comprobar(puzle.avance("roja") >= 3 and puzle.avance("azul") == 0, "al seguir la roja, lo que llevaba de la azul no cuenta")
	for punto: Vector2 in puzle.LINEA_AZUL.slice(2, 5):
		await _ir_a(punto)
	comprobar(not puzle.pared_blanca, "así, ir al fondo del pasillo y volver tampoco deja la pared blanca")
	cuadro.cambiar()
	comprobar(puzle.pedazos == 1, "y el cuadro sigue dejando pedazos")

	print("Partidas guardadas de antes (sin tomar los pedazos a mano)")
	await _cargar()
	estado.empezar_acto(2)
	estado.resolver_puzle("platos", "companero")
	await _cuadros(2)
	# dos pedazos en la pared; el primero ya estaba puesto en el plano
	puzle.poner_avance({"pedazos": [1, 2], "en_hueco": [3, -1, -1, -1], "giro": [0, 2, 0, 1]})
	await _cuadros(2)
	comprobar(puzle.tiene_pedazo(0) and not puzle.has_node("pedazo_1"), "el que ya estaba puesto en el plano cuenta como tomado")
	comprobar(not puzle.tiene_pedazo(1) and puzle.has_node("pedazo_2"), "el otro sigue en la pared, para tomarlo")

	_terminar()


func _rojos(imagen: Image) -> int:
	var cuantos := 0
	for y in range(0, imagen.get_height(), 2):
		for x in range(0, imagen.get_width(), 2):
			var c := imagen.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.6 and c.g < 0.3:
				cuantos += 1
	return cuantos


func _ir_a(en_plano: Vector2) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, 3.05, CENTRO.y - en_plano.y)
	jugador.velocity = Vector3.ZERO
	for i in 3:
		await physics_frame


# Espera hasta que suene esa frase (o null si no sonó en ese tiempo).
func _esperar_voz(id: String, segundos: float) -> AudioStreamPlayer3D:
	var hasta := Time.get_ticks_msec() + int(segundos * 1000)
	while Time.get_ticks_msec() < hasta:
		var voz := _voz(id)
		if voz:
			return voz
		await create_timer(0.02).timeout
	return _voz(id)


func _voz(id: String) -> AudioStreamPlayer3D:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return voz
	return null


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


func _tecla(puzle: Node, tecla: Key) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.pressed = true
	puzle._input(evento)
