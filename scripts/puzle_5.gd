extends Node3D

# Puzle 5: las dos capas (tarea 4.5, Acto III).
#
# El pasillo del hospital y el del apartamento ya no coinciden: hay paredes que
# solo existen en una de las dos capas. El camino real va desde el cuarto de TV
# y libros (piso 2) por el pasillo alto y el rellano, baja la escalera, cruza la
# cocina y llega al recibidor, a la puerta de entrada con las cartas sin abrir.
#
# - Empieza cuando la persona sale del cuarto de TV en el Acto III (después del
#   primer destello, cuarto_tv.gd).
# - Las capas se turnan (capa_real.forzar): por unos segundos domina el
#   apartamento y se ve el cable blanco del cargador sobre el piso, que marca el
#   camino real. Luego vuelve el hospital: el cable ya no se ve y hay que
#   recorrer el camino de memoria. Así una y otra vez. Los cambios son suaves; con
#   "Reducir parpadeos", más lentos.
# - Paredes del hospital: se ven solo cuando domina el hospital, pero no son de
#   verdad y se atraviesan. Están justo sobre el camino real.
# - Cosas del apartamento (cajas, un estante caído, bolsas): se ven solo cuando
#   domina el apartamento, pero chocan. Están en los caminos que el hospital
#   muestra libres.
# - Las voces gritan direcciones contradictorias ("Por aquí." / "No, por allá."),
#   desde lados opuestos: a veces la primera viene del lado correcto y a veces no.
#   Suenan al volver el hospital y cuando la persona choca con algo que no veía.
# - El Compañero se queda en la ventana grande donde sigue el camino (la del
#   rellano y, abajo, la de la cocina). No señala.
# - No se puede perder: si la persona se aleja mucho del camino, el apartamento
#   vuelve a dominar para que vea el cable otra vez.
# - Al llegar a las cartas se resuelve (con el Compañero: en el Acto III solo él
#   lleva adelante). Las paredes y las cosas se van, la capa vuelve a su vaivén y
#   aparece el Compañero en tamaño real (momentos.gd).
# - El cable sigue, después de las cartas, por el pasillo hasta debajo de la
#   puerta del dormitorio, donde está el celular del Acto III (puzle 6). Ese tramo
#   aparece al resolverlo (antes, la persona lo seguía sin pasar por las cartas). Se ve
#   durante todo el Acto III cuando domina el apartamento.
# - En el Acto III no se guarda a mitad (guardado.gd): al continuar, el puzle
#   empieza de nuevo.
# - Telemetría: cuánto tardó, cuántas veces chocó con algo que no veía y cuántas
#   veces se alejó del camino (solo si el equipo la encendió).
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const Superficie := preload("res://scripts/superficie.gd")

const PUZLE := "dos_capas"
const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
const SEGUNDOS_APARTAMENTO := 5.0       # cuánto domina el apartamento (después de llegar)
const SEGUNDOS_HOSPITAL := 20.0
const SEGUNDOS_CAMBIO := 1.2            # cuánto tarda en pasar de una capa a la otra
const SEGUNDOS_CAMBIO_SUAVE := 3.0      # con "Reducir parpadeos"
const LEJOS_DEL_CAMINO := 2.5           # metros: se perdió
const MINIMO_EN_EL_HOSPITAL := 4.0      # segundos antes de volver a mostrarle el camino
const LLEGAR := 0.9                     # metros de las cartas
const SEGUNDOS_PRIMERA_VOZ := 2.0       # después de que vuelve el hospital
const SEGUNDOS_SEGUNDA_VOZ := 3.0       # después de la primera
const SEGUNDOS_ENTRE_CHOQUES := 6.0     # para que las voces no suenen en cada choque
const SEGUNDOS_PARA_IRSE := 1.5         # las paredes y las cosas se disuelven al terminar
const SEGUNDOS_ANTES_DEL_COMPANERO := 2.0
const DELANTE_DE_LAS_CARTAS := 1.9      # metros al norte de la persona: ahí aparece el Compañero
# la capa real desde la que domina el apartamento (como el "real" del shader y los muebles)
const CASA_DESDE := 0.5
const CASA_HASTA := 0.85

