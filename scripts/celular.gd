extends Node3D

# El celular del Acto II (tarea 3.4): aparece y desaparece, sin puzle.
#
# - Aparece después de los golpes en la puerta (golpes.gd), en el cuarto vacío
#   del piso 2, sobre una silla sola, cuando la persona no está en ese cuarto
#   (no aparece de la nada frente a sus ojos). El cuarto está a oscuras en el
#   Acto II: la pantalla encendida se ve desde la puerta.
# - La pantalla: llamadas perdidas y mensajes sin leer de un contacto sin nombre
#   (solo un número a medias). 23 llamadas: una por cada día desde la última vez
#   que el personaje salió (los platos del puzle 3).
# - Cuesta acercarse, pero nunca bloquea: al llegar a CERCA suena "¿Y qué le vas
#   a decir después de tanto tiempo?" y, mientras está cerca, la persona camina
#   más lento y la vista se mece un poco. Pasa hasta VECES_QUE_CUESTA veces
#   (cuenta otra vez si se aleja más de LEJOS y vuelve); después ya no.
# - Al tomarlo: los pensamientos se aceleran (varias frases a la vez), la
#   pantalla se distorsiona y el celular desaparece. Después: "Mejor así. Hiciste
#   bien en no contestar." El Compañero aparece en la superficie más cercana que
#   la persona alcanza a ver (un espejo si hay uno a la vista) y escribe "Está
#   bien. Lo encontrarás de nuevo."
# - Justo después de los golpes suena (un tono de llamada desde el cuarto, sonido
#   3D, unas cuatro veces) y nadie contesta: la pantalla pasa a 24 llamadas
#   perdidas. Era el amigo, mientras golpeaba la puerta.
# - Un cable blanco de cargador sale del enchufe del cuarto de TV y libros, pasa
#   por debajo de su puerta, va por el borde del pasillo (no por el medio, donde
#   están las líneas del puzle 4) y llega hasta el celular. Aparece con el celular
#   y se queda aunque el celular se vaya: un cable que llega a una silla vacía. En
#   el Acto III se va: el cable del cargador marca el camino real por otro lado
#   (puzle_5.gd).
# - Si no lo toma, al empezar el Acto III desaparece (el Acto III tiene su celular).
# - Telemetría: cuándo apareció y sonó, cuánto tardó la persona en ir hacia el
#   tono, cada vez que se acercó y se alejó, si lo tomó y cuánto tardó, o si
#   terminó el acto sin tomarlo.
# - Banderas: "celular_aparecio", "celular_sono" y "toco_celular" (se guardan con la partida).
#
# Textos aprobados el 28/10/2026 (los de la historia van tal cual).
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const Superficie := preload("res://scripts/superficie.gd")
const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
const CUARTO := Rect2(7.5, 0.0, 6.5, 5.0)        # el cuarto vacío, en el piso 2
const SILLA := Vector2(11.6, 2.5)                # en el medio del cuarto, mirando hacia la puerta
const CERCA := 3.0                               # metros: aquí empieza a costar
const LEJOS := 4.0                               # metros: se alejó (la próxima vez cuenta de nuevo)
const VECES_QUE_CUESTA := 3
const FRENO_CERCA := 0.5                         # camina a la mitad de la velocidad
const MECER := 0.035                             # radianes: cuánto se mece la vista
const SEGUNDOS_DISTORSION := 1.5
const SEGUNDOS_ANTES_DE_MEJOR_ASI := 2.0
const SEGUNDOS_ANTES_DEL_COMPANERO := 1.0
const SEGUNDOS_EL_COMPANERO := 20.0
const FRASES_ACELERADAS := ["a2_que_le_vas_a_decir", "a2_se_esta_cansando", "a2_no_abras"]

