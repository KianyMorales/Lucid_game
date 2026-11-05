extends Node

# Cómo se ve LUCID (autoload "Graficos"): la luz, el ambiente y la calidad
# gráfica. La sensación: fría, tranquila y un poco extraña, como un sueño; nunca
# de terror (siempre se ve por dónde se camina, sin parpadeos ni sombras duras).
#
# Se pone sola cuando el mundo (escenas/principal.tscn) entra al juego, sin
# cambiar la escena: el WorldEnvironment "ambiente" y los focos ya existen, y
# aquí se les agrega lo nuevo.
#
# Parte 1, la luz (04/11/2026):
# - Una luz de madrugada, azul grisácea y suave, que entra por las ventanas desde
#   el sureste, con sombras suaves.
# - La oclusión ambiental (SSAO) asienta los muebles en el piso, y en calidad alta
#   la luz rebota (SDFGI y SSIL) para que los cuartos no se vean planos.
# - Los focos (foco.gd) tienen sombras suaves, cálidas pero suaves.
#
# Parte 2, el color y la neblina (04/11/2026):
# - Tonemapping AgX, una corrección de color fría (las sombras van hacia el azul
#   verdoso) y un poco de glow en las luces.
# - La bruma de la lucidez sigue siendo blanca (el hospital blanco), pero fría.
# - Neblina volumétrica ligera, más espesa cerca de las ventanas y en la escalera:
#   la luz de la madrugada se ve entrar.
# - Polvo que flota cerca de las ventanas.
# - Un grano de película muy suave (quieto con "Reducir parpadeos").
#
# Parte 3, los materiales y los reflejos (04/11/2026):
# - Las paredes, el piso y el techo tienen relieve hecho con código
#   (apartamento.gdshader) y la madera y la tela de los muebles, mapas de normales
#   (blender_comun.py). Todo hecho con código: no se bajó ninguna textura.
# - En alta, una sonda de reflejos por piso y reflejos de pantalla (SSR): el vinilo,
#   los espejos y el metal reflejan el cuarto, suave.
#
# Cuánta bruma hay, la saturación, el brillo y la penumbra los sigue manejando
# lucidez_mundo.gd: aquí no se tocan (fog_density, fog_light_energy,
# adjustment_saturation, adjustment_brightness, tonemap_exposure).
#
# La calidad (Ajustes.calidad): "baja" (sin sombras ni oclusión), "media" (la
# sombra de la madrugada, oclusión liviana y sombra en el foco más cercano) y
# "alta" (además, la luz que rebota, sombra en los tres focos más cercanos y los
# reflejos).

const CALIDADES := ["baja", "media", "alta"]
# la luz de madrugada: color, fuerza y de dónde viene (grados)
const MADRUGADA_COLOR := Color(0.66, 0.75, 0.88)
const MADRUGADA_FUERZA := 1.8
const MADRUGADA_GIRO := Vector3(-30.0, 22.0, 0.0)
# el cielo que se ve por las ventanas
const FONDO := Color(0.6, 0.66, 0.73)
# la bruma de la lucidez: blanca, pero fría
const BRUMA := Color(0.86, 0.9, 0.95)
# la neblina volumétrica: en todo el aire, cerca de las ventanas y en la escalera
const NEBLINA_COLOR := Color(0.82, 0.87, 0.93)
const NEBLINA_AIRE := 0.012
const NEBLINA_VENTANAS := 0.05
const NEBLINA_ESCALERA := 0.03
const ESCALERA := Vector2(12.25, 6.5)   # en el plano (como en blender_apartamento.py)
const CENTRO := Vector2(7.0, 6.0)
const GRANO := 0.035                    # cuánto se ve el grano (casi nada)
# los reflejos: qué tan fuertes y la altura de cada piso
const REFLEJOS := 0.7
const ALTO_PISO := 3.0