# el camino real (por donde va el cable), en el plano. Piso 2: del enchufe del
# cuarto de TV, por debajo de su puerta, por el pasillo alto y el rellano hasta
# el descanso de la escalera.
const CAMINO_PISO_2 := [
	Vector2(5.92, 11.3), Vector2(5.75, 10.8), Vector2(5.95, 10.5), Vector2(6.5, 10.3), Vector2(6.6, 8.5),
	Vector2(6.65, 6.3), Vector2(7.5, 6.05), Vector2(9.0, 5.95), Vector2(10.4, 5.9), Vector2(11.0, 5.95),
]
# la escalera de caracol (blender_apartamento.py): el cable baja cerca del borde
# de afuera, pero por donde cabe una persona (la baranda está a 1,4 m del centro)
const ESCALERA := Vector2(12.25, 6.5)
const RADIO_CABLE := 1.0
const GRADOS_ARRIBA := 180.0            # donde termina la escalera, al oeste del centro
const GRADOS_ABAJO := -90.0             # donde empieza, al sur
const GRADOS_POR_TRAMO := 15.0
# piso 1: de la escalera, por debajo de la puerta del candado (rodeando su hoja
# abierta), la cocina y el recibidor hasta las cartas
const CAMINO_PISO_1 := [
	Vector2(11.4, 5.15), Vector2(11.25, 4.6), Vector2(11.2, 3.65), Vector2(10.2, 3.65), Vector2(8.0, 3.9), Vector2(7.85, 2.6),
	Vector2(7.2, 2.5), Vector2(6.6, 2.2), Vector2(6.55, 0.9), Vector2(6.75, 0.55),
]
const CARTAS := Vector2(6.75, 0.55)
# después de las cartas (solo el cable): por el pasillo, por debajo de la puerta
# del dormitorio, hasta la mesita del celular (momentos.gd)
const CABLE_HASTA_EL_CELULAR := [
	Vector2(6.45, 0.7), Vector2(6.4, 4.6), Vector2(6.4, 5.4), Vector2(6.45, 9.3), Vector2(7.5, 9.5),
	Vector2(7.9, 9.55), Vector2(10.0, 11.0), Vector2(10.3, 11.35),
]
# las paredes del hospital (no chocan): nombre, piso, centro, tamaño (ancho este-oeste, fondo norte-sur)
const PAREDES_DEL_HOSPITAL := [
	["pared_pasillo_alto", 2, Vector2(6.75, 8.0), Vector2(1.5, 0.12)],     # cierra el pasillo al salir del cuarto de TV
	["pared_rellano_entrada", 2, Vector2(7.5, 6.5), Vector2(0.12, 2.0)],  # tapa la entrada al rellano
	["pared_rellano", 2, Vector2(9.3, 5.75), Vector2(0.12, 1.5)],         # el hospital "manda" a rodear por el norte
	["pared_cocina", 1, Vector2(10.0, 4.15), Vector2(0.12, 1.7)],         # el hospital "manda" a rodear por el sur
	["pared_recibidor", 1, Vector2(6.575, 1.95), Vector2(1.15, 0.12)],    # las cartas, detrás de una pared
]
# las cosas del apartamento (chocan): nombre, piso, centro, tamaño, cómo se ven
const COSAS_DEL_APARTAMENTO := [
	["cajas_pasillo_alto", 2, Vector2(6.75, 4.6), Vector2(1.5, 0.7), "cajas"],
	["estante_caido", 2, Vector2(9.3, 7.3), Vector2(0.7, 1.4), "estante"],
	# bolsas de basura dispersas por la cocina, donde el hospital la muestra libre
	["bolsa_cocina_1", 1, Vector2(8.9, 1.3), Vector2(0.75, 0.75), "bolsas"],
	["bolsa_cocina_2", 1, Vector2(9.4, 2.6), Vector2(0.75, 0.75), "bolsas"],
	["bolsa_cocina_3", 1, Vector2(10.35, 1.3), Vector2(0.75, 0.75), "bolsas"],
	["bolsa_cocina_4", 1, Vector2(12.7, 1.6), Vector2(0.75, 0.75), "bolsas"],
	["bolsa_cocina_5", 1, Vector2(13.2, 3.2), Vector2(0.75, 0.75), "bolsas"],
]
const ALTO_COSAS := 1.0
const ALTO_PARED := 2.7
const VENTANA_ARRIBA := "ventana_rellano"
const VENTANA_ABAJO := "ventana_cocina"

