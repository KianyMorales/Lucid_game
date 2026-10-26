extends Node

# Cómo responde el mundo a la lucidez (tarea 1.6). La lucidez es oculta (0 a
# 100, solo sube; ver estado_juego.gd), pero el mundo la muestra:
#
# - El hospital: con poca lucidez todo es más blanco, más lavado y con una bruma
#   blanca; al subir, la bruma baja y aparecen los colores.
# - Los pensamientos: bajan de volumen con la lucidez ganada DENTRO de cada acto
#   (cada acto empieza con su volumen; en el Acto III son los más fuertes).
# - El Compañero: con más lucidez se ve más cerca (ver companero.gd).
# - La niebla (seguir a las voces, unos 20 s): todo más blanco y cerrado, los
#   pensamientos más fuertes y el Compañero más lejos. Luego vuelve a la lucidez guardada.
#
# Los cambios son suaves. Además publica la variable global de shaders
# "lucidez" (0 a 1) para los materiales y la superposición de tareas futuras.

const SUAVIDAD := 1.5                # qué tan rápido sigue a la lucidez (más = más rápido)
# la bruma blanca del hospital: densidad con lucidez 0 y con lucidez 100
const BRUMA_SIN_LUCIDEZ := 0.06
const BRUMA_CON_LUCIDEZ := 0.0
const BRUMA_EXTRA_NIEBLA := 0.05
# los colores: saturación con lucidez 0 y 100, y brillo (más blanco = más alto)
const SATURACION := Vector2(0.35, 1.0)
const BRILLO := Vector2(1.12, 1.0)
const BRILLO_EXTRA_NIEBLA := 0.05
# los pensamientos: cuánto bajan al ganar toda la lucidez de un acto, y cuánto suben con la niebla
const BAJA_PENSAMIENTOS_DB := 10.0
const SUBE_PENSAMIENTOS_NIEBLA_DB := 6.0
# dónde empieza y termina la lucidez de cada acto (los pisos de estado_juego.gd)
const LUCIDEZ_DEL_ACTO := {1: Vector2(0, 30), 2: Vector2(30, 60), 3: Vector2(60, 100)}

@export var ambiente: NodePath
@export var companero: NodePath

# 0 = hospital blanco, 1 = todo claro (lo que se ve ahora, ya suavizado)
var claridad := 0.0
var niebla := 0.0

var _entorno: Environment


func _ready() -> void:
	add_to_group("lucidez_mundo")
	_entorno = get_node(ambiente).environment
	_entorno.fog_enabled = true
	_entorno.fog_light_color = Color(0.95, 0.96, 0.98)
	_entorno.adjustment_enabled = true
	var estado := _estado()
	if estado:
		estado.niebla_cambio.connect(_al_cambiar_niebla)
	aplicar_ya()


# Anota en la telemetría cuándo empieza y termina la niebla (métrica del estudio).
func _al_cambiar_niebla(activa: bool) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar("niebla", {"momento": "inicio" if activa else "fin",
				"lucidez": _estado().lucidez})


func _process(delta: float) -> void:
	var paso := 1.0 - exp(-delta * SUAVIDAD)
	claridad = lerpf(claridad, _claridad_buscada(), paso)
	niebla = lerpf(niebla, _niebla_buscada(), paso)
	_aplicar()


# Salta directo al valor actual, sin suavizar (al empezar y en las pruebas).
func aplicar_ya() -> void:
	claridad = _claridad_buscada()
	niebla = _niebla_buscada()
	_aplicar()


func _claridad_buscada() -> float:
	if _recuerdo_activo():
		return 1.0   # el recuerdo se ve nítido y con color
	var estado := _estado()
	return estado.lucidez_visible() / 100.0 if estado else 0.0


func _niebla_buscada() -> float:
	var estado := _estado()
	if _recuerdo_activo() or estado == null:
		return 0.0
	return estado.intensidad_niebla()


func _aplicar() -> void:
	_entorno.fog_density = lerpf(BRUMA_SIN_LUCIDEZ, BRUMA_CON_LUCIDEZ, claridad) + BRUMA_EXTRA_NIEBLA * niebla
	_entorno.adjustment_saturation = lerpf(SATURACION.x, SATURACION.y, claridad) * (1.0 - 0.4 * niebla)
	_entorno.adjustment_brightness = lerpf(BRILLO.x, BRILLO.y, claridad) + BRILLO_EXTRA_NIEBLA * niebla
	var canal := AudioServer.get_bus_index("Pensamientos")
	if canal >= 0:
		AudioServer.set_bus_volume_db(canal, volumen_pensamientos_db())
	var el_companero := get_node_or_null(companero)
	if el_companero:
		el_companero.cercania = clampf(claridad * (1.0 - 0.7 * niebla), 0.0, 1.0)
		el_companero.estabilidad = claridad * (1.0 - 0.8 * niebla)   # con la niebla falla mucho
	RenderingServer.global_shader_parameter_set("lucidez", claridad)
	RenderingServer.global_shader_parameter_set("niebla", niebla)


# El volumen del canal de los pensamientos: baja con la lucidez ganada en el acto
# actual y sube con la niebla.
func volumen_pensamientos_db() -> float:
	return -BAJA_PENSAMIENTOS_DB * progreso_en_el_acto() + SUBE_PENSAMIENTOS_NIEBLA_DB * niebla


# Cuánta lucidez se ganó dentro del acto actual: 0 al empezar el acto, 1 al llegar al siguiente piso.
func progreso_en_el_acto() -> float:
	var estado := _estado()
	if estado == null:
		return 0.0
	var tramo: Vector2 = LUCIDEZ_DEL_ACTO.get(clampi(estado.acto, 1, 3))
	return clampf((estado.lucidez - tramo.x) / (tramo.y - tramo.x), 0.0, 1.0)


func _recuerdo_activo() -> bool:
	var recuerdo := get_tree().get_first_node_in_group("recuerdo")
	return recuerdo != null and recuerdo.activo


func _estado() -> Node:
	return get_node_or_null("/root/GameState")
