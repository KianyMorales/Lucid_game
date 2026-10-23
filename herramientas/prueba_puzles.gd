extends SceneTree

# Prueba automática de los puzles 1 y 2 (tareas 1.4 y 1.5): juega el Acto I
# dos veces, una por el camino del Compañero y otra por el de las voces que ayudan.
#   godot --headless --path . --script res://herramientas/prueba_puzles.gd
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const CENTRO := Vector2(7.0, 6.0)
const CARPETA_TELEMETRIA := "user://prueba_puzles"
const NORTE := 0.0
const OESTE := 90.0
const SUR := 180.0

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
	print("Primera partida: el camino del Compañero")
	var dormitorio := _puerta("dormitorio")
	comprobar(not dormitorio.abierta, "la puerta del dormitorio empieza cerrada")
	await _ir_a(Vector2(8.5, 9.5), OESTE)
	await _mirar_y_usar(dormitorio.hoja)
	comprobar(dormitorio.abierta, "con E se abre")

	print("Puzle 1: la puerta con código")
	# mirando hacia el sur: así no está mirando la superficie anterior y el Compañero se cambia enseguida
	await _ir_a(Vector2(6.75, 9.3), SUR)
	await _segundos(1.0)
	var companero: Node3D = escena.get_node("companero")
	comprobar(companero.actual == _superficie("espejo_pasillo") and companero.gesto_actual() == "mirar_derecha",
			"el Compañero, en el espejo del pasillo, mira hacia el calendario")
	comprobar(escena.get_node("puzle_1").codigo_del_calendario() == "3158",
			"el orden del calendario con los números de las paredes da 3158")
	var puerta_1 := _puerta("puzle_1")
	await _ir_a(Vector2(6.75, 5.8), SUR)
	await _mirar_y_usar(puerta_1.hoja)
	comprobar(not puerta_1.abierta and _aviso().contains("cerrada"), "la puerta no abre: \"%s\"" % _aviso())

	var teclado: StaticBody3D = escena.get_node("puzle_1/teclado")
	await _mirar_y_usar(teclado)
	comprobar(teclado.esta_abierto and jugador.bloqueado, "con E se abre el teclado y el personaje queda quieto")
	await _segundos(1.7)
	comprobar(_ultimo_pensamiento() == "a1_cumpleanos", "suena \"Siempre usas la misma clave. Tu cumpleaños.\"")
	_teclear(teclado, "1234")
	comprobar(not puerta_1.abierta and teclado.mensaje.text == "No abre.", "un código equivocado no abre")
	_teclear(teclado, "3158")
	await _segundos(0.8)
	comprobar(puerta_1.abierta and not teclado.esta_abierto and not jugador.bloqueado, "3158 abre la puerta y cierra el teclado")
	comprobar(estado.puzle_esta_resuelto("puerta_codigo") and estado.historial[-1].camino == "companero",
			"el GameState anota el camino del Compañero")
	comprobar(estado.lucidez == 10.0, "la lucidez sube a 10 (%s)" % estado.lucidez)
	comprobar(companero.gesto_actual() == "ninguno", "el Compañero deja de mirar hacia el calendario")

	print("La pulsera (tecla Q)")
	Input.action_press("pulsera")
	await _segundos(0.4)
	var texto_pulsera: String = jugador.muneca.get_node("texto_pulsera").text
	comprobar(jugador.muneca_levantada and jugador.muneca.position.distance_to(jugador.MUNECA_ARRIBA) < 0.01,
			"con Q el personaje levanta la muñeca")
	comprobar(texto_pulsera.contains("20/06") and not texto_pulsera.contains("Nombre"), "la pulsera dice \"%s\", sin nombre" % texto_pulsera.replace("\n", " / "))
	Input.action_release("pulsera")
	await _segundos(0.4)
	comprobar(not jugador.muneca_levantada, "al soltar Q la baja")

	print("Caminar por la puerta abierta")
	await _ir_a(Vector2(6.75, 6.0), SUR)
	await _caminar("forward", 1.3)
	comprobar(_en_plano().y < 3.5, "se pasa del pasillo al recibidor (y = %.2f)" % _en_plano().y)

	print("Puzle 2: la habitación cerrada")
	var sala := _puerta("sala")
	await _ir_a(Vector2(6.7, 2.5), OESTE)
	await _mirar_y_usar(sala.hoja)
	comprobar(not sala.abierta and _aviso().contains("llave"), "la sala está cerrada con llave: \"%s\"" % _aviso())
	await _segundos(1.2)
	comprobar(_ultimo_pensamiento() == "a1_hazlo_tu", "suena \"No necesitas a nadie. Hazlo tú.\"")
	await _ir_a(Vector2(6.75, 3.8), NORTE)
	await _segundos(1.0)
	comprobar(companero.actual == _superficie("vidrio_sala") and companero.gesto_actual() == "mirar_abajo",
			"el Compañero aparece en el vidrio y mira hacia abajo")
	await _ir_a(Vector2(6.6, 3.55), NORTE)
	var copia: Node3D = escena.get_node("puzle_2/copia_llave_sala")
	await _mirar_y_usar(copia)
	comprobar(estado.tiene_objeto("copia_llave_sala") and _aviso().contains("Tab: inventario"),
			"bajo el mueble está la copia de la llave: \"%s\"" % _aviso())
	await _ir_a(Vector2(6.7, 2.5), OESTE)
	await _mirar_y_usar(sala.hoja)
	comprobar(not sala.abierta, "llevarla no alcanza: sin la copia en la mano, la puerta no abre")
	await _elegir_en_inventario("copia_llave_sala")
	comprobar(_en_mano().contains("copia"), "en el inventario se toma la copia en la mano (\"%s\")" % _en_mano())
	await _mirar_a(sala.hoja.global_position)
	comprobar(jugador.get_node("hud/pista").text == "[E] Usar la copia de la llave",
			"mirando la puerta: \"%s\"" % jugador.get_node("hud/pista").text)
	await _usar()
	comprobar(sala.abierta and estado.puzle_esta_resuelto("habitacion_cerrada") and estado.historial[-1].camino == "companero",
			"con la copia en la mano se abre: camino del Compañero")
	comprobar(not estado.tiene_objeto("copia_llave_sala") and _en_mano() == "", "la copia se usó: ya no se lleva y la mano queda vacía")
	comprobar(estado.acto == 2 and estado.lucidez == 30.0, "empieza el Acto II con lucidez 30 (acto %d, %s)" % [estado.acto, estado.lucidez])
	comprobar(estado.indice_confianza() == 2, "índice de confianza +2")

	print("Cierre del Acto I")
	await _caminar("forward", 1.5)
	await _segundos(1.0)
	comprobar(estado.tiene("cierre_acto_1"), "al entrar a la sala se cierra el Acto I")
	comprobar(_pensamientos_dichos().has("a1_manana_sales"), "suena \"Ya casi estás mejor. Mañana sales.\"")
	comprobar(companero.actual == _superficie("ventana_sala"), "el Compañero aparece en la ventana grande (%s)" % (companero.actual.name if companero.actual else "ninguna"))

	print("La cocina")
	var cocina := _puerta("cocina")
	await _ir_a(Vector2(6.8, 2.5), 270.0)
	await _mirar_y_usar(cocina.hoja)
	comprobar(not cocina.abierta, "en el Acto II la cocina sigue cerrada sin su llave")
	estado.dar_objeto("llave_cocina")
	await _mirar_y_usar(cocina.hoja)
	comprobar(not cocina.abierta, "llevar la llave de la cocina no alcanza: tiene que estar en la mano")
	await _elegir_en_inventario("llave_cocina")
	await _mirar_y_usar(cocina.hoja)
	comprobar(cocina.abierta, "con la llave de la cocina en la mano se abre")

	print("Telemetría")
	var eventos := _eventos()
	var nombres := eventos.map(func(e): return e.evento)
	comprobar(nombres.count("codigo_probado") == 2 and nombres.has("objeto_tomado") and nombres.has("pulsera")
			and nombres.has("cierre_acto"), "anota los códigos probados, el objeto tomado, la pulsera y el cierre")


