extends SceneTree

# Prueba automática del cuarto de TV y libros y el cierre del Acto II (tareas 3.4 y 3.5):
#   godot --headless --path . --script res://herramientas/prueba_cuarto_tv.gd

const Superficie := preload("res://scripts/superficie.gd")
const CENTRO := Vector2(7.0, 6.0)
const CARPETA_TELEMETRIA := "user://prueba_cuarto_tv_telemetria"

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var cuarto: Node3D
var puzle: Node3D
var jugador: CharacterBody3D
var companero: Node
var capa: Node3D
var telemetria: Node


func _initialize() -> void:
	_probar.call_deferred()


func _cargar() -> void:
	if escena:
		escena.queue_free()
		await _cuadros(2)
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	cuarto = escena.get_node("cuarto_tv")
	puzle = escena.get_node("puzle_4")
	jugador = escena.get_node("jugador")
	companero = escena.get_node("companero")
	capa = escena.get_node("capa_real")
	await _cuadros(5)


func _probar() -> void:
	telemetria = root.get_node("Telemetria")
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.activa = true
	telemetria.iniciar()
	await _cargar()

	print("Lo que hay en el cuarto")
	var textos := {"sofa": "Una cobija y una almohada. Aquí se duerme hace días.", "mueble_tele": "La tele apagada.", "libros": "Libros sin abrir."}
	for nombre in textos:
		var cosa := cuarto.get_node(nombre)
		cosa.interactuar()
		await _cuadros(1)
		comprobar(cosa.texto_pista == "[E] Mirar" and escena.get_node("interfaz").aviso.text == textos[nombre], "%s: \"%s\"" % [nombre, textos[nombre]])
	comprobar(cuarto.has_node("enchufe"), "el enchufe donde empieza el cable del cargador")
	comprobar(companero.es_permitida(escena.get_node("superficies/pantalla_tv")), "en el Acto II el Compañero puede aparecer en la tele apagada")

	print("Al entrar sin la puerta abierta, o en otro acto, no pasa nada")
	estado.empezar_acto(2)
	estado.resolver_puzle("platos", "companero")
	await _ir_a(Vector2(3.0, 10.5))
	comprobar(not puzle.esta_resuelto() and estado.acto == 2, "sin abrir la puerta (con la llave o la línea azul), entrar no resuelve")
	await _ir_a(Vector2(6.75, 6.0))

	print("Abrir con la llave y entrar: el cierre del Acto II")
	estado.dar_objeto("llave_tv")
	estado.tomar_en_mano("llave_tv")
	var puerta: Node3D = escena.get_node("puertas/tv_libros")
	await _ir_a(Vector2(6.75, 10.5))
	puerta.interactuar()
	await _segundos(0.7)
	comprobar(puerta.abierta and puzle.camino_elegido == "companero" and estado.acto == 2, "la puerta se abre con la llave y todavía es el Acto II")
	await _ir_a(Vector2(3.0, 10.5))
	await _cuadros(2)
	comprobar(puzle.esta_resuelto() and estado.acto == 3, "al entrar se resuelve el puzle 4 y empieza el Acto III")
	comprobar(cuarto.destello_activo and is_equal_approx(capa.capa, 1.0), "el primer destello: el apartamento real se ve del todo")
	comprobar(_sonando("a3_abre_la_puerta") and _sonando("a3_no_te_muevas") and _sonando("a3_llama") and _sonando("a3_nadie_contesta"), "los pensamientos suenan juntos por primera vez")
	await _segundos(1.2)
	comprobar(not cuarto.destello_activo and capa.capa < 1.0, "después de un segundo la imagen se recompone")
	await _segundos(2.0)
	comprobar(capa.capa < 0.8, "despacio, hacia lo del Acto III (%.2f)" % capa.capa)
	comprobar(companero.tipos_permitidos == [Superficie.Tipo.VENTANA] and is_equal_approx(companero.area_minima, cuarto.VENTANA_GRANDE), "desde ahí el Compañero solo aparece en ventanas grandes")
	comprobar(not companero.es_permitida(escena.get_node("superficies/pantalla_tv")) and not companero.es_permitida(escena.get_node("superficies/espejo_banera")) \
			and companero.es_permitida(escena.get_node("superficies/ventana_tv_norte")), "ni en la tele ni en espejos: sí en la ventana grande del cuarto")
	var nombres: Array = telemetria._eventos.map(func(e): return e.evento)
	comprobar("cierre_acto" in nombres and "primer_destello" in nombres, "se anota el cierre del Acto II y el destello")
	await _ir_a(Vector2(6.75, 10.5))
	await _ir_a(Vector2(3.0, 10.5))
	await _cuadros(2)
	comprobar(not cuarto.destello_activo, "volver a entrar no repite nada")

	print("Con \"Reducir parpadeos\"")
	await _cargar()
	root.get_node("Ajustes").reducir_parpadeos = true
	estado.empezar_acto(2)
	estado.resolver_puzle("platos", "companero")
	puzle.camino_elegido = "voces_ayudan"
	await _ir_a(Vector2(3.0, 10.5))
	await _cuadros(2)
	comprobar(cuarto.destello_activo and capa.capa < 0.95, "el destello entra con un fundido, sin salto")
	await _segundos(0.5)
	comprobar(is_equal_approx(capa.capa, 1.0), "y llega a verse del todo")
	comprobar(estado.conteo_confianza[estado.VOCES_AYUDAN] == 1, "por la línea azul, el puzle cuenta como de las voces que ayudan")
	root.get_node("Ajustes").reducir_parpadeos = false
	await _segundos(1.2)

	print("Al continuar una partida guardada en el Acto III")
	await _cargar()
	companero.limitar([Superficie.Tipo.ESPEJO, Superficie.Tipo.VENTANA], 0.0)
	estado.restaurar({"acto": 3, "lucidez": 60.0})
	cuarto.restaurar()
	comprobar(companero.tipos_permitidos == [Superficie.Tipo.VENTANA], "el Compañero sigue solo en ventanas grandes")

	escena.queue_free()
	await _cuadros(2)
	for archivo in DirAccess.get_files_at(CARPETA_TELEMETRIA):
		DirAccess.remove_absolute(CARPETA_TELEMETRIA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA_TELEMETRIA)
	_terminar()


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _ir_a(en_plano: Vector2) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, 3.05, CENTRO.y - en_plano.y)
	jugador.velocity = Vector3.ZERO
	for i in 3:
		await physics_frame


func _sonando(id: String) -> bool:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return true
	return false


func _segundos(s: float) -> void:
	var fin := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fin:
		await process_frame


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _terminar() -> void:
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