@export var superficies: NodePath

var activo := false
var fase := ""                         # "apartamento" o "hospital"
var choques := 0
var perdidas := 0
var avance := 0                        # hasta qué punto del camino llegó
var camino: Array[Vector3] = []        # el camino hasta las cartas, en Godot
var indice_escalera := 0               # el primer punto del camino que está en la escalera
var cable: Node3D
var hasta_el_celular: Node3D   # el tramo del cable después de las cartas
var paredes: Node3D
var cosas: Node3D
var cuanto_se_ven := 0.0               # las paredes y las cosas (0 = no están; 1 = según la capa)

var _en_fase := 0.0
var _valor := 0.0                      # cuánto se fuerza la capa ahora
var _voces := []                       # [segundos que faltan, frase, paneo]
var _desde_el_choque := 100.0
var _empezo_en := 0.0
var _yendose := false
var _ventana := ""                     # la ventana donde se puso al Compañero


func _ready() -> void:
	add_to_group("puzle_5")
	add_to_group("restaurable")
	_armar_el_camino()
	_crear_cable()
	_crear_paredes()
	_crear_cosas()
	_actualizar_vista()


# Al continuar una partida guardada: si no estaba resuelto, empieza de nuevo.
func restaurar() -> void:
	if activo:
		_capa().soltar()
	activo = false
	fase = ""
	avance = 0
	_voces.clear()
	_yendose = false
	_ventana = ""
	cuanto_se_ven = 0.0
	_poner_choques(false)   # chocan de nuevo cuando empiece


func esta_resuelto() -> bool:
	return _estado().puzle_esta_resuelto(PUZLE)


func _physics_process(delta: float) -> void:
	if not activo:
		if _puede_empezar():
			empezar()
		return
	_desde_el_choque += delta
	_cambiar_la_capa(delta)
	_decir_las_voces(delta)
	var donde := _persona()
	if donde == Vector3.INF:
		return
	var cerca := _punto_mas_cercano(donde)
	if cerca.distancia < LEJOS_DEL_CAMINO:
		avance = maxi(avance, cerca.indice)
	_poner_al_companero()
	if fase == "hospital" and _en_fase >= MINIMO_EN_EL_HOSPITAL and cerca.distancia >= LEJOS_DEL_CAMINO and _en_un_piso(donde):
		perdidas += 1
		_registrar("dos_capas_perdida", {"veces": perdidas})
		_cambiar_fase("apartamento")
	if _en_un_piso(donde) and donde.y < 1.0 and Vector2(donde.x, donde.z).distance_to(_a_godot_2d(CARTAS)) <= LLEGAR:
		_resolver()


func _process(delta: float) -> void:
	if _yendose:
		cuanto_se_ven = maxf(cuanto_se_ven - delta / SEGUNDOS_PARA_IRSE, 0.0)
		if cuanto_se_ven == 0.0:
			_yendose = false
	_actualizar_vista()


# ------------------------------------------------------------------
# el puzle
# ------------------------------------------------------------------

func _puede_empezar() -> bool:
	var estado := _estado()
	if estado.acto != 3 or esta_resuelto():
		return false
	var cuarto := get_node_or_null("../cuarto_tv")
	if cuarto and cuarto.destello_activo:
		return false
	var donde := _persona()
	if donde == Vector3.INF:
		return false
	# todavía en el cuarto de TV
	var en_plano := Vector2(donde.x + CENTRO.x, CENTRO.y - donde.z)
	return not (donde.y > ALTO_PISO - 0.5 and cuarto and cuarto.CUARTO.has_point(en_plano))


