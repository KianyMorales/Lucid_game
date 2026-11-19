extends Node

# Modo grabación (19/11/2026), autoload "ModoGrabacion": para grabar el video
# de presentación sin jugar todo de nuevo para llegar a cada parte.
#
# Solo se enciende si se abre el juego con la opción --grabacion:
#   LUCID.exe -- --grabacion
#   godot --path . -- --grabacion
# Sin esa opción no hace nada: quien juega normalmente nunca lo ve.
#
# Teclas (en el menú o jugando):
#   F1  el comienzo: despertar en la cama (Acto I)
#   F2  puzle 1, la puerta con código (Acto I)
#   F3  puzle 2, la habitación cerrada (Acto I)
#   F4  puzle 3, los platos (Acto II)
#   F5  puzle 4, el cuadro que cambia de lugar (Acto II)
#   F6  puzle 5, las dos capas (Acto III)
#   F7  puzle 6, el celular (Acto III)
#   F8  esconder o mostrar la interfaz (la mira, «[E] Abrir», los avisos y lo
#       que se lleva en la mano). El chat, el inventario y lo demás se siguen viendo.
#
# Cada salto arma el apartamento con lo anterior ya resuelto (siguiendo al
# Compañero), las puertas de esos puzles sin llave y el personaje parado cerca
# del puzle. En este modo la partida no se guarda: la partida de verdad queda
# como estaba, y la telemetría sigue apagada como siempre.

const OPCION := "--grabacion"
const CENTRO := Vector2(7.0, 6.0)   # el centro del plano (como en blender_apartamento.py)
const ALTO_PISO_2 := 3.0
const NORTE := 0.0
const OESTE := 90.0
const SUR := 180.0
const ESTE := 270.0

# Lo que ya está resuelto antes de cada puzle (por el camino del Compañero).
const ACTO_I_LISTO := {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
		"siguio_pista_companero": true, "llave_sacada": true}
# lo que pasa en el Acto II, antes del Acto III (los golpes en la puerta, el celular)
const ACTO_II_LISTO := {"puzle_platos": true, "puzle_cuadro": true, "escucho_golpes": true,
		"toco_la_puerta": true, "celular_aparecio": true}

# Cada punto: el estado del juego, las puertas sin llave, dónde aparece el
# personaje (en metros sobre el plano), hacia dónde mira (y si mira un poco
# hacia abajo, en grados) y en qué piso.
var puntos := {
	KEY_F1: {"nombre": "El comienzo", "intro": true,
			"estado": {"acto": 1, "lucidez": 0.0}},
	KEY_F2: {"nombre": "Puzle 1: la puerta con código",
			"estado": {"acto": 1, "lucidez": 0.0},
			"lugar": Vector2(6.75, 6.4), "mira": SUR, "piso": 1},
	KEY_F3: {"nombre": "Puzle 2: la habitación cerrada",
			"estado": {"acto": 1, "lucidez": 10.0, "banderas": {"puzle_puerta_codigo": true}},
			"puertas": ["puzle_1"],
			"lugar": Vector2(7.35, 3.15), "mira": OESTE, "piso": 1},
	KEY_F4: {"nombre": "Acto II · Puzle 3: los platos",
			"estado": {"acto": 2, "lucidez": 40.0, "banderas": ACTO_I_LISTO},
			"puertas": ["puzle_1", "sala", "cocina"],
			"lugar": Vector2(9.4, 2.5), "mira": ESTE, "mirada": -20.0, "piso": 1},
	KEY_F5: {"nombre": "Acto II · Puzle 4: el cuadro",
			"estado": {"acto": 2, "lucidez": 50.0, "banderas": ACTO_I_LISTO.merged({"puzle_platos": true})},
			"puertas": ["puzle_1", "sala", "cocina", "escalera"],
			"lugar": Vector2(6.75, 4.5), "mira": NORTE, "piso": 2},
	# el Acto III empieza dentro del cuarto de TV y libros; al salir al pasillo alto empieza el puzle
	KEY_F6: {"nombre": "Acto III · Puzle 5: las dos capas",
			"estado": {"acto": 3, "lucidez": 70.0, "banderas": ACTO_I_LISTO.merged(ACTO_II_LISTO)},
			"puertas": ["puzle_1", "sala", "cocina", "escalera", "tv_libros"], "abiertas": ["tv_libros"],
			"lugar": Vector2(4.5, 10.5), "mira": ESTE, "piso": 2},
	# en el pasillo, frente al dormitorio, con el celular vibrando adentro
	KEY_F7: {"nombre": "Acto III · Puzle 6: el celular",
			"estado": {"acto": 3, "lucidez": 80.0, "banderas": ACTO_I_LISTO.merged(ACTO_II_LISTO).merged({"puzle_dos_capas": true})},
			"puertas": ["puzle_1", "sala", "cocina", "escalera", "tv_libros"], "abiertas": ["dormitorio"],
			"lugar": Vector2(6.5, 9.0), "mira": ESTE, "piso": 1, "vibra": true},
}

