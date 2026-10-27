extends Node3D

# El Compañero (tarea 1.2). Hay UN solo Compañero: vive en su propio mundo (un
# SubViewport con su figura) y se deja ver en UNA superficie a la vez.
#
# - Modo automático: se muestra en la superficie permitida más cercana que la
#   persona puede ver. Para cambiarse a otra espera a que no lo estén mirando
#   (como mucho ESPERA_MAX_MIRADO segundos).
# - La historia (los puzles) lo puede mandar a una superficie con ir_a().
# - Se puede limitar en qué superficies aparece: en el Acto II, solo en ventanas grandes.
# - Mide cuánto tiempo lo mira la persona (métrica del estudio) y lo anota en la telemetría.
#
# La idea de cómo elige superficie viene del eco.gd de campo-de-pruebas.
# La figura es el modelo de la tarea 2.5 (modelos/companero.glb, hecho con
# herramientas/blender_companero.py), con el material de holograma y cuatro caras.

signal cambio_superficie(superficie: Node3D)
signal hablar   # la persona presionó E en su vidrio: se abre el chat (chat.gd)

const Superficie := preload("res://scripts/superficie.gd")

const HISTERESIS := 0.5            # metros: la otra superficie debe estar claramente más cerca
const ESPERA_MAX_MIRADO := 4.0     # si no dejan de mirarlo, se cambia igual tras este tiempo
const DISTANCIA_VISTA := 20.0
const ANGULO_VISTA := 0.9          # coseno: unos 25 grados desde el centro de la vista
const CADA := 0.25                 # segundos entre una decisión y otra
const MIRADA_MINIMA := 0.25        # miradas más cortas no se anotan
const ALTO_IMAGEN := 512
const TEXTO_HABLAR := "[E] Hablar"
# qué tan lejos se ve la figura (la cámara de su mundo): con poca lucidez lejos, con mucha cerca
const DISTANCIA_LEJOS := 3.2
const DISTANCIA_CERCA := 1.6
# el modelo: qué tan grande se ve en su mundo y dónde queda la cintura
const ESCALA_MODELO := 1.3
const ALTO_CINTURA := -0.3
const ALTO_CAMARA := 0.2         # la cámara de su mundo mira a la altura del pecho y la cara
# las caras del modelo (shape keys); "neutral" es la forma de base
const CARAS := ["neutral", "preocupado", "llanto", "boca"]
const CAMBIO_DE_CARA := 0.8       # segundos
# hacia dónde apunta cada hueso del brazo derecho con la mano en el vidrio
# (en el espacio del modelo: +z es hacia la cámara, o sea, hacia el vidrio)
const BRAZO_ARRIBA := {
	"brazo.d": Vector3(-0.55, 0.15, 1.0),
	"antebrazo.d": Vector3(-0.1, 1.0, 0.45),
	"mano.d": Vector3(0.0, 1.0, 0.2),
}
# las fallas del holograma (tarea 1.7), de 0 a 1: con estabilidad 0 y con estabilidad 1
const FALLA_SIN_ESTABILIDAD := 0.7
const FALLA_CON_ESTABILIDAD := 0.04
const SACUDIDA_PENSAMIENTO := 0.5  # cuánto falla de más cuando suena un pensamiento
const SACUDIDA_DURA := 0.8         # segundos que tarda en calmarse
const FALLA_REDUCIDA := 0.15       # con "Reducir parpadeos" falla así de poco
const FALLA_ACTO_2 := 0.15         # en el Acto II se ve más fragmentado (tarea 3.1)

var modo_automatico := true
var tipos_permitidos: Array = [Superficie.Tipo.ESPEJO, Superficie.Tipo.VENTANA, Superficie.Tipo.PANTALLA, Superficie.Tipo.CUADRO]
var area_minima := 0.0             # en m²: para "solo ventanas grandes"

var actual: Node3D = null
var superficies: Array = []
var tiempo_mirando_total := 0.0

var mundo: SubViewport
var figura: Node3D
var malla_figura: MeshInstance3D
var camara_mundo: Camera3D

