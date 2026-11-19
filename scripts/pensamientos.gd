extends Node

# Los pensamientos del personaje (tarea 1.3): susurros que suenan a un lado u
# otro de la cabeza, a veces varios a la vez.
#
# - Los susurros grabados no dicen las palabras de verdad, así que cada frase
#   aparece también escrita en la pantalla, del lado por donde suena, mientras
#   suena (y se desvanece al terminar). Con más lucidez el canal suena más bajo y
#   el texto se ve más transparente; en el Acto III se encima, como las voces.
#
# - Suenan por el canal "Pensamientos", que la persona NO puede bajar: solo el
#   juego lo mueve (la lucidez, tarea 1.6).
# - De ambiente: cada tanto suena una frase del acto actual. En el Acto I casi
#   no hablan; en el III, muchísimo y encimados.
# - La historia (los puzles) puede pedir una frase con decir() o varias con coro().
# - Cada pensamiento que suena se anota en la telemetría.
# - Al empezar, en voz muy baja: "Todavía no es momento de salir." (Acto I).
#
# Cada frase suena con un pedazo de los susurros grabados (sonidos/pensamientos/
# susurros_*.wav), siempre el mismo para la misma frase. Si una frase tiene su propia
# grabación (res://sonidos/pensamientos/<id>.ogg), se usa esa; si faltan los
# susurros grabados, un susurro hecho con código (ver _susurro).

signal pensamiento_dicho(id: String)   # el Compañero falla un momento (tarea 1.7)

const VOCES := 6                    # cuántos pensamientos pueden sonar a la vez
const CARPETA_GRABACIONES := "res://sonidos/pensamientos/"
# los susurros grabados (de Pixabay): cada frase suena con un pedazo de ellos
const SUSURROS_GRABADOS := ["res://sonidos/pensamientos/susurros_1.wav", "res://sonidos/pensamientos/susurros_2.wav"]
const INTENTOS_PEDAZO := 12
const FUERZA_MINIMA := 0.03            # un pedazo más bajo que esto casi no tiene voz
const SEGUNDOS_SUAVE := 0.12
const FUERZA_PAREJA := 0.07            # las dos grabaciones se emparejan a esta fuerza
const PRIMERA_FRASE := "a1_no_es_momento"
const SEGUNDOS_PRIMERA_FRASE := 3.0

# por acto: volumen (dB), segundos entre frases de ambiente (mínimo, máximo) y
# cuántas pueden sonar a la vez
const VOLUMEN_POR_ACTO := {1: -12.0, 2: -7.0, 3: -2.0}
const ESPERA_POR_ACTO := {1: Vector2(35, 60), 2: Vector2(15, 30), 3: Vector2(3, 7)}
const A_LA_VEZ_POR_ACTO := {1: 1, 2: 2, 3: 4}

# el texto en pantalla
const CAPA_TEXTOS := 4                 # debajo de la interfaz (5), el chat (8) y la pausa (10)
const TAMANO_TEXTO := 24
const ANCHO_TEXTO := 420.0
const MARGEN_TEXTO := 24.0
const SEGUNDOS_APARECER := 0.3
const SEGUNDOS_DESVANECER := 0.7
const ALFA_MINIMO := 0.4               # con mucha lucidez (el canal más bajo)
const ALFA_MAXIMO := 0.95
const CANAL_BAJO_DB := -10.0           # lucidez_mundo.gd: lo más bajo que pone el canal
const CANAL_ALTO_DB := 6.0

var ambiente_activo := true
var voces: Array[AudioStreamPlayer3D] = []
var textos: Array[Dictionary] = []     # {rotulo, voz, frase, alfa}: lo que se ve escrito

var _espera := 0.0
var _ultima_ambiente := ""
var _primera_dicha := false
var _tiempo := 0.0
var _segundos_primera := SEGUNDOS_PRIMERA_FRASE   # la introducción la retrasa
var _susurros := {}                  # id -> sonido ya hecho (un pedazo de las grabaciones)
var _fuentes := []                   # los susurros grabados, cargados
var _ganancias := {}                 # grabación -> cuánto se sube o se baja para emparejarlas
var _capa: CanvasLayer


func _ready() -> void:
	add_to_group("pensamientos")
	for i in VOCES:
		var voz := AudioStreamPlayer3D.new()
		voz.bus = &"Pensamientos"
		voz.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		voz.unit_size = 1.0
		voz.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		voces.append(voz)
		add_child(voz)
	_capa = CanvasLayer.new()
	_capa.name = "textos"
	_capa.layer = CAPA_TEXTOS
	add_child(_capa)
	_reiniciar_espera()