const TEXTO_TOMAR := "[E] Tomar el celular"
const PANTALLA_CONTACTO := "+506 8•••-••12"
const PANTALLA_LLAMADAS := "23 llamadas perdidas"
const PANTALLA_LLAMADAS_DESPUES := "24 llamadas perdidas"   # después del tono
const SEGUNDOS_ANTES_DEL_TONO := 3.0     # después de aparecer (los golpes y su voz ya sonaron)
const TONOS := 4
const SEGUNDOS_POR_TONO := 3.0
# el cable del cargador, en el plano del piso 2: del enchufe del cuarto de TV, por
# debajo de su puerta y por el borde oeste del pasillo, hasta la silla del cuarto vacío
const CABLE := [
	Vector2(5.9, 11.3), Vector2(5.75, 10.8), Vector2(5.95, 10.5), Vector2(6.1, 10.35),
	Vector2(6.1, 7.6), Vector2(6.12, 5.0), Vector2(6.1, 3.3), Vector2(6.6, 2.95),
	Vector2(7.3, 2.75), Vector2(7.7, 2.6), Vector2(9.5, 2.75), Vector2(11.2, 2.6), Vector2(11.45, 2.5),
]
const PANTALLA_MENSAJES := "9 mensajes sin leer"
const MENSAJE := "Está bien. Lo encontrarás de nuevo."   # de la historia, tal cual

@export var superficies: NodePath

var silla: Node3D
var celular: StaticBody3D
var luz: OmniLight3D
var distorsion: ColorRect
var tono: AudioStreamPlayer3D
var cable: Node3D
var llamadas: Label3D
var veces_cerca := 0
var esta_cerca := false
var superficie_del_companero: Node3D = null

var _desde_que_aparecio := 0.0
var _desde_el_tono := -1.0          # -1 = todavía no sonó (o la persona ya fue hacia el tono)
var _tiempo := 0.0
var _con_el_companero := 0.0


func _ready() -> void:
	add_to_group("celular")
	_crear_silla()
	_crear_celular()
	_crear_cable()
	_crear_distorsion()
	tono = AudioStreamPlayer3D.new()
	tono.name = "tono"
	tono.stream = sonido_de_llamada()
	tono.position = _en_plano(SILLA.x, SILLA.y, 0.5)
	tono.unit_size = 4.0
	tono.max_distance = 25.0
	add_child(tono)
	_mostrar(false)
	_estado().acto_cambio.connect(_al_cambiar_de_acto)


func _physics_process(delta: float) -> void:
	_tiempo += delta
	var estado := _estado()
	cable.visible = estado.tiene("celular_aparecio") and estado.acto == 2
	if superficie_del_companero:
		_con_el_companero += delta
		if _con_el_companero >= SEGUNDOS_EL_COMPANERO:
			_soltar_al_companero()
	if estado.acto != 2 or estado.tiene("toco_celular"):
		if esta_cerca:   # solo lo suyo: en el Acto III el puzle 6 también frena a la persona
			_alejarse()
		return
	if not estado.tiene("celular_aparecio"):
		if estado.tiene("escucho_golpes") and not persona_en_el_cuarto():
			aparecer()
		return
	if not celular.visible:
		_mostrar(true)   # al continuar una partida guardada
	_desde_que_aparecio += delta
	if _desde_el_tono >= 0.0:
		_desde_el_tono += delta
		if persona_en_el_cuarto():
			_registrar("celular_fue_hacia_el_tono", {"segundos": snappedf(_desde_el_tono, 0.1)})
			_desde_el_tono = -1.0
	var distancia := distancia_al_celular()
	if not esta_cerca and distancia <= CERCA:
		_acercarse()
	elif esta_cerca and distancia >= LEJOS:
		_alejarse()
	if esta_cerca and veces_cerca <= VECES_QUE_CUESTA:
		_mecer()


func aparecer() -> void:
	_estado().marcar("celular_aparecio")
	_desde_que_aparecio = 0.0
	_mostrar(true)
	cable.visible = true
	_registrar("celular_aparece", {})
	await get_tree().create_timer(SEGUNDOS_ANTES_DEL_TONO, false).timeout
	sonar()


# El tono de llamada, desde el cuarto. Nadie contesta: una llamada perdida más.
func sonar() -> void:
	var estado := _estado()
	if estado.acto != 2 or estado.tiene("toco_celular") or estado.tiene("celular_sono"):
		return
	estado.marcar("celular_sono")
	tono.play()
	_desde_el_tono = 0.0
	_registrar("celular_suena", {"en_el_cuarto": persona_en_el_cuarto()})
	await tono.finished
	_poner_llamadas()


func _poner_llamadas() -> void:
	llamadas.text = PANTALLA_LLAMADAS_DESPUES if _estado().tiene("celular_sono") and not tono.playing else PANTALLA_LLAMADAS