# Las pone lucidez_mundo.gd (tarea 1.6), de 0 a 1.
# cercania: 0 = se ve lejos, 1 = se ve cerca.
# estabilidad: 0 = poca lucidez (o niebla): el holograma falla mucho (tarea 1.7).
var cercania := 0.0
var estabilidad := 0.0

var _t := 0.0
var _espera := 0.0
var _gestos := {}                   # superficie -> gesto que hace ahí
var _gesto := "ninguno"
var _cara := "neutral"
var _cara_de_la_historia := ""     # la que pidió la historia ("" = la automática)
var _tween_cara: Tween
var _tween_gesto: Tween
var _esqueleto: Skeleton3D
var _brazo := {}                    # hueso -> [rotación en reposo, rotación con la mano en el vidrio]
var _peso_brazo := 0.0
var _mirando := false
var _segundos_mirada := 0.0    # lo que dura la mirada actual
var _tiempo := 0.0
var _sacudida := 0.0


func _ready() -> void:
	add_to_group("companero")
	_crear_mundo()
	# esperar a que todas las superficies de la escena estén listas
	await get_tree().process_frame
	superficies = get_tree().get_nodes_in_group("superficies")
	for superficie in superficies:
		superficie.poner_imagen(mundo.get_texture())
		superficie.presionado.connect(_al_presionar.bind(superficie))
	# cuando suena un pensamiento, el holograma falla un momento (las voces interfieren)
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.pensamiento_dicho.connect(func(_id): sacudir())


func _process(delta: float) -> void:
	# la figura flota un poquito
	_tiempo += delta
	figura.position.y = sin(_tiempo * 1.3) * 0.04
	var buscada := _cara_de_la_historia if _cara_de_la_historia != "" else _cara_automatica()
	if buscada != _cara:
		_cambiar_cara(buscada)
	camara_mundo.position.z = distancia_figura()
	_sacudida = maxf(_sacudida - delta * SACUDIDA_PENSAMIENTO / SACUDIDA_DURA, 0.0)
	RenderingServer.global_shader_parameter_set("falla", falla())


func distancia_figura() -> float:
	return lerpf(DISTANCIA_LEJOS, DISTANCIA_CERCA, clampf(cercania, 0.0, 1.0))


# Cuánto falla el holograma ahora (0 a 1). Lo usa superficie.gdshader.
func falla() -> float:
	var valor := lerpf(FALLA_SIN_ESTABILIDAD, FALLA_CON_ESTABILIDAD, clampf(estabilidad, 0.0, 1.0))
	var estado := get_node_or_null("/root/GameState")
	if estado and estado.acto == 2:
		valor += FALLA_ACTO_2
	valor = clampf(valor + _sacudida, 0.0, 1.0)
	var ajustes := get_node_or_null("/root/Ajustes")
	if ajustes and ajustes.reducir_parpadeos:
		valor *= FALLA_REDUCIDA
	return valor


# Una falla corta de más (por ejemplo, cuando suena un pensamiento).
func sacudir(fuerza := SACUDIDA_PENSAMIENTO) -> void:
	_sacudida = maxf(_sacudida, fuerza)


func _physics_process(delta: float) -> void:
	_medir_mirada(delta)
	_t += delta
	if _t >= CADA:
		_t = 0.0
		if modo_automatico:
			_elegir_superficie(CADA)


# ------------------------------------------------------------------
# lo que usan la historia y los puzles
# ------------------------------------------------------------------

# Lo manda a una superficie. Con quedarse = true deja el modo automático:
# se queda ahí hasta que lo manden a otro lado o se llame volver_al_modo_automatico().
func ir_a(superficie: Node3D, quedarse := true) -> void:
	if quedarse:
		modo_automatico = false
	_mostrar_en(superficie)


func volver_al_modo_automatico() -> void:
	modo_automatico = true


func ocultar() -> void:
	if actual:
		actual.mostrar_companero(false)
		actual.cristal.texto_pista = ""
		_terminar_mirada()
	actual = null
	cambio_superficie.emit(null)


