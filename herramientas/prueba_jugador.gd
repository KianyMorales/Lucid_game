extends SceneTree

# Prueba automática del controlador en primera persona dentro del greybox de dos pisos.
# Carga escenas/principal.tscn y simula teclas:
#   godot --headless --path . --script res://herramientas/prueba_jugador.gd
# Si se corre SIN --headless, además guarda capturas de pantalla en la carpeta
# que se pase después de "--" (por ejemplo: -- C:/capturas).
#
# Las posiciones se escriben en metros sobre el plano, igual que en
# herramientas/blender_apartamento.py: x de oeste a este (0 a 14), y de sur a norte (0 a 12).

const CENTRO := Vector2(7.0, 6.0)      # el centro del plano está en el origen de Godot
const ALTO_PISO_2 := 3.0
const ESCALERA := Vector2(12.25, 6.5)  # centro de la escalera de caracol
const RADIO_CAMINO := 0.8              # por dónde se camina en la escalera

# grados para _poner_en(): hacia dónde mira el jugador
const NORTE := 0.0
const OESTE := 90.0
const SUR := 180.0
const ESTE := 270.0

var fallas := 0
var total := 0
var jugador: CharacterBody3D
var carpeta_capturas := ""


func _initialize() -> void:
	var argumentos := OS.get_cmdline_user_args()
	if not argumentos.is_empty() and DisplayServer.get_name() != "headless":
		carpeta_capturas = argumentos[0]
	var escena: Node = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	jugador = escena.get_node("jugador")
	_probar.call_deferred()


func _probar() -> void:
	# con ventana, el mouse de verdad giraría la cámara durante la prueba: se suelta
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _aparece_en_el_dormitorio()
	await _interaccion()
	# esta prueba es de caminar y de paredes: se abren todas las puertas
	# (los puzles que las cierran se prueban en prueba_puzles.gd)
	for puerta in get_nodes_in_group("puertas"):
		puerta.desbloquear(true)
	await _esperar(45)
	await _paredes_y_pasillo()
	await _puertas_nuevas_del_piso_1()
	await _subir_escalera()
	await _piso_2()
	await _bajar_escalera()
	await _techos_y_pisos()
	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


# ------------------------------------------------------------------
# las pruebas
# ------------------------------------------------------------------

func _aparece_en_el_dormitorio() -> void:
	print("Aparece en el dormitorio")
	await _esperar(30)
	comprobar(jugador.is_on_floor(), "está parado sobre el piso (y = %.2f)" % jugador.global_position.y)
	comprobar(_en_plano().distance_to(Vector2(10.75, 10.0)) < 0.2, "empieza en el dormitorio (plano %s)" % _en_plano())
	await _capturar("1_dormitorio")


func _interaccion() -> void:
	print("Interacción por raycast")
	var caja := _caja_interactuable()
	var usada := {"veces": 0}
	caja.presionado.connect(func(): usada.veces += 1)
	await _esperar(5)
	comprobar(jugador.objeto_mirado() == caja, "el rayo encuentra el objeto que tiene enfrente")
	await process_frame
	await process_frame
	var pista: Label = jugador.get_node("hud/pista")
	comprobar(pista.visible and pista.text == "[E] Probar", "se ve la pista \"%s\"" % pista.text)
	await _capturar("2_pista")
	Input.action_press("interact")
	await _esperar(3)
	Input.action_release("interact")
	comprobar(usada.veces == 1, "con E se usa una sola vez (veces: %d)" % usada.veces)
	caja.texto_pista = ""
	await _esperar(3)
	comprobar(jugador.objeto_mirado() == null and not pista.visible, "con texto vacío ya no se puede usar")
	caja.queue_free()
	await _esperar(3)
	comprobar(jugador.objeto_mirado() == null, "sin nada enfrente no hay pista")