func empezar() -> void:
	activo = true
	avance = 0
	choques = 0
	perdidas = 0
	_empezo_en = _ahora()
	_valor = _capa().capa
	cuanto_se_ven = 1.0
	_yendose = false
	_ventana = ""
	_poner_choques(true)
	_cambiar_fase("apartamento")
	_registrar("dos_capas_empezo", {})


func _cambiar_fase(nueva: String) -> void:
	fase = nueva
	_en_fase = 0.0
	_voces.clear()
	if fase == "hospital":
		# "Por aquí." y "No, por allá.", desde lados opuestos
		var lado := _lado_del_camino() * (1.0 if randf() < 0.5 else -1.0)
		_voces = [[SEGUNDOS_PRIMERA_VOZ, "a3_por_aqui", lado], [SEGUNDOS_PRIMERA_VOZ + SEGUNDOS_SEGUNDA_VOZ, "a3_por_alla", -lado]]


# La capa va hacia la fase de ahora, sin saltos. El tiempo de la fase cuenta
# desde que llegó.
func _cambiar_la_capa(delta: float) -> void:
	var objetivo := 1.0 if fase == "apartamento" else 0.0
	var segundos := SEGUNDOS_CAMBIO_SUAVE if _reducir_parpadeos() else SEGUNDOS_CAMBIO
	_valor = move_toward(_valor, objetivo, delta / segundos)
	_capa().forzar(_valor)
	if _valor != objetivo:
		return
	_en_fase += delta
	if fase == "apartamento" and _en_fase >= SEGUNDOS_APARTAMENTO:
		_cambiar_fase("hospital")
	elif fase == "hospital" and _en_fase >= SEGUNDOS_HOSPITAL:
		_cambiar_fase("apartamento")


func _decir_las_voces(delta: float) -> void:
	for voz in _voces.duplicate():
		voz[0] -= delta
		if voz[0] <= 0.0:
			_voces.erase(voz)
			_decir(voz[1], voz[2])


# Chocó con algo del apartamento que no veía.
func _al_chocar(cuerpo: Node3D, cosa: String) -> void:
	if not activo or not cuerpo.is_in_group("jugador"):
		return
	choques += 1
	_registrar("dos_capas_choque", {"cosa": cosa, "fase": fase})
	if _desde_el_choque >= SEGUNDOS_ENTRE_CHOQUES:
		_desde_el_choque = 0.0
		var lado := _lado_del_camino() * (1.0 if randf() < 0.5 else -1.0)
		_decir("a3_por_aqui" if choques % 2 == 1 else "a3_por_alla", lado)


func _resolver() -> void:
	activo = false
	_voces.clear()
	_capa().soltar()   # vuelve sola y suave al vaivén del Acto III
	_yendose = true
	_poner_choques(false)
	var companero := _companero()
	if companero:
		companero.volver_al_modo_automatico()
	_registrar("dos_capas_resuelto", {"segundos": snappedf(_ahora() - _empezo_en, 0.1), "choques": choques, "perdidas": perdidas})
	_estado().resolver_puzle(PUZLE, _estado().COMPANERO)
	await get_tree().create_timer(SEGUNDOS_ANTES_DEL_COMPANERO, false).timeout
	_aparecer_el_companero()


# El Compañero en tamaño real, en el recibidor, al norte de la persona (hacia el pasillo).
func _aparecer_el_companero() -> void:
	var momentos := get_tree().get_first_node_in_group("momentos")
	var donde := _persona()
	if momentos == null or donde == Vector3.INF:
		return
	var en_plano := Vector2(donde.x + CENTRO.x, CENTRO.y - donde.z)
	var lugar := _en_plano(6.75, minf(en_plano.y + DELANTE_DE_LAS_CARTAS, 4.4), 1, 0.0)
	lugar.y = donde.y - 0.05
	momentos.aparecer_en_tamano_real(lugar)