var luz_de_madrugada: DirectionalLight3D
var neblinas: Array[FogVolume] = []
var polvo: Array[GPUParticles3D] = []
var grano: CanvasLayer
var sondas: Array[ReflectionProbe] = []
var tomas_de_reflejos := 0   # cuántas veces se volvieron a tomar (por la capa real)

var _capa_de_los_reflejos := 0.0

var _mundo: Node
var _focos_con_sombra := 1
var _desde_la_ultima_vez := 0.0


func _ready() -> void:
	get_tree().node_added.connect(_al_agregar_nodo)


func _al_agregar_nodo(nodo: Node) -> void:
	if nodo.name == "principal" and nodo.get_parent() == get_tree().root:
		_poner_en.call_deferred(nodo)


func _poner_en(mundo: Node) -> void:
	if not is_instance_valid(mundo):
		return
	_mundo = mundo
	luz_de_madrugada = DirectionalLight3D.new()
	luz_de_madrugada.name = "luz_de_madrugada"
	luz_de_madrugada.light_color = MADRUGADA_COLOR
	luz_de_madrugada.light_energy = MADRUGADA_FUERZA
	luz_de_madrugada.rotation_degrees = MADRUGADA_GIRO
	luz_de_madrugada.shadow_enabled = true
	luz_de_madrugada.light_angular_distance = 1.5   # sombras de bordes suaves, como un día nublado
	luz_de_madrugada.shadow_blur = 1.5
	luz_de_madrugada.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luz_de_madrugada.directional_shadow_max_distance = 30.0
	luz_de_madrugada.light_volumetric_fog_energy = 2.0   # la luz se ve entrar en la neblina
	mundo.add_child(luz_de_madrugada)
	var entorno := entorno_del_mundo()
	if entorno:
		_color_frio(entorno)
	neblinas.clear()
	polvo.clear()
	for ventana in _ventanas(mundo):
		_neblina_y_polvo(mundo, ventana)
	_neblina_de_la_escalera(mundo)
	if grano == null:
		_crear_grano()
	_poner_reflejos(mundo)
	aplicar()


# ------------------------------------------------------------------
# el color y la neblina (parte 2)
# ------------------------------------------------------------------

func _color_frio(entorno: Environment) -> void:
	entorno.background_color = FONDO
	entorno.tonemap_mode = Environment.TONE_MAPPER_AGX
	entorno.tonemap_white = 6.0
	entorno.fog_light_color = BRUMA
	# la corrección de color: cada canal pasa por la curva (las sombras, más azules)
	var curva := Gradient.new()
	curva.set_color(0, Color(0.02, 0.035, 0.05))
	curva.set_color(1, Color(0.97, 0.985, 1.0))
	curva.add_point(0.35, Color(0.31, 0.34, 0.36))
	curva.add_point(0.7, Color(0.7, 0.72, 0.73))
	var textura := GradientTexture1D.new()
	textura.gradient = curva
	textura.width = 256
	entorno.adjustment_enabled = true
	entorno.adjustment_color_correction = textura
	# un poco de glow en las luces, sin exagerar
	entorno.glow_enabled = true
	entorno.glow_intensity = 0.35
	entorno.glow_strength = 0.9
	entorno.glow_bloom = 0.02
	entorno.glow_hdr_threshold = 1.1
	entorno.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# la neblina volumétrica (se prende según la calidad)
	entorno.volumetric_fog_density = NEBLINA_AIRE
	entorno.volumetric_fog_albedo = NEBLINA_COLOR
	entorno.volumetric_fog_anisotropy = 0.45
	entorno.volumetric_fog_length = 16.0
	entorno.volumetric_fog_ambient_inject = 0.3
	entorno.volumetric_fog_temporal_reprojection_enabled = true


func _ventanas(mundo: Node) -> Array:
	var superficies := mundo.get_node_or_null("superficies")
	if superficies == null:
		return []
	return superficies.get_children().filter(func(s): return s.get("tipo") == 1 and s.get("tamano") is Vector2)


