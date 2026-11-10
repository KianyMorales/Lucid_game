extends Node

# Guardar y continuar la partida (tarea 5.0), autoload "Guardado".
#
# Se guarda solo, con cada avance (02/11/2026: no importa dónde, nada de lo
# hecho se pierde): al empezar la partida, al empezar cada acto, al resolver cada
# puzle, cada vez que se anota algo nuevo (una bandera de GameState: un sentido,
# las cartas, el candado...), al tomar o dejar un objeto, cada 30 segundos (dónde
# está la persona), al abrir la pausa y al salir (también con la X de la
# ventana). También en el Acto III. No hay guardado manual.
# - En el empujón del celular (puzle 6) se guarda el lugar donde termina, en el
#   pasillo: nunca queda encerrada en el dormitorio.
# - Después de llegar al final no se guarda más (queda como terminada).
# - El avance a medias del puzle 4 también se guarda (04/11/2026): dónde está el
#   cuadro, los pedazos y dónde quedaron, cómo está armado el plano y por dónde va
#   en cada línea. Se guarda al aparecer un pedazo, al moverlo en el plano y al
#   pasar por un punto de una línea.
# - Lo que se pierde al salir es solo lo que el juego no anota: el avance a medias
#   dentro de los otros puzles (las cartas elegidas sin terminar el orden...).
#
# El archivo es un JSON en la carpeta de datos del juego:
#   Windows: %APPDATA%\Godot\app_userdata\LUCID\partida.json
# Para borrarlo a mano, se borra ese archivo (los datos del estudio están aparte,
# en la carpeta "telemetria", y no se tocan).
#
# Qué se guarda: lo de GameState (acto, puzles con su camino, lucidez, confianza,
# banderas e inventario), dónde estaba la persona en el punto de guardado, qué
# puertas quedaron abiertas o sin llave, qué mensajes cortados llegaron, lo que
# el Compañero recuerda de las conversaciones y el ID anónimo de la telemetría
# (para que al continuar los datos sigan juntos). No se guarda: la niebla, la
# conversación que se ve en el chat ni el avance a medias dentro de los otros puzles.
#
# Si el archivo está dañado o es de otra versión, no se borra: se le cambia el
# nombre a partida_danada.json y el menú ofrece empezar de nuevo.

const VERSION := 1
const DANADA := "danada"
const VIEJA := "vieja"

var ruta := "user://partida.json"
# false en las pruebas automáticas (godot --script ...): no tocan la partida de verdad
var activo := true
# true desde que se elige Empezar o Continuar en el menú: solo entonces se guarda
var en_curso := false
# lo que falló al leer la partida ("", DANADA o VIEJA)
var problema := ""

# cada cuánto se guarda dónde está la persona, aunque no pase nada
var segundos_entre_guardados := 30.0

var _por_aplicar := {}       # la partida que se está continuando, hasta que el mundo esté listo
var _guardado_pendiente := ""
var _desde_el_ultimo := 0.0


func _ready() -> void:
	if OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s"):
		activo = false
	var estado := _estado()
	estado.acto_cambio.connect(func(numero): guardar_pronto("acto_%d" % numero))
	estado.puzle_resuelto.connect(func(puzle, _camino): guardar_pronto("puzle_" + puzle))
	estado.bandera_marcada.connect(func(bandera): guardar_pronto(bandera))
	estado.objetos_cambio.connect(func(): guardar_pronto("objetos"))
	estado.final_alcanzado.connect(_al_terminar)
	get_tree().node_added.connect(_al_agregar_nodo)


# Cada tanto, aunque no pase nada: dónde está la persona. Con la pausa abierta no
# corre (el juego está detenido).
func _process(delta: float) -> void:
	_desde_el_ultimo += delta
	if _desde_el_ultimo >= segundos_entre_guardados:
		_desde_el_ultimo = 0.0
		guardar_pronto("camino")


# ------------------------------------------------------------------
# leer la partida
# ------------------------------------------------------------------

# La partida guardada, o {} si no hay o no se puede usar (ver "problema").
func leer() -> Dictionary:
	problema = ""
	if not FileAccess.file_exists(ruta):
		return {}
	var datos = _json(FileAccess.get_file_as_string(ruta))
	if not datos is Dictionary or not datos.get("estado") is Dictionary:
		problema = DANADA
	elif datos.get("version") != float(VERSION):
		problema = VIEJA
	if problema != "":
		_apartar_archivo()
		return {}
	return datos


# Hay una partida para continuar (guardada, que se puede leer y no terminada).
func hay_partida() -> bool:
	var datos := leer()
	return not datos.is_empty() and not datos.get("terminada", false)


# El archivo que no se pudo leer queda aparte (no se pierde) y deja lugar a una partida nueva.
func _apartar_archivo() -> void:
	var apartado := ruta.get_basename() + "_danada.json"
	if FileAccess.file_exists(apartado):
		DirAccess.remove_absolute(apartado)
	DirAccess.rename_absolute(ruta, apartado)