# El Compañero se queda en la ventana grande donde sigue el camino. Se lo manda
# solo al cambiar de tramo (si la historia lo lleva a otro lado, no se lo pisa).
func _poner_al_companero() -> void:
	var companero := _companero()
	var nombre := VENTANA_ARRIBA if avance < indice_escalera else VENTANA_ABAJO
	var ventana: Node3D = get_node(superficies).get_node_or_null(nombre)
	if companero and ventana and nombre != _ventana:
		_ventana = nombre
		companero.ir_a(ventana)


# De qué lado de la persona sigue el camino: -1 izquierda, 1 derecha (para el paneo).
func _lado_del_camino() -> float:
	var jugador: Node3D = get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		return 1.0
	var siguiente := camino[mini(avance + 2, camino.size() - 1)]
	var derecha := jugador.global_basis.x
	return 1.0 if (siguiente - jugador.global_position).dot(derecha) >= 0.0 else -1.0


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

# El cable se ve cuando domina el apartamento (todo el Acto III); las paredes del
# hospital, cuando domina el hospital; las cosas del apartamento, con el cable.
func _actualizar_vista() -> void:
	var real := smoothstep(CASA_DESDE, CASA_HASTA, _capa().capa) if _capa() else 0.0
	var en_el_acto_3: bool = _estado().acto == 3
	_mostrar(cable, real if en_el_acto_3 else 0.0)
	hasta_el_celular.visible = esta_resuelto()
	_mostrar(paredes, (1.0 - real) * cuanto_se_ven)
	_mostrar(cosas, real * cuanto_se_ven)


func _mostrar(nodo: Node3D, cuanto: float) -> void:
	nodo.visible = cuanto > 0.01
	if not nodo.visible:
		return
	for malla: GeometryInstance3D in nodo.find_children("*", "GeometryInstance3D", true, false):
		malla.transparency = 1.0 - cuanto


# Las cosas del apartamento chocan solo mientras el puzle está.
func _poner_choques(si: bool) -> void:
	for forma: CollisionShape3D in cosas.find_children("*", "CollisionShape3D", true, false):
		forma.set_deferred("disabled", not si)


func _armar_el_camino() -> void:
	camino.clear()
	for p in CAMINO_PISO_2:
		camino.append(_en_plano(p.x, p.y, 2, 0.0))
	indice_escalera = camino.size()
	var grados := GRADOS_ARRIBA
	while grados >= GRADOS_ABAJO - 0.01:
		var a := deg_to_rad(grados)
		var alto := ALTO_PISO * (grados - GRADOS_ABAJO) / (GRADOS_ARRIBA - GRADOS_ABAJO)
		camino.append(_en_plano(ESCALERA.x + RADIO_CABLE * cos(a), ESCALERA.y + RADIO_CABLE * sin(a), 1, alto))
		grados -= GRADOS_POR_TRAMO
	for p in CAMINO_PISO_1:
		camino.append(_en_plano(p.x, p.y, 1, 0.0))


