extends Node

# El final (tarea 4.3, Acto III). Empieza cuando el puzle 6 se resuelve con CERCA
# (puzle_6.gd lo crea y llama a empezar()).
#
# - La llamada: la pantalla del celular titila y entra una llamada (suena un timbre).
#   puzle_6.gd muestra "[E] Contestar" sobre el celular y llama a contestar().
# - Silencio: los pensamientos callan por primera vez en todo el juego. La persona
#   ya no se mueve. Se oye la línea de la llamada y aparece «¿Estás ahí? ¿Puedes
#   escucharme?» (no hay voz grabada: solo el texto, con ese sonido de fondo).
# - La barra de silencio: "Mantén presionada la barra espaciadora". Mientras se
#   mantiene presionada, la barra se llena despacio. Si se suelta antes de llenarla,
#   se vacía despacio y no pasa nada (se puede intentar de nuevo, sin límite). Si se
#   suelta llena, el personaje dice «...ayuda.».
# - Corte a negro. Pasos que suben la escalera del edificio, una llave (la copia de
#   siempre) en la cerradura, una puerta que se abre. Una luz blanca entra despacio:
#   «Luz que entra.» Después: «Manos que sostienen.»
# - Al terminar se ve la pantalla de recursos de ayuda (pausa.gd). El epílogo será
#   la tarea 4.4.
# - Bandera: final. Telemetría: final_llamada, final_contestada,
#   final_barra_soltada_antes, final_ayuda, final_terminado.
#
# Textos de la historia, tal cual; "[E] Contestar" y el aviso de la barra se
# aprobaron el 02/11/2026. Los pasos son una grabación (sonidos/final/pasos.wav);
# los demás sonidos están hechos con código.

signal terminado

const TEXTO_CONTESTAR := "[E] Contestar"
const AVISO_BARRA := "Mantén presionada la barra espaciadora"
const VOZ := "¿Estás ahí? ¿Puedes escucharme?"
const AYUDA := "...ayuda."
const LUZ := "Luz que entra."
const MANOS := "Manos que sostienen."
const PASOS_GRABADOS := "res://sonidos/final/pasos.wav"

const SEGUNDOS_TITILA := 1.4                   # la pantalla titila antes de la llamada
const SEGUNDOS_HASTA_LA_VOZ := 1.5             # silencio antes de la voz
const SEGUNDOS_HASTA_LA_BARRA := 4.0
const SEGUNDOS_LLENAR := 4.0                   # la barra se llena despacio
const SEGUNDOS_VACIAR := 2.5                   # y se vacía despacio si la suelta antes
const SEGUNDOS_AYUDA := 2.8                    # «...ayuda.» antes del corte a negro
# lo que pasa en negro, en segundos desde el corte
const PASOS_EN := 1.5
const LLAVE_EN := 7.5
const PUERTA_EN := 9.0
const LUZ_DESDE := 10.5
const LUZ_HASTA := 14.5
const TEXTO_LUZ := Vector2(13.5, 15.5)         # aparece con la luz abierta y se va antes que ella
const TEXTO_MANOS := Vector2(18.5, 24.0)
const LUZ_SE_VA := Vector2(16.0, 17.5)
const FIN_EN := 25.5
const SEGUNDOS_FUNDIDO := 1.0

# "" (todavía no), "llamada", "silencio", "barra", "ayuda", "negro", "terminado"
var etapa := ""
var lleno := 0.0                               # la barra, de 0 a 1
var veces_soltada_antes := 0
var velocidad := 1.0                           # las pruebas lo suben para no esperar
var al_terminar: Callable = _mostrar_recursos

var timbre: AudioStreamPlayer3D
var linea: AudioStreamPlayer
var sonidos_en_negro: AudioStreamPlayer
var pantalla: MeshInstance3D

var _t := 0.0
var _presionando := false
var _presionada_desde := 0.0
var _empezo_en := 0.0
var _sono := {}                                 # sonidos del negro que ya sonaron
var _capa: CanvasLayer
var _negro: ColorRect
var _luz: ColorRect
var _texto_voz: Label
var _texto_ayuda: Label
var _texto_luz: Label
var _texto_manos: Label
var _aviso: Label
var _barra_fondo: ColorRect
var _barra: ColorRect


