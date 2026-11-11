extends Node3D

# Puzle 6: el celular, el mega puzle final (tarea 4.6, Acto III).
#
# - Después del puzle 5, el Compañero en tamaño real señala el dormitorio y el
#   cable blanco llega hasta la mesita. La puerta no tiene llave: la persona entra
#   y ve el celular vibrando ("[E] Tomar el celular").
# - El rechazo: al intentar tomarlo, no puede. La pantalla se distorsiona, los
#   pensamientos suenan todos a la vez y algo la empuja hacia atrás, sin control,
#   hasta el pasillo (sigue mirando el celular mientras se aleja). La puerta se
#   cierra de golpe y aparece un candado de cuatro números. "Eso no es para ti."
#   El celular sigue vibrando del otro lado, muy débil.
# - Paso 1, volver al presente: los pensamientos quedan a su volumen máximo, no
#   dejan pensar (el candado no se puede usar) y cuesta acercarse a la puerta
#   (camina más lento y la vista se mece). En la sala hay cuatro cosas, una por cada
#   sentido: la ventana grande (mirar), la tierra de la planta marchita (tocar), la
#   lluvia contra la ventana oeste (escuchar) y la taza de café (oler, agregada el
#   02/11/2026). Alcanza con tres de las cuatro. Cada una baja el volumen ("Esto no
#   sirve de nada."). El Compañero, en la ventana grande de la sala, mira hacia la
#   siguiente sin señalarla. Con tres hay silencio y la puerta ya no cuesta.
#   Arriba de la pantalla, la barra de los pensamientos (02/11/2026): cada sentido
#   la llena un tercio; llena, "Los pensamientos se callan.", se va y el candado
#   acepta el código. Así se ve cuánto falta.
# - Paso 2, las cartas: las ocho cartas de la entrada (cartas.gd), ordenadas por la
#   fecha del sello, dicen "La clave es el día que nos conocimos." Detrás de la foto
#   de la sala: 12 de marzo. El candado abre con 1203 y empiezan los tres momentos
#   hacia el celular (momentos.gd).
# - Paso 3, lo que no llegó: frente al celular, "[E] Desbloquear el celular" pide
#   una contraseña: CERCA, las letras que faltaban en los mensajes cortados del Acto
#   II. Con ella el puzle se resuelve (la lucidez llega a 100) y empieza el final
#   (final.gd, tarea 4.3): entra una llamada y "[E] Contestar" sale sobre el celular.
# - La ayuda del Compañero cambia según el paso (companero_dialogos.gd).
# - Banderas: celular_rechazado, sentido_mirar, sentido_tocar, sentido_escuchar, sentido_oler,
#   cartas_ordenadas, vio_la_foto, candado_del_celular_abierto. Cada una se guarda
#   en el momento (guardado.gd).
# - Telemetría: celular_rechazo, sentido, pensamientos_calmados, cartas_mirar,
#   cartas_polvo, cartas_orden, foto_atras, codigo_probado, contrasena_probada,
#   celular_desbloqueado.
#
# Textos aprobados el 29 y el 30/10/2026.
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

signal desbloqueado

const Jugador := preload("res://scripts/jugador.gd")
const PUZLE := "celular"
const CODIGO := "1203"
const CONTRASENA := "CERCA"
const CENTRO := Vector2(7.0, 6.0)
const TEXTO_TOMAR := "[E] Tomar el celular"
const TEXTO_DESBLOQUEAR := "[E] Desbloquear el celular"
const NO_ES_ESA := "No es esa."
# Lo que se mira para tomarlo cubre toda la mesita y sube hasta más arriba de la
# del hospital: con la casa, la mesita es más baja y el celular baja con ella, pero
# lo que choca de la mesita sigue a la altura de la del hospital y lo tapaba. Va
# en la capa de lo que solo se mira (jugador.gd): nadie choca con ello.
const ANCHO_TOMAR := 0.7
const ALTO_TOMAR := 0.45
const AVISO_CANDADO := "Tiene un candado."
const AVISO_SIN_CANDADO := "Está cerrada con llave."   # el de puerta.gd
# el empujón: primero hasta la puerta del dormitorio y después al pasillo
const EMPUJE := [Vector2(8.2, 9.5), Vector2(6.5, 9.5)]
const VELOCIDAD_EMPUJE := 2.2                  # metros por segundo
const SEGUNDOS_MAXIMO_EMPUJE := 4.0            # si algo lo traba, llega igual
const AFUERA_X := 7.1                          # ya salió del dormitorio: la puerta se puede cerrar
const SEGUNDOS_PORTAZO := 0.18
const SEGUNDOS_ANTES_DE_LA_FRASE := 0.6
const SEGUNDOS_DISTORSION_SALE := 1.2
const SEGUNDOS_ANTES_DE_LOS_MOMENTOS := 0.7    # que la puerta termine de abrirse
# el candado, en la pared del pasillo junto a la puerta del dormitorio
const CANDADO := {"x": 7.43, "y": 10.2, "alto": 1.1, "mira": "O"}
const PUERTA := Vector2(7.5, 9.5)

