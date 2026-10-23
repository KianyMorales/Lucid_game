@tool
extends Node3D

# Una puerta que gira sobre su bisagra. Se abre y se cierra con E.
# Puede estar cerrada con llave: entonces solo se abre si el personaje lleva el
# objeto que pide "llave", o cuando un puzle la desbloquea con desbloquear().
#
# El nodo está en el CENTRO del hueco de la puerta, a nivel del piso. La hoja
# mira hacia +Z; al abrir gira hacia +Z (hacia "adelante") sobre la bisagra del
# lado -X.

# cada vez que alguien intenta abrirla (los puzles lo usan para reaccionar)
signal intento_abrir(abrio: bool)
signal abierta_cambio(abierta: bool)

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
@export var con_llave := false
@export var abierta := false
@export var aviso_cerrada := "Está cerrada con llave."

const GIRO := 95.0
const SEGUNDOS_GIRO := 0.6

var bisagra: Node3D
var hoja: AnimatableBody3D
var _tween: Tween

# el texto que ve el jugador al mirarla (lo lee jugador.gd)
var texto_pista: String:
	get:
		if abierta:
			return "[E] Cerrar"
		if con_llave and _llave_en_la_mano():
			return "[E] Usar " + Objetos.nombre(llave)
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
	bisagra = Node3D.new()
	bisagra.position = Vector3(-ancho / 2, 0, 0)
	bisagra.set_meta("generado", true)
	add_child(bisagra)

	hoja = AnimatableBody3D.new()
	hoja.sync_to_physics = false
	hoja.position = Vector3(ancho / 2, alto / 2, 0)
	hoja.set_script(load("res://scripts/puerta_hoja.gd"))
	bisagra.add_child(hoja)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(ancho - 0.02, alto - 0.01, 0.05)
	hoja.add_child(forma)
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = forma.shape.size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.86, 0.86, 0.84)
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
	bisagra.rotation.y = deg_to_rad(-GIRO) if abierta else 0.0


func interactuar() -> void:
	if abierta:
		cerrar()
		return
	if con_llave:
		# la llave tiene que estar en la mano (se elige en el inventario); al usarla se gasta
		if _llave_en_la_mano():
			con_llave = false
			get_node("/root/GameState").quitar_objeto(llave)
		else:
			_avisar(aviso_cerrada)
			intento_abrir.emit(false)
			return
	abrir()
	intento_abrir.emit(true)


func abrir() -> void:
	if abierta and not Engine.is_editor_hint():
		return
	abierta = true
	_girar(-GIRO)
	abierta_cambio.emit(true)
	_registrar("puerta", {"puerta": String(name), "abierta": true})


func cerrar() -> void:
	if not abierta:
		return
	abierta = false
	_girar(0.0)
	abierta_cambio.emit(false)


# La deja sin llave (la usan los puzles). Con abrir_ya = true, además la abre.
func desbloquear(abrir_ya := true) -> void:
	con_llave = false
	if abrir_ya:
		abrir()


func _llave_en_la_mano() -> bool:
	var estado := get_node_or_null("/root/GameState")
	return llave != "" and llave != "codigo" and estado != null and estado.tiene_en_mano(llave)


func _girar(grados: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(bisagra, "rotation:y", deg_to_rad(grados), SEGUNDOS_GIRO) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _avisar(texto: String) -> void:
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		interfaz.avisar(texto)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
