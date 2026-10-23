extends CharacterBody3D

# Controlador en primera persona: mirar con el mouse, caminar con WASD y usar
# objetos con E. Viene del player.gd de campo-de-pruebas, sin energía, linterna,
# inventario ni salto: LUCID se recorre caminando despacio.
#
# Interacción por raycast: un rayo invisible sale del centro de la pantalla.
# Si toca algo que tiene la función interactuar() (ver interactuable.gd),
# aparece su texto de pista ("[E] Abrir") y con E se usa.

const VELOCIDAD := 2.4
const FRENADO := 12.0
const LIMITE_MIRAR_ARRIBA_ABAJO := 80.0   # grados
# la rampa invisible de la escalera de caracol llega a unos 45° en el borde de
# adentro; con el límite de Godot (45°) el jugador la tomaba por una pared
const PENDIENTE_MAXIMA := 50.0             # grados

@onready var camara_pivot: Node3D = $camara_pivot
@onready var rayo: RayCast3D = $camara_pivot/camara/rayo
@onready var pista: Label = $hud/pista

var sensibilidad_mouse := 0.002

# true mientras la persona usa el chat del Compañero o lee algo: no se mueve ni mira
var bloqueado := false:
	set(valor):
		bloqueado = valor
		if not valor:
			_frame_desbloqueo = Engine.get_process_frames()
# frame en que se desbloqueó: en ese frame se ignora E, porque esa misma
# tecla fue la que cerró el chat o la nota (si no, se vuelve a abrir)
var _frame_desbloqueo := -1


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	floor_max_angle = deg_to_rad(PENDIENTE_MAXIMA)
	rayo.add_exception(self)
	add_to_group("jugador")


func _unhandled_input(event: InputEvent) -> void:
	# Esc suelta el mouse; un clic en la ventana lo vuelve a capturar.
	# (La pausa segura de verdad es la tarea 1.8.)
	if event.is_action_pressed("quit"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if bloqueado:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * sensibilidad_mouse)
		camara_pivot.rotate_x(-event.relative.y * sensibilidad_mouse)
		var limite := deg_to_rad(LIMITE_MIRAR_ARRIBA_ABAJO)
		camara_pivot.rotation.x = clampf(camara_pivot.rotation.x, -limite, limite)


func _process(_delta: float) -> void:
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
	if direccion:
		velocity.x = direccion.x * VELOCIDAD
		velocity.z = direccion.z * VELOCIDAD
	else:
		velocity.x = move_toward(velocity.x, 0, FRENADO * delta)
		velocity.z = move_toward(velocity.z, 0, FRENADO * delta)

	move_and_slide()