# paso 1: los tres sentidos. El orden en que el Compañero los mira.
# (oler, la taza de café de la sala, se agregó el 02/11/2026: alcanza con tres de los cuatro)
const SENTIDOS := {
	"mirar": {"pista": "[E] Mirar por la ventana", "dice": "Una luz gris. Afuera es de día, aunque no se note."},
	"tocar": {"pista": "[E] Tocar la tierra", "dice": "La tierra está seca. Se deshace entre los dedos."},
	"escuchar": {"pista": "[E] Escuchar", "dice": "Llueve. Cada gota pega en el vidrio, una por una."},
	"oler": {"pista": "[E] Oler el café", "dice": "El café está frío. Ya no huele a nada."},   # aprobado el 02/11/2026
}
const SENTIDOS_PARA_CALMAR := 3
# los sentidos que se hacen con un objeto de la sala (examinable.gd): cambian su texto en el paso 1
const OBJETOS_DE_LOS_SENTIDOS := {"tocar": "planta_marchita", "oler": "taza_vieja"}
const NO_DEJAN_PENSAR := "Los pensamientos no dejan pensar."
# la barra de los pensamientos (textos aprobados el 02/11/2026)
const TEXTO_BARRA := "Los pensamientos"
const SE_CALLAN := "Los pensamientos se callan."
const SUAVIDAD_BARRA := 4.0
const SEGUNDOS_BARRA_LLENA := 2.5            # llena, con "se callan", antes de irse
const SEGUNDOS_BARRA_SALE := 1.0
# en Godot: el alféizar de la ventana grande de la sala (debajo del vidrio: el
# vidrio sigue siendo del Compañero, "[E] Hablar") y el vidrio de la ventana oeste
# (debajo está el sofá; en el paso 1 el Compañero no usa esa ventana)
const ALFEIZAR_MIRAR := {"centro": Vector3(-4.0, 0.78, 5.88), "tamano": Vector3(2.0, 0.25, 0.25)}
const VIDRIO_LLUVIA := {"centro": Vector3(-6.85, 1.5, 3.5), "tamano": Vector3(0.15, 1.2, 1.4)}
const VENTANA_DEL_COMPANERO := "ventana_sala"
const RUIDO_MAXIMO_DB := 8.0                   # después del empujón, sobre el volumen del acto
const SUAVIDAD_RUIDO := 1.5
const CERCA_DE_LA_PUERTA := 2.5                # metros: aquí cuesta acercarse
const FRENO_CERCA := 0.5
const MECER := 0.035
const SEGUNDOS_ANTES_DE_PROTESTAR := 1.2
# paso 2: las cartas y la foto
const CARTAS := Vector2(6.75, 0.5)
const TEXTO_CARTAS := "[E] Mirar las cartas"
const TEXTO_FOTO := "[E] Dar vuelta la foto"
const DETRAS_DE_LA_FOTO := "Atrás, escrito a mano: 12 de marzo."

@export var puerta: NodePath

var candado: StaticBody3D
var contrasena: StaticBody3D
var tomar: StaticBody3D
var alfeizares := {}                           # "mirar" / "escuchar" -> StaticBody3D
var mirar_cartas: StaticBody3D
var cartas: CanvasLayer
var final_del_juego: Node                       # final.gd (tarea 4.3)
var barra_pensamientos: CanvasLayer
var lleno_pensamientos := 0.0                  # de 0 a 1: un tercio por sentido
var lluvia: AudioStreamPlayer3D
var empujando := false
var golpe: AudioStreamPlayer3D
var frente_al_celular := false

var _tramo := 0
var _empujado := 0.0
var _cerro := false
var _distorsion: ColorRect
var _fuerza := 0.0
var _tween_distorsion: Tween
var _resuelto_el_5_en := -1.0
var _ruido := 0.0
var _paso := 0
var _frenando := false
var _tiempo := 0.0
var _cartas_vistas := false
var _cambiados := {}                           # sentido -> true: el objeto tiene el texto del sentido
var _foto_cambiada := false
var _textos_originales := {}                   # sentido / "foto" -> [pista, descripción]
var _barra_fondo: ColorRect
var _barra: ColorRect
var _etiqueta_barra: Label
var _llena_desde := -1.0


