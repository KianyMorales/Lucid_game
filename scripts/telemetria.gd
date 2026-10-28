extends Node

# Registro de lo que pasa en la partida (tarea 1.1), autoload "Telemetria".
#
# APAGADA: LUCID no se usa para un estudio (decisión del 28/10/2026), así que el
# juego no anota nada de quien juega. Solo se enciende si el equipo abre el juego
# con la opción --telemetria, para las pruebas con personas de confianza (por
# ejemplo, para ver dónde se traban en un puzle):
#   godot --path . -- --telemetria        (o LUCID.exe -- --telemetria, ya exportado)
#
# Guarda en un archivo JSON local lo que pasa en la partida, con la hora de cada
# cosa, bajo un ID anónimo al azar que se crea al empezar. No guarda nombres,
# correos ni el texto del chat (en el chat no hay texto libre: son opciones).
#
# El archivo queda en la carpeta de datos del juego:
#   Windows: %APPDATA%\Godot\app_userdata\LUCID\telemetria\lucid_<id>.json
#
# Guardar y continuar (guardado.gd): la sesión no empieza sola. Al elegir
# "Empezar" en el menú empieza una nueva (ID nuevo); con "Continuar" sigue la
# misma partida con el mismo ID y el mismo archivo (reanudar()): así los datos de
# una persona que juega en dos días distintos quedan juntos, marcados como
# "partida continuada". Cada evento dice en qué sesión pasó.

const FORMATO := 2
const OPCION := "--telemetria"

var activa := false
var carpeta := "user://telemetria"
var id := ""
var ruta := ""

var _inicio_utc := ""
var _inicio_ms := 0
var _sesiones: Array[Dictionary] = []   # cuándo empezó cada vez que se jugó
var _eventos: Array[Dictionary] = []
var _estado: Node


func _ready() -> void:
	# las pruebas automáticas (godot --script ...) la encienden ellas mismas, con su carpeta
	activa = encendida_por_el_equipo(OS.get_cmdline_args(), OS.get_cmdline_user_args())
	if not activa:
		return
	var estado := get_node_or_null("/root/GameState")
	if estado:
		conectar_estado(estado)


# Solo con la opción --telemetria, y nunca en las pruebas automáticas.
static func encendida_por_el_equipo(argumentos: PackedStringArray, del_usuario: PackedStringArray) -> bool:
	if argumentos.has("--script") or argumentos.has("-s"):
		return false
	return argumentos.has(OPCION) or del_usuario.has(OPCION)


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
	_sesiones = [{"inicio_utc": _inicio_utc}]
	registrar("sesion_inicio", {"version_juego": ProjectSettings.get_setting("application/config/version", ""),
			"sistema": OS.get_name()})


# Sigue una partida guardada: mismo ID y mismo archivo, con una sesión más.
# Si el archivo de esa partida ya no está (o no se puede leer), sigue con el mismo
# ID en un archivo nuevo: los datos se pueden juntar después por el ID.
func reanudar(id_guardado: String) -> void:
	id = id_guardado
	ruta = carpeta.path_join("lucid_%s.json" % id)
	_eventos.clear()
	_sesiones.clear()
	var anterior := _leer_archivo()
	_inicio_utc = anterior.get("inicio_utc", Time.get_datetime_string_from_system(true))
	for evento in anterior.get("eventos", []):
		if evento is Dictionary:
			_eventos.append(evento)
	for sesion in anterior.get("sesiones", [{"inicio_utc": _inicio_utc}]):
		if sesion is Dictionary:
			_sesiones.append(sesion)
	_sesiones.append({"inicio_utc": Time.get_datetime_string_from_system(true)})
	_inicio_ms = Time.get_ticks_msec()
	registrar("partida_continuada", {"sesion": _sesiones.size(), "archivo_anterior": not anterior.is_empty(),
			"version_juego": ProjectSettings.get_setting("application/config/version", "")})


func sesion() -> int:
	return _sesiones.size()


func _leer_archivo() -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var lector := JSON.new()
	var datos = lector.data if lector.parse(FileAccess.get_file_as_string(ruta)) == OK else null
	return datos if datos is Dictionary and datos.get("id", "") == id else {}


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
	# t: segundos desde que empezó esta sesión
	_eventos.append({"t": snappedf((Time.get_ticks_msec() - _inicio_ms) / 1000.0, 0.001),
			"sesion": maxi(_sesiones.size(), 1), "evento": evento, "datos": datos})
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
		"partida_continuada": _sesiones.size() > 1,
		"sesiones": _sesiones,
		"eventos": _eventos,
		# el resumen de la confianza (conteo por camino e índice), según el GameState
		"estudio": _estado.datos_estudio() if _estado else {},
	}
