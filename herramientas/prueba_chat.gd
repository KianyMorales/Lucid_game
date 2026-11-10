extends SceneTree

# Prueba automática del chat con el Compañero: el menú que siempre está, la ayuda
# por niveles, las conversaciones que recuerdan lo que se respondió y los textos.
#   godot --headless --path . --script res://herramientas/prueba_chat.gd

const CARPETA_TELEMETRIA := "user://prueba_chat"
const OESTE := 90.0
# palabras que marcarían género en lo que dice el personaje o el Compañero
const CON_GENERO := ["solo", "sola", "listo", "lista", "cansado", "cansada", "seguro", "segura",
		"perdido", "perdida", "tranquilo", "tranquila", "asustado", "asustada", "juntos", "juntas",
		"bienvenido", "bienvenida", "contento", "contenta", "solito", "solita", "enojado", "enojada"]

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var telemetria: Node
var chat: CanvasLayer
var respuestas: Node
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
	chat.velocidad = 0.02
	respuestas = chat.respuestas
	companero = escena.get_node("companero")
	jugador = escena.get_node("jugador")
	await _cuadros(5)

	_revisar_textos()

	print("Abrir con [E] Hablar: el primer encuentro")
	companero.ir_a(escena.get_node("superficies/espejo_pasillo"))
	jugador.global_position = Vector3(6.75 - 7.0, 0.05, 6.0 - 9.3)
	jugador.rotation_degrees = Vector3(0, OESTE, 0)
	jugador.get_node("camara_pivot").rotation_degrees.x = 0
	await _segundos(1.0)
	comprobar(jugador.get_node("hud/pista").text == "[E] Hablar", "al mirar su vidrio dice \"[E] Hablar\"")
	await _tecla("interact")
	comprobar(chat.esta_abierto and jugador.bloqueado, "con E se abre el chat y el personaje no camina")
	await _opciones()
	comprobar(chat.conversacion == "a1_inicio" and chat.mensajes[0].texto == "¿Puedes verme?", "empieza como en la historia: \"¿Puedes verme?\"")
	chat.elegir(1)   # ¿Quién eres?
	await _opciones()
	comprobar(_ultimo() == "Alguien que se quedó cerca." and chat.caja_opciones.get_child_count() == 2, "la conversación sigue con más preguntas")
	await _tecla_numero(KEY_2)   # No te conozco.
	await _opciones()
	comprobar(_dijo("Igual voy a estar aquí, por si me necesitas."), "con la tecla 2 elige la segunda, y el Compañero contesta con más de una frase")

	print("El menú, que siempre vuelve")
	comprobar(_ultimo() == CompaneroDialogos.OTRA_COSA and _textos_de_opciones() == [CompaneroDialogos.OPCION_AYUDA, CompaneroDialogos.OPCION_HABLAR, CompaneroDialogos.OPCION_NADA],
			"al terminar pregunta \"¿Algo más?\": ayuda, hablar o nada %s" % [_textos_de_opciones()])

	print("La ayuda por niveles")
	chat.elegir(0)   # ¿Me ayudas?
	await _opciones()
	comprobar(_ultimo() == "Mira lo que ya está frente a ti." and _textos_de_opciones() == ["No entiendo.", "Gracias."], "primero la pista de la historia, con \"No entiendo.\" y \"Gracias.\"")
	chat.elegir(0)   # No entiendo.
	await _opciones()
	comprobar(_ultimo().begins_with("Hay números pintados en las paredes"), "con \"No entiendo.\" la pista es más clara")
	chat.elegir(0)
	await _opciones()
	chat.elegir(0)
	await _opciones()
	comprobar(_ultimo().begins_with("Sol, hoja, gota, luna") and _textos_de_opciones() == ["Gracias."], "en el último nivel casi dice la respuesta, y ya no hay más")
	chat.elegir(0)   # Gracias.
	await _opciones()
	comprobar(_ultimo() == CompaneroDialogos.OTRA_COSA, "después de la ayuda vuelve el menú")
	chat.elegir(0)   # ¿Me ayudas? otra vez
	await _opciones()
	comprobar(_ultimo().begins_with("Sol, hoja, gota, luna"), "se puede pedir ayuda siempre: retoma desde la última pista que vio")
	chat.elegir(0)
	await _opciones()

	print("Hablar y despedirse")
	chat.elegir(1)   # ¿Podemos hablar?
	await _opciones()
	comprobar(chat.conversacion == "a1_ventana" and chat.mensajes.any(func(m): return m.texto == "No sé si amanece o anochece."), "\"¿Podemos hablar?\" trae una conversación del acto")
	chat.elegir(0)   # Yo tampoco.
	await _opciones()
	comprobar(chat.caja_opciones.get_child_count() == 2, "y sigue el hilo con otra pregunta")
	chat.elegir(0)
	await _opciones()
	chat.elegir(2)   # Nada, gracias.
	await _hasta(func(): return not chat.escribiendo and chat.conversacion == "", 5.0)
	comprobar(_ultimo() == CompaneroDialogos.DESPEDIDA and chat.caja_opciones.get_child_count() == 0, "con \"Nada, gracias.\" se despide y no insiste")

	print("Cerrar y volver a abrir")
	await _tecla("quit")
	comprobar(not chat.esta_abierto and not paused, "Esc cierra el chat sin abrir la pausa")
	var antes: int = chat.mensajes.size()
	chat.abrir()
	await _opciones()
	comprobar(chat.lista.get_child_count() == chat.mensajes.size() and chat.mensajes.size() > antes, "la conversación anterior sigue ahí (un solo hilo)")
	comprobar(chat.conversacion == "menu" and _textos_de_opciones()[0] == CompaneroDialogos.OPCION_AYUDA, "al volver, el menú con la ayuda a mano")
	chat.cerrar()
	chat.abrir()
	comprobar(chat.conversacion == "menu" and chat.caja_opciones.get_child_count() == 3, "si se cierra a la mitad, al volver siguen las mismas opciones")
	chat.cerrar()

	print("Recuerda lo que se respondió")
	respuestas.actitudes = {"acerca": 0, "duda": 0, "aleja": 3}
	comprobar(respuestas.tono() == "lejos" and respuestas.conversacion("menu").pasos.inicio.dice[0] in CompaneroDialogos.SALUDOS.lejos, "si se viene alejando, saluda sin insistir")
	respuestas.actitudes = {"acerca": 4, "duda": 0, "aleja": 1}
	comprobar(respuestas.tono() == "cerca" and respuestas.conversacion("menu").pasos.inicio.dice[0] in CompaneroDialogos.SALUDOS.cerca, "si se viene acercando, saluda con más confianza")
	var ids_sin_marca: Array = _charlas_en_orden()
	comprobar(not "a1_volver" in ids_sin_marca, "\"La otra vez me pediste que te dejara en paz\" no sale si no se lo pidió")
	respuestas._hechas.erase("a1_ventana")
	respuestas.marcas["pidio_paz"] = true
	comprobar("a1_volver" in _charlas_en_orden(), "y sí sale si se lo pidió")

	print("Qué sale primero al abrir")
	estado.resolver_puzle("puerta_codigo", "voces_ayudan")   # recuerdo y niebla
	comprobar(respuestas.siguiente() == "recuerdo_puzle:puerta_codigo", "primero, el recuerdo del puzle resuelto")
	await _conversar_y_cerrar()
	comprobar(chat.mensajes.any(func(m): return m.texto == "Abriste la puerta. No importa cómo: abriste."), "con la frase del camino que siguió")
	comprobar(respuestas.siguiente() == "niebla", "después de seguir a las voces, la de la niebla")
	await _conversar_y_cerrar()
	comprobar(respuestas.siguiente() == "menu", "y después, el menú")
	estado.marcar("recuerdo_ultima_salida")
	comprobar(respuestas.siguiente() == "recuerdo", "después del recuerdo del comedor, una vez")
	await _conversar_y_cerrar()
	estado.empezar_acto(2)
	comprobar(respuestas.siguiente() == "a2_inicio", "al empezar el Acto II, su saludo")

	print("La ayuda sabe dónde está la persona")
	comprobar(respuestas.puzle_actual() == "platos" and respuestas.conversacion("ayuda").pasos.inicio.dice[0].begins_with("En la cocina, la puerta de la escalera"), "en el Acto II empieza diciendo dónde está el puzle 3")
	estado.resolver_puzle("platos", "companero")
	var puzle_4: Node = escena.get_node("puzle_4")
	puzle_4.pedazos = 4   # los cuatro aparecieron en la pared...
	comprobar(not respuestas.conversacion("ayuda").pasos.inicio.dice[0].begins_with("Llevas"), "los pedazos que siguen en la pared no cuentan")
	for numero in [1, 2]:   # ...y tomó dos
		estado.dar_objeto("pedazo_plano_%d" % numero)
	comprobar(respuestas.conversacion("ayuda").pasos.inicio.dice[0] == "Llevas 2 de 4 pedazos. El cuadro ya está en otro cuarto.", "en el puzle 4 cuenta cuántos pedazos tomó")
	for numero in [3, 4]:
		estado.dar_objeto("pedazo_plano_%d" % numero)
	comprobar(respuestas.conversacion("ayuda").pasos.inicio.dice[0].begins_with("Ya tienes los cuatro pedazos."), "y con los cuatro, que falta armarlos")
	puzle_4.pedazos = 0
	for numero in [1, 2, 3, 4]:
		estado.quitar_objeto("pedazo_plano_%d" % numero)
	estado.dar_objeto("gancho")
	comprobar(CompaneroDialogos.pistas("habitacion_cerrada", 0, false, true)[0].begins_with("Ya tienes el gancho"), "en el puzle 2 sabe si ya tiene el gancho")

	print("Lo que ya pasó no se dice")
	comprobar(respuestas.siguiente() == "recuerdo_puzle:platos", "recién resuelto un puzle, su recuerdo sale")
	respuestas.reloj += respuestas.VENCE_RECUERDO + 1.0
	comprobar(respuestas.siguiente() != "recuerdo_puzle:platos", "%d s después, ya no: no se dice tarde" % (respuestas.VENCE_RECUERDO + 1.0))
	# dos sin nombrar: solo el último
	respuestas._recuerdos_dichos.erase("platos")
	respuestas._recuerdos_dichos.erase("puerta_codigo")
	respuestas._resuelto_en["platos"] = respuestas.reloj - 20.0
	respuestas._resuelto_en["puerta_codigo"] = respuestas.reloj - 5.0
	comprobar(respuestas.siguiente() == "recuerdo_puzle:puerta_codigo" and respuestas._recuerdos_dichos.has("platos"),
			"si hay dos sin nombrar, solo el último (el otro queda atrás)")
	respuestas._recuerdos_dichos["puerta_codigo"] = true
	respuestas._al_empezar_la_niebla()
	respuestas.reloj += respuestas.VENCE_NIEBLA + 1.0
	comprobar(respuestas.siguiente() != "niebla", "la charla de la niebla tampoco sale si ya pasó")
	respuestas._hechas.erase("a2_inicio")
	respuestas._acto_desde = respuestas.reloj - respuestas.VENCE_INICIO_ACTO - 1.0
	comprobar(respuestas.siguiente() == "menu", "ni el saludo del acto cuando el acto ya va avanzado: directo al menú")

	print("Ayuda cuando lleva rato trabada")
	var interfaz: Node = escena.get_node("interfaz")
	var jugador: Node = escena.get_node("jugador")
	estado._niebla_restante = 0.0
	interfaz.aviso.modulate.a = 0.0
	interfaz.aviso.text = ""
	escena.get_node("pensamientos").callar()
	respuestas.avanzo()
	respuestas._process(respuestas.SEGUNDOS_TRABADA - 1.0)
	comprobar(interfaz.aviso.text == "", "antes de %d minutos sin avanzar no dice nada" % (respuestas.SEGUNDOS_TRABADA / 60))
	jugador.bloqueado = true
	respuestas._process(2.0)
	comprobar(interfaz.aviso.text == "", "si está ocupada, espera")
	jugador.bloqueado = false
	respuestas._process(0.1)
	comprobar(interfaz.aviso.text == respuestas.AVISO_AYUDA, "lleva %d minutos sin avanzar: «%s»" % [respuestas.SEGUNDOS_TRABADA / 60, interfaz.aviso.text])
	comprobar(not chat.esta_abierto, "solo avisa: no abre el chat")
	interfaz.aviso.text = ""
	interfaz.aviso.modulate.a = 0.0
	respuestas._process(30.0)
	comprobar(interfaz.aviso.text == "", "y no lo repite enseguida")
	respuestas.sin_avanzar = 100.0
	estado.marcar("algo_que_descubrio")
	comprobar(respuestas.sin_avanzar == 0.0, "cualquier avance vuelve a empezar la cuenta")
	respuestas.sin_avanzar = 100.0
	respuestas.empezar("ayuda")
	comprobar(respuestas.sin_avanzar == 0.0, "y pedir ayuda también")

	print("Telemetría")
	var eventos: Array = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta)).eventos
	var ayudas: Array = eventos.filter(func(e): return e.evento == "ayuda_pedida")
	comprobar(ayudas.size() >= 5 and ayudas[0].datos.puzle == "puerta_codigo" and int(ayudas[0].datos.nivel) == 1, "se anota cada vez que pide ayuda, con el puzle y el nivel (%d)" % ayudas.size())
	var elegidas: Array = eventos.filter(func(e): return e.evento == "opcion_elegida")
	comprobar(elegidas.size() >= 8 and elegidas[0].datos.conversacion == "a1_inicio" and elegidas[0].datos.actitud == "duda", "cada opción elegida, con su actitud")
	var conversaciones: Array = eventos.filter(func(e): return e.evento == "conversacion")
	comprobar(conversaciones.any(func(e): return e.datos.id == "ayuda:puerta_codigo:2"), "qué conversación salió (la ayuda con su nivel)")

	_terminar()


