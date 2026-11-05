extends Node3D

# Los detalles del apartamento que aparecen poco a poco con la lucidez (tarea 1.6).
# Con poca lucidez el lugar es un hospital vacío; al subir, empiezan a notarse
# cosas de una casa de verdad: una manta, una lámpara, una alfombra y unas cortinas.
# (La taza vieja, la planta marchita y la foto de la sala están desde el principio:
# son de la historia; ver acto_1_objetos.gd.)
# Cada detalle tiene su "umbral": aparece despacio entre el umbral y el umbral + APARECE_EN.
# Mientras hay niebla se borran un poco (siguen a la claridad de lucidez_mundo.gd).
#
# Son solo decoración: no tienen choque ni se pueden mirar con E, para no
# confundirse con los puzles. Formas simples de greybox hasta la pasada de materiales.
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const CENTRO := Vector2(7.0, 6.0)
const APARECE_EN := 10.0   # puntos de lucidez que tarda en verse del todo

# nombre, umbral de lucidez, lugar en el plano (x, y), altura, giro (grados)
const DETALLES := [
	["manta", 5.0, Vector2(9.5, 11.45), 0.63, 0.0],       # sobre los pies de la cama
	["lampara", 12.0, Vector2(13.6, 8.45), 0.0, 0.0],     # en una esquina del dormitorio
	["alfombra", 20.0, Vector2(2.6, 2.6), 0.0, 10.0],     # en la sala
	["cortinas", 30.0, Vector2(13.9, 10.0), 0.0, 0.0],    # en la ventana del dormitorio
]

var detalles := {}   # nombre -> {nodo, umbral, materiales}


func _ready() -> void:
	for dato in DETALLES:
		var nodo := Node3D.new()
		nodo.name = dato[0]
		nodo.position = Vector3(dato[2].x - CENTRO.x, dato[3], CENTRO.y - dato[2].y)
		nodo.rotation_degrees.y = dato[4]
		add_child(nodo)
		var materiales: Array = []
		_formas(dato[0], nodo, materiales)
		detalles[dato[0]] = {"nodo": nodo, "umbral": dato[1], "materiales": materiales}
	_aplicar(_lucidez_que_se_ve())


func _process(_delta: float) -> void:
	_aplicar(_lucidez_que_se_ve())


# Qué tanto se ve un detalle: 0 = nada, 1 = del todo.
func cuanto_se_ve(nombre: String) -> float:
	return _visibilidad(detalles[nombre].umbral, _lucidez_que_se_ve())


func _visibilidad(umbral: float, lucidez: float) -> float:
	return smoothstep(umbral, umbral + APARECE_EN, lucidez)


func _aplicar(lucidez: float) -> void:
	for nombre in detalles:
		var detalle: Dictionary = detalles[nombre]
		var alfa := _visibilidad(detalle.umbral, lucidez)
		detalle.nodo.visible = alfa > 0.01
		for material: StandardMaterial3D in detalle.materiales:
			material.albedo_color.a = alfa
		if detalle.materiales.is_empty():   # el modelo en 3D (las cajas usan sus materiales)
			for modelo in detalle.nodo.get_children():
				if modelo is GeometryInstance3D:
					modelo.transparency = 1.0 - alfa


# La misma claridad suavizada que usa el resto del mundo (0 a 100).
func _lucidez_que_se_ve() -> float:
	var mundo := get_tree().get_first_node_in_group("lucidez_mundo")
	if mundo:
		return mundo.claridad * 100.0
	var estado := get_node_or_null("/root/GameState")
	return estado.lucidez_visible() if estado else 0.0


const MODELOS := {"manta": "manta_doblada", "lampara": "lampara_hogar", "alfombra": "alfombra_hogar",
		"cortinas": "cortinas_hogar"}   # en 3D (objetos.glb); si no están, con cajas


func _formas(nombre: String, nodo: Node3D, materiales: Array) -> void:
	var modelo := Modelos.copia(MODELOS[nombre])
	if modelo:   # se desvanece con su propia transparencia (ver _aplicar)
		nodo.add_child(modelo)
		return
	match nombre:
		"manta":   # una manta tejida, doblada
			_caja(nodo, Vector3(0.6, 0.05, 0.88), Vector3.ZERO, Color(0.72, 0.42, 0.3), materiales)
			_caja(nodo, Vector3(0.6, 0.004, 0.88), Vector3(0, 0.027, 0), Color(0.85, 0.65, 0.45), materiales)
		"lampara":   # de pie, con pantalla de tela cálida (no alumbra: solo se ve)
			_cilindro(nodo, 0.14, 0.15, 0.03, Vector3(0, 0.015, 0), Color(0.3, 0.28, 0.26), materiales)
			_cilindro(nodo, 0.012, 0.012, 1.4, Vector3(0, 0.72, 0), Color(0.3, 0.28, 0.26), materiales)
			_cilindro(nodo, 0.13, 0.2, 0.28, Vector3(0, 1.5, 0), Color(0.95, 0.82, 0.6), materiales)
		"alfombra":
			_caja(nodo, Vector3(2.2, 0.012, 1.5), Vector3(0, 0.006, 0), Color(0.55, 0.3, 0.3), materiales)
			_caja(nodo, Vector3(1.9, 0.004, 1.2), Vector3(0, 0.014, 0), Color(0.78, 0.62, 0.42), materiales)
		"cortinas":   # una a cada lado de la ventana del dormitorio, con la barra
			for lado in [-0.85, 0.85]:
				_caja(nodo, Vector3(0.04, 2.0, 0.35), Vector3(0, 1.25, lado), Color(0.45, 0.55, 0.6), materiales)
			_cilindro(nodo, 0.015, 0.015, 2.1, Vector3(0, 2.28, 0), Color(0.35, 0.3, 0.25), materiales).rotation.x = PI / 2


func _caja(padre: Node3D, tamano: Vector3, en: Vector3, color: Color, materiales: Array) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = tamano
	return _poner(padre, malla, en, color, materiales)


func _cilindro(padre: Node3D, arriba: float, abajo: float, alto: float, en: Vector3, color: Color, materiales: Array) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = CylinderMesh.new()
	malla.mesh.top_radius = arriba
	malla.mesh.bottom_radius = abajo
	malla.mesh.height = alto
	return _poner(padre, malla, en, color, materiales)


func _poner(padre: Node3D, malla: MeshInstance3D, en: Vector3, color: Color, materiales: Array) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malla.mesh.material = material
	malla.position = en
	materiales.append(material)
	padre.add_child(malla)
	return malla
