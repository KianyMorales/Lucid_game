extends Node3D

# El cuadro que cambia de lugar (tareas 3.1 y 3.8), en el piso 2.
# Empieza en el pasillo. Desde el Acto II, cuando la persona lo encuentra, el
# cuadro se esconde en otro cuarto del piso 2: el ático, el baño con bañera, el
# cuarto vacío o el de huéspedes. Primero va a cuartos donde todavía no estuvo.
# Donde estuvo, el puzle 4 pinta un pedazo del plano (puzle_4.gd).
# - En un cuarto: apenas la persona entra, el cuadro se ve un momento y se
#   desvanece; el pedazo queda ahí mismo, para tomarlo sin salir.
# - En el pasillo (donde empieza, con el Compañero en el vidrio y las voces): se
#   va cuando la persona sale del pasillo.
# Si la persona sale del cuarto antes de que se desvanezca, se va igual. El
# puzle también lo mueve con cambiar() (la línea roja). Tiene vidrio: el
# Compañero puede aparecer en él.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

signal cambio_de_lugar(lugar: int, anterior: int)

const Superficie := preload("res://scripts/superficie.gd")
const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
const ALTO_CUADRO := 1.5   # el centro del cuadro, sobre el piso 2
const TAMANO := Vector2(0.9, 0.65)
const SEGUNDOS_A_LA_VISTA := 1.0    # en un cuarto: cuánto se ve antes de irse
const SEGUNDOS_DESVANECER := 0.7
# los cuartos del piso 2 donde puede estar (en el plano: x, y, ancho, alto)
const CUARTOS := {
	"pasillo_alto": [Rect2(6.0, 0.0, 1.5, 12.0)],
	"atico": [Rect2(0.0, 0.0, 6.0, 5.0), Rect2(0.0, 5.0, 3.0, 4.0)],
	"bano_banera": [Rect2(3.0, 5.0, 3.0, 4.0)],
	"cuarto_vacio": [Rect2(7.5, 0.0, 6.5, 5.0)],
	"huespedes": [Rect2(7.5, 8.0, 6.5, 4.0)],
}
# los lugares: cuarto, (x, y) sobre una pared sin puertas ni ventanas, y hacia dónde mira (grados)
const LUGARES := [
	["pasillo_alto", Vector2(6.07, 4.4), 90.0],    # pared oeste del pasillo, mira al este
	["atico", Vector2(4.5, 4.93), 0.0],            # pared norte del ático, mira al sur
	["bano_banera", Vector2(4.5, 8.93), 0.0],      # pared norte del baño con bañera
	["cuarto_vacio", Vector2(11.0, 4.93), 0.0],    # pared norte del cuarto vacío
	["huespedes", Vector2(11.0, 8.07), 180.0],     # pared sur del cuarto de huéspedes, mira al norte
]

var lugar := 0
var visitas := 0                   # cuántas veces la persona lo encontró
var visitados: Array[int] = [0]
var cuadro: Node3D
var vidrio: Node3D

var _encontrado := false
var _a_la_vista := -1.0              # segundos que faltan para que se desvanezca (-1: no se va)
var _desvanecer: Tween


func _ready() -> void:
	add_to_group("cuadro_movil")
	cuadro = _crear_cuadro()
	_poner_en(0)


func _physics_process(delta: float) -> void:
	var donde := cuarto_de_la_persona()
	var suyo: String = LUGARES[lugar][0]
	if donde == suyo:
		if not _encontrado:
			_encontrado = true
			visitas += 1
			# en un cuarto se va enseguida (en el pasillo, al salir)
			if lugar != 0 and _se_mueve():
				_a_la_vista = SEGUNDOS_A_LA_VISTA
		elif _a_la_vista > 0.0:
			_a_la_vista -= delta
			if _a_la_vista <= 0.0:
				_irse()
	elif _encontrado:
		# salió del cuarto (o del pasillo) sin que se fuera: se esconde ahora
		_encontrado = false
		if _se_mueve():
			cambiar()


# Se desvanece y después se esconde en otro cuarto.
func _irse() -> void:
	_a_la_vista = -1.0
	_desvanecer = create_tween().set_parallel()
	for malla: GeometryInstance3D in cuadro.find_children("*", "GeometryInstance3D", true, false):
		_desvanecer.tween_property(malla, "transparency", 1.0, SEGUNDOS_DESVANECER)
	_desvanecer.chain().tween_callback(cambiar)


func esta_desvaneciendo() -> bool:
	return _desvanecer != null and _desvanecer.is_valid() and _desvanecer.is_running()


