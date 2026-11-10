class_name Introduccion
extends Node

# La introducción: el personaje despierta en la cama del hospital (unos 14 segundos).
# Solo al empezar una partida nueva (guardado.gd la pone; al continuar, no).
#
# 1. Despertar (0 a 5 s): pantalla negra; abre los ojos acostado, mirando el
#    techo, con dos parpadeos lentos y la imagen borrosa. «¿Dónde estoy?»
# 2. Se sienta (5 a 9 s): la cámara sube y gira del techo hacia el cuarto, con un
#    vaivén suave de mareo y la vista un poco doble. «Me da vueltas la cabeza.»
# 3. Se levanta (9 a 13 s): queda de pie junto a la cama; el mareo y lo borroso se
#    apagan. «¿Cuánto tiempo dormí?»
# 4. El jugador toma el control. El primer susurro («Todavía no es momento de
#    salir.», pensamientos.gd) suena unos segundos después.
#
# Mientras dura, el personaje no se mueve (Esc sí abre la pausa). Con «Reducir
# parpadeos» (ajustes.gd) no hay vaivén: solo se aclara la imagen.
# Las frases son lo que piensa el personaje al despertar: se leen en pantalla, en
# primera persona y sin género (no son "las voces", que solo se oyen).
#
# Los sonidos (sonidos/introduccion/, de Pixabay; ver Créditos en el README): un
# bostezo al abrir los ojos, la cama que rechina al sentarse y al levantarse, y
# otro bostezo ya de pie. Los bostezos venían con voz de hombre: suenan más bajos,
# un poco más agudos y apagados, para que no tengan género (como el personaje).

signal termino

# [segundo, sonido, volumen (dB), tono, cuánto dura (0 = entero), es un bostezo]
const SONIDOS := [
	[3.0, "res://sonidos/introduccion/bostezo_1.mp3", -12.0, 1.12, 0.0, true],
	[5.2, "res://sonidos/introduccion/cama_rechina.mp3", -6.0, 1.0, 0.0, false],
	[9.3, "res://sonidos/introduccion/cama_rechina.mp3", -11.0, 1.05, 1.0, false],
	[11.5, "res://sonidos/introduccion/bostezo_2.mp3", -15.0, 1.15, 0.0, true],
]
const BUS_BOSTEZOS := "introduccion_bostezos"   # con un filtro que los apaga un poco
const CORTE_BOSTEZOS_HZ := 2600.0

const DURACION := 14.0
const FRASES := [
	# [desde, hasta, texto]
	[2.0, 5.0, "¿Dónde estoy?"],
	[5.6, 8.6, "Me da vueltas la cabeza."],
	[9.6, 12.6, "¿Cuánto tiempo dormí?"],
]
const SEGUNDOS_HASTA_EL_SUSURRO := 3.0   # después de la introducción
const MAREO_GRADOS := 4.0                # cuánto se inclina la cabeza con el mareo

const EFECTO := """
shader_type canvas_item;
uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float borroso = 1.0;   // 0 a 1
uniform float doble = 0.0;     // la vista doble: 0 a 1
uniform float parpado = 1.0;   // 1 = ojos cerrados

void fragment() {
	vec2 uv = SCREEN_UV;
	float nivel = borroso * 4.5;
	vec3 color = textureLod(pantalla, uv, nivel).rgb;
	vec3 corrido = textureLod(pantalla, uv + vec2(0.014, 0.004) * doble, nivel).rgb;
	color = mix(color, corrido, 0.45 * clamp(doble * 4.0, 0.0, 1.0));
	// los bordes, más oscuros (más mientras está borroso)
	float lejos = distance(uv, vec2(0.5));
	color *= 1.0 - smoothstep(0.3, 0.85, lejos) * (0.3 + 0.45 * borroso);
	// los párpados: tapan desde arriba y desde abajo
	float abierto = (1.0 - parpado) * 1.2;
	float borde = abs(uv.y - 0.5) * 2.0;
	float tapa = smoothstep(abierto - 0.12, abierto, borde);
	COLOR = vec4(mix(color, vec3(0.0), tapa), 1.0);
}
"""

var tiempo := 0.0
var activa := false
var jugador: CharacterBody3D
var _pivot: Node3D
var _camara: Camera3D
var _capa: CanvasLayer
var _efecto: ShaderMaterial
var _texto: Label
var _acostado: Transform3D
var _sentado: Transform3D
var _de_pie: Transform3D
var _con_vaiven := true
var sonados: Array[int] = []        # cuáles de SONIDOS ya sonaron
var _cama_en := Vector3.ZERO


