extends Node3D

# El recuerdo de la última vez que salió (cierre del Acto I). Misterioso: no se
# explica nada.
#
# En el comedor hay una silla con un abrigo y unas bolsas de compras. Al mirarlos
# con E, el lugar cambia alrededor durante unos segundos: la luz se vuelve
# cálida, como de tarde; la puerta de entrada está abierta y entra luz de
# afuera; hay bolsas en el recibidor y un abrigo en el perchero. Los
# pensamientos callan y el Compañero no aparece. Se puede caminar adentro. Al
# final se oye la puerta cerrarse y todo vuelve al blanco del hospital.
# Ocurre una sola vez, para todas las personas, sin importar el camino.
#
# Mientras no haya materiales ni sonidos de verdad, el cambio se hace con luz,
# color y formas simples, y el portazo es un sonido generado por código.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

signal empezo
signal termino

const CENTRO := Vector2(7.0, 6.0)
const SEGUNDOS_TRANSICION := 2.0
const COLOR_TARDE := Color(1.0, 0.8, 0.58)
const COLOR_FONDO_TARDE := Color(0.85, 0.62, 0.4)

@export var ambiente: NodePath
@export var apartamento: NodePath
@export var companero: NodePath

# cuánto dura (las pruebas lo acortan)
var duracion := 25.0
var activo := false
var disparador: StaticBody3D
var escena_del_recuerdo: Node3D
var portazo: AudioStreamPlayer3D

var _ambiente_antes := {}
var _luces_antes := {}


func _ready() -> void:
	add_to_group("recuerdo")
	_crear_disparador()
	_crear_escena_del_recuerdo()
	portazo = AudioStreamPlayer3D.new()
	portazo.stream = _sonido_portazo()
	portazo.position = _en_plano(6.75, 0.3, 1.2)
	add_child(portazo)


func ya_paso() -> bool:
	return _estado().tiene("recuerdo_ultima_salida")


func empezar() -> void:
	if activo or ya_paso():
		return
	activo = true
	_estado().marcar("recuerdo_ultima_salida")
	_registrar("recuerdo", {"momento": "inicio"})
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.callar()
		pensamientos.ambiente_activo = false
	get_node(companero).modo_automatico = false
	get_node(companero).ocultar()
	_puerta_de_entrada().visible = false
	escena_del_recuerdo.visible = true
	_a_la_tarde(true)
	empezo.emit()
	await get_tree().create_timer(duracion).timeout
	terminar()


func terminar() -> void:
	if not activo:
		return
	activo = false
	# la puerta se cierra: el sonido, y la puerta vuelve a estar ahí
	portazo.play()
	_puerta_de_entrada().visible = true
	escena_del_recuerdo.visible = false
	_a_la_tarde(false)
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.ambiente_activo = true
	get_node(companero).volver_al_modo_automatico()
	_registrar("recuerdo", {"momento": "fin"})
	termino.emit()


# Pasa la luz a la tarde del recuerdo (o la devuelve a como estaba).
func _a_la_tarde(si: bool) -> void:
	var entorno: Environment = get_node(ambiente).environment
	if si:
		_ambiente_antes = {"ambient_light_color": entorno.ambient_light_color,
				"ambient_light_energy": entorno.ambient_light_energy, "background_color": entorno.background_color}
	var tween := create_tween().set_parallel(true)
	tween.tween_property(entorno, "ambient_light_color", COLOR_TARDE if si else _ambiente_antes.ambient_light_color, SEGUNDOS_TRANSICION)
	tween.tween_property(entorno, "ambient_light_energy", 0.55 if si else _ambiente_antes.ambient_light_energy, SEGUNDOS_TRANSICION)
	tween.tween_property(entorno, "background_color", COLOR_FONDO_TARDE if si else _ambiente_antes.background_color, SEGUNDOS_TRANSICION)
	for foco in get_tree().get_nodes_in_group("focos"):
		if si:
			_luces_antes[foco] = foco.luz.light_color
		tween.tween_property(foco.luz, "light_color", COLOR_TARDE if si else _luces_antes.get(foco, Color.WHITE), SEGUNDOS_TRANSICION)


func _puerta_de_entrada() -> Node3D:
	return get_node(apartamento).find_child("Puerta_entrada*", true, false)


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

