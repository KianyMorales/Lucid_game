extends CanvasLayer

# El epílogo (tarea 4.4). Empieza cuando termina el final (final.gd lo crea y llama
# a empezar()). Texto blanco sobre negro, sin música: solo una respiración tranquila.
#
# - Parte 1: lo que el jugador descubre. Cuatro frases, una tras otra.
# - Una pausa larga.
# - Parte 2: las cifras de la OMS (con la fuente) y «El Compañero no se rindió. /
#   Tú tampoco tienes que hacerlo.»
# - El cierre: las líneas de ayuda (de recursos_ayuda.gd, las mismas de la pausa),
#   las dos frases del proyecto y el botón «Cerrar el juego». Se queda ahí hasta
#   que la persona lo cierra.
# - Avanza solo. Esc sigue abriendo la pausa (pausa.gd) en todo momento.
# - Telemetría: epilogo_empezado, epilogo_cierre.
#
# Textos de la historia, tal cual, salvo:
# - la cifra de muertes, corregida según la OMS (la cifra es solo de la soledad, y
#   es «más de 871 000»); la historia decía «La soledad y el aislamiento social se
#   asocian con unas 871 000 muertes al año».
# - la línea de la fuente.
# Los dos se aprobaron el 03/11/2026.
# Cifras verificadas el 03/11/2026 en el comunicado de la OMS del 30/06/2025:
# https://www.who.int/news/item/30-06-2025-social-connection-linked-to-improved-heath-and-reduced-risk-of-early-death

signal cerrado

const PARTE_1 := [
	"El hospital nunca existió.",
	"Era su apartamento, y llevaba semanas sin abrir la puerta.",
	"El Compañero llevaba días intentando llegar.",
	"Una sola palabra fue suficiente.",
]
const CIFRA_PERSONAS := "Según la Organización Mundial de la Salud, 1 de cada 6 personas en el mundo vive con soledad."
const CIFRA_MUERTES := "La soledad se asocia con más de 871 000 muertes al año: cerca de 100 cada hora."
const FUENTE := "Fuente: Comisión sobre Conexión Social de la OMS, 2025."
const NO_SE_RINDIO := "El Compañero no se rindió."
const TU_TAMPOCO := "Tú tampoco tienes que hacerlo."
const PROYECTO := "LUCID fue desarrollado como proyecto universitario para crear conciencia sobre la soledad y la salud mental."
const UNA_LLAMADA := "Si conoces a alguien que podría necesitar apoyo, una llamada puede ser suficiente."
const BOTON_CERRAR := "Cerrar el juego"

# en segundos desde que empieza
const PARTE_1_EN := [2.0, 5.5, 9.5, 13.5]
const PARTE_1_SE_VA := 19.0
const CIFRA_PERSONAS_EN := 25.0                # antes: la pausa larga
const CIFRA_MUERTES_EN := 30.0
const NO_SE_RINDIO_EN := 37.0
const TU_TAMPOCO_EN := 40.0
const PARTE_2_SE_VA := 46.0
const CIERRE_EN := 48.0
const SEGUNDOS_FUNDIDO := 1.2

const COLOR_TEXTO := Color(1, 1, 1)
const COLOR_SUAVE := Color(0.7, 0.72, 0.75)

# "" (todavía no), "texto", "cierre"
var etapa := ""
var velocidad := 1.0                           # las pruebas lo suben para no esperar
var al_cerrar: Callable = _cerrar_el_juego

var respiracion: AudioStreamPlayer
var boton_cerrar: Button

var _t := 0.0
var _parte_1: Array[Label] = []
var _parte_2: Array[Control] = []
var _cierre: Control


func _ready() -> void:
	add_to_group("epilogo")
	layer = 9                                  # como el final, debajo de la pausa (10)
	visible = false
	respiracion = AudioStreamPlayer.new()
	respiracion.name = "respiracion"
	respiracion.stream = sonido_de_respiracion()
	respiracion.volume_db = -60.0
	add_child(respiracion)
	_crear_pantalla()


func empezar() -> void:
	if etapa != "":
		return
	etapa = "texto"
	_t = 0.0
	visible = true
	respiracion.play()
	_registrar("epilogo_empezado", {})


func _process(delta: float) -> void:
	if etapa == "":
		return
	_t += delta * velocidad
	# la respiración entra despacio y se queda bajita
	respiracion.volume_db = lerpf(-60.0, -14.0, clampf(_t / 4.0, 0.0, 1.0))
	for i in _parte_1.size():
		_parte_1[i].modulate.a = _aparece_y_se_va(PARTE_1_EN[i], PARTE_1_SE_VA)
	var en_parte_2 := [CIFRA_PERSONAS_EN, CIFRA_MUERTES_EN, CIFRA_MUERTES_EN, NO_SE_RINDIO_EN, TU_TAMPOCO_EN]
	for i in _parte_2.size():
		_parte_2[i].modulate.a = _aparece_y_se_va(en_parte_2[i], PARTE_2_SE_VA)
	_cierre.modulate.a = _fundido(CIERRE_EN)
	if etapa == "texto" and _t >= CIERRE_EN:
		etapa = "cierre"
		_cierre.visible = true
		boton_cerrar.grab_focus()
		_registrar("epilogo_cierre", {})
	# para poder usar el botón, aunque la pausa haya vuelto a capturar el ratón
	if etapa == "cierre" and not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func cerrar() -> void:
	cerrado.emit()
	al_cerrar.call()