# Una neblina un poco más espesa y algo de polvo flotando, justo adentro de la ventana.
func _neblina_y_polvo(mundo: Node, ventana: Node3D) -> void:
	var adentro := -ventana.global_transform.basis.z
	var al_centro := Vector3(-ventana.global_position.x, 0.0, -ventana.global_position.z)
	if adentro.dot(al_centro) < 0.0:
		adentro = -adentro
	adentro = Vector3(adentro.x, 0.0, adentro.z).normalized()
	var tamano: Vector2 = ventana.tamano
	var lugar := Transform3D(Basis.looking_at(-adentro), ventana.global_position + adentro * 1.0)
	var neblina := FogVolume.new()
	neblina.name = "neblina_" + ventana.name
	neblina.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	neblina.size = Vector3(tamano.x + 0.8, tamano.y + 0.8, 2.0)
	var material := FogMaterial.new()
	material.density = NEBLINA_VENTANAS
	material.albedo = NEBLINA_COLOR
	material.edge_fade = 0.8
	neblina.material = material
	neblina.global_transform = lugar
	mundo.add_child(neblina)
	neblinas.append(neblina)
	var motas := GPUParticles3D.new()
	motas.name = "polvo_" + ventana.name
	motas.lifetime = 14.0
	motas.preprocess = 14.0
	motas.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	var proceso := ParticleProcessMaterial.new()
	proceso.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proceso.emission_box_extents = Vector3(tamano.x * 0.6, tamano.y * 0.6, 0.9)
	proceso.gravity = Vector3(0, -0.004, 0)
	proceso.initial_velocity_min = 0.005
	proceso.initial_velocity_max = 0.03
	proceso.spread = 180.0
	proceso.turbulence_enabled = true
	proceso.turbulence_noise_strength = 0.15
	proceso.turbulence_noise_speed = Vector3(0.02, 0.01, 0.02)
	proceso.scale_min = 0.5
	proceso.scale_max = 1.2
	var desvanece := Curve.new()
	desvanece.add_point(Vector2(0.0, 0.0))
	desvanece.add_point(Vector2(0.2, 1.0))
	desvanece.add_point(Vector2(0.8, 1.0))
	desvanece.add_point(Vector2(1.0, 0.0))
	var alfa := CurveTexture.new()
	alfa.curve = desvanece
	proceso.alpha_curve = alfa
	motas.process_material = proceso
	var mota := QuadMesh.new()
	mota.size = Vector2(0.007, 0.007)
	var brillo := StandardMaterial3D.new()
	brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brillo.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	brillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brillo.vertex_color_use_as_albedo = true
	brillo.albedo_color = Color(0.92, 0.95, 1.0, 0.55)
	mota.material = brillo
	motas.draw_pass_1 = mota
	motas.global_transform = lugar
	mundo.add_child(motas)
	polvo.append(motas)


func _neblina_de_la_escalera(mundo: Node) -> void:
	var neblina := FogVolume.new()
	neblina.name = "neblina_escalera"
	neblina.shape = RenderingServer.FOG_VOLUME_SHAPE_CYLINDER
	neblina.size = Vector3(3.2, 6.0, 3.2)
	var material := FogMaterial.new()
	material.density = NEBLINA_ESCALERA
	material.albedo = NEBLINA_COLOR
	material.edge_fade = 0.6
	neblina.material = material
	neblina.position = Vector3(ESCALERA.x - CENTRO.x, 3.0, CENTRO.y - ESCALERA.y)
	mundo.add_child(neblina)
	neblinas.append(neblina)


# El grano de película: encima del mundo y debajo de todo lo demás (el chat, la pausa...).
func _crear_grano() -> void:
	grano = CanvasLayer.new()
	grano.name = "grano"
	grano.layer = -10
	add_child(grano)
	var capa := ColorRect.new()
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = load("res://scripts/grano.gdshader")
	material.set_shader_parameter("fuerza", GRANO)
	capa.material = material
	grano.add_child(capa)


# ------------------------------------------------------------------
# los reflejos (parte 3)
# ------------------------------------------------------------------