func _paredes_y_pasillo() -> void:
	print("Caminar y chocar con las paredes (piso 1)")
	# desde el centro del dormitorio hacia el oeste: ahí la pared es sólida
	await _caminar("forward", 3.0)
	var x := _en_plano().x
	comprobar(x > 7.7 and x < 8.0, "se detiene contra la pared del dormitorio (x = %.2f)" % x)

	# frente a la puerta del dormitorio: cruza al pasillo y se detiene en la pared de enfrente
	await _ir_a(Vector2(9.0, 9.5), OESTE)
	await _caminar("forward", 3.0)
	x = _en_plano().x
	comprobar(x > 6.2 and x < 6.6, "cruza la puerta al pasillo y se detiene en la pared oeste (x = %.2f)" % x)
	await _capturar("3_pasillo")

	# por el pasillo hacia el sur: cruza la puerta del puzle 1 y llega a la entrada
	await _ir_a(Vector2(6.75, 9.5), SUR)
	await _caminar("forward", 5.0)
	var y := _en_plano().y
	comprobar(y < 1.0 and y > 0.2, "camina el pasillo hasta la puerta de entrada, que está cerrada (y = %.2f)" % y)

	var antes := _en_plano()
	await _caminar("back", 1.0)
	comprobar(_en_plano().y > antes.y + 1.5, "camina hacia atrás")
	antes = _en_plano()
	await _caminar("left", 0.1)
	comprobar(_en_plano().x > antes.x + 0.15, "camina hacia la izquierda (mirando al sur, es hacia el este; avanzó %.2f m)" % (_en_plano().x - antes.x))

	print("Bloqueado (para el chat del Compañero)")
	jugador.bloqueado = true
	antes = _en_plano()
	await _caminar("back", 1.0)
	comprobar(_en_plano().distance_to(antes) < 0.05, "bloqueado no se mueve")
	jugador.bloqueado = false


func _puertas_nuevas_del_piso_1() -> void:
	print("Puertas y pasos del piso 1")
	await _cruzar("recibidor -> sala (puzle 2)", Vector2(6.75, 2.5), 0.0, OESTE, func(p): return p.x < 5.0)
	await _cruzar("sala -> comedor (abierto)", Vector2(1.5, 2.5), 0.0, NORTE, func(p): return p.y > 6.0)
	await _cruzar("recibidor -> cocina", Vector2(6.75, 2.5), 0.0, ESTE, func(p): return p.x > 8.5)
	await _cruzar("cocina -> lavado (nuevo)", Vector2(9.0, 3.5), 0.0, NORTE, func(p): return p.y > 5.8)
	await _cruzar("cocina -> escalera (puzle 3)", Vector2(11.25, 3.5), 0.0, NORTE, func(p): return p.y > 5.3)
	await _cruzar("pasillo -> baño", Vector2(6.75, 6.25), 0.0, OESTE, func(p): return p.x < 5.0)
	await _cruzar("pasillo -> estudio", Vector2(6.75, 10.5), 0.0, OESTE, func(p): return p.x < 5.0)
	await _capturar("4_sala")


func _subir_escalera() -> void:
	print("Subir la escalera de caracol")
	# al pie de la escalera, justo antes del primer escalón (al suroeste del centro)
	await _ir_a(_en_escalera(262.0), ESTE)
	comprobar(jugador.global_position.y < 0.1, "empieza en el piso 1 (y = %.2f)" % jugador.global_position.y)
	var giro := await _seguir_escalera(1)
	var alto := jugador.global_position.y
	comprobar(giro > 240.0, "da la vuelta de la escalera sin trabarse (giró %d°)" % giro)
	comprobar(alto > ALTO_PISO_2 - 0.1, "llega arriba (y = %.2f)" % alto)
	await _capturar("5_escalera")
	# del descanso, hacia el oeste al rellano
	await _caminar_hacia(SUR, 0.3)
	await _caminar_hacia(OESTE, 1.5)
	var p := _en_plano()
	comprobar(p.x < 10.4 and p.y > 5.0 and p.y < 8.0 and jugador.global_position.y > ALTO_PISO_2 - 0.1,
			"sale del descanso al rellano del piso 2 (plano %s, y = %.2f)" % [p, jugador.global_position.y])


