extends Node3D

# El Compañero en tamaño real y los tres momentos hacia el celular (tarea 4.2, Acto III).
#
# El celular del Acto III está en el dormitorio (la "habitación de paciente", donde
# empezó todo), sobre la mesita de noche. Cuando la persona intenta tomarlo, el
# celular la rechaza y la puerta del dormitorio se cierra con un candado de cuatro
# números (puzle 6, puzle_6.gd).
#
# - aparecer_en_tamano_real(): el Compañero aparece frente a la persona, en el aire,
#   en tamaño real (companero_real.gd). Llora, mueve la boca sin sonido y señala
#   hacia el dormitorio, donde el celular vibra muy débil. Los pensamientos tapan
#   todo. (Lo llama el puzle 5 al terminar, en el recibidor: puzle_5.gd.) Se le
#   puede dar el lugar; si no, aparece delante de la persona.
# - empezar(): los tres momentos, desde la puerta del dormitorio hasta el celular
#   (lo llama el candado del puzle 6 al abrirse). No hay elección: la persona va por
#   un carril que solo deja avanzar (jugador.gd).
#   1. "No lo tomes, vas a molestar." El Compañero, en el camino al celular, le
#      extiende la mano a la persona: solo puede avanzar hacia su mano.
#   2. Al llegar a él, se disuelve y reaparece detrás, junto a la mesita, señalando
#      el celular. "¿Ves? No está aquí de
#      verdad. Nadie está." Escribe: "Estoy bien. Sigue."
#   3. Frente al celular, el Compañero ya no aparece en ningún lado y los
#      pensamientos suenan todos juntos, al máximo. Ahí sigue el paso 3 del puzle
#      6 (la contraseña): señal frente_al_celular.
# - Telemetría: cuánto tarda en cada momento (solo si el equipo la encendió).
#
# Las frases son de la historia, tal cual.
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

signal frente_al_celular

const CENTRO := Vector2(7.0, 6.0)
const CELULAR := Vector2(10.36, 11.51)          # sobre la mesita de noche del dormitorio, al lado de la lámpara
const CARRIL_DESDE := Vector2(7.9, 9.5)          # recién entrando por la puerta
const CARRIL_HASTA := Vector2(10.45, 10.85)      # frente a la mesita
const EN_EL_CAMINO_1 := 0.45                     # dónde está el Compañero en el momento 1 (parte del camino)
const EN_EL_CAMINO_2 := 0.88                     # dónde reaparece, detrás
const AL_TOCARLO := 0.75                         # metros: la persona llega a su mano
const AL_LLEGAR := 0.35                          # metros del final del carril: frente al celular
const DELANTE_DE_LA_PERSONA := 1.8               # metros, en la aparición
const SEGUNDOS_APARICION := 14.0
const VOLUMEN_VIBRACION_DB := -24.0              # muy débil: los pensamientos no dejan oírla
const MAS_FUERTE_DB := 5.0                       # los pensamientos al máximo, en el momento 3
const MENSAJE := "Estoy bien. Sigue."           # de la historia, tal cual
const CORO := ["a3_abre_la_puerta", "a3_no_te_muevas", "a3_llama", "a3_nadie_contesta", "a3_vas_a_molestar", "a3_nadie_esta"]

var companero_real: Node3D
var celular: Node3D
var vibracion: AudioStreamPlayer3D
var momento := 0                                 # 0 = todavía no; 1, 2, 3; 4 = terminó
var tiempos := {}                                # momento -> segundos
var en_la_aparicion := false

var _desde := 0.0
var _aparicion := 0.0


func _ready() -> void:
	add_to_group("momentos")
	companero_real = Node3D.new()
	companero_real.name = "companero_real"
	companero_real.set_script(load("res://scripts/companero_real.gd"))
	add_child(companero_real)
	_crear_celular()
	vibracion = AudioStreamPlayer3D.new()
	vibracion.name = "vibracion"
	vibracion.stream = sonido_de_vibracion()
	vibracion.position = _en_plano(CELULAR, 0.6)
	vibracion.volume_db = VOLUMEN_VIBRACION_DB
	vibracion.unit_size = 2.0
	add_child(vibracion)
	_mostrar_celular()


