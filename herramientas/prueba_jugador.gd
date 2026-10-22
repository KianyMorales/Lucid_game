extends SceneTree

# Prueba automática del controlador en primera persona dentro del greybox.
# Carga escenas/principal.tscn y simula teclas:
#   godot --headless --path . --script res://herramientas/prueba_jugador.gd
# Si se corre SIN --headless, además guarda capturas de pantalla en la carpeta
# que se pase después de "--" (por ejemplo: -- C:/capturas).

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
	print("Aparece en el dormitorio")
	await _esperar(30)
	comprobar(jugador.is_on_floor(), "está parado sobre el piso (y = %.2f)" % jugador.global_position.y)
	comprobar(_en_plano().distance_to(Vector2(9.75, 8.75)) < 0.2, "empieza en el dormitorio (plano %s)" % _en_plano())
	await _capturar("1_dormitorio")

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

	print("Caminar y chocar con las paredes")
	# desde el centro del dormitorio hacia el oeste: ahí la pared es sólida
	await _caminar("forward", 3.0)
	var x := _en_plano().x
	comprobar(x > 7.7 and x < 8.0, "se detiene contra la pared del dormitorio (x = %.2f)" % x)

	# frente a la puerta del dormitorio: cruza al pasillo y se detiene en la pared de enfrente
	_poner_en(Vector2(9.0, 8.0), 90.0)
	await _esperar(10)
	await _caminar("forward", 3.0)
	x = _en_plano().x
	comprobar(x > 6.2 and x < 6.6, "cruza la puerta al pasillo y se detiene en la pared oeste (x = %.2f)" % x)
	await _capturar("3_pasillo")

	# por el pasillo hacia el sur: cruza la puerta del puzle 1 y llega a la entrada
	_poner_en(Vector2(6.75, 8.0), 180.0)
	await _esperar(10)
	await _caminar("forward", 4.0)
	var y := _en_plano().y
	comprobar(y < 1.0 and y > 0.2, "camina el pasillo hasta la puerta de entrada (y = %.2f)" % y)

	# moverse hacia los lados y hacia atrás
	var antes := _en_plano()
	await _caminar("back", 1.0)
	comprobar(_en_plano().y > antes.y + 1.5, "camina hacia atrás")
	antes = _en_plano()
	# un paso corto: el pasillo mide 1,5 m de ancho
	await _caminar("left", 0.1)
	comprobar(_en_plano().x > antes.x + 0.15, "camina hacia la izquierda (mirando al sur, es hacia el este; avanzó %.2f m)" % (_en_plano().x - antes.x))

	print("Bloqueado (para el chat del Compañero)")
	jugador.bloqueado = true
	antes = _en_plano()
	await _caminar("back", 1.0)
	comprobar(_en_plano().distance_to(antes) < 0.05, "bloqueado no se mueve")
	jugador.bloqueado = false

	_poner_en(Vector2(3.0, 2.0), 180.0)
	await _esperar(10)
	await _capturar("4_sala")

	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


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


# Posición del jugador en metros sobre el plano (como en blender_apartamento.py).
func _en_plano() -> Vector2:
	return Vector2(jugador.global_position.x + 6.0, 5.5 - jugador.global_position.z)


# grados: 0 = mirando al norte, 90 = al oeste, 180 = al sur
func _poner_en(punto: Vector2, grados: float) -> void:
	jugador.global_position = Vector3(punto.x - 6.0, 0.05, 5.5 - punto.y)
	jugador.rotation = Vector3(0, deg_to_rad(grados), 0)
	jugador.velocity = Vector3.ZERO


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
	current_scene_raiz().add_child(caja)
	var camara: Camera3D = jugador.get_node("camara_pivot/camara")
	caja.global_position = camara.global_position - camara.global_basis.z * 1.2
	return caja


func current_scene_raiz() -> Node:
	return jugador.get_parent()


func _capturar(nombre: String) -> void:
	if carpeta_capturas == "":
		return
	await process_frame
	await process_frame
	DirAccess.make_dir_recursive_absolute(carpeta_capturas)
	root.get_texture().get_image().save_png(carpeta_capturas.path_join(nombre + ".png"))
