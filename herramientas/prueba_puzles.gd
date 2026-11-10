extends SceneTree

# Prueba automática del Acto I (tareas 1.4 y 1.5, con la exploración ampliada):
# juega el acto dos veces, una siguiendo al Compañero y otra a las voces.
#   godot --headless --path . --script res://herramientas/prueba_puzles.gd
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const CENTRO := Vector2(7.0, 6.0)
const CARPETA_TELEMETRIA := "user://prueba_puzles"
const NORTE := 0.0
const OESTE := 90.0
const SUR := 180.0
const ESTE := 270.0

var fallas := 0
var total := 0
var escena: Node
var jugador: CharacterBody3D
var estado: Node
var telemetria: Node


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	telemetria = root.get_node("Telemetria")
	telemetria.carpeta = CARPETA_TELEMETRIA
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _camino_del_companero()
	await _camino_de_las_voces()
	_terminar()


# ------------------------------------------------------------------
# primera partida: siguiendo al Compañero
# ------------------------------------------------------------------

func _camino_del_companero() -> void:
	await _cargar()
	print("Primera partida: siguiendo al Compañero")
	var dormitorio := _puerta("dormitorio")
	comprobar(not dormitorio.abierta, "la puerta del dormitorio empieza cerrada")
	await _ir_a(Vector2(8.5, 9.5), OESTE)
	await _mirar_y_usar(dormitorio.hoja)
	comprobar(dormitorio.abierta, "con E se abre")

	print("Exploración: cosas para mirar")
	var cama: Node3D = escena.get_node("acto_1_objetos/cama")
	await _ir_a(Vector2(9.0, 10.3), NORTE)
	await _mirar_y_usar(cama)
	comprobar(_aviso().contains("cama de hospital"), "la cama: \"%s\"" % _aviso())
	comprobar(_ultimo_pensamiento() == "b1_quedarse", "y suena un pensamiento")
	for nombre in ["bano", "armario", "estudio"]:
		comprobar(not _puerta(nombre).abierta, "la puerta del %s empieza cerrada (se descubre al abrirla)" % nombre)

	print("Puzle 1: los números están repartidos por el piso")
	var puzle_1: Node3D = escena.get_node("puzle_1")
	var cuartos := {"3": "dormitorio", "8": "bano", "1": "estudio", "5": "pasillo"}
	for dato in puzle_1.NUMEROS:
		comprobar(_cuarto(Vector2(dato[2], dato[3])) == cuartos[dato[1]], "el %s está en el %s" % [dato[1], cuartos[dato[1]]])
	comprobar(_cuarto(Vector2(puzle_1.CALENDARIO.x, puzle_1.CALENDARIO.y)) == "estudio", "el calendario detenido está en el estudio")
	comprobar(puzle_1.codigo_del_calendario() == "3158", "el orden del calendario da 3158")
	var companero: Node3D = escena.get_node("companero")
	for caso in [["dormitorio", Vector2(12.6, 10.0), "ventana_dormitorio"], ["baño", Vector2(4.5, 6.25), "espejo_bano"],
			["estudio", Vector2(3.0, 10.8), "ventana_estudio_norte"], ["pasillo", Vector2(6.75, 9.3), "espejo_pasillo"]]:
		await _ir_a(caso[1], SUR)
		jugador.get_node("camara_pivot").rotation.x = deg_to_rad(80)
		await _segundos(1.0)
		comprobar(companero.actual == _superficie(caso[2]) and companero.gesto_actual() != "ninguno",
				"en el %s el Compañero mira hacia el número (%s, %s)" % [caso[0], companero.actual.name if companero.actual else "ninguna", companero.gesto_actual()])
	var estudio := _puerta("estudio")
	await _ir_a(Vector2(6.75, 10.5), OESTE)
	await _mirar_y_usar(estudio.hoja)
	comprobar(estudio.abierta, "la puerta del estudio se abre")
	await _ir_a(Vector2(1.0, 10.6), NORTE)
	await _mirar_y_usar(escena.get_node("acto_1_objetos/escritorio"))
	comprobar(_aviso().contains("Mensajes sin contestar"), "el escritorio: \"%s\"" % _aviso())

	print("La nota del escritorio (el orden del puzle 1)")
	var nota: Node3D = escena.get_node("acto_1_objetos/nota")
	await _mirar_a(nota.global_position)
	comprobar(_pista() == "[E] Leer la nota", "entre las hojas y los libros hay una nota: \"%s\"" % _pista())
	await _usar()
	comprobar(nota.esta_abierta and nota.panel.visible and jugador.bloqueado, "con E se abre la hoja y el personaje se queda quieto")
	var cuento: String = nota.hoja.text
	var orden := ["sol", "hoja", "gota", "luna"].map(func(palabra): return cuento.find(palabra))
	var ordenado := orden.duplicate()
	ordenado.sort()
	comprobar(not orden.has(-1) and orden == ordenado, "el cuento nombra sol, hoja, gota y luna en ese orden")
	comprobar(not cuento.contains("3") and not cuento.contains("8"), "no dice ningún número")
	comprobar(nota.hoja.get_theme_font("font").resource_path.ends_with("caveat.ttf"), "está escrita con la letra a mano (Caveat)")
	await _tecla("interact")
	await _segundos(0.1)
	comprobar(not nota.esta_abierta and not jugador.bloqueado, "con E se deja la nota")
	comprobar(_eventos().any(func(e): return e.evento == "nota_leida"), "la telemetría anota que se leyó")

	var puerta_1 := _puerta("puzle_1")
	await _ir_a(Vector2(6.75, 5.8), SUR)
	await _mirar_y_usar(puerta_1.hoja)
	comprobar(not puerta_1.abierta and _aviso().contains("cerrada"), "la puerta con código no abre: \"%s\"" % _aviso())
	var teclado: StaticBody3D = escena.get_node("puzle_1/teclado")
	await _mirar_y_usar(teclado)
	comprobar(teclado.esta_abierto and jugador.bloqueado, "con E se abre el teclado")
	await _segundos(1.7)
	comprobar(_ultimo_pensamiento() == "a1_cumpleanos", "suena \"Siempre usas la misma clave. Tu cumpleaños.\"")
	_teclear(teclado, "1234")
	comprobar(not puerta_1.abierta and teclado.mensaje.text == "No abre.", "un código equivocado no abre")
	_teclear(teclado, "3158")
	await _segundos(0.8)
	comprobar(puerta_1.abierta and estado.historial[-1].camino == "companero", "3158 abre: camino del Compañero")
	comprobar(estado.lucidez == 10.0, "la lucidez sube a 10")
	comprobar(companero.gesto_actual() == "ninguno", "el Compañero deja de señalar los números")

	print("La pulsera (tecla Q)")
	Input.action_press("pulsera")
	await _segundos(0.4)
	comprobar(jugador.muneca_levantada and jugador.muneca.visible and jugador.muneca.get_node("texto_pulsera").text.contains("20/06"),
			"con Q se levanta la muñeca y se lee 20/06")
	var mano: MeshInstance3D = jugador.muneca.get_node_or_null("mano_pulsera")
	comprobar(mano != null and mano.mesh is ArrayMesh and mano.mesh.get_surface_count() >= 3,
			"es una mano de verdad (objetos.glb), con la manga y la pulsera")
	# el texto, delante de la pulsera (hacia la cámara) y no tapado por la muñeca
	var texto: Label3D = jugador.muneca.get_node("texto_pulsera")
	var camara: Camera3D = jugador.get_node("camara_pivot/camara")
	var desde := camara.global_position
	var caja_mano := mano.global_transform * mano.get_aabb() if mano else AABB()
	comprobar(caja_mano.has_point(texto.global_position) or caja_mano.grow(0.01).has_point(texto.global_position),
			"el texto queda sobre la muñeca")
	comprobar(texto.global_position.distance_to(desde) < (mano.global_transform * Vector3(0.0, 0.06, 0.0)).distance_to(desde) + 0.002 if mano else false,
			"y del lado que mira a la cámara (se puede leer)")
	Input.action_release("pulsera")
	await _segundos(0.4)
	comprobar(not jugador.muneca.visible, "al soltar Q la muñeca baja y se esconde")

	print("Puzle 2: la sala, la copia y la cocina")
	await _ir_a(Vector2(6.75, 6.0), SUR)
	await _caminar("forward", 1.3)
	comprobar(_en_plano().y < 3.5, "se pasa al recibidor")
	var sala := _puerta("sala")
	await _ir_a(Vector2(6.7, 2.5), OESTE)
	await _mirar_y_usar(sala.hoja)
	comprobar(not sala.abierta and _aviso().contains("llave"), "la sala está cerrada con llave")
	await _segundos(1.2)
	comprobar(_ultimo_pensamiento() == "a1_hazlo_tu", "suena \"No necesitas a nadie. Hazlo tú.\"")
	await _ir_a(Vector2(6.75, 3.8), NORTE)
	await _segundos(1.0)
	comprobar(companero.actual == _superficie("vidrio_sala") and companero.gesto_actual() == "mirar_abajo",
			"el Compañero, en el vidrio de la sala, mira hacia el mueble")
	await _ir_a(Vector2(6.6, 3.55), NORTE)
	await _mirar_y_usar(escena.get_node("puzle_2/copia_llave"))
	comprobar(estado.tiene_objeto("copia_llave") and estado.tiene("siguio_pista_companero"),
			"debajo del mueble está la copia: siguió la pista del Compañero")
	await _elegir_en_inventario("copia_llave")
	await _ir_a(Vector2(6.7, 2.5), OESTE)
	await _mirar_a(sala.hoja.global_position)
	comprobar(_pista() == "[E] Abrir", "la copia no es de la sala: la puerta solo dice \"%s\"" % _pista())
	var cocina := _puerta("cocina")
	await _ir_a(Vector2(6.8, 2.5), ESTE)
	await _mirar_a(cocina.hoja.global_position)
	comprobar(_pista() == "[E] Usar la copia de la llave", "la copia es de la cocina: \"%s\"" % _pista())
	await _usar()
	comprobar(cocina.abierta and not estado.tiene_objeto("copia_llave"), "la cocina se abre y la copia se gasta")

	print("El gancho del armario")
	var armario := _puerta("armario")
	await _ir_a(Vector2(6.75, 8.25), OESTE)
	await _mirar_y_usar(armario.hoja)
	comprobar(armario.abierta, "la puerta del armario se abre")
	await _ir_a(Vector2(4.6, 8.0), OESTE)
	await _mirar_y_usar(escena.get_node("puzle_2/gancho"))
	comprobar(estado.tiene_objeto("gancho"), "en el armario, junto a las batas, está el gancho")
	await _abrir_la_sala_con_el_gancho(sala)
	comprobar(sala.abierta and estado.historial[-1].camino == "companero",
			"la sala se abre con el gancho, pero cuenta como Compañero porque siguió su pista")
	comprobar(estado.acto == 2 and estado.lucidez == 30.0, "empieza el Acto II con lucidez 30 (%s)" % estado.lucidez)
	comprobar(estado.indice_confianza() == 2, "índice de confianza +2")

	print("Cierre del Acto I")
	await _caminar("forward", 1.5)
	await _segundos(1.0)
	comprobar(estado.tiene("cierre_acto_1") and _pensamientos_dichos().has("a1_manana_sales"),
			"al entrar a la sala: \"Ya casi estás mejor. Mañana sales.\"")
	comprobar(companero.actual == _superficie("ventana_sala"), "el Compañero aparece en la ventana grande")

	await _el_recuerdo()

	print("Telemetría")
	var nombres := _eventos().map(func(e): return e.evento)
	comprobar(nombres.has("mirar") and nombres.has("recuerdo") and nombres.count("objeto_tomado") >= 3,
			"anota lo que se mira, el recuerdo y los objetos tomados")