# Se esconde en otro cuarto: primero en uno donde todavía no estuvo.
func cambiar() -> void:
	if _desvanecer and _desvanecer.is_valid():
		_desvanecer.kill()
	_a_la_vista = -1.0
	for malla: GeometryInstance3D in cuadro.find_children("*", "GeometryInstance3D", true, false):
		malla.transparency = 0.0
	var anterior := lugar
	var libres: Array = range(1, LUGARES.size()).filter(func(i): return not i in visitados)
	if libres.is_empty():
		libres = range(1, LUGARES.size()).filter(func(i): return i != lugar)
	_poner_en(libres[randi() % libres.size()])
	_encontrado = false
	if not lugar in visitados:
		visitados.append(lugar)
	cambio_de_lugar.emit(lugar, anterior)
	_registrar("cuadro_cambia", {"cuarto": LUGARES[lugar][0], "visitas": visitas})


# En qué cuarto del piso 2 está la persona ("" si en ninguno de estos).
func cuarto_de_la_persona() -> String:
	var jugador: Node3D = get_tree().get_first_node_in_group("jugador")
	if jugador == null or jugador.global_position.y < ALTO_PISO - 0.5:
		return ""
	var en_plano := Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)
	for cuarto: String in CUARTOS:
		for rect: Rect2 in CUARTOS[cuarto]:
			if rect.has_point(en_plano):
				return cuarto
	return ""


func persona_en_el_pasillo() -> bool:
	return cuarto_de_la_persona() == "pasillo_alto"


func cuarto() -> String:
	return LUGARES[lugar][0]


# Dónde está y dónde estuvo (lo guarda el puzle 4, para continuar la partida).
func datos_guardado() -> Dictionary:
	return {"lugar": lugar, "visitas": visitas, "visitados": visitados.duplicate()}


func poner_como_estaba(datos: Dictionary) -> void:
	var numero := int(datos.get("lugar", 0))
	if numero >= 0 and numero < LUGARES.size():
		_poner_en(numero)
	visitas = int(datos.get("visitas", 0))
	if datos.get("visitados") is Array:
		visitados.assign(datos.visitados.map(func(i): return int(i)))
	_encontrado = false


# Dónde queda un lugar en el mundo (lo usa el puzle 4 para pintar los pedazos).
static func transform_de(numero: int) -> Transform3D:
	var datos: Array = LUGARES[numero]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(datos[2])),
			Vector3(datos[1].x - CENTRO.x, ALTO_PISO + ALTO_CUADRO, CENTRO.y - datos[1].y))


func _se_mueve() -> bool:
	var estado := get_node_or_null("/root/GameState")
	return estado != null and estado.acto >= 2


func _poner_en(numero: int) -> void:
	lugar = numero
	cuadro.transform = transform_de(numero)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)


# Un cuadro de hospital: un paisaje tranquilo (mar, cielo y una loma), con marco
# claro y vidrio. Formas simples hasta la pasada de materiales.
func _crear_cuadro() -> Node3D:
	var nodo := Node3D.new()
	nodo.name = "cuadro"
	add_child(nodo)
	if not Modelos.poner(nodo, "cuadro_movil"):   # en 3D (objetos.glb); si no está, con cajas
		_caja(nodo, Vector3(TAMANO.x, TAMANO.y, 0.03), Vector3.ZERO, Color(0.82, 0.8, 0.76))           # marco
		_caja(nodo, Vector3(0.8, 0.28, 0.01), Vector3(0, 0.13, 0.017), Color(0.66, 0.8, 0.88))       # cielo
		_caja(nodo, Vector3(0.8, 0.12, 0.01), Vector3(0, -0.07, 0.017), Color(0.42, 0.6, 0.72))      # mar
		_caja(nodo, Vector3(0.8, 0.15, 0.01), Vector3(0, -0.2, 0.017), Color(0.62, 0.66, 0.5))       # loma
		var sol := _caja(nodo, Vector3(0.07, 0.07, 0.01), Vector3(0.24, 0.17, 0.019), Color(0.98, 0.92, 0.7))
		sol.rotation.z = PI / 4
	# el vidrio, donde puede aparecer el Compañero (puzle 4)
	vidrio = load("res://escenas/superficie.tscn").instantiate()
	vidrio.name = "vidrio_cuadro"
	vidrio.tipo = Superficie.Tipo.CUADRO
	vidrio.tamano = Vector2(0.8, 0.55)
	vidrio.position.z = 0.012
	nodo.add_child(vidrio)
	return nodo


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