func _ready() -> void:
	add_to_group("restaurable")
	add_to_group("puzle_6")
	_crear_tomar()
	_crear_candado()
	_crear_contrasena()
	_crear_distorsion()
	_crear_alfeizares()
	_crear_cartas()
	_crear_barra_pensamientos()
	final_del_juego = Node.new()
	final_del_juego.name = "final"
	final_del_juego.set_script(load("res://scripts/final.gd"))
	add_child(final_del_juego)
	golpe = AudioStreamPlayer3D.new()
	golpe.name = "portazo"
	golpe.stream = sonido_de_portazo()
	golpe.position = _en_plano(7.5, 9.5, 1.2)
	add_child(golpe)
	lluvia = AudioStreamPlayer3D.new()
	lluvia.name = "lluvia"
	lluvia.stream = sonido_de_lluvia()
	lluvia.position = VIDRIO_LLUVIA.centro
	lluvia.volume_db = -6.0
	lluvia.unit_size = 1.5
	lluvia.max_distance = 9.0
	add_child(lluvia)
	_estado().puzle_resuelto.connect(_al_resolver_un_puzle)
	_mostrar_candado(false)
	_conectar_objetos.call_deferred()


# Al continuar una partida guardada o en una escena de prueba: si ya la rechazó,
# la puerta está cerrada con candado (hasta que se abrió con 1203).
func restaurar() -> void:
	empujando = false
	if not _estado().tiene("final"):
		final_del_juego.reiniciar()
	_cerro = false
	frente_al_celular = false
	_llena_desde = -1.0
	_etiqueta_barra.text = TEXTO_BARRA
	var jugador := _jugador()
	if jugador:
		jugador.empuje = Vector3.ZERO
	var estado := _estado()
	var cerrada: bool = fue_rechazada() and not estado.tiene("candado_del_celular_abierto") and not estado.puzle_esta_resuelto(PUZLE)
	var la_puerta: Node3D = get_node(puerta)
	if cerrada:
		_cerrar_con_candado(la_puerta, false)
	else:
		la_puerta.llave = ""
		la_puerta.aviso_cerrada = AVISO_SIN_CANDADO
		if la_puerta.con_llave:
			la_puerta.poner_como_estaba(false, la_puerta.abierta)
	_mostrar_candado(cerrada)
	if estado.tiene("cartas_ordenadas"):
		cartas.poner_ordenadas()
	_ruido = _ruido_buscado()
	_paso = paso()
	_poner_al_companero()
	# al continuar una partida: el celular sigue vibrando y, si el candado ya se
	# abrió, los tres momentos vuelven a empezar desde la puerta (si no, la
	# contraseña no se podría escribir nunca)
	var momentos := _momentos()
	if momentos and estado.acto == 3 and estado.puzle_esta_resuelto("dos_capas") and not estado.puzle_esta_resuelto(PUZLE):
		if not momentos.vibracion.playing:
			momentos.vibracion.play()
		if paso() == 3 and momentos.momento == 0:
			momentos.empezar()


# Dónde guardar a la persona (guardado.gd): en medio del empujón, donde termina
# (en el pasillo, con la puerta ya cerrada); si no, Vector3.INF (donde está).
func lugar_al_guardar() -> Vector3:
	if not empujando:
		return Vector3.INF
	var final: Vector2 = EMPUJE[-1]
	return _en_plano(final.x, final.y, _jugador().global_position.y if _jugador() else 0.05)


func fue_rechazada() -> bool:
	return _estado().acto == 3 and _estado().tiene("celular_rechazado")


func se_puede_tomar() -> bool:
	var estado := _estado()
	return estado.acto == 3 and estado.puzle_esta_resuelto("dos_capas") and not estado.tiene("celular_rechazado") \
			and not empujando


func se_puede_desbloquear() -> bool:
	return paso() == 3 and frente_al_celular


# En qué paso está: 0 = todavía no (o ya se resolvió); 1 = volver al presente;
# 2 = las cartas y el candado; 3 = la contraseña.
func paso() -> int:
	var estado := _estado()
	if not fue_rechazada() or estado.puzle_esta_resuelto(PUZLE):
		return 0
	if not calmado():
		return 1
	if not estado.tiene("candado_del_celular_abierto"):
		return 2
	return 3


func sentidos_hechos() -> int:
	var hechos := 0
	for sentido in SENTIDOS:
		if _estado().tiene("sentido_" + sentido):
			hechos += 1
	return hechos


func calmado() -> bool:
	return sentidos_hechos() >= SENTIDOS_PARA_CALMAR


# Cuánto más fuerte suenan los pensamientos (lucidez_mundo.gd lo suma al canal).
func ruido_db() -> float:
	return _ruido


