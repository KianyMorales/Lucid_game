extends Node3D

# Puzle 4: el cuadro que cambia de lugar (tarea 3.8), en el pasillo del piso 2.
# El pasillo tiene cinco puertas iguales y solo una lleva adelante: la tercera a
# la izquierda (el cuarto de la TV y los libros). Está cerrada hasta seguir un camino.
#
# - Camino del Compañero: donde estuvo el cuadro (cuadro_movil.gd), la pintura
#   blanca se descascara y deja ver un pedazo del papel tapiz con parte de un
#   dibujo. Después de cuatro cambios, los cuatro pedazos juntos forman el plano
#   del piso 2, con una marca en la puerta correcta: entonces esa puerta queda sin
#   llave y la persona la abre con E.
#   Cada pedazo se puede mirar con E: se abre el plano con todo lo juntado. El
#   Compañero aparece en el vidrio del cuadro y mira hacia donde quedó el último
#   pedazo; en el chat, la ayuda por niveles empieza con "Mira lo que hay debajo."
# - Camino de las voces que ayudan: "No hace falta salir de aquí. Sigue la línea
#   del piso." Una línea azul da una vuelta larga por el pasillo y el rellano y
#   termina en la puerta correcta: al llegar al final, queda sin llave. Desde que
#   se empieza a seguirla, la pared queda blanca: no aparecen más pedazos.
# - Camino de las voces que confunden: "Sigue la línea roja." La línea roja da la
#   vuelta y regresa al comienzo; al llegar, el cuadro ya cambió de lugar otra vez.
#   Se puede volver a intentar.
#
# Las voces suenan la primera vez que se entra al pasillo en el Acto II.
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const Cuadro := preload("res://scripts/cuadro_movil.gd")

const PUZLE := "cuadro"
const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
const PEDAZOS := 4
const CERCA := 0.6                 # metros: qué tan cerca hay que pasar de cada punto de la línea
const SEGUNDOS_ENTRE_VOCES := 4.0
const SIGUIENDO_LA_AZUL := 3      # desde qué punto de la línea azul cuenta que la está siguiendo
# las líneas del piso: los puntos por los que pasan, en orden
const LINEA_AZUL := [
	Vector2(7.3, 6.3), Vector2(6.55, 6.3), Vector2(6.55, 0.8), Vector2(7.2, 0.8), Vector2(7.2, 5.6),
	Vector2(10.2, 5.6), Vector2(10.2, 7.6), Vector2(6.55, 7.6), Vector2(6.55, 10.5), Vector2(6.25, 10.5),
]
const LINEA_ROJA := [
	Vector2(7.3, 6.7), Vector2(6.95, 6.7), Vector2(6.95, 11.5), Vector2(7.25, 11.5), Vector2(7.25, 7.0),
	Vector2(7.3, 6.7),
]
const AZUL := Color(0.25, 0.45, 0.8)
const ROJO := Color(0.78, 0.22, 0.2)
# el plano del piso 2 que se arma con los pedazos (como en blender_apartamento.py)
const CUARTOS := [
	Rect2(0.0, 0.0, 6.0, 5.0), Rect2(0.0, 5.0, 3.0, 4.0), Rect2(6.0, 0.0, 1.5, 12.0), Rect2(3.0, 5.0, 3.0, 4.0),
	Rect2(0.0, 9.0, 6.0, 3.0), Rect2(7.5, 0.0, 6.5, 5.0), Rect2(7.5, 5.0, 3.0, 3.0), Rect2(7.5, 8.0, 6.5, 4.0),
]
const PUERTA_CORRECTA := Vector2(6.0, 10.5)   # la tercera a la izquierda
const PIXELES_POR_METRO := 32
const MARGEN := 32
# en qué orden aparecen los cuartos del plano (la marca de la puerta, al final)
const ORDEN_DE_PEDAZOS := [Vector2i(1, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 0)]

@export var cuadro: NodePath
@export var puerta: NodePath
@export var companero: NodePath

var pedazos := 0
var pared_blanca := false          # siguió la línea azul: no aparecen más pedazos
var plano: Image
var lineas := {}                   # "azul"/"roja" -> Node3D