# Empieza la introducción en ese mundo (principal.tscn).
static func empezar_en(mundo: Node) -> Node:
	var intro := Introduccion.new()
	intro.name = "introduccion"
	mundo.add_child(intro)
	intro.empezar()
	return intro


func empezar() -> void:
	jugador = get_parent().get_node_or_null("jugador")
	var cama: Node3D = get_parent().get_node_or_null("acto_1_objetos/cama")
	if jugador == null or cama == null:
		queue_free()
		return
	_pivot = jugador.camara_pivot
	_camara = _pivot.get_node("camara")
	_de_pie = _pivot.global_transform
	_calcular_poses(cama)
	_cama_en = cama.global_position + Vector3(0, 0.5, 0)
	_crear_bus_de_bostezos()
	var ajustes := get_node_or_null("/root/Ajustes")
	_con_vaiven = not (ajustes and ajustes.reducir_parpadeos)
	_crear_pantalla()
	activa = true
	tiempo = 0.0
	jugador.bloqueado = true
	var pensamientos := get_parent().get_node_or_null("pensamientos")
	if pensamientos and pensamientos.has_method("retrasar_primera_frase"):
		pensamientos.retrasar_primera_frase(DURACION + SEGUNDOS_HASTA_EL_SUSURRO)
	_aplicar()
	_registrar("introduccion", {"empieza": true})


# Acostado: la cabeza en la almohada (el lado de la cama más lejos de donde queda
# de pie), mirando el techo. Sentado: en el borde, mirando el cuarto.
func _calcular_poses(cama: Node3D) -> void:
	var largo := cama.global_basis.x.normalized()
	var de_pie_en := _de_pie.origin
	var centro := cama.global_position
	var hacia_los_pies := largo if (de_pie_en - centro).dot(largo) > 0.0 else -largo
	var cabeza := centro - hacia_los_pies * 0.72
	cabeza.y = centro.y + 0.95
	_acostado = Transform3D(Basis(), cabeza).looking_at(cabeza + Vector3.UP, hacia_los_pies)
	var sentado_en := centro + hacia_los_pies * 0.1
	sentado_en.y = centro.y + 1.25
	var mira := de_pie_en + (-_de_pie.basis.z) * 3.0
	mira.y = sentado_en.y - 0.35
	_sentado = Transform3D(Basis(), sentado_en).looking_at(mira, Vector3.UP)


func _process(delta: float) -> void:
	if not activa:
		return
	tiempo += delta
	_aplicar()
	if tiempo >= DURACION:
		terminar()


# Pone todo como va en este momento de la introducción.
func _aplicar() -> void:
	var t := tiempo
	# la cámara: acostado -> sentado -> de pie
	var pose: Transform3D = _acostado
	if t >= 5.0 and t < 9.0:
		pose = _acostado.interpolate_with(_sentado, _suave((t - 5.0) / 4.0))
	elif t >= 9.0:
		pose = _sentado.interpolate_with(_de_pie, _suave(clampf((t - 9.0) / 4.0, 0.0, 1.0)))
	# el mareo: un vaivén lento que se apaga al final
	var mareo := 0.0
	if _con_vaiven and t >= 4.0:
		mareo = clampf((t - 4.0) / 1.5, 0.0, 1.0) * (1.0 - clampf((t - 10.0) / 3.0, 0.0, 1.0))
	var inclinacion := deg_to_rad(MAREO_GRADOS) * mareo
	pose.basis = pose.basis * Basis(Vector3.FORWARD, sin(t * 1.2) * inclinacion) \
			* Basis(Vector3.RIGHT, sin(t * 0.8 + 1.0) * inclinacion * 0.5)
	_pivot.global_transform = pose
	_camara.transform = Transform3D.IDENTITY
	# los ojos y la vista
	_efecto.set_shader_parameter("parpado", _parpado(t))
	_efecto.set_shader_parameter("borroso", lerpf(1.0, 0.0, _suave(clampf((t - 2.0) / 11.0, 0.0, 1.0))))
	_efecto.set_shader_parameter("doble", (0.0 if not _con_vaiven else 1.0) * (1.0 - clampf((t - 5.0) / 7.0, 0.0, 1.0)) * clampf((t - 2.0) / 2.0, 0.0, 1.0))
	# lo que piensa
	_sonar_hasta(t)
	_texto.text = ""
	_texto.modulate.a = 0.0
	for frase in FRASES:
		if t >= frase[0] and t <= frase[1]:
			_texto.text = frase[2]
			_texto.modulate.a = minf(clampf((t - frase[0]) / 0.6, 0.0, 1.0), clampf((frase[1] - t) / 0.6, 0.0, 1.0))


