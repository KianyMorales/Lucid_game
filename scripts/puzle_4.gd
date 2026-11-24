extends Node3D

# Puzle 4: el cuadro que cambia de lugar (tarea 3.8), en el piso 2. El pasillo
# tiene cinco puertas iguales y solo una lleva adelante: la tercera a la izquierda
# (el cuarto de la TV y los libros). Las otras cuatro dan a cuartos sin salida.
#
# - Camino del Compañero: el cuadro (cuadro_movil.gd) empieza en el pasillo.
#   Cuando la persona lo encuentra en un cuarto, el cuadro se desvanece y se
#   esconde en otro cuarto del piso 2 (en el pasillo, al salir), y donde estuvo la pintura blanca se descascara y deja ver
#   un pedazo del papel tapiz con parte de un dibujo. Hay que buscarlo cuarto por
#   cuarto; el ático y el cuarto vacío empiezan a oscuras.
#   Cada pedazo se toma con E y queda en el inventario (todos en una casilla, con
#   un contador: 2/4). Desde el inventario se abre el plano (del piso 1) para
#   armarlo con los pedazos que ya se tomaron. Los
#   pedazos se arrastran con el mouse a su hueco y algunos llegan girados (se
#   giran: con las flechas se elige uno y con R se gira; también con la rueda o clic derecho). Cuando los cuatro están bien
#   puestos, aparece la marca: la planta marchita de la sala. En su tierra hay una
#   llave pequeña que abre la tercera puerta a la izquierda (en la mano, con E).
#   Mirar cuál puerta no abre no alcanza: hace falta la llave.
#   El Compañero aparece en el vidrio del cuadro y mira hacia donde quedó el
#   último pedazo; en el chat, la ayuda por niveles (companero_dialogos.gd).
# - Camino de las voces que ayudan: "No hace falta salir de aquí. Sigue mi voz."
#   Un susurro ("Por aquí...") va unos pasos por delante, por un camino largo
#   por el pasillo y el rellano (el "azul"), y termina en la puerta correcta: al
#   llegar al final, queda sin llave. Desde que se lo sigue de verdad (hasta el
#   fondo del pasillo y de vuelta), la pared queda blanca: no aparecen más
#   pedazos. Lo que se siguió del azul no cuenta si después se sigue el "rojo"
#   (los dos empiezan casi en el mismo lugar).
# - Camino de las voces que confunden: "No, por aquí. Ven conmigo." Otro susurro
#   ("Es por acá...") da la vuelta y regresa al comienzo (el "rojo"); al llegar,
#   el cuadro ya cambió de lugar otra vez. Se puede volver a intentar.
# Antes eran dos líneas pintadas en el piso (azul y roja); desde el 19/11/2026
# los caminos son invisibles y guían las voces: cada susurro suena desde el
# próximo punto del camino, y su texto aparece donde suena (pensamientos.gd).
#
# El puzle se resuelve recién al entrar al cuarto de TV y libros, con el camino
# con el que se abrió la puerta: ahí termina el Acto II (cuarto_tv.gd).
# Las voces suenan la primera vez que se entra al pasillo en el Acto II.
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const Cuadro := preload("res://scripts/cuadro_movil.gd")

