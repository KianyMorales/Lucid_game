extends Node3D

# La capa real (tarea 1.9): el apartamento como de verdad está, con semanas de
# abandono encima. Debajo del hospital blanco aparecen humedad, papel tapiz,
# polvo (también sobre los muebles, tarea 3.1), 23 platos acumulados en la cocina
# y cartas sin abrir en la entrada.
#
# Cuánto se ve (0 a 1) se publica en la variable global de shaders "capa_real"
# (la usa apartamento.gdshader en paredes, piso y techo):
# - Acto I: nada. Solo el hospital.
# - Acto II: empieza leve y crece un poco con la lucidez ganada en el acto.
# - Acto III (tarea 4.1): la superposición total. Sube y baja sola, despacio,
#   alrededor de la mitad (más o menos de 0,15 a 0,85): a veces domina el hospital
#   blanco y a veces el apartamento. Son dos vaivenes de distinto largo, así no se
#   repite igual, y nunca cambia de golpe. Con "Reducir parpadeos", más lento y
#   más chico. Además la mezcla con ruido ("capa_mezcla") hace que unas zonas
#   muestren más el apartamento que otras, y esas zonas se mueven. forzar() detiene
#   el vaivén y la mezcla (el destello, el puzle de las dos capas); soltar() los devuelve.
# - Con la niebla de las voces se esconde (todo más blanco); en el recuerdo no se ve.
# Los cambios son suaves.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const CENTRO := Vector2(7.0, 6.0)
const SUAVIDAD := 1.0
const CAPA_INICIO_ACTO_2 := 0.25
const CAPA_FIN_ACTO_2 := 0.5
const CAPA_ACTO_3 := 0.5
# el vaivén del Acto III: cuánto sube y baja, y el largo de sus dos vaivenes (segundos)
const VAIVEN := 0.35
const VAIVEN_SUAVE := 0.2               # con "Reducir parpadeos"
const PERIODOS := Vector2(11.0, 17.0)
const MAS_LENTO_SUAVE := 1.6
# la mezcla con ruido del Acto III (0 = la capa es pareja en todas partes)
const MEZCLA_ACTO_3 := 0.5
const MATERIALES := {"gris_pared": 0, "gris_piso": 1, "gris_techo": 2, "gris_escalera": 3}
# los platos y las cartas se ven del todo con esta capa
const OBJETOS_DEL_TODO := 0.2
const CARTAS := 8
const PLATOS := 23   # los días desde la última vez que salió (puzle 3)
# dónde se pone polvo encima (material_overlay): los muebles y objetos de estos nodos
const CON_POLVO := ["../acto_1_objetos", "../puzle_1", "../puzle_2", "../cuarto_tv", "../muebles"]

@export var apartamento: NodePath

var capa := 0.0
var objetos: Array[Node3D] = []   # platos y cartas
var _forzada := -1.0
var mezcla := 0.0
var _tiempo := 0.0
var _materiales_objetos: Array = []
var _modelos_objetos: Array[GeometryInstance3D] = []   # los platos y las cartas en 3D
var polvo: ShaderMaterial


func _ready() -> void:
	add_to_group("capa_real")
	_poner_materiales()
	_platos()
	_cartas()
	aplicar_ya()
	# los demás nodos ya armaron sus muebles: se les pone el polvo encima
	_poner_polvo.call_deferred()


func _process(delta: float) -> void:
	_tiempo += delta
	capa = lerpf(capa, capa_buscada(), 1.0 - exp(-delta * SUAVIDAD))
	mezcla = lerpf(mezcla, mezcla_buscada(), 1.0 - exp(-delta * SUAVIDAD))
	_aplicar()


# Para el puzle de las dos capas (Acto III): fija cuánto se ve. soltar() lo devuelve.
func forzar(valor: float) -> void:
	_forzada = clampf(valor, 0.0, 1.0)


func soltar() -> void:
	_forzada = -1.0


func aplicar_ya() -> void:
	capa = capa_buscada()
	mezcla = mezcla_buscada()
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
			valor = CAPA_ACTO_3 + vaiven(_tiempo)
	return valor * (1.0 - 0.8 * estado.intensidad_niebla())


# El vaivén del Acto III en ese momento (de -VAIVEN a +VAIVEN): dos ondas lentas.
func vaiven(t: float) -> float:
	var suave := _reducir_parpadeos()
	var alto := VAIVEN_SUAVE if suave else VAIVEN
	var periodos := PERIODOS * (MAS_LENTO_SUAVE if suave else 1.0)
	return alto * (0.6 * sin(TAU * t / periodos.x) + 0.4 * sin(TAU * t / periodos.y + 1.3))


# La mezcla con ruido: solo en el Acto III, y no mientras la capa está forzada.
func mezcla_buscada() -> float:
	var estado := get_node_or_null("/root/GameState")
	if _forzada >= 0.0 or estado == null or estado.acto != 3:
		return 0.0
	return MEZCLA_ACTO_3


func _reducir_parpadeos() -> bool:
	var ajustes := get_node_or_null("/root/Ajustes")
	return ajustes != null and ajustes.reducir_parpadeos


# Qué tanto se ven los platos y las cartas (0 a 1).
func objetos_visibles() -> float:
	return smoothstep(0.02, OBJETOS_DEL_TODO, capa)