# ------------------------------------------------------------------
# segunda partida: siguiendo a las voces que ayudan
# ------------------------------------------------------------------

func _camino_de_las_voces() -> void:
	await _cargar()
	print("Segunda partida: el camino de las voces que ayudan")
	var teclado: StaticBody3D = escena.get_node("puzle_1/teclado")
	var puerta_1 := _puerta("puzle_1")
	await _ir_a(Vector2(6.75, 5.8), SUR)
	await _mirar_y_usar(teclado)
	_teclear(teclado, "2006")
	await _segundos(0.2)
	comprobar(puerta_1.abierta and estado.historial[-1].camino == "voces_ayudan",
			"el cumpleaños de la pulsera (2006) también abre: camino de las voces")
	comprobar(estado.lucidez == 5.0 and estado.niebla_activa(), "la lucidez sube solo 5 y el mundo se nubla")
	await _segundos(1.2)
	comprobar(_pensamientos_dichos().has("aqui_estas_bien"), "las voces felicitan: \"¿Ves? Aquí estás bien.\"")

	print("El gancho del baño")
	var rendija: Node3D = escena.get_node("puzle_2/rendija")
	comprobar(rendija.texto_pista == "", "sin el gancho, la ranura de la puerta no se puede usar")
	await _ir_a(Vector2(5.0, 7.0), NORTE)
	await _mirar_y_usar(escena.get_node("puzle_2/gancho"))
	comprobar(estado.tiene_objeto("gancho"), "en el baño está el gancho de ropa")
	comprobar(rendija.texto_pista == "", "llevarlo no alcanza: sin el gancho en la mano, la ranura no se puede usar")
	await _elegir_en_inventario("gancho")
	comprobar(_en_mano().contains("gancho"), "en el inventario se toma el gancho en la mano")
	await _ir_a(Vector2(6.75, 2.5), OESTE)
	await _mirar_a(rendija.global_position)
	await _segundos(0.1)
	comprobar(jugador.objeto_mirado() == rendija and jugador.get_node("hud/pista").text.contains("gancho"),
			"mirando abajo de la puerta: \"%s\"" % jugador.get_node("hud/pista").text)
	await _usar()
	await _segundos(1.3)
	var sala := _puerta("sala")
	comprobar(sala.abierta and estado.historial[-1].camino == "voces_ayudan", "con el gancho se saca la llave: camino de las voces")
	comprobar(not is_instance_valid(rendija), "la ranura desaparece y no estorba al pasar")
	comprobar(estado.acto == 2 and estado.lucidez == 30.0, "igual empieza el Acto II con lucidez 30 (acto %d, %s)" % [estado.acto, estado.lucidez])
	comprobar(estado.indice_confianza() == -2, "índice de confianza -2")
	await _ir_a(Vector2(6.75, 2.5), OESTE)
	await _caminar("forward", 1.5)
	comprobar(_en_plano().x < 5.5, "se puede entrar a la sala (x = %.2f)" % _en_plano().x)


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