const PUZLE := "cuadro"
const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
const PEDAZOS := 4
const CERCA := 0.6                 # metros: qué tan cerca hay que pasar de cada punto del camino
const SEGUNDOS_ENTRE_VOCES := 4.0
# desde qué punto del camino azul cuenta que la está siguiendo: bajó por el pasillo
# hasta el fondo y volvió por el otro lado (nadie hace eso sin querer)
const SIGUIENDO_LA_AZUL := 5
# desde qué punto del camino rojo cuenta que lo está siguiendo: lo que llevaba
# del azul no vale (al empezar, las dos pasan cerca)
const SIGUIENDO_LA_ROJA := 2
# los caminos de las voces (invisibles): los puntos por los que pasan, en orden
const LINEA_AZUL := [
	Vector2(7.3, 6.3), Vector2(6.55, 6.3), Vector2(6.55, 0.8), Vector2(7.2, 0.8), Vector2(7.2, 5.6),
	Vector2(10.2, 5.6), Vector2(10.2, 7.6), Vector2(6.55, 7.6), Vector2(6.55, 10.5), Vector2(6.25, 10.5),
]
const LINEA_ROJA := [
	Vector2(7.3, 6.7), Vector2(6.95, 6.7), Vector2(6.95, 11.5), Vector2(7.25, 11.5), Vector2(7.25, 7.0),
	Vector2(7.3, 6.7),
]
# las voces que guían: cada cuánto susurran desde el próximo punto del camino,
# a qué altura y desde qué distancia se las tiene en cuenta (si está lejos, callan)
const SEGUNDOS_ENTRE_SUSURROS := 4.0
const DESFASE_ROJO := 2.0          # así no suenan las dos encima
const SEGUNDOS_ANTES_DE_GUIAR := 3.0   # después de la primera frase de cada voz
const ALTO_SUSURRO := 1.4
const LEJOS_SUSURRO := 14.0
const SUSURRO_GUIA := {"azul": "a2_por_aqui", "roja": "a2_es_por_aca"}
# los cuartos que empiezan a oscuras en el Acto II (los focos de luces/piso_2)
const A_OSCURAS := ["atico", "atico_fondo", "cuarto_vacio"]
# el plano que se arma con los pedazos: el piso 1 (como en blender_apartamento.py),
# con la marca en la planta marchita de la sala, donde está escondida la llave
const CUARTOS := [
	Rect2(0.0, 0.0, 6.0, 5.0), Rect2(0.0, 5.0, 3.0, 4.0), Rect2(6.0, 0.0, 1.5, 12.0), Rect2(7.5, 0.0, 6.5, 5.0),
	Rect2(7.5, 5.0, 3.0, 3.0), Rect2(10.5, 5.0, 3.5, 3.0), Rect2(3.0, 5.0, 3.0, 2.5), Rect2(3.0, 7.5, 3.0, 1.5),
	Rect2(0.0, 9.0, 6.0, 3.0), Rect2(7.5, 8.0, 6.5, 4.0),
]
const PLANTA := Vector2(0.5, 0.5)   # la planta marchita (acto_1_objetos.gd)
const LLAVE := "llave_tv"
# en el inventario, cada pedazo tomado es un objeto: pedazo_plano_1 ... pedazo_plano_4
# (objetos.gd los junta en una sola casilla)
const OBJETO_PEDAZO := "pedazo_plano_%d"
const TEXTO_PEDAZO_TOMADO := "Un pedazo del plano (%d/%d)."
const TEXTO_PLANTA := "Una planta marchita. La tierra está seca."
const TEXTO_LLAVE := "Entre la tierra seca hay una llave pequeña."
const PIXELES_POR_METRO := 32
const MARGEN := Vector2i(32, 64)              # así el plano queda cuadrado (512 x 512) y los pedazos se pueden girar
# en qué orden aparecen los pedazos (qué cuarta parte del plano es cada uno) y
# cuántas vueltas de 90 grados llega girado cada uno
const ORDEN_DE_PEDAZOS := [Vector2i(1, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 0)]
const GIRO_INICIAL := [0, 2, 0, 1]
# los huecos del plano armado, en orden: arriba a la izquierda, arriba a la derecha, abajo...
const HUECOS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]

@export var cuadro: NodePath
@export var puerta: NodePath
@export var companero: NodePath

var pedazos := 0                   # cuántos aparecieron en la pared (los tomados: tomados())
var lugares_de_pedazos: Array[int] = []   # en qué lugar del cuadro (cuadro_movil.gd) quedó cada uno
var pared_blanca := false          # siguió la voz del camino azul: no aparecen más pedazos
var plano: Image                   # sin la marca: la marca aparece solo con el plano bien armado
# el rompecabezas: en qué hueco está cada pedazo (-1 = suelto) y cuánto está girado
var en_hueco: Array[int] = [-1, -1, -1, -1]
var giro: Array[int] = []
var seleccionado := -1
var visor_abierto := false
var llave_escondida := false      # el plano ya está armado: la llave está en la planta
var llave_encontrada := false     # y ya la sacó de la tierra
var camino_elegido := ""          # con qué camino se abrió la puerta (el puzle se resuelve al entrar)

var _avance := {"azul": 0, "roja": 0}
var _voces_dichas := false
var _roja_dicha := false
var _espera_guia := {"azul": 0.0, "roja": DESFASE_ROJO}
var _ultimo_pedazo := -1           # el lugar donde quedó el último pedazo
var _visor: CanvasLayer
var _huecos: Array[TextureRect] = []
var _sueltos: HBoxContainer
var _visor_texto: Label


func _ready() -> void:
	add_to_group("puzle_4")
	giro.assign(GIRO_INICIAL)
	plano = dibujar_plano(false)
	_crear_visor()
	_cuadro().cambio_de_lugar.connect(_al_cambiar_el_cuadro)
	get_node(puerta).abierta_con_llave.connect(_al_abrir_con_llave)
	_estado().acto_cambio.connect(_al_cambiar_de_acto)
	_estado().objetos_cambio.connect(_actualizar_visor)
	add_to_group("restaurable")


# Al continuar una partida guardada (guardado.gd): los cuartos vuelven a estar a
# oscuras si está en el Acto II sin resolverlo. La puerta la pone el guardado, y
# el avance (los pedazos, el plano, los caminos de las voces) lo pone poner_avance().
func restaurar() -> void:
	_al_cambiar_de_acto(_estado().acto)


