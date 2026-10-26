extends Node3D

# Los objetos del Acto I que no son puzles: lo que se puede mirar con E en los
# cuartos del piso 1 (más exploración). Son formas simples de greybox; los
# modelos de verdad llegan con la pasada de materiales.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const CENTRO := Vector2(7.0, 6.0)

# nombre, centro (x, y), giro (grados), tamaño de la caja de choque, descripción, pensamiento
const OBJETOS := [
	["cama", Vector2(9.0, 11.45), 0.0, Vector3(2.0, 0.6, 0.95),
		"Una cama de hospital. Las sábanas están frías.", "b1_quedarse"],
	["escritorio", Vector2(1.0, 11.3), 0.0, Vector3(1.4, 0.76, 0.6),
		"Mensajes sin contestar. Todos del mismo contacto, sin nombre.", "b1_responderas"],
	["batas", Vector2(3.35, 8.4), 0.0, Vector3(0.3, 1.1, 1.0),
		"Batas de hospital, todas iguales.", ""],
]


# La nota del escritorio del estudio: un cuento pequeño que da el orden del
# puzle 1 como un día que pasa (sol, hoja, gota, luna). No dice ningún número.
const TEXTO_NOTA := "Aquel día empezó con el sol en la ventana. A media mañana, una hoja entró por la rendija y se quedó en la mesa. En la tarde llovió: una gota, después muchas. Y cuando ya era de noche, la luna se asomó a buscarte. Nadie abrió."

const RECIBO := "recibo"
# la fecha del recibo: el mismo día de la última marca del calendario detenido del estudio
const FECHA_RECIBO := "Dice 26/09."


func _ready() -> void:
	for dato in OBJETOS:
		_crear(dato[0], dato[1], dato[2], dato[3], dato[4], dato[5])
	_mesa_de_la_cocina()
	_nota_del_escritorio()


# Entre las hojas y los libros del escritorio del estudio: una hoja rayada
# doblada, un poco distinta a las demás. Se lee con E.
func _nota_del_escritorio() -> void:
	var nota := StaticBody3D.new()
	nota.name = "nota"
	nota.set_script(load("res://scripts/nota.gd"))
	nota.texto = TEXTO_NOTA
	var escritorio: Node3D = get_node("escritorio")
	nota.position = escritorio.position + Vector3(-0.1, 0.775, 0.15)
	nota.rotation.y = -0.3
	var choque := CollisionShape3D.new()
	choque.shape = BoxShape3D.new()
	choque.shape.size = Vector3(0.24, 0.03, 0.2)
	nota.add_child(choque)
	_caja(nota, Vector3(0.2, 0.004, 0.15), Vector3.ZERO, Color(0.97, 0.94, 0.8))
	for i in 5:   # renglones azules
		_caja(nota, Vector3(0.18, 0.001, 0.003), Vector3(0, 0.003, -0.05 + i * 0.025), Color(0.45, 0.55, 0.75))
	add_child(nota)


# En la cocina (se abre con la copia de la llave): una mesa con el recibo de la
# última compra. Se guarda en el inventario y sirve en el Acto II (los platos).
func _mesa_de_la_cocina() -> void:
	var mesa := StaticBody3D.new()
	mesa.name = "mesa_cocina"
	mesa.position = Vector3(11.5 - CENTRO.x, 0.0, CENTRO.y - 2.5)
	add_child(mesa)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(1.2, 0.76, 0.8)
	forma.position.y = 0.38
	mesa.add_child(forma)
	_caja(mesa, Vector3(1.2, 0.04, 0.8), Vector3(0, 0.74, 0), Color(0.5, 0.42, 0.34))   # madera: el recibo blanco resalta
	for x in [-0.55, 0.55]:
		for z in [-0.35, 0.35]:
			_caja(mesa, Vector3(0.04, 0.72, 0.04), Vector3(x, 0.36, z), Color(0.6, 0.62, 0.65))
	var recibo := StaticBody3D.new()
	recibo.name = RECIBO
	recibo.set_script(load("res://scripts/objeto_recogible.gd"))
	recibo.objeto = RECIBO
	recibo.nombre = Objetos.nombre(RECIBO)
	recibo.detalle = FECHA_RECIBO
	recibo.position = mesa.position + Vector3(0.2, 0.77, 0.1)
	var choque := CollisionShape3D.new()
	choque.shape = BoxShape3D.new()
	choque.shape.size = Vector3(0.2, 0.05, 0.25)
	recibo.add_child(choque)
	recibo.add_child(Objetos.modelo(RECIBO))
	add_child(recibo)


