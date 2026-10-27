extends Node3D

# Los golpes en la puerta (tarea 3.3), el evento central del Acto II.
#
# - Una sola vez en el Acto II, después de resolver el puzle 3: la primera vez
#   que la persona está dentro de un cuarto (no en un pasillo, el recibidor o la
#   escalera), pasados al menos SEGUNDOS_MINIMOS. Si en SEGUNDOS_MAXIMOS no entró
#   a ninguno, suenan igual.
# - Tres golpes fuertes en la puerta de entrada (sonido 3D: se oyen de dónde
#   vienen, también desde el piso 2). Nada los explica. Enseguida los pensamientos:
#   "Es para la puerta de al lado. No es para ti."
# - Desde ahí la puerta se puede tocar ("[E] Tocar la puerta"); no se abre: el
#   amigo no entra hasta que el personaje lo acepte.
# - Al tocarla: el Compañero aparece en la ventana más cercana que la persona
#   alcanza a ver, del otro lado, con la palma en el vidrio; la cara pasa de
#   preocupado a neutral (el alivio: encontró dónde está el personaje). Escribe
#   en el chat "¿Me escuchaste? Estoy cerca. No te muevas mucho." y los
#   pensamientos suben de volumen por primera vez: "No abras...". Lo decide el
#   juego, nunca la persona.
# - Telemetría: dónde estaba al oír los golpes, si fue a la puerta y cuánto tardó
#   en acercarse y en tocarla (o si no la tocó).
# - Banderas: "escucho_golpes" y "toco_la_puerta" (se guardan con la partida).
# - Textos aprobados el 27/10/2026. El Compañero aparece en el vidrio del
#   recibidor: desde ahí no se ven las ventanas de afuera.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
const PUERTA := Vector2(6.75, 0.0)            # la puerta de entrada, en la pared sur del recibidor
const SEGUNDOS_MINIMOS := 15.0
const SEGUNDOS_MAXIMOS := 60.0
const SEGUNDOS_ANTES_DE_LA_VOZ := 1.6
const SEGUNDOS_ANTES_DE_NO_ABRAS := 4.5
const SEGUNDOS_EN_LA_VENTANA := 25.0
const SEGUNDOS_HASTA_EL_ALIVIO := 1.5
const MAS_FUERTE_DB := 6.0                    # los pensamientos, por primera vez más fuertes
const CERCA := 2.0                            # metros: "fue a la puerta"
# las ventanas donde puede aparecer, de la más cercana a la puerta a la más lejana
const VENTANAS := ["ventana_sala", "ventana_cocina", "vidrio_sala"]

const TEXTO_PUERTA := "La puerta de entrada."
const TEXTO_DESPUES := "Del otro lado, alguien espera."
const TEXTO_TOCAR := "[E] Tocar la puerta"
const MENSAJE := "¿Me escuchaste? Estoy cerca. No te muevas mucho."   # de la historia, tal cual

# los cuartos (en el plano: x, y, ancho, alto). No cuentan los pasillos, el
# recibidor, la escalera ni el rellano.
const CUARTOS_PISO_1 := {
	"sala": [Rect2(0.0, 0.0, 6.0, 5.0), Rect2(0.0, 5.0, 3.0, 4.0)],
	"bano": [Rect2(3.0, 5.0, 3.0, 2.5)],
	"cocina": [Rect2(7.5, 0.0, 6.5, 5.0)],
	"lavado": [Rect2(7.5, 5.0, 3.0, 3.0)],
	"dormitorio": [Rect2(7.5, 8.0, 6.5, 4.0)],
}
const CUARTOS_PISO_2 := {
	"atico": [Rect2(0.0, 0.0, 6.0, 5.0), Rect2(0.0, 5.0, 3.0, 4.0)],
	"bano_banera": [Rect2(3.0, 5.0, 3.0, 4.0)],
	"tv_libros": [Rect2(0.0, 9.0, 6.0, 3.0)],
	"cuarto_vacio": [Rect2(7.5, 0.0, 6.5, 5.0)],
	"huespedes": [Rect2(7.5, 8.0, 6.5, 4.0)],
}

@export var superficies: NodePath

var puerta: StaticBody3D
var sonido: AudioStreamPlayer3D
var ventana: Node3D = null              # donde apareció el Compañero
var _esperando := 0.0                   # segundos desde que se puede golpear
var _desde_los_golpes := 0.0
var _se_acerco := false
var _en_la_ventana := 0.0