# La persona toma el celular: los pensamientos se aceleran, la pantalla se
# distorsiona, el celular desaparece y, después, el Compañero.
func tomar() -> void:
	var estado := _estado()
	if estado.acto != 2 or estado.tiene("toco_celular") or not celular.visible:
		return
	estado.marcar("toco_celular")
	tono.stop()
	_desde_el_tono = -1.0
	_registrar("celular_tocado", {"segundos": snappedf(_desde_que_aparecio, 0.1), "veces_que_se_acerco": veces_cerca})
	_alejarse()
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.coro(FRASES_ACELERADAS)
	await distorsionar()
	_mostrar(false)
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_MEJOR_ASI, false).timeout
	if pensamientos:
		pensamientos.decir("a2_hiciste_bien")
	await get_tree().create_timer(SEGUNDOS_ANTES_DEL_COMPANERO, false).timeout
	_llamar_al_companero()


# La pantalla se ondula y vuelve. Con "Reducir parpadeos", suave y sin saltos.
func distorsionar() -> void:
	var ajustes := get_node_or_null("/root/Ajustes")
	var material: ShaderMaterial = distorsion.material
	material.set_shader_parameter("suave", 1.0 if ajustes and ajustes.reducir_parpadeos else 0.0)
	distorsion.visible = true
	var tween := create_tween()
	tween.tween_method(func(f: float): material.set_shader_parameter("fuerza", f), 0.0, 1.0, SEGUNDOS_DISTORSION * 0.3)
	tween.tween_method(func(f: float): material.set_shader_parameter("fuerza", f), 1.0, 0.0, SEGUNDOS_DISTORSION * 0.7)
	await tween.finished
	distorsion.visible = false


func persona_en_el_cuarto() -> bool:
	var jugador := _jugador()
	if jugador == null or jugador.global_position.y < ALTO_PISO - 0.5:
		return false
	return CUARTO.has_point(Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z))


func distancia_al_celular() -> float:
	var jugador := _jugador()
	if jugador == null or jugador.global_position.y < ALTO_PISO - 0.5:
		return INF
	return Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z).distance_to(SILLA)


# ------------------------------------------------------------------
# cuesta acercarse
# ------------------------------------------------------------------

func _acercarse() -> void:
	esta_cerca = true
	veces_cerca += 1
	_registrar("celular_cerca", {"vez": veces_cerca, "segundos": snappedf(_desde_que_aparecio, 0.1)})
	if veces_cerca > VECES_QUE_CUESTA:
		return
	var jugador := _jugador()
	if jugador:
		jugador.freno = FRENO_CERCA
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir("a2_que_le_vas_a_decir")


func _alejarse() -> void:
	var jugador := _jugador()
	if esta_cerca:
		esta_cerca = false
		if _estado().acto == 2 and not _estado().tiene("toco_celular"):
			_registrar("celular_lejos", {"vez": veces_cerca, "segundos": snappedf(_desde_que_aparecio, 0.1)})
	if jugador and jugador.freno != 1.0:
		jugador.freno = 1.0
		jugador.camara_pivot.rotation.z = 0.0


func _mecer() -> void:
	var jugador := _jugador()
	if jugador:
		jugador.camara_pivot.rotation.z = sin(_tiempo * 1.3) * MECER


# ------------------------------------------------------------------
# el Compañero
# ------------------------------------------------------------------

# La superficie más cercana que la persona alcanza a ver: primero un espejo; si
# no se ve ninguno, cualquier otra (en el cuarto vacío, una de sus ventanas).
func superficie_mas_cercana() -> Node3D:
	var companero := get_tree().get_first_node_in_group("companero")
	var jugador := _jugador()
	if companero == null or jugador == null:
		return null
	var visibles: Array = get_node(superficies).get_children().filter(func(s): return companero.se_ve(s))
	visibles.sort_custom(func(a, b): return a.global_position.distance_to(jugador.global_position) < b.global_position.distance_to(jugador.global_position))
	for superficie in visibles:
		if superficie.tipo == Superficie.Tipo.ESPEJO:
			return superficie
	return visibles[0] if not visibles.is_empty() else null


func _llamar_al_companero() -> void:
	var companero := get_tree().get_first_node_in_group("companero")
	var superficie := superficie_mas_cercana()
	if companero and superficie:
		superficie_del_companero = superficie
		_con_el_companero = 0.0
		companero.ir_a(superficie)
	var chat := get_tree().get_first_node_in_group("chat")
	if chat:
		chat.recibir(MENSAJE)


