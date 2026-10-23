extends Node3D

# Puzle 2: la habitación cerrada (tarea 1.5). La sala está cerrada con llave y
# la llave se ve adentro, en el piso, por el vidrio que da al recibidor.
#
# - Camino del Compañero: aparece en ese vidrio y mira hacia abajo. Debajo del
#   mueble del recibidor está la copia de la llave que alguien dejó "por si
#   acaso". Con la copia la puerta se abre.
# - Camino de las voces que ayudan: la primera vez que se intenta abrir suena
#   "No necesitas a nadie. Hazlo tú." Con el gancho de ropa del baño se saca la
#   llave por debajo de la puerta.
# - Cierre del Acto I: al entrar a la sala suena "Ya casi estás mejor. Mañana
#   sales." y el Compañero aparece en la ventana grande, sin decir nada.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const PUZLE := "habitacion_cerrada"
const CENTRO := Vector2(7.0, 6.0)
const COPIA := "copia_llave_sala"
const GANCHO := "gancho"
const LLAVE := "llave_sala"

@export var puerta: NodePath
@export var companero: NodePath
@export var vidrio: NodePath
@export var ventana_cierre: NodePath

var llave_adentro: Node3D
var copia: StaticBody3D
var gancho: StaticBody3D
var rendija: StaticBody3D
var sala: Area3D
var _voz_dicha := false


func _ready() -> void:
	llave_adentro = _llave(Vector2(5.15, 3.05), 0.01)
	# un poco más grande que la copia: se tiene que ver desde el vidrio, junto al Compañero
	llave_adentro.scale = Vector3.ONE * 1.6
	_mueble()
	copia = _recogible(COPIA, "la copia de la llave", Vector2(7.07, 3.55), 0.04, Vector3(0.25, 0.08, 0.2))
	copia.add_child(_llave_malla())
	gancho = _recogible(GANCHO, "el gancho de ropa", Vector2(5.92, 7.15), 1.7, Vector3(0.08, 0.3, 0.4))
	gancho.add_child(_gancho_malla())
	_crear_rendija()
	_crear_sala()
	get_node(puerta).intento_abrir.connect(_al_intentar_abrir)
	_companero().poner_gesto.call_deferred(get_node(vidrio), "mirar_abajo")


func esta_resuelto() -> bool:
	return _estado().puzle_esta_resuelto(PUZLE)


# La primera vez que intenta abrir: la voz. Si se abrió (con la copia): camino del Compañero.
func _al_intentar_abrir(abrio: bool) -> void:
	if abrio:
		if not esta_resuelto():
			_estado().quitar_objeto(COPIA)
			_resolver(_estado().COMPANERO)
		return
	if _voz_dicha or esta_resuelto():
		return
	_voz_dicha = true
	await get_tree().create_timer(1.0).timeout
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos and not esta_resuelto():
		pensamientos.decir("a1_hazlo_tu")


# Con el gancho, por debajo de la puerta: camino de las voces que ayudan.
func usar_gancho() -> void:
	if esta_resuelto() or not _estado().tiene_objeto(GANCHO):
		return
	_estado().quitar_objeto(GANCHO)
	llave_adentro.queue_free()
	_avisar("Sacas la llave por debajo de la puerta.")
	get_node(puerta).desbloquear(true)
	_resolver(_estado().VOCES_AYUDAN)
	await get_tree().create_timer(1.0).timeout
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.decir("aqui_estas_bien")


func _resolver(camino: String) -> void:
	_estado().resolver_puzle(PUZLE, camino)
	_companero().quitar_gesto(get_node(vidrio))
	# la ranura es un bloque bajo en el umbral: con la puerta abierta, haría tropezar
	rendija.queue_free()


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


func _crear_rendija() -> void:
	# lo que se mira para meter el gancho: la ranura de abajo de la puerta, del lado del recibidor
	rendija = StaticBody3D.new()
	rendija.name = "rendija"
	rendija.set_script(load("res://scripts/rendija.gd"))
	rendija.puzle = self
	# capa 2: el rayo de la mirada la encuentra, pero el cuerpo del jugador la atraviesa
	rendija.collision_layer = 2
	rendija.collision_mask = 0
	rendija.position = _en_plano(6.09, 2.5, 0.1)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.06, 0.2, 0.8)
	rendija.add_child(forma)
	add_child(rendija)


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
	var llave := _llave_malla()
	llave.position = _en_plano(en.x, en.y, alto)
	add_child(llave)
	return llave


func _llave_malla() -> Node3D:
	var llave := Node3D.new()
	var dorado := StandardMaterial3D.new()
	dorado.albedo_color = Color(0.8, 0.66, 0.3)
	dorado.metallic = 0.8
	dorado.roughness = 0.35
	var aro := MeshInstance3D.new()
	aro.mesh = TorusMesh.new()
	aro.mesh.inner_radius = 0.012
	aro.mesh.outer_radius = 0.025
	aro.mesh.material = dorado
	aro.position = Vector3(-0.04, 0.005, 0)
	llave.add_child(aro)
	_caja(llave, Vector3(0.07, 0.006, 0.012), Vector3(0.02, 0.005, 0), dorado)
	_caja(llave, Vector3(0.012, 0.006, 0.02), Vector3(0.05, 0.005, 0.01), dorado)
	return llave


func _gancho_malla() -> Node3D:
	var gancho_ := Node3D.new()
	var alambre := StandardMaterial3D.new()
	alambre.albedo_color = Color(0.2, 0.2, 0.22)
	alambre.metallic = 0.6
	# el triángulo del gancho, en el plano de la pared (mira hacia -X del plano: al baño)
	var base := _caja(gancho_, Vector3(0.012, 0.012, 0.36), Vector3(0, -0.1, 0), alambre)
	base.name = "base"
	for lado in [-1, 1]:
		var brazo := _caja(gancho_, Vector3(0.012, 0.012, 0.21), Vector3(0, -0.035, lado * 0.09), alambre)
		brazo.rotation.x = lado * 0.66
	_caja(gancho_, Vector3(0.012, 0.07, 0.012), Vector3(0, 0.065, 0), alambre)
	return gancho_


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