# Una sonda de reflejos por piso, del tamaño del apartamento: el vinilo, los
# espejos y el metal reflejan el cuarto (suave, no como un espejo perfecto). Se
# toma una sola vez (es liviana) y se vuelve a tomar cuando la capa real cambió
# bastante: si no, el piso del apartamento reflejaría todavía el hospital.
func _poner_reflejos(mundo: Node) -> void:
	sondas.clear()
	var caja := _caja_del_apartamento(mundo)
	if caja.size == Vector3.ZERO:
		return
	for piso in 2:
		var sonda := ReflectionProbe.new()
		sonda.name = "reflejos_piso_%d" % (piso + 1)
		sonda.update_mode = ReflectionProbe.UPDATE_ONCE
		sonda.interior = true          # adentro: no refleja el cielo
		sonda.box_projection = true    # el reflejo calza con las paredes del cuarto
		sonda.intensity = REFLEJOS
		sonda.size = Vector3(caja.size.x + 0.4, ALTO_PISO, caja.size.z + 0.4)
		sonda.position = Vector3(caja.get_center().x, ALTO_PISO * (piso + 0.5), caja.get_center().z)
		sonda.origin_offset = Vector3(0.0, 1.6 - ALTO_PISO * 0.5, 0.0)   # a la altura de los ojos
		mundo.add_child(sonda)
		sondas.append(sonda)
	_capa_de_los_reflejos = _capa_real()


# La caja que ocupa el apartamento (paredes, pisos y techos), en el mundo.
func _caja_del_apartamento(mundo: Node) -> AABB:
	var apartamento := mundo.get_node_or_null("apartamento")
	var caja := AABB()
	if apartamento == null:
		return caja
	var primera := true
	for malla: MeshInstance3D in apartamento.find_children("*", "MeshInstance3D", true, false):
		var suya := malla.global_transform * malla.get_aabb()
		caja = suya if primera else caja.merge(suya)
		primera = false
	return caja


func _capa_real() -> float:
	var capa := _mundo.get_node_or_null("capa_real") if is_instance_valid(_mundo) else null
	return capa.capa if capa else 0.0


# Vuelve a tomar los reflejos si la capa real cambió bastante desde la última vez.
func _revisar_reflejos() -> void:
	if not is_instance_valid(_mundo):   # el mundo ya se fue (al volver al menú o en las pruebas)
		return
	var capa := _capa_real()
	if absf(capa - _capa_de_los_reflejos) < 0.15:
		return
	_capa_de_los_reflejos = capa
	tomas_de_reflejos += 1
	for i in sondas.size():
		if not is_instance_valid(sondas[i]):
			continue
		# moverla un milímetro (para un lado y para el otro) hace que se vuelva a tomar
		sondas[i].position.y = ALTO_PISO * (i + 0.5) + 0.001 * (tomas_de_reflejos % 2)


# El Environment del mundo (null si no hay mundo).
func entorno_del_mundo() -> Environment:
	if not is_instance_valid(_mundo):
		return null
	var ambiente := _mundo.get_node_or_null("ambiente") as WorldEnvironment
	return ambiente.environment if ambiente else null


func calidad() -> String:
	var ajustes := get_node_or_null("/root/Ajustes")
	var elegida: String = ajustes.calidad if ajustes else "media"
	return elegida if elegida in CALIDADES else "media"


