extends SceneTree

# Prueba automática de la capa real, la sala y la penumbra (tarea 1.9):
#   godot --headless --path . --script res://herramientas/prueba_capa_real.gd

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var capa: Node3D
var mundo: Node
var jugador: CharacterBody3D


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena.get_node("pensamientos").ambiente_activo = false
	capa = escena.get_node("capa_real")
	mundo = escena.get_node("lucidez_mundo")
	jugador = escena.get_node("jugador")
	await _cuadros(5)

	print("La sala del Acto I (historia)")
	var objetos := escena.get_node("acto_1_objetos")
	for nombre in ["taza_vieja", "planta_marchita", "foto"]:
		var objeto: Node3D = objetos.get_node_or_null(nombre)
		comprobar(objeto != null and objeto.visible and objeto.has_method("interactuar"), "está %s desde el inicio y se puede mirar con E" % nombre)
	comprobar("No se distinguen las caras" in objetos.get_node("foto").descripcion, "la foto tiene personas que no se distinguen")
	var detalles := escena.get_node("detalles_hogar")
	comprobar(detalles.get_node_or_null("planta") == null and detalles.get_node_or_null("cuadro") == null, "ya no hay planta verde ni paisaje")

	print("Materiales del apartamento")
	var con_shader := 0
	var tipos := {}
	for malla: MeshInstance3D in escena.get_node("apartamento").find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var material := malla.get_surface_override_material(i)
			if material is ShaderMaterial and material.shader.resource_path == "res://scripts/apartamento.gdshader":
				con_shader += 1
				tipos[material.get_shader_parameter("tipo")] = true
	comprobar(tipos.size() == 4, "paredes, piso, techo y escalera usan apartamento.gdshader (%d superficies)" % con_shader)

	print("Acto I: solo el hospital")
	capa.aplicar_ya()
	comprobar(capa.capa == 0.0, "la capa real no se ve")
	comprobar(not escena.get_node("capa_real/platos").visible and not escena.get_node("capa_real/cartas").visible, "ni platos ni cartas")
	comprobar(escena.get_node("capa_real/cartas").get_child_count() == capa.CARTAS, "hay %d cartas preparadas para el Acto III" % capa.CARTAS)

	print("Acto II: empieza leve y crece con la lucidez")
	estado.empezar_acto(2)
	await _cuadros(2)
	comprobar(capa.capa < 0.1, "el cambio es suave (%.3f)" % capa.capa)
	capa.aplicar_ya()
	comprobar(is_equal_approx(capa.capa, capa.CAPA_INICIO_ACTO_2), "al empezar el Acto II: %.2f" % capa.capa)
	comprobar(escena.get_node("capa_real/platos").visible and capa.objetos_visibles() == 1.0, "se ven los platos y las cartas")
	estado.lucidez = 45.0
	capa.aplicar_ya()
	var media: float = capa.capa
	comprobar(media > capa.CAPA_INICIO_ACTO_2 and media < capa.CAPA_FIN_ACTO_2, "con más lucidez se ve más (%.2f)" % media)
	estado.resolver_puzle("platos", "voces_ayudan")   # niebla
	estado.lucidez = 45.0
	capa.aplicar_ya()
	comprobar(capa.capa < media * 0.5, "con la niebla se esconde (%.2f)" % capa.capa)
	estado._process(estado.DURACION_NIEBLA)
	capa.aplicar_ya()
	comprobar(absf(capa.capa - media) < 0.01, "y vuelve cuando pasa")
	capa.forzar(1.0)
	capa.aplicar_ya()
	comprobar(capa.capa == 1.0, "el puzle de las dos capas la puede fijar")
	capa.soltar()
	capa.aplicar_ya()
	comprobar(absf(capa.capa - media) < 0.01, "y soltar")
	var recuerdo := escena.get_node("recuerdo")
	recuerdo.activo = true
	capa.aplicar_ya()
	comprobar(capa.capa == 0.0, "en el recuerdo no se ve")
	recuerdo.activo = false

	print("Cuartos apagados: penumbra")
	jugador.global_position = Vector3(8.2 - 7.0, 0.05, 6.0 - 10.0)   # en el dormitorio
	var foco: Node3D = escena.get_node("luces/piso_1/dormitorio")
	await physics_frame
	mundo.aplicar_ya()
	var entorno: Environment = escena.get_node("ambiente").environment
	comprobar(mundo.penumbra == 0.0 and is_equal_approx(entorno.tonemap_exposure, 1.0), "con el foco encendido, luz normal")
	foco.encendido = false
	mundo.aplicar_ya()
	comprobar(mundo.penumbra == 1.0, "al apagar el foco del cuarto hay penumbra")
	comprobar(entorno.tonemap_exposure < 0.7 and entorno.tonemap_exposure > 0.3, "más oscuro, pero nunca negro (%.2f)" % entorno.tonemap_exposure)
	jugador.global_position = Vector3(6.75 - 7.0, 0.05, 6.0 - 6.0)   # en el pasillo
	mundo.aplicar_ya()
	comprobar(mundo.penumbra == 0.0, "en el pasillo (encendido) no, aunque el dormitorio siga apagado")
	jugador.global_position = Vector3(8.2 - 7.0, 0.05, 6.0 - 10.0)
	foco.encendido = true
	mundo.aplicar_ya()
	comprobar(mundo.penumbra == 0.0, "al prenderlo vuelve la luz")

	_terminar()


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
