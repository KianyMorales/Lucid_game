extends Node3D

# El cuarto de TV y libros (tareas 3.4 y 3.5): la tercera puerta a la izquierda
# del piso 2, la que abre la llave de la maceta (puzle 4). Es el cierre del Acto II.
#
# - Adentro: un sofá con una cobija y una almohada (ahí se duerme hace días), la
#   tele apagada (en su pantalla negra puede aparecer el Compañero mientras la
#   puerta está abierta en el Acto II), libros apilados sin abrir y el enchufe
#   donde empieza el cable blanco del cargador (celular.gd).
# - Al entrar con la puerta abierta, el puzle 4 se resuelve (por el camino con el
#   que se abrió) y empieza el Acto III. Ahí pasa el cierre del Acto II, como en
#   la historia:
#   - el primer destello (tarea 3.5): durante un segundo el hospital se ve como lo
#     que es, el apartamento con semanas de abandono encima (la capa real al
#     máximo, capa_real.gd), y después la imagen se recompone. Con "Reducir
#     parpadeos" aparece en un fundido, sin salto;
#   - los pensamientos suenan juntos por primera vez;
#   - desde ahí el Compañero solo aparece en ventanas grandes.
#
# Textos aprobados el 28/10/2026.
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const Superficie := preload("res://scripts/superficie.gd")
const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
const CUARTO := Rect2(0.0, 9.0, 5.8, 3.0)       # un poco adentro de la puerta (x = 6)
const ENCHUFE := Vector2(5.93, 11.3)
const SEGUNDOS_DESTELLO := 1.0
const SEGUNDOS_FUNDIDO := 0.35                    # con "Reducir parpadeos"
const CORO := ["a3_abre_la_puerta", "a3_no_te_muevas", "a3_llama", "a3_nadie_contesta"]
# desde el Acto III, el Compañero solo aparece en ventanas de al menos este tamaño (m²)
const VENTANA_GRANDE := 1.4

const TEXTO_SOFA := "Una cobija y una almohada. Aquí se duerme hace días."
const TEXTO_TELE := "La tele apagada."
const TEXTO_LIBROS := "Libros sin abrir."

@export var puzle_4: NodePath

var area: Area3D
var destello_activo := false


func _ready() -> void:
	add_to_group("cuarto_tv")
	add_to_group("restaurable")
	_crear_sofa()
	_crear_tele()
	_crear_libros()
	_crear_enchufe()
	area = Area3D.new()
	area.name = "entrada"
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(CUARTO.size.x, 2.4, CUARTO.size.y)
	area.add_child(forma)
	area.position = _en_plano(CUARTO.get_center().x, CUARTO.get_center().y, 1.2)
	area.body_entered.connect(_al_entrar)
	add_child(area)
	_estado().acto_cambio.connect(func(numero): if numero >= 3: _solo_ventanas_grandes())


# Al continuar una partida guardada en el Acto III: el Compañero sigue solo en ventanas grandes.
func restaurar() -> void:
	if _estado().acto >= 3:
		_solo_ventanas_grandes()


func _al_entrar(cuerpo: Node3D) -> void:
	if not cuerpo.is_in_group("jugador"):
		return
	var puzle := get_node_or_null(puzle_4)
	if puzle and puzle.entrar_al_cuarto():
		cierre()


# El cierre del Acto II: el primer destello y los pensamientos todos juntos.
func cierre() -> void:
	_registrar("cierre_acto", {"acto": 2})
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos:
		pensamientos.coro(CORO)
	await destello()


# Durante un segundo se ve el apartamento real; después la imagen se recompone (despacio).
func destello() -> void:
	var capa := get_tree().get_first_node_in_group("capa_real")
	if capa == null:
		return
	destello_activo = true
	_registrar("primer_destello", {})
	var ajustes := get_node_or_null("/root/Ajustes")
	if ajustes and ajustes.reducir_parpadeos:
		var tween := create_tween()
		tween.tween_method(_forzar_capa.bind(capa), capa.capa, 1.0, SEGUNDOS_FUNDIDO)
		await tween.finished
	else:
		capa.forzar(1.0)
		capa.aplicar_ya()
	await get_tree().create_timer(SEGUNDOS_DESTELLO, false).timeout
	capa.soltar()   # vuelve sola y suave a lo del Acto III
	destello_activo = false


func _forzar_capa(valor: float, capa: Node) -> void:
	capa.forzar(valor)
	capa.aplicar_ya()


func _solo_ventanas_grandes() -> void:
	var companero := get_tree().get_first_node_in_group("companero")
	if companero:
		companero.limitar([Superficie.Tipo.VENTANA], VENTANA_GRANDE)


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