func _physics_process(delta: float) -> void:
	_tiempo += delta
	var momentos := _momentos()
	if momentos:
		tomar.global_position = momentos.celular.global_position + Vector3(0, ALTO_TOMAR / 2.0 - 0.03, 0)
	if se_puede_tomar():
		tomar.texto_pista = TEXTO_TOMAR
	elif se_puede_desbloquear():
		tomar.texto_pista = TEXTO_DESBLOQUEAR
	elif final_del_juego.se_puede_contestar():
		tomar.texto_pista = final_del_juego.TEXTO_CONTESTAR
	else:
		tomar.texto_pista = ""
	tomar.get_node("forma").disabled = tomar.texto_pista == ""
	if empujando:
		_empujar(delta)
	var ahora := paso()
	if ahora != _paso:
		_cambio_de_paso(ahora)
	_ruido = lerpf(_ruido, _ruido_buscado(), 1.0 - exp(-delta * SUAVIDAD_RUIDO))
	candado.bloqueado_con = NO_DEJAN_PENSAR if ahora == 1 else ""
	_poner_los_sentidos(ahora == 1)
	_mover_la_barra(delta, ahora)
	_cuesta_acercarse(ahora == 1 and not empujando)
	var con_cartas: bool = fue_rechazada() and not _estado().puzle_esta_resuelto(PUZLE)
	mirar_cartas.texto_pista = TEXTO_CARTAS if con_cartas else ""
	mirar_cartas.get_node("forma").disabled = not con_cartas
	_poner_la_foto(con_cartas)
	if con_cartas and not lluvia.playing:
		lluvia.play()
	elif not con_cartas and lluvia.playing:
		lluvia.stop()


func _ruido_buscado() -> float:
	if paso() != 1:
		return 0.0
	return RUIDO_MAXIMO_DB * float(SENTIDOS_PARA_CALMAR - mini(sentidos_hechos(), SENTIDOS_PARA_CALMAR)) / SENTIDOS_PARA_CALMAR


# Al pasar de un paso a otro, la ayuda del Compañero empieza otra vez por la menos clara.
func _cambio_de_paso(ahora: int) -> void:
	_paso = ahora
	var chat := get_tree().get_first_node_in_group("chat")
	if chat and chat.respuestas:
		chat.respuestas.nivel_de_ayuda.erase(PUZLE)
	_poner_al_companero()


# ------------------------------------------------------------------
# el rechazo
# ------------------------------------------------------------------

func intentar_tomar() -> void:
	if final_del_juego.se_puede_contestar():
		final_del_juego.contestar()
		return
	if se_puede_desbloquear():
		contrasena.abrir()
		return
	if not se_puede_tomar():
		return
	var jugador := _jugador()
	if jugador == null:
		return
	_estado().marcar("celular_rechazado")
	_registrar("celular_rechazo", {"segundos": snappedf(_ahora() - _resuelto_el_5_en, 0.1) if _resuelto_el_5_en >= 0.0 else -1.0})
	var momentos := _momentos()
	if momentos:
		momentos.terminar_aparicion()
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.coro(["a3_abre_la_puerta", "a3_no_te_muevas", "a3_llama", "a3_nadie_contesta"])
	_distorsionar(1.0, 0.3)
	jugador.bloqueado = true
	var la_puerta: Node3D = get_node(puerta)
	if not la_puerta.abierta:
		la_puerta.abrir()
	empujando = true
	_cerro = false
	_tramo = 0
	_empujado = 0.0


# La persona va hacia atrás, sin control, mirando el celular.
func _empujar(delta: float) -> void:
	var jugador := _jugador()
	if jugador == null:
		return
	_empujado += delta
	var aqui := Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)
	if _tramo < EMPUJE.size() and aqui.distance_to(EMPUJE[_tramo]) < 0.15:
		_tramo += 1
	if _empujado >= SEGUNDOS_MAXIMO_EMPUJE and _tramo < EMPUJE.size():
		var final: Vector2 = EMPUJE[-1]
		jugador.global_position = _en_plano(final.x, final.y, jugador.global_position.y)
		_tramo = EMPUJE.size()
	if _tramo >= EMPUJE.size():
		jugador.empuje = Vector3.ZERO
		jugador.velocity = Vector3.ZERO
		_terminar_el_empujon()
		return
	var hacia: Vector2 = EMPUJE[_tramo]
	var direccion := (hacia - aqui).normalized()
	jugador.empuje = Vector3(direccion.x, 0.0, -direccion.y) * VELOCIDAD_EMPUJE
	var momentos := _momentos()
	if momentos:
		var celular: Vector3 = momentos.celular.global_position
		var mirar := Vector3(celular.x, jugador.global_position.y, celular.z)
		if mirar.distance_to(jugador.global_position) > 0.2:
			jugador.look_at(mirar)
	if not _cerro and aqui.x < AFUERA_X:
		_portazo()


func _portazo() -> void:
	_cerro = true
	_cerrar_con_candado(get_node(puerta), true)
	golpe.play()
	_mostrar_candado(true)


func _terminar_el_empujon() -> void:
	empujando = false
	if not _cerro:
		_portazo()
	var jugador := _jugador()
	if jugador:
		jugador.bloqueado = false
	_distorsionar(0.0, SEGUNDOS_DISTORSION_SALE)
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_LA_FRASE, false).timeout
	_decir("a3_no_es_para_ti")


