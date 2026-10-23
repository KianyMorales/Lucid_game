extends Node

# Registro de datos para el estudio (tarea 1.1), autoload "Telemetria".
#
# Guarda en un archivo JSON local lo que pasa en la partida, con la hora de cada
# cosa, bajo un ID anónimo al azar que se crea al empezar. No guarda nombres,
# correos ni el texto del chat (el plan dice que el texto solo se guarda si el
# consentimiento lo cubre; eso se decide en la tarea 3.6).
#
# El archivo queda en la carpeta de datos del juego:
#   Windows: %APPDATA%\Godot\app_userdata\LUCID\telemetria\lucid_<id>.json
#
# Mientras no exista la pantalla de consentimiento (tarea 3.6), el registro queda
# activo para poder probarlo. Cuando exista, solo se encenderá si la persona acepta.

const FORMATO := 1

var activa := true
var carpeta := "user://telemetria"
var id := ""
var ruta := ""

var _inicio_utc := ""
var _inicio_ms := 0
var _eventos: Array[Dictionary] = []
var _estado: Node


func _ready() -> void:
	# las pruebas automáticas (godot --script ...) no ensucian la carpeta de datos del estudio
	if OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s"):
		activa = false
	if not activa:
		return
	var estado := get_node_or_null("/root/GameState")
	if estado:
		conectar_estado(estado)
	iniciar()


# Cuando el juego se cierra de verdad. (Al tocar la X no se cierra enseguida:
# antes aparece la pantalla de recursos de ayuda, ver pausa.gd.)
func _exit_tree() -> void:
	if id != "":
		registrar("sesion_fin")


# Empieza una sesión nueva: ID nuevo, archivo nuevo.
func iniciar() -> void:
	id = Crypto.new().generate_random_bytes(8).hex_encode()
	ruta = carpeta.path_join("lucid_%s.json" % id)
	_inicio_utc = Time.get_datetime_string_from_system(true)
	_inicio_ms = Time.get_ticks_msec()
	_eventos.clear()
	registrar("sesion_inicio", {"version_juego": ProjectSettings.get_setting("application/config/version", ""),
			"sistema": OS.get_name()})


# Escucha al GameState para anotar las decisiones de los puzles y los cambios de acto.
func conectar_estado(estado: Node) -> void:
	_estado = estado
	estado.camino_elegido.connect(func(puzle, camino, resuelto):
		registrar("camino", {"puzle": puzle, "camino": camino, "resuelto": resuelto,
				"acto": estado.acto, "lucidez": estado.lucidez}))
	estado.acto_cambio.connect(func(numero): registrar("acto", {"numero": numero, "lucidez": estado.lucidez}))
	estado.final_alcanzado.connect(func(): registrar("final"))


# Anota un evento con los segundos desde que empezó la sesión, y guarda el archivo.
func registrar(evento: String, datos := {}) -> void:
	if not activa or id == "":
		return
	_eventos.append({"t": snappedf((Time.get_ticks_msec() - _inicio_ms) / 1000.0, 0.001),
			"evento": evento, "datos": datos})
	guardar()


# Escribe el archivo completo. Es chico, así que se reescribe en cada evento:
# si el juego se cierra de golpe, no se pierde lo anotado.
func guardar() -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo escribir la telemetría en %s" % ruta)
		return
	archivo.store_string(JSON.stringify(contenido(), "\t"))


func contenido() -> Dictionary:
	return {
		"formato": FORMATO,
		"id": id,
		"inicio_utc": _inicio_utc,
		"eventos": _eventos,
		# el resumen de la confianza (conteo por camino e índice), según el GameState
		"estudio": _estado.datos_estudio() if _estado else {},
	}