# Todo el texto que se ve en el epílogo (lo usan las pruebas).
func texto_completo() -> String:
	var partes: Array[String] = []
	for etiqueta in find_children("*", "Label", true, false):
		partes.append(etiqueta.text)
	return "\n".join(partes)


func _aparece_y_se_va(desde: float, hasta: float) -> float:
	return _fundido(desde) * (1.0 - _fundido(hasta))


func _fundido(desde: float) -> float:
	return clampf((_t - desde) / SEGUNDOS_FUNDIDO, 0.0, 1.0)


# Igual que al cerrar desde la pausa (las pruebas cambian pausa.al_cerrar).
func _cerrar_el_juego() -> void:
	var pausa := get_tree().get_first_node_in_group("pausa")
	if pausa:
		pausa.al_cerrar.call()
	else:
		get_tree().quit()


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

func _crear_pantalla() -> void:
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(negro)

	var columna_1 := _columna(28)
	for frase: String in PARTE_1:
		_parte_1.append(_texto(columna_1, frase, 26, COLOR_TEXTO))

	var columna_2 := _columna(22)
	_parte_2.append(_texto(columna_2, CIFRA_PERSONAS, 24, COLOR_TEXTO))
	_parte_2.append(_texto(columna_2, CIFRA_MUERTES.replace("871 000", "871 000"), 24, COLOR_TEXTO))
	_parte_2.append(_texto(columna_2, FUENTE, 15, COLOR_SUAVE))
	_parte_2.append(_texto(columna_2, NO_SE_RINDIO, 26, COLOR_TEXTO))
	_parte_2.append(_texto(columna_2, TU_TAMPOCO, 26, COLOR_TEXTO))
	_parte_2[3].custom_minimum_size.y = 70     # un respiro antes de «El Compañero no se rindió.»
	_parte_2[3].vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

	_cierre = _columna(14)
	_cierre.visible = false
	for linea in RecursosAyuda.LINEAS:
		_texto(_cierre, "%s: %s" % [linea.nombre, linea.numero], 22, COLOR_TEXTO).modulate.a = 1.0
		_texto(_cierre, linea.detalle, 16, COLOR_SUAVE).modulate.a = 1.0
	_cierre.add_child(HSeparator.new())
	_texto(_cierre, PROYECTO, 17, COLOR_SUAVE).modulate.a = 1.0
	_texto(_cierre, UNA_LLAMADA, 19, COLOR_TEXTO).modulate.a = 1.0
	_cierre.add_child(HSeparator.new())
	boton_cerrar = Button.new()
	boton_cerrar.text = BOTON_CERRAR
	boton_cerrar.custom_minimum_size = Vector2(220, 44)
	boton_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boton_cerrar.pressed.connect(cerrar)
	_cierre.add_child(boton_cerrar)


# Una columna centrada en la pantalla, para cada parte.
func _columna(separacion: int) -> VBoxContainer:
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 820
	columna.add_theme_constant_override("separation", separacion)
	centro.add_child(columna)
	return columna


func _texto(padre: Control, texto: String, tamano: int, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.modulate.a = 0.0
	padre.add_child(etiqueta)
	return etiqueta


# ------------------------------------------------------------------
# el sonido
# ------------------------------------------------------------------

# Una respiración tranquila: aire que entra (2 s) y sale (2,6 s), y una pausa.
# Ruido suavizado, con la forma de cada respiración. En bucle. Hecha con código,
# con el mismo generador que los sonidos del final.
static func sonido_de_respiracion() -> AudioStreamWAV:
	var estado := {"suave": 0.0, "mas_suave": 0.0}
	var sonido: AudioStreamWAV = load("res://scripts/final.gd")._hacer(5.6, true, func(t: float, azar: RandomNumberGenerator) -> float:
		var forma := 0.0
		var filtro := 0.0
		if t < 2.0:                           # entra: más suave y más agudo
			forma = sin(PI * t / 2.0) * 0.6
			filtro = 0.35
		elif t < 4.6:                         # sale: un poco más fuerte y más grave
			forma = sin(PI * (t - 2.0) / 2.6)
			filtro = 0.22
		forma *= forma
		estado.suave += (azar.randf_range(-1.0, 1.0) - estado.suave) * filtro
		estado.mas_suave += (estado.suave - estado.mas_suave) * filtro
		return estado.mas_suave * forma * 1.6)
	return sonido