func _cerrar_con_candado(la_puerta: Node3D, de_golpe: bool) -> void:
	la_puerta.llave = "codigo"
	la_puerta.aviso_cerrada = AVISO_CANDADO
	if de_golpe:
		la_puerta.cerrar(SEGUNDOS_PORTAZO)
		la_puerta.con_llave = true
	else:
		la_puerta.poner_como_estaba(true, false)


# ------------------------------------------------------------------
# paso 1: volver al presente
# ------------------------------------------------------------------

func sentir(sentido: String) -> void:
	if paso() != 1 or _estado().tiene("sentido_" + sentido):
		return
	_estado().marcar("sentido_" + sentido)
	if not sentido in OBJETOS_DE_LOS_SENTIDOS:   # el objeto ya lo muestra (examinable.gd)
		_avisar(SENTIDOS[sentido].dice)
	_registrar("sentido", {"cual": sentido, "hechos": sentidos_hechos()})
	_poner_al_companero()
	if calmado():
		_registrar("pensamientos_calmados", {})
		_llena_desde = _tiempo
		_etiqueta_barra.text = SE_CALLAN
		var pensamientos := get_tree().get_first_node_in_group("pensamientos")
		if pensamientos:
			pensamientos.callar()
		return
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_PROTESTAR, false).timeout
	if paso() == 1:
		_decir("a3_no_sirve")


# Las cuatro cosas de la sala se pueden usar solo en el paso 1, y cada una una vez.
func _poner_los_sentidos(en_el_paso_1: bool) -> void:
	for sentido in alfeizares:
		var activo: bool = en_el_paso_1 and not _estado().tiene("sentido_" + sentido)
		alfeizares[sentido].texto_pista = SENTIDOS[sentido].pista if activo else ""
		alfeizares[sentido].get_node("forma").disabled = not activo
	for sentido in OBJETOS_DE_LOS_SENTIDOS:
		var objeto := _objeto(OBJETOS_DE_LOS_SENTIDOS[sentido])
		if objeto == null:
			continue
		var activo: bool = en_el_paso_1 and not _estado().tiene("sentido_" + sentido)
		if activo and not _cambiados.has(sentido):
			_cambiados[sentido] = true
			_textos_originales[sentido] = [objeto.texto_pista, objeto.descripcion]
			objeto.texto_pista = SENTIDOS[sentido].pista
			objeto.descripcion = SENTIDOS[sentido].dice
		elif not activo and _cambiados.has(sentido):
			_cambiados.erase(sentido)
			objeto.texto_pista = _textos_originales[sentido][0]
			objeto.descripcion = _textos_originales[sentido][1]


# La barra de los pensamientos, arriba de la pantalla: se ve en el paso 1 y se
# llena un tercio con cada sentido (alcanza con tres). Llena, dice "Los pensamientos se callan." un
# momento y se va.
func _mover_la_barra(delta: float, ahora: int) -> void:
	var buscado := float(mini(sentidos_hechos(), SENTIDOS_PARA_CALMAR)) / SENTIDOS_PARA_CALMAR
	var alfa := 0.0
	if _llena_desde >= 0.0:
		buscado = 1.0
		var pasaron := _tiempo - _llena_desde
		alfa = 1.0 - clampf((pasaron - SEGUNDOS_BARRA_LLENA) / SEGUNDOS_BARRA_SALE, 0.0, 1.0)
		if alfa == 0.0:
			_llena_desde = -1.0
	elif ahora == 1 and not empujando:
		alfa = 1.0
	else:
		lleno_pensamientos = buscado
	lleno_pensamientos = lerpf(lleno_pensamientos, buscado, 1.0 - exp(-delta * SUAVIDAD_BARRA))
	_barra.size.x = _barra_fondo.size.x * lleno_pensamientos
	_barra_fondo.modulate.a = alfa
	_etiqueta_barra.modulate.a = alfa
	barra_pensamientos.visible = alfa > 0.0


func barra_llena() -> bool:
	return _llena_desde >= 0.0


func _al_mirar_un_objeto(sentido: String) -> void:
	if _cambiados.has(sentido):
		sentir(sentido)


# Cerca de la puerta del dormitorio, mientras los pensamientos no dejan pensar,
# cuesta acercarse: camina más lento y la vista se mece (como el celular del Acto II).
func _cuesta_acercarse(si: bool) -> void:
	var jugador := _jugador()
	if jugador == null:
		return
	var cerca: bool = si and jugador.global_position.y < 1.5 and _plano(jugador.global_position).distance_to(PUERTA) <= CERCA_DE_LA_PUERTA
	if cerca:
		_frenando = true
		jugador.freno = FRENO_CERCA
		jugador.camara_pivot.rotation.z = sin(_tiempo * 1.3) * MECER
	elif _frenando:
		_frenando = false
		jugador.freno = 1.0
		jugador.camara_pivot.rotation.z = 0.0