func _process(delta: float) -> void:
	_seguir_a_la_cabeza()
	_actualizar_textos(delta)
	_tiempo += delta
	if not _primera_dicha and _tiempo >= _segundos_primera and _acto() == 1:
		_primera_dicha = true
		decir(PRIMERA_FRASE, {"volumen_db": VOLUMEN_POR_ACTO[1] - 4.0})
	if not ambiente_activo:
		return
	_espera -= delta
	if _espera <= 0.0:
		_reiniciar_espera()
		if sonando() < A_LA_VEZ_POR_ACTO[_acto()]:
			decir_ambiente()


# ------------------------------------------------------------------
# lo que usan la historia y los puzles
# ------------------------------------------------------------------

# Dice una frase. Opciones: "paneo" (-1 = izquierda, 1 = derecha; si no se da,
# un lado al azar), "volumen_db" (si no se da, el del acto), "en" (un lugar del
# mundo: la voz suena desde ahí y no pegada a la cabeza) y "guia" (true: una voz
# que guía y se repite, puzle_4.gd; no hace fallar al Compañero ni se anota).
func decir(id: String, opciones := {}) -> AudioStreamPlayer3D:
	if not PensamientosFrases.FRASES.has(id):
		push_error("No existe el pensamiento %s" % id)
		return null
	var voz := _voz_libre()
	var paneo: float = opciones.get("paneo", (1.0 if randf() < 0.5 else -1.0) * randf_range(0.4, 1.0))
	voz.stream = _sonido(id)
	voz.volume_db = opciones.get("volumen_db", VOLUMEN_POR_ACTO[_acto()])
	voz.set_meta("frase", id)
	voz.set_meta("paneo", paneo)
	voz.set_meta("alto", randf_range(0.3, 0.62))   # a qué altura de la pantalla se escribe
	if opciones.get("en") is Vector3:
		voz.set_meta("en", opciones.en)
		voz.unit_size = 3.0                          # se oye desde unos metros
		voz.global_position = opciones.en
	else:
		voz.remove_meta("en")
		voz.unit_size = 1.0
	_seguir_a_la_cabeza()
	voz.play()
	_escribir(voz, id)
	if opciones.get("guia", false) != true:
		pensamiento_dicho.emit(id)
		_registrar("pensamiento", {"frase": id, "acto": _acto(), "paneo": snappedf(paneo, 0.01)})
	return voz


# Las frases que se ven escritas ahora (las que están apareciendo o se ven).
func textos_en_pantalla() -> Array[String]:
	var lista: Array[String] = []
	for texto in textos:
		if texto.voz != null and texto.voz.playing and texto.voz.get_meta("frase", "") == texto.frase:
			lista.append(texto.rotulo.text)
	return lista


# Varias frases a la vez, repartidas de izquierda a derecha (el coro del Acto III).
func coro(ids: Array) -> void:
	for i in ids.size():
		var paneo := -1.0 + 2.0 * (i + 0.5) / ids.size()
		decir(ids[i], {"paneo": paneo})


# Una frase de ambiente del acto actual, sin repetir la anterior.
func decir_ambiente() -> void:
	var opciones := PensamientosFrases.de(_acto(), "ambiente")
	if _acto() == 3:
		opciones += PensamientosFrases.de(3, "coro")
	if opciones.size() > 1:
		opciones.erase(_ultima_ambiente)
	if opciones.is_empty():
		return
	_ultima_ambiente = opciones.pick_random()
	decir(_ultima_ambiente)


# cuántos pensamientos están sonando ahora
func sonando() -> int:
	return voces.filter(func(v): return v.playing).size()


# La primera frase suena recién después de esos segundos (desde que empezó el
# juego): la introducción la deja para cuando el personaje ya está de pie.
func retrasar_primera_frase(segundos: float) -> void:
	_segundos_primera = _tiempo + segundos


func callar() -> void:
	for voz in voces:
		voz.stop()


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _voz_libre() -> AudioStreamPlayer3D:
	for voz in voces:
		if not voz.playing:
			return voz
	# todas ocupadas: se reemplaza la que lleva más tiempo sonando
	var mas_vieja := voces[0]
	for voz in voces:
		if voz.get_playback_position() > mas_vieja.get_playback_position():
			mas_vieja = voz
	return mas_vieja


# Las voces van pegadas a la cabeza del personaje, a la izquierda o a la derecha.
func _seguir_a_la_cabeza() -> void:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	for voz in voces:
		if voz.has_meta("en"):
			continue   # suena desde un lugar del mundo
		var paneo: float = voz.get_meta("paneo", 0.0)
		voz.global_position = camara.global_transform * Vector3(paneo * 0.8, 0.05, -0.15)


# ------------------------------------------------------------------
# el texto en pantalla
# ------------------------------------------------------------------

