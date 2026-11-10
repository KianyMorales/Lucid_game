extends CharacterBody3D

# Controlador en primera persona: mirar con el mouse, caminar con WASD y usar
# objetos con E. Viene del player.gd de campo-de-pruebas, sin energía, linterna,
# inventario ni salto: LUCID se recorre caminando despacio.
#
# Interacción por raycast: un rayo invisible sale del centro de la pantalla.
# Si toca algo que tiene la función interactuar() (ver interactuable.gd),
# aparece su texto de pista ("[E] Abrir") y con E se usa.
#
# Con Q (mientras se mantiene presionada) el personaje levanta la muñeca y se
# lee su pulsera de paciente: sin nombre, solo la fecha de nacimiento (puzle 1).

const VELOCIDAD := 2.4
const FRENADO := 12.0
const LIMITE_MIRAR_ARRIBA_ABAJO := 80.0   # grados
# la rampa invisible de la escalera de caracol llega a unos 45° en el borde de
# adentro; con el límite de Godot (45°) el jugador la tomaba por una pared
const PENDIENTE_MAXIMA := 50.0             # grados
# la pulsera: lo que dice y dónde queda la muñeca (abajo, fuera de la vista, o levantada)
const TEXTO_PULSERA := "PACIENTE\nNac.: 20/06"
const MUNECA_ABAJO := Vector3(0.05, -0.75, -0.45)
const MUNECA_ARRIBA := Vector3(0.05, -0.2, -0.42)
# la mano en 3D (blender_mano.py): cuánto se gira sobre el brazo, y dónde está la
# placa de la pulsera en el modelo (ahí va el texto)
const GIRO_MANO := 0.0
const PLACA_PULSERA := Vector3(0.0, 0.06, 0.0345)
# capa de choque de lo que solo se mira: el rayo lo ve, pero nadie choca con ello
# (por ejemplo, el celular sobre la mesita: puzle_6.gd)
const SOLO_PARA_MIRAR := 2

@onready var camara_pivot: Node3D = $camara_pivot
@onready var rayo: RayCast3D = $camara_pivot/camara/rayo
@onready var pista: Label = $hud/pista

var sensibilidad_mouse := 0.002
# cuánto de la velocidad normal camina (1 = normal). Lo baja la historia: por
# ejemplo, cerca del celular del Acto II cuesta acercarse (celular.gd).
var freno := 1.0
# el carril (tarea 4.2, los tres momentos hacia el celular): mientras está puesto,
# la persona solo puede avanzar por el camino entre "desde" y "hasta": no puede
# volver atrás ni salirse más de ANCHO_CARRIL a los costados. Puede mirar libre.
const ANCHO_CARRIL := 0.3
var carril_activo := false
var avance_en_el_carril := 0.0
var _carril_desde := Vector3.ZERO
var _carril_hasta := Vector3.ZERO
# el empujón (puzle 6): mientras no es cero, la persona se mueve con esta
# velocidad sin poder controlarlo (el celular la rechaza; puzle_6.gd)
var empuje := Vector3.ZERO

# true mientras la persona usa el chat del Compañero o lee algo: no se mueve ni mira
var bloqueado := false:
	set(valor):
		bloqueado = valor
		if not valor:
			_frame_desbloqueo = Engine.get_process_frames()
# frame en que se desbloqueó: en ese frame se ignora E, porque esa misma
# tecla fue la que cerró el chat o la nota (si no, se vuelve a abrir)
var _frame_desbloqueo := -1

var muneca: Node3D
var muneca_levantada := false
var _tween_muneca: Tween
# la mano derecha con el objeto elegido en el inventario (abajo a la derecha)
var mano: Node3D
var objeto_en_mano: Node3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	floor_max_angle = deg_to_rad(PENDIENTE_MAXIMA)
	rayo.add_exception(self)
	rayo.collision_mask |= SOLO_PARA_MIRAR
	add_to_group("jugador")
	_crear_muneca()
	_crear_mano()
	var estado := get_node_or_null("/root/GameState")
	if estado:
		estado.en_mano_cambio.connect(_mostrar_en_mano)
		_mostrar_en_mano(estado.en_mano)


func _unhandled_input(event: InputEvent) -> void:
	# Esc abre la pausa segura (pausa.gd). Si el mouse se soltó por otra razón
	# (por ejemplo, al cambiar de ventana), un clic lo vuelve a capturar. Bloqueado
	# no: lo que lo bloquea (el chat, el plano, el teclado...) necesita el puntero.
	if bloqueado:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * sensibilidad_mouse)
		camara_pivot.rotate_x(-event.relative.y * sensibilidad_mouse)
		var limite := deg_to_rad(LIMITE_MIRAR_ARRIBA_ABAJO)
		camara_pivot.rotation.x = clampf(camara_pivot.rotation.x, -limite, limite)