# En el paso 1 el Compañero se queda en la ventana grande de la sala y mira hacia
# la siguiente cosa, sin señalarla. Después vuelve a moverse solo.
func _poner_al_companero() -> void:
	var companero := get_tree().get_first_node_in_group("companero")
	var ventana := get_node_or_null("../superficies/" + VENTANA_DEL_COMPANERO)
	if companero == null or ventana == null:
		return
	if paso() != 1:
		companero.quitar_gesto(ventana)
		if not companero.modo_automatico and companero.actual == ventana:
			companero.volver_al_modo_automatico()
		return
	if companero.actual != ventana:
		companero.ir_a(ventana)
	if not _estado().tiene("sentido_mirar"):
		companero.poner_gesto(ventana, "mirar_abajo")      # la luz de su propia ventana
	else:
		companero.poner_gesto(ventana, "mirar_derecha")    # hacia la planta y la ventana oeste


# ------------------------------------------------------------------
# paso 2: las cartas, la foto y el candado
# ------------------------------------------------------------------

func _al_mirar_las_cartas() -> void:
	if not fue_rechazada():
		return
	cartas.abrir()
	_registrar("cartas_mirar", {"paso": paso()})
	if not _cartas_vistas:
		_cartas_vistas = true
		_decir("a3_son_cuentas")


func _al_limpiar(carta: int) -> void:
	_registrar("cartas_polvo", {"carta": carta + 1})


func _al_ordenar(bien: bool) -> void:
	_registrar("cartas_orden", {"correcto": bien})
	if bien:
		_estado().marcar("cartas_ordenadas")


# Detrás de la foto de la sala: la fecha del día que se conocieron.
func _poner_la_foto(con_cartas: bool) -> void:
	var foto := _objeto("foto")
	if foto == null:
		return
	if con_cartas and not _foto_cambiada:
		_foto_cambiada = true
		_textos_originales["foto"] = [foto.texto_pista, foto.descripcion]
		foto.texto_pista = TEXTO_FOTO
		foto.descripcion = DETRAS_DE_LA_FOTO
	elif not con_cartas and _foto_cambiada:
		_foto_cambiada = false
		foto.texto_pista = _textos_originales.foto[0]
		foto.descripcion = _textos_originales.foto[1]


func _al_mirar_la_foto() -> void:
	if _foto_cambiada:
		_estado().marcar("vio_la_foto")
		_registrar("foto_atras", {})


func _al_probar(codigo: String) -> void:
	_registrar("codigo_probado", {"puzle": PUZLE, "correcto": codigo == CODIGO})
	if codigo != CODIGO or paso() != 2:
		candado.rechazar()
		return
	candado.cerrar()
	_mostrar_candado(false)
	_estado().marcar("candado_del_celular_abierto")
	get_node(puerta).desbloquear(true)
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_LOS_MOMENTOS, false).timeout
	var momentos := _momentos()
	if momentos:
		momentos.empezar()


func _mostrar_candado(si: bool) -> void:
	candado.visible = si
	candado.texto_pista = "[E] Usar el candado" if si else ""
	for forma in candado.find_children("*", "CollisionShape3D", false, false):
		forma.set_deferred("disabled", not si)


# ------------------------------------------------------------------
# paso 3: la contraseña
# ------------------------------------------------------------------

func _al_llegar_frente_al_celular() -> void:
	frente_al_celular = true


func _al_probar_contrasena(palabra: String) -> void:
	_registrar("contrasena_probada", {"correcta": palabra == CONTRASENA})
	if palabra != CONTRASENA or paso() != 3:
		contrasena.rechazar(NO_ES_ESA)
		return
	contrasena.cerrar()
	var estado := _estado()
	estado.resolver_puzle(PUZLE, estado.COMPANERO)   # la lucidez llega a 100 (estado_juego.gd)
	var momentos := _momentos()
	if momentos:
		momentos.terminar()
	_registrar("celular_desbloqueado", {})
	desbloqueado.emit()
	final_del_juego.empezar()


func _al_resolver_un_puzle(nombre: String, _camino: String) -> void:
	if nombre == "dos_capas":
		_resuelto_el_5_en = _ahora()


# ------------------------------------------------------------------
# lo que se ve y se oye
# ------------------------------------------------------------------

func _conectar_objetos() -> void:
	for sentido in OBJETOS_DE_LOS_SENTIDOS:
		var objeto := _objeto(OBJETOS_DE_LOS_SENTIDOS[sentido])
		if objeto:
			objeto.mirado.connect(_al_mirar_un_objeto.bind(sentido))
	var foto := _objeto("foto")
	if foto:
		foto.mirado.connect(_al_mirar_la_foto)
	var momentos := _momentos()
	if momentos:
		momentos.frente_al_celular.connect(_al_llegar_frente_al_celular)