func _physics_process(delta: float) -> void:
	_mostrar_celular()
	_poner_celular_sobre_la_mesita()
	if en_la_aparicion:
		_aparicion += delta
		var jugador := _jugador()
		if _aparicion >= SEGUNDOS_APARICION or (jugador and jugador.global_position.distance_to(companero_real.global_position) > 4.5):
			terminar_aparicion()
	if momento == 0 or momento >= 4:
		return
	var jugador := _jugador()
	if jugador == null:
		return
	var aqui := Vector2(jugador.global_position.x, jugador.global_position.z)
	if momento == 1 and aqui.distance_to(Vector2(companero_real.global_position.x, companero_real.global_position.z)) <= AL_TOCARLO:
		_momento_2()
	elif momento == 2 and jugador.progreso_en_el_carril() >= 1.0 - AL_LLEGAR / _largo():
		_momento_3()


# ------------------------------------------------------------------
# el Compañero en tamaño real (después del puzle 5)
# ------------------------------------------------------------------

func aparecer_en_tamano_real(lugar := Vector3.INF) -> void:
	var jugador := _jugador()
	if jugador == null:
		return
	if lugar == Vector3.INF:
		var camara: Camera3D = jugador.get_node("camara_pivot/camara")
		var adelante := -camara.global_basis.z
		adelante.y = 0.0
		adelante = adelante.normalized()
		lugar = jugador.global_position + adelante * DELANTE_DE_LA_PERSONA
		lugar.y = jugador.global_position.y - 0.05
	_ocultar_el_companero_de_los_vidrios(true)
	companero_real.aparecer_en(lugar, jugador.global_position)
	companero_real.llorar()
	companero_real.apuntar(_en_plano(CELULAR, 0.6))   # señala hacia el dormitorio
	en_la_aparicion = true
	_aparicion = 0.0
	vibracion.play()
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.coro(CORO.slice(0, 4))
	_registrar("companero_tamano_real", {})


func terminar_aparicion() -> void:
	if not en_la_aparicion:
		return
	en_la_aparicion = false
	companero_real.apuntar(Vector3.INF)
	companero_real.disolver()
	companero_real.llorar(false)
	_ocultar_el_companero_de_los_vidrios(false)


# ------------------------------------------------------------------
# los tres momentos hacia el celular (después de abrir el candado del puzle 6)
# ------------------------------------------------------------------

func empezar() -> void:
	if momento != 0:
		return
	terminar_aparicion()
	var jugador := _jugador()
	if jugador:
		jugador.poner_carril(_en_plano(CARRIL_DESDE, 0.0), _en_plano(CARRIL_HASTA, 0.0))
	_ocultar_el_companero_de_los_vidrios(true)
	if not vibracion.playing:
		vibracion.play()
	_momento_1()


func _momento_1() -> void:
	momento = 1
	_desde = _ahora()
	var lugar := _en_plano(CARRIL_DESDE.lerp(CARRIL_HASTA, EN_EL_CAMINO_1), 0.0)
	var jugador := _jugador()
	var quien: Vector3 = jugador.global_position if jugador else _en_plano(CARRIL_DESDE, 0.0)
	companero_real.aparecer_en(lugar, quien)
	companero_real.llorar(false)
	# le extiende la mano a la persona, en el camino al celular: "avanza hacia su mano"
	companero_real.apuntar(quien + Vector3(0, 1.1, 0))
	_decir("a3_vas_a_molestar")


func _momento_2() -> void:
	_anotar_tiempo(1)
	momento = 2
	_desde = _ahora()
	# al tocarlo se disuelve y reaparece detrás, más cerca del celular
	companero_real.disolver()
	await get_tree().create_timer(0.6, false).timeout
	if momento != 2:
		return
	var lugar := _en_plano(CARRIL_DESDE.lerp(CARRIL_HASTA, EN_EL_CAMINO_2), 0.0) + _costado() * 0.45
	var jugador := _jugador()
	companero_real.aparecer_en(lugar, jugador.global_position if jugador else Vector3.ZERO)
	companero_real.apuntar(_en_plano(CELULAR, 0.6))
	_decir("a3_nadie_esta")
	var chat := get_tree().get_first_node_in_group("chat")
	if chat:
		chat.recibir(MENSAJE)