func _process(_delta: float) -> void:
	_levantar_muneca(Input.is_action_pressed("pulsera") and not bloqueado)
	var objeto := objeto_mirado()
	if bloqueado or Engine.get_process_frames() == _frame_desbloqueo or objeto == null:
		pista.visible = false
		return
	pista.text = objeto.texto_pista
	pista.visible = true
	if Input.is_action_just_pressed("interact"):
		objeto.interactuar()


# Lo que la persona está mirando, si se puede usar; si no, null.
func objeto_mirado() -> Object:
	if not rayo.is_colliding():
		return null
	var objeto := rayo.get_collider()
	if objeto == null or not objeto.has_method("interactuar") or objeto.get("texto_pista") in [null, ""]:
		return null
	return objeto


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var entrada := Vector2.ZERO if bloqueado else Input.get_vector("left", "right", "forward", "back")
	var direccion := (transform.basis * Vector3(entrada.x, 0, entrada.y)).normalized()
	if empuje != Vector3.ZERO:
		velocity.x = empuje.x
		velocity.z = empuje.z
	elif direccion:
		velocity.x = direccion.x * VELOCIDAD * freno
		velocity.z = direccion.z * VELOCIDAD * freno
	else:
		velocity.x = move_toward(velocity.x, 0, FRENADO * delta)
		velocity.z = move_toward(velocity.z, 0, FRENADO * delta)

	move_and_slide()
	if carril_activo:
		_seguir_carril()


# ------------------------------------------------------------------
# la muñeca con la pulsera (tecla Q)
# ------------------------------------------------------------------

func _levantar_muneca(arriba: bool) -> void:
	if arriba == muneca_levantada:
		return
	muneca_levantada = arriba
	if _tween_muneca and _tween_muneca.is_valid():
		_tween_muneca.kill()
	_tween_muneca = create_tween()
	_tween_muneca.tween_property(muneca, "position", MUNECA_ARRIBA if arriba else MUNECA_ABAJO, 0.25) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not arriba:
		# abajo se esconde del todo (si no, se asoma la manga en la esquina)
		_tween_muneca.tween_callback(func(): muneca.visible = false)
	if arriba:
		muneca.visible = true
		var telemetria := get_node_or_null("/root/Telemetria")
		if telemetria:
			telemetria.registrar("pulsera")


# La mano y el antebrazo con la manga de la bata y la pulsera blanca. Va pegado a
# la cámara. En 3D (objetos.glb: mano_pulsera, blender_mano.py); si no está, con
# formas simples.
func _crear_muneca() -> void:
	muneca = Node3D.new()
	muneca.position = MUNECA_ABAJO
	muneca.visible = false
	muneca.rotation_degrees = Vector3(10, 0, 70)
	$camara_pivot/camara.add_child(muneca)
	var modelo := Modelos.copia("mano_pulsera")
	if modelo:
		modelo.rotation_degrees.y = GIRO_MANO
		muneca.add_child(modelo)
		_texto_de_la_pulsera(modelo.transform * PLACA_PULSERA)
		return

	var piel := StandardMaterial3D.new()
	piel.albedo_color = Color(0.72, 0.6, 0.52)
	var bata := StandardMaterial3D.new()
	bata.albedo_color = Color(0.78, 0.84, 0.88)
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.97, 0.97, 0.95)

	var brazo := MeshInstance3D.new()
	brazo.mesh = CapsuleMesh.new()
	brazo.mesh.radius = 0.035
	brazo.mesh.height = 0.34
	brazo.mesh.material = piel
	muneca.add_child(brazo)
	var manga := MeshInstance3D.new()
	manga.mesh = CylinderMesh.new()
	manga.mesh.top_radius = 0.05
	manga.mesh.bottom_radius = 0.055
	manga.mesh.height = 0.14
	manga.mesh.material = bata
	manga.position.y = -0.14
	muneca.add_child(manga)
	var pulsera := MeshInstance3D.new()
	pulsera.mesh = CylinderMesh.new()
	pulsera.mesh.top_radius = 0.04
	pulsera.mesh.bottom_radius = 0.04
	pulsera.mesh.height = 0.035
	pulsera.mesh.material = blanco
	pulsera.position.y = 0.06
	muneca.add_child(pulsera)
	_texto_de_la_pulsera(Vector3(0.018, 0.06, 0.042))