# Limita en qué superficies puede aparecer. Si está en una que ya no vale, se va.
func limitar(tipos: Array, area_min := 0.0) -> void:
	tipos_permitidos = tipos
	area_minima = area_min
	if actual and not es_permitida(actual):
		ocultar()


func es_permitida(superficie: Node3D) -> bool:
	return superficie.tipo in tipos_permitidos and superficie.area() >= area_minima - 0.001


# true si la persona está mirando directo al Compañero en este momento
func lo_estan_mirando() -> bool:
	return _mirando


# Gestos para dar pistas sin señalar (los usan los puzles): cuando aparezca en
# esa superficie hará ese gesto. "mirar_derecha" / "mirar_izquierda" son hacia
# ese lado de la imagen; "mirar_abajo" inclina la cabeza; "mirar_atras" se da
# vuelta hacia la pared de atrás; "mano_en_el_vidrio" apoya la palma en el vidrio
# (los golpes en la puerta); "ninguno", de frente.
func poner_gesto(superficie: Node3D, gesto: String) -> void:
	_gestos[superficie] = gesto
	if superficie == actual:
		_hacer_gesto(gesto)


func quitar_gesto(superficie: Node3D) -> void:
	_gestos.erase(superficie)
	if superficie == actual:
		_hacer_gesto("ninguno")


func gesto_actual() -> String:
	return _gesto


# Las caras (tarea 2.5): "neutral", "preocupado", "llanto" o "boca" (la boca
# abierta, para que se mueva sin sonido). La historia la fija con poner_cara();
# quitar_cara() vuelve a la automática: preocupado en el Acto II y con la niebla.
func poner_cara(nombre: String) -> void:
	if not nombre in CARAS:
		push_error("No existe la cara %s" % nombre)
		return
	_cara_de_la_historia = nombre
	_cambiar_cara(nombre)


func quitar_cara() -> void:
	_cara_de_la_historia = ""


func cara_actual() -> String:
	return _cara


# Cuánto se ve esa cara ahora (0 a 1). "neutral" no tiene peso propio.
func peso_de_cara(nombre: String) -> float:
	var indice := malla_figura.find_blend_shape_by_name(nombre)
	return malla_figura.get_blend_shape_value(indice) if indice >= 0 else 0.0


func _cara_automatica() -> String:
	var estado := get_node_or_null("/root/GameState")
	if estado and (estado.acto == 2 or estado.niebla_activa()):
		return "preocupado"
	return "neutral"


func _cambiar_cara(nombre: String) -> void:
	_cara = nombre
	if _tween_cara and _tween_cara.is_valid():
		_tween_cara.kill()
	_tween_cara = create_tween().set_parallel()
	for otra in CARAS.slice(1):
		var indice := malla_figura.find_blend_shape_by_name(otra)
		_tween_cara.tween_method(func(valor: float): malla_figura.set_blend_shape_value(indice, valor), peso_de_cara(otra),
				1.0 if otra == nombre else 0.0, CAMBIO_DE_CARA)


# Solo se habla con el Compañero en el vidrio donde está ahora.
func _al_presionar(superficie: Node3D) -> void:
	if superficie == actual and actual.presencia > 0.5:
		hablar.emit()


# ------------------------------------------------------------------
# cómo elige superficie
# ------------------------------------------------------------------

func _elegir_superficie(dt: float) -> void:
	if actual and not es_permitida(actual):
		ocultar()
	var camara := _camara()
	if camara == null:
		return
	var mejor: Node3D = null
	var distancia_mejor := INF
	for superficie in superficies:
		if not es_permitida(superficie) or not se_ve(superficie):
			continue
		var distancia := camara.global_position.distance_to(superficie.global_position)
		if distancia < distancia_mejor:
			mejor = superficie
			distancia_mejor = distancia
	if mejor == null or mejor == actual:
		_espera = 0.0
		return
	if actual == null:
		_mostrar_en(mejor)
		return
	# si la actual se sigue viendo y la otra no está claramente más cerca, se queda
	var distancia_actual := camara.global_position.distance_to(actual.global_position)
	if se_ve(actual) and distancia_actual - distancia_mejor < HISTERESIS:
		_espera = 0.0
		return
	# quiere cambiarse: prefiere hacerlo cuando no lo están mirando
	_espera += dt
	if puede_moverse():
		_mostrar_en(mejor)