var activo := false
var interfaz_oculta := false
var _saltando := false
var _cartel: CanvasLayer
var _cartel_texto: Label
var _cartel_tween: Tween


func _ready() -> void:
	activo = encendido(OS.get_cmdline_args(), OS.get_cmdline_user_args())
	if not activo:
		set_process_input(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar_cartel()
	_avisar("Modo grabación\nF1–F7: ir a cada parte · F8: esconder la interfaz")


# Solo con la opción --grabacion, y nunca en las pruebas automáticas.
static func encendido(argumentos: PackedStringArray, del_usuario: PackedStringArray) -> bool:
	if argumentos.has("--script") or argumentos.has("-s"):
		return false
	return del_usuario.has(OPCION) or argumentos.has(OPCION)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F8:
		poner_interfaz_oculta(not interfaz_oculta)
		get_viewport().set_input_as_handled()
	elif puntos.has(event.keycode) and not _saltando:
		get_viewport().set_input_as_handled()
		ir_a(event.keycode)


# ------------------------------------------------------------------
# saltar a un punto
# ------------------------------------------------------------------

func ir_a(tecla: int) -> void:
	var punto: Dictionary = puntos[tecla]
	_saltando = true
	get_tree().paused = false
	var guardado := get_node("/root/Guardado")
	guardado.en_curso = false   # en este modo no se guarda nada
	var estado := get_node("/root/GameState")
	estado.reiniciar()
	estado.restaurar(punto.estado)
	get_tree().change_scene_to_file("res://escenas/principal.tscn")
	# el mundo nuevo entra al árbol y sus puzles terminan de armarse
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var mundo := get_tree().current_scene
	if mundo == null or mundo.name != "principal":
		_saltando = false
		return
	if punto.get("intro", false):
		Introduccion.empezar_en(mundo)
	else:
		guardado.aplicar_al_mundo(mundo, datos_del_punto(punto))
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if punto.get("vibra", false) and mundo.has_node("momentos"):
			mundo.get_node("momentos").vibracion.play()
	poner_interfaz_oculta(interfaz_oculta)
	_avisar(punto.nombre)
	_saltando = false


# Lo que guardado.gd necesita para poner el mundo así (el mismo formato de la partida guardada).
func datos_del_punto(punto: Dictionary) -> Dictionary:
	var puertas := {}
	for nombre in punto.get("puertas", []):
		puertas["puertas/" + nombre] = {"con_llave": false, "abierta": false}
	for nombre in punto.get("abiertas", []):
		puertas["puertas/" + nombre] = {"con_llave": false, "abierta": true}
	var lugar: Vector2 = punto.lugar
	var alto := 0.05 + (ALTO_PISO_2 if punto.piso == 2 else 0.0)
	return {
		"jugador": {"posicion": [lugar.x - CENTRO.x, alto, CENTRO.y - lugar.y],
				"giro": deg_to_rad(punto.mira), "mirada": deg_to_rad(punto.get("mirada", 0.0))},
		"puertas": puertas,
	}


# ------------------------------------------------------------------
# esconder la interfaz
# ------------------------------------------------------------------

func poner_interfaz_oculta(oculta: bool) -> void:
	interfaz_oculta = oculta
	var mundo := get_tree().current_scene
	if mundo == null:
		return
	var hud := mundo.get_node_or_null("jugador/hud")
	if hud:
		hud.visible = not oculta
	var interfaz := mundo.get_node_or_null("interfaz")
	if interfaz:
		interfaz.visible = not oculta


# ------------------------------------------------------------------
# el cartel (dice a dónde se fue; se va solo, así no sale en la toma)
# ------------------------------------------------------------------

func _armar_cartel() -> void:
	_cartel = CanvasLayer.new()
	_cartel.layer = 120
	add_child(_cartel)
	_cartel_texto = Label.new()
	_cartel_texto.anchor_left = 0.0
	_cartel_texto.anchor_right = 1.0
	_cartel_texto.offset_top = 24
	_cartel_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartel_texto.add_theme_font_size_override("font_size", 22)
	_cartel_texto.add_theme_color_override("font_outline_color", Color.BLACK)
	_cartel_texto.add_theme_constant_override("outline_size", 6)
	_cartel_texto.modulate.a = 0.0
	_cartel.add_child(_cartel_texto)


func _avisar(texto: String) -> void:
	if _cartel_texto == null:   # apagado (por ejemplo, en las pruebas)
		return
	_cartel_texto.text = texto
	if _cartel_tween and _cartel_tween.is_valid():
		_cartel_tween.kill()
	_cartel_tween = create_tween()
	_cartel_tween.tween_property(_cartel_texto, "modulate:a", 1.0, 0.2)
	_cartel_tween.tween_interval(2.0)
	_cartel_tween.tween_property(_cartel_texto, "modulate:a", 0.0, 0.5)