func _aplicar() -> void:
	RenderingServer.global_shader_parameter_set("capa_real", capa)
	RenderingServer.global_shader_parameter_set("capa_mezcla", mezcla)
	var alfa := objetos_visibles()
	for objeto in objetos:
		objeto.visible = alfa > 0.01
	for material: StandardMaterial3D in _materiales_objetos:
		material.albedo_color.a = alfa
	for modelo in _modelos_objetos:
		modelo.transparency = 1.0 - alfa


# Polvo sobre los muebles y objetos (y los platos): una capa encima de su material.
func _poner_polvo() -> void:
	polvo = ShaderMaterial.new()
	polvo.shader = load("res://scripts/polvo.gdshader")
	var nodos: Array = CON_POLVO.map(func(ruta): return get_node_or_null(ruta))
	nodos.append(get_node("platos"))
	for nodo in nodos:
		if nodo == null:
			continue
		for malla: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
			malla.material_overlay = polvo


# Cambia los materiales grises del greybox por apartamento.gdshader: el hospital
# blanco (tarea 2.6) con la capa real encima.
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
				hechos[original.resource_name] = nuevo
			malla.set_surface_override_material(i, hechos[original.resource_name])


# Platos acumulados en la mesa de la cocina (la "mesa de curaciones" del hospital),
# tarea 3.1: 23 platos en filas, del más viejo (plato_01: seco, oscuro y con moho)
# al más nuevo (plato_23: casi limpio). Son los días desde la última vez que el
# personaje salió: el puzle 3 se resuelve contándolos. Del lado izquierdo de la
# mesa; la olla y las tazas, del otro lado.
func _platos() -> void:
	var platos := Node3D.new()
	platos.name = "platos"
	platos.position = _en_plano(11.5, 2.5, 0.76)   # el centro de la mesa (1,2 x 0,8 m)
	add_child(platos)
	objetos.append(platos)
	for i in PLATOS:
		var edad := 1.0 - float(i) / (PLATOS - 1)   # 1 = el más viejo, 0 = el más nuevo
		var plato := Node3D.new()
		plato.name = "plato_%02d" % (i + 1)
		plato.position = Vector3(-0.52 + (i % 5) * 0.13, 0.0, -0.32 + floori(i / 5.0) * 0.16)
		platos.add_child(plato)
		# la loza: los viejos, más amarillentos (el plato en 3D es hondo: los restos van más abajo)
		var loza := Color(0.9, 0.89, 0.85).lerp(Color(0.74, 0.7, 0.6), edad)
		var hondo := _modelo(plato, "plato", Vector3.ZERO, loza)
		if hondo == null:
			_cilindro(plato, 0.062, 0.045, 0.014, Vector3(0, 0.007, 0), loza)
		var fondo := 0.0065 if hondo else 0.0155
		# los restos: oscuros y secos en los viejos, apenas unas migas en los nuevos
		var resto := Color(0.72, 0.58, 0.42).lerp(Color(0.28, 0.2, 0.13), edad)
		var radio := lerpf(0.012, 0.042, minf(edad * 1.6, 1.0))
		_cilindro(plato, radio, radio, 0.003, Vector3(0.006, fondo, 0.004), resto)
		# moho verde en los más viejos
		if edad > 0.65:
			for k in 3:
				var giro := k * TAU / 3.0 + i
				_esfera(plato, 0.008 + 0.006 * edad, Vector3(cos(giro) * 0.02, fondo + 0.0015, sin(giro) * 0.02), Color(0.36, 0.46, 0.26))
	for taza in [Vector3(0.45, 0.045, 0.28), Vector3(0.15, 0.045, -0.3)]:
		if _modelo(platos, "taza_sucia", taza) == null:
			_cilindro(platos, 0.04, 0.035, 0.09, taza, Color(0.7, 0.68, 0.62))
	var olla := _modelo(platos, "olla", Vector3(0.42, 0.07, -0.18))
	if olla == null:
		olla = _cilindro(platos, 0.13, 0.12, 0.14, Vector3(0.42, 0.07, -0.18), Color(0.42, 0.43, 0.45))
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
		if _modelo(carta, "carta", Vector3.ZERO):
			continue
		_caja(carta, Vector3(0.16, 0.003, 0.11), Vector3.ZERO, Color(0.9, 0.87, 0.78))
		_caja(carta, Vector3(0.025, 0.001, 0.02), Vector3(0.055, 0.002, -0.03), Color(0.45, 0.25, 0.25))   # el sello
		_caja(carta, Vector3(0.07, 0.001, 0.005), Vector3(-0.01, 0.002, 0.01), Color(0.35, 0.35, 0.4))      # la dirección


# El modelo en 3D (objetos.glb); se desvanece con su propia transparencia (sin
# transparencia queda sólido, con sombra). Devuelve null si no está (entonces se
# arma con cajas).
func _modelo(padre: Node3D, nombre: String, en: Vector3, tono = null) -> MeshInstance3D:
	var modelo := Modelos.copia_con_tono(nombre, tono) if tono is Color else Modelos.copia(nombre)
	if modelo:
		modelo.position = en
		padre.add_child(modelo)
		_modelos_objetos.append(modelo)
	return modelo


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


func _esfera(padre: Node3D, radio: float, en: Vector3, color: Color) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = SphereMesh.new()
	malla.mesh.radius = radio
	malla.mesh.height = radio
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