func _escribir(voz: AudioStreamPlayer3D, id: String) -> void:
	# lo que decía antes esa voz (si la reemplazó) se desvanece
	for texto in textos:
		if texto.voz == voz:
			texto.voz = null
	var rotulo := Label.new()
	rotulo.text = PensamientosFrases.FRASES[id].texto
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.custom_minimum_size.x = ANCHO_TEXTO
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", TAMANO_TEXTO)
	rotulo.add_theme_color_override("font_color", Color(0.93, 0.94, 0.98))
	rotulo.add_theme_color_override("font_outline_color", Color(0.1, 0.12, 0.18, 0.75))
	rotulo.add_theme_constant_override("outline_size", 6)
	rotulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	rotulo.modulate.a = 0.0
	_capa.add_child(rotulo)
	textos.append({"rotulo": rotulo, "voz": voz, "frase": id, "alfa": 0.0})
	_poner_en_su_lado(rotulo, voz)


func _actualizar_textos(delta: float) -> void:
	var nivel := _alfa_por_lucidez()
	for texto in textos.duplicate():
		var voz: AudioStreamPlayer3D = texto.voz
		if voz != null and (not voz.playing or voz.get_meta("frase", "") != texto.frase):
			texto.voz = null
			voz = null
		if voz != null:
			texto.alfa = move_toward(texto.alfa, nivel, delta / SEGUNDOS_APARECER)
			_poner_en_su_lado(texto.rotulo, voz)
		else:
			texto.alfa = move_toward(texto.alfa, 0.0, delta / SEGUNDOS_DESVANECER)
		texto.rotulo.modulate.a = texto.alfa
		if voz == null and texto.alfa <= 0.0:
			texto.rotulo.queue_free()
			textos.erase(texto)


# Como el volumen: el canal "Pensamientos" lo baja la lucidez (lucidez_mundo.gd).
func _alfa_por_lucidez() -> float:
	var canal := AudioServer.get_bus_index("Pensamientos")
	var db := AudioServer.get_bus_volume_db(canal) if canal >= 0 else 0.0
	return lerpf(ALFA_MINIMO, ALFA_MAXIMO, clampf(inverse_lerp(CANAL_BAJO_DB, CANAL_ALTO_DB, db), 0.0, 1.0))


# El texto va del lado por donde suena: el de la cabeza según el paneo, y el que
# suena desde un lugar del mundo, donde se ve ese lugar (o al costado, si está detrás).
func _poner_en_su_lado(rotulo: Label, voz: AudioStreamPlayer3D) -> void:
	var pantalla := get_viewport().get_visible_rect().size
	var centro := Vector2(pantalla.x * (0.5 + 0.32 * float(voz.get_meta("paneo", 0.0))), pantalla.y * float(voz.get_meta("alto", 0.45)))
	var camara := get_viewport().get_camera_3d()
	if voz.has_meta("en") and camara:
		var lugar: Vector3 = voz.get_meta("en")
		var frente := camara.global_transform.affine_inverse() * lugar
		if frente.z < -0.2:
			centro = camara.unproject_position(lugar)
		else:
			centro = Vector2(pantalla.x * (0.85 if frente.x > 0.0 else 0.15), pantalla.y * 0.5)
	rotulo.size = Vector2(ANCHO_TEXTO, 0)
	var medida := rotulo.get_combined_minimum_size()
	var esquina := centro - medida / 2.0
	esquina.x = clampf(esquina.x, MARGEN_TEXTO, maxf(MARGEN_TEXTO, pantalla.x - medida.x - MARGEN_TEXTO))
	esquina.y = clampf(esquina.y, MARGEN_TEXTO, maxf(MARGEN_TEXTO, pantalla.y - medida.y - MARGEN_TEXTO))
	rotulo.position = esquina


func _reiniciar_espera() -> void:
	var rango: Vector2 = ESPERA_POR_ACTO[_acto()]
	_espera = randf_range(rango.x, rango.y)


func _acto() -> int:
	var estado := get_node_or_null("/root/GameState")
	return clampi(estado.acto, 1, 3) if estado else 1


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)


func _sonido(id: String) -> AudioStream:
	for extension in ["ogg", "wav"]:
		var ruta: String = CARPETA_GRABACIONES + id + "." + extension
		if ResourceLoader.exists(ruta):
			return load(ruta)
	if not _susurros.has(id):
		var texto: String = PensamientosFrases.FRASES[id].texto
		var pedazo := pedazo_de_susurros(texto)
		_susurros[id] = pedazo if pedazo else _susurro(texto)
	return _susurros[id]


# ------------------------------------------------------------------
# los susurros grabados (sonidos/pensamientos/susurros_*.wav)
# ------------------------------------------------------------------