func _momento_3() -> void:
	_anotar_tiempo(2)
	momento = 3
	_desde = _ahora()
	# el Compañero ya no aparece en ningún lado
	companero_real.apuntar(Vector3.INF)
	companero_real.disolver()
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		for id in CORO:
			pensamientos.decir(id, {"volumen_db": pensamientos.VOLUMEN_POR_ACTO[3] + MAS_FUERTE_DB, "paneo": randf_range(-1.0, 1.0)})
	frente_al_celular.emit()


# El paso 3 del puzle 6 (la contraseña) avisa que terminó: se quita el carril.
func terminar() -> void:
	if momento == 3:
		_anotar_tiempo(3)
	momento = 4
	vibracion.stop()
	var jugador := _jugador()
	if jugador:
		jugador.quitar_carril()


# ------------------------------------------------------------------
# el celular del Acto III y su vibración
# ------------------------------------------------------------------

func _crear_celular() -> void:
	celular = Node3D.new()
	celular.name = "celular_acto_3"
	celular.position = _en_plano(CELULAR, 0.6)
	celular.rotation.y = 0.4
	add_child(celular)
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.05, 0.05, 0.06)
	var caja := MeshInstance3D.new()
	caja.mesh = BoxMesh.new()
	caja.mesh.size = Vector3(0.075, 0.009, 0.155)
	caja.mesh.material = negro
	caja.position.y = 0.0045
	celular.add_child(caja)


func _mostrar_celular() -> void:
	celular.visible = _estado().acto >= 3


# Sobre la mesita: la de hospital es más alta que la de casa, y en el Acto III cambian.
# Va sobre la que más se ve (a media altura quedaba escondido dentro del cajón de
# la de hospital).
func _poner_celular_sobre_la_mesita() -> void:
	var muebles := get_tree().get_first_node_in_group("muebles")
	var real: float = muebles.real if muebles else 0.0
	var alto := 0.555 if real >= 0.5 else 0.765
	celular.position.y = alto + (0.003 * sin(Time.get_ticks_msec() * 0.06) if vibracion.playing else 0.0)


# Un zumbido grave que se corta y vuelve, como un celular vibrando sobre madera. En bucle.
static func sonido_de_vibracion() -> AudioStreamWAV:
	var frecuencia := 22050
	var duracion := 1.2
	var muestras := int(duracion * frecuencia)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	for i in muestras:
		var t := float(i) / frecuencia
		var encendido := 1.0 if fmod(t, 1.2) < 0.45 else 0.0
		var entrada := clampf(fmod(t, 1.2) / 0.02, 0.0, 1.0) * clampf((0.45 - fmod(t, 1.2)) / 0.02, 0.0, 1.0)
		var valor := (sin(TAU * 160.0 * t) * 0.7 + sin(TAU * 320.0 * t) * 0.3) * encendido * entrada
		datos.encode_s16(i * 2, int(clampf(valor * 0.6, -1.0, 1.0) * 32767.0))
	var sonido := AudioStreamWAV.new()
	sonido.format = AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate = frecuencia
	sonido.stereo = false
	sonido.data = datos
	sonido.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sonido.loop_end = muestras
	return sonido


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _ocultar_el_companero_de_los_vidrios(si: bool) -> void:
	var companero := get_tree().get_first_node_in_group("companero")
	if companero == null:
		return
	if si:
		companero.ocultar()
		companero.modo_automatico = false
	else:
		companero.volver_al_modo_automatico()


func _anotar_tiempo(numero: int) -> void:
	tiempos[numero] = snappedf(_ahora() - _desde, 0.1)
	_registrar("momento_celular", {"momento": numero, "segundos": tiempos[numero]})


func _decir(id: String) -> void:
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir(id)


func _costado() -> Vector3:
	var d := (CARRIL_HASTA - CARRIL_DESDE).normalized()
	return Vector3(d.y, 0.0, d.x)   # a la izquierda del camino, en Godot (z = -y del plano)


func _largo() -> float:
	return CARRIL_DESDE.distance_to(CARRIL_HASTA)


func _jugador() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("jugador")


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0


static func _en_plano(p: Vector2, alto: float) -> Vector3:
	return Vector3(p.x - CENTRO.x, alto, CENTRO.y - p.y)


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