func _ready() -> void:
	add_to_group("final")
	timbre = AudioStreamPlayer3D.new()
	timbre.name = "timbre"
	timbre.stream = sonido_de_timbre()
	timbre.unit_size = 3.0
	timbre.volume_db = -4.0
	add_child(timbre)
	linea = AudioStreamPlayer.new()
	linea.name = "linea"
	linea.stream = sonido_de_linea()
	linea.volume_db = -16.0
	add_child(linea)
	sonidos_en_negro = AudioStreamPlayer.new()
	sonidos_en_negro.name = "sonidos_en_negro"
	add_child(sonidos_en_negro)
	_crear_pantalla()


func empezar() -> void:
	if etapa != "":
		return
	etapa = "llamada"
	_t = 0.0
	_empezo_en = _ahora()
	var momentos := _momentos()
	if momentos:
		var celular: Node3D = momentos.celular
		if pantalla.get_parent() != celular:
			pantalla.reparent(celular, false)
		if timbre.get_parent() != celular:
			timbre.reparent(celular, false)
	_registrar("final_llamada", {})


# Al continuar una partida o en una escena de prueba: todavía no empezó.
func reiniciar() -> void:
	etapa = ""
	_t = 0.0
	lleno = 0.0
	veces_soltada_antes = 0
	_presionando = false
	_sono.clear()
	timbre.stop()
	linea.stop()
	sonidos_en_negro.stop()
	pantalla.visible = false
	_capa.visible = false
	for control in [_negro, _luz, _texto_voz, _texto_ayuda, _texto_luz, _texto_manos, _aviso, _barra_fondo]:
		control.modulate.a = 0.0


func se_puede_contestar() -> bool:
	return etapa == "llamada" and _t >= SEGUNDOS_TITILA


func contestar() -> void:
	if not se_puede_contestar():
		return
	etapa = "silencio"
	_t = 0.0
	timbre.stop()
	pantalla.visible = true
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.ambiente_activo = false
		pensamientos.callar()
	var jugador := _jugador()
	if jugador:
		jugador.bloqueado = true
	linea.play()
	_capa.visible = true
	_registrar("final_contestada", {"segundos": snappedf(_ahora() - _empezo_en, 0.1)})


func _process(delta: float) -> void:
	if etapa == "" or etapa == "terminado":
		return
	var paso := delta * velocidad
	_t += paso
	match etapa:
		"llamada":
			pantalla.visible = _t >= SEGUNDOS_TITILA or fmod(_t, 0.18) < 0.09
			if _t >= SEGUNDOS_TITILA * 0.5 and not timbre.playing:
				timbre.play()
		"silencio":
			_texto_voz.modulate.a = _fundido(_t, SEGUNDOS_HASTA_LA_VOZ)
			if _t >= SEGUNDOS_HASTA_LA_BARRA:
				etapa = "barra"
				_t = 0.0
		"barra":
			_texto_voz.modulate.a = 1.0
			_aviso.modulate.a = _fundido(_t, 0.0)
			_barra_fondo.modulate.a = _aviso.modulate.a
			_mover_la_barra(paso)
		"ayuda":
			_texto_voz.modulate.a = 1.0 - _fundido(_t, 0.0)
			_texto_ayuda.modulate.a = _fundido(_t, 0.2)
			if _t >= SEGUNDOS_AYUDA:
				_cortar_a_negro()
		"negro":
			_en_negro()


# Mientras la mantiene presionada se llena; si la suelta antes, se vacía despacio.
func _mover_la_barra(paso: float) -> void:
	var ahora := Input.is_action_pressed("barra")
	if ahora and not _presionando:
		_presionada_desde = _ahora()
	elif not ahora and _presionando:
		if lleno >= 1.0:
			_decir_ayuda()
			return
		veces_soltada_antes += 1
		_registrar("final_barra_soltada_antes", {"segundos": snappedf(_ahora() - _presionada_desde, 0.1), "lleno": snappedf(lleno, 0.01)})
	_presionando = ahora
	if ahora:
		lleno = minf(lleno + paso / SEGUNDOS_LLENAR, 1.0)
	else:
		lleno = maxf(lleno - paso / SEGUNDOS_VACIAR, 0.0)
	_barra.size.x = _barra_fondo.size.x * lleno


func _decir_ayuda() -> void:
	etapa = "ayuda"
	_t = 0.0
	_presionando = false
	_aviso.modulate.a = 0.0
	_barra_fondo.modulate.a = 0.0
	_registrar("final_ayuda", {"segundos_barra": snappedf(_ahora() - _presionada_desde, 0.1), "veces_soltada_antes": veces_soltada_antes})