func _soltar_al_companero() -> void:
	var companero := get_tree().get_first_node_in_group("companero")
	if companero:
		companero.volver_al_modo_automatico()
	superficie_del_companero = null


func _al_cambiar_de_acto(numero: int) -> void:
	if numero < 3:
		return
	tono.stop()
	if _estado().tiene("celular_aparecio") and not _estado().tiene("toco_celular"):
		_registrar("celular_no_tocado", {"segundos": snappedf(_desde_que_aparecio, 0.1), "veces_que_se_acerco": veces_cerca})
	_alejarse()
	_mostrar(false)


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

func _mostrar(si: bool) -> void:
	celular.visible = si
	celular.get_node("forma").disabled = not si
	celular.texto_pista = TEXTO_TOMAR if si else ""
	luz.visible = si
	silla.visible = true
	if si:
		_poner_llamadas()


func _crear_silla() -> void:
	silla = StaticBody3D.new()
	silla.name = "silla"
	silla.position = _en_plano(SILLA.x, SILLA.y, 0.0)
	silla.rotation.y = PI / 2   # el respaldo hacia el este: mira a la puerta
	add_child(silla)
	if not Modelos.poner(silla, "silla_celular"):
		var madera := StandardMaterial3D.new()
		madera.albedo_color = Color(0.45, 0.38, 0.32)
		_caja(silla, Vector3(0.42, 0.04, 0.42), Vector3(0, 0.45, 0), madera)          # el asiento
		_caja(silla, Vector3(0.42, 0.45, 0.04), Vector3(0, 0.7, 0.19), madera)        # el respaldo
		for x in [-0.18, 0.18]:
			for z in [-0.18, 0.18]:
				_caja(silla, Vector3(0.035, 0.45, 0.035), Vector3(x, 0.225, z), madera)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.42, 0.47, 0.42)
	forma.position.y = 0.235
	silla.add_child(forma)


func _crear_celular() -> void:
	celular = StaticBody3D.new()
	celular.name = "celular"
	celular.set_script(load("res://scripts/interactuable.gd"))
	celular.position = _en_plano(SILLA.x, SILLA.y, 0.48)
	celular.rotation.y = PI / 2 + 0.3
	add_child(celular)
	celular.presionado.connect(tomar)
	if not Modelos.poner(celular, "celular"):
		var negro := StandardMaterial3D.new()
		negro.albedo_color = Color(0.05, 0.05, 0.06)
		_caja(celular, Vector3(0.075, 0.009, 0.155), Vector3(0, 0.0045, 0), negro)
	# la pantalla encendida, que da su propia luz
	var brillo := StandardMaterial3D.new()
	brillo.albedo_color = Color(0.75, 0.85, 1.0)
	brillo.emission_enabled = true
	brillo.emission = Color(0.55, 0.7, 1.0)
	brillo.emission_energy_multiplier = 1.6
	_caja(celular, Vector3(0.066, 0.001, 0.14), Vector3(0, 0.0095, 0), brillo)
	var textos := [[PANTALLA_CONTACTO, 0.045, 26], [PANTALLA_LLAMADAS, 0.0, 22], [PANTALLA_MENSAJES, -0.025, 22]]
	for dato in textos:
		var texto := Label3D.new()
		texto.text = dato[0]
		texto.font_size = dato[2]
		texto.pixel_size = 0.00045
		texto.modulate = Color(0.08, 0.12, 0.2)
		texto.outline_size = 0
		texto.rotation.x = -PI / 2
		texto.position = Vector3(0, 0.0102, -dato[1])
		celular.add_child(texto)
		if dato[0] == PANTALLA_LLAMADAS:
			llamadas = texto
	var forma := CollisionShape3D.new()
	forma.name = "forma"
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.3, 0.12, 0.3)   # más grande que el celular: fácil de mirar
	celular.add_child(forma)
	luz = OmniLight3D.new()
	luz.name = "luz_pantalla"
	luz.light_color = Color(0.6, 0.75, 1.0)
	luz.light_energy = 0.9
	luz.omni_range = 1.6
	luz.position = _en_plano(SILLA.x, SILLA.y, 0.62)
	add_child(luz)