# ------------------------------------------------------------------
# segunda partida: siguiendo a las voces
# ------------------------------------------------------------------

func _camino_de_las_voces() -> void:
	await _cargar()
	print("Segunda partida: siguiendo a las voces que ayudan")
	var teclado: StaticBody3D = escena.get_node("puzle_1/teclado")
	await _ir_a(Vector2(6.75, 5.8), SUR)
	await _mirar_y_usar(teclado)
	_teclear(teclado, "2006")
	await _segundos(0.2)
	comprobar(_puerta("puzle_1").abierta and estado.historial[-1].camino == "voces_ayudan", "2006 abre: camino de las voces")
	comprobar(estado.lucidez == 5.0 and estado.niebla_activa(), "la lucidez sube solo 5 y el mundo se nubla")

	print("Sin la copia, la cocina sigue cerrada")
	var cocina := _puerta("cocina")
	await _ir_a(Vector2(6.8, 2.5), ESTE)
	await _mirar_y_usar(cocina.hoja)
	comprobar(not cocina.abierta, "la cocina no abre sin su llave")

	print("El gancho, sin seguir la pista del Compañero")
	await _ir_a(Vector2(6.75, 8.25), OESTE)
	await _mirar_y_usar(_puerta("armario").hoja)
	await _ir_a(Vector2(4.6, 8.0), OESTE)
	await _mirar_y_usar(escena.get_node("puzle_2/gancho"))
	var sala := _puerta("sala")
	await _abrir_la_sala_con_el_gancho(sala)
	comprobar(sala.abierta and estado.historial[-1].camino == "voces_ayudan", "con el gancho y sin la copia: camino de las voces")
	comprobar(estado.acto == 2 and estado.lucidez == 30.0, "igual empieza el Acto II con lucidez 30")
	comprobar(estado.indice_confianza() == -2, "índice de confianza -2")
	await _segundos(1.3)
	comprobar(_pensamientos_dichos().count("aqui_estas_bien") == 2, "las voces felicitan las dos veces")

	print("El recuerdo es para todos")
	await _ir_a(Vector2(6.75, 2.5), OESTE)
	await _caminar("forward", 1.5)
	var recuerdo: Node3D = escena.get_node("recuerdo")
	recuerdo.duracion = 0.5
	await _ir_a(Vector2(1.4, 6.6), NORTE)
	await _mirar_y_usar(recuerdo.disparador)
	comprobar(estado.tiene("recuerdo_ultima_salida"), "también ocurre siguiendo a las voces")


