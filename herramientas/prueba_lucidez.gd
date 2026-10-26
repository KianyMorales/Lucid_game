extends SceneTree

# Prueba automática de cómo responde el mundo a la lucidez (tarea 1.6):
#   godot --headless --path . --script res://herramientas/prueba_lucidez.gd

const CARPETA_TELEMETRIA := "user://prueba_lucidez"

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var telemetria: Node
var mundo: Node
var entorno: Environment
var companero: Node3D
var detalles: Node3D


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
	mundo = escena.get_node("lucidez_mundo")
	entorno = escena.get_node("ambiente").environment
	companero = escena.get_node("companero")
	detalles = escena.get_node("detalles_hogar")
	await _cuadros(5)

	print("Lucidez 0: el hospital blanco")
	mundo.aplicar_ya()
	comprobar(entorno.fog_enabled and is_equal_approx(entorno.fog_density, mundo.BRUMA_SIN_LUCIDEZ), "hay bruma blanca (%.3f)" % entorno.fog_density)
	comprobar(entorno.adjustment_saturation < 0.5, "los colores están lavados (saturación %.2f)" % entorno.adjustment_saturation)
	comprobar(entorno.adjustment_brightness > 1.05, "todo más blanco (brillo %.2f)" % entorno.adjustment_brightness)
	var lejos: float = companero.distancia_figura()
	comprobar(is_equal_approx(lejos, companero.DISTANCIA_LEJOS), "el Compañero se ve lejos (%.2f)" % lejos)
	comprobar(is_equal_approx(_volumen(), 0.0), "pensamientos al volumen de inicio del acto (%.1f dB)" % _volumen())
	comprobar(not detalles.get_node("manta").visible and not detalles.get_node("cuadro").visible, "no hay detalles de casa")

	print("Sube la lucidez en el Acto I")
	estado.resolver_puzle("puerta_codigo", "companero")   # +10
	await _cuadros(2)
	comprobar(mundo.claridad < 0.1, "el cambio es suave, no de golpe (%.3f)" % mundo.claridad)
	await _segundos(4.0)
	comprobar(absf(mundo.claridad - 0.1) < 0.01, "y llega a la lucidez nueva (%.3f)" % mundo.claridad)
	var cerca: float = companero.distancia_figura()
	comprobar(cerca < lejos, "el Compañero se acerca (%.2f -> %.2f)" % [lejos, cerca])
	comprobar(is_equal_approx(companero.estabilidad, mundo.claridad), "el Compañero recibe la estabilidad para la 1.7")
	comprobar(absf(_volumen() - (-10.0 / 3.0)) < 0.2, "los pensamientos bajan un tercio en el acto (%.1f dB)" % _volumen())
	comprobar(detalles.cuanto_se_ve("manta") > 0.4 and detalles.get_node("manta").visible, "aparece la manta (%.2f)" % detalles.cuanto_se_ve("manta"))
	comprobar(detalles.cuanto_se_ve("taza") == 0.0, "la taza todavía no")

	print("Cada acto empieza con su volumen")
	estado.lucidez = 29.9
	mundo.aplicar_ya()
	comprobar(_volumen() < -9.5, "al final del Acto I casi -10 dB (%.1f dB)" % _volumen())
	estado.empezar_acto(2)
	mundo.aplicar_ya()
	comprobar(is_equal_approx(_volumen(), 0.0), "el Acto II empieza otra vez en 0 dB")
	estado.lucidez = 45.0
	mundo.aplicar_ya()
	comprobar(absf(_volumen() - (-5.0)) < 0.01, "a la mitad del Acto II, -5 dB (%.1f dB)" % _volumen())
	comprobar(detalles.cuanto_se_ve("planta") == 1.0 and detalles.cuanto_se_ve("alfombra") == 1.0, "ya se ven la planta y la alfombra")
	comprobar(detalles.cuanto_se_ve("cuadro") > 0.0 and detalles.cuanto_se_ve("cuadro") < 1.0, "el cuadro va apareciendo (%.2f)" % detalles.cuanto_se_ve("cuadro"))
	var volumen_voz: float = escena.get_node("pensamientos").VOLUMEN_POR_ACTO[2]
	comprobar(volumen_voz > escena.get_node("pensamientos").VOLUMEN_POR_ACTO[1], "y cada acto sigue sonando más fuerte que el anterior")

	print("La niebla de las voces")
	var antes := {"bruma": entorno.fog_density, "brillo": entorno.adjustment_brightness,
			"volumen": _volumen(), "distancia": companero.distancia_figura()}
	estado.resolver_puzle("platos", "voces_ayudan")   # +5 y niebla
	await _cuadros(2)
	comprobar(mundo.niebla < 0.5, "la niebla entra suave, no de golpe (%.3f)" % mundo.niebla)
	await _segundos(4.0)
	comprobar(mundo.niebla > 0.9, "la niebla llega (%.2f)" % mundo.niebla)
	comprobar(entorno.fog_density > antes.bruma + 0.05, "más bruma (%.3f -> %.3f)" % [antes.bruma, entorno.fog_density])
	comprobar(entorno.adjustment_brightness > antes.brillo, "más blanco")
	comprobar(_volumen() > antes.volumen + 3.0, "pensamientos más fuertes (%.1f -> %.1f dB)" % [antes.volumen, _volumen()])
	comprobar(companero.distancia_figura() > antes.distancia, "el Compañero más lejos")
	comprobar(detalles.cuanto_se_ve("cuadro") == 0.0, "los detalles se borran un poco")
	comprobar(estado.lucidez == 50.0, "la lucidez guardada no baja (%.0f)" % estado.lucidez)
	estado._process(estado.DURACION_NIEBLA)   # adelantar el reloj de la niebla
	await _segundos(4.0)
	comprobar(mundo.niebla < 0.01, "la niebla se va")
	comprobar(absf(mundo.claridad - 0.5) < 0.01, "y todo vuelve a la lucidez guardada (%.3f)" % mundo.claridad)

	print("El recuerdo se ve con color, sin bruma")
	var recuerdo := escena.get_node("recuerdo")
	recuerdo.activo = true
	mundo.aplicar_ya()
	comprobar(entorno.fog_density < 0.001 and is_equal_approx(entorno.adjustment_saturation, 1.0), "nítido y con color")
	recuerdo.activo = false

	print("Frases del Compañero")
	comprobar(CompaneroFrases.recuerdo("puerta_codigo", "companero") == "Viste los números. Sabía que podías.", "la frase de la historia está")
	var faltan := 0
	for acto in estado.PUZLES_POR_ACTO:
		for puzle in estado.PUZLES_POR_ACTO[acto]:
			for camino in ["companero", "voces_ayudan"]:
				if CompaneroFrases.recuerdo(puzle, camino) == "":
					faltan += 1
	comprobar(faltan == 0, "hay una frase por cada puzle y camino (faltan %d)" % faltan)
	var con_genero := 0
	for puzle in CompaneroFrases.APROBADAS:
		for camino in CompaneroFrases.APROBADAS[puzle]:
			var frase: String = CompaneroFrases.APROBADAS[puzle][camino]
			for palabra in [" listo", " lista", " solo", " sola", " cansado", " cansada", " perdido", " perdida"]:
				if palabra in frase.to_lower():
					con_genero += 1
	comprobar(con_genero == 0, "ninguna frase marca género")

	print("Telemetría")
	telemetria.guardar()
	var eventos: Array = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta)).eventos
	var momentos: Array = []
	for evento in eventos:
		if evento.evento == "niebla":
			momentos.append(evento.datos.momento)
	comprobar(momentos == ["inicio", "fin"], "se anota cuándo empieza y termina la niebla %s" % [momentos])

	_terminar()


func _volumen() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Pensamientos"))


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