# ------------------------------------------------------------------
# empezar y continuar (los llama el menú de inicio)
# ------------------------------------------------------------------

# Partida nueva: borra la guardada, deja GameState como al empezar y empieza
# una sesión nueva de la telemetría (ID nuevo).
func empezar_de_nuevo() -> void:
	borrar()
	_estado().reiniciar()
	var telemetria := _telemetria()
	if telemetria and telemetria.activa:
		telemetria.iniciar()
	en_curso = true
	_por_aplicar = {"nueva": true}


# Sigue la partida guardada: GameState queda como estaba (antes de armar el
# mundo) y la telemetría sigue con el mismo ID. El resto (dónde estaba la
# persona, las puertas, los puzles...) se pone cuando el mundo está listo.
func continuar() -> bool:
	var datos := leer()
	if datos.is_empty():
		return false
	_estado().reiniciar()
	_estado().restaurar(datos.estado)
	var telemetria := _telemetria()
	if telemetria and telemetria.activa:
		var id_guardado: String = str(datos.get("telemetria_id", ""))
		if id_guardado != "":
			telemetria.reanudar(id_guardado)
		else:
			telemetria.iniciar()
	en_curso = true
	_por_aplicar = datos
	return true


func borrar() -> void:
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)


# Cuándo se empezó la partida guardada (para el aviso del menú: "Si no la empezaste tú...").
func fecha_de_inicio(datos: Dictionary) -> String:
	var fecha: String = str(datos.get("empezada_utc", ""))
	if fecha.length() < 10:
		return ""
	var partes := fecha.substr(0, 10).split("-")
	return "%s/%s" % [partes[2], partes[1]] if partes.size() == 3 else ""


# ------------------------------------------------------------------
# guardar
# ------------------------------------------------------------------

func guardar_pronto(punto: String) -> void:
	if not _se_puede_guardar():
		return
	# al final del cuadro, para que el puzle termine de abrir su puerta antes de
	# guardar (y si en un cuadro pasan varias cosas, se guarda una sola vez)
	if _guardado_pendiente == "":
		_guardar_al_final_del_cuadro.call_deferred()
	_guardado_pendiente = punto


func _guardar_al_final_del_cuadro() -> void:
	var punto := _guardado_pendiente
	_guardado_pendiente = ""
	if _se_puede_guardar():
		guardar(punto)


# Guarda ya (la pausa, al abrirse y al salir del juego).
func guardar_ahora(punto: String) -> void:
	if _se_puede_guardar():
		guardar(punto)


# Solo con una partida en curso, con el mundo ya puesto como estaba y antes del
# final (al llegar, queda guardada como terminada y no se toca más).
func _se_puede_guardar() -> bool:
	return activo and en_curso and _por_aplicar.is_empty() and not _estado().tiene("final")


# Guarda la partida ahora, con el nombre del punto de guardado.
func guardar(punto: String, terminada := false) -> bool:
	var mundo := _mundo()
	var anterior := _leer_sin_apartar()
	var telemetria := _telemetria()
	var datos := {
		"version": VERSION,
		"punto": punto,
		"terminada": terminada,
		"empezada_utc": anterior.get("empezada_utc", Time.get_datetime_string_from_system(true)),
		"guardada_utc": Time.get_datetime_string_from_system(true),
		"telemetria_id": telemetria.id if telemetria else "",
		"estado": _estado().datos_guardado(),
	}
	if mundo:
		datos.merge(datos_del_mundo(mundo))
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo guardar la partida en %s" % ruta)
		return false
	archivo.store_string(JSON.stringify(datos, "\t"))
	archivo.close()
	if telemetria:
		telemetria.registrar("partida_guardada", {"punto": punto, "terminada": terminada})
	return true


# Al llegar al final, la partida queda guardada como terminada: el menú ya no
# ofrece continuarla (la próxima vez se empieza de nuevo, con un ID nuevo).
# TODO (tarea 4.4): marcarla después del epílogo y del cuestionario posterior.
func _al_terminar() -> void:
	if activo and en_curso:
		guardar("final", true)


func _leer_sin_apartar() -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var datos = _json(FileAccess.get_file_as_string(ruta))
	return datos if datos is Dictionary else {}