# El cable del cargador: un tubo blanco y fino sobre el piso, como el del Acto II
# (celular.gd), con curvas suaves.
func _crear_cable() -> void:
	cable = Node3D.new()
	cable.name = "cable"
	add_child(cable)
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.96, 0.96, 0.95)
	blanco.roughness = 0.5
	var guia: Array[Vector3] = camino.duplicate()
	for p in CABLE_HASTA_EL_CELULAR:
		guia.append(_en_plano(p.x, p.y, 1, 0.0))
	var puntos: Array[Vector3] = [guia[0] + Vector3(0.0, 0.27, 0.0)]   # sale del enchufe
	var azar := RandomNumberGenerator.new()
	azar.seed = 1203
	var en_las_cartas := 0   # desde qué punto el cable sigue hacia el celular
	for i in guia.size() - 1:
		if i == camino.size() - 1:
			en_las_cartas = puntos.size() - 1
		var desde := guia[i]
		var hasta := guia[i + 1]
		var tramos := maxi(int(desde.distance_to(hasta) / 0.35), 1)
		var lado := Vector3(hasta.z - desde.z, 0.0, desde.x - hasta.x).normalized()
		for j in tramos:
			var t := float(j) / tramos
			puntos.append(desde.lerp(hasta, t) + lado * sin(t * PI) * azar.randf_range(-0.04, 0.04) + Vector3(0.0, 0.008, 0.0))
	puntos.append(guia[-1] + Vector3(0.0, 0.008, 0.0))
	# el tramo de las cartas al celular aparece solo al resolver el puzle: si no, se
	# veía seguir hacia el dormitorio desde el recibidor y la persona lo seguía sin
	# pasar por las cartas (el puzle no se resolvía)
	hasta_el_celular = Node3D.new()
	hasta_el_celular.name = "hasta_el_celular"
	cable.add_child(hasta_el_celular)
	for i in puntos.size() - 1:
		var tramo := MeshInstance3D.new()
		tramo.mesh = CylinderMesh.new()
		tramo.mesh.top_radius = 0.006
		tramo.mesh.bottom_radius = 0.006
		tramo.mesh.radial_segments = 6
		tramo.mesh.rings = 1
		tramo.mesh.height = puntos[i].distance_to(puntos[i + 1]) + 0.01
		tramo.mesh.material = blanco
		tramo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(hasta_el_celular if i >= en_las_cartas else cable).add_child(tramo)
		tramo.look_at_from_position((puntos[i] + puntos[i + 1]) / 2.0, puntos[i + 1], Vector3.UP if absf((puntos[i + 1] - puntos[i]).normalized().y) < 0.9 else Vector3.RIGHT)
		tramo.rotate_object_local(Vector3.RIGHT, PI / 2)   # el cilindro va a lo largo de su Y


# Las paredes del hospital: blancas, de piso a techo, sin choque.
func _crear_paredes() -> void:
	paredes = Node3D.new()
	paredes.name = "paredes_del_hospital"
	add_child(paredes)
	var blanco := _material(Color(0.9, 0.91, 0.92), 0.9)
	for dato in PAREDES_DEL_HOSPITAL:
		var tamano: Vector2 = dato[3]
		var pared := _caja(paredes, Vector3(tamano.x, ALTO_PARED, tamano.y), _en_plano(dato[2].x, dato[2].y, dato[1], ALTO_PARED / 2.0), blanco)
		pared.name = dato[0]
		# un zócalo gris, como las paredes del hospital
		_caja(pared, Vector3(tamano.x + 0.01, 0.12, tamano.y + 0.01), Vector3(0.0, 0.06 - ALTO_PARED / 2.0, 0.0), _material(Color(0.62, 0.64, 0.66), 0.7))


# Las cosas del apartamento: chocan, y un área un poco más grande avisa del choque.
func _crear_cosas() -> void:
	cosas = Node3D.new()
	cosas.name = "cosas_del_apartamento"
	add_child(cosas)
	for dato in COSAS_DEL_APARTAMENTO:
		var tamano: Vector2 = dato[3]
		var cuerpo := StaticBody3D.new()
		cuerpo.name = dato[0]
		cuerpo.position = _en_plano(dato[2].x, dato[2].y, dato[1], 0.0)
		cosas.add_child(cuerpo)
		var forma := CollisionShape3D.new()
		forma.shape = BoxShape3D.new()
		forma.shape.size = Vector3(tamano.x, ALTO_COSAS, tamano.y)
		forma.position.y = ALTO_COSAS / 2.0
		forma.disabled = true
		cuerpo.add_child(forma)
		var aviso := Area3D.new()
		aviso.name = "aviso"
		cuerpo.add_child(aviso)
		var forma_aviso := CollisionShape3D.new()
		forma_aviso.shape = BoxShape3D.new()
		forma_aviso.shape.size = Vector3(tamano.x + 0.3, ALTO_COSAS, tamano.y + 0.3)
		forma_aviso.position.y = ALTO_COSAS / 2.0
		aviso.add_child(forma_aviso)
		aviso.body_entered.connect(_al_chocar.bind(dato[0]))
		match dato[4]:
			"cajas":
				_cajas(cuerpo, tamano)
			"estante":
				_estante(cuerpo, tamano)
			"bolsas":
				_bolsas(cuerpo, tamano)