var _avance := {"azul": 0, "roja": 0}
var _voces_dichas := false
var _ultimo_pedazo := -1           # el lugar donde quedó el último pedazo
var _visor: CanvasLayer
var _visor_imagen: TextureRect
var _visor_texto: Label
var visor_abierto := false


func _ready() -> void:
	add_to_group("puzle_4")
	plano = dibujar_plano()
	_crear_visor()
	lineas.azul = _pintar_linea("linea_azul", LINEA_AZUL, AZUL, 0.0)
	lineas.roja = _pintar_linea("linea_roja", LINEA_ROJA, ROJO, 0.001)
	_cuadro().cambio_de_lugar.connect(_al_cambiar_el_cuadro)
	_estado().acto_cambio.connect(_al_cambiar_de_acto)


func esta_resuelto() -> bool:
	return _estado().puzle_esta_resuelto(PUZLE)


func _activo() -> bool:
	return _estado().acto == 2 and not esta_resuelto()


func _al_cambiar_de_acto(numero: int) -> void:
	if numero == 2 and not esta_resuelto():
		_actualizar_gesto()


# El Compañero, en el vidrio del cuadro, mira hacia donde quedó el último pedazo
# (a un lado o al otro de la imagen). Si todavía no hay pedazos, o el pedazo está
# en la pared de enfrente, mira hacia abajo: a la pared, debajo del cuadro.
func _actualizar_gesto() -> void:
	var vidrio: Node3D = _cuadro().vidrio
	if not _activo():
		_companero().quitar_gesto(vidrio)
		return
	_companero().poner_gesto(vidrio, gesto_hacia_el_pedazo())


func gesto_hacia_el_pedazo() -> String:
	if _ultimo_pedazo < 0:
		return "mirar_abajo"
	var cuadro_en: Transform3D = Cuadro.transform_de(_cuadro().lugar)
	var hacia: Vector3 = Cuadro.transform_de(_ultimo_pedazo).origin - cuadro_en.origin
	var de_lado := hacia.normalized().dot(cuadro_en.basis.x)
	if absf(de_lado) < 0.5:
		return "mirar_abajo"
	return "mirar_derecha" if de_lado > 0.0 else "mirar_izquierda"


func _physics_process(_delta: float) -> void:
	if not _activo():
		return
	if not _voces_dichas and _cuadro().persona_en_el_pasillo():
		_voces_dichas = true
		_decir("a2_linea_piso")
		get_tree().create_timer(SEGUNDOS_ENTRE_VOCES).timeout.connect(_voz_de_la_linea_roja)
	var donde := _persona_en_plano()
	_seguir("azul", LINEA_AZUL, donde)
	_seguir("roja", LINEA_ROJA, donde)


func _voz_de_la_linea_roja() -> void:
	if _activo():
		_decir("a2_linea_roja")


# Avanza en una línea si la persona pasa cerca del próximo punto.
func _seguir(color: String, puntos: Array, donde: Vector2) -> void:
	var siguiente: int = _avance[color]
	if siguiente >= puntos.size() or donde.distance_to(puntos[siguiente]) > CERCA:
		return
	_avance[color] = siguiente + 1
	# ya la está siguiendo (bajó por el pasillo): desde ahora la pared queda blanca
	if color == "azul" and _avance[color] >= SIGUIENDO_LA_AZUL:
		pared_blanca = true
	if _avance[color] < puntos.size():
		return
	_avance[color] = 0
	_registrar("linea_seguida", {"color": color})
	if color == "azul":
		_resolver(_estado().VOCES_AYUDAN)
	else:
		# volvió al comienzo: el cuadro ya cambió de lugar otra vez
		_estado().resolver_puzle(PUZLE, _estado().VOCES_CONFUNDEN)
		_cuadro().cambiar()


func avance(color: String) -> int:
	return _avance[color]


# ------------------------------------------------------------------
# el camino del Compañero: los pedazos del plano
# ------------------------------------------------------------------

func _al_cambiar_el_cuadro(_lugar: int, anterior: int) -> void:
	if not _activo() or pared_blanca or pedazos >= PEDAZOS:
		_actualizar_gesto()
		return
	_pintar_pedazo(anterior, pedazos)
	pedazos += 1
	_ultimo_pedazo = anterior
	_actualizar_gesto()
	_registrar("pedazo_del_plano", {"numero": pedazos})
	if pedazos == PEDAZOS:
		_resolver(_estado().COMPANERO)