func _cortar_a_negro() -> void:
	etapa = "negro"
	_t = 0.0
	_estado().marcar("final")
	linea.stop()
	_negro.modulate.a = 1.0
	_texto_voz.modulate.a = 0.0
	_texto_ayuda.modulate.a = 0.0


func _en_negro() -> void:
	for sonido in [["pasos", PASOS_EN], ["llave", LLAVE_EN], ["puerta", PUERTA_EN]]:
		if _t >= sonido[1] and not _sono.has(sonido[0]):
			_sono[sonido[0]] = true
			sonidos_en_negro.stream = {"pasos": sonido_de_pasos, "llave": sonido_de_llave, "puerta": sonido_de_puerta}[sonido[0]].call()
			sonidos_en_negro.play()
	# la luz entra como por una puerta que se abre: una franja que se ensancha
	var abre := smoothstep(LUZ_DESDE, LUZ_HASTA, _t)
	var se_va := smoothstep(LUZ_SE_VA.x, LUZ_SE_VA.y, _t)
	_luz.modulate.a = abre * (1.0 - se_va)
	_luz.anchor_left = 0.5 - 0.5 * abre
	_luz.anchor_right = 0.5 + 0.5 * abre
	_texto_luz.modulate.a = _aparece_y_se_va(TEXTO_LUZ)
	_texto_manos.modulate.a = _aparece_y_se_va(TEXTO_MANOS)
	if _t >= FIN_EN:
		etapa = "terminado"
		_registrar("final_terminado", {"segundos": snappedf(_ahora() - _empezo_en, 0.1)})
		terminado.emit()
		al_terminar.call()


func _aparece_y_se_va(tramo: Vector2) -> float:
	return _fundido(_t, tramo.x) * (1.0 - _fundido(_t, tramo.y))


func _fundido(t: float, desde: float) -> float:
	return clampf((t - desde) / SEGUNDOS_FUNDIDO, 0.0, 1.0)


func _mostrar_recursos() -> void:
	var pausa := get_tree().get_first_node_in_group("pausa")
	if pausa:
		pausa.salir()


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

# La pantalla del celular: se enciende al titilar y queda encendida.
func _crear_pantalla() -> void:
	pantalla = MeshInstance3D.new()
	pantalla.name = "pantalla"
	var plano := QuadMesh.new()
	plano.size = Vector2(0.065, 0.14)
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color(0.85, 0.92, 1.0)
	plano.material = luz
	pantalla.mesh = plano
	pantalla.rotation.x = -PI / 2.0
	pantalla.position.y = 0.0095
	pantalla.visible = false
	add_child(pantalla)
	_crear_capa()


func _crear_capa() -> void:
	_capa = CanvasLayer.new()
	_capa.name = "final"
	_capa.layer = 9                            # debajo de la pausa (10)
	_capa.visible = false
	add_child(_capa)
	_negro = _rectangulo(Color.BLACK)
	_luz = _rectangulo(Color(1.0, 0.98, 0.94))
	_texto_voz = _texto(VOZ, 26, Color(0.82, 0.88, 0.95), 0.72)
	_texto_ayuda = _texto(AYUDA, 30, Color(1, 1, 1), 0.5)
	_texto_luz = _texto(LUZ, 26, Color(0.22, 0.22, 0.24), 0.5)   # oscuro: va sobre la luz
	_texto_luz.remove_theme_color_override("font_shadow_color")
	_texto_manos = _texto(MANOS, 26, Color(1, 1, 1), 0.5)
	_aviso = _texto(AVISO_BARRA, 18, Color(0.85, 0.85, 0.85), 0.84)
	_barra_fondo = ColorRect.new()
	_barra_fondo.color = Color(1, 1, 1, 0.18)
	_barra_fondo.anchor_left = 0.5
	_barra_fondo.anchor_right = 0.5
	_barra_fondo.anchor_top = 0.9
	_barra_fondo.anchor_bottom = 0.9
	_barra_fondo.offset_left = -180
	_barra_fondo.offset_right = 180
	_barra_fondo.offset_bottom = 8
	_barra_fondo.modulate.a = 0.0
	_capa.add_child(_barra_fondo)
	_barra = ColorRect.new()
	_barra.color = Color(1, 1, 1, 0.85)
	_barra.size = Vector2(0, 8)
	_barra_fondo.add_child(_barra)