# Cajas de cartón apiladas, algunas abiertas.
func _cajas(padre: Node3D, tamano: Vector2) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 51
	var x := -tamano.x / 2.0
	while x < tamano.x / 2.0 - 0.2:
		var ancho := minf(azar.randf_range(0.4, 0.55), tamano.x / 2.0 - x)
		var alto := 0.0
		for piso in azar.randi_range(1, 2):
			var caja_alto := azar.randf_range(0.3, 0.45)
			var caja := _caja(padre, Vector3(ancho - 0.04, caja_alto, tamano.y - azar.randf_range(0.0, 0.15)),
					Vector3(x + ancho / 2.0, alto + caja_alto / 2.0, 0.0), _material(Color(0.55, 0.42, 0.28).lerp(Color(0.66, 0.52, 0.36), azar.randf()), 0.95))
			caja.rotation.y = azar.randf_range(-0.12, 0.12)
			alto += caja_alto
		x += ancho


# Un estante de madera caído, con libros desparramados.
func _estante(padre: Node3D, tamano: Vector2) -> void:
	var madera := _material(Color(0.4, 0.28, 0.18), 0.8)
	var estante := _caja(padre, Vector3(0.35, 0.3, tamano.y - 0.1), Vector3(0.0, 0.25, 0.0), madera)
	estante.rotation = Vector3(0.0, 0.25, 1.1)   # tumbado contra el piso
	var azar := RandomNumberGenerator.new()
	azar.seed = 52
	for i in 9:
		var libro := _caja(padre, Vector3(0.15, 0.04, 0.22), Vector3(azar.randf_range(-0.3, 0.3), 0.02 + (i % 3) * 0.04,
				azar.randf_range(-tamano.y / 2.0 + 0.1, tamano.y / 2.0 - 0.1)), _material(Color.from_hsv(azar.randf(), 0.4, 0.45), 0.9))
		libro.rotation.y = azar.randf_range(-PI, PI)