# Algo que solo se mira (jugador.gd): el rayo lo ve, pero nadie choca con ello.
func _para_mirar(nombre: String, centro: Vector3, tamano: Vector3) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = nombre
	cuerpo.set_script(load("res://scripts/interactuable.gd"))
	cuerpo.texto_pista = ""
	cuerpo.collision_layer = Jugador.SOLO_PARA_MIRAR
	cuerpo.collision_mask = 0
	cuerpo.position = centro
	add_child(cuerpo)
	var forma := CollisionShape3D.new()
	forma.name = "forma"
	forma.shape = BoxShape3D.new()
	forma.shape.size = tamano
	forma.disabled = true
	cuerpo.add_child(forma)
	return cuerpo


func _crear_tomar() -> void:
	tomar = _para_mirar("tomar_celular", Vector3.ZERO, Vector3(ANCHO_TOMAR, ALTO_TOMAR, ANCHO_TOMAR))   # más grande que el celular: fácil de mirar
	tomar.presionado.connect(intentar_tomar)


func _crear_alfeizares() -> void:
	alfeizares["mirar"] = _para_mirar("mirar_por_la_ventana", ALFEIZAR_MIRAR.centro, ALFEIZAR_MIRAR.tamano)
	alfeizares["escuchar"] = _para_mirar("escuchar_la_lluvia", VIDRIO_LLUVIA.centro, VIDRIO_LLUVIA.tamano)
	for sentido in alfeizares:
		alfeizares[sentido].presionado.connect(sentir.bind(sentido))


func _crear_barra_pensamientos() -> void:
	barra_pensamientos = CanvasLayer.new()
	barra_pensamientos.name = "barra_pensamientos"
	barra_pensamientos.layer = 8                  # debajo del final (9) y de la pausa (10)
	barra_pensamientos.visible = false
	add_child(barra_pensamientos)
	_etiqueta_barra = Label.new()
	_etiqueta_barra.text = TEXTO_BARRA
	_etiqueta_barra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta_barra.anchor_right = 1.0
	_etiqueta_barra.anchor_top = 0.05
	_etiqueta_barra.anchor_bottom = 0.05
	_etiqueta_barra.offset_top = -14
	_etiqueta_barra.offset_bottom = 14
	_etiqueta_barra.add_theme_font_size_override("font_size", 18)
	_etiqueta_barra.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	_etiqueta_barra.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	barra_pensamientos.add_child(_etiqueta_barra)
	_barra_fondo = ColorRect.new()
	_barra_fondo.color = Color(1, 1, 1, 0.18)
	_barra_fondo.anchor_left = 0.5
	_barra_fondo.anchor_right = 0.5
	_barra_fondo.anchor_top = 0.09
	_barra_fondo.anchor_bottom = 0.09
	_barra_fondo.offset_left = -180
	_barra_fondo.offset_right = 180
	_barra_fondo.offset_bottom = 8
	barra_pensamientos.add_child(_barra_fondo)
	_barra = ColorRect.new()
	_barra.color = Color(1, 1, 1, 0.85)
	_barra.size = Vector2(0, 8)
	_barra_fondo.add_child(_barra)


func _crear_cartas() -> void:
	mirar_cartas = _para_mirar("mirar_cartas", _en_plano(CARTAS.x, CARTAS.y, 0.1), Vector3(1.0, 0.2, 0.8))
	mirar_cartas.presionado.connect(_al_mirar_las_cartas)
	cartas = CanvasLayer.new()
	cartas.name = "panel_cartas"
	cartas.set_script(load("res://scripts/cartas.gd"))
	add_child(cartas)
	cartas.polvo_limpiado.connect(_al_limpiar)
	cartas.ordenadas.connect(_al_ordenar)


func _crear_candado() -> void:
	candado = StaticBody3D.new()
	candado.name = "candado"
	candado.set_script(load("res://scripts/teclado.gd"))
	candado.largo = 4
	candado.cartel_texto = "CANDADO"
	var grados: float = {"S": 0.0, "N": 180.0, "E": 90.0, "O": -90.0}[CANDADO.mira]
	candado.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(grados)), _en_plano(CANDADO.x, CANDADO.y, CANDADO.alto))
	add_child(candado)
	candado.codigo_probado.connect(_al_probar)


# La pantalla del celular pide la contraseña: el panel del teclado, con letras. No
# se ve en el mundo (se abre desde el celular).
func _crear_contrasena() -> void:
	contrasena = StaticBody3D.new()
	contrasena.name = "contrasena"
	contrasena.set_script(load("res://scripts/teclado.gd"))
	contrasena.largo = CONTRASENA.length()
	contrasena.letras = true
	contrasena.con_chat = true   # para volver a leer los mensajes cortados (11/11/2026)
	contrasena.cartel_texto = "CONTRASEÑA"
	contrasena.texto_pista = ""
	add_child(contrasena)
	for hijo in contrasena.get_children():
		if hijo is VisualInstance3D:
			hijo.visible = false
		elif hijo is CollisionShape3D:
			hijo.disabled = true
	contrasena.codigo_probado.connect(_al_probar_contrasena)