# Se cambia si nadie lo está mirando, o si ya esperó demasiado.
func puede_moverse() -> bool:
	return actual == null or not esta_a_la_vista(actual) or _espera > ESPERA_MAX_MIRADO


# La persona puede ver la superficie: está cerca, del lado de adelante y nada la tapa.
func se_ve(superficie: Node3D) -> bool:
	var camara := _camara()
	if camara == null:
		return false
	var hacia := superficie.global_position - camara.global_position
	if hacia.length() > DISTANCIA_VISTA:
		return false
	if not superficie.se_ve_por_detras() and superficie.normal().dot(-hacia) <= 0.0:
		return false
	var choque := _rayo(camara.global_position, superficie.global_position)
	return choque.is_empty() or choque.collider == superficie.cristal


# Además de verse, está dentro del centro de la vista (unos 25 grados).
func esta_a_la_vista(superficie: Node3D) -> bool:
	var camara := _camara()
	if camara == null or not se_ve(superficie):
		return false
	var hacia := (superficie.global_position - camara.global_position).normalized()
	return -camara.global_basis.z.dot(hacia) > ANGULO_VISTA


func _mostrar_en(superficie: Node3D) -> void:
	if superficie == actual:
		return
	if actual:
		actual.mostrar_companero(false, 0.4)
		actual.cristal.texto_pista = ""
		_terminar_mirada()
	actual = superficie
	_espera = 0.0
	mundo.size = Vector2i(int(ALTO_IMAGEN * superficie.proporcion()), ALTO_IMAGEN)
	_hacer_gesto(_gestos.get(superficie, "ninguno"))
	superficie.mostrar_companero(true, 0.6)
	superficie.cristal.texto_pista = TEXTO_HABLAR
	cambio_superficie.emit(superficie)
	_registrar("companero_aparece", {"superficie": String(superficie.name)})


func _hacer_gesto(gesto: String) -> void:
	_gesto = gesto
	var giro := Vector3.ZERO
	match gesto:
		"mirar_derecha":
			giro.y = 0.7
		"mirar_izquierda":
			giro.y = -0.7
		"mirar_abajo":
			giro.x = 0.45
		"mirar_atras":   # se da vuelta para mirar la pared de atrás (puzle 4)
			giro.y = PI * 0.85
	if _tween_gesto and _tween_gesto.is_valid():
		_tween_gesto.kill()
	_tween_gesto = create_tween().set_parallel()
	_tween_gesto.tween_property(figura, "rotation", giro, 0.8).set_trans(Tween.TRANS_SINE)
	# la mano en el vidrio (los golpes en la puerta): el brazo sube despacio
	var brazo := 1.0 if gesto == "mano_en_el_vidrio" else 0.0
	if not _brazo.is_empty() and brazo != _peso_brazo:
		_tween_gesto.tween_method(_levantar_brazo, _peso_brazo, brazo, 1.2).set_trans(Tween.TRANS_SINE)


# ------------------------------------------------------------------
# tiempo mirando al Compañero (raycast desde el centro de la cámara)
# ------------------------------------------------------------------

func _medir_mirada(delta: float) -> void:
	var mirando := false
	var camara := _camara()
	if actual and actual.presencia > 0.5 and camara:
		var choque := _rayo(camara.global_position, camara.global_position - camara.global_basis.z * DISTANCIA_VISTA)
		mirando = not choque.is_empty() and choque.collider == actual.cristal
	if mirando:
		tiempo_mirando_total += delta
		if not _mirando:
			_segundos_mirada = 0.0
		_segundos_mirada += delta
	elif _mirando:
		_terminar_mirada()
	_mirando = mirando