# Los párpados: negro, dos parpadeos lentos y abiertos.
func _parpado(t: float) -> float:
	var puntos := [[0.0, 1.0], [1.5, 1.0], [2.5, 0.45], [2.9, 1.0], [3.8, 0.25], [4.1, 0.85], [5.0, 0.0]]
	for i in puntos.size() - 1:
		var a: Array = puntos[i]
		var b: Array = puntos[i + 1]
		if t < b[0]:
			return lerpf(a[1], b[1], _suave((t - a[0]) / (b[0] - a[0])))
	return 0.0


# El jugador toma el control: de pie, como empieza el juego.
func terminar() -> void:
	if not activa:
		return
	activa = false
	tiempo = DURACION
	_pivot.global_transform = _de_pie
	_pivot.rotation = Vector3.ZERO
	_camara.transform = Transform3D.IDENTITY
	jugador.bloqueado = false
	if _capa:
		_capa.queue_free()
	_quitar_bus_de_bostezos()
	_registrar("introduccion", {"termina": true})
	termino.emit()
	queue_free()


# ------------------------------------------------------------------
# los sonidos
# ------------------------------------------------------------------

# Hace sonar los que ya tocan (si se salta en el tiempo, los que quedaron atrás).
func _sonar_hasta(t: float) -> void:
	for i in SONIDOS.size():
		if i in sonados or t < SONIDOS[i][0]:
			continue
		sonados.append(i)
		_sonar(SONIDOS[i])


func _sonar(datos: Array) -> void:
	var stream: AudioStream = load(datos[1])
	if stream == null:
		return
	var es_bostezo: bool = datos[5]
	var sonido: Node
	if es_bostezo:
		# el bostezo sale de la propia cabeza: sin lugar en el cuarto
		var plano := AudioStreamPlayer.new()
		plano.bus = BUS_BOSTEZOS if AudioServer.get_bus_index(BUS_BOSTEZOS) >= 0 else &"Master"
		plano.volume_db = datos[2]
		plano.pitch_scale = datos[3]
		plano.stream = stream
		sonido = plano
	else:
		# la cama suena en la cama
		var en_3d := AudioStreamPlayer3D.new()
		en_3d.volume_db = datos[2]
		en_3d.pitch_scale = datos[3]
		en_3d.stream = stream
		en_3d.unit_size = 3.0
		sonido = en_3d
	sonido.name = "sonido_%s_%d" % [String(datos[1]).get_file().get_basename(), int(datos[0] * 10)]
	sonido.set_meta("segundo", datos[0])
	add_child(sonido)
	if sonido is AudioStreamPlayer3D:
		sonido.global_position = _cama_en
	sonido.play()
	var dura: float = datos[4]
	if dura > 0.0:
		get_tree().create_timer(dura, false).timeout.connect(func(): if is_instance_valid(sonido): sonido.stop())
	sonido.finished.connect(sonido.queue_free)


# Un bus con un filtro que deja pasar menos agudos: los bostezos suenan apagados.
func _crear_bus_de_bostezos() -> void:
	if AudioServer.get_bus_index(BUS_BOSTEZOS) >= 0:
		return
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, BUS_BOSTEZOS)
	AudioServer.set_bus_send(bus, &"Master")
	var filtro := AudioEffectLowPassFilter.new()
	filtro.cutoff_hz = CORTE_BOSTEZOS_HZ
	AudioServer.add_bus_effect(bus, filtro)


func _quitar_bus_de_bostezos() -> void:
	for hijo in get_children():
		if hijo is AudioStreamPlayer:
			hijo.stop()
	var bus := AudioServer.get_bus_index(BUS_BOSTEZOS)
	if bus >= 0:
		AudioServer.remove_bus(bus)


func _crear_pantalla() -> void:
	_capa = CanvasLayer.new()
	_capa.name = "pantalla_introduccion"
	_capa.layer = 6                       # encima de la interfaz (5), debajo del inventario y la pausa
	add_child(_capa)
	var vista := ColorRect.new()
	vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_efecto = ShaderMaterial.new()
	_efecto.shader = Shader.new()
	_efecto.shader.code = EFECTO
	vista.material = _efecto
	_capa.add_child(vista)
	_texto = Label.new()
	_texto.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_texto.anchor_left = 0.0
	_texto.anchor_right = 1.0
	_texto.offset_top = -190
	_texto.offset_bottom = -140
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_font_size_override("font_size", 28)
	_texto.add_theme_color_override("font_color", Color(0.93, 0.93, 0.9))
	_texto.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_texto.add_theme_constant_override("shadow_offset_y", 2)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_texto)


static func _suave(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