# Un pedazo de los susurros grabados para esa frase, con el largo que tendría dicha
# en voz baja (como el susurro de código). Siempre el mismo pedazo para la misma
# frase; se busca una parte donde de verdad haya voz, y empieza y termina suave.
# null si no están las grabaciones.
func pedazo_de_susurros(texto: String) -> AudioStreamWAV:
	var fuentes := _fuentes_de_susurros()
	if fuentes.is_empty():
		return null
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(texto)
	var fuente: AudioStreamWAV = fuentes[azar.randi() % fuentes.size()]
	# las dos grabaciones no suenan igual de fuerte: se emparejan
	var ganancia: float = _ganancias.get(fuente, 1.0)
	var largo := int(clampf(texto.length() * 0.06, 0.8, 4.0) * fuente.mix_rate)
	var total := fuente.data.size() / 2
	if total <= largo:
		return null
	# entre varios lugares al azar, el primero con bastante voz (o el que más tenga)
	var mejor := 0
	var mejor_fuerza := -1.0
	for intento in INTENTOS_PEDAZO:
		var desde := azar.randi_range(0, total - largo)
		var fuerza := _fuerza(fuente.data, desde, largo) * ganancia
		if fuerza > mejor_fuerza:
			mejor = desde
			mejor_fuerza = fuerza
		if fuerza >= FUERZA_MINIMA:
			break
	var datos := fuente.data.slice(mejor * 2, (mejor + largo) * 2)
	if not is_equal_approx(ganancia, 1.0):
		for i in largo:
			datos.encode_s16(i * 2, clampi(int(datos.decode_s16(i * 2) * ganancia), -32768, 32767))
	var suave := int(SEGUNDOS_SUAVE * fuente.mix_rate)
	for i in suave:   # entra y sale suave: no se corta de golpe
		var f := float(i) / suave
		datos.encode_s16(i * 2, int(datos.decode_s16(i * 2) * f))
		var j := (largo - 1 - i) * 2
		datos.encode_s16(j, int(datos.decode_s16(j) * f))
	var sonido := AudioStreamWAV.new()
	sonido.format = AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate = fuente.mix_rate
	sonido.stereo = false
	sonido.data = datos
	return sonido


func _fuentes_de_susurros() -> Array:
	if _fuentes.is_empty():
		for ruta in SUSURROS_GRABADOS:
			if ResourceLoader.exists(ruta):
				var sonido: AudioStreamWAV = load(ruta)
				# solo sirven sin comprimir (16 bits, una pista): así se pueden cortar
				if sonido and sonido.format == AudioStreamWAV.FORMAT_16_BITS and not sonido.stereo:
					_fuentes.append(sonido)
					var fuerza := _fuerza(sonido.data, 0, sonido.data.size() / 2)
					_ganancias[sonido] = clampf(FUERZA_PAREJA / maxf(fuerza, 0.001), 0.5, 8.0)
	return _fuentes


# Qué tan fuerte suena un tramo (0 a 1), mirando una muestra de cada 32.
static func _fuerza(datos: PackedByteArray, desde: int, largo: int) -> float:
	var suma := 0.0
	var cuantas := 0
	for i in range(desde, desde + largo, 32):
		var valor := datos.decode_s16(i * 2) / 32768.0
		suma += valor * valor
		cuantas += 1
	return sqrt(suma / maxi(cuantas, 1))


# Susurro PROVISIONAL (si faltan las grabaciones): ruido filtrado que sube y baja como sílabas, con un largo
# parecido al que tendría la frase dicha en voz baja. Siempre suena igual para
# la misma frase.
func _susurro(texto: String) -> AudioStreamWAV:
	var frecuencia := 22050
	var duracion := clampf(texto.length() * 0.06, 0.8, 4.0)
	var muestras := int(duracion * frecuencia)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(texto)
	var grave := 0.0
	var suave := 0.0
	var ritmo := azar.randf_range(4.0, 5.5)     # sílabas por segundo
	for i in muestras:
		var t := float(i) / frecuencia
		var ruido := azar.randf_range(-1.0, 1.0)
		grave += (ruido - grave) * 0.35          # lo grave del ruido...
		suave += ((ruido - grave) - suave) * 0.5  # ...se quita: queda un siseo suave
		var entrada := clampf(t / 0.08, 0.0, 1.0) * clampf((duracion - t) / 0.15, 0.0, 1.0)
		var silaba := 0.3 + 0.7 * pow(absf(sin(t * PI * ritmo + sin(t * 1.7) * 1.5)), 1.5)
		var valor := clampf(suave * entrada * silaba * 0.8, -1.0, 1.0)
		datos.encode_s16(i * 2, int(valor * 32767.0))
	var sonido := AudioStreamWAV.new()
	sonido.format = AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate = frecuencia
	sonido.stereo = false
	sonido.data = datos
	return sonido