func _resolver(camino: String) -> void:
	if esta_resuelto():
		return
	_estado().resolver_puzle(PUZLE, camino)
	_companero().quitar_gesto(_cuadro().vidrio)
	# la puerta queda sin llave: la abre la persona con E, sabiendo cuál era
	get_node(puerta).desbloquear(false)
	if camino == _estado().VOCES_AYUDAN:
		_decir("aqui_estas_bien")


# El plano del piso 2, dibujado como en un papel tapiz viejo, con la marca roja
# en la tercera puerta a la izquierda.
static func dibujar_plano() -> Image:
	var ancho := 14 * PIXELES_POR_METRO + MARGEN * 2
	var alto := 12 * PIXELES_POR_METRO + MARGEN * 2
	var imagen := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0.86, 0.8, 0.66))
	for y in range(8, alto, 24):   # flores tenues del papel tapiz
		for x in range(8 + (floori(y / 24.0) % 2) * 12, ancho, 24):
			imagen.fill_rect(Rect2i(x, y, 4, 4), Color(0.8, 0.68, 0.6))
	var linea := Color(0.3, 0.22, 0.16)
	for cuarto: Rect2 in CUARTOS:
		var r := _a_pixeles(cuarto)
		for borde in [Rect2i(r.position.x, r.position.y, r.size.x, 3), Rect2i(r.position.x, r.end.y - 3, r.size.x, 3),
				Rect2i(r.position.x, r.position.y, 3, r.size.y), Rect2i(r.end.x - 3, r.position.y, 3, r.size.y)]:
			imagen.fill_rect(borde, linea)
	# la marca: una cruz roja gruesa sobre la puerta correcta
	var centro := _a_pixel(PUERTA_CORRECTA)
	var rojo := Color(0.75, 0.15, 0.12)
	for i in range(-14, 15):
		imagen.fill_rect(Rect2i(centro.x + i - 2, centro.y + i - 2, 5, 5), rojo)
		imagen.fill_rect(Rect2i(centro.x + i - 2, centro.y - i - 2, 5, 5), rojo)
	return imagen


static func _a_pixel(en_plano: Vector2) -> Vector2i:
	return Vector2i(MARGEN + int(en_plano.x * PIXELES_POR_METRO), MARGEN + int((12.0 - en_plano.y) * PIXELES_POR_METRO))


static func _a_pixeles(cuarto: Rect2) -> Rect2i:
	var arriba_izquierda := _a_pixel(Vector2(cuarto.position.x, cuarto.end.y))
	return Rect2i(arriba_izquierda, Vector2i(int(cuarto.size.x * PIXELES_POR_METRO), int(cuarto.size.y * PIXELES_POR_METRO)))


# Un pedazo del plano (una cuarta parte), con el borde de la pintura descascarada.
func imagen_del_pedazo(numero: int) -> Image:
	var celda: Vector2i = ORDEN_DE_PEDAZOS[numero]
	var tamano := Vector2i(floori(plano.get_width() / 2.0), floori(plano.get_height() / 2.0))
	var pedazo := plano.get_region(Rect2i(celda * tamano, tamano))
	for y in tamano.y:
		for x in tamano.x:
			var borde := mini(mini(x, tamano.x - 1 - x), mini(y, tamano.y - 1 - y))
			var irregular := 10.0 + 8.0 * sin(x * 0.21 + y * 0.13) + 5.0 * sin(x * 0.07 - y * 0.29)
			if borde < irregular:
				pedazo.set_pixel(x, y, Color(0, 0, 0, 0))
	return pedazo


# El pedazo en la pared, donde estuvo el cuadro. Se mira con E: se abre el plano
# con todo lo que se juntó.
func _pintar_pedazo(lugar: int, numero: int) -> void:
	var pedazo := StaticBody3D.new()
	pedazo.name = "pedazo_%d" % (numero + 1)
	pedazo.set_script(load("res://scripts/interactuable.gd"))
	pedazo.texto_pista = "[E] Mirar el pedazo"
	pedazo.transform = Cuadro.transform_de(lugar)
	pedazo.position += pedazo.transform.basis.z * -0.004   # pegado a la pared, detrás de donde estaba el cuadro
	add_child(pedazo)
	pedazo.presionado.connect(abrir_visor)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.86, 0.64, 0.02)
	pedazo.add_child(forma)
	var malla := MeshInstance3D.new()
	malla.mesh = QuadMesh.new()
	malla.mesh.size = Vector2(0.86, 0.64)
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(imagen_del_pedazo(numero))
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5
	material.roughness = 0.95
	malla.mesh.material = material
	pedazo.add_child(malla)


