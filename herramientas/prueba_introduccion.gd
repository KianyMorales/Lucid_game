extends SceneTree

# Prueba automática de la introducción (introduccion.gd): el personaje despierta
# en la cama, se sienta, se levanta mareado y se pregunta dónde está.
#   godot --headless --path . --script res://herramientas/prueba_introduccion.gd

var fallas := 0
var total := 0
var escena: Node
var jugador: CharacterBody3D
var estado: Node
var guardado: Node


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	guardado = root.get_node("Guardado")
	estado.reiniciar()

	print("Solo en una partida nueva")
	await _cargar()
	comprobar(not escena.has_node("introduccion") and not jugador.bloqueado, "sin pasar por el menú (o al continuar), no hay introducción")
	var ruta_antes: String = guardado.ruta
	guardado.ruta = "user://prueba_introduccion_partida.json"
	guardado.activo = true   # en las pruebas no guarda: aquí sí, en un archivo aparte
	guardado.en_curso = true
	guardado._por_aplicar = {"nueva": true}
	await _cargar()
	await _cuadros(3)
	var intro: Node = escena.get_node_or_null("introduccion")
	comprobar(intro != null and intro.activa, "con «Empezar», el personaje despierta en la cama")
	guardado.en_curso = false
	guardado.activo = false
	guardado.ruta = ruta_antes
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prueba_introduccion_partida.json"))
	if intro == null:
		_terminar()
		return

	print("Despierta")
	var camara: Camera3D = jugador.get_node("camara_pivot/camara")
	var de_pie: Transform3D = intro._de_pie
	_ir_a(intro, 0.2)
	comprobar(jugador.bloqueado, "mientras despierta, no se mueve")
	comprobar(is_equal_approx(intro._efecto.get_shader_parameter("parpado"), 1.0) and intro._texto.text == "", "empieza con los ojos cerrados (pantalla negra)")
	_ir_a(intro, 3.0)
	var adelante := -camara.global_basis.z
	comprobar(adelante.y > 0.9, "acostado, mirando el techo (%.2f)" % adelante.y)
	comprobar(camara.global_position.y < 1.2 and camara.global_position.distance_to(escena.get_node("acto_1_objetos/cama").global_position) < 1.4,
			"con la cabeza en la cama (altura %.2f)" % camara.global_position.y)
	comprobar(intro._texto.text == "¿Dónde estoy?" and intro._texto.modulate.a > 0.5, "se pregunta: \"%s\"" % intro._texto.text)
	comprobar(intro._efecto.get_shader_parameter("borroso") > 0.6, "todo se ve borroso")
	var bostezo := _sonando(intro, "bostezo_1")
	comprobar(bostezo is AudioStreamPlayer and bostezo.playing, "al abrir los ojos, un bostezo")
	comprobar(bostezo != null and bostezo.pitch_scale > 1.05 and bostezo.volume_db <= -10.0 and bostezo.bus == intro.BUS_BOSTEZOS,
			"más bajo, un poco más agudo y apagado (para que no tenga género)")
	var bus := AudioServer.get_bus_index(intro.BUS_BOSTEZOS)
	comprobar(bus >= 0 and AudioServer.get_bus_effect(bus, 0) is AudioEffectLowPassFilter, "(el filtro que lo apaga)")
	var inventario: Node = escena.get_node("inventario")
	inventario.abrir()
	comprobar(not inventario.esta_abierto, "el inventario no se abre mientras despierta")

	print("Se sienta, mareado")
	_ir_a(intro, 7.0)
	var cama: Node = _sonando(intro, "cama_rechina")
	comprobar(cama is AudioStreamPlayer3D and cama.playing and cama.global_position.distance_to(escena.get_node("acto_1_objetos/cama").global_position) < 1.0,
			"al sentarse, la cama rechina (en la cama)")
	comprobar(intro._texto.text == "Me da vueltas la cabeza.", "\"%s\"" % intro._texto.text)
	comprobar(intro._efecto.get_shader_parameter("doble") > 0.1, "la vista se ve doble")
	comprobar(_mareo_maximo(intro, camara) > deg_to_rad(1.5), "y la cabeza se mece un poco (mareo, hasta %.1f°)" % rad_to_deg(_mareo_maximo(intro, camara)))
	_ir_a(intro, 8.9)
	var adelante_sentado := -camara.global_basis.z
	comprobar(adelante_sentado.y < 0.6 and camara.global_position.y > 1.0, "se sienta y mira el cuarto (%.2f)" % adelante_sentado.y)

	print("Se levanta")
	_ir_a(intro, 11.0)
	_ir_a(intro, 11.6)
	comprobar(intro.sonados.size() == intro.SONIDOS.size() and _sonando(intro, "bostezo_2") != null,
			"al levantarse, la cama rechina otra vez y ya de pie, otro bostezo")
	comprobar(intro.get_children().filter(func(n): return n.has_meta("segundo") and String(n.name).contains("cama")).size() == 2, "(dos veces la cama)")
	comprobar(intro._texto.text == "¿Cuánto tiempo dormí?", "\"%s\"" % intro._texto.text)
	_ir_a(intro, 13.5)
	comprobar(camara.global_position.distance_to(de_pie.origin) < 0.15 and intro._efecto.get_shader_parameter("borroso") < 0.05,
			"queda de pie junto a la cama, ya sin borroso")
	var pensamientos: Node = escena.get_node("pensamientos")
	comprobar(not pensamientos._primera_dicha and pensamientos._segundos_primera >= intro.DURACION,
			"el primer susurro espera a que termine (%.0f s)" % pensamientos._segundos_primera)
	intro.tiempo = intro.DURACION - 0.01
	await _cuadros(3)
	comprobar(not is_instance_valid(intro) or not intro.activa, "a los %d segundos termina" % intro.DURACION if is_instance_valid(intro) else "a los 14 segundos termina")
	comprobar(not jugador.bloqueado, "y el jugador toma el control")
	comprobar(jugador.camara_pivot.position.is_equal_approx(Vector3(0, 1.6, 0)) and jugador.camara_pivot.rotation.is_zero_approx(),
			"la cámara vuelve a su lugar, derecha")
	await _cuadros(2)
	comprobar(not escena.has_node("introduccion") and root.find_children("pantalla_introduccion", "", true, false).is_empty(), "y la pantalla de la introducción se va")
	comprobar(AudioServer.get_bus_index(Introduccion.BUS_BOSTEZOS) < 0, "y el filtro de los bostezos también")

	print("Con «Reducir parpadeos», sin vaivén")
	var ajustes: Node = root.get_node("Ajustes")
	var reducir_antes: bool = ajustes.reducir_parpadeos
	ajustes.reducir_parpadeos = true
	var otra: Node = Introduccion.empezar_en(escena)
	_ir_a(otra, 7.0)
	comprobar(_mareo_maximo(otra, camara) < deg_to_rad(0.1) and otra._efecto.get_shader_parameter("doble") == 0.0, "la cabeza no se mece ni se ve doble")
	otra.terminar()
	ajustes.reducir_parpadeos = reducir_antes

	print("Los textos")
	comprobar(Introduccion.FRASES.all(func(f): return f[2] in ["¿Dónde estoy?", "Me da vueltas la cabeza.", "¿Cuánto tiempo dormí?"]), "las tres frases aprobadas")
	_terminar()


func _cargar() -> void:
	if escena:
		escena.queue_free()
		await process_frame
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	jugador = escena.get_node("jugador")
	await _cuadros(3)


# Cuánto se inclina la cabeza por el mareo (el ángulo más grande entre la cámara
# y la pose sin mareo), entre los segundos 5 y 9.
func _mareo_maximo(intro: Node, camara: Camera3D) -> float:
	var mayor := 0.0
	for i in 12:
		var t := 5.2 + i * 0.3
		_ir_a(intro, t)
		var sin_mareo: Transform3D = intro._acostado.interpolate_with(intro._sentado, Introduccion._suave((t - 5.0) / 4.0))
		mayor = maxf(mayor, camara.global_basis.get_rotation_quaternion().angle_to(sin_mareo.basis.get_rotation_quaternion()))
	return mayor


# Lleva la introducción a ese segundo y la pone como va.
func _ir_a(intro: Node, t: float) -> void:
	intro.tiempo = t
	intro._aplicar()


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


# El sonido de la introducción que está sonando con ese archivo (o null).
func _sonando(intro: Node, nombre: String) -> Node:
	for hijo in intro.get_children():
		if hijo.has_meta("segundo") and String(hijo.name).contains(nombre):
			return hijo
	return null