func _piso_2() -> void:
	print("Puertas y paredes del piso 2")
	await _cruzar("rellano -> pasillo alto (abierto)", Vector2(9.0, 6.5), ALTO_PISO_2, OESTE, func(p): return p.x < 7.3)
	await _cruzar("pasillo alto -> ático (1.ª a la izquierda)", Vector2(6.75, 2.5), ALTO_PISO_2, OESTE, func(p): return p.x < 5.0)
	await _cruzar("pasillo alto -> baño con bañera (2.ª)", Vector2(6.75, 7.0), ALTO_PISO_2, OESTE, func(p): return p.x < 5.0)
	await _cruzar("pasillo alto -> TV y libros (3.ª)", Vector2(6.75, 10.5), ALTO_PISO_2, OESTE, func(p): return p.x < 5.0)
	await _cruzar("pasillo alto -> cuarto vacío", Vector2(6.75, 2.5), ALTO_PISO_2, ESTE, func(p): return p.x > 8.5)
	await _cruzar("pasillo alto -> huéspedes", Vector2(6.75, 10.0), ALTO_PISO_2, ESTE, func(p): return p.x > 8.5)
	await _capturar("6_piso_2")

	# paredes: en el pasillo alto, donde no hay puerta
	await _ir_a(Vector2(6.75, 5.0), OESTE, ALTO_PISO_2)
	await _caminar("forward", 2.0)
	var x := _en_plano().x
	comprobar(x > 6.2 and x < 6.6, "choca con la pared del pasillo alto (x = %.2f)" % x)

	# la baranda del hueco no deja caer a la escalera
	await _ir_a(Vector2(9.5, 7.3), ESTE, ALTO_PISO_2)
	await _caminar("forward", 2.0)
	var p := _en_plano()
	comprobar(p.x < 10.4 and jugador.global_position.y > ALTO_PISO_2 - 0.1,
			"la baranda no deja caer por el hueco (x = %.2f, y = %.2f)" % [p.x, jugador.global_position.y])


func _bajar_escalera() -> void:
	print("Bajar la escalera de caracol")
	# del rellano al descanso, y de ahí al último escalón
	await _ir_a(Vector2(9.5, 5.8), ESTE, ALTO_PISO_2)
	await _caminar_hacia(ESTE, 0.8)
	await _ir_a(_en_escalera(185.0), NORTE, ALTO_PISO_2)
	var giro := await _seguir_escalera(-1)
	var alto := jugador.global_position.y
	comprobar(giro > 240.0, "da la vuelta bajando sin trabarse (giró %d°)" % giro)
	comprobar(alto < 0.1 and jugador.is_on_floor(), "llega abajo, al piso 1 (y = %.2f)" % alto)
	# al pie de la escalera, hacia la puerta de la cocina
	await _caminar_a(Vector2(11.25, 5.7))
	await _caminar_hacia(SUR, 1.5)
	var p := _en_plano()
	comprobar(p.y < 4.5 and jugador.global_position.y < 0.1, "sale a la cocina por la puerta del puzle 3 (plano %s)" % p)


func _techos_y_pisos() -> void:
	print("No se atraviesa el piso de arriba")
	# un rayo hacia arriba desde el dormitorio choca con el techo del piso 1
	var techo: Variant = _rayo(Vector2(10.75, 10.0), 1.6, 5.0)
	comprobar(techo != null and abs(techo.y - 2.7) < 0.05, "el piso 1 tiene techo a 2,7 m (%s)" % [techo])
	# y desde el piso 2 hacia abajo, el piso está a 3 m
	var piso: Variant = _rayo(Vector2(10.75, 10.0), 4.6, -2.0)
	comprobar(piso != null and abs(piso.y - ALTO_PISO_2) < 0.05, "el piso 2 está a 3 m (%s)" % [piso])
	# parado en el piso 2 un rato, no se hunde
	await _ir_a(Vector2(3.0, 10.5), NORTE, ALTO_PISO_2)
	await _esperar(60)
	comprobar(jugador.is_on_floor() and abs(jugador.global_position.y - ALTO_PISO_2) < 0.05,
			"se queda parado sobre el piso 2 (y = %.2f)" % jugador.global_position.y)


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await physics_frame


func _caminar(accion: String, segundos: float) -> void:
	Input.action_press(accion)
	await _esperar(int(segundos * Engine.physics_ticks_per_second))
	Input.action_release(accion)
	await _esperar(10)


# Camina en línea recta hasta un punto del plano (gira para mirarlo en cada cuadro).
func _caminar_a(punto: Vector2) -> void:
	Input.action_press("forward")
	for cuadro in 60 * 5:
		var falta := punto - _en_plano()
		if falta.length() < 0.1:
			break
		jugador.rotation = Vector3(0, atan2(-falta.x, falta.y), 0)
		await physics_frame
	Input.action_release("forward")
	await _esperar(10)


