@tool
extends Node3D

# Una puerta que gira sobre su bisagra. Se abre y se cierra con E.
# Puede estar cerrada con llave: entonces solo se abre si el personaje tiene en
# la mano el objeto que pide "llave" (o uno de "otras_llaves"), o cuando un puzle
# la desbloquea con desbloquear().
# Los puzles también pueden agregarle usos especiales con un objeto en la mano
# (por ejemplo, meter el gancho por debajo): ver agregar_uso().
#
# El nodo está en el CENTRO del hueco de la puerta, a nivel del piso. La hoja
# mira hacia +Z; al abrir gira hacia +Z (hacia "adelante") sobre la bisagra del
# lado -X.

# cada vez que alguien intenta abrirla (los puzles lo usan para reaccionar)
signal intento_abrir(abrio: bool)
signal abierta_cambio(abierta: bool)
# cuando se abre con una llave en la mano: cuál fue (los puzles lo usan para saber el camino)
signal abierta_con_llave(objeto: String)

@export var ancho := 0.9:
	set(valor):
		ancho = valor
		_construir()
@export var alto := 2.1:
	set(valor):
		alto = valor
		_construir()
# el objeto que la abre ("" = no tiene llave); "codigo" = la abre un teclado
@export var llave := ""
# otros objetos que también la abren (por ejemplo, la copia y la llave original)
@export var otras_llaves: Array[String] = []
@export var con_llave := false
@export var abierta := false
@export var aviso_cerrada := "Está cerrada con llave."

const GIRO := 95.0
const SEGUNDOS_GIRO := 0.6
const MEDIO_GROSOR := 0.025   # la hoja mide 5 cm de grueso

var bisagra: Node3D
var hoja: AnimatableBody3D
var _tween: Tween
var _usos := {}   # objeto -> [texto, acción]

# el texto que ve el jugador al mirarla (lo lee jugador.gd)
var texto_pista: String:
	get:
		if abierta:
			return "[E] Cerrar"
		var uso := _uso_en_la_mano()
		if con_llave and uso != "":
			return _usos[uso][0]
		var llave_usada := _llave_en_la_mano()
		if con_llave and llave_usada != "":
			return "[E] Usar " + Objetos.nombre(llave_usada)
		return "[E] Abrir"


func _ready() -> void:
	add_to_group("puertas")
	_construir()


func _construir() -> void:
	if not is_inside_tree():
		return
	for hijo in get_children():
		if hijo.has_meta("generado"):
			hijo.free()
	# el eje de giro va en la esquina de la hoja del lado hacia donde abre (+Z),
	# como las bisagras de verdad: así, abierta, la hoja no se mete en la pared
	# ni en el marco. Cerrada queda en el mismo lugar que con el eje en el medio.
	bisagra = Node3D.new()
	bisagra.position = Vector3(-ancho / 2 + 0.01, 0, MEDIO_GROSOR)
	bisagra.set_meta("generado", true)
	add_child(bisagra)

	hoja = AnimatableBody3D.new()
	hoja.sync_to_physics = false
	hoja.position = Vector3(ancho / 2 - 0.01, alto / 2, -MEDIO_GROSOR)
	hoja.set_script(load("res://scripts/puerta_hoja.gd"))
	bisagra.add_child(hoja)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(ancho - 0.02, alto - 0.01, MEDIO_GROSOR * 2)
	hoja.add_child(forma)
	if _poner_modelo():
		bisagra.rotation.y = deg_to_rad(-GIRO) if abierta else 0.0
		return
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = forma.shape.size
	# blanca y un poco brillante, como las puertas de hospital (tarea 2.6)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.94, 0.95, 0.95)
	material.roughness = 0.4
	malla.mesh.material = material
	hoja.add_child(malla)
	# la manija
	var manija := MeshInstance3D.new()
	manija.mesh = BoxMesh.new()
	manija.mesh.size = Vector3(0.12, 0.03, 0.14)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.55, 0.55, 0.55)
	metal.metallic = 0.8
	manija.mesh.material = metal
	manija.position = Vector3(ancho / 2 - 0.12, -alto / 2 + 1.0, 0)
	hoja.add_child(manija)
	# la placa de metal para empujar, a los dos lados, a la altura de la manija
	var placa := MeshInstance3D.new()
	placa.mesh = BoxMesh.new()
	placa.mesh.size = Vector3(0.12, 0.3, 0.054)
	var acero := StandardMaterial3D.new()
	acero.albedo_color = Color(0.78, 0.79, 0.8)
	acero.metallic = 0.7
	acero.roughness = 0.35
	placa.mesh.material = acero
	placa.position = Vector3(ancho / 2 - 0.12, -alto / 2 + 1.25, 0)
	hoja.add_child(placa)
	bisagra.rotation.y = deg_to_rad(-GIRO) if abierta else 0.0


