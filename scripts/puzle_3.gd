extends Node3D

# Puzle 3: los platos (tarea 3.7). En la cocina (la sala de curaciones), la puerta
# hacia la escalera de la otra planta tiene un candado de dos números.
#
# - Camino del Compañero: los 23 platos de la mesa (capa_real.gd), del más viejo
#   al más nuevo, son los días desde la última vez que el personaje salió. La
#   clave es 23. En las ventanas de la cocina el
#   Compañero mira hacia la mesa; en el chat: "Cuéntalos conmigo."
# - Camino de las voces que ayudan: "No mires eso. Hay otra salida." En el lavado
#   hay una rejilla de ventilación suelta junto al suelo: por el ducto se llega al
#   cuarto de la escalera. El camino es largo y oscuro, y el candado queda cerrado.
#   La misma rejilla, del otro lado, sirve para volver.
# - Camino de las voces que confunden: "Fue solo ayer. Pon cero uno." Con 01 el
#   candado no abre: "Ni eso te sale." Se puede volver a intentar.
#
# Las voces suenan la primera vez que se usa el candado en el Acto II.
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const PUZLE := "platos"
const CODIGO_COMPANERO := "23"
const CODIGO_CONFUNDEN := "01"
const CENTRO := Vector2(7.0, 6.0)
const SEGUNDOS_ANTES_DE_LA_VOZ := 1.5
const SEGUNDOS_ENTRE_VOCES := 4.0
const SEGUNDOS_EN_EL_DUCTO := 6.0     # largo y oscuro
# el candado, junto a la puerta (lado de la cocina), y las dos rejillas del ducto
const CANDADO := {"x": 11.9, "y": 4.93, "alto": 1.1, "mira": "S"}
const REJILLAS := {
	"lavado": {"x": 10.43, "y": 7.6, "mira": "O", "sale": Vector2(10.85, 7.55), "giro": -90.0},
	"escalera": {"x": 10.57, "y": 7.6, "mira": "E", "sale": Vector2(10.1, 7.55), "giro": 90.0},
}
# hacia dónde mira el Compañero en la cocina mientras el puzle no está resuelto
const GESTOS := {"ventana_cocina": "mirar_abajo", "ventana_cocina_este": "mirar_abajo"}

@export var puerta: NodePath
@export var companero: NodePath
@export var superficies: NodePath

var candado: StaticBody3D
var rejillas := {}
var en_el_ducto := false
# cuánto dura el ducto (las pruebas lo acortan)
var duracion_ducto := SEGUNDOS_EN_EL_DUCTO

var _voces_dichas := false
var _oscuro: ColorRect


func _ready() -> void:
	candado = StaticBody3D.new()
	candado.name = "candado"
	candado.set_script(load("res://scripts/teclado.gd"))
	candado.largo = 2
	candado.cartel_texto = "CANDADO"
	candado.texto_pista = "[E] Usar el candado"
	candado.transform = _en_pared(CANDADO.x, CANDADO.y, CANDADO.alto, CANDADO.mira)
	add_child(candado)
	candado.codigo_probado.connect(_al_probar)
	candado.abierto.connect(_al_abrir_candado)
	for lado in REJILLAS:
		rejillas[lado] = _crear_rejilla(lado)
	_crear_oscuridad()
	_estado().acto_cambio.connect(_al_cambiar_de_acto)
	add_to_group("restaurable")


# Al continuar una partida guardada (guardado.gd): en el Acto II, si todavía no
# estaba resuelto, el Compañero vuelve a mirar la mesa; si ya estaba abierto, el
# candado ya no se usa. La puerta la pone el guardado.
func restaurar() -> void:
	_al_cambiar_de_acto(_estado().acto)
	if esta_resuelto() and not get_node(puerta).con_llave:
		candado.texto_pista = ""


func esta_resuelto() -> bool:
	return _estado().puzle_esta_resuelto(PUZLE)


func _al_cambiar_de_acto(numero: int) -> void:
	if numero != 2 or esta_resuelto():
		return
	for nombre in GESTOS:
		_companero().poner_gesto(_superficie(nombre), GESTOS[nombre])


func _al_abrir_candado() -> void:
	if _voces_dichas or esta_resuelto() or _estado().acto != 2:
		return
	_voces_dichas = true
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_LA_VOZ).timeout
	_decir("a2_otra_salida")
	await get_tree().create_timer(SEGUNDOS_ENTRE_VOCES).timeout
	_decir("a2_fue_ayer")