# Lo que se guarda del avance a medias (guardado.gd), para que al continuar no se
# pierda nada: el cuadro, los pedazos y dónde quedaron, el plano y los caminos de las voces.
func datos_guardado() -> Dictionary:
	return {
		"cuadro": _cuadro().datos_guardado(),
		"pedazos": lugares_de_pedazos.duplicate(),
		"ultimo_pedazo": _ultimo_pedazo,
		"en_hueco": en_hueco.duplicate(),
		"giro": giro.duplicate(),
		"llave_escondida": llave_escondida,
		"llave_encontrada": llave_encontrada,
		"pared_blanca": pared_blanca,
		"avance": _avance.duplicate(),
		"voces_dichas": _voces_dichas,
		"camino_elegido": camino_elegido,
	}


func poner_avance(datos: Dictionary) -> void:
	if not _activo():
		return
	if datos.get("cuadro") is Dictionary:
		_cuadro().poner_como_estaba(datos.cuadro)
	var lugares: Array = datos.get("pedazos", []) if datos.get("pedazos") is Array else []
	for numero in mini(lugares.size(), PEDAZOS):
		lugares_de_pedazos.append(int(lugares[numero]))
	pedazos = lugares_de_pedazos.size()
	_ultimo_pedazo = int(datos.get("ultimo_pedazo", -1))
	for lista in [["en_hueco", en_hueco], ["giro", giro]]:
		var guardada = datos.get(lista[0])
		if guardada is Array and guardada.size() == PEDAZOS:
			for i in PEDAZOS:
				lista[1][i] = int(guardada[i])
	# partidas de antes de tomar los pedazos a mano: el que ya estaba puesto en el
	# plano cuenta como tomado
	for numero in pedazos:
		if en_hueco[numero] >= 0 and not tiene_pedazo(numero):
			_estado().dar_objeto(OBJETO_PEDAZO % (numero + 1))
	# los pedazos que siguen en la pared se pintan como llegaron (girados como al principio)
	for numero in pedazos:
		_pintar_pedazo(lugares_de_pedazos[numero], numero)
	pared_blanca = datos.get("pared_blanca", false) == true
	if datos.get("avance") is Dictionary:
		for color in _avance:
			_avance[color] = int(datos.avance.get(color, 0))
	_voces_dichas = datos.get("voces_dichas", false) == true
	_roja_dicha = _voces_dichas
	camino_elegido = str(datos.get("camino_elegido", ""))
	if datos.get("llave_escondida", false) == true:
		if datos.get("llave_encontrada", false) == true:
			llave_escondida = true
			llave_encontrada = true
		else:
			_esconder_la_llave()
	_actualizar_visor()
	_actualizar_gesto()


func esta_resuelto() -> bool:
	return _estado().puzle_esta_resuelto(PUZLE)


func _activo() -> bool:
	return _estado().acto == 2 and not esta_resuelto()


func _al_cambiar_de_acto(numero: int) -> void:
	if numero != 2 or esta_resuelto():
		return
	_actualizar_gesto()
	for nombre in A_OSCURAS:
		var foco := get_node_or_null("../luces/piso_2/" + nombre)
		if foco:
			foco.encendido = false


func _process(_delta: float) -> void:
	# mientras se arma el plano, el puntero se ve siempre (también al volver de la pausa)
	if visor_abierto and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if not _activo():
		return
	if not _voces_dichas and _cuadro().persona_en_el_pasillo():
		_voces_dichas = true
		_decir("a2_sigue_mi_voz")
		_espera_guia.azul = SEGUNDOS_ANTES_DE_GUIAR
		get_tree().create_timer(SEGUNDOS_ENTRE_VOCES).timeout.connect(_voz_del_camino_rojo)
	var donde := _persona_en_plano()
	_seguir("azul", LINEA_AZUL, donde)
	_seguir("roja", LINEA_ROJA, donde)
	_guiar("azul", LINEA_AZUL, donde, delta)
	if _roja_dicha:
		_guiar("roja", LINEA_ROJA, donde, delta)


func _voz_del_camino_rojo() -> void:
	if _activo():
		_roja_dicha = true
		_decir("a2_ven_conmigo")
		_espera_guia.roja = SEGUNDOS_ANTES_DE_GUIAR


# La voz de un camino susurra cada tanto desde el próximo punto, mientras la
# persona está en el piso 2 y la puerta sigue cerrada (con el texto donde suena).
func _guiar(color: String, puntos: Array, donde: Vector2, delta: float) -> void:
	_espera_guia[color] = maxf(_espera_guia[color] - delta, 0.0)
	if _espera_guia[color] > 0.0 or not _voces_dichas or camino_elegido != "":
		return
	var punto: Vector2 = puntos[mini(_avance[color], puntos.size() - 1)]
	if donde.distance_to(punto) > LEJOS_SUSURRO:
		return   # lejos: calla, y susurra apenas vuelve a estar cerca
	_espera_guia[color] = SEGUNDOS_ENTRE_SUSURROS
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir(SUSURRO_GUIA[color], {"en": lugar_del_susurro(color), "guia": true})