func _ready() -> void:
	add_to_group("golpes")
	_crear_puerta()
	sonido = AudioStreamPlayer3D.new()
	sonido.name = "sonido"
	sonido.stream = sonido_de_golpes()
	sonido.position = _en_plano(PUERTA.x, PUERTA.y + 0.1, 1.2)
	sonido.unit_size = 6.0          # fuerte: se oye en toda la casa
	sonido.max_distance = 30.0
	add_child(sonido)
	_estado().acto_cambio.connect(_al_cambiar_de_acto)


func _physics_process(delta: float) -> void:
	var estado := _estado()
	if estado.acto != 2:
		return
	if not estado.tiene("escucho_golpes"):
		if not estado.puzle_esta_resuelto("platos"):
			return
		_esperando += delta
		var jugador := _jugador()
		var libre: bool = jugador != null and not jugador.bloqueado
		if (_esperando >= SEGUNDOS_MINIMOS and libre and cuarto_de_la_persona() != "") \
				or (_esperando >= SEGUNDOS_MAXIMOS and libre):
			golpear()
		return
	if estado.tiene("toco_la_puerta"):
		_mientras_esta_en_la_ventana(delta)
		return
	_desde_los_golpes += delta
	if not _se_acerco and _distancia_a_la_puerta() <= CERCA:
		_se_acerco = true
		_registrar("puerta_entrada_cerca", {"segundos": snappedf(_desde_los_golpes, 0.1)})


# Los tres golpes y, enseguida, la voz.
func golpear() -> void:
	var estado := _estado()
	if estado.tiene("escucho_golpes"):
		return
	estado.marcar("escucho_golpes")
	_desde_los_golpes = 0.0
	sonido.play()
	_registrar("golpes", {"cuarto": cuarto_de_la_persona(), "piso": _piso(), "segundos_despues_del_puzle_3": snappedf(_esperando, 0.1)})
	puerta.texto_pista = TEXTO_TOCAR
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_LA_VOZ, false).timeout
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir("a2_puerta_de_al_lado")


# La persona toca la puerta (E): el Compañero en la ventana, su mensaje y los pensamientos.
func tocar() -> void:
	var estado := _estado()
	if not estado.tiene("escucho_golpes") or estado.tiene("toco_la_puerta"):
		return
	estado.marcar("toco_la_puerta")
	puerta.texto_pista = "[E] Mirar"
	_registrar("puerta_entrada_tocada", {"segundos": snappedf(_desde_los_golpes, 0.1)})
	var companero := get_tree().get_first_node_in_group("companero")
	ventana = ventana_mas_cercana()
	if companero and ventana:
		_en_la_ventana = 0.0
		companero.poner_gesto(ventana, "mano_en_el_vidrio")
		companero.poner_cara("preocupado")
		companero.ir_a(ventana)
		get_tree().create_timer(SEGUNDOS_HASTA_EL_ALIVIO, false).timeout.connect(func(): companero.poner_cara("neutral"))
	var chat := get_tree().get_first_node_in_group("chat")
	if chat:
		chat.recibir(MENSAJE)
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_NO_ABRAS, false).timeout
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir("a2_no_abras", {"volumen_db": pensamientos.VOLUMEN_POR_ACTO[2] + MAS_FUERTE_DB})


# La primera de las ventanas que la persona alcanza a ver desde donde está; si no
# ve ninguna, la más cercana a la puerta.
func ventana_mas_cercana() -> Node3D:
	var companero := get_tree().get_first_node_in_group("companero")
	var lista: Array = VENTANAS.map(func(nombre): return get_node(superficies).get_node_or_null(nombre)).filter(func(s): return s != null)
	if lista.is_empty():
		return null
	for superficie in lista:
		if companero and companero.se_ve(superficie):
			return superficie
	return lista[0]


# En qué cuarto está la persona ("" si está en un pasillo, el recibidor, la escalera o el rellano).
func cuarto_de_la_persona() -> String:
	var jugador := _jugador()
	if jugador == null:
		return ""
	var en_plano := Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)
	var cuartos: Dictionary = CUARTOS_PISO_2 if _piso() == 2 else CUARTOS_PISO_1
	for cuarto: String in cuartos:
		for rect: Rect2 in cuartos[cuarto]:
			if rect.has_point(en_plano):
				return cuarto
	return ""


