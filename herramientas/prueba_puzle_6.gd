extends SceneTree

# Prueba automática del comienzo del puzle 6 (tarea 4.6): el celular rechaza a la
# persona, la puerta del dormitorio se cierra con candado y el candado abre con 1203.
#   godot --headless --path . --script res://herramientas/prueba_puzle_6.gd

const CENTRO := Vector2(7.0, 6.0)

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var puzle: Node3D
var puerta: Node3D
var momentos: Node3D
var jugador: CharacterBody3D
var companero: Node3D


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	puzle = escena.get_node("puzle_6")
	puerta = escena.get_node("puertas/dormitorio")
	momentos = escena.get_node("momentos")
	jugador = escena.get_node("jugador")
	companero = escena.get_node("companero")
	await _cuadros(5)

	print("Antes")
	comprobar(not puzle.candado.visible and puzle.candado.texto_pista == "", "en el Acto I no hay candado")
	comprobar(puzle.tomar.texto_pista == "", "en el Acto I el celular no se puede tomar")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
			"puzle_platos": true, "puzle_cuadro": true}})
	puzle.restaurar()
	await _fisica(3)
	comprobar(puzle.tomar.texto_pista == "", "en el Acto III, antes del puzle 5, todavía no se puede tomar")
	estado.resolver_puzle("dos_capas", estado.COMPANERO)
	await _fisica(3)
	comprobar(puzle.tomar.texto_pista == "[E] Tomar el celular", "después del puzle 5 se puede intentar tomar")
	var sobre: Vector3 = puzle.tomar.global_position - momentos.celular.global_position
	comprobar(Vector2(sobre.x, sobre.z).length() < 0.05 and absf(sobre.y - puzle.ALTO_TOMAR / 2.0) < 0.05, "lo que se toma está sobre el celular de la mesita")
	# con el rayo de verdad, desde varios lugares, con el hospital y con la casa
	# (con la casa la mesita es más baja y su choque tapaba el celular)
	var capa: Node = escena.get_node("capa_real")
	puerta.poner_como_estaba(false, true)
	var se_mira := true
	var encima := true
	for valor in [0.0, 0.4, 0.6, 1.0]:
		capa.forzar(valor)
		capa.aplicar_ya()
		await _fisica(2)
		var alto: float = momentos.celular.global_position.y
		var mesita: Node = escena.get_node("muebles/mesita_dormitorio")
		encima = encima and absf(alto - 0.765) < 0.01 and mesita.get_node("hospital").visible and not mesita.has_node("casa")
		for malla: GeometryInstance3D in mesita.get_node("hospital").find_children("*", "GeometryInstance3D", true, false):
			encima = encima and malla.transparency == 0.0
		if valor in [0.4, 0.6]:
			continue
		for lugar in [Vector2(10.45, 10.85), Vector2(10.0, 10.9), Vector2(10.9, 11.0), Vector2(10.45, 10.4)]:
			await _ir_a(lugar)
			await _cuadros(3)
			await _mirar(momentos.celular.global_position)
			se_mira = se_mira and jugador.objeto_mirado() == puzle.tomar
	capa.soltar()
	comprobar(encima, "la mesita del celular nunca cambia (siempre la de hospital) y el celular queda encima, a la misma altura")
	comprobar(se_mira,"se puede mirar el celular desde varios lugares, con el hospital y con la casa")
	comprobar(puzle.tomar.collision_layer & 1 == 0, "lo que se mira para tomarlo no choca con nadie")
	var espacio := jugador.get_world_3d().direct_space_state
	var desde: Vector3 = puzle.candado.global_position + Vector3(-0.4, 0, 0)
	var rayo := PhysicsRayQueryParameters3D.create(desde, puzle.candado.global_position + Vector3(0.4, 0, 0))
	rayo.exclude = [puzle.candado.get_rid()]
	var pared := espacio.intersect_ray(rayo)
	comprobar(not pared.is_empty() and absf(pared.position.x - puzle.candado.global_position.x) < 0.1,
			"el candado está pegado a la pared del pasillo, junto a la puerta")
	comprobar(puzle.candado.global_basis.z.x < -0.9, "el candado mira hacia el pasillo")

	print("El rechazo")
	puerta.poner_como_estaba(false, true)
	await _ir_a(Vector2(10.45, 10.85))
	jugador.look_at(momentos.celular.global_position * Vector3(1, 0, 1) + Vector3(0, jugador.global_position.y, 0))
	puzle.tomar.interactuar()
	await _fisica(2)
	comprobar(estado.tiene("celular_rechazado"), "al intentar tomarlo queda la bandera celular_rechazado")
	comprobar(jugador.bloqueado and puzle.empujando, "la persona pierde el control: la empujan")
	comprobar(_voces_sonando() >= 4, "los pensamientos suenan todos a la vez (%d)" % _voces_sonando())
	comprobar(puzle.tomar.texto_pista == "", "ya no se puede volver a intentar")
	await _fisica(20)
	comprobar(puzle.fuerza_de_la_distorsion() > 0.5, "la pantalla se distorsiona (%.2f)" % puzle.fuerza_de_la_distorsion())
	var inicio := _plano(jugador)
	var mira_al_celular := true
	var cuadros := 0
	while puzle.empujando and cuadros < 400:
		var al_celular := Vector3(momentos.celular.global_position.x - jugador.global_position.x, 0, momentos.celular.global_position.z - jugador.global_position.z).normalized()
		var adelante := -jugador.global_basis.z
		if _plano(jugador).x > 8.0:
			mira_al_celular = mira_al_celular and adelante.dot(al_celular) > 0.9
		await physics_frame
		cuadros += 1
	comprobar(not puzle.empujando, "el empujón termina")
	comprobar(puzle._empujado < puzle.SEGUNDOS_MAXIMO_EMPUJE, "llega empujada, sin trabarse (%.1f s)" % puzle._empujado)
	comprobar(mira_al_celular, "va hacia atrás: mientras se aleja sigue mirando el celular")
	var afuera := _plano(jugador)
	comprobar(afuera.x < 7.1 and afuera.distance_to(Vector2(6.5, 9.5)) < 0.3, "termina en el pasillo, fuera del dormitorio (%.2f, %.2f)" % [afuera.x, afuera.y])
	comprobar(inicio.distance_to(afuera) > 3.0, "la empujaron más de 3 metros (%.1f)" % inicio.distance_to(afuera))
	comprobar(not jugador.bloqueado and jugador.empuje == Vector3.ZERO, "después vuelve a tener el control")
	comprobar(not puerta.abierta and puerta.con_llave and puerta.llave == "codigo", "la puerta se cerró y quedó con candado")
	comprobar(puzle.golpe.playing, "suena el portazo")
	comprobar(puzle.candado.visible and puzle.candado.texto_pista == "[E] Usar el candado", "aparece el candado")
	await _segundos(0.8)
	comprobar(_voz("a3_no_es_para_ti") != null, "\"Eso no es para ti.\"")
	await _segundos(1.0)
	comprobar(puzle.fuerza_de_la_distorsion() == 0.0, "la distorsión se va")
	comprobar(momentos.celular.visible, "el celular sigue del otro lado")
	await _fisica(25)
	puerta.interactuar()
	await _fisica(3)
	comprobar(not puerta.abierta, "la puerta no se abre con la mano")

	print("Paso 1: volver al presente")
	var mundo: Node = escena.get_node("lucidez_mundo")
	var respuestas: Node = escena.get_node("chat").respuestas
	comprobar(puzle.paso() == 1, "después del empujón empieza el paso 1")
	await _fisica(2)
	comprobar(puzle.barra_pensamientos.visible and puzle._etiqueta_barra.text == "Los pensamientos" and puzle.lleno_pensamientos < 0.05, "arriba aparece la barra de los pensamientos, vacía")
	await _segundos(2.0)
	comprobar(puzle.ruido_db() > 6.0, "los pensamientos suenan más fuerte (+%.1f dB)" % puzle.ruido_db())
	var sin_ruido: float = -mundo.BAJA_PENSAMIENTOS_DB * mundo.progreso_en_el_acto() + mundo.SUBE_PENSAMIENTOS_NIEBLA_DB * mundo.niebla
	comprobar(absf(mundo.volumen_pensamientos_db() - sin_ruido - puzle.ruido_db()) < 0.01, "el canal de los pensamientos sube con ese ruido (%.1f dB)" % mundo.volumen_pensamientos_db())
	puzle.candado.interactuar()
	await _fisica(2)
	comprobar(not puzle.candado.esta_abierto and puzle.candado.bloqueado_con == "Los pensamientos no dejan pensar.", "el candado no se puede usar: \"Los pensamientos no dejan pensar.\"")
	await _ir_a(Vector2(6.6, 9.6))
	await _fisica(2)
	comprobar(jugador.freno == puzle.FRENO_CERCA, "cerca de la puerta cuesta acercarse (camina más lento)")
	await _ir_a(Vector2(3.0, 1.5))
	await _fisica(2)
	comprobar(jugador.freno == 1.0 and jugador.camara_pivot.rotation.z == 0.0, "lejos de la puerta, camina normal")
	var ventana: Node3D = escena.get_node("superficies/ventana_sala")
	comprobar(companero.actual == ventana and companero.gesto_actual() == "mirar_abajo", "el Compañero está en la ventana grande de la sala y mira la luz (%s)" % companero.gesto_actual())
	comprobar(respuestas._pistas("celular") == CompaneroDialogos.AYUDA_CELULAR_PASO_1, "la ayuda del Compañero habla de las cosas de la sala")
	comprobar(CompaneroDialogos.AYUDA_CELULAR_PASO_1[0].contains("oler") and CompaneroDialogos.AYUDA_CELULAR_PASO_1[1].contains("taza"),
			"y también de la taza: el café se puede oler (el cuarto sentido)")
	comprobar(puzle.lluvia.playing, "se oye la lluvia contra la ventana oeste")
	# con el rayo de verdad: las tres cosas se pueden mirar, y el vidrio sigue libre
	await _mirar(puzle.alfeizares.mirar.global_position)
	comprobar(jugador.objeto_mirado() == puzle.alfeizares.mirar and jugador.objeto_mirado().texto_pista == "[E] Mirar por la ventana", "\"[E] Mirar por la ventana\", en el alféizar")
	await _mirar(ventana.global_position)
	comprobar(jugador.objeto_mirado() == ventana.cristal, "el vidrio de la ventana sigue siendo del Compañero")
	var planta: Node = escena.get_node("acto_1_objetos/planta_marchita")
	await _ir_a(Vector2(1.3, 1.4))
	await _mirar(planta.global_position + Vector3(0, 0.3, 0))
	comprobar(jugador.objeto_mirado() == planta and planta.texto_pista == "[E] Tocar la tierra", "\"[E] Tocar la tierra\", en la planta marchita")
	await _ir_a(Vector2(1.2, 2.5))
	await _mirar(puzle.alfeizares.escuchar.global_position)
	comprobar(jugador.objeto_mirado() == puzle.alfeizares.escuchar and jugador.objeto_mirado().texto_pista == "[E] Escuchar", "\"[E] Escuchar\", en la ventana oeste")
	var taza: Node = escena.get_node("acto_1_objetos/taza_vieja")
	await _ir_a(Vector2(5.2, 1.3))
	await _mirar(taza.global_position + Vector3(0, 0.65, 0))
	comprobar(jugador.objeto_mirado() == taza and taza.texto_pista == "[E] Oler el café", "\"[E] Oler el café\", en la taza de café")
	puzle.alfeizares.mirar.interactuar()
	await _fisica(3)
	comprobar(estado.tiene("sentido_mirar") and puzle.alfeizares.mirar.texto_pista == "", "mirar por la ventana: se usa una sola vez")
	await _segundos(1.0)
	comprobar(absf(puzle.lleno_pensamientos - 1.0 / 3.0) < 0.05, "cada sentido llena un tercio de la barra (%.2f)" % puzle.lleno_pensamientos)
	comprobar(companero.gesto_actual() == "mirar_derecha", "el Compañero mira hacia la siguiente (%s)" % companero.gesto_actual())
	await _segundos(1.4)
	comprobar(_voz("a3_no_sirve") != null, "\"Esto no sirve de nada.\"")
	planta.interactuar()
	await _fisica(3)
	comprobar(estado.tiene("sentido_tocar") and planta.texto_pista == "[E] Mirar", "tocar la tierra; después la planta vuelve a ser la de antes")
	comprobar(puzle._ruido_buscado() < 3.0 and puzle.paso() == 1, "cada una baja el volumen (%.1f dB)" % puzle._ruido_buscado())
	puzle.alfeizares.escuchar.interactuar()
	await _fisica(3)
	comprobar(puzle.calmado() and puzle.paso() == 2, "con las tres hay silencio: empieza el paso 2")
	comprobar(taza.texto_pista == "[E] Mirar" and not estado.tiene("sentido_oler"), "con tres alcanza: la taza vuelve a ser la de antes")
	comprobar(puzle.barra_llena() and puzle._etiqueta_barra.text == "Los pensamientos se callan." and puzle.barra_pensamientos.visible, "la barra se llena: \"Los pensamientos se callan.\"")
	comprobar(escena.get_node("pensamientos").sonando() == 0, "los pensamientos que sonaban se callan")
	await _segundos(2.5)
	comprobar(puzle.ruido_db() < 1.5, "los pensamientos vuelven a su volumen (+%.1f dB)" % puzle.ruido_db())
	await _segundos(1.5)
	comprobar(not puzle.barra_pensamientos.visible, "y después la barra se va")
	comprobar(companero.modo_automatico and companero.gesto_actual() != "mirar_derecha", "el Compañero vuelve a moverse solo")
	await _ir_a(Vector2(6.6, 9.6))
	await _fisica(2)
	comprobar(jugador.freno == 1.0 and puzle.candado.bloqueado_con == "", "la puerta ya no cuesta y el candado se puede usar")

	print("Paso 2: las cartas y la foto")
	comprobar(respuestas._pistas("celular") == CompaneroDialogos.AYUDA_CELULAR_PASO_2, "la ayuda del Compañero habla de las cartas")
	comprobar(respuestas.nivel_de_ayuda.get("celular", 0) == 0, "y empieza otra vez por la menos clara")
	comprobar(puzle.mirar_cartas.texto_pista == "[E] Mirar las cartas", "las cartas de la entrada se pueden mirar")
	puzle.mirar_cartas.interactuar()
	await _fisica(2)
	var cartas: CanvasLayer = puzle.cartas
	comprobar(cartas.esta_abierto and cartas.visible and jugador.bloqueado, "se abre el panel de las cartas; la persona no se mueve")
	comprobar(_voz("a3_son_cuentas") != null, "\"No las abras. Son cuentas.\"")
	comprobar(not cartas.fecha_visible(1) and not cartas.fecha_visible(4) and not cartas.fecha_visible(6) and cartas.fecha_visible(0), "tres sellos están tapados por el polvo")
	var frases: Array = cartas.find_children("*", "RichTextLabel", true, false)
	var se_notan := frases.size() == 8
	for f: RichTextLabel in frases:
		var palabra: Vector2i = f.get_meta("subrayada", Vector2i.ZERO)
		var raya: Rect2 = cartas.raya_de(f)
		var ancho: float = f.get_theme_font("normal_font").get_string_size(f.get_parsed_text().substr(palabra.x, palabra.y),
				HORIZONTAL_ALIGNMENT_LEFT, -1, f.get_theme_font_size("normal_font_size")).x
		se_notan = se_notan and not "[" in f.text and palabra.y > 0 and is_equal_approx(raya.size.x, ancho)
		se_notan = se_notan and raya.size.y >= 2.0 and raya.position.x >= 0.0 and raya.end.x <= f.size.x + 1.0 and raya.end.y <= f.size.y + 4.0
	comprobar(se_notan, "la palabra subrayada se nota: la palabra normal y debajo una raya gruesa, justo de su ancho y dentro de la frase")
	cartas.limpiar(1)
	comprobar(cartas.fecha_visible(1) and cartas._sellos[1].text == "21 de agosto", "al limpiar el polvo se ve la fecha")
	for carta in [1, 0, 2, 3, 4, 5, 6, 7]:
		cartas.elegir(carta)
	comprobar(not cartas.bien_ordenadas and cartas._mensaje.text == "Así no se lee nada." and not estado.tiene("cartas_ordenadas"), "en otro orden: \"Así no se lee nada.\"")
	cartas.volver_a_empezar()
	comprobar(cartas.elegidas.is_empty(), "se puede volver a empezar")
	for carta in 8:
		cartas.elegir(carta)
	comprobar(cartas.bien_ordenadas and cartas._orden.text == "La clave es el día que nos conocimos" and cartas._mensaje.text == "La clave es el día que nos conocimos.", "de la más vieja a la más nueva: \"La clave es el día que nos conocimos.\"")
	comprobar(estado.tiene("cartas_ordenadas"), "queda la bandera cartas_ordenadas")
	cartas.cerrar()
	await _fisica(2)
	comprobar(not cartas.visible and not jugador.bloqueado, "al cerrar, la persona se mueve otra vez")
	var foto: Node = escena.get_node("acto_1_objetos/foto")
	comprobar(foto.texto_pista == "[E] Dar vuelta la foto", "la foto de la sala se puede dar vuelta")
	foto.interactuar()
	comprobar(estado.tiene("vio_la_foto") and foto.descripcion == "Atrás, escrito a mano: 12 de marzo.", "atrás: \"12 de marzo\"")
	puzle.candado.abrir()
	for d in "0000":
		puzle.candado.escribir(d)
	comprobar(not puerta.abierta and puzle.candado.mensaje.text != "", "con otro número no abre")
	for d in "1203":
		puzle.candado.escribir(d)
	await _fisica(3)
	comprobar(puerta.abierta and not puerta.con_llave, "con 1203 la puerta se abre")
	comprobar(not puzle.candado.visible and not puzle.candado.esta_abierto, "el candado se va")
	await _segundos(0.9)
	comprobar(momentos.momento == 1, "empiezan los tres momentos hacia el celular")

	print("Paso 3: lo que no llegó")
	comprobar(puzle.paso() == 3 and respuestas._pistas("celular") == ["Lee lo que no llegó."], "la ayuda del Compañero: solo \"Lee lo que no llegó.\"")
	comprobar(puzle.tomar.texto_pista == "", "antes de llegar frente al celular no se puede desbloquear")
	momentos._momento_3()
	await _fisica(2)
	comprobar(puzle.tomar.texto_pista == "[E] Desbloquear el celular", "frente al celular: \"[E] Desbloquear el celular\"")
	var desbloqueos := [0]
	puzle.desbloqueado.connect(func(): desbloqueos[0] += 1)
	puzle.tomar.interactuar()
	var clave: StaticBody3D = puzle.contrasena
	comprobar(clave.esta_abierto and clave.letras and jugador.bloqueado, "se abre la pantalla de la contraseña, con letras")
	comprobar(not clave.find_children("*", "VisualInstance3D", false, false).any(func(v): return v.visible), "la contraseña no se ve en el mundo")
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_C
	tecla.pressed = true
	clave._input(tecla)
	comprobar(clave.codigo == "C", "se escribe con las letras del teclado")
	# «Ver el chat»: frente al celular el Compañero no está en ningún vidrio, pero
	# los mensajes cortados se pueden volver a leer (11/11/2026)
	var chat: Node = root.get_tree().get_first_node_in_group("chat")
	chat.poner_cortado("Estoy ce__a.", 1)
	var en_el_hilo: int = chat.mensajes.size()
	var conversacion: String = chat.conversacion
	comprobar(clave.boton_chat != null and clave.boton_chat.text == "Ver el chat", "la contraseña tiene «Ver el chat»")
	clave.boton_chat.pressed.emit()
	await _cuadros(2)
	comprobar(chat.esta_abierto and chat.solo_leer and not clave.panel.visible and chat.layer > clave.panel.layer,
			"abre el chat encima, en lugar de la contraseña")
	comprobar(not chat.caja_opciones.visible and chat.boton_volver.visible and chat.conversacion == conversacion and chat.mensajes.size() == en_el_hilo,
			"solo para leer: sin opciones y sin mensajes nuevos")
	comprobar(chat.lista.get_children().any(func(f): return f.find_children("*", "Label", true, false).any(func(l): return l.text == "Estoy ce__a.")),
			"ahí están los mensajes cortados")
	var esc := InputEventAction.new()
	esc.action = "quit"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _cuadros(3)
	var soltar := InputEventAction.new()
	soltar.action = "quit"
	Input.parse_input_event(soltar)
	await _cuadros(2)
	comprobar(not chat.esta_abierto and clave.esta_abierto and clave.panel.visible and clave.codigo == "C" and jugador.bloqueado,
			"Esc vuelve a la contraseña, con lo que ya se había escrito")
	clave.ver_chat()
	await _cuadros(2)
	chat.boton_volver.pressed.emit()
	await _cuadros(2)
	comprobar(not chat.esta_abierto and clave.panel.visible and chat.caja_opciones.visible and not chat.boton_volver.visible,
			"«Volver» también, y el chat queda como siempre")
	clave.borrar()
	for letra in "CASAS":
		clave.escribir(letra)
	comprobar(clave.mensaje.text == "No es esa." and not estado.puzle_esta_resuelto("celular"), "con otra palabra: \"No es esa.\"")
	for letra in "CERCA":
		clave.escribir(letra)
	await _fisica(2)
	comprobar(estado.puzle_esta_resuelto("celular") and estado.lucidez >= 100.0, "con CERCA se resuelve y la lucidez llega a 100 (%.0f)" % estado.lucidez)
	comprobar(desbloqueos[0] == 1 and not clave.esta_abierto, "avisa que empieza el final")
	comprobar(momentos.momento == 4 and not jugador.carril_activo, "terminan los tres momentos y se suelta el carril")
	comprobar(puzle.paso() == 0 and puzle.tomar.texto_pista == "" and puzle.mirar_cartas.texto_pista == "", "después ya no hay nada más que hacer con las cartas ni con el celular (hasta la llamada del final)")

	print("Reducir parpadeos")
	root.get_node("Ajustes").reducir_parpadeos = true
	puzle._distorsionar(1.0, 0.1)
	comprobar(puzle._distorsion.material.get_shader_parameter("suave") == 1.0, "la distorsión es suave")
	puzle._distorsionar(0.0, 0.1)
	root.get_node("Ajustes").reducir_parpadeos = false
	await _segundos(0.3)

	print("Al restaurar")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_dos_capas": true, "celular_rechazado": true}})
	puzle.restaurar()
	await _fisica(3)
	comprobar(not puerta.abierta and puerta.con_llave and puzle.candado.visible, "si ya la rechazó: la puerta con candado")
	comprobar(puzle.tomar.texto_pista == "", "y el celular no se puede tomar otra vez")
	comprobar(puzle.final_del_juego.etapa == "", "y el final no empezó")
	comprobar(puzle.paso() == 1 and companero.actual == escena.get_node("superficies/ventana_sala"), "y vuelve al paso 1, con el Compañero en la sala")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_dos_capas": true, "celular_rechazado": true,
			"sentido_mirar": true, "sentido_tocar": true, "sentido_escuchar": true, "cartas_ordenadas": true}})
	puzle.restaurar()
	await _fisica(3)
	comprobar(puzle.paso() == 2 and puzle.cartas.bien_ordenadas and puzle.candado.visible, "en el paso 2: las cartas ya ordenadas y el candado")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_dos_capas": true}})
	puerta.poner_como_estaba(false, false)
	puzle.restaurar()
	await _fisica(3)
	comprobar(not puzle.candado.visible and puerta.llave == "", "si no: sin candado")
	puerta.interactuar()
	await _fisica(3)
	comprobar(puerta.abierta, "y la puerta se abre normal")
	print("La taza de café: cualquiera de los cuatro sentidos sirve")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_dos_capas": true, "celular_rechazado": true, "sentido_mirar": true, "sentido_escuchar": true}})
	puzle.restaurar()
	await _fisica(3)
	var la_taza: Node = escena.get_node("acto_1_objetos/taza_vieja")
	comprobar(puzle.paso() == 1 and la_taza.texto_pista == "[E] Oler el café", "con mirar y escuchar hechos, la taza se puede oler")
	la_taza.interactuar()
	await _fisica(3)
	comprobar(estado.tiene("sentido_oler") and puzle.paso() == 2 and puzle.barra_llena() and puzle.candado.bloqueado_con == "", "oler el café es el tercero: la barra se llena y el candado se puede usar")
	_terminar()


func _voces_sonando() -> int:
	var n := 0
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing:
			n += 1
	return n


func _voz(id: String) -> AudioStreamPlayer3D:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return voz
	return null


func _ir_a(en_plano: Vector2) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, 0.05, CENTRO.y - en_plano.y)
	jugador.velocity = Vector3.ZERO
	await _fisica(3)


func _mirar(punto: Vector3) -> void:
	jugador.look_at(Vector3(punto.x, jugador.global_position.y, punto.z))
	var pivote: Node3D = jugador.get_node("camara_pivot")
	var camara: Node3D = pivote.get_node("camara")
	var hacia := punto - camara.global_position
	pivote.rotation.x = atan2(hacia.y, Vector2(hacia.x, hacia.z).length())
	await _fisica(2)
	jugador.rayo.force_raycast_update()


func _plano(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x + CENTRO.x, CENTRO.y - n.global_position.z)


func _segundos(s: float) -> void:
	var fin := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fin:
		await process_frame


func _fisica(n: int) -> void:
	for i in n:
		await physics_frame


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