# Desde dónde susurra ahora la voz de ese camino: su próximo punto, a la altura de la cabeza.
func lugar_del_susurro(color: String) -> Vector3:
	var puntos: Array = LINEA_AZUL if color == "azul" else LINEA_ROJA
	var punto: Vector2 = puntos[mini(_avance[color], puntos.size() - 1)]
	return Vector3(punto.x - CENTRO.x, ALTO_PISO + ALTO_SUSURRO, CENTRO.y - punto.y)


# Avanza en un camino si la persona pasa cerca del próximo punto.
func _seguir(color: String, puntos: Array, donde: Vector2) -> void:
	var siguiente: int = _avance[color]
	if siguiente >= puntos.size() or donde.distance_to(puntos[siguiente]) > CERCA:
		return
	_avance[color] = siguiente + 1
	_guardar("linea_" + color)
	# ya la está siguiendo (bajó por el pasillo y volvió): desde ahora la pared queda blanca
	if color == "azul" and _avance[color] >= SIGUIENDO_LA_AZUL:
		pared_blanca = true
	# sigue la roja: lo que llevaba de la azul no cuenta
	if color == "roja" and _avance[color] >= SIGUIENDO_LA_ROJA:
		_avance.azul = 0
	if _avance[color] < puntos.size():
		return
	_avance[color] = 0
	_registrar("linea_seguida", {"color": color})
	if color == "azul":
		_llegar_por_la_linea_azul()
	else:
		# volvió al comienzo: el cuadro ya cambió de lugar otra vez
		_estado().resolver_puzle(PUZLE, _estado().VOCES_CONFUNDEN)
		_cuadro().cambiar()


func avance(color: String) -> int:
	return _avance[color]


# El camino azul lleva a la puerta y la deja sin llave: el camino largo, sin aprender nada.
func _llegar_por_la_linea_azul() -> void:
	if not get_node(puerta).con_llave:
		return   # ya estaba abierta (con la llave o por una vuelta anterior)
	if camino_elegido == "":
		camino_elegido = _estado().VOCES_AYUDAN
	get_node(puerta).desbloquear(false)
	_decir("aqui_estas_bien")


# Con el Compañero: la puerta se abre con la llave de la planta (en la mano).
func _al_abrir_con_llave(objeto: String) -> void:
	if objeto == LLAVE and camino_elegido == "":
		camino_elegido = _estado().COMPANERO


# La persona entra al cuarto de TV y libros (cuarto_tv.gd): el puzle se resuelve
# por el camino con el que se abrió la puerta y empieza el Acto III. Devuelve true
# si se resolvió ahora.
func entrar_al_cuarto() -> bool:
	if _estado().acto != 2 or esta_resuelto() or camino_elegido == "":
		return false
	_resolver(camino_elegido)
	return true


func _resolver(camino: String) -> void:
	if esta_resuelto():
		return
	_companero().quitar_gesto(_cuadro().vidrio)
	_estado().resolver_puzle(PUZLE, camino)
	# los pedazos del plano ya no sirven: salen del inventario
	for numero in PEDAZOS:
		_estado().quitar_objeto(OBJETO_PEDAZO % (numero + 1))


# ------------------------------------------------------------------
# el camino del Compañero: los pedazos del plano y el rompecabezas
# ------------------------------------------------------------------

func _al_cambiar_el_cuadro(_lugar: int, anterior: int) -> void:
	if not _activo() or pared_blanca or pedazos >= PEDAZOS:
		_actualizar_gesto()
		return
	_pintar_pedazo(anterior, pedazos)
	lugares_de_pedazos.append(anterior)
	pedazos += 1
	_ultimo_pedazo = anterior
	_actualizar_gesto()
	_registrar("pedazo_del_plano", {"numero": pedazos, "cuarto": Cuadro.LUGARES[anterior][0]})


# ¿Ya tomó ese pedazo (está en el inventario)?
func tiene_pedazo(numero: int) -> bool:
	return numero >= 0 and numero < PEDAZOS and _estado().tiene_objeto(OBJETO_PEDAZO % (numero + 1))


# Cuántos pedazos tomó: el contador del inventario (2/4).
func tomados() -> int:
	var cuantos := 0
	for numero in PEDAZOS:
		if tiene_pedazo(numero):
			cuantos += 1
	return cuantos


