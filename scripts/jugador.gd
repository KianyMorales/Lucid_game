extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 4.5
@onready var camara_pivot: Node3D = $camaraPivot
@onready var rayo: RayCast3D = $camaraPivot/Camera3D/RayCast3D
@onready var pista: Label = $HUD/Pista

var mouse_sensitivity = 0.002

# true mientras el jugador usa el chat del espejo o lee una nota: no se mueve ni mira
var bloqueado := false:
	set(valor):
		bloqueado = valor
		if not valor:
			_frame_desbloqueo = Engine.get_process_frames()
# frame en que se desbloqueo: en ese frame se ignoran E y Esc, porque esa misma
# tecla fue la que cerro la nota o el chat (si no, la nota se reabre o el juego se cierra)
var _frame_desbloqueo := -1

# pasos: suenan a madera dentro de la casa y del taller, y a pasto afuera
const DISTANCIA_ENTRE_PASOS := 1.7
const PISOS_DE_MADERA := [Rect2(-6.1, -5.1, 12.2, 10.2), Rect2(9.9, -3.2, 8.4, 6.4)]
var distancia_paso := 0.0
var sonido_pasos: AudioStreamPlayer

# energia: baja con el tiempo (y mas rapido al correr). Se recupera comiendo.
const VELOCIDAD_CORRER := 1.7
const GASTO_ENERGIA := 0.12          # por segundo, caminando o quieto
const GASTO_ENERGIA_CORRIENDO := 0.9
var energia := 100.0

# linterna: se prende con F o desde el inventario. Gasta bateria.
const GASTO_BATERIA := 0.6           # por segundo prendida (unos 2 minutos y medio)
var linterna: SpotLight3D
var linterna_prendida := false
var bateria := 100.0
var sonido_linterna: AudioStreamPlayer

var barra_energia: ProgressBar
var barra_bateria: ProgressBar
var aviso_hambre: Label

func _ready():
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	rayo.add_exception(self)
	add_to_group("jugador")
	sonido_pasos = Sonidos.reproductor(self, "pasos_pasto", false, -6.0)
	sonido_linterna = Sonidos.reproductor(self, "clic", false, -6.0)
	linterna = SpotLight3D.new()
	linterna.light_color = Color(1, 0.95, 0.82)
	linterna.light_energy = 6.0
	linterna.spot_attenuation = 0.6
	linterna.spot_range = 20.0
	linterna.spot_angle = 30.0
	linterna.shadow_enabled = true
	linterna.visible = false
	$camaraPivot/Camera3D.add_child(linterna)
	_crear_barras()
	
func _input(event):
	if bloqueado:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camara_pivot.rotate_x(-event.relative.y * mouse_sensitivity)
		#limitar rotacion de la camara 
		camara_pivot.rotation.x= clampf (camara_pivot.rotation.x, -deg_to_rad(80), deg_to_rad(80))
		
		

func _process(_delta):
		if bloqueado or Engine.get_process_frames() == _frame_desbloqueo:
			pista.visible = false
			return
		if Input.is_action_just_pressed("linterna"):
			alternar_linterna()
		if Input.is_action_just_pressed("quit"):
			get_tree().quit()

		# interactuar con lo que el jugador esta mirando (interruptores, llave, puertas)
		var objeto = rayo.get_collider() if rayo.is_colliding() else null
		var interactuable = objeto != null and objeto.has_method("interactuar")
		var texto = "[E] Usar interruptor"
		if interactuable and objeto.get("texto_pista") != null:
			texto = objeto.texto_pista
		pista.text = texto
		pista.visible = interactuable and texto != ""
		if interactuable and Input.is_action_just_pressed("interact"):
			objeto.interactuar()



func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("jump") and is_on_floor() and not bloqueado:
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("left", "right", "forward", "back")
	if bloqueado:
		input_dir = Vector2.ZERO
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		var rapidez := SPEED * _factor_velocidad()
		velocity.x = direction.x * rapidez
		velocity.z = direction.z * rapidez
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	_gastar(delta, direction != Vector3.ZERO)
	_pasos(delta)

func _pasos(delta: float):
	var rapidez := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or rapidez < 0.5:
		distancia_paso = DISTANCIA_ENTRE_PASOS * 0.7  # el primer paso suena enseguida
		return
	distancia_paso += rapidez * delta
	if distancia_paso < DISTANCIA_ENTRE_PASOS:
		return
	distancia_paso = 0.0
	var pos := Vector2(global_position.x, global_position.z)
	var madera := PISOS_DE_MADERA.any(func(r): return r.has_point(pos))
	sonido_pasos.stream = Sonidos.cargar("pasos_madera" if madera else "pasos_pasto")
	sonido_pasos.pitch_scale = randf_range(0.85, 1.15)
	sonido_pasos.play()

