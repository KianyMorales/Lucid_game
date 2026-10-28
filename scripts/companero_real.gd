extends Node3D

# El Compañero en tamaño real (tarea 4.2, Acto III). Por primera vez no aparece en
# un vidrio: está en el mundo, frente a la persona, como una figura holográfica
# del tamaño de una persona. Se ve de la cintura para arriba; más abajo, su
# cuerpo se deshace en una estela de luz que sube desde el suelo.
#
# Es el mismo modelo (modelos/companero.glb) con el material de holograma.
# - llorar(): la cara de llanto, y la boca se abre y se cierra sin sonido.
# - apuntar(lugar): el brazo derecho se extiende hacia ese lugar (con el esqueleto).
# - mirar(lugar): se gira despacio hacia ese lugar.
# - disolver() y aparecer_en(): se desvanece al tocarlo y reaparece en otro lado.
# No tiene choque: se lo puede atravesar.

const ESCALA := 1.15
const ALTO_CINTURA := 1.05            # metros sobre el piso
const VELOCIDAD_BOCA := 7.0
const SEGUNDOS_FUNDIDO := 0.5
const GIRO_SUAVE := 3.0
const HUESOS_BRAZO := ["brazo.d", "antebrazo.d", "mano.d"]

var figura: Node3D
var malla: MeshInstance3D
var esqueleto: Skeleton3D
var material: ShaderMaterial
var llorando := false
var hablando := false
var mirando_a := Vector3.INF
var visible_del_todo := 0.0          # 0 = no se ve, 1 = se ve del todo

var _tiempo := 0.0
var _tween: Tween
var _reposo := {}                     # hueso -> rotación en reposo
var _peso_brazo := 0.0
var _brazo_hacia := {}                # hueso -> rotación con el brazo extendido


func _ready() -> void:
	add_to_group("companero_real")
	figura = Node3D.new()
	figura.name = "figura"
	add_child(figura)
	var modelo: Node3D = load("res://modelos/companero.glb").instantiate()
	modelo.scale = Vector3.ONE * ESCALA
	modelo.position.y = ALTO_CINTURA
	modelo.rotation.y = PI   # el modelo mira a +z; la figura mira hacia donde mira este nodo (-z)
	figura.add_child(modelo)
	malla = modelo.find_children("*", "MeshInstance3D", true, false)[0]
	material = ShaderMaterial.new()
	material.shader = load("res://scripts/holograma.gdshader")
	malla.material_override = material
	var esqueletos := modelo.find_children("*", "Skeleton3D", true, false)
	if not esqueletos.is_empty():
		esqueleto = esqueletos[0]
		for nombre in HUESOS_BRAZO:
			var hueso := esqueleto.find_bone(nombre)
			if hueso >= 0:
				_reposo[hueso] = esqueleto.get_bone_rest(hueso).basis.get_rotation_quaternion()
	_poner_visible(0.0)


func _process(delta: float) -> void:
	_tiempo += delta
	if not visible:
		return
	_ajustar_estela()
	if mirando_a != Vector3.INF:
		var hacia := mirando_a - global_position
		hacia.y = 0.0
		if hacia.length() > 0.05:
			var buscado := atan2(-hacia.x, -hacia.z)
			rotation.y = lerp_angle(rotation.y, buscado, 1.0 - exp(-delta * GIRO_SUAVE))
	if llorando:
		_cara("llanto", 1.0)
	_cara("boca", (0.35 + 0.35 * sin(_tiempo * VELOCIDAD_BOCA)) if hablando else 0.0)


# Aparece en ese lugar (sobre el piso), mirando hacia "mirar_a", con un fundido.
func aparecer_en(lugar: Vector3, mirar_a: Vector3) -> void:
	global_position = lugar
	mirando_a = mirar_a
	var hacia := mirar_a - lugar
	rotation.y = atan2(-hacia.x, -hacia.z)
	_fundir(1.0)


# Se desvanece (al atravesarlo, o cuando ya no aparece).
func disolver() -> void:
	_fundir(0.0)


func esta_a_la_vista() -> bool:
	return visible and visible_del_todo > 0.5


# Llora: la cara de llanto, y la boca se mueve sin sonido.
func llorar(si := true) -> void:
	llorando = si
	hablando = si
	if not si:
		_cara("llanto", 0.0)


func mirar(lugar: Vector3) -> void:
	mirando_a = lugar


# El brazo derecho se extiende hacia ese lugar (o baja, con Vector3.INF).
func apuntar(lugar: Vector3) -> void:
	if esqueleto == null:
		return
	if lugar == Vector3.INF:
		_mover_brazo(0.0)
		return
	_calcular_brazo(lugar)
	_mover_brazo(1.0)


func peso_del_brazo() -> float:
	return _peso_brazo


# ------------------------------------------------------------------

func _fundir(hasta: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	if hasta > 0.0:
		visible = true
	_tween = create_tween()
	_tween.tween_method(_poner_visible, visible_del_todo, hasta, SEGUNDOS_FUNDIDO)


func _poner_visible(cuanto: float) -> void:
	visible_del_todo = cuanto
	visible = cuanto > 0.01
	malla.transparency = 1.0 - cuanto


# La estela se borra hacia el suelo: los valores van en metros del mundo.
func _ajustar_estela() -> void:
	var cintura := global_position.y + ALTO_CINTURA
	material.set_shader_parameter("estela_arriba", cintura - 0.05)
	material.set_shader_parameter("estela_abajo", global_position.y + 0.02)


func _cara(nombre: String, peso: float) -> void:
	var indice := malla.find_blend_shape_by_name(nombre)
	if indice >= 0:
		malla.set_blend_shape_value(indice, peso)


# Hacia dónde apunta cada hueso del brazo para llegar a ese lugar (en el espacio del modelo).
func _calcular_brazo(lugar: Vector3) -> void:
	var hombro := esqueleto.global_transform * esqueleto.get_bone_global_rest(esqueleto.find_bone("brazo.d")).origin
	var direccion := (esqueleto.global_transform.basis.inverse() * (lugar - hombro)).normalized()
	var globales := {}
	for nombre in HUESOS_BRAZO:
		var hueso := esqueleto.find_bone(nombre)
		if hueso < 0:
			continue
		var padre := esqueleto.get_bone_parent(hueso)
		var del_padre: Transform3D = globales.get(padre, esqueleto.get_bone_global_rest(padre)) if padre >= 0 else Transform3D()
		var reposo := esqueleto.get_bone_rest(hueso)
		var global := del_padre * reposo
		var hacia := direccion
		if nombre == "mano.d":
			hacia = (direccion + Vector3(0, 0.25, 0)).normalized()   # la palma un poco hacia arriba: ofrece
		var giro := Quaternion(global.basis.y.normalized(), hacia)
		var nueva := Basis(giro) * global.basis.orthonormalized()
		globales[hueso] = Transform3D(nueva, global.origin)
		_brazo_hacia[hueso] = (del_padre.basis.orthonormalized().inverse() * nueva).get_rotation_quaternion()


func _mover_brazo(hasta: float) -> void:
	var tween := create_tween()
	tween.tween_method(_poner_brazo, _peso_brazo, hasta, 1.0).set_trans(Tween.TRANS_SINE)


func _poner_brazo(peso: float) -> void:
	_peso_brazo = peso
	for hueso: int in _reposo:
		var hacia: Quaternion = _brazo_hacia.get(hueso, _reposo[hueso])
		esqueleto.set_bone_pose_rotation(hueso, _reposo[hueso].slerp(hacia, peso))