# Una bolsa de basura tirada, con algo de ropa al lado. Mate (si brilla parece una
# bola), aplastada y torcida, cada una distinta, con el cuello del nudo blanco.
func _bolsas(padre: Node3D, tamano: Vector2) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(padre.name)
	var plastico := [_material(Color(0.13, 0.13, 0.14), 0.85), _material(Color(0.16, 0.17, 0.2), 0.85), _material(Color(0.2, 0.21, 0.19), 0.85)]
	var material: Material = plastico[azar.randi() % plastico.size()]
	var radio := minf(azar.randf_range(0.26, 0.34), minf(tamano.x, tamano.y) / 2.5)
	var bolsa := Node3D.new()
	bolsa.rotation = Vector3(azar.randf_range(-0.15, 0.15), azar.randf_range(-PI, PI), azar.randf_range(-0.15, 0.15))
	padre.add_child(bolsa)
	# el cuerpo: más ancho abajo, donde se asienta, y más angosto arriba
	var abajo := MeshInstance3D.new()
	abajo.mesh = SphereMesh.new()
	abajo.mesh.radius = radio
	abajo.mesh.height = radio * 2.0
	abajo.mesh.material = material
	abajo.scale = Vector3(azar.randf_range(1.0, 1.25), azar.randf_range(0.55, 0.7), azar.randf_range(0.85, 1.1))
	abajo.position.y = radio * abajo.scale.y * 0.85
	bolsa.add_child(abajo)
	var arriba := MeshInstance3D.new()
	arriba.mesh = SphereMesh.new()
	arriba.mesh.radius = radio * 0.7
	arriba.mesh.height = radio * 1.4
	arriba.mesh.material = material
	arriba.scale = Vector3(azar.randf_range(0.8, 1.0), azar.randf_range(0.7, 0.9), azar.randf_range(0.8, 1.0))
	arriba.position = Vector3(azar.randf_range(-0.05, 0.05), abajo.position.y + radio * 0.45, azar.randf_range(-0.05, 0.05))
	bolsa.add_child(arriba)
	# el nudo: el cuello retorcido (blanco) y las dos puntas del plástico
	var cuello := MeshInstance3D.new()
	cuello.mesh = CylinderMesh.new()
	cuello.mesh.top_radius = 0.035
	cuello.mesh.bottom_radius = 0.07
	cuello.mesh.height = 0.1
	cuello.mesh.material = _material(Color(0.92, 0.92, 0.9), 0.8)
	cuello.position = arriba.position + Vector3(0, radio * 0.55, 0)
	bolsa.add_child(cuello)
	for lado in [-1.0, 1.0]:
		var punta := MeshInstance3D.new()
		punta.mesh = BoxMesh.new()
		punta.mesh.size = Vector3(0.1, 0.012, 0.05)
		punta.mesh.material = material
		punta.position = cuello.position + Vector3(lado * 0.05, 0.06, 0)
		punta.rotation.z = lado * 0.6
		bolsa.add_child(punta)
	# ropa tirada al lado
	var ropa := _caja(padre, Vector3(azar.randf_range(0.3, 0.4), 0.03, azar.randf_range(0.25, 0.32)),
			Vector3(azar.randf_range(-0.15, 0.15), 0.015, azar.randf_range(-0.15, 0.15)), _material(Color.from_hsv(azar.randf(), 0.3, 0.45), 0.95))
	ropa.rotation.y = azar.randf_range(-PI, PI)


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

# El punto del camino más cercano a la persona y a qué distancia está (en el mismo piso).
func _punto_mas_cercano(donde: Vector3) -> Dictionary:
	var mejor := {"indice": 0, "distancia": INF}
	for i in camino.size() - 1:
		var a := camino[i]
		var b := camino[i + 1]
		var t := clampf((donde - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
		var p := a.lerp(b, t)
		if absf(p.y - donde.y) > 1.0:
			continue
		var distancia := Vector2(p.x, p.z).distance_to(Vector2(donde.x, donde.z))
		if distancia < mejor.distancia:
			mejor = {"indice": i + 1 if t > 0.5 else i, "distancia": distancia}
	return mejor


# true si la persona está en el piso 1 o en el 2 (no en la escalera).
func _en_un_piso(donde: Vector3) -> bool:
	return donde.y < 0.5 or absf(donde.y - ALTO_PISO) < 0.5


func _persona() -> Vector3:
	var jugador: Node3D = get_tree().get_first_node_in_group("jugador")
	return jugador.global_position if jugador else Vector3.INF


func _caja(padre: Node3D, tamano: Vector3, en: Vector3, material: Material) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = tamano
	malla.mesh.material = material
	malla.position = en
	padre.add_child(malla)
	return malla


func _material(color: Color, rugosidad: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rugosidad
	return material


static func _en_plano(x: float, y: float, piso: int, alto: float) -> Vector3:
	return Vector3(x - CENTRO.x, alto + (ALTO_PISO if piso == 2 else 0.0), CENTRO.y - y)


static func _a_godot_2d(p: Vector2) -> Vector2:
	return Vector2(p.x - CENTRO.x, CENTRO.y - p.y)


func _reducir_parpadeos() -> bool:
	var ajustes := get_node_or_null("/root/Ajustes")
	return ajustes != null and ajustes.reducir_parpadeos


func _decir(id: String, paneo: float) -> void:
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir(id, {"paneo": paneo * randf_range(0.6, 1.0)})


func _capa() -> Node:
	return get_tree().get_first_node_in_group("capa_real")


func _companero() -> Node:
	return get_tree().get_first_node_in_group("companero")


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