func _rectangulo(color: Color) -> ColorRect:
	var rectangulo := ColorRect.new()
	rectangulo.color = color
	rectangulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	rectangulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rectangulo.modulate.a = 0.0
	_capa.add_child(rectangulo)
	return rectangulo


func _texto(texto: String, tamano: int, color: Color, alto: float) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.anchor_right = 1.0
	etiqueta.anchor_top = alto
	etiqueta.anchor_bottom = alto
	etiqueta.offset_top = -24
	etiqueta.offset_bottom = 24
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	etiqueta.modulate.a = 0.0
	_capa.add_child(etiqueta)
	return etiqueta


# ------------------------------------------------------------------
# los sonidos: casi todos hechos con código (siempre suenan igual)
# ------------------------------------------------------------------

# Un timbre suave de celular: dos notas que se repiten, y un silencio. En bucle.
static func sonido_de_timbre() -> AudioStreamWAV:
	var notas := [[0.0, 660.0], [0.22, 880.0], [0.44, 660.0], [0.66, 880.0]]
	return _hacer(2.4, true, func(t: float, _azar: RandomNumberGenerator) -> float:
		var valor := 0.0
		for nota: Array in notas:
			var desde: float = nota[0]
			if t >= desde and t < desde + 0.2:
				var dentro := t - desde
				valor += (sin(TAU * nota[1] * t) + 0.3 * sin(TAU * nota[1] * 2.0 * t)) * minf(dentro * 60.0, 1.0) * exp(-dentro * 6.0)
		return valor * 0.5)


# La línea de una llamada: un siseo muy bajo, con un zumbido apenas audible. En bucle.
static func sonido_de_linea() -> AudioStreamWAV:
	var estado := {"suave": 0.0}
	return _hacer(3.0, true, func(t: float, azar: RandomNumberGenerator) -> float:
		estado.suave += (azar.randf_range(-1.0, 1.0) - estado.suave) * 0.5
		return estado.suave * 0.3 + sin(TAU * 120.0 * t) * 0.04)


# Pasos que suben una escalera, del otro lado de la puerta: una grabación (no es
# de código), recortada a los pasos (4,4 segundos).
static func sonido_de_pasos() -> AudioStream:
	return load(PASOS_GRABADOS)


# Una llave en la cerradura: roces metálicos y un clic.
static func sonido_de_llave() -> AudioStreamWAV:
	var golpes := [0.05, 0.22, 0.31, 0.62, 0.95]
	return _hacer(1.3, false, func(t: float, azar: RandomNumberGenerator) -> float:
		var valor := 0.0
		for desde: float in golpes:
			if t >= desde:
				var dentro := t - desde
				valor += (sin(TAU * 2900.0 * dentro) + azar.randf_range(-0.6, 0.6)) * exp(-dentro * 70.0)
		var clic := t - 0.95
		if clic >= 0.0:
			valor += sin(TAU * 420.0 * clic) * exp(-clic * 40.0) * 1.2
		return valor * 0.45)


# Una puerta que se abre: el pestillo y un crujido lento.
static func sonido_de_puerta() -> AudioStreamWAV:
	return _hacer(1.8, false, func(t: float, azar: RandomNumberGenerator) -> float:
		var pestillo := sin(TAU * 300.0 * t) * exp(-t * 35.0) + azar.randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.5
		var crujido := 0.0
		if t > 0.25:
			var c := t - 0.25
			crujido = sin(TAU * (190.0 + 40.0 * sin(c * 9.0)) * c) * 0.25 * sin(PI * clampf(c / 1.5, 0.0, 1.0))
		return pestillo * 0.7 + crujido)


static func _hacer(duracion: float, en_bucle: bool, muestra: Callable) -> AudioStreamWAV:
	var frecuencia := 22050
	var muestras := int(duracion * frecuencia)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var azar := RandomNumberGenerator.new()
	azar.seed = 1203
	for i in muestras:
		var valor: float = muestra.call(float(i) / frecuencia, azar)
		datos.encode_s16(i * 2, int(clampf(valor, -1.0, 1.0) * 32767.0))
	var sonido := AudioStreamWAV.new()
	sonido.format = AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate = frecuencia
	sonido.stereo = false
	sonido.data = datos
	if en_bucle:
		sonido.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sonido.loop_end = muestras
	return sonido


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _momentos() -> Node:
	return get_tree().get_first_node_in_group("momentos")


func _jugador() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("jugador")


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
