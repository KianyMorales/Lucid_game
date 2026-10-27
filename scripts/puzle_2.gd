extends Node3D

# Puzle 2: la habitación cerrada (tarea 1.5). La sala está cerrada con llave y
# la llave se ve adentro, en el piso, por el vidrio que da al recibidor.
#
# - La sala se abre de una sola manera: con el gancho de ropa del armario en la
#   mano, mirando la puerta, se saca la llave por debajo; queda en la mano y con
#   ella se abre. La primera vez que se intenta abrir suena "No necesitas a
#   nadie. Hazlo tú."
# - La pista del Compañero: aparece en el vidrio y mira hacia abajo, hacia el
#   mueble del recibidor. Debajo está la copia de la llave que alguien dejó "por
#   si acaso": no abre la sala, abre la cocina.
# - Para el estudio, el puzle cuenta como camino del Compañero si la persona
#   siguió su pista (tomó la copia) antes de abrir la sala; si no, como el de las
#   voces que ayudan.
# - Cierre del Acto I: al entrar a la sala suena "Ya casi estás mejor. Mañana
#   sales." y el Compañero aparece en la ventana grande, sin decir nada.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const PUZLE := "habitacion_cerrada"
const CENTRO := Vector2(7.0, 6.0)
const COPIA := "copia_llave"
const GANCHO := "gancho"
const LLAVE := "llave_sala"

@export var puerta: NodePath
@export var companero: NodePath
@export var vidrio: NodePath
@export var ventana_cierre: NodePath

var llave_adentro: Node3D
var copia: StaticBody3D
var gancho: StaticBody3D
var sala: Area3D
var _voz_dicha := false


func _ready() -> void:
	llave_adentro = _llave(Vector2(5.15, 3.05), 0.01)
	# un poco más grande que la copia: se tiene que ver desde el vidrio, junto al Compañero
	llave_adentro.scale = Vector3.ONE * 1.6
	_mueble()
	copia = _recogible(COPIA, Objetos.nombre(COPIA), Vector2(7.07, 3.55), 0.04, Vector3(0.25, 0.08, 0.2))
	copia.add_child(Objetos.modelo(COPIA))
	copia.tomado.connect(func(): _estado().marcar("siguio_pista_companero"))
	# el gancho cuelga solo, al principio de la barra de las batas del armario
	gancho = _recogible(GANCHO, Objetos.nombre(GANCHO), Vector2(3.3, 7.78), 1.55, Vector3(0.08, 0.3, 0.4))
	gancho.add_child(Objetos.modelo(GANCHO))
	_crear_sala()
	var la_puerta := get_node(puerta)
	la_puerta.agregar_uso(GANCHO, "[E] Meter el gancho por debajo de la puerta", usar_gancho)
	la_puerta.intento_abrir.connect(_al_intentar_abrir)
	la_puerta.abierta_con_llave.connect(_al_abrir_con_llave)
	_companero().poner_gesto.call_deferred(get_node(vidrio), "mirar_abajo")
	add_to_group("restaurable")


# Al continuar una partida guardada (guardado.gd): si ya se sacó la llave con el
# gancho, ya no está adentro; si ya estaba resuelto, el Compañero no mira el mueble.
# La copia y el gancho se quitan solos (objeto_recogible.gd) y la puerta la pone el guardado.
func restaurar() -> void:
	if _estado().tiene("llave_sacada"):
		llave_adentro.queue_free()
		get_node(puerta).quitar_uso(GANCHO)
	if esta_resuelto():
		_companero().quitar_gesto(get_node(vidrio))


func esta_resuelto() -> bool:
	return _estado().puzle_esta_resuelto(PUZLE)


# La primera vez que intenta abrir sin la llave: la voz.
func _al_intentar_abrir(abrio: bool) -> void:
	if abrio or _voz_dicha or esta_resuelto():
		return
	_voz_dicha = true
	await get_tree().create_timer(1.0).timeout
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos and not esta_resuelto():
		pensamientos.decir("a1_hazlo_tu")