# En 3D (objetos.glb): la hoja estirada al tamaño de esta puerta, y la manija, las
# placas y las bisagras sin estirar. Devuelve false si no están (entonces, cajas).
func _poner_modelo() -> bool:
	var hoja_3d := Modelos.copia("puerta_hoja")
	if hoja_3d == null:
		return false
	hoja_3d.scale = Vector3((ancho - 0.02) / 0.88, (alto - 0.01) / 2.09, 1.0)
	hoja.add_child(hoja_3d)
	var herrajes := Modelos.copia("puerta_herrajes")
	if herrajes:
		herrajes.position = Vector3(ancho / 2 - 0.12, -alto / 2 + 1.0, 0)
		hoja.add_child(herrajes)
	for y in [-alto / 2 + 0.25, 0.0, alto / 2 - 0.25]:
		var pieza := Modelos.copia("puerta_bisagra")
		if pieza:
			pieza.position = Vector3(-ancho / 2 + 0.01, y, 0.027)   # del lado hacia donde abre
			hoja.add_child(pieza)
	return true


func interactuar() -> void:
	if abierta:
		cerrar()
		return
	var llave_usada := ""
	if con_llave:
		var uso := _uso_en_la_mano()
		if uso != "":
			_usos[uso][1].call()
			return
		# la llave tiene que estar en la mano (se elige en el inventario); al usarla se gasta
		llave_usada = _llave_en_la_mano()
		if llave_usada != "":
			con_llave = false
			get_node("/root/GameState").quitar_objeto(llave_usada)
		else:
			_avisar_cerrada()
			intento_abrir.emit(false)
			return
	abrir()
	intento_abrir.emit(true)
	if llave_usada != "":
		abierta_con_llave.emit(llave_usada)


# Un uso especial de la puerta con un objeto en la mano (solo mientras está cerrada con llave).
# texto: lo que ve el jugador ("[E] Meter el gancho por debajo de la puerta").
func agregar_uso(objeto: String, texto: String, accion: Callable) -> void:
	_usos[objeto] = [texto, accion]


func quitar_uso(objeto: String) -> void:
	_usos.erase(objeto)


func abrir() -> void:
	if abierta and not Engine.is_editor_hint():
		return
	abierta = true
	_girar(-GIRO)
	abierta_cambio.emit(true)
	_registrar("puerta", {"puerta": String(name), "abierta": true})


# segundos: cuánto tarda en cerrarse (un portazo es más rápido; puzle_6.gd).
func cerrar(segundos := SEGUNDOS_GIRO) -> void:
	if not abierta:
		return
	abierta = false
	_girar(0.0, segundos)
	abierta_cambio.emit(false)


# La deja sin llave (la usan los puzles). Con abrir_ya = true, además la abre.
func desbloquear(abrir_ya := true) -> void:
	con_llave = false
	if abrir_ya:
		abrir()


# Al continuar una partida guardada: la deja como estaba, sin animación ni avisos.
func poner_como_estaba(cerrada_con_llave: bool, abierta_ya: bool) -> void:
	con_llave = cerrada_con_llave
	abierta = abierta_ya
	if _tween and _tween.is_valid():
		_tween.kill()
	if bisagra:
		bisagra.rotation.y = deg_to_rad(-GIRO) if abierta else 0.0


# La llave que tiene en la mano, si es una de las que abren esta puerta; si no, "".
func _llave_en_la_mano() -> String:
	var estado := get_node_or_null("/root/GameState")
	if estado == null:
		return ""
	for posible in [llave] + otras_llaves:
		if posible != "" and posible != "codigo" and estado.tiene_en_mano(posible):
			return posible
	return ""


func _uso_en_la_mano() -> String:
	var estado := get_node_or_null("/root/GameState")
	return estado.en_mano if estado != null and _usos.has(estado.en_mano) else ""


func _girar(grados: float, segundos := SEGUNDOS_GIRO) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(bisagra, "rotation:y", deg_to_rad(grados), segundos) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT if segundos >= SEGUNDOS_GIRO else Tween.EASE_IN)


# «Está cerrada con llave.» Si la abre un objeto (no un teclado ni un candado), la
# mano está vacía y lleva algo que se toma en la mano: también cómo se usa. No
# dice cuál objeto, para no regalar la solución.
func _avisar_cerrada() -> void:
	if aviso_sobre_la_mano():
		var interfaz := get_tree().get_first_node_in_group("interfaz")
		if interfaz:
			interfaz.avisar(aviso_cerrada + " " + Objetos.AVISO_TOMAR_EN_LA_MANO, Objetos.SEGUNDOS_AVISO_USAR)
	else:
		_avisar(aviso_cerrada)


# ¿Al aviso de cerrada se le suma cómo tomar un objeto en la mano?
func aviso_sobre_la_mano() -> bool:
	var estado := get_node_or_null("/root/GameState")
	if estado == null or estado.en_mano != "":
		return false
	var la_abre_un_objeto := false
	for posible in [llave] + otras_llaves:
		if Objetos.NOMBRES.has(posible):
			la_abre_un_objeto = true
	if not la_abre_un_objeto:
		return false
	for objeto: String in estado.objetos:
		if Objetos.se_toma_en_la_mano(objeto):
			return true
	return false


func _avisar(texto: String) -> void:
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		interfaz.avisar(texto)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