# Revisa todas las conversaciones y ayudas: pasos que existen y se alcanzan, 2 o 3
# opciones, actitudes válidas, sin género y con las frases de la historia.
func _revisar_textos() -> void:
	print("Los textos (companero_dialogos.gd)")
	var todas: Dictionary = CompaneroDialogos.CONVERSACIONES.duplicate()
	todas["menu"] = CompaneroDialogos.menu(CompaneroDialogos.OTRA_COSA)
	todas["recuerdo_puzle"] = CompaneroDialogos.de_recuerdo("Viste los números. Sabía que podías.")
	var problemas: Array = []
	var frases: Array = []
	for id: String in todas:
		var pasos: Dictionary = todas[id].pasos
		var alcanzados := {"inicio": true}
		for nombre: String in pasos:
			frases.append_array(pasos[nombre].dice)
			var opciones: Array = pasos[nombre].get("opciones", [])
			if not opciones.is_empty() and (opciones.size() < 2 or opciones.size() > 3):
				problemas.append("%s/%s tiene %d opciones" % [id, nombre, opciones.size()])
			for opcion: Dictionary in opciones:
				frases.append(opcion.texto)
				if opcion.has("va"):
					alcanzados[opcion.va] = true
					if not pasos.has(opcion.va):
						problemas.append("%s/%s va a un paso que no existe: %s" % [id, nombre, opcion.va])
				elif not opcion.has("empieza"):
					problemas.append("%s/%s: una opción no va a ningún lado" % [id, nombre])
				if not opcion.actitud in ["acerca", "duda", "aleja"]:
					problemas.append("%s/%s: actitud desconocida" % [id, nombre])
		for nombre: String in pasos:
			if not alcanzados.has(nombre):
				problemas.append("%s/%s no se alcanza nunca" % [id, nombre])
		if todas[id].has("requiere") and not todas[id].requiere in ["pidio_paz", "dijo_miedo", "llegaron_cortados"]:
			problemas.append("%s requiere una marca que nadie pone" % id)
	comprobar(problemas.is_empty(), "todos los pasos existen, se alcanzan y tienen 2 o 3 opciones %s" % [problemas])
	for acto in [1, 2, 3]:
		var del_acto: Array = todas.values().filter(func(c): return c.acto == acto)
		comprobar(del_acto.filter(func(c): return c.momento == "inicio_acto").size() == 1, "el Acto %d tiene su saludo" % acto)
		comprobar(del_acto.filter(func(c): return c.momento == "general").size() >= 3, "y al menos 3 conversaciones para \"¿Podemos hablar?\"")
	var largas := todas.values().filter(func(c): return c.momento == "general" and c.pasos.values().any(func(p): return p.has("opciones") and p != c.pasos.inicio))
	comprobar(largas.size() >= 6, "varias conversaciones tienen más de un intercambio (%d)" % largas.size())
	for puzle: String in ["puerta_codigo", "habitacion_cerrada", "platos", "cuadro"]:
		comprobar(CompaneroDialogos.AYUDA[puzle].size() == 4, "la ayuda del puzle \"%s\" tiene 4 niveles" % puzle)
	for puzle: String in CompaneroDialogos.AYUDA:
		frases.append_array(CompaneroDialogos.AYUDA[puzle])
	frases.append_array(CompaneroDialogos.AYUDA_CUADRO_COMPLETO + CompaneroDialogos.AYUDA_CUADRO_LINEA_AZUL + CompaneroDialogos.SIN_CHARLA)
	for tono: String in CompaneroDialogos.SALUDOS:
		frases.append_array(CompaneroDialogos.SALUDOS[tono])
	var con_genero: Array = []
	for frase: String in frases:
		if frase in CompaneroDialogos.DE_LA_HISTORIA:
			continue   # tal cual de la historia
		for palabra in frase.to_lower().replace(".", " ").replace(",", " ").replace("?", " ").replace("¿", " ").replace("(", " ").replace(")", " ").split(" "):
			if palabra in CON_GENERO:
				con_genero.append(frase)
	comprobar(con_genero.is_empty(), "ninguna frase marca género %s" % [con_genero])
	var faltan: Array = CompaneroDialogos.DE_LA_HISTORIA.filter(func(f): return not f in frases)
	comprobar(faltan.is_empty(), "están todas las frases de la historia %s" % [faltan])


func _charlas_en_orden() -> Array:
	var copia: Dictionary = respuestas._hechas.duplicate()
	var ids: Array = []
	while true:
		var id: String = respuestas.siguiente_charla()
		if id == "":
			break
		ids.append(id)
		respuestas._hechas[id] = true
	respuestas._hechas = copia
	return ids


# Abre el chat, elige la primera opción hasta que vuelve el menú y lo cierra.
func _conversar_y_cerrar() -> void:
	chat.abrir()
	for i in 6:
		await _opciones()
		if chat.conversacion == "menu":
			break
		chat.elegir(0)
	chat.cerrar()


func _opciones() -> void:
	await _hasta(func(): return not chat.escribiendo and chat.caja_opciones.get_child_count() > 0, 5.0)


func _ultimo() -> String:
	var del_companero: Array = chat.mensajes.filter(func(m): return m.de == "companero")
	return del_companero[-1].texto if del_companero.size() else ""


func _dijo(texto: String) -> bool:
	return chat.mensajes.any(func(m): return m.texto == texto)


func _textos_de_opciones() -> Array:
	return chat.caja_opciones.get_children().map(func(b): return b.text.substr(3))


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


func _tecla_numero(tecla: Key) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.pressed = true
	Input.parse_input_event(evento)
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