# Con el gancho en la mano: sacar la llave por debajo de la puerta y abrir con ella.
func _abrir_la_sala_con_el_gancho(sala: Node3D) -> void:
	await _elegir_en_inventario("gancho")
	await _ir_a(Vector2(6.7, 2.5), OESTE)
	await _mirar_a(sala.hoja.global_position)
	comprobar(_pista() == "[E] Meter el gancho por debajo de la puerta", "con el gancho en la mano: \"%s\"" % _pista())
	await _usar()
	comprobar(estado.tiene_en_mano("llave_sala") and _aviso().contains("Sacaste la llave"), "la llave queda en la mano")
	comprobar(_pista() == "[E] Usar la llave de la sala", "la puerta: \"%s\"" % _pista())
	await _usar()


func _el_recuerdo() -> void:
	print("El recuerdo de la última vez que salió")
	var recuerdo: Node3D = escena.get_node("recuerdo")
	recuerdo.duracion = 3.0
	var entorno: Environment = escena.get_node("ambiente").environment
	var color_antes := entorno.ambient_light_color
	await _ir_a(Vector2(1.4, 6.6), NORTE)
	await _mirar_a(recuerdo.disparador.global_position + Vector3(0, 0.5, 0))
	comprobar(_pista() == "[E] Mirar", "en el comedor, el abrigo y las bolsas: \"%s\"" % _pista())
	await _usar()
	await _segundos(1.5)
	var puerta_entrada: Node3D = escena.get_node("apartamento").find_child("Puerta_entrada*", true, false)
	comprobar(recuerdo.activo and recuerdo.escena_del_recuerdo.visible and not puerta_entrada.visible,
			"el lugar cambia: la puerta de entrada está abierta, con luz de afuera")
	comprobar(entorno.ambient_light_color.r > entorno.ambient_light_color.b + 0.1, "la luz se vuelve cálida, de tarde")
	comprobar(escena.get_node("pensamientos").sonando() == 0 and companero_oculto(), "los pensamientos callan y el Compañero no aparece")
	var antes := _en_plano()
	await _caminar("back", 0.5)
	comprobar(_en_plano().distance_to(antes) > 0.5, "se puede caminar dentro del recuerdo")
	await _segundos(3.5)
	comprobar(not recuerdo.activo and puerta_entrada.visible and not recuerdo.escena_del_recuerdo.visible,
			"al terminar se oye la puerta cerrarse y todo vuelve al hospital")
	comprobar(entorno.ambient_light_color.is_equal_approx(color_antes), "la luz vuelve a la de antes")
	comprobar(escena.get_node("pensamientos").ambiente_activo and escena.get_node("companero").modo_automatico,
			"vuelven los pensamientos y el Compañero")
	await _ir_a(Vector2(1.4, 6.6), NORTE)
	await _mirar_a(recuerdo.disparador.global_position + Vector3(0, 0.5, 0))
	await _usar()
	comprobar(not recuerdo.activo and _aviso().contains("abrigo"), "ocurre una sola vez: después solo se describe")


