extends Node3D

# La capa real (tarea 1.9): el apartamento como de verdad está, con semanas de
# abandono encima. Debajo del hospital blanco aparecen humedad, papel tapiz,
# polvo, platos acumulados en la cocina y cartas sin abrir en la entrada.
#
# Cuánto se ve (0 a 1) se publica en la variable global de shaders "capa_real"
# (la usa apartamento.gdshader en paredes, piso y techo):
# - Acto I: nada. Solo el hospital.
# - Acto II: empieza leve y crece un poco con la lucidez ganada en el acto.
# - Acto III: queda a la mitad; el puzle de las dos capas la moverá con forzar().
# - Con la niebla de las voces se esconde (todo más blanco); en el recuerdo no se ve.
# Los cambios son suaves.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const CENTRO := Vector2(7.0, 6.0)
const SUAVIDAD := 1.0
const CAPA_INICIO_ACTO_2 := 0.25
const CAPA_FIN_ACTO_2 := 0.5
const CAPA_ACTO_3 := 0.5
const MATERIALES := {"gris_pared": 0, "gris_piso": 1, "gris_techo": 2}
# los platos y las cartas se ven del todo con esta capa
const OBJETOS_DEL_TODO := 0.2
const CARTAS := 8

@export var apartamento: NodePath

var capa := 0.0
var objetos: Array[Node3D] = []   # platos y cartas
var _forzada := -1.0
var _materiales_objetos: Array = []


func _ready() -> void:
	add_to_group("capa_real")
	_poner_materiales()
	_platos()
	_cartas()
	aplicar_ya()


func _process(delta: float) -> void:
	capa = lerpf(capa, capa_buscada(), 1.0 - exp(-delta * SUAVIDAD))
	_aplicar()


# Para el puzle de las dos capas (Acto III): fija cuánto se ve. soltar() lo devuelve.
func forzar(valor: float) -> void:
	_forzada = clampf(valor, 0.0, 1.0)


func soltar() -> void:
	_forzada = -1.0


func aplicar_ya() -> void:
	capa = capa_buscada()
	_aplicar()


func capa_buscada() -> float:
	if _forzada >= 0.0:
		return _forzada
	var recuerdo := get_tree().get_first_node_in_group("recuerdo")
	var estado := get_node_or_null("/root/GameState")
	if estado == null or (recuerdo and recuerdo.activo):
		return 0.0
	var valor := 0.0
	match estado.acto:
		2:
			var progreso := clampf((estado.lucidez - 30.0) / 30.0, 0.0, 1.0)
			valor = lerpf(CAPA_INICIO_ACTO_2, CAPA_FIN_ACTO_2, progreso)
		3:
			valor = CAPA_ACTO_3
	return valor * (1.0 - 0.8 * estado.intensidad_niebla())


# Qué tanto se ven los platos y las cartas (0 a 1).
func objetos_visibles() -> float:
	return smoothstep(0.02, OBJETOS_DEL_TODO, capa)


func _aplicar() -> void:
	RenderingServer.global_shader_parameter_set("capa_real", capa)
	var alfa := objetos_visibles()
	for objeto in objetos:
		objeto.visible = alfa > 0.01
	for material: StandardMaterial3D in _materiales_objetos:
		material.albedo_color.a = alfa


# Cambia los materiales grises del greybox por apartamento.gdshader, con el mismo color.
func _poner_materiales() -> void:
	var raiz := get_node_or_null(apartamento)
	if raiz == null:
		return
	var hechos := {}
	for malla: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var original: Material = malla.mesh.surface_get_material(i)
			if original == null or not MATERIALES.has(original.resource_name):
				continue
			if not hechos.has(original.resource_name):
				var nuevo := ShaderMaterial.new()
				nuevo.shader = load("res://scripts/apartamento.gdshader")
				nuevo.set_shader_parameter("tipo", MATERIALES[original.resource_name])
				if original is BaseMaterial3D:
					nuevo.set_shader_parameter("color_base", original.albedo_color)
				hechos[original.resource_name] = nuevo
			malla.set_surface_override_material(i, hechos[original.resource_name])