func _al_probar(codigo: String) -> void:
	var camino := ""
	if codigo == CODIGO_COMPANERO:
		camino = _estado().COMPANERO
	elif codigo == CODIGO_CONFUNDEN:
		camino = _estado().VOCES_CONFUNDEN
	_registrar("codigo_probado", {"puzle": PUZLE, "correcto": codigo == CODIGO_COMPANERO})
	if camino == "" or _estado().acto != 2:
		candado.rechazar()
		return
	if camino == _estado().VOCES_CONFUNDEN:
		# no abre, pero cuenta como un intento siguiendo a las voces que confunden
		if not esta_resuelto():
			_estado().resolver_puzle(PUZLE, camino)
		candado.rechazar()
		_decir("a2_ni_eso")
		return
	candado.cerrar()
	candado.texto_pista = ""
	get_node(puerta).desbloquear(true)
	if esta_resuelto():
		return
	_estado().resolver_puzle(PUZLE, camino)
	_quitar_gestos()


# Entrar al ducto por una rejilla y salir por la otra: largo y oscuro.
func usar_ducto(desde: String) -> void:
	if en_el_ducto:
		return
	var jugador: CharacterBody3D = get_tree().get_first_node_in_group("jugador")
	en_el_ducto = true
	jugador.bloqueado = true
	_registrar("ducto", {"desde": desde})
	var tween := create_tween()
	tween.tween_property(_oscuro, "color:a", 1.0, 0.6)
	await tween.finished
	var otro: String = "escalera" if desde == "lavado" else "lavado"
	var sale: Vector2 = REJILLAS[desde].sale
	jugador.global_position = Vector3(sale.x - CENTRO.x, 0.05, CENTRO.y - sale.y)
	jugador.rotation_degrees.y = REJILLAS[desde].giro
	await get_tree().create_timer(duracion_ducto, false).timeout
	tween = create_tween()
	tween.tween_property(_oscuro, "color:a", 0.0, 1.2)
	await tween.finished
	jugador.bloqueado = false
	en_el_ducto = false
	if desde == "lavado" and not esta_resuelto() and _estado().acto == 2:
		# llegó a la escalera sin abrir el candado: siguió a las voces que ayudan
		_estado().resolver_puzle(PUZLE, _estado().VOCES_AYUDAN)
		_quitar_gestos()
		_decir("aqui_estas_bien")
	_registrar("ducto_salida", {"llega_a": otro})


func _quitar_gestos() -> void:
	for nombre in GESTOS:
		_companero().quitar_gesto(_superficie(nombre))


# ------------------------------------------------------------------
# lo que se ve: las rejillas y la oscuridad del ducto
# ------------------------------------------------------------------

func _crear_rejilla(lado: String) -> StaticBody3D:
	var datos: Dictionary = REJILLAS[lado]
	var rejilla := StaticBody3D.new()
	rejilla.name = "rejilla_" + lado
	rejilla.set_script(load("res://scripts/interactuable.gd"))
	rejilla.texto_pista = "[E] Mover la rejilla suelta"
	rejilla.transform = _en_pared(datos.x, datos.y, 0.17, datos.mira)
	add_child(rejilla)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.42, 0.26, 0.06)
	rejilla.add_child(forma)
	if not Modelos.poner(rejilla, "rejilla"):   # en 3D (objetos.glb); si no está, con cajas
		_caja(rejilla, Vector3(0.4, 0.24, 0.015), Vector3(0, 0, 0.008), Color(0.12, 0.12, 0.13))   # el hueco oscuro
		for i in 6:   # las tablillas
			_caja(rejilla, Vector3(0.38, 0.012, 0.02), Vector3(0, -0.095 + i * 0.038, 0.018), Color(0.72, 0.73, 0.74))
	rejilla.presionado.connect(usar_ducto.bind(lado))
	return rejilla


func _crear_oscuridad() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 9
	add_child(capa)
	_oscuro = ColorRect.new()
	_oscuro.color = Color(0, 0, 0, 0)
	_oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_oscuro)


func _caja(padre: Node3D, tamano: Vector3, en: Vector3, color: Color) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = tamano
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	malla.mesh.material = material
	malla.position = en
	padre.add_child(malla)
	return malla


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

static func _en_pared(x: float, y: float, alto: float, mira: String) -> Transform3D:
	var grados: float = {"S": 0.0, "N": 180.0, "E": 90.0, "O": -90.0}[mira]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(grados)), Vector3(x - CENTRO.x, alto, CENTRO.y - y))


func _decir(id: String) -> void:
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir(id)


func _estado() -> Node:
	return get_node("/root/GameState")


func _companero() -> Node:
	return get_node(companero)


func _superficie(nombre: String) -> Node3D:
	return get_node(superficies).get_node(nombre)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
