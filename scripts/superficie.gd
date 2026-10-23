@tool
extends Node3D

# Superficie reflectante donde Eco puede aparecer: un espejo, una ventana o un charco.
# El nodo esta en el CENTRO de la superficie. Espejos y ventanas miran hacia +Z;
# los charcos estan en el suelo y miran hacia arriba.
# Eco (eco.gd) decide en cual superficie se muestra: solo en una a la vez.

signal jugador_entro_zona
signal jugador_salio_zona
signal presionado

enum Tipo { ESPEJO, VENTANA, CHARCO }

@export var tipo: Tipo = Tipo.ESPEJO:
	set(v):
		tipo = v
		_reconstruir()
@export var tamano := Vector2(1.2, 1.6):
	set(v):
		tamano = v
		_reconstruir()
## Como la nombra Eco en la conversacion ("el espejo del baño", "un charco del bosque"...)
@export var nombre_visible := "un espejo"
## Abre el chat solo con pasar por delante (si Eco esta aqui)
@export var abrir_chat_al_pasar := false

var pantalla: MeshInstance3D
var material: ShaderMaterial
var cristal: StaticBody3D
var brillo: OmniLight3D
var zona: Area3D
var presencia := 0.0
var _tween: Tween

func _ready():
	add_to_group("superficies")
	_reconstruir()

func _reconstruir():
	if not is_inside_tree():
		return
	for h in get_children():
		if h.has_meta("generado"):
			h.free()
	material = ShaderMaterial.new()
	material.shader = load("res://scripts/superficie.gdshader")
	match tipo:
		Tipo.ESPEJO:
			material.set_shader_parameter("color_vidrio", Color(0.08, 0.1, 0.13))
		Tipo.VENTANA:
			material.set_shader_parameter("color_vidrio", Color(0.06, 0.08, 0.12))
			material.set_shader_parameter("opacidad_vidrio", 0.35)
		Tipo.CHARCO:
			material.set_shader_parameter("color_vidrio", Color(0.02, 0.03, 0.05))
			material.set_shader_parameter("circular", true)
			material.set_shader_parameter("voltear", true)
			material.set_shader_parameter("ondas", 1.0)
	material.set_shader_parameter("presencia", presencia)

	var quad := QuadMesh.new()
	quad.size = tamano
	pantalla = MeshInstance3D.new()
	pantalla.mesh = quad
	pantalla.material_override = material
	if tipo == Tipo.CHARCO:
		pantalla.rotation.x = -PI / 2
		pantalla.position.y = 0.01
	else:
		pantalla.position.z = 0.012
	_agregar(pantalla)

	if tipo == Tipo.ESPEJO:
		_crear_marco()

	# para poder mirarlo y presionar E
	cristal = StaticBody3D.new()
	cristal.set_script(load("res://scripts/interactuable.gd"))
	cristal.texto_pista = ""
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	if tipo == Tipo.CHARCO:
		caja.size = Vector3(tamano.x, 0.08, tamano.y)
	else:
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
	brillo.position = Vector3(0, 0.6, 0) if tipo == Tipo.CHARCO else Vector3(0, 0, 0.5)
	brillo.visible = presencia > 0.5
	_agregar(brillo)

	if abrir_chat_al_pasar and not Engine.is_editor_hint():
		zona = Area3D.new()
		var fz := CollisionShape3D.new()
		var cz := BoxShape3D.new()
		cz.size = Vector3(tamano.x + 1.4, 2.0, 2.2)
		fz.shape = cz
		zona.add_child(fz)
		zona.position = Vector3(0, -0.5, 1.2)
		zona.body_entered.connect(func(b): if b is CharacterBody3D: jugador_entro_zona.emit())
		zona.body_exited.connect(func(b): if b is CharacterBody3D: jugador_salio_zona.emit())
		_agregar(zona)

func _crear_marco():
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.58, 0.25)
	mat.metallic = 0.9
	mat.roughness = 0.3
	var grosor := 0.1
	var lados := [
		[Vector3(0, tamano.y / 2 + grosor / 2, 0), Vector3(tamano.x + grosor * 2, grosor, 0.05)],
		[Vector3(0, -tamano.y / 2 - grosor / 2, 0), Vector3(tamano.x + grosor * 2, grosor, 0.05)],
		[Vector3(tamano.x / 2 + grosor / 2, 0, 0), Vector3(grosor, tamano.y, 0.05)],
		[Vector3(-tamano.x / 2 - grosor / 2, 0, 0), Vector3(grosor, tamano.y, 0.05)],
	]
	for l in lados:
		var caja := BoxMesh.new()
		caja.size = l[1]
		caja.material = mat
		var m := MeshInstance3D.new()
		m.mesh = caja
		m.position = l[0] + Vector3(0, 0, 0.02)
		_agregar(m)

func _agregar(n: Node):
	n.set_meta("generado", true)
	add_child(n)

# ------------------------------------------------------------------
# lo que usa eco.gd
# ------------------------------------------------------------------

func poner_imagen(textura: Texture2D):
	material.set_shader_parameter("imagen_eco", textura)

func mostrar_eco(visible_: bool, duracion := 0.5):
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_fijar_presencia, presencia, 1.0 if visible_ else 0.0, duracion)
	cristal.texto_pista = "[E] Hablar con Eco" if visible_ else ""
	brillo.visible = visible_

func _fijar_presencia(v: float):
	presencia = v
	material.set_shader_parameter("presencia", v)

# relacion ancho/alto de la imagen que debe mostrar
func proporcion() -> float:
	return tamano.x / tamano.y

# hacia donde "mira" la superficie (para saber si el jugador esta delante)
func normal() -> Vector3:
	return global_basis.y if tipo == Tipo.CHARCO else global_basis.z

# las ventanas y charcos se ven desde ambos lados / desde arriba
func se_ve_por_detras() -> bool:
	return tipo != Tipo.ESPEJO

func _process(_delta):
	# el reflejo del charco siempre "apunta" al jugador, como un reflejo real
	if tipo == Tipo.CHARCO and presencia > 0.0 and not Engine.is_editor_hint():
		var cam := get_viewport().get_camera_3d()
		if cam:
			var d := cam.global_position - global_position
			pantalla.rotation = Vector3(-PI / 2, atan2(d.x, d.z), 0)