# ------------------------------------------------------------------
# el plano juntado: se abre al mirar un pedazo con E
# ------------------------------------------------------------------

# El plano con los pedazos encontrados; lo que falta se ve como pintura blanca.
func imagen_juntada() -> Image:
	var imagen := Image.create(plano.get_width(), plano.get_height(), false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0.95, 0.95, 0.94))
	var tamano := Vector2i(floori(plano.get_width() / 2.0), floori(plano.get_height() / 2.0))
	for numero in pedazos:
		var celda: Vector2i = ORDEN_DE_PEDAZOS[numero]
		imagen.blit_rect(plano, Rect2i(celda * tamano, tamano), celda * tamano)
	return imagen


func abrir_visor() -> void:
	if visor_abierto:
		return
	visor_abierto = true
	_visor_imagen.texture = ImageTexture.create_from_image(imagen_juntada())
	_visor_texto.text = "Pedazos: %d de %d" % [pedazos, PEDAZOS]
	_visor.visible = true
	_jugador_bloqueado(true)
	_registrar("plano_mirado", {"pedazos": pedazos})


func cerrar_visor() -> void:
	if not visor_abierto:
		return
	visor_abierto = false
	_visor.visible = false
	_jugador_bloqueado(false)


func _input(event: InputEvent) -> void:
	if not visor_abierto:
		return
	var cierra: bool = event.is_action_pressed("interact") or event.is_action_pressed("quit") \
			or (event is InputEventMouseButton and event.pressed)
	if cierra:
		cerrar_visor()
		get_viewport().set_input_as_handled()


func _crear_visor() -> void:
	_visor = CanvasLayer.new()
	_visor.layer = 8
	_visor.visible = false
	add_child(_visor)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.6)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_visor.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_visor.add_child(centro)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 10)
	centro.add_child(columna)
	_visor_imagen = TextureRect.new()
	_visor_imagen.custom_minimum_size = Vector2(512, 448)
	_visor_imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_visor_imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	columna.add_child(_visor_imagen)
	_visor_texto = Label.new()
	_visor_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(_visor_texto)
	var ayuda := Label.new()
	ayuda.text = "E, Esc o clic: cerrar"
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_font_size_override("font_size", 13)
	ayuda.modulate = Color(1, 1, 1, 0.7)
	columna.add_child(ayuda)


func _jugador_bloqueado(si: bool) -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador:
		jugador.bloqueado = si


# ------------------------------------------------------------------
# lo que se ve: las líneas del piso
# ------------------------------------------------------------------

func _pintar_linea(nombre: String, puntos: Array, color: Color, alto_extra: float) -> Node3D:
	var nodo := Node3D.new()
	nodo.name = nombre
	add_child(nodo)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.5
	for i in puntos.size() - 1:
		var desde: Vector2 = puntos[i]
		var hasta: Vector2 = puntos[i + 1]
		var tramo := MeshInstance3D.new()
		tramo.mesh = BoxMesh.new()
		tramo.mesh.size = Vector3(desde.distance_to(hasta) + 0.08, 0.004, 0.08)
		tramo.mesh.material = material
		var medio := (desde + hasta) / 2.0
		tramo.position = Vector3(medio.x - CENTRO.x, ALTO_PISO + 0.004 + alto_extra, CENTRO.y - medio.y)
		tramo.rotation.y = atan2(hasta.y - desde.y, hasta.x - desde.x)
		nodo.add_child(tramo)
	return nodo


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _persona_en_plano() -> Vector2:
	var jugador: Node3D = get_tree().get_first_node_in_group("jugador")
	if jugador == null or jugador.global_position.y < ALTO_PISO - 0.5:
		return Vector2(-100, -100)
	return Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)


func _decir(id: String) -> void:
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir(id)


func _cuadro() -> Node3D:
	return get_node(cuadro)


func _companero() -> Node:
	return get_node(companero)


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