# Lo que dice la pulsera, derecho en la pantalla (la muñeca está girada 70°).
func _texto_de_la_pulsera(en: Vector3) -> void:
	var etiqueta := Label3D.new()
	etiqueta.name = "texto_pulsera"
	etiqueta.text = TEXTO_PULSERA
	# más grande y achicada: las letras quedan nítidas; siempre encima de la pulsera
	# (si no, el borde de la banda tapa una parte)
	etiqueta.font_size = 64
	etiqueta.pixel_size = 0.0002
	etiqueta.modulate = Color(0.08, 0.1, 0.18)
	etiqueta.outline_size = 0
	etiqueta.no_depth_test = true
	etiqueta.render_priority = 1
	etiqueta.position = en
	etiqueta.rotation_degrees = Vector3(0, 0, -70)
	muneca.add_child(etiqueta)


# ------------------------------------------------------------------
# el objeto en la mano (se elige en el inventario, con Tab)
# ------------------------------------------------------------------

const POSICION_MANO := Vector3(0.24, -0.22, -0.42)


func _crear_mano() -> void:
	mano = Node3D.new()
	mano.name = "mano"
	mano.position = POSICION_MANO
	mano.visible = false
	$camara_pivot/camara.add_child(mano)
	var piel := StandardMaterial3D.new()
	piel.albedo_color = Color(0.72, 0.6, 0.52)
	var puno := MeshInstance3D.new()
	puno.mesh = BoxMesh.new()
	puno.mesh.size = Vector3(0.07, 0.05, 0.09)
	puno.mesh.material = piel
	puno.position = Vector3(0, -0.035, 0.02)
	puno.rotation_degrees = Vector3(0, -15, 0)
	mano.add_child(puno)


func _mostrar_en_mano(objeto: String) -> void:
	if objeto_en_mano:
		objeto_en_mano.queue_free()
		objeto_en_mano = null
	mano.visible = objeto != ""
	if objeto == "":
		return
	objeto_en_mano = Objetos.modelo(objeto)
	objeto_en_mano.name = "objeto"
	if objeto == "gancho":
		# el gancho se ve de frente, colgando de la mano
		objeto_en_mano.rotation_degrees = Vector3(0, 90, 0)
		objeto_en_mano.position = Vector3(0, 0.035, -0.02)
		objeto_en_mano.scale = Vector3.ONE * 0.5
	else:
		# la llave, de perfil, saliendo de entre los dedos hacia arriba
		objeto_en_mano.rotation_degrees = Vector3(90, 0, 60)
		objeto_en_mano.position = Vector3(-0.015, 0.02, -0.01)
		objeto_en_mano.scale = Vector3.ONE * 0.9
	mano.add_child(objeto_en_mano)


# ------------------------------------------------------------------
# el carril (tarea 4.2)
# ------------------------------------------------------------------

func poner_carril(desde: Vector3, hasta: Vector3) -> void:
	_carril_desde = desde
	_carril_hasta = hasta
	carril_activo = true
	avance_en_el_carril = 0.0
	_seguir_carril()


func quitar_carril() -> void:
	carril_activo = false


# Cuánto del camino ya recorrió (0 a 1).
func progreso_en_el_carril() -> float:
	var largo := _largo_carril()
	return avance_en_el_carril / largo if largo > 0.0 else 1.0


# Pone a la persona sobre el carril: nunca más atrás de lo que ya avanzó y nunca
# más afuera que ANCHO_CARRIL.
func _seguir_carril() -> void:
	var largo := _largo_carril()
	if largo <= 0.0:
		return
	var direccion := Vector3(_carril_hasta.x - _carril_desde.x, 0.0, _carril_hasta.z - _carril_desde.z) / largo
	var costado := Vector3(-direccion.z, 0.0, direccion.x)
	var relativo := Vector3(global_position.x - _carril_desde.x, 0.0, global_position.z - _carril_desde.z)
	avance_en_el_carril = clampf(relativo.dot(direccion), avance_en_el_carril, largo)
	var lado := clampf(relativo.dot(costado), -ANCHO_CARRIL, ANCHO_CARRIL)
	var lugar := _carril_desde + direccion * avance_en_el_carril + costado * lado
	global_position = Vector3(lugar.x, global_position.y, lugar.z)


func _largo_carril() -> float:
	return Vector2(_carril_hasta.x - _carril_desde.x, _carril_hasta.z - _carril_desde.z).length()