# Con el gancho en la mano, mirando la puerta: se saca la llave por debajo y
# queda en la mano, lista para abrir.
func usar_gancho() -> void:
	if esta_resuelto() or not _estado().tiene_en_mano(GANCHO):
		return
	_estado().quitar_objeto(GANCHO)
	_estado().marcar("llave_sacada")
	llave_adentro.queue_free()
	get_node(puerta).quitar_uso(GANCHO)
	_estado().dar_objeto(LLAVE)
	_estado().tomar_en_mano(LLAVE)
	_avisar("Sacaste la llave por debajo de la puerta.")
	_registrar("objeto_tomado", {"objeto": LLAVE})


# Se abrió la sala (siempre con la llave sacada con el gancho). Cuenta como el
# camino del Compañero si antes la persona siguió su pista y tomó la copia.
func _al_abrir_con_llave(_objeto: String) -> void:
	if esta_resuelto():
		return
	var siguio_pista: bool = _estado().tiene("siguio_pista_companero")
	var camino: String = _estado().COMPANERO if siguio_pista else _estado().VOCES_AYUDAN
	_estado().resolver_puzle(PUZLE, camino)
	_companero().quitar_gesto(get_node(vidrio))
	if camino == _estado().VOCES_AYUDAN:
		await get_tree().create_timer(1.0).timeout
		var pensamientos := get_tree().get_first_node_in_group("pensamientos")
		if pensamientos:
			pensamientos.decir("aqui_estas_bien")


func _al_entrar_a_la_sala(cuerpo: Node3D) -> void:
	if not cuerpo.is_in_group("jugador") or not esta_resuelto() or _estado().tiene("cierre_acto_1"):
		return
	_estado().marcar("cierre_acto_1")
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir("a1_manana_sales")
	_companero().ir_a(get_node(ventana_cierre), false)
	_registrar("cierre_acto", {"acto": 1})


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

func _mueble() -> void:
	# un mueble bajo con patas contra la pared este del recibidor; la copia quedó debajo
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "mueble"
	cuerpo.position = _en_plano(7.3, 3.8, 0.0)
	add_child(cuerpo)
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.5, 0.42, 0.34)
	var caja := _caja(cuerpo, Vector3(0.28, 0.6, 1.0), Vector3(0, 0.47, 0), madera)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = caja.mesh.size
	forma.position = caja.position
	cuerpo.add_child(forma)
	for x in [-0.1, 0.1]:
		for z in [-0.45, 0.45]:
			_caja(cuerpo, Vector3(0.04, 0.17, 0.04), Vector3(x, 0.085, z), madera)


func _crear_sala() -> void:
	sala = Area3D.new()
	sala.name = "sala"
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(5.6, 2.4, 4.6)
	sala.add_child(forma)
	sala.position = _en_plano(3.0, 2.5, 1.2)
	sala.body_entered.connect(_al_entrar_a_la_sala)
	add_child(sala)


func _recogible(objeto: String, nombre: String, en: Vector2, alto: float, tamano: Vector3) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = objeto
	cuerpo.set_script(load("res://scripts/objeto_recogible.gd"))
	cuerpo.objeto = objeto
	cuerpo.nombre = nombre
	cuerpo.position = _en_plano(en.x, en.y, alto)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = tamano
	cuerpo.add_child(forma)
	add_child(cuerpo)
	return cuerpo


func _llave(en: Vector2, alto: float) -> Node3D:
	var llave := Objetos.modelo(LLAVE)
	llave.position = _en_plano(en.x, en.y, alto)
	add_child(llave)
	return llave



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

static func _en_plano(x: float, y: float, alto: float) -> Vector3:
	return Vector3(x - CENTRO.x, alto, CENTRO.y - y)


func _estado() -> Node:
	return get_node("/root/GameState")


func _companero() -> Node:
	return get_node(companero)


func _avisar(texto: String) -> void:
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		interfaz.avisar(texto)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