# ------------------------------------------------------------------
# energia, correr y linterna
# ------------------------------------------------------------------

func _corriendo() -> bool:
	return Input.is_action_pressed("correr") and energia > 5.0 and not bloqueado

func _factor_velocidad() -> float:
	if _corriendo():
		return VELOCIDAD_CORRER
	if energia < 1.0:
		return 0.55   # agotado: casi no puede caminar
	if energia < 25.0:
		return 0.75   # con hambre camina mas lento
	return 1.0

func _gastar(delta: float, moviendose: bool):
	var gasto := GASTO_ENERGIA_CORRIENDO if (moviendose and _corriendo()) else GASTO_ENERGIA
	energia = maxf(energia - gasto * delta, 0.0)
	if linterna_prendida:
		bateria = maxf(bateria - GASTO_BATERIA * delta, 0.0)
		# con poca bateria la luz titila y se debilita
		linterna.light_energy = 6.0 * clampf(bateria / 25.0, 0.25, 1.0)
		if bateria < 15.0 and randf() < 0.04:
			linterna.light_energy *= 0.2
		if bateria <= 0.0:
			_prender_linterna(false)
			_avisar("La linterna se quedó sin batería")
	_actualizar_barras()

func comer(cantidad: float):
	energia = minf(energia + cantidad, 100.0)
	_actualizar_barras()

func recargar_linterna(cantidad: float):
	bateria = minf(bateria + cantidad, 100.0)
	_actualizar_barras()

func alternar_linterna():
	var inventario = get_tree().get_first_node_in_group("inventario")
	if inventario == null or not inventario.tiene("linterna"):
		return
	if not linterna_prendida and bateria <= 0.0:
		_avisar("La linterna no tiene batería")
		sonido_linterna.play()
		return
	_prender_linterna(not linterna_prendida)

func _prender_linterna(si: bool):
	linterna_prendida = si
	linterna.visible = si
	sonido_linterna.pitch_scale = 1.1 if si else 0.9
	sonido_linterna.play()
	_actualizar_barras()

func _avisar(texto: String):
	var inventario = get_tree().get_first_node_in_group("inventario")
	if inventario:
		inventario.avisar(texto)

func _crear_barras():
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	caja.offset_left = 20
	caja.offset_top = -86
	caja.offset_right = 240
	caja.offset_bottom = -20
	caja.add_theme_constant_override("separation", 6)
	$HUD.add_child(caja)
	barra_energia = _barra(caja, "Energía", Color(0.95, 0.65, 0.25))
	barra_bateria = _barra(caja, "Batería", Color(0.95, 0.95, 0.6))
	barra_bateria.get_parent().visible = false
	aviso_hambre = Label.new()
	aviso_hambre.text = "Tienes hambre: come algo (Q)"
	aviso_hambre.add_theme_font_size_override("font_size", 13)
	aviso_hambre.add_theme_color_override("font_color", Color(1, 0.6, 0.45))
	aviso_hambre.visible = false
	caja.add_child(aviso_hambre)

func _barra(padre: Control, nombre: String, color: Color) -> ProgressBar:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	var etiqueta := Label.new()
	etiqueta.text = nombre
	etiqueta.custom_minimum_size.x = 64
	etiqueta.add_theme_font_size_override("font_size", 13)
	etiqueta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	etiqueta.add_theme_constant_override("outline_size", 4)
	fila.add_child(etiqueta)
	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(140, 12)
	barra.show_percentage = false
	barra.max_value = 100.0
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.5)
	fondo.set_corner_radius_all(6)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = color
	relleno.set_corner_radius_all(6)
	barra.add_theme_stylebox_override("background", fondo)
	barra.add_theme_stylebox_override("fill", relleno)
	fila.add_child(barra)
	padre.add_child(fila)
	return barra

func _actualizar_barras():
	if barra_energia == null:
		return
	barra_energia.value = energia
	aviso_hambre.visible = energia < 25.0
	var inventario = get_tree().get_first_node_in_group("inventario")
	barra_bateria.get_parent().visible = inventario != null and inventario.tiene("linterna")
	barra_bateria.value = bateria