func companero_oculto() -> bool:
	return escena.get_node("companero").actual == null


# En qué cuarto del piso 1 está un punto del plano.
func _cuarto(p: Vector2) -> String:
	if p.x >= 7.5 and p.y >= 8.0:
		return "dormitorio"
	if p.x >= 3.0 and p.x <= 6.0 and p.y >= 5.0 and p.y <= 7.5:
		return "bano"
	if p.x <= 6.0 and p.y >= 9.0:
		return "estudio"
	if p.x >= 6.0 and p.x <= 7.5:
		return "pasillo"
	return "otro"


func _pista() -> String:
	return jugador.get_node("hud/pista").text


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _cargar() -> void:
	if escena:
		escena.queue_free()
		await process_frame
	estado.reiniciar()
	telemetria.activa = true
	telemetria.iniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	jugador = escena.get_node("jugador")
	escena.get_node("pensamientos").ambiente_activo = false
	await _segundos(0.5)


func _puerta(nombre: String) -> Node3D:
	return escena.get_node("puertas/" + nombre)


func _superficie(nombre: String) -> Node3D:
	return escena.get_node("superficies/" + nombre)


func _aviso() -> String:
	return escena.get_node("interfaz").aviso.text


func _en_mano() -> String:
	return escena.get_node("interfaz").en_mano.text