# Toma el pedazo de la pared (con E): sale de la pared y queda en el inventario.
func tomar_pedazo(numero: int) -> void:
	if numero < 0 or numero >= pedazos or tiene_pedazo(numero):
		return
	var en_la_pared := get_node_or_null("pedazo_%d" % (numero + 1))
	if en_la_pared:
		remove_child(en_la_pared)
		en_la_pared.queue_free()
	_estado().dar_objeto(OBJETO_PEDAZO % (numero + 1))
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		var texto: String = TEXTO_PEDAZO_TOMADO % [tomados(), PEDAZOS]
		interfaz.avisar(texto + " " + Objetos.como_usar(OBJETO_PEDAZO % (numero + 1)), Objetos.SEGUNDOS_AVISO_USAR)
	_registrar("pedazo_tomado", {"numero": numero + 1, "tomados": tomados()})
	_guardar("pedazo_tomado")


# Pone el pedazo en un hueco (si había otro, ese queda suelto).
func colocar(pedazo: int, hueco: int) -> void:
	if not tiene_pedazo(pedazo) or hueco < 0 or hueco >= HUECOS.size():
		return
	var otro := en_hueco.find(hueco)
	if otro >= 0:
		en_hueco[otro] = -1
	en_hueco[pedazo] = hueco
	seleccionado = -1
	_despues_de_mover()


func soltar(pedazo: int) -> void:
	en_hueco[pedazo] = -1
	_despues_de_mover()


# Gira el pedazo 90 grados.
func girar(pedazo: int) -> void:
	if not tiene_pedazo(pedazo):
		return
	giro[pedazo] = (giro[pedazo] + 1) % 4
	_despues_de_mover()


# Los cuatro pedazos, cada uno en su hueco y derecho.
func esta_armado() -> bool:
	if tomados() < PEDAZOS:
		return false
	for pedazo in PEDAZOS:
		if en_hueco[pedazo] < 0 or HUECOS[en_hueco[pedazo]] != ORDEN_DE_PEDAZOS[pedazo] or giro[pedazo] != 0:
			return false
	return true


func _despues_de_mover() -> void:
	_actualizar_visor()
	_guardar("plano")
	if _activo() and not pared_blanca and esta_armado() and not llave_escondida:
		_registrar("plano_armado", {})
		_esconder_la_llave()


# Con el plano armado, en la tierra de la planta marchita (en la sala) hay una
# llave: la planta pasa a decir "[E] Buscar en la tierra".
func _esconder_la_llave() -> void:
	llave_escondida = true
	var planta := _planta()
	if planta == null:
		return
	planta.texto_pista = "[E] Buscar en la tierra"
	planta.descripcion = TEXTO_LLAVE
	planta.mirado.connect(_al_buscar_en_la_tierra, CONNECT_ONE_SHOT)


func _al_buscar_en_la_tierra() -> void:
	var planta := _planta()
	planta.texto_pista = "[E] Mirar"
	planta.descripcion = TEXTO_PLANTA
	llave_encontrada = true
	_estado().dar_objeto(LLAVE)
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		interfaz.avisar(TEXTO_LLAVE + " " + Objetos.como_usar(LLAVE), Objetos.SEGUNDOS_AVISO_USAR)
	_registrar("objeto_tomado", {"objeto": LLAVE})


func _planta() -> Node:
	return get_node_or_null("../acto_1_objetos/planta_marchita")


# El Compañero, en el vidrio del cuadro, mira hacia donde quedó el último pedazo
# (a un lado o al otro de la imagen). Si todavía no hay pedazos, o el pedazo está
# de frente o detrás, mira hacia abajo: a la pared, debajo del cuadro.
func _actualizar_gesto() -> void:
	var vidrio: Node3D = _cuadro().vidrio
	if not _activo():
		_companero().quitar_gesto(vidrio)
		return
	_companero().poner_gesto(vidrio, gesto_hacia_el_pedazo())


func gesto_hacia_el_pedazo() -> String:
	if _ultimo_pedazo < 0:
		return "mirar_abajo"
	var cuadro_en: Transform3D = Cuadro.transform_de(_cuadro().lugar)
	var hacia: Vector3 = Cuadro.transform_de(_ultimo_pedazo).origin - cuadro_en.origin
	var de_lado := hacia.normalized().dot(cuadro_en.basis.x)
	if absf(de_lado) < 0.5:
		return "mirar_abajo"
	return "mirar_derecha" if de_lado > 0.0 else "mirar_izquierda"


# ------------------------------------------------------------------
# las imágenes: el plano, los pedazos y el plano armado
# ------------------------------------------------------------------