func _terminar_mirada() -> void:
	if not _mirando:
		return
	_mirando = false
	if _segundos_mirada >= MIRADA_MINIMA and actual:
		_registrar("mirada_companero", {"superficie": String(actual.name), "segundos": snappedf(_segundos_mirada, 0.01)})


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _camara() -> Camera3D:
	return get_viewport().get_camera_3d()


func _rayo(desde: Vector3, hasta: Vector3) -> Dictionary:
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta)
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador:
		consulta.exclude = [jugador.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(consulta)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)


# El mundo del Compañero: un SubViewport con su propia escena, que se ve en la superficie.
# La figura: el modelo de la tarea 2.5, de la cintura para arriba y con una estela
# de luz en lugar de piernas, como un genio que sale de una tetera.
func _crear_mundo() -> void:
	mundo = SubViewport.new()
	mundo.own_world_3d = true
	# fondo transparente: en el vidrio solo se dibuja la figura
	mundo.transparent_bg = true
	mundo.size = Vector2i(ALTO_IMAGEN, ALTO_IMAGEN)
	mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(mundo)

	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_CLEAR_COLOR
	mundo.add_child(ambiente)

	camara_mundo = Camera3D.new()
	camara_mundo.position = Vector3(0, ALTO_CAMARA, distancia_figura())
	camara_mundo.fov = 42.0
	mundo.add_child(camara_mundo)

	figura = Node3D.new()
	mundo.add_child(figura)
	var modelo: Node3D = load("res://modelos/companero.glb").instantiate()
	modelo.scale = Vector3.ONE * ESCALA_MODELO
	modelo.position.y = ALTO_CINTURA
	figura.add_child(modelo)
	malla_figura = modelo.find_children("*", "MeshInstance3D", true, false)[0]
	# el material de holograma; la estela se borra sola hacia abajo
	var luz := ShaderMaterial.new()
	luz.shader = load("res://scripts/holograma.gdshader")
	luz.set_shader_parameter("estela_arriba", ALTO_CINTURA - 0.05)
	luz.set_shader_parameter("estela_abajo", ALTO_CINTURA - 0.88 * ESCALA_MODELO)
	malla_figura.material_override = luz
	_preparar_brazo(modelo)


# ------------------------------------------------------------------
# la mano en el vidrio (gesto "mano_en_el_vidrio", golpes.gd)
# ------------------------------------------------------------------

# El brazo derecho sube hacia adelante y la palma queda contra el vidrio. Se
# calcula una vez: hacia dónde apunta cada hueso con la mano arriba.
func _preparar_brazo(modelo: Node3D) -> void:
	var esqueletos := modelo.find_children("*", "Skeleton3D", true, false)
	if esqueletos.is_empty():
		return
	_esqueleto = esqueletos[0]
	var globales := {}   # hueso -> cómo queda con la mano arriba (en el espacio del modelo)
	for nombre: String in BRAZO_ARRIBA:
		var hueso := _esqueleto.find_bone(nombre)
		if hueso < 0:
			continue
		var padre := _esqueleto.get_bone_parent(hueso)
		var del_padre: Transform3D = globales.get(padre, _esqueleto.get_bone_global_rest(padre)) if padre >= 0 else Transform3D()
		var reposo := _esqueleto.get_bone_rest(hueso)
		var global := del_padre * reposo
		var giro := Quaternion(global.basis.y.normalized(), BRAZO_ARRIBA[nombre].normalized())
		var arriba := Basis(giro) * global.basis.orthonormalized()
		globales[hueso] = Transform3D(arriba, global.origin)
		_brazo[hueso] = [reposo.basis.get_rotation_quaternion(),
				(del_padre.basis.orthonormalized().inverse() * arriba).get_rotation_quaternion()]


# 0 = el brazo abajo, 1 = la mano en el vidrio.
func _levantar_brazo(peso: float) -> void:
	_peso_brazo = peso
	for hueso: int in _brazo:
		_esqueleto.set_bone_pose_rotation(hueso, _brazo[hueso][0].slerp(_brazo[hueso][1], peso))


func peso_del_brazo() -> float:
	return _peso_brazo