func _crear(nombre: String, en: Vector2, grados: float, tamano: Vector3, descripcion: String, pensamiento: String) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = nombre
	cuerpo.set_script(load("res://scripts/examinable.gd"))
	cuerpo.descripcion = descripcion
	cuerpo.pensamiento = pensamiento
	cuerpo.position = Vector3(en.x - CENTRO.x, 0.0, CENTRO.y - en.y)
	cuerpo.rotation_degrees.y = grados
	add_child(cuerpo)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = tamano
	forma.position.y = tamano.y / 2
	cuerpo.add_child(forma)
	match nombre:
		"cama":
			_caja(cuerpo, Vector3(1.95, 0.08, 0.9), Vector3(0, 0.45, 0), Color(0.6, 0.62, 0.65))   # somier de metal
			_caja(cuerpo, Vector3(1.9, 0.14, 0.86), Vector3(0, 0.56, 0), Color(0.95, 0.95, 0.93))  # colchón y sábanas
			_caja(cuerpo, Vector3(0.05, 1.0, 0.9), Vector3(-0.98, 0.5, 0), Color(0.6, 0.62, 0.65)) # cabecera
			_caja(cuerpo, Vector3(0.4, 0.1, 0.6), Vector3(-0.7, 0.68, 0), Color(0.98, 0.98, 0.97)) # almohada
			for x in [-0.9, 0.9]:
				for z in [-0.4, 0.4]:
					_caja(cuerpo, Vector3(0.04, 0.42, 0.04), Vector3(x, 0.21, z), Color(0.55, 0.57, 0.6))
		"escritorio":
			_caja(cuerpo, Vector3(1.4, 0.04, 0.6), Vector3(0, 0.74, 0), Color(0.5, 0.42, 0.34))
			for x in [-0.65, 0.65]:
				_caja(cuerpo, Vector3(0.05, 0.72, 0.55), Vector3(x, 0.36, 0), Color(0.45, 0.38, 0.3))
			for i in 10:   # hojas y sobres desordenados
				var papel := _caja(cuerpo, Vector3(0.21, 0.004, 0.28),
						Vector3(-0.5 + i * 0.105, 0.765 + (i % 4) * 0.002, -0.12 + (i % 3) * 0.1), Color(0.94, 0.93, 0.88))
				papel.rotation.y = 0.35 * ((i % 3) - 1) + i * 0.07
			# dos pilas de libros, una a cada lado
			var colores := [Color(0.45, 0.2, 0.18), Color(0.2, 0.3, 0.42), Color(0.3, 0.38, 0.25), Color(0.55, 0.48, 0.3)]
			for i in 4:
				var libro := _caja(cuerpo, Vector3(0.26, 0.05, 0.19), Vector3(-0.52, 0.785 + i * 0.05, -0.15), colores[i])
				libro.rotation.y = 0.15 * (i % 2) - 0.05
			for i in 3:
				var libro := _caja(cuerpo, Vector3(0.22, 0.04, 0.16), Vector3(0.5, 0.78 + i * 0.04, -0.18), colores[(i + 2) % 4])
				libro.rotation.y = -0.2 + 0.12 * i
			var abierto := _caja(cuerpo, Vector3(0.34, 0.025, 0.22), Vector3(0.32, 0.775, 0.12), Color(0.95, 0.94, 0.9))
			abierto.rotation.y = 0.25
		"batas":
			_caja(cuerpo, Vector3(0.03, 0.03, 0.95), Vector3(-0.1, 1.75, 0), Color(0.5, 0.5, 0.5))  # barra
			for i in 4:
				_caja(cuerpo, Vector3(0.12, 0.95, 0.2), Vector3(0, 1.22, -0.33 + i * 0.22), Color(0.78, 0.84, 0.88))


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
