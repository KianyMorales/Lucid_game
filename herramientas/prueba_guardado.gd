extends SceneTree

# Prueba automática de guardar y continuar la partida (tarea 5.0):
#   godot --headless --path . --script res://herramientas/prueba_guardado.gd
#
# Usa archivos de prueba (no toca la partida ni los datos del estudio de verdad).

const RUTA := "user://prueba_partida.json"
const CARPETA_TELEMETRIA := "user://prueba_guardado_telemetria"

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var guardado: Node
var telemetria: Node


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	guardado = root.get_node("Guardado")
	telemetria = root.get_node("Telemetria")
	guardado.ruta = RUTA
	guardado.activo = true
	guardado.borrar()
	_borrar(guardado.ruta.get_basename() + "_danada.json")
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.activa = true

	print("Sin partida guardada")
	guardado.en_curso = false
	comprobar(not guardado.hay_partida() and guardado.problema == "", "no hay partida para continuar")
	var menu := await _menu()
	comprobar(not menu.boton_continuar.visible and menu.boton_empezar.text == "Empezar" and not menu.aviso.visible, "el menú muestra solo \"Empezar\"")
	menu.queue_free()

	print("Empezar: se guarda al empezar")
	guardado.empezar_de_nuevo()
	await _cargar_mundo()
	var id_primero: String = telemetria.id
	comprobar(id_primero != "" and FileAccess.file_exists(RUTA), "al empezar hay un ID nuevo y queda guardado")
	comprobar(_leer().punto == "inicio" and _leer().telemetria_id == id_primero, "el punto de guardado es el inicio, con el ID de la telemetría")

	print("Jugar el Acto I y parte del Acto II")
	var puzle_1 := escena.get_node("puzle_1")
	puzle_1._al_probar(puzle_1.CODIGO_COMPANERO)
	await _cuadros(3)
	comprobar(_leer().punto == "puzle_puerta_codigo", "al resolver el puzle 1 se guarda")
	var puzle_2 := escena.get_node("puzle_2")
	puzle_2.copia.interactuar()
	puzle_2.gancho.interactuar()
	estado.tomar_en_mano("gancho")
	puzle_2.usar_gancho()
	var sala: Node3D = puzle_2.get_node(puzle_2.puerta)
	sala.interactuar()
	await _cuadros(3)
	comprobar(estado.acto == 2 and _leer().punto in ["acto_2", "puzle_habitacion_cerrada"], "al resolver el puzle 2 empieza el Acto II y se guarda")
	var cortados := escena.get_node("mensajes_cortados")
	cortados.enviar_siguiente(true)
	cortados.enviar_siguiente(true)
	var chat := escena.get_node("chat")
	chat.respuestas.marcas["pidio_paz"] = true
	chat.respuestas.nivel_de_ayuda["cuadro"] = 2
	var jugador: Node3D = escena.get_node("jugador")
	jugador.global_position = Vector3(4.2, 0.05, -1.0)
	jugador.rotation.y = 1.3
	var puzle_3 := escena.get_node("puzle_3")
	puzle_3._al_probar(puzle_3.CODIGO_COMPANERO)
	await _cuadros(3)
	comprobar(_leer().punto == "puzle_platos", "al resolver el puzle 3 se guarda")
	estado.marcar("escucho_golpes")
	await _cuadros(3)
	comprobar(_leer().estado.banderas.has("escucho_golpes"), "cada avance que se anota se guarda en el momento (escucho_golpes)")
	jugador.global_position = Vector3(3.6, 0.05, -1.4)
	jugador.rotation.y = 0.8
	guardado._desde_el_ultimo = guardado.segundos_entre_guardados
	await _cuadros(3)
	var donde: Array = _leer().jugador.posicion
	comprobar(_leer().punto == "camino" and Vector2(donde[0], donde[2]).distance_to(Vector2(3.6, -1.4)) < 0.05,
			"cada %d segundos se guarda dónde está, aunque no pase nada" % guardado.segundos_entre_guardados)
	var pausa: CanvasLayer = escena.get_node("pausa")
	estado.dar_objeto("objeto_de_prueba")
	await _cuadros(3)
	comprobar(_leer().punto == "objetos" and "objeto_de_prueba" in _leer().estado.objetos, "al tomar un objeto se guarda")
	estado.quitar_objeto("objeto_de_prueba")
	await _cuadros(3)
	pausa.pausar()
	comprobar(_leer().punto == "pausa", "al abrir la pausa se guarda")
	pausa.continuar()
	# el puzle 4 a medias: el cuadro cambió dos veces de lugar (dos pedazos en la pared),
	# tomó uno (el otro sigue en la pared) y ya lo puso en el plano, girado, y va por la mitad de la línea azul
	var puzle_4 := escena.get_node("puzle_4")
	var cuadro := escena.get_node("cuadro_movil")
	cuadro.cambiar()
	cuadro.cambiar()
	await _cuadros(3)
	comprobar(puzle_4.pedazos == 2 and _leer().punto == "pedazo", "al aparecer un pedazo del plano se guarda")
	puzle_4.tomar_pedazo(0)
	puzle_4.colocar(0, 2)
	puzle_4.girar(0)
	puzle_4._avance.azul = 2
	await _cuadros(3)
	comprobar(_leer().punto == "plano" and _leer().puzle_4.en_hueco[0] == 2, "al mover un pedazo en el plano se guarda")
	var puzle_antes := {"lugares": puzle_4.lugares_de_pedazos.duplicate(), "en_hueco": puzle_4.en_hueco.duplicate(),
			"giro": puzle_4.giro.duplicate(), "cuadro": cuadro.lugar, "visitados": cuadro.visitados.duplicate(),
			"pared": puzle_4.get_node("pedazo_2").global_transform}
	var antes := {
		"acto": estado.acto, "lucidez": estado.lucidez, "objetos": estado.objetos.duplicate(),
		"conteo": estado.conteo_confianza.duplicate(), "historial": estado.historial.size(),
		"posicion": jugador.global_position, "puertas": _puertas(),
	}

	print("Salir y volver otro día")
	await _salir()
	comprobar(guardado.hay_partida(), "hay una partida para continuar")
	menu = await _menu()
	comprobar(menu.boton_continuar.visible and menu.boton_empezar.text == "Empezar de nuevo", "el menú muestra \"Continuar\" y \"Empezar de nuevo\"")
	comprobar(menu.aviso.text.begins_with("Esta partida se empezó el ") and "Si no la empezaste tú" in menu.aviso.text, "y cuándo se empezó (por si no la empezó esta persona): " + menu.aviso.text)
	var entro := [false]
	menu.al_entrar = func(): entro[0] = true
	menu.continuar()
	comprobar(entro[0], "\"Continuar\" entra al juego")
	menu.queue_free()
	comprobar(estado.acto == antes.acto and is_equal_approx(estado.lucidez, antes.lucidez), "el acto y la lucidez vuelven como estaban (acto %d, lucidez %.0f)" % [estado.acto, estado.lucidez])
	comprobar(estado.objetos == antes.objetos and estado.conteo_confianza == antes.conteo, "el inventario y la confianza vuelven como estaban")
	comprobar(estado.historial.size() == antes.historial and estado.puzle_esta_resuelto("puerta_codigo") and estado.puzle_esta_resuelto("platos") \
			and estado.historial[0].camino == "companero", "los puzles resueltos vuelven, con su camino")
	comprobar(estado.tiene("siguio_pista_companero") and estado.tiene("llave_sacada") and estado.tiene("escucho_golpes"), "las banderas vuelven, también las anotadas después del puzle")
	comprobar(telemetria.id == id_primero and telemetria.sesion() == 2, "la telemetría sigue con el mismo ID, en la sesión 2")
	var datos_estudio = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta))
	comprobar(datos_estudio.partida_continuada == true and datos_estudio.eventos.any(func(e): return e.evento == "sesion_inicio") \
			and datos_estudio.eventos[-1].evento == "partida_continuada", "el archivo del estudio sigue junto y queda marcado como partida continuada")

	await _cargar_mundo()
	jugador = escena.get_node("jugador")
	comprobar(jugador.global_position.distance_to(antes.posicion) < 0.05, "la persona aparece donde estaba")
	comprobar(_puertas() == antes.puertas, "las puertas quedan abiertas o sin llave como estaban")
	puzle_2 = escena.get_node("puzle_2")
	comprobar(not is_instance_valid(puzle_2.copia) and not is_instance_valid(puzle_2.gancho) and not is_instance_valid(puzle_2.llave_adentro), "lo que ya se tomó no vuelve a aparecer")
	cortados = escena.get_node("mensajes_cortados")
	chat = escena.get_node("chat")
	comprobar(cortados.llegados == 2 and chat.mensajes.filter(func(m): return m.has("cortado")).size() == 2, "los mensajes cortados que llegaron siguen en el chat")
	comprobar(chat.respuestas.tiene_marca("pidio_paz") and chat.respuestas.nivel_de_ayuda.get("cuadro") == 2, "el Compañero recuerda lo que se habló")
	comprobar(escena.get_node("inventario").grilla.get_child_count() == Objetos.casillas(estado.objetos).size() and estado.tiene_objeto("pedazo_plano_1"), "el inventario muestra lo que lleva (también el pedazo tomado)")
	var foco := escena.get_node_or_null("luces/piso_2/atico")
	comprobar(foco == null or not foco.encendido, "el mundo se ve como en el Acto II (el ático a oscuras)")
	puzle_4 = escena.get_node("puzle_4")
	cuadro = escena.get_node("cuadro_movil")
	comprobar(puzle_4.pedazos == 2 and puzle_4.tomados() == 1 and puzle_4.lugares_de_pedazos == puzle_antes.lugares and not puzle_4.has_node("pedazo_1")
			and puzle_4.get_node("pedazo_2").global_transform.is_equal_approx(puzle_antes.pared),
			"el puzle 4 a medias sigue como estaba: uno tomado y el otro en la pared donde apareció")
	comprobar(cuadro.lugar == puzle_antes.cuadro and cuadro.visitados == puzle_antes.visitados, "el cuadro está donde estaba, y recuerda los cuartos donde ya estuvo")
	comprobar(puzle_4.en_hueco == puzle_antes.en_hueco and puzle_4.giro == puzle_antes.giro, "el plano está armado como estaba (lo puesto y lo girado)")
	comprobar(puzle_4.avance("azul") == 2 and not puzle_4.pared_blanca, "y la línea azul va por donde iba")

	print("La lucidez nunca baja al cargar")
	estado.reiniciar()
	estado.restaurar({"acto": 2, "lucidez": 70.0})
	estado.restaurar({"acto": 2, "lucidez": 40.0})
	comprobar(is_equal_approx(estado.lucidez, 70.0), "si ya era más alta, no baja")
	estado.reiniciar()
	estado.restaurar({"acto": 3, "lucidez": 12.0})
	comprobar(is_equal_approx(estado.lucidez, 60.0), "nunca queda por debajo del piso del acto (Acto III: 60)")
	estado.reiniciar()
	estado.restaurar({"acto": 9, "lucidez": "mucha", "banderas": [1, 2], "objetos": "x", "historial": 5})
	comprobar(estado.acto == 3 and is_equal_approx(estado.lucidez, 60.0) and estado.banderas.is_empty() and estado.objetos.is_empty(), "datos raros no rompen nada")

	print("Archivo dañado o de otra versión")
	await _salir()
	_escribir("{esto no es una partida")
	comprobar(not guardado.hay_partida() and guardado.problema == guardado.DANADA, "un archivo dañado no se puede continuar")
	comprobar(not FileAccess.file_exists(RUTA) and FileAccess.file_exists(RUTA.get_basename() + "_danada.json"), "no se borra: queda aparte como partida_danada.json")
	_escribir("{esto no es una partida")
	menu = await _menu()
	comprobar(not menu.boton_continuar.visible and menu.aviso.text == menu.TEXTO_DANADA, "el menú avisa con calma y ofrece empezar")
	menu.queue_free()
	_escribir(JSON.stringify({"version": 0, "estado": {"acto": 2}}))
	comprobar(not guardado.continuar() and guardado.problema == guardado.VIEJA, "una partida de otra versión no se carga")
	_escribir(JSON.stringify([1, 2, 3]))
	comprobar(not guardado.hay_partida() and guardado.problema == guardado.DANADA, "un JSON que no es una partida tampoco")

	print("Empezar de nuevo borra todo")
	guardado.empezar_de_nuevo()
	await _cargar_mundo()
	estado.empezar_acto(2)
	await _cuadros(3)
	var id_viejo: String = telemetria.id
	await _salir()
	menu = await _menu()
	entro[0] = false
	menu.al_entrar = func(): entro[0] = true
	menu.al_tocar_empezar()
	comprobar(menu.confirmar.visible and not entro[0] and FileAccess.file_exists(RUTA), "\"Empezar de nuevo\" pide confirmación antes de borrar")
	menu.mostrar()
	comprobar(not menu.confirmar.visible and FileAccess.file_exists(RUTA), "con \"Volver\" no se borra nada")
	menu.al_tocar_empezar()
	menu.empezar()
	await _cuadros(2)
	var aviso: Control = menu.aviso_contenido
	var textos_aviso := " ".join(aviso.find_children("*", "Label", true, false).map(func(l): return l.text))
	comprobar(not entro[0] and FileAccess.file_exists(RUTA) and "salud mental" in textos_aviso and "9-1-1" in textos_aviso and "Esc" in textos_aviso,
			"antes de jugar va el aviso de contenido, con los recursos de ayuda")
	comprobar(aviso.find_children("*", "CheckButton", true, false).is_empty() and not "consentimiento" in textos_aviso.to_lower() and not "estudio" in textos_aviso.to_lower(),
			"sin consentimiento ni estudio")
	var salio := [false]
	aviso.al_salir = func(): salio[0] = true
	aviso.boton_salir.pressed.emit()
	comprobar(salio[0] and not entro[0], "desde el aviso se puede salir")
	aviso.boton_seguir.pressed.emit()
	menu.queue_free()
	comprobar(entro[0] and not FileAccess.file_exists(RUTA), "al confirmar se borra la partida guardada")
	comprobar(estado.acto == 1 and estado.lucidez == 0.0 and estado.banderas.is_empty() and estado.objetos.is_empty() \
			and estado.historial.is_empty(), "y todo vuelve a como al empezar")
	comprobar(telemetria.id != "" and telemetria.id != id_viejo, "con un ID nuevo de la telemetría (otra persona, otra sesión del estudio)")

	print("Acto III y el final")
	await _cargar_mundo()
	estado.restaurar({"acto": 2, "lucidez": 45.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true, "puzle_platos": true}})
	estado.resolver_puzle("cuadro", "companero")
	await _cuadros(3)
	comprobar(estado.acto == 3 and _leer().punto == "acto_3", "al empezar el Acto III se guarda")
	estado.resolver_puzle("dos_capas", "companero")
	await _cuadros(3)
	comprobar(_leer().punto == "puzle_dos_capas", "en el Acto III también se guarda a mitad")
	var puzle_6: Node3D = escena.get_node("puzle_6")
	var jugador_3: CharacterBody3D = escena.get_node("jugador")
	jugador_3.global_position = Vector3(3.3, 0.05, -5.0)   # frente al celular
	await _cuadros(2)
	puzle_6.intentar_tomar()
	await _cuadros(3)
	comprobar(puzle_6.empujando and _leer().punto == "celular_rechazado", "el rechazo se guarda en el momento, en pleno empujón")
	var donde_3: Array = _leer().jugador.posicion
	comprobar(Vector2(donde_3[0] + 7.0, 6.0 - donde_3[2]).distance_to(puzle_6.EMPUJE[-1]) < 0.05, "con la persona donde termina el empujón: en el pasillo, no encerrada")
	for bandera in ["sentido_mirar", "sentido_tocar", "sentido_escuchar"]:
		estado.marcar(bandera)
	await _cuadros(3)
	comprobar(_leer().estado.banderas.has("sentido_escuchar"), "los sentidos se guardan")
	await _salir()
	menu = await _menu()
	menu.al_entrar = func(): pass
	menu.continuar()
	menu.queue_free()
	await _cargar_mundo()
	puzle_6 = escena.get_node("puzle_6")
	jugador_3 = escena.get_node("jugador")
	comprobar(puzle_6.paso() == 2 and puzle_6.candado.visible and puzle_6.candado.bloqueado_con == "", "al continuar: los sentidos siguen hechos y el candado se puede usar")
	comprobar(_plano(jugador_3).distance_to(puzle_6.EMPUJE[-1]) < 0.3 and escena.get_node("puertas/dormitorio").con_llave, "en el pasillo, con la puerta del dormitorio cerrada")
	comprobar(escena.get_node("momentos").vibracion.playing, "el celular sigue vibrando")
	estado.marcar("cartas_ordenadas")
	estado.marcar("candado_del_celular_abierto")
	await _cuadros(3)
	await _salir()
	menu = await _menu()
	menu.al_entrar = func(): pass
	menu.continuar()
	menu.queue_free()
	await _cargar_mundo()
	puzle_6 = escena.get_node("puzle_6")
	var momentos: Node3D = escena.get_node("momentos")
	comprobar(puzle_6.paso() == 3 and momentos.momento == 1 and escena.get_node("jugador").carril_activo, "con el candado abierto, los tres momentos vuelven a empezar desde la puerta")
	estado.resolver_puzle("celular", "companero")
	await _cuadros(3)
	comprobar(_leer().terminada == true and not guardado.hay_partida(), "al terminar, la partida queda marcada como terminada y ya no se ofrece continuarla")
	estado.marcar("algo_despues_del_final")
	escena.get_node("pausa").salir()
	await _cuadros(3)
	comprobar(_leer().terminada == true and not _leer().estado.banderas.has("algo_despues_del_final"), "después del final ya no se guarda más")
	escena.get_node("pausa").get_tree().paused = false
	menu = await _menu()
	comprobar(not menu.boton_continuar.visible and menu.boton_empezar.text == "Empezar", "el menú vuelve a mostrar solo \"Empezar\"")
	menu.queue_free()

	print("Sin pasar por el menú (desde el editor) no se guarda")
	await _salir()
	guardado.borrar()
	estado.reiniciar()
	await _cargar_mundo()
	estado.empezar_acto(2)
	await _cuadros(3)
	comprobar(not FileAccess.file_exists(RUTA), "no se escribe ninguna partida")

	await _salir()
	guardado.borrar()
	_borrar(RUTA.get_basename() + "_danada.json")
	for archivo in DirAccess.get_files_at(CARPETA_TELEMETRIA):
		_borrar(CARPETA_TELEMETRIA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA_TELEMETRIA)
	_terminar()


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _cargar_mundo() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	escena.get_node("pausa").al_cerrar = func(): pass
	await _cuadros(6)


# Como cerrar el juego: el mundo se va, y al volver a abrir todo empieza vacío.
func _salir() -> void:
	if escena:
		escena.queue_free()
		escena = null
		await _cuadros(2)
	estado.reiniciar()
	guardado.en_curso = false
	telemetria.id = ""


func _menu() -> Control:
	var menu: Control = load("res://escenas/menu_inicio.tscn").instantiate()
	root.add_child(menu)
	await _cuadros(2)
	return menu


func _puertas() -> Dictionary:
	var puertas := {}
	for puerta in escena.get_tree().get_nodes_in_group("puertas"):
		if escena.is_ancestor_of(puerta):
			puertas[str(escena.get_path_to(puerta))] = [puerta.con_llave, puerta.abierta]
	return puertas


func _leer() -> Dictionary:
	var datos = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	return datos if datos is Dictionary else {}


func _escribir(texto: String) -> void:
	var archivo := FileAccess.open(RUTA, FileAccess.WRITE)
	archivo.store_string(texto)
	archivo.close()


func _borrar(ruta: String) -> void:
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)


func _plano(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x + 7.0, 6.0 - n.global_position.z)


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
