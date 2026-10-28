extends SceneTree

# Prueba automática de la telemetría (scripts/telemetria.gd):
#   godot --headless --path . --script res://herramientas/prueba_telemetria.gd
# Escribe en una carpeta de prueba aparte y la borra al terminar.

const Telemetria := preload("res://scripts/telemetria.gd")
const EstadoJuego := preload("res://scripts/estado_juego.gd")
const CARPETA := "user://prueba_telemetria"

var fallas := 0
var total := 0


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	var estado: Node = EstadoJuego.new()
	estado.reiniciar()
	print("Apagada si no la enciende el equipo")
	var sin_tocar: Node = Telemetria.new()
	comprobar(not sin_tocar.activa, "viene apagada: el juego no anota nada de quien juega")
	sin_tocar.free()
	comprobar(not Telemetria.encendida_por_el_equipo(PackedStringArray([]), PackedStringArray([])), "sin opciones, sigue apagada")
	comprobar(Telemetria.encendida_por_el_equipo(PackedStringArray([]), PackedStringArray(["--telemetria"])), "con -- --telemetria se enciende (pruebas del equipo)")
	comprobar(not Telemetria.encendida_por_el_equipo(PackedStringArray(["--script", "--telemetria"]), PackedStringArray([])), "en las pruebas automáticas nunca se enciende sola")

	var telemetria: Node = Telemetria.new()
	telemetria.activa = true   # esta prueba la enciende, con su carpeta
	telemetria.carpeta = CARPETA
	telemetria.iniciar()
	telemetria.conectar_estado(estado)

	print("La sesión")
	comprobar(telemetria.id.length() == 16 and telemetria.id.is_valid_hex_number(), "tiene un ID anónimo al azar (%s)" % telemetria.id)
	comprobar(FileAccess.file_exists(telemetria.ruta), "el archivo existe desde el comienzo (%s)" % telemetria.ruta)

	# una partida corta: el Compañero, dos intentos con las voces que confunden, las voces que ayudan
	estado.resolver_puzle("puerta_codigo", EstadoJuego.COMPANERO)
	await _esperar(5)
	estado.resolver_puzle("habitacion_cerrada", EstadoJuego.VOCES_AYUDAN)
	estado.resolver_puzle("platos", EstadoJuego.VOCES_CONFUNDEN)
	estado.resolver_puzle("platos", EstadoJuego.VOCES_CONFUNDEN)
	estado.resolver_puzle("platos", EstadoJuego.COMPANERO)
	telemetria.registrar("luz", {"interruptor": "sala", "encendida": false})

	var datos: Variant = _leer(telemetria.ruta)
	print("El archivo")
	comprobar(datos is Dictionary, "es un JSON válido")
	if not datos is Dictionary:
		_terminar()
		return
	var eventos: Array = datos.eventos
	var nombres := eventos.map(func(e): return e.evento)
	comprobar(datos.id == telemetria.id and datos.formato == 2, "guarda el ID y el formato")
	comprobar(nombres[0] == "sesion_inicio", "empieza con sesion_inicio")
	var caminos := eventos.filter(func(e): return e.evento == "camino")
	comprobar(caminos.size() == 5, "anota las 5 decisiones, también los intentos fallidos (%d)" % caminos.size())
	comprobar(caminos.map(func(e): return e.datos.resuelto) == [true, true, false, false, true],
			"marca cuáles resolvieron el puzle")
	comprobar(nombres.count("acto") == 1, "anota el cambio al Acto II")
	comprobar(nombres[-1] == "luz", "anota el interruptor de la luz")
	var tiempos := eventos.map(func(e): return float(e.t))
	var ordenados := tiempos.duplicate()
	ordenados.sort()
	comprobar(tiempos == ordenados and tiempos[-1] > 0.0, "cada evento tiene su tiempo, en orden (último: %ss)" % tiempos[-1])
	comprobar(datos.estudio.indice_confianza == estado.indice_confianza(),
			"el resumen trae el índice de confianza (%d)" % datos.estudio.indice_confianza)

	print("Privacidad")
	var texto := FileAccess.get_file_as_string(telemetria.ruta).to_lower()
	var prohibidas := ["nombre", "correo", "email", "usuario", "user", OS.get_environment("USERNAME").to_lower()]
	var encontradas := prohibidas.filter(func(p): return p != "" and texto.contains(p))
	comprobar(encontradas.is_empty(), "no hay nombres, correos ni el usuario de la computadora %s" % [encontradas])

	print("Otra sesión")
	var primera: String = telemetria.ruta
	telemetria.iniciar()
	comprobar(telemetria.ruta != primera and FileAccess.file_exists(primera), "una sesión nueva tiene otro ID y no borra la anterior")

	print("Desactivada")
	telemetria.activa = false
	var cuantos: int = _leer(telemetria.ruta).eventos.size()
	telemetria.registrar("luz")
	comprobar(_leer(telemetria.ruta).eventos.size() == cuantos, "si está desactivada no anota nada")

	telemetria.free()
	estado.free()
	_terminar()


func _terminar() -> void:
	# borrar la carpeta de prueba
	for archivo in DirAccess.get_files_at(CARPETA):
		DirAccess.remove_absolute(CARPETA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA)
	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


func _leer(ruta: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(ruta))


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame
