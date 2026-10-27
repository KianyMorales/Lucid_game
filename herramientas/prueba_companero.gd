extends SceneTree

# Prueba automática de las superficies y el Compañero (tarea 1.2):
#   godot --headless --path . --script res://herramientas/prueba_companero.gd
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const Superficie := preload("res://scripts/superficie.gd")
const CENTRO := Vector2(7.0, 6.0)
const CARPETA_TELEMETRIA := "user://prueba_companero"
const NORTE := 0.0
const OESTE := 90.0
const SUR := 180.0

var fallas := 0
var total := 0
var escena: Node
var jugador: CharacterBody3D
var companero: Node3D
var telemetria: Node


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	jugador = escena.get_node("jugador")
	companero = escena.get_node("companero")
	_probar.call_deferred()


func _probar() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	telemetria = root.get_node("Telemetria")
	telemetria.activa = true
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.iniciar()
	await _segundos(1.0)

	print("Las superficies")
	var superficies := get_nodes_in_group("superficies")
	var tipos := superficies.map(func(s): return s.tipo)
	comprobar(superficies.size() == 26, "hay 26 superficies en el apartamento, con el vidrio del cuadro del puzle 4 (%d)" % superficies.size())
	comprobar(tipos.count(Superficie.Tipo.ESPEJO) == 3 and tipos.count(Superficie.Tipo.VENTANA) == 21
			and tipos.count(Superficie.Tipo.PANTALLA) == 1, "3 espejos, 21 ventanas y 1 pantalla")

	print("Modo automático: la superficie más cercana que se ve")
	comprobar(companero.actual == _sup("ventana_dormitorio"), "al empezar aparece en la ventana del dormitorio (%s)" % _nombre())
	comprobar(_visibles() == 1, "se ve en una sola superficie a la vez")
	await _ir_a(Vector2(6.75, 9.3), NORTE)
	await _segundos(1.0)
	comprobar(companero.actual == _sup("espejo_pasillo"), "al salir al pasillo se pasa al espejo del pasillo (%s)" % _nombre())
	comprobar(_visibles() == 1, "y deja de verse en la ventana")

	print("Espera a que no lo miren para cambiarse")
	await _ir_a(Vector2(6.75, 9.3), OESTE)
	comprobar(companero.esta_a_la_vista(companero.actual) and not companero.puede_moverse(),
			"si la persona lo está mirando, no se cambia")
	companero._espera = companero.ESPERA_MAX_MIRADO + 0.1
	comprobar(companero.puede_moverse(), "pero si espera más de %d s, se cambia igual" % companero.ESPERA_MAX_MIRADO)
	companero._espera = 0.0
	await _ir_a(Vector2(6.75, 9.3), NORTE)
	comprobar(companero.puede_moverse(), "si no lo mira, se puede cambiar")

	print("Tiempo mirando al Compañero")
	# la mirada empieza al girar hacia el espejo (dentro de _ir_a) y termina al girar hacia otro lado
	var antes: float = companero.tiempo_mirando_total
	await _ir_a(Vector2(6.75, 9.3), OESTE)
	await _segundos(1.0)
	var mirado: float = companero.tiempo_mirando_total - antes
	comprobar(companero.lo_estan_mirando() and abs(mirado - 1.1) < 0.1, "mirándolo 1,1 s, mide %.2f s" % mirado)
	comprobar(jugador.objeto_mirado() == companero.actual.cristal and jugador.get_node("hud/pista").text == "[E] Hablar",
			"aparece \"[E] Hablar\" en su vidrio")
	await _ir_a(Vector2(6.75, 9.3), NORTE)
	await _segundos(0.2)
	mirado = companero.tiempo_mirando_total - antes
	comprobar(not companero.lo_estan_mirando(), "al mirar a otro lado deja de contar")
	var miradas := _eventos("mirada_companero")
	comprobar(miradas.size() >= 1 and abs(float(miradas[-1].datos.segundos) - mirado) < 0.02,
			"la telemetría anota la mirada (%s s)" % (miradas[-1].datos.segundos if miradas.size() else "nada"))

	print("Solo ventanas grandes (como en el Acto II)")
	companero.limitar([Superficie.Tipo.VENTANA], 2.0)
	comprobar(companero.actual == null, "si está en un espejo, se va")
	await _ir_a(Vector2(3.0, 2.5), SUR)
	await _segundos(1.0)
	comprobar(companero.actual == _sup("ventana_sala"), "en la sala aparece en la ventana grande, no en el vidrio chico (%s)" % _nombre())
	var proporcion: float = float(companero.mundo.size.x) / companero.mundo.size.y
	comprobar(abs(proporcion - 2.0 / 1.2) < 0.02, "la imagen se ajusta a la forma de la ventana (%.2f)" % proporcion)

	print("La historia lo manda a una superficie")
	companero.ir_a(_sup("pantalla_tv"))
	await _segundos(1.0)
	comprobar(companero.actual == _sup("pantalla_tv") and not companero.modo_automatico,
			"ir_a() lo lleva a la pantalla del cuarto de TV y ahí se queda")
	comprobar(_visibles() == 1, "sigue viéndose en una sola superficie")
	companero.volver_al_modo_automatico()
	await _segundos(1.0)
	comprobar(companero.actual == _sup("ventana_sala"), "al volver al modo automático regresa a la ventana de la sala (%s)" % _nombre())

	print("En cada habitación aparece en la ventana (o el espejo) más cercana")
	companero.limitar([Superficie.Tipo.ESPEJO, Superficie.Tipo.VENTANA, Superficie.Tipo.PANTALLA])
	# habitación, dónde se para la persona (plano), piso, y la superficie que le queda más cerca
	var cuartos := [
		["sala", Vector2(3.0, 1.3), 0.0, "ventana_sala"],
		["sala, junto a la ventana oeste", Vector2(1.0, 3.0), 0.0, "ventana_sala_oeste"],
		["comedor", Vector2(1.2, 7.0), 0.0, "ventana_comedor"],
		["cocina", Vector2(10.75, 1.3), 0.0, "ventana_cocina"],
		["cocina, junto a la ventana este", Vector2(12.8, 2.5), 0.0, "ventana_cocina_este"],
		["dormitorio", Vector2(12.6, 10.0), 0.0, "ventana_dormitorio"],
		["estudio", Vector2(3.0, 10.8), 0.0, "ventana_estudio_norte"],
		["estudio, junto a la ventana oeste", Vector2(1.0, 10.3), 0.0, "ventana_estudio_oeste"],
		["recibidor", Vector2(6.75, 3.8), 0.0, "vidrio_sala"],
		["pasillo", Vector2(6.75, 9.3), 0.0, "espejo_pasillo"],
		["baño", Vector2(4.5, 6.25), 0.0, "espejo_bano"],
		["pasillo alto", Vector2(6.75, 11.2), 3.0, "ventana_pasillo_alto"],
		["rellano", Vector2(9.0, 6.5), 3.0, "ventana_rellano"],
		["ático", Vector2(3.0, 1.3), 3.0, "ventana_atico_sur"],
		["ático, junto a la ventana oeste", Vector2(1.0, 2.5), 3.0, "ventana_atico_oeste"],
		["baño con bañera", Vector2(4.5, 7.0), 3.0, "espejo_banera"],
		["TV y libros", Vector2(3.0, 11.0), 3.0, "ventana_tv_norte"],
		["TV y libros, junto a la ventana oeste", Vector2(1.0, 10.5), 3.0, "ventana_tv_oeste"],
		["cuarto vacío", Vector2(10.75, 1.3), 3.0, "ventana_vacio_sur"],
		["cuarto vacío, junto a la ventana este", Vector2(12.8, 2.5), 3.0, "ventana_vacio_este"],
		["huéspedes", Vector2(12.8, 10.0), 3.0, "ventana_huespedes_este"],
		["huéspedes, junto a la ventana norte", Vector2(10.75, 11.0), 3.0, "ventana_huespedes_norte"],
	]
	for cuarto in cuartos:
		# mirando al techo: así nunca está mirando la superficie anterior y se puede cambiar enseguida
		await _ir_a(cuarto[1], NORTE, cuarto[2])
		jugador.get_node("camara_pivot").rotation.x = deg_to_rad(80)
		await _segundos(1.0)
		comprobar(companero.actual == _sup(cuarto[3]), "%s: %s (%s)" % [cuarto[0], cuarto[3], _nombre()])
	jugador.get_node("camara_pivot").rotation.x = 0.0

	print("Telemetría")
	comprobar(_eventos("companero_aparece").size() >= 4, "anota cada vez que aparece en una superficie")

	_terminar()


func _terminar() -> void:
	telemetria.activa = false
	telemetria.id = ""
	for archivo in DirAccess.get_files_at(CARPETA_TELEMETRIA):
		DirAccess.remove_absolute(CARPETA_TELEMETRIA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA_TELEMETRIA)
	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


func _sup(nombre: String) -> Node3D:
	return escena.get_node("superficies/" + nombre)


func _nombre() -> String:
	return String(companero.actual.name) if companero.actual else "ninguna"


func _visibles() -> int:
	return get_nodes_in_group("superficies").filter(func(s): return s.presencia > 0.5).size()


func _eventos(nombre: String) -> Array:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta))
	return datos.eventos.filter(func(e): return e.evento == nombre)


# grados: 0 = mirando al norte, 90 = al oeste, 180 = al sur
func _ir_a(punto: Vector2, grados: float, alto := 0.0) -> void:
	jugador.global_position = Vector3(punto.x - CENTRO.x, alto + 0.05, CENTRO.y - punto.y)
	jugador.rotation = Vector3(0, deg_to_rad(grados), 0)
	jugador.velocity = Vector3.ZERO
	await _segundos(0.1)


func _segundos(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)