# Abre el inventario con Tab, hace clic en la casilla del objeto y lo cierra.
func _elegir_en_inventario(objeto: String) -> void:
	await _tecla("inventario")
	var inventario: Node = escena.get_node("inventario")
	inventario.grilla.get_node(objeto).pressed.emit()
	await _tecla("inventario")


func _tecla(accion: String) -> void:
	var tecla := InputEventAction.new()
	tecla.action = accion
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await process_frame
	await process_frame
	var soltar := InputEventAction.new()
	soltar.action = accion
	Input.parse_input_event(soltar)
	await process_frame


func _teclear(teclado: Node, codigo: String) -> void:
	for digito in codigo:
		teclado.escribir(digito)


func _eventos() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta)).eventos


func _pensamientos_dichos() -> Array:
	return _eventos().filter(func(e): return e.evento == "pensamiento").map(func(e): return e.datos.frase)


func _ultimo_pensamiento() -> String:
	var dichos := _pensamientos_dichos()
	return dichos[-1] if not dichos.is_empty() else ""


# Gira al jugador y su cámara para mirar un punto.
func _mirar_a(punto: Vector3) -> void:
	var camara: Camera3D = jugador.get_node("camara_pivot/camara")
	var hacia := punto - camara.global_position
	jugador.rotation = Vector3(0, atan2(-hacia.x, -hacia.z), 0)
	jugador.get_node("camara_pivot").rotation.x = atan2(hacia.y, Vector2(hacia.x, hacia.z).length())
	await _segundos(0.1)


func _mirar_y_usar(objeto: Node3D) -> void:
	await _mirar_a(objeto.global_position)
	await _usar()


func _usar() -> void:
	Input.action_press("interact")
	await process_frame
	await process_frame
	Input.action_release("interact")
	await _segundos(0.8)


func _ir_a(punto: Vector2, grados: float, alto := 0.0) -> void:
	jugador.global_position = Vector3(punto.x - CENTRO.x, alto + 0.05, CENTRO.y - punto.y)
	jugador.rotation = Vector3(0, deg_to_rad(grados), 0)
	jugador.get_node("camara_pivot").rotation.x = 0.0
	jugador.velocity = Vector3.ZERO
	await _segundos(0.1)


func _caminar(accion: String, segundos: float) -> void:
	jugador.get_node("camara_pivot").rotation.x = 0.0
	Input.action_press(accion)
	await _segundos(segundos)
	Input.action_release(accion)
	await _segundos(0.2)


func _en_plano() -> Vector2:
	return Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)


func _segundos(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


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