# Lo que se guarda del mundo: dónde está la persona, las puertas, los mensajes
# cortados, lo que recuerda el Compañero y el avance del puzle 4.
func datos_del_mundo(mundo: Node) -> Dictionary:
	var datos := {}
	var jugador: Node3D = mundo.get_node_or_null("jugador")
	if jugador:
		var p := jugador.global_position
		# en medio del empujón del celular: donde termina (puzle_6.gd)
		var puzle_6 := get_tree().get_first_node_in_group("puzle_6")
		if puzle_6 and mundo.is_ancestor_of(puzle_6) and puzle_6.lugar_al_guardar() != Vector3.INF:
			p = puzle_6.lugar_al_guardar()
		datos["jugador"] = {"posicion": [p.x, p.y, p.z], "giro": jugador.rotation.y,
				"mirada": jugador.get_node("camara_pivot").rotation.x}
	var puertas := {}
	for puerta in get_tree().get_nodes_in_group("puertas"):
		if mundo.is_ancestor_of(puerta):
			puertas[str(mundo.get_path_to(puerta))] = {"con_llave": puerta.con_llave, "abierta": puerta.abierta}
	datos["puertas"] = puertas
	var cortados := get_tree().get_first_node_in_group("mensajes_cortados")
	if cortados:
		datos["mensajes_cortados"] = cortados.llegados
	var chat := mundo.get_node_or_null("chat")
	if chat:
		datos["companero"] = chat.respuestas.datos_guardado()
	var puzle_4 := get_tree().get_first_node_in_group("puzle_4")
	if puzle_4 and mundo.is_ancestor_of(puzle_4):
		datos["puzle_4"] = puzle_4.datos_guardado()
	return datos


# ------------------------------------------------------------------
# poner el mundo como estaba
# ------------------------------------------------------------------

# Cuando el mundo (escenas/principal.tscn) entra al juego.
func _al_agregar_nodo(nodo: Node) -> void:
	if nodo.name == "principal" and nodo.get_parent() == get_tree().root:
		_al_empezar_el_mundo.call_deferred(nodo)


func _al_empezar_el_mundo(mundo: Node) -> void:
	if not activo:
		return
	var telemetria := _telemetria()
	# el mundo se abrió sin pasar por el menú (por ejemplo, desde el editor): sin guardar
	if not en_curso:
		if telemetria and telemetria.activa and telemetria.id == "":
			telemetria.iniciar()
		return
	# un cuadro más: los puzles terminan de armarse (los gestos del Compañero van diferidos)
	await get_tree().process_frame
	var datos := _por_aplicar
	_por_aplicar = {}
	if datos.get("nueva", false):
		guardar("inicio")
		# partida nueva: el personaje despierta en la cama (al continuar, no)
		Introduccion.empezar_en(mundo)
	elif not datos.is_empty():
		aplicar_al_mundo(mundo, datos)


# Pone el mundo como estaba en el punto de guardado. GameState ya está restaurado.
func aplicar_al_mundo(mundo: Node, datos: Dictionary) -> void:
	var jugador: Node3D = mundo.get_node_or_null("jugador")
	var donde = datos.get("jugador", {})
	if jugador and donde is Dictionary and donde.get("posicion") is Array and donde.posicion.size() == 3:
		jugador.global_position = Vector3(float(donde.posicion[0]), float(donde.posicion[1]), float(donde.posicion[2]))
		jugador.rotation.y = float(donde.get("giro", 0.0))
		jugador.get_node("camara_pivot").rotation.x = float(donde.get("mirada", 0.0))
		jugador.velocity = Vector3.ZERO
	var puertas = datos.get("puertas", {})
	if puertas is Dictionary:
		for camino in puertas:
			var puerta := mundo.get_node_or_null(NodePath(camino))
			if puerta and puerta.is_in_group("puertas") and puertas[camino] is Dictionary:
				puerta.poner_como_estaba(puertas[camino].get("con_llave", puerta.con_llave) == true,
						puertas[camino].get("abierta", false) == true)
	var cortados := get_tree().get_first_node_in_group("mensajes_cortados")
	var chat := mundo.get_node_or_null("chat")
	if cortados:
		cortados.restaurar(int(datos.get("mensajes_cortados", 0)))
	if chat and datos.get("companero") is Dictionary:
		chat.respuestas.restaurar(datos.companero)
	# cada puzle (y cada objeto que se puede tomar) se pone como quedó, según GameState
	for nodo in get_tree().get_nodes_in_group("restaurable"):
		if mundo.is_ancestor_of(nodo):
			nodo.restaurar()
	# el avance a medias del puzle 4: el cuadro, los pedazos, el plano y las líneas
	var puzle_4 := get_tree().get_first_node_in_group("puzle_4")
	if puzle_4 and mundo.is_ancestor_of(puzle_4) and datos.get("puzle_4") is Dictionary:
		puzle_4.poner_avance(datos.puzle_4)
	# el inventario y la mano se arman con lo que lleva
	_estado().objetos_cambio.emit()
	_estado().en_mano_cambio.emit(_estado().en_mano)


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

# Lee un JSON sin llenar el registro de errores si está dañado (null si no se puede leer).
static func _json(texto: String) -> Variant:
	var lector := JSON.new()
	return lector.data if lector.parse(texto) == OK else null


func _mundo() -> Node:
	var mundo := get_tree().root.get_node_or_null("principal")
	if mundo == null:
		mundo = get_tree().get_first_node_in_group("jugador")
		mundo = mundo.get_parent() if mundo else null
	return mundo


func _estado() -> Node:
	return get_node("/root/GameState")


func _telemetria() -> Node:
	return get_node_or_null("/root/Telemetria")
