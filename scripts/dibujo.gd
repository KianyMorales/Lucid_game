@tool
extends Node3D

# Un dibujo simple pintado sobre una superficie: sol, luna, hoja o gota (puzle 1).
# Está hecho con figuras básicas y mira hacia +Z. "tamano" es el alto aproximado en metros.

enum Forma { SOL, LUNA, HOJA, GOTA }

@export var forma: Forma = Forma.SOL:
	set(valor):
		forma = valor
		_construir()
@export var tamano := 0.25:
	set(valor):
		tamano = valor
		_construir()
@export var color := Color(0.22, 0.27, 0.36):
	set(valor):
		color = valor
		_construir()
# el color de lo que está detrás (para recortar la luna)
@export var color_fondo := Color(0.72, 0.72, 0.7):
	set(valor):
		color_fondo = valor
		_construir()


func _ready() -> void:
	_construir()


func _construir() -> void:
	if not is_inside_tree():
		return
	for hijo in get_children():
		hijo.free()
	var r := tamano / 2
	match forma:
		Forma.SOL:
			_disco(Vector2.ZERO, r * 0.5, color, 0.0)
			for i in 8:
				var a := TAU * i / 8
				var rayo := _caja(Vector2(cos(a), sin(a)) * r * 0.8, Vector2(r * 0.12, r * 0.3), color)
				rayo.rotation.z = a - PI / 2
		Forma.LUNA:
			_disco(Vector2.ZERO, r * 0.7, color, 0.0)
			_disco(Vector2(r * 0.35, r * 0.15), r * 0.6, color_fondo, 0.002)
		Forma.HOJA:
			var hoja := _disco(Vector2.ZERO, r * 0.5, color, 0.0)
			hoja.scale = Vector3(0.55, 1.0, 1.0)
			hoja.rotation.z = -0.5
			var tallo := _caja(Vector2(-r * 0.3, -r * 0.6), Vector2(r * 0.06, r * 0.4), color)
			tallo.rotation.z = -0.5
		Forma.GOTA:
			_disco(Vector2(0, -r * 0.25), r * 0.45, color, 0.0)
			var punta := MeshInstance3D.new()
			var prisma := PrismMesh.new()
			prisma.size = Vector3(r * 0.78, r * 0.9, 0.004)
			prisma.material = _material(color)
			punta.mesh = prisma
			punta.position = Vector3(0, r * 0.35, 0.0)
			add_child(punta)


func _disco(centro: Vector2, radio: float, c: Color, adelante: float) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = radio
	cilindro.bottom_radius = radio
	cilindro.height = 0.004
	cilindro.radial_segments = 32
	cilindro.material = _material(c)
	malla.mesh = cilindro
	malla.rotation.x = PI / 2
	malla.position = Vector3(centro.x, centro.y, adelante)
	add_child(malla)
	return malla


func _caja(centro: Vector2, tam: Vector2, c: Color) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(tam.x, tam.y, 0.004)
	caja.material = _material(c)
	malla.mesh = caja
	malla.position = Vector3(centro.x, centro.y, 0.0)
	add_child(malla)
	return malla


func _material(c: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = c
	material.roughness = 0.9
	return material