# La silla del comedor con el abrigo y las bolsas: lo que dispara el recuerdo.
func _crear_disparador() -> void:
	disparador = StaticBody3D.new()
	disparador.name = "abrigo_y_bolsas"
	disparador.set_script(load("res://scripts/recuerdo_disparador.gd"))
	disparador.recuerdo = self
	disparador.position = _en_plano(1.4, 7.6, 0.0)
	add_child(disparador)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.9, 1.0, 0.9)
	forma.position.y = 0.5
	disparador.add_child(forma)
	_bolsa(disparador, Vector3(0.35, 0, 0.25))
	_bolsa(disparador, Vector3(0.1, 0, 0.38))
	if Modelos.poner(disparador, "silla_abrigo"):   # en 3D (objetos.glb); si no está, con cajas
		return
	var madera := Color(0.5, 0.42, 0.34)
	_caja(disparador, Vector3(0.45, 0.05, 0.45), Vector3(0, 0.45, 0), madera)       # asiento
	_caja(disparador, Vector3(0.45, 0.5, 0.05), Vector3(0, 0.72, -0.2), madera)     # respaldo
	for x in [-0.2, 0.2]:
		for z in [-0.2, 0.2]:
			_caja(disparador, Vector3(0.04, 0.45, 0.04), Vector3(x, 0.22, z), madera)
	_caja(disparador, Vector3(0.48, 0.55, 0.08), Vector3(0, 0.72, -0.15), Color(0.32, 0.36, 0.42))   # el abrigo


# Lo que solo existe durante el recuerdo: la puerta abierta, la luz de afuera,
# las bolsas en el recibidor y el abrigo en el perchero.
func _crear_escena_del_recuerdo() -> void:
	escena_del_recuerdo = Node3D.new()
	escena_del_recuerdo.name = "escena_del_recuerdo"
	escena_del_recuerdo.visible = false
	add_child(escena_del_recuerdo)
	# la hoja de la puerta de entrada, abierta hacia el recibidor
	var hoja := _caja(escena_del_recuerdo, Vector3(0.05, 2.1, 1.0), _en_plano(6.27, 0.5, 1.05), Color(0.55, 0.45, 0.36))
	hoja.name = "puerta_abierta"
	# la luz de la tarde, afuera
	var afuera := MeshInstance3D.new()
	afuera.mesh = QuadMesh.new()
	afuera.mesh.size = Vector2(1.6, 2.6)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.86, 0.62)
	afuera.mesh.material = material
	afuera.position = _en_plano(6.75, -0.15, 1.2)
	afuera.rotation_degrees.y = 180
	escena_del_recuerdo.add_child(afuera)
	var sol := OmniLight3D.new()
	sol.light_color = COLOR_TARDE
	sol.light_energy = 2.0
	sol.omni_range = 6.0
	sol.position = _en_plano(6.75, 0.4, 1.6)
	escena_del_recuerdo.add_child(sol)
	# las bolsas de la compra, recién dejadas en el recibidor
	_bolsa(escena_del_recuerdo, _en_plano(6.6, 0.9, 0.0))
	_bolsa(escena_del_recuerdo, _en_plano(6.9, 1.1, 0.0))
	# el perchero con el abrigo
	var perchero := Modelos.copia("perchero_abrigo")
	if perchero:
		perchero.position = _en_plano(7.3, 1.4, 0.0)
		escena_del_recuerdo.add_child(perchero)
	else:
		_caja(escena_del_recuerdo, Vector3(0.04, 1.7, 0.04), _en_plano(7.3, 1.4, 0.85), Color(0.35, 0.3, 0.25))
		_caja(escena_del_recuerdo, Vector3(0.1, 0.7, 0.4), _en_plano(7.28, 1.4, 1.25), Color(0.32, 0.36, 0.42))


func _bolsa(padre: Node3D, en: Vector3) -> void:
	var bolsa := Modelos.copia("bolsa_compras")
	if bolsa:
		bolsa.position = en
		padre.add_child(bolsa)
		return
	_caja(padre, Vector3(0.28, 0.36, 0.18), en + Vector3(0, 0.18, 0), Color(0.72, 0.6, 0.42))


func _caja(padre: Node3D, tamano: Vector3, en: Vector3, color: Color) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = tamano
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	malla.mesh.material = material
	malla.position = en
	padre.add_child(malla)
	return malla


# Portazo PROVISIONAL: un golpe grave que se apaga rápido, con un clic de cerradura.
func _sonido_portazo() -> AudioStreamWAV:
	var frecuencia := 22050
	var muestras := int(0.7 * frecuencia)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var azar := RandomNumberGenerator.new()
	azar.seed = 26
	var grave := 0.0
	for i in muestras:
		var t := float(i) / frecuencia
		grave += (azar.randf_range(-1.0, 1.0) - grave) * 0.08
		var golpe := (sin(TAU * 70.0 * t) * 0.6 + grave * 2.0) * exp(-t * 9.0)
		var clic := azar.randf_range(-1.0, 1.0) * 0.5 * exp(-maxf(t - 0.18, 0.0) * 120.0) if t > 0.18 else 0.0
		datos.encode_s16(i * 2, int(clampf(golpe + clic, -1.0, 1.0) * 32767.0))
	var sonido := AudioStreamWAV.new()
	sonido.format = AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate = frecuencia
	sonido.data = datos
	return sonido


static func _en_plano(x: float, y: float, alto: float) -> Vector3:
	return Vector3(x - CENTRO.x, alto, CENTRO.y - y)


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