# El plano del piso 1, dibujado como en un papel tapiz viejo. Con marca: la
# planta marchita de la sala con una cruz roja (solo se ve con el plano armado).
static func dibujar_plano(con_marca: bool) -> Image:
	var ancho := 14 * PIXELES_POR_METRO + MARGEN.x * 2
	var alto := 12 * PIXELES_POR_METRO + MARGEN.y * 2
	var imagen := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0.86, 0.8, 0.66))
	for y in range(8, alto, 24):   # flores tenues del papel tapiz
		for x in range(8 + (floori(y / 24.0) % 2) * 12, ancho, 24):
			imagen.fill_rect(Rect2i(x, y, 4, 4), Color(0.8, 0.68, 0.6))
	var linea := Color(0.3, 0.22, 0.16)
	for cuarto_del_plano: Rect2 in CUARTOS:
		var r := _a_pixeles(cuarto_del_plano)
		for borde in [Rect2i(r.position.x, r.position.y, r.size.x, 3), Rect2i(r.position.x, r.end.y - 3, r.size.x, 3),
				Rect2i(r.position.x, r.position.y, 3, r.size.y), Rect2i(r.end.x - 3, r.position.y, 3, r.size.y)]:
			imagen.fill_rect(borde, linea)
	if con_marca:
		# la planta (una maceta con hojas) y una cruz roja encima
		var centro := _a_pixel(PLANTA) + Vector2i(6, -6)
		imagen.fill_rect(Rect2i(centro.x - 7, centro.y, 14, 12), Color(0.55, 0.35, 0.26))
		for hoja in [Vector2i(-9, -10), Vector2i(0, -14), Vector2i(9, -10)]:
			imagen.fill_rect(Rect2i(centro.x + hoja.x - 2, centro.y + hoja.y, 4, 12), Color(0.45, 0.4, 0.22))
		var rojo := Color(0.75, 0.15, 0.12)
		for i in range(-16, 17):
			imagen.fill_rect(Rect2i(centro.x + i - 2, centro.y + i - 2, 5, 5), rojo)
			imagen.fill_rect(Rect2i(centro.x + i - 2, centro.y - i - 2, 5, 5), rojo)
	return imagen


static func _a_pixel(en_plano: Vector2) -> Vector2i:
	return Vector2i(MARGEN.x + int(en_plano.x * PIXELES_POR_METRO), MARGEN.y + int((12.0 - en_plano.y) * PIXELES_POR_METRO))


static func _a_pixeles(cuarto_del_plano: Rect2) -> Rect2i:
	var arriba_izquierda := _a_pixel(Vector2(cuarto_del_plano.position.x, cuarto_del_plano.end.y))
	return Rect2i(arriba_izquierda, Vector2i(int(cuarto_del_plano.size.x * PIXELES_POR_METRO), int(cuarto_del_plano.size.y * PIXELES_POR_METRO)))


func _lado() -> int:
	return floori(plano.get_width() / 2.0)


# Un pedazo del plano (una cuarta parte), girado como esté ahora.
func imagen_del_pedazo(numero: int, con_borde := false) -> Image:
	var celda: Vector2i = ORDEN_DE_PEDAZOS[numero]
	var lado := _lado()
	var pedazo := plano.get_region(Rect2i(celda * lado, Vector2i(lado, lado)))
	for i in giro[numero]:
		pedazo.rotate_90(CLOCKWISE)
	if con_borde:   # el borde de la pintura descascarada (en la pared)
		for y in lado:
			for x in lado:
				var borde := mini(mini(x, lado - 1 - x), mini(y, lado - 1 - y))
				var irregular := 10.0 + 8.0 * sin(x * 0.21 + y * 0.13) + 5.0 * sin(x * 0.07 - y * 0.29)
				if borde < irregular:
					pedazo.set_pixel(x, y, Color(0, 0, 0, 0))
	return pedazo


# El plano con los pedazos puestos en sus huecos; los huecos vacíos se ven
# blancos. Con el plano bien armado, aparece la marca.
func imagen_juntada() -> Image:
	if esta_armado():
		return dibujar_plano(true)
	var imagen := Image.create(plano.get_width(), plano.get_height(), false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0.95, 0.95, 0.94))
	var lado := _lado()
	for pedazo in pedazos:
		if en_hueco[pedazo] >= 0:
			imagen.blit_rect(imagen_del_pedazo(pedazo), Rect2i(0, 0, lado, lado), HUECOS[en_hueco[pedazo]] * lado)
	return imagen


func _pintar_pedazo(lugar: int, numero: int) -> void:
	_guardar("pedazo")
	if tiene_pedazo(numero):
		return   # ya lo tomó: no está en la pared
	var pedazo := StaticBody3D.new()
	pedazo.name = "pedazo_%d" % (numero + 1)
	pedazo.set_script(load("res://scripts/interactuable.gd"))
	pedazo.texto_pista = "[E] Tomar el pedazo"
	pedazo.transform = Cuadro.transform_de(lugar)
	pedazo.position += pedazo.transform.basis.z * -0.004   # pegado a la pared, detrás de donde estaba el cuadro
	add_child(pedazo)
	pedazo.presionado.connect(tomar_pedazo.bind(numero))
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.75, 0.75, 0.02)
	pedazo.add_child(forma)
	var malla := MeshInstance3D.new()
	malla.mesh = QuadMesh.new()
	malla.mesh.size = Vector2(0.75, 0.75)
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(imagen_del_pedazo(numero, true))
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5
	material.roughness = 0.95
	malla.mesh.material = material
	pedazo.add_child(malla)