# Al continuar una partida guardada no hace falta nada: si los golpes ya habían
# pasado, la bandera lo dice y la puerta ya se puede tocar.
func _al_cambiar_de_acto(numero: int) -> void:
	if numero == 3 and _estado().tiene("escucho_golpes") and not _estado().tiene("toco_la_puerta"):
		_registrar("puerta_entrada_no_tocada", {"segundos": snappedf(_desde_los_golpes, 0.1)})
	_dejar_la_ventana()


# El Compañero se queda un rato con la mano en el vidrio; después vuelve a lo de siempre.
func _mientras_esta_en_la_ventana(delta: float) -> void:
	if ventana == null:
		return
	_en_la_ventana += delta
	if _en_la_ventana >= SEGUNDOS_EN_LA_VENTANA:
		_dejar_la_ventana()


func _dejar_la_ventana() -> void:
	if ventana == null:
		return
	var companero := get_tree().get_first_node_in_group("companero")
	if companero:
		companero.quitar_gesto(ventana)
		companero.quitar_cara()
		companero.volver_al_modo_automatico()
	ventana = null


# ------------------------------------------------------------------
# lo que se ve y se oye
# ------------------------------------------------------------------

# La puerta de entrada es una tabla fija (blender_apartamento.py): por delante,
# del lado del recibidor, va algo que se puede mirar y, después de los golpes, tocar.
func _crear_puerta() -> void:
	puerta = StaticBody3D.new()
	puerta.name = "puerta_entrada"
	puerta.set_script(load("res://scripts/interactuable.gd"))
	puerta.texto_pista = "[E] Mirar"
	puerta.position = _en_plano(PUERTA.x, PUERTA.y + 0.06, 1.05)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(1.0, 2.1, 0.04)
	puerta.add_child(forma)
	add_child(puerta)
	puerta.presionado.connect(_al_usar_la_puerta)


func _al_usar_la_puerta() -> void:
	var estado := _estado()
	if estado.tiene("escucho_golpes") and not estado.tiene("toco_la_puerta"):
		tocar()
		return
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		interfaz.avisar(TEXTO_DESPUES if estado.tiene("toco_la_puerta") else TEXTO_PUERTA)


# Tres golpes graves sobre madera, hechos con código (como los susurros de los
# pensamientos): un golpe seco al principio y un retumbe grave que se apaga.
static func sonido_de_golpes() -> AudioStreamWAV:
	var frecuencia := 22050
	var duracion := 1.6
	var muestras := int(duracion * frecuencia)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var azar := RandomNumberGenerator.new()
	azar.seed = 3   # siempre suenan igual
	var inicios := [0.0, 0.42, 0.84]
	var grave := 0.0
	for i in muestras:
		var t := float(i) / frecuencia
		var valor := 0.0
		for inicio: float in inicios:
			var d := t - inicio
			if d < 0.0 or d > 0.5:
				continue
			var cuerpo := sin(TAU * (95.0 - 30.0 * d) * d) * exp(-d * 14.0)
			var madera := sin(TAU * 210.0 * d) * exp(-d * 30.0) * 0.5
			var ruido := azar.randf_range(-1.0, 1.0)
			grave += (ruido - grave) * 0.2
			var seco := grave * exp(-d * 90.0) * 1.2
			valor += cuerpo + madera + seco
		datos.encode_s16(i * 2, int(clampf(valor * 0.75, -1.0, 1.0) * 32767.0))
	var golpes := AudioStreamWAV.new()
	golpes.format = AudioStreamWAV.FORMAT_16_BITS
	golpes.mix_rate = frecuencia
	golpes.stereo = false
	golpes.data = datos
	return golpes


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _distancia_a_la_puerta() -> float:
	var jugador := _jugador()
	if jugador == null or _piso() != 1:
		return INF
	return Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z).distance_to(PUERTA)


func _piso() -> int:
	var jugador := _jugador()
	return 2 if jugador and jugador.global_position.y > ALTO_PISO - 0.5 else 1


func _jugador() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("jugador")


static func _en_plano(x: float, y: float, alto: float) -> Vector3:
	return Vector3(x - CENTRO.x, alto, CENTRO.y - y)


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