func _crear_sofa() -> void:
	# contra la pared norte, mirando a la tele (pared sur)
	var sofa := _examinable("sofa", TEXTO_SOFA, Vector2(3.0, 11.5), Vector3(2.0, 0.85, 0.9))
	if Modelos.poner(sofa, "sofa_tv"):   # en 3D (objetos.glb); si no está, con cajas
		return
	var tela := _material(Color(0.42, 0.44, 0.47))
	_caja(sofa, Vector3(2.0, 0.42, 0.85), Vector3(0, 0.21, 0), tela)                # la base
	_caja(sofa, Vector3(2.0, 0.45, 0.2), Vector3(0, 0.6, -0.33), tela)              # el respaldo
	for x in [-0.92, 0.92]:
		_caja(sofa, Vector3(0.16, 0.25, 0.85), Vector3(x, 0.52, 0), tela)           # los brazos
	# la cobija, arrugada sobre el asiento, y la almohada en un brazo
	var cobija := _material(Color(0.38, 0.47, 0.4))
	var pliegue_1 := _caja(sofa, Vector3(1.1, 0.07, 0.7), Vector3(0.15, 0.45, 0.04), cobija)
	pliegue_1.rotation = Vector3(0.04, 0.12, -0.03)
	var pliegue_2 := _caja(sofa, Vector3(0.6, 0.09, 0.55), Vector3(0.5, 0.5, 0.08), cobija)
	pliegue_2.rotation = Vector3(-0.06, -0.3, 0.08)
	var almohada := _caja(sofa, Vector3(0.5, 0.14, 0.34), Vector3(-0.62, 0.5, -0.05), _material(Color(0.88, 0.87, 0.84)))
	almohada.rotation = Vector3(0.0, 0.2, 0.15)


func _crear_tele() -> void:
	# un mueble bajo debajo de la pantalla (la pantalla es la superficie pantalla_tv)
	var mueble := _examinable("mueble_tele", TEXTO_TELE, Vector2(3.0, 9.3), Vector3(1.4, 0.5, 0.4))
	if not Modelos.poner(mueble, "mueble_tele"):
		_caja(mueble, Vector3(1.4, 0.5, 0.4), Vector3(0, 0.25, 0), _material(Color(0.3, 0.27, 0.24)))
	# el marco negro de la tele, alrededor de la pantalla
	var marco := _material(Color(0.06, 0.06, 0.07))
	var centro := _en_plano(3.0, 9.1, 1.2)
	var en_3d := Modelos.copia("marco_tele")
	if en_3d:
		en_3d.position = centro
		add_child(en_3d)
		return
	for lado in [[Vector3(1.0, 0.04, 0.05), Vector3(0, 0.33, 0)], [Vector3(1.0, 0.04, 0.05), Vector3(0, -0.33, 0)],
			[Vector3(0.04, 0.7, 0.05), Vector3(0.5, 0, 0)], [Vector3(0.04, 0.7, 0.05), Vector3(-0.5, 0, 0)]]:
		var pieza := _caja(self, lado[0], centro + lado[1], marco)
		pieza.name = "marco_tele"


func _crear_libros() -> void:
	var libros := _examinable("libros", TEXTO_LIBROS, Vector2(5.0, 11.4), Vector3(0.8, 0.5, 0.5))
	if Modelos.poner(libros, "libros_tv"):
		return
	var colores := [Color(0.55, 0.3, 0.28), Color(0.3, 0.38, 0.5), Color(0.62, 0.55, 0.38), Color(0.35, 0.45, 0.36), Color(0.5, 0.48, 0.45)]
	for pila in 3:
		var alto := 0.0
		for i in 4 + pila:
			var grosor := 0.035 + 0.01 * ((i + pila) % 3)
			var libro := _caja(libros, Vector3(0.24, grosor, 0.17), Vector3(-0.27 + pila * 0.27, alto + grosor / 2.0, 0.02 * (i % 2)), _material(colores[(i + pila) % colores.size()]))
			libro.rotation.y = 0.12 * ((i + pila) % 3) - 0.1
			alto += grosor


func _crear_enchufe() -> void:
	var placa: Node3D = Modelos.copia("enchufe")
	if placa:
		placa.position = _en_plano(ENCHUFE.x, ENCHUFE.y, 0.3)
		add_child(placa)
	else:
		placa = _caja(self, Vector3(0.015, 0.11, 0.07), _en_plano(ENCHUFE.x, ENCHUFE.y, 0.3), _material(Color(0.93, 0.93, 0.91)))
	placa.name = "enchufe"


func _examinable(nombre: String, descripcion: String, en: Vector2, tamano: Vector3) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = nombre
	cuerpo.set_script(load("res://scripts/examinable.gd"))
	cuerpo.descripcion = descripcion
	cuerpo.position = _en_plano(en.x, en.y, 0.0)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = tamano
	forma.position.y = tamano.y / 2.0
	cuerpo.add_child(forma)
	add_child(cuerpo)
	return cuerpo


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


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
	return Vector3(x - CENTRO.x, alto + ALTO_PISO, CENTRO.y - y)


func _estado() -> Node:
	return get_node("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