# El cable del cargador: un tubo blanco y fino sobre el piso, con algunas curvas
# suaves (no es una línea pintada), que al final sube por la pata de la silla.
func _crear_cable() -> void:
	cable = Node3D.new()
	cable.name = "cable"
	cable.visible = false
	add_child(cable)
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.96, 0.96, 0.95)
	blanco.roughness = 0.5
	var puntos: Array[Vector3] = []
	puntos.append(_en_plano(5.92, 11.3, 0.27))   # sale del enchufe del cuarto de TV
	var azar := RandomNumberGenerator.new()
	azar.seed = 2412
	for i in CABLE.size() - 1:
		var desde: Vector2 = CABLE[i]
		var hasta: Vector2 = CABLE[i + 1]
		var tramos := maxi(int(desde.distance_to(hasta) / 0.35), 1)
		var lado := (hasta - desde).normalized().orthogonal()
		for j in tramos:
			var t := float(j) / tramos
			var curva := sin(t * PI) * azar.randf_range(-0.04, 0.04)
			var p := desde.lerp(hasta, t) + lado * curva
			puntos.append(_en_plano(p.x, p.y, 0.008))
	puntos.append(_en_plano(SILLA.x - 0.15, SILLA.y, 0.008))
	puntos.append(_en_plano(SILLA.x - 0.2, SILLA.y - 0.18, 0.45))   # por la pata, hasta el asiento
	puntos.append(celular.position + Vector3(0.0, 0.005, 0.0))
	for i in puntos.size() - 1:
		var tramo := MeshInstance3D.new()
		tramo.mesh = CylinderMesh.new()
		tramo.mesh.top_radius = 0.006
		tramo.mesh.bottom_radius = 0.006
		tramo.mesh.radial_segments = 6
		tramo.mesh.rings = 1
		tramo.mesh.height = puntos[i].distance_to(puntos[i + 1]) + 0.01
		tramo.mesh.material = blanco
		cable.add_child(tramo)
		tramo.look_at_from_position((puntos[i] + puntos[i + 1]) / 2.0, puntos[i + 1], Vector3.UP if absf((puntos[i + 1] - puntos[i]).normalized().y) < 0.9 else Vector3.RIGHT)
		tramo.rotate_object_local(Vector3.RIGHT, PI / 2)   # el cilindro va a lo largo de su Y


# Un tono de llamada de celular hecho con código: dos notas que se repiten, unas
# cuatro veces, con silencio entre una y otra. Siempre suena igual.
static func sonido_de_llamada() -> AudioStreamWAV:
	var frecuencia := 22050
	var duracion := TONOS * SEGUNDOS_POR_TONO
	var muestras := int(duracion * frecuencia)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var notas := [[0.0, 1046.5], [0.18, 784.0], [0.36, 1046.5], [0.54, 784.0], [0.9, 1046.5], [1.08, 784.0], [1.26, 1046.5], [1.44, 784.0]]
	for i in muestras:
		var t := float(i) / frecuencia
		var en_el_tono := fmod(t, SEGUNDOS_POR_TONO)
		var valor := 0.0
		for nota: Array in notas:
			var d: float = en_el_tono - nota[0]
			if d < 0.0 or d > 0.17:
				continue
			var envolvente := minf(d / 0.01, 1.0) * exp(-d * 9.0)
			valor += (sin(TAU * nota[1] * d) + 0.3 * sin(TAU * nota[1] * 2.0 * d)) * envolvente
		datos.encode_s16(i * 2, int(clampf(valor * 0.5, -1.0, 1.0) * 32767.0))
	var sonido := AudioStreamWAV.new()
	sonido.format = AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate = frecuencia
	sonido.stereo = false
	sonido.data = datos
	return sonido


func _crear_distorsion() -> void:
	var capa := CanvasLayer.new()
	capa.name = "distorsion"
	capa.layer = 6
	add_child(capa)
	distorsion = ColorRect.new()
	distorsion.set_anchors_preset(Control.PRESET_FULL_RECT)
	distorsion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	distorsion.visible = false
	var material := ShaderMaterial.new()
	material.shader = load("res://scripts/distorsion.gdshader")
	distorsion.material = material
	capa.add_child(distorsion)


func _caja(padre: Node3D, tamano: Vector3, en: Vector3, material: Material) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = tamano
	malla.mesh.material = material
	malla.position = en
	padre.add_child(malla)
	return malla


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _jugador() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("jugador")


static func _en_plano(x: float, y: float, alto: float) -> Vector3:
	return Vector3(x - CENTRO.x, alto + ALTO_PISO, CENTRO.y - y)


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
