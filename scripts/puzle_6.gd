extends Node3D

# Puzle 6: el celular (tarea 4.6, Acto III). Por ahora solo el comienzo: el
# celular rechaza a la persona y la puerta del dormitorio se cierra con candado.
#
# - Después del puzle 5, el Compañero en tamaño real señala el dormitorio y el
#   cable blanco llega hasta la mesita. La puerta no tiene llave: la persona entra
#   y ve el celular vibrando ("[E] Tomar el celular").
# - Al intentar tomarlo, no puede: la pantalla se distorsiona, los pensamientos
#   suenan todos a la vez y algo la empuja hacia atrás, sin control, hasta el
#   pasillo (sigue mirando el celular mientras se aleja). La puerta se cierra de
#   golpe y aparece un candado de cuatro números. "Eso no es para ti." El celular
#   sigue vibrando del otro lado, muy débil.
# - El candado abre con 1203 (el día que se conocieron, puzle 6 paso 2). Al
#   abrirlo empiezan los tres momentos hacia el celular (momentos.gd).
# - Falta (tarea 4.6): el paso 1 (los tres sentidos calman los pensamientos para
#   poder volver a la puerta), las cartas y la foto del paso 2, y el paso 3 (la
#   contraseña CERCA).
# - Bandera: "celular_rechazado". En el Acto III solo se guarda al empezarlo
#   (guardado.gd): al continuar, todo esto vuelve a pasar.
# - Telemetría: celular_rechazo (cuánto tardó desde el puzle 5), codigo_probado.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const Jugador := preload("res://scripts/jugador.gd")
const PUZLE := "celular"
const CODIGO := "1203"
const CENTRO := Vector2(7.0, 6.0)
const TEXTO_TOMAR := "[E] Tomar el celular"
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

@export var puerta: NodePath

var candado: StaticBody3D
var tomar: StaticBody3D
var empujando := false
var golpe: AudioStreamPlayer3D

var _tramo := 0
var _empujado := 0.0
var _cerro := false
var _distorsion: ColorRect
var _fuerza := 0.0
var _tween_distorsion: Tween
var _resuelto_el_5_en := -1.0


func _ready() -> void:
	add_to_group("restaurable")
	_crear_tomar()
	_crear_candado()
	_crear_distorsion()
	golpe = AudioStreamPlayer3D.new()
	golpe.name = "portazo"
	golpe.stream = sonido_de_portazo()
	golpe.position = _en_plano(7.5, 9.5, 1.2)
	add_child(golpe)
	_estado().puzle_resuelto.connect(_al_resolver_un_puzle)
	_mostrar_candado(false)


# Al continuar una partida guardada o en una escena de prueba: si ya la rechazó,
# la puerta está cerrada con candado.
func restaurar() -> void:
	empujando = false
	_cerro = false
	var jugador := _jugador()
	if jugador:
		jugador.empuje = Vector3.ZERO
	var cerrada: bool = fue_rechazada() and not _estado().puzle_esta_resuelto(PUZLE)
	var la_puerta: Node3D = get_node(puerta)
	if cerrada:
		_cerrar_con_candado(la_puerta, false)
	else:
		la_puerta.llave = ""
		la_puerta.aviso_cerrada = AVISO_SIN_CANDADO
	_mostrar_candado(cerrada)


func fue_rechazada() -> bool:
	return _estado().acto == 3 and _estado().tiene("celular_rechazado")


func se_puede_tomar() -> bool:
	var estado := _estado()
	return estado.acto == 3 and estado.puzle_esta_resuelto("dos_capas") and not estado.tiene("celular_rechazado") \
			and not empujando


func _physics_process(delta: float) -> void:
	var momentos := _momentos()
	if momentos:
		tomar.global_position = momentos.celular.global_position + Vector3(0, ALTO_TOMAR / 2.0 - 0.03, 0)
	tomar.texto_pista = TEXTO_TOMAR if se_puede_tomar() else ""
	tomar.get_node("forma").disabled = tomar.texto_pista == ""
	if empujando:
		_empujar(delta)


# ------------------------------------------------------------------
# el rechazo
# ------------------------------------------------------------------

func intentar_tomar() -> void:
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
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir("a3_no_es_para_ti")


func _cerrar_con_candado(la_puerta: Node3D, de_golpe: bool) -> void:
	la_puerta.llave = "codigo"
	la_puerta.aviso_cerrada = AVISO_CANDADO
	if de_golpe:
		la_puerta.cerrar(SEGUNDOS_PORTAZO)
		la_puerta.con_llave = true
	else:
		la_puerta.poner_como_estaba(true, false)


# ------------------------------------------------------------------
# el candado
# ------------------------------------------------------------------

func _al_probar(codigo: String) -> void:
	_registrar("codigo_probado", {"puzle": PUZLE, "correcto": codigo == CODIGO})
	if codigo != CODIGO or not fue_rechazada():
		candado.rechazar()
		return
	candado.cerrar()
	_mostrar_candado(false)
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


func _al_resolver_un_puzle(nombre: String, _camino: String) -> void:
	if nombre == "dos_capas":
		_resuelto_el_5_en = _ahora()


# ------------------------------------------------------------------
# lo que se ve y se oye
# ------------------------------------------------------------------

func _crear_tomar() -> void:
	tomar = StaticBody3D.new()
	tomar.name = "tomar_celular"
	tomar.set_script(load("res://scripts/interactuable.gd"))
	tomar.texto_pista = ""
	tomar.collision_layer = Jugador.SOLO_PARA_MIRAR
	tomar.collision_mask = 0
	add_child(tomar)
	tomar.presionado.connect(intentar_tomar)
	var forma := CollisionShape3D.new()
	forma.name = "forma"
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(ANCHO_TOMAR, ALTO_TOMAR, ANCHO_TOMAR)   # más grande que el celular: fácil de mirar
	forma.disabled = true
	tomar.add_child(forma)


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


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _momentos() -> Node:
	return get_tree().get_first_node_in_group("momentos")


func _jugador() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("jugador")


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0


static func _en_plano(x: float, y: float, alto: float) -> Vector3:
	return Vector3(x - CENTRO.x, alto, CENTRO.y - y)


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