func _caminar_hacia(grados: float, segundos: float) -> void:
	jugador.rotation = Vector3(0, deg_to_rad(grados), 0)
	await _caminar("forward", segundos)


# Pone al jugador en un punto y camina hasta que se cumple 'llego' (o se acaba el tiempo).
func _cruzar(nombre: String, desde: Vector2, alto: float, grados: float, llego: Callable) -> void:
	await _ir_a(desde, grados, alto)
	await _caminar("forward", 2.5)
	var p := _en_plano()
	var mismo_piso: bool = abs(jugador.global_position.y - alto) < 0.1
	comprobar(llego.call(p) and mismo_piso, "cruza %s (plano %s)" % [nombre, p])


# Sube (sentido 1) o baja (sentido -1) la escalera caminando por la espiral:
# en cada cuadro gira al jugador para que mire a lo largo del camino.
# Devuelve cuántos grados dio alrededor del centro.
func _seguir_escalera(sentido: int) -> float:
	var girado := 0.0
	var angulo_anterior := _angulo_en_escalera()
	Input.action_press("forward")
	for cuadro in 60 * 12:
		var rel := _en_plano() - ESCALERA
		var a := rel.angle()
		# mira por la tangente, corrigiendo un poco hacia el radio del camino
		var tangente := Vector2(-sin(a), cos(a)) * sentido
		var direccion := (tangente - rel.normalized() * (rel.length() - RADIO_CAMINO) * 1.5).normalized()
		jugador.rotation = Vector3(0, atan2(-direccion.x, direccion.y), 0)
		await physics_frame
		var angulo := _angulo_en_escalera()
		girado += wrapf(angulo - angulo_anterior, -180.0, 180.0) * sentido
		angulo_anterior = angulo
		if girado >= 268.0:
			break
	Input.action_release("forward")
	await _esperar(10)
	return girado


func _angulo_en_escalera() -> float:
	return rad_to_deg((_en_plano() - ESCALERA).angle())


# Un punto del camino de la escalera, a 'grados' alrededor del centro.
func _en_escalera(grados: float) -> Vector2:
	return ESCALERA + Vector2.from_angle(deg_to_rad(grados)) * RADIO_CAMINO


# Posición del jugador en metros sobre el plano (como en blender_apartamento.py).
func _en_plano() -> Vector2:
	return Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)


# grados: 0 = mirando al norte, 90 = al oeste, 180 = al sur, 270 = al este
func _ir_a(punto: Vector2, grados: float, alto := 0.0) -> void:
	jugador.global_position = Vector3(punto.x - CENTRO.x, alto + 0.05, CENTRO.y - punto.y)
	jugador.rotation = Vector3(0, deg_to_rad(grados), 0)
	jugador.velocity = Vector3.ZERO
	await _esperar(10)


# Lanza un rayo vertical desde un punto del plano; devuelve dónde choca (o null).
func _rayo(punto: Vector2, desde_alto: float, largo: float) -> Variant:
	var origen := Vector3(punto.x - CENTRO.x, desde_alto, CENTRO.y - punto.y)
	var consulta := PhysicsRayQueryParameters3D.create(origen, origen + Vector3(0, largo, 0))
	consulta.exclude = [jugador.get_rid()]
	var choque := jugador.get_world_3d().direct_space_state.intersect_ray(consulta)
	return choque.position if choque else null


func _caja_interactuable() -> StaticBody3D:
	var caja := StaticBody3D.new()
	caja.set_script(load("res://scripts/interactuable.gd"))
	caja.texto_pista = "[E] Probar"
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.4, 0.4, 0.4)
	caja.add_child(forma)
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = Vector3(0.4, 0.4, 0.4)
	caja.add_child(malla)
	jugador.get_parent().add_child(caja)
	var camara: Camera3D = jugador.get_node("camara_pivot/camara")
	caja.global_position = camara.global_position - camara.global_basis.z * 1.2
	return caja


func _capturar(nombre: String) -> void:
	if carpeta_capturas == "":
		return
	await process_frame
	await process_frame
	DirAccess.make_dir_recursive_absolute(carpeta_capturas)
	root.get_texture().get_image().save_png(carpeta_capturas.path_join(nombre + ".png"))