# ------------------------------------------------------------------
# el visor: el plano para armar (se abre desde el inventario: «Armar el plano»)
# ------------------------------------------------------------------

func abrir_visor() -> void:
	if visor_abierto:
		return
	visor_abierto = true
	seleccionado = -1
	# el aviso de "Un pedazo del plano (2/4)." no se ve detrás del plano
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		interfaz.aviso.text = ""
	_actualizar_visor()
	elegir_con_flechas(1)   # el primero ya queda elegido, para girarlo con R
	_visor.visible = true
	_jugador_bloqueado(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_registrar("plano_mirado", {"pedazos": tomados()})


func cerrar_visor() -> void:
	if not visor_abierto:
		return
	visor_abierto = false
	_visor.visible = false
	_jugador_bloqueado(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if not visor_abierto:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("quit"):
		cerrar_visor()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not esta_armado():
		match event.keycode:
			KEY_LEFT, KEY_UP:
				elegir_con_flechas(-1)
			KEY_RIGHT, KEY_DOWN:
				elegir_con_flechas(1)
			KEY_R:
				if event.echo:
					return
				girar(seleccionado)
			_:
				return
		get_viewport().set_input_as_handled()


# Con las flechas se elige el pedazo que se va a girar: pasa al anterior (-1) o
# al siguiente (1), en el orden en que se ven: los huecos y después los sueltos.
func elegir_con_flechas(paso: int) -> void:
	var orden := _pedazos_a_la_vista()
	if orden.is_empty():
		return
	var ahora := orden.find(seleccionado)
	if ahora < 0:
		seleccionado = orden[0] if paso > 0 else orden[-1]
	else:
		seleccionado = orden[posmod(ahora + paso, orden.size())]
	_marcar_seleccion()


func _pedazos_a_la_vista() -> Array[int]:
	var orden: Array[int] = []
	for hueco in HUECOS.size():
		if en_hueco.find(hueco) >= 0:
			orden.append(en_hueco.find(hueco))
	for pedazo in PEDAZOS:
		if tiene_pedazo(pedazo) and en_hueco[pedazo] < 0:
			orden.append(pedazo)
	return orden


func _actualizar_visor() -> void:
	if _visor == null:
		return
	var lado := _lado()
	var armado := esta_armado()
	var vacio := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	vacio.fill(Color(0.95, 0.95, 0.94))
	var completo: Image = dibujar_plano(true) if armado else null
	for hueco in HUECOS.size():
		var pedazo := en_hueco.find(hueco)
		var imagen: Image = vacio
		if armado:
			imagen = completo.get_region(Rect2i(HUECOS[hueco] * lado, Vector2i(lado, lado)))
		elif pedazo >= 0:
			imagen = imagen_del_pedazo(pedazo)
		_huecos[hueco].texture = ImageTexture.create_from_image(imagen)
	# los sueltos se crean una sola vez (en _crear_visor): si se borraran y se
	# volvieran a crear al girar, el mouse perdería el pedazo que tiene debajo
	for pedazo in PEDAZOS:
		var suelto: TextureRect = _sueltos.get_child(pedazo)
		suelto.visible = tiene_pedazo(pedazo) and en_hueco[pedazo] < 0
		if suelto.visible:
			suelto.texture = ImageTexture.create_from_image(imagen_del_pedazo(pedazo))
	_marcar_seleccion()
	if armado:
		_visor_texto.text = "El plano está armado. La cruz marca la planta marchita de la sala."
	else:
		_visor_texto.text = "Pedazos: %d de %d. Arrastra cada pedazo a su hueco. Flechas: elegir un pedazo. R: girarlo." % [tomados(), PEDAZOS]


# Con el mouse: clic para elegir, arrastrar y soltar en un hueco (o de vuelta
# abajo), y la rueda o el clic derecho para girar.
func _al_tocar_suelto(event: InputEvent, pedazo: int) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		girar(pedazo)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		seleccionado = pedazo
		_marcar_seleccion()


func _al_tocar_hueco(event: InputEvent, hueco: int) -> void:
	if not (event is InputEventMouseButton and event.pressed) or esta_armado():
		return
	var ahi := en_hueco.find(hueco)
	if event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and ahi >= 0:
		girar(ahi)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if seleccionado >= 0 and seleccionado != ahi:
			colocar(seleccionado, hueco)
		elif ahi >= 0:
			seleccionado = ahi
			_marcar_seleccion()


# Clic abajo (donde están los sueltos) con un pedazo puesto elegido: vuelve a quedar suelto.
func _al_tocar_abajo(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and seleccionado >= 0 and en_hueco[seleccionado] >= 0:
		soltar(seleccionado)


func _arrastrar(_en: Vector2, pedazo: int) -> Variant:
	if pedazo < 0 or esta_armado():
		return null
	seleccionado = pedazo
	var vista := TextureRect.new()
	vista.texture = ImageTexture.create_from_image(imagen_del_pedazo(pedazo))
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.size = Vector2(90, 90)
	vista.modulate = Color(1, 1, 1, 0.8)
	_huecos[0].set_drag_preview(vista)   # el pedazo sigue al mouse mientras se arrastra
	return {"pedazo": pedazo}


func _arrastrar_desde_hueco(en: Vector2, hueco: int) -> Variant:
	return _arrastrar(en, en_hueco.find(hueco))


func _se_puede_soltar(_en: Vector2, datos: Variant) -> bool:
	return datos is Dictionary and datos.has("pedazo")


func _soltar_en_hueco(_en: Vector2, datos: Variant, hueco: int) -> void:
	colocar(datos.pedazo, hueco)


func _soltar_abajo(_en: Vector2, datos: Variant) -> void:
	soltar(datos.pedazo)


# El pedazo elegido se ve en amarillo (abajo o en su hueco).
func _marcar_seleccion() -> void:
	for suelto in _sueltos.get_children():
		suelto.modulate = Color(1, 1, 0.7) if suelto.get_meta("pedazo", -1) == seleccionado else Color.WHITE
	for hueco in _huecos.size():
		var ahi := en_hueco.find(hueco)
		_huecos[hueco].modulate = Color(1, 1, 0.7) if ahi >= 0 and ahi == seleccionado else Color.WHITE


func _crear_visor() -> void:
	_visor = CanvasLayer.new()
	_visor.layer = 8
	_visor.visible = false
	add_child(_visor)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.65)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_visor.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_visor.add_child(centro)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 10)
	centro.add_child(columna)
	var grilla := GridContainer.new()
	grilla.columns = 2
	grilla.add_theme_constant_override("h_separation", 4)
	grilla.add_theme_constant_override("v_separation", 4)
	columna.add_child(grilla)
	for hueco in HUECOS.size():
		var lugar := TextureRect.new()
		lugar.name = "hueco_%d" % (hueco + 1)
		lugar.custom_minimum_size = Vector2(180, 180)
		lugar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lugar.stretch_mode = TextureRect.STRETCH_SCALE
		lugar.gui_input.connect(_al_tocar_hueco.bind(hueco))
		lugar.set_drag_forwarding(_arrastrar_desde_hueco.bind(hueco), _se_puede_soltar, _soltar_en_hueco.bind(hueco))
		grilla.add_child(lugar)
		_huecos.append(lugar)
	_sueltos = HBoxContainer.new()
	_sueltos.mouse_filter = Control.MOUSE_FILTER_STOP
	_sueltos.gui_input.connect(_al_tocar_abajo)
	_sueltos.set_drag_forwarding(Callable(), _se_puede_soltar, _soltar_abajo)
	_sueltos.alignment = BoxContainer.ALIGNMENT_CENTER
	_sueltos.add_theme_constant_override("separation", 10)
	_sueltos.custom_minimum_size.y = 90
	columna.add_child(_sueltos)
	for pedazo in PEDAZOS:
		var suelto := TextureRect.new()
		suelto.name = "suelto_%d" % (pedazo + 1)
		suelto.custom_minimum_size = Vector2(90, 90)
		suelto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		suelto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		suelto.visible = false
		suelto.set_meta("pedazo", pedazo)
		suelto.gui_input.connect(_al_tocar_suelto.bind(pedazo))
		suelto.set_drag_forwarding(_arrastrar.bind(pedazo), _se_puede_soltar, _soltar_abajo)
		_sueltos.add_child(suelto)
	_visor_texto = Label.new()
	_visor_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_visor_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_visor_texto.custom_minimum_size.x = 420
	columna.add_child(_visor_texto)
	var ayuda := Label.new()
	ayuda.text = "E o Esc: cerrar"
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_font_size_override("font_size", 13)
	ayuda.modulate = Color(1, 1, 1, 0.7)
	columna.add_child(ayuda)


func _jugador_bloqueado(si: bool) -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador:
		jugador.bloqueado = si


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _persona_en_plano() -> Vector2:
	var jugador: Node3D = get_tree().get_first_node_in_group("jugador")
	if jugador == null or jugador.global_position.y < ALTO_PISO - 0.5:
		return Vector2(-100, -100)
	return Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)


func _decir(id: String) -> void:
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir(id)


func _cuadro() -> Node3D:
	return get_node(cuadro)


func _companero() -> Node:
	return get_node(companero)


func _estado() -> Node:
	return get_node("/root/GameState")


# Que el guardado anote el avance (guardado.gd lo junta: se guarda una vez por cuadro).
func _guardar(punto: String) -> void:
	var guardado := get_node_or_null("/root/Guardado")
	if guardado:
		guardado.guardar_pronto(punto)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
