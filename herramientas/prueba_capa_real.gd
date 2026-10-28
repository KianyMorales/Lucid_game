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

	print("Acto III: la superposición total (tarea 4.1)")
	var ajustes := root.get_node("Ajustes")
	ajustes.reducir_parpadeos = false
	capa.aplicar_ya()
	comprobar(capa.mezcla == 0.0, "en el Acto II la capa es pareja: sin mezcla con ruido")
	comprobar(capa.capa <= 0.5 + 0.001 and mundo.apartamento_oscuro() == 0.0, "y nunca pasa de la mitad: el apartamento no oscurece el Acto II")
	estado.restaurar({"acto": 3, "lucidez": 70.0})
	var minimo := 1.0
	var maximo := 0.0
	var cambio_mayor := 0.0
	var anterior := -1.0
	for i in 600:   # un minuto, de a 0,1 s
		capa._tiempo = i * 0.1
		var valor: float = capa.capa_buscada()
		minimo = minf(minimo, valor)
		maximo = maxf(maximo, valor)
		if anterior >= 0.0:
			cambio_mayor = maxf(cambio_mayor, absf(valor - anterior) / 0.1)
		anterior = valor
	comprobar(minimo < 0.25 and maximo > 0.75, "sube y baja sola: a veces domina el hospital y a veces el apartamento (%.2f a %.2f)" % [minimo, maximo])
	comprobar(minimo >= 0.14 and maximo <= 0.86, "sin llegar a los extremos")
	comprobar(cambio_mayor < 0.25, "nunca cambia de golpe (como mucho %.2f por segundo)" % cambio_mayor)
	var por_tiempo := [capa.capa_buscada()]
	capa._tiempo = 7.3
	por_tiempo.append(capa.capa_buscada())
	capa._tiempo = 31.0
	por_tiempo.append(capa.capa_buscada())
	comprobar(absf(por_tiempo[0] - por_tiempo[1]) > 0.01 or absf(por_tiempo[1] - por_tiempo[2]) > 0.01, "cambia con el tiempo")
	ajustes.reducir_parpadeos = true
	var minimo_suave := 1.0
	var maximo_suave := 0.0
	var cambio_suave := 0.0
	anterior = -1.0
	for i in 600:
		capa._tiempo = i * 0.1
		var valor: float = capa.capa_buscada()
		minimo_suave = minf(minimo_suave, valor)
		maximo_suave = maxf(maximo_suave, valor)
		if anterior >= 0.0:
			cambio_suave = maxf(cambio_suave, absf(valor - anterior) / 0.1)
		anterior = valor
	comprobar(maximo_suave - minimo_suave < maximo - minimo and cambio_suave < cambio_mayor, "con \"Reducir parpadeos\" el vaivén es más chico y más lento")
	ajustes.reducir_parpadeos = false
	capa.aplicar_ya()
	comprobar(is_equal_approx(capa.mezcla, capa.MEZCLA_ACTO_3), "en el Acto III, la mezcla con ruido: unas zonas muestran más el apartamento que otras")
	comprobar(ProjectSettings.has_setting("shader_globals/capa_mezcla"), "y la variable \"capa_mezcla\" llega a los shaders (está en el proyecto)")
	capa.forzar(1.0)
	capa.aplicar_ya()
	comprobar(capa.capa == 1.0 and capa.mezcla == 0.0, "forzar() detiene el vaivén y la mezcla (el destello, el puzle 5)")
	comprobar(mundo.apartamento_oscuro() == 1.0, "con el apartamento del todo, la imagen se apaga")
	mundo.aplicar_ya()
	var expuesta: float = entorno.tonemap_exposure
	capa.soltar()
	capa._tiempo = 0.0
	capa.aplicar_ya()
	mundo.aplicar_ya()
	comprobar(capa.mezcla > 0.0 and entorno.tonemap_exposure > expuesta, "soltar() los devuelve, y vuelve a haber más luz")
	var codigo: String = load("res://scripts/apartamento.gdshader").code
	comprobar("capa_mezcla" in codigo and "apartamento_piso" in codigo and "apartamento_techo" in codigo and "papel_tapiz" in codigo,
			"el shader tiene el apartamento completo: papel tapiz, piso de madera y techo de yeso")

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