func _crear_distorsion() -> void:
	var capa := CanvasLayer.new()
	capa.name = "distorsion"
	capa.layer = 6
	add_child(capa)
	_distorsion = ColorRect.new()
	_distorsion.set_anchors_preset(Control.PRESET_FULL_RECT)
	_distorsion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_distorsion.visible = false
	var material := ShaderMaterial.new()
	material.shader = load("res://scripts/distorsion.gdshader")
	_distorsion.material = material
	capa.add_child(_distorsion)


# La pantalla se ondula (como el celular del Acto II). Con "Reducir parpadeos", suave.
func _distorsionar(hasta: float, segundos: float) -> void:
	var ajustes := get_node_or_null("/root/Ajustes")
	var material: ShaderMaterial = _distorsion.material
	material.set_shader_parameter("suave", 1.0 if ajustes and ajustes.reducir_parpadeos else 0.0)
	_distorsion.visible = true
	if _tween_distorsion and _tween_distorsion.is_valid():
		_tween_distorsion.kill()
	_tween_distorsion = create_tween()
	_tween_distorsion.tween_method(_poner_fuerza, _fuerza, hasta, segundos)
	if hasta == 0.0:
		_tween_distorsion.tween_callback(func(): _distorsion.visible = false)


func _poner_fuerza(fuerza: float) -> void:
	_fuerza = fuerza
	_distorsion.material.set_shader_parameter("fuerza", fuerza)


func fuerza_de_la_distorsion() -> float:
	return _fuerza if _distorsion.visible else 0.0


# Un portazo, hecho con código: un golpe seco y grave de madera que retumba.
static func sonido_de_portazo() -> AudioStreamWAV:
	var frecuencia := 22050
	var duracion := 1.0
	var muestras := int(duracion * frecuencia)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var azar := RandomNumberGenerator.new()
	azar.seed = 1203   # siempre suena igual
	var grave := 0.0
	for i in muestras:
		var t := float(i) / frecuencia
		var cuerpo := sin(TAU * (70.0 - 25.0 * t) * t) * exp(-t * 6.0)
		var madera := sin(TAU * 180.0 * t) * exp(-t * 22.0) * 0.6
		grave += (azar.randf_range(-1.0, 1.0) - grave) * 0.25
		var seco := grave * exp(-t * 60.0) * 1.6
		datos.encode_s16(i * 2, int(clampf((cuerpo + madera + seco) * 0.8, -1.0, 1.0) * 32767.0))
	var sonido := AudioStreamWAV.new()
	sonido.format = AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate = frecuencia
	sonido.stereo = false
	sonido.data = datos
	return sonido


# La lluvia contra el vidrio, hecha con código: un murmullo suave (ruido filtrado)
# y gotas sueltas que pegan una por una. En bucle; siempre suena igual.
static func sonido_de_lluvia() -> AudioStreamWAV:
	var frecuencia := 22050
	var duracion := 4.0
	var muestras := int(duracion * frecuencia)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var azar := RandomNumberGenerator.new()
	azar.seed = 1210
	var gotas := []
	for i in 46:
		gotas.append([azar.randf_range(0.0, duracion - 0.05), azar.randf_range(1800.0, 3400.0), azar.randf_range(0.25, 0.6)])
	var suave := 0.0
	var mas_suave := 0.0
	for i in muestras:
		var t := float(i) / frecuencia
		suave += (azar.randf_range(-1.0, 1.0) - suave) * 0.35
		mas_suave += (suave - mas_suave) * 0.2
		var valor := (suave - mas_suave) * 0.35
		for gota: Array in gotas:
			var d: float = t - gota[0]
			if d >= 0.0 and d < 0.04:
				valor += sin(TAU * gota[1] * d) * exp(-d * 140.0) * gota[2]
		datos.encode_s16(i * 2, int(clampf(valor, -1.0, 1.0) * 32767.0))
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

func _objeto(nombre: String) -> Node:
	return get_node_or_null("../acto_1_objetos/" + nombre)


func _momentos() -> Node:
	return get_tree().get_first_node_in_group("momentos")


func _jugador() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("jugador")


func _decir(id: String) -> void:
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir(id)


func _avisar(texto: String) -> void:
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		interfaz.avisar(texto)


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0


static func _plano(donde: Vector3) -> Vector2:
	return Vector2(donde.x + CENTRO.x, CENTRO.y - donde.z)


static func _en_plano(x: float, y: float, alto: float) -> Vector3:
	return Vector3(x - CENTRO.x, alto, CENTRO.y - y)


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