# Pone la calidad elegida (también al cambiarla en la pausa).
# Medido en una Intel UHD 770 a 1600 x 900 (04/11/2026), con la luz, el color, la
# neblina, el relieve y los reflejos: baja ~43 cuadros por segundo, media ~26, alta
# ~11. La luz que rebota (SDFGI) y las sombras de todos los focos juntos pesan
# mucho: en media, solo el foco más cercano tiene sombra. Los reflejos, solo en alta.
func aplicar() -> void:
	var entorno := entorno_del_mundo()
	if entorno == null:
		return
	var nivel := CALIDADES.find(calidad())   # 0 baja, 1 media, 2 alta
	# la luz que rebota: solo en alta
	entorno.sdfgi_enabled = nivel == 2
	entorno.sdfgi_cascades = 3
	entorno.sdfgi_min_cell_size = 0.2
	entorno.sdfgi_energy = 0.4   # el hospital es muy blanco: con más, todo rebota hasta quedar blanco
	entorno.sdfgi_bounce_feedback = 0.1
	entorno.ssil_enabled = nivel == 2
	entorno.ssil_intensity = 0.4
	# la luz pareja del ambiente: menos cuando la luz rebota (si no, todo se lava)
	entorno.ambient_light_energy = 0.12 if nivel == 2 else 0.2
	# la oclusión ambiental: asienta los muebles y oscurece un poco las esquinas
	entorno.ssao_enabled = nivel >= 1
	entorno.ssao_radius = 0.8
	entorno.ssao_intensity = 1.6
	entorno.ssao_power = 1.4
	entorno.ssao_light_affect = 0.15
	RenderingServer.environment_set_ssao_quality(
			RenderingServer.ENV_SSAO_QUALITY_VERY_LOW if nivel == 1 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 2, 50.0, 300.0)
	# la madrugada: sin sombra (en baja) la luz atravesaría las paredes, así que es más débil
	luz_de_madrugada.shadow_enabled = nivel >= 1
	luz_de_madrugada.light_energy = MADRUGADA_FUERZA if nivel >= 1 else MADRUGADA_FUERZA * 0.4
	luz_de_madrugada.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if nivel == 1 \
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	RenderingServer.directional_shadow_atlas_set_size(2048 if nivel <= 1 else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_LOW if nivel <= 1 else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	RenderingServer.positional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_LOW if nivel <= 1 else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	_focos_con_sombra = [0, 1, 3][nivel]
	_elegir_focos_con_sombra()
	# la neblina volumétrica y el polvo: no en baja
	entorno.volumetric_fog_enabled = nivel >= 1
	RenderingServer.environment_set_volumetric_fog_volume_size(64 if nivel <= 1 else 128, 48 if nivel <= 1 else 96)
	RenderingServer.environment_set_volumetric_fog_filter_active(nivel == 2)
	for neblina in neblinas:
		if is_instance_valid(neblina):
			neblina.visible = nivel >= 1
	for motas in polvo:
		if is_instance_valid(motas):
			motas.emitting = nivel >= 1
			motas.visible = nivel >= 1
			motas.amount = 24 if nivel == 1 else 60
	for foco in get_tree().get_nodes_in_group("focos"):
		foco.luz.light_volumetric_fog_energy = 0.4
	# los reflejos: solo en alta (en media costaban ~3 cuadros por segundo): las sondas y
	# los reflejos de pantalla (SSR), más exactos en el piso y en los espejos
	for sonda in sondas:
		if is_instance_valid(sonda):
			sonda.visible = nivel == 2
	entorno.ssr_enabled = nivel == 2
	entorno.ssr_max_steps = 48
	entorno.ssr_fade_in = 0.15
	entorno.ssr_fade_out = 2.0
	entorno.ssr_depth_tolerance = 0.2


# Los focos con sombra: los más cercanos a la persona (las sombras de todos juntos pesan mucho).
func _process(delta: float) -> void:
	_desde_la_ultima_vez += delta
	if _desde_la_ultima_vez >= 0.25:
		_desde_la_ultima_vez = 0.0
		_elegir_focos_con_sombra()
		_revisar_reflejos()


func _elegir_focos_con_sombra() -> void:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	var focos: Array = get_tree().get_nodes_in_group("focos").filter(func(f): return f.encendido)
	focos.sort_custom(func(a, b): return a.global_position.distance_squared_to(camara.global_position) \
			< b.global_position.distance_squared_to(camara.global_position))
	for i in focos.size():
		focos[i].poner_sombras(i < _focos_con_sombra)
	for foco in get_tree().get_nodes_in_group("focos"):
		if not foco.encendido:
			foco.poner_sombras(false)
