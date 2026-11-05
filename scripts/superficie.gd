@tool
extends Node3D

# Superficie donde puede aparecer el Compañero: un espejo, una ventana o una pantalla.
# Viene del superficie.gd de campo-de-pruebas. Cambios para LUCID: sin charco
# (se recortó), con pantalla (el televisor), sin la zona que abría el chat y sin
# "[E] Hablar" hasta que exista el chat (tarea 2.1).
#
# El nodo está en el CENTRO de la superficie y mira hacia +Z (hacia el cuarto).
# El Compañero (companero.gd) decide en cuál se muestra: solo en una a la vez.

# se emite si la persona la usa con E (lo usará el chat)
signal presionado

# CUADRO: el vidrio de un cuadro (puzle 4): casi no se ve; se ve la pintura de atrás
enum Tipo { ESPEJO, VENTANA, PANTALLA, CUADRO }

@export var tipo: Tipo = Tipo.ESPEJO:
	set(valor):
		tipo = valor
		_reconstruir()
@export var tamano := Vector2(1.2, 1.6):
	set(valor):
		tamano = valor
		_reconstruir()

var pantalla: MeshInstance3D
var material: ShaderMaterial
var cristal: StaticBody3D
var brillo: OmniLight3D
var presencia := 0.0
var _tween: Tween


func _ready() -> void:
	add_to_group("superficies")
	_reconstruir()


func _reconstruir() -> void:
	if not is_inside_tree():
		return
	for hijo in get_children():
		if hijo.has_meta("generado"):
			hijo.free()
	material = ShaderMaterial.new()
	material.shader = load("res://scripts/superficie.gdshader")
	match tipo:
		Tipo.ESPEJO:
			material.set_shader_parameter("color_vidrio", Color(0.08, 0.1, 0.13))
		Tipo.VENTANA:
			material.set_shader_parameter("color_vidrio", Color(0.06, 0.08, 0.12))
			material.set_shader_parameter("opacidad_vidrio", 0.35)
		Tipo.PANTALLA:
			material.set_shader_parameter("color_vidrio", Color(0.01, 0.01, 0.015))
		Tipo.CUADRO:
			material.set_shader_parameter("color_vidrio", Color(0.1, 0.12, 0.15))
			material.set_shader_parameter("opacidad_vidrio", 0.06)
	material.set_shader_parameter("presencia", presencia)

	var quad := QuadMesh.new()
	quad.size = tamano
	pantalla = MeshInstance3D.new()
	pantalla.mesh = quad
	pantalla.material_override = material
	pantalla.position.z = 0.0 if tipo == Tipo.VENTANA else 0.012
	if tipo == Tipo.VENTANA:   # el vidrio deja pasar la luz de afuera (graficos.gd): no hace sombra
		pantalla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_agregar(pantalla)

	if tipo != Tipo.VENTANA and tipo != Tipo.CUADRO:   # el cuadro ya tiene su marco
		_crear_marco()

	# para poder mirarlo (y, cuando exista el chat, presionar E)
	cristal = StaticBody3D.new()
	cristal.set_script(load("res://scripts/interactuable.gd"))
	cristal.texto_pista = ""
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(tamano.x, tamano.y, 0.06)
	forma.shape = caja
	cristal.add_child(forma)
	_agregar(cristal)
	if not Engine.is_editor_hint():
		cristal.presionado.connect(func(): presionado.emit())

	brillo = OmniLight3D.new()
	brillo.light_color = Color(0.5, 0.8, 1)
	brillo.light_energy = 0.6
	brillo.omni_range = 2.0
	brillo.position = Vector3(0, 0, 0.5)
	brillo.visible = presencia > 0.5
	_agregar(brillo)


func _crear_marco() -> void:
	var mat := StandardMaterial3D.new()
	# espejo: marco claro, como los del hospital; pantalla: plástico negro
	mat.albedo_color = Color(0.82, 0.82, 0.8) if tipo == Tipo.ESPEJO else Color(0.05, 0.05, 0.05)
	mat.roughness = 0.5
	var grosor := 0.05 if tipo == Tipo.ESPEJO else 0.04
	var lados := [
		[Vector3(0, tamano.y / 2 + grosor / 2, 0), Vector3(tamano.x + grosor * 2, grosor, 0.04)],
		[Vector3(0, -tamano.y / 2 - grosor / 2, 0), Vector3(tamano.x + grosor * 2, grosor, 0.04)],
		[Vector3(tamano.x / 2 + grosor / 2, 0, 0), Vector3(grosor, tamano.y, 0.04)],
		[Vector3(-tamano.x / 2 - grosor / 2, 0, 0), Vector3(grosor, tamano.y, 0.04)],
	]
	for lado in lados:
		var caja := BoxMesh.new()
		caja.size = lado[1]
		caja.material = mat
		var malla := MeshInstance3D.new()
		malla.mesh = caja
		malla.position = lado[0] + Vector3(0, 0, 0.02)
		_agregar(malla)


func _agregar(nodo: Node) -> void:
	nodo.set_meta("generado", true)
	add_child(nodo)


# ------------------------------------------------------------------
# lo que usa companero.gd
# ------------------------------------------------------------------

func poner_imagen(textura: Texture2D) -> void:
	material.set_shader_parameter("imagen_companero", textura)


func mostrar_companero(visible_: bool, duracion := 0.5) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_fijar_presencia, presencia, 1.0 if visible_ else 0.0, duracion)
	brillo.visible = visible_


func _fijar_presencia(valor: float) -> void:
	presencia = valor
	material.set_shader_parameter("presencia", valor)


# relación ancho/alto de la imagen que debe mostrar
func proporcion() -> float:
	return tamano.x / tamano.y


func area() -> float:
	return tamano.x * tamano.y


# hacia dónde "mira" la superficie (para saber si la persona está delante)
func normal() -> Vector3:
	return global_basis.z


# las ventanas se ven desde los dos lados
func se_ve_por_detras() -> bool:
	return tipo == Tipo.VENTANA