# Platos acumulados en la mesa de la cocina (la "mesa de curaciones" del hospital).
# Del lado izquierdo, para no tapar el recibo.
func _platos() -> void:
	var platos := Node3D.new()
	platos.name = "platos"
	# en el centro de la mesa (1,2 x 0,8 m); todo queda en la mitad oeste, lejos del borde
	platos.position = _en_plano(11.5, 2.5, 0.76)
	add_child(platos)
	objetos.append(platos)
	var blanco := Color(0.88, 0.86, 0.8)
	var pilas := [Vector3(-0.38, 0, -0.18), Vector3(-0.12, 0, -0.2), Vector3(-0.35, 0, 0.15)]
	for p in pilas.size():
		var cuantos: int = 4 + p * 2
		for i in cuantos:
			_cilindro(platos, 0.11, 0.08, 0.016, pilas[p] + Vector3(0.004 * (i % 2), 0.008 + i * 0.018, 0), blanco)
		# restos de comida seca en el de arriba
		_cilindro(platos, 0.06, 0.06, 0.003, pilas[p] + Vector3(0.02, 0.018 * cuantos - 0.0005, 0.01), Color(0.45, 0.35, 0.22))
	for taza in [Vector3(0.05, 0.045, -0.22), Vector3(-0.2, 0.045, 0.0)]:
		_cilindro(platos, 0.04, 0.035, 0.09, taza, Color(0.7, 0.68, 0.62))
	var olla := _cilindro(platos, 0.13, 0.12, 0.14, Vector3(-0.08, 0.07, 0.2), Color(0.42, 0.43, 0.45))
	olla.name = "olla"


# Cartas sin abrir en el piso, debajo de la puerta de entrada (las del Acto III).
func _cartas() -> void:
	var cartas := Node3D.new()
	cartas.name = "cartas"
	cartas.position = _en_plano(6.75, 0.5, 0.0)
	add_child(cartas)
	objetos.append(cartas)
	var azar := RandomNumberGenerator.new()
	azar.seed = 1203   # siempre en el mismo lugar
	for i in CARTAS:
		var carta := Node3D.new()
		carta.name = "carta_%d" % (i + 1)
		carta.position = Vector3(azar.randf_range(-0.4, 0.4), 0.002 + i * 0.003, azar.randf_range(-0.35, 0.25))
		carta.rotation.y = azar.randf_range(-0.8, 0.8)
		cartas.add_child(carta)
		_caja(carta, Vector3(0.16, 0.003, 0.11), Vector3.ZERO, Color(0.9, 0.87, 0.78))
		_caja(carta, Vector3(0.025, 0.001, 0.02), Vector3(0.055, 0.002, -0.03), Color(0.45, 0.25, 0.25))   # el sello
		_caja(carta, Vector3(0.07, 0.001, 0.005), Vector3(-0.01, 0.002, 0.01), Color(0.35, 0.35, 0.4))      # la dirección


func _en_plano(x: float, y: float, alto: float) -> Vector3:
	return Vector3(x - CENTRO.x, alto, CENTRO.y - y)


func _caja(padre: Node3D, tamano: Vector3, en: Vector3, color: Color) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = tamano
	return _poner(padre, malla, en, color)


func _cilindro(padre: Node3D, arriba: float, abajo: float, alto: float, en: Vector3, color: Color) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = CylinderMesh.new()
	malla.mesh.top_radius = arriba
	malla.mesh.bottom_radius = abajo
	malla.mesh.height = alto
	return _poner(padre, malla, en, color)


func _poner(padre: Node3D, malla: MeshInstance3D, en: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malla.mesh.material = material
	malla.position = en
	_materiales_objetos.append(material)
	padre.add_child(malla)
	return malla
