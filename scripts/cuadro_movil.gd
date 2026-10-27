extends Node3D

# El cuadro que cambia de lugar entre visitas (tarea 3.1), en el pasillo del piso 2.
# Desde el Acto II, cada vez que la persona sale del pasillo y vuelve a entrar,
# el cuadro está en otra pared. Nunca se mueve mientras se está en el pasillo.
# Es el cuadro del puzle 4 (tarea 3.8): ahí se agregan lo que hay debajo de la
# pintura y la pista del Compañero en su vidrio.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

signal cambio_de_lugar(lugar: int)

const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
const ALTO_CUADRO := 1.5   # el centro del cuadro, sobre el piso 2
# el pasillo alto en el plano (x de 6 a 7,5; y de 0 a 12)
const PASILLO := Rect2(6.0, 0.0, 1.5, 12.0)
# los lugares: (x, y) sobre una pared, sin puertas, y hacia dónde mira (grados)
const LUGARES := [
	[Vector2(6.07, 4.4), 90.0],    # pared oeste, mira al este
	[Vector2(7.43, 4.0), -90.0],   # pared este, mira al oeste
	[Vector2(6.07, 8.8), 90.0],
	[Vector2(7.43, 8.6), -90.0],
	[Vector2(6.07, 1.2), 90.0],
]

var lugar := 0
var visitas := 0
var cuadro: Node3D

var _dentro := false


func _ready() -> void:
	add_to_group("cuadro_movil")
	cuadro = _crear_cuadro()
	_poner_en(0)


func _physics_process(_delta: float) -> void:
	var dentro := persona_en_el_pasillo()
	if dentro and not _dentro:
		visitas += 1
	elif _dentro and not dentro and _se_mueve():
		# salió del pasillo: cuando vuelva, el cuadro estará en otra pared
		_poner_en((lugar + 1 + randi() % (LUGARES.size() - 1)) % LUGARES.size())
		cambio_de_lugar.emit(lugar)
		_registrar("cuadro_cambia", {"lugar": lugar, "visitas": visitas})
	_dentro = dentro


func persona_en_el_pasillo() -> bool:
	var jugador: Node3D = get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		return false
	var p := jugador.global_position
	var en_plano := Vector2(p.x + CENTRO.x, CENTRO.y - p.z)
	return p.y > ALTO_PISO - 0.5 and PASILLO.has_point(en_plano)


func _se_mueve() -> bool:
	var estado := get_node_or_null("/root/GameState")
	return estado != null and estado.acto >= 2


func _poner_en(numero: int) -> void:
	lugar = numero
	var datos: Array = LUGARES[numero]
	cuadro.position = Vector3(datos[0].x - CENTRO.x, ALTO_PISO + ALTO_CUADRO, CENTRO.y - datos[0].y)
	cuadro.rotation_degrees.y = datos[1]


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
	_caja(nodo, Vector3(0.9, 0.65, 0.03), Vector3.ZERO, Color(0.82, 0.8, 0.76))                 # marco
	_caja(nodo, Vector3(0.8, 0.28, 0.01), Vector3(0, 0.13, 0.017), Color(0.66, 0.8, 0.88))       # cielo
	_caja(nodo, Vector3(0.8, 0.12, 0.01), Vector3(0, -0.07, 0.017), Color(0.42, 0.6, 0.72))      # mar
	_caja(nodo, Vector3(0.8, 0.15, 0.01), Vector3(0, -0.2, 0.017), Color(0.62, 0.66, 0.5))       # loma
	var sol := _caja(nodo, Vector3(0.07, 0.07, 0.01), Vector3(0.24, 0.17, 0.019), Color(0.98, 0.92, 0.7))
	sol.rotation.z = PI / 4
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
