extends Node3D

# Los muebles de la casa y del hospital (tarea 4.7). Cada mueble tiene dos
# versiones en el mismo lugar: la del hospital (metal, blanco, clínico) y la de
# la casa (madera, telas). Cambian según la capa real (capa_real.gd), igual que
# las paredes (apartamento.gdshader):
# - Actos I y II: solo la del hospital (la capa real nunca pasa de la mitad).
# - Acto III: se disuelven de una a la otra con el vaivén de la superposición.
# - El destello del cuarto de TV: todo de casa.
# - Menos los de SIEMPRE_DE_HOSPITAL (la mesita del celular): nunca cambian.
# La cama del dormitorio (acto_1_objetos.gd) también tiene su versión de casa.
#
# Son solo decoración: no se miran con E, para no confundirse con los puzles.
# Tienen choque para no atravesarlos, y llevan polvo en el Acto II.
# No tapan los puzles: los números del puzle 1, las paredes donde se esconde el
# cuadro, las líneas azul y roja, el cable del cargador, las rejillas del ducto,
# las puertas, los interruptores, ni las ventanas y espejos del Compañero.
# Están hechos con cajas y cilindros, como el resto de los muebles.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.
# giro 0: el frente del mueble mira al sur; 90, al este; -90, al oeste; 180, al norte.

const CENTRO := Vector2(7.0, 6.0)
const ALTO_PISO := 3.0
# la capa real desde la que el mueble ya es de casa (como el "real" del shader)
const CASA_DESDE := 0.5
const CASA_HASTA := 0.85
# Nunca cambian: siempre la versión del hospital. La mesita del celular, para que
# el celular no cambie de altura ni de lugar (al cambiar, a veces no se podía tomar).
const SIEMPRE_DE_HOSPITAL := ["mesita_dormitorio"]

# nombre, piso, lugar (x, y), giro (grados), choque (ancho, alto, fondo), hospital, casa
const MUEBLES := [
	# dormitorio (habitación de paciente)
	["mesita_dormitorio", 1, Vector2(10.45, 11.55), 0.0, Vector3(0.45, 0.75, 0.4), "mesita_ruedas", "mesita_noche"],
	["silla_dormitorio", 1, Vector2(11.3, 10.2), 160.0, Vector3(0.5, 0.9, 0.5), "silla_plastico", "silla_ropa"],
	["portasuero", 1, Vector2(8.1, 10.6), 0.0, Vector3(0.4, 1.8, 0.4), "portasuero", "perchero"],
	["comoda", 1, Vector2(13.7, 11.4), -90.0, Vector3(0.8, 1.6, 0.5), "armario_metal", "comoda"],
	# sala y comedor (sala de día)
	["sofa", 1, Vector2(0.5, 2.6), 90.0, Vector3(2.0, 0.9, 0.9), "fila_sillas", "sofa"],
	["estante_sala", 1, Vector2(5.4, 4.75), 0.0, Vector3(0.8, 1.6, 0.3), "estanteria_metal", "estante_libros"],
	["mesa_comedor", 1, Vector2(1.4, 8.4), 0.0, Vector3(1.2, 0.75, 0.8), "mesa_plegable", "mesa_comedor"],
	["silla_comedor_1", 1, Vector2(0.5, 8.4), 90.0, Vector3(0.45, 0.9, 0.45), "silla_plastico", "silla_madera"],
	["silla_comedor_2", 1, Vector2(2.3, 8.4), -90.0, Vector3(0.45, 0.9, 0.45), "silla_plastico", "silla_madera"],
	# cocina (sala de curaciones)
	["mesada", 1, Vector2(8.8, 0.32), 180.0, Vector3(2.0, 0.9, 0.6), "gabinetes_blancos", "mesada"],
	["refrigerador", 1, Vector2(13.62, 4.6), -90.0, Vector3(0.6, 1.8, 0.65), "armario_medicamentos", "refrigerador"],
	["estufa", 1, Vector2(12.9, 0.33), 180.0, Vector3(0.6, 0.9, 0.6), "carro_curaciones", "estufa"],
	# lavado (lavandería)
	["lavadora", 1, Vector2(7.85, 7.6), 0.0, Vector3(0.6, 0.9, 0.6), "carro_ropa", "lavadora"],
	["tendedero", 1, Vector2(8.9, 7.65), 0.0, Vector3(0.9, 1.1, 0.45), "carro_sabanas", "tendedero"],
	# baño
	["lavamanos", 1, Vector2(3.3, 6.25), 90.0, Vector3(0.55, 0.9, 0.45), "lavamanos_hospital", "lavamanos_casa"],
	["inodoro", 1, Vector2(3.45, 7.1), 90.0, Vector3(0.4, 0.8, 0.65), "inodoro_barras", "inodoro"],
	# estudio (consultorio)
	["librero", 1, Vector2(2.0, 9.2), 180.0, Vector3(1.0, 1.8, 0.35), "archivador", "librero"],
	["camilla", 1, Vector2(4.1, 9.42), 180.0, Vector3(1.9, 0.75, 0.7), "camilla", "sillon"],
	["silla_escritorio", 1, Vector2(2.05, 11.2), -90.0, Vector3(0.5, 0.9, 0.5), "taburete", "silla_escritorio"],
	# recibidor (recepción)
	["banca", 1, Vector2(7.3, 1.5), -90.0, Vector3(0.8, 0.5, 0.3), "banca_espera", "zapatero"],
	# ático (depósito)
	["estantes_atico", 2, Vector2(0.3, 4.0), 90.0, Vector3(1.2, 1.8, 0.45), "estantes_metal", "cajas_mudanza"],
	["fondo_atico", 2, Vector2(1.5, 8.5), 180.0, Vector3(1.4, 1.0, 0.5), "sillas_apiladas", "bicicleta"],
	["cajas_atico", 2, Vector2(1.0, 0.45), 0.0, Vector3(1.0, 0.6, 0.6), "cajas_insumos", "maleta_cajas"],
	# baño con bañera (sala de baños)
	["banera", 2, Vector2(4.3, 5.42), 180.0, Vector3(1.6, 0.6, 0.75), "banera_barandas", "banera_cortina"],
	["lavamanos_2", 2, Vector2(3.3, 7.0), 90.0, Vector3(0.55, 0.9, 0.45), "lavamanos_hospital", "lavamanos_casa"],
	# rellano (sala de espera)
	["rincon_rellano", 2, Vector2(8.2, 5.2), 0.0, Vector3(0.28, 1.5, 0.28), "planta_plastico", "lampara_pie"],
	# huéspedes (otra habitación)
	["cama_huespedes", 2, Vector2(12.5, 11.45), 0.0, Vector3(2.0, 0.65, 0.95), "cama_sin_sabanas", "cama_huespedes"],
	["mesita_huespedes", 2, Vector2(13.75, 11.5), -90.0, Vector3(0.4, 0.75, 0.45), "mesita_ruedas", "maleta_abierta"],
]

# colores
const BLANCO := Color(0.9, 0.91, 0.92)
const METAL := Color(0.68, 0.7, 0.72)
const METAL_OSCURO := Color(0.42, 0.44, 0.47)
const CELESTE := Color(0.6, 0.71, 0.77)
const PLASTICO := Color(0.55, 0.66, 0.74)
const COLCHON := Color(0.78, 0.84, 0.88)
const MADERA := Color(0.5, 0.38, 0.27)
const MADERA_CLARA := Color(0.62, 0.5, 0.36)
const TELA := Color(0.43, 0.42, 0.38)
const TELA_VERDE := Color(0.38, 0.45, 0.4)
const ROPA := Color(0.35, 0.38, 0.48)
const CARTON := Color(0.6, 0.47, 0.32)
const LOZA := Color(0.93, 0.93, 0.9)

var muebles := {}   # nombre -> {"hospital": Node3D, "casa": Node3D}
var real := 0.0      # 0 = todo hospital, 1 = todo casa
var _materiales := {}


func _ready() -> void:
	add_to_group("muebles")
	for dato in MUEBLES:
		_crear(dato[0], dato[1], dato[2], dato[3], dato[4], dato[5], dato[6])
	_cama_del_dormitorio.call_deferred()
	_aplicar(0.0)


func _process(_delta: float) -> void:
	var capa := get_tree().get_first_node_in_group("capa_real")
	if capa:
		_aplicar(smoothstep(CASA_DESDE, CASA_HASTA, capa.capa))


# Cuánto se ve cada versión: el hospital se disuelve mientras aparece la casa.
func _aplicar(valor: float) -> void:
	real = valor
	for nombre in muebles:
		var casa := 0.0 if nombre in SIEMPRE_DE_HOSPITAL else real
		_mostrar(muebles[nombre].hospital, 1.0 - casa)
		_mostrar(muebles[nombre].casa, casa)


func _mostrar(version: Node3D, cuanto: float) -> void:
	if version == null:
		return
	version.visible = cuanto > 0.01
	if not version.visible:
		return
	for malla: GeometryInstance3D in version.find_children("*", "GeometryInstance3D", true, false):
		malla.transparency = 1.0 - cuanto


func _crear(nombre: String, piso: int, en: Vector2, giro: float, choque: Vector3, hospital: String, casa: String) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = nombre
	cuerpo.position = _en_plano(en.x, en.y, piso)
	cuerpo.rotation.y = deg_to_rad(giro)
	add_child(cuerpo)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = choque
	forma.position.y = choque.y / 2.0
	cuerpo.add_child(forma)
	var versiones := {}
	versiones["casa"] = null   # (los de SIEMPRE_DE_HOSPITAL no tienen)
	for lado in [["hospital", hospital], ["casa", casa]]:
		if lado[0] == "casa" and nombre in SIEMPRE_DE_HOSPITAL:
			continue
		var version := Node3D.new()
		version.name = lado[0]
		cuerpo.add_child(version)
		call("_" + lado[1], version)
		versiones[lado[0]] = version
	muebles[nombre] = versiones


# La cama de hospital del dormitorio (acto_1_objetos.gd) se queda como está; se
# le agrega la versión de casa: una cama de madera con cabecera.
func _cama_del_dormitorio() -> void:
	var cama := get_node_or_null("../acto_1_objetos/cama")
	if cama == null:
		return
	var hospital := Node3D.new()
	hospital.name = "hospital"
	cama.add_child(hospital)   # primero en la escena, en el mismo lugar que la cama: así las piezas no se mueven
	for malla in cama.get_children().filter(func(n): return n is GeometryInstance3D):
		malla.reparent(hospital, false)
	var casa := Node3D.new()
	casa.name = "casa"
	cama.add_child(casa)
	_cama_casa(casa)
	# el polvo ya se puso (capa_real.gd) antes de armar esta versión: se le pone ahora
	var capa := get_tree().get_first_node_in_group("capa_real")
	if capa and capa.polvo:
		for malla: MeshInstance3D in casa.find_children("*", "MeshInstance3D", true, false):
			malla.material_overlay = capa.polvo
	muebles["cama_dormitorio"] = {"hospital": hospital, "casa": casa}
	_aplicar(real)


# ------------------------------------------------------------------
# las versiones: del hospital y de la casa (el frente mira a +z)
# ------------------------------------------------------------------

# --- dormitorio y huéspedes ---

func _mesita_ruedas(p: Node3D) -> void:
	_caja(p, Vector3(0.45, 0.03, 0.4), Vector3(0, 0.75, 0), BLANCO)
	_caja(p, Vector3(0.4, 0.2, 0.36), Vector3(0, 0.62, 0), BLANCO)
	_caja(p, Vector3(0.05, 0.5, 0.05), Vector3(0, 0.27, -0.12), METAL)
	_caja(p, Vector3(0.4, 0.04, 0.36), Vector3(0, 0.05, 0), METAL)
	for x in [-0.17, 0.17]:
		for z in [-0.15, 0.15]:
			_cilindro(p, 0.03, 0.03, Vector3(x, 0.015, z), METAL_OSCURO)


func _mesita_noche(p: Node3D) -> void:
	_caja(p, Vector3(0.45, 0.5, 0.38), Vector3(0, 0.3, 0), MADERA)
	_caja(p, Vector3(0.4, 0.008, 0.01), Vector3(0, 0.38, 0.19), MADERA * 0.7)
	_caja(p, Vector3(0.06, 0.02, 0.02), Vector3(0, 0.45, 0.195), METAL)
	for x in [-0.19, 0.19]:
		_caja(p, Vector3(0.04, 0.05, 0.04), Vector3(x, 0.025, 0.15), MADERA * 0.8)
	_cilindro(p, 0.06, 0.03, Vector3(0.08, 0.565, -0.05), METAL_OSCURO)
	_cilindro(p, 0.01, 0.2, Vector3(0.08, 0.68, -0.05), METAL_OSCURO)
	_cilindro(p, 0.09, 0.12, Vector3(0.08, 0.82, -0.05), Color(0.9, 0.85, 0.72))   # la pantalla


func _silla_plastico(p: Node3D) -> void:
	_caja(p, Vector3(0.44, 0.04, 0.42), Vector3(0, 0.45, 0), PLASTICO)
	_caja(p, Vector3(0.44, 0.38, 0.04), Vector3(0, 0.66, -0.2), PLASTICO)
	for x in [-0.19, 0.19]:
		for z in [-0.18, 0.18]:
			_caja(p, Vector3(0.025, 0.45, 0.025), Vector3(x, 0.225, z), METAL)


func _silla_madera(p: Node3D) -> void:
	_caja(p, Vector3(0.42, 0.04, 0.42), Vector3(0, 0.46, 0), MADERA_CLARA)
	for x in [-0.18, 0.18]:
		_caja(p, Vector3(0.035, 0.85, 0.035), Vector3(x, 0.425, -0.19), MADERA_CLARA)
		_caja(p, Vector3(0.035, 0.45, 0.035), Vector3(x, 0.225, 0.18), MADERA_CLARA)
	for alto in [0.62, 0.78]:
		_caja(p, Vector3(0.38, 0.06, 0.02), Vector3(0, alto, -0.19), MADERA_CLARA)


func _silla_ropa(p: Node3D) -> void:
	_silla_madera(p)
	var ropa := _caja(p, Vector3(0.4, 0.08, 0.36), Vector3(0.02, 0.52, 0.03), ROPA)
	ropa.rotation.y = 0.2
	_caja(p, Vector3(0.36, 0.3, 0.03), Vector3(0, 0.7, -0.17), ROPA * 1.1)   # una camisa colgada del respaldo


func _portasuero(p: Node3D) -> void:
	_cilindro(p, 0.015, 1.8, Vector3(0, 0.9, 0), METAL)
	for giro in 5:
		var pata := _caja(p, Vector3(0.32, 0.025, 0.03), Vector3(0, 0.03, 0), METAL)
		pata.rotation.y = giro * TAU / 5.0
	_caja(p, Vector3(0.3, 0.015, 0.015), Vector3(0, 1.78, 0), METAL)
	_caja(p, Vector3(0.1, 0.16, 0.03), Vector3(0.12, 1.62, 0), Color(0.86, 0.9, 0.92))   # la bolsa


func _perchero(p: Node3D) -> void:
	_cilindro(p, 0.02, 1.7, Vector3(0, 0.85, 0), MADERA)
	_cilindro(p, 0.16, 0.03, Vector3(0, 0.015, 0), MADERA)
	for giro in 4:
		var gancho := _caja(p, Vector3(0.14, 0.02, 0.02), Vector3(0, 1.62, 0), MADERA)
		gancho.rotation.y = giro * TAU / 4.0
	_caja(p, Vector3(0.36, 0.8, 0.12), Vector3(0.0, 1.2, 0.08), Color(0.4, 0.33, 0.28))   # un abrigo


func _armario_metal(p: Node3D) -> void:
	_caja(p, Vector3(0.78, 1.6, 0.48), Vector3(0, 0.8, 0), Color(0.82, 0.85, 0.86))
	_caja(p, Vector3(0.006, 1.5, 0.01), Vector3(0, 0.8, 0.245), METAL_OSCURO)
	for x in [-0.07, 0.07]:
		_caja(p, Vector3(0.02, 0.12, 0.02), Vector3(x, 0.95, 0.25), METAL)
	for x in [-0.2, 0.2]:
		for alto in [1.4, 1.43, 1.46]:
			_caja(p, Vector3(0.18, 0.008, 0.01), Vector3(x, alto, 0.245), METAL_OSCURO)   # las rendijas


func _comoda(p: Node3D) -> void:
	_caja(p, Vector3(0.78, 0.85, 0.46), Vector3(0, 0.47, 0), MADERA)
	for alto in [0.25, 0.5, 0.75]:
		_caja(p, Vector3(0.72, 0.008, 0.01), Vector3(0, alto + 0.11, 0.235), MADERA * 0.7)
		_caja(p, Vector3(0.1, 0.02, 0.02), Vector3(0, alto, 0.24), METAL)
	_caja(p, Vector3(0.3, 0.22, 0.02), Vector3(0.15, 1.0, -0.15), Color(0.82, 0.8, 0.75))   # un portarretratos, de espaldas


func _cama_casa(p: Node3D) -> void:
	# la cama del dormitorio: 2 m de largo a lo largo de x, la cabecera al oeste
	_caja(p, Vector3(2.0, 0.3, 0.95), Vector3(0, 0.2, 0), MADERA)
	_caja(p, Vector3(1.95, 0.18, 0.9), Vector3(0, 0.44, 0), LOZA)
	_caja(p, Vector3(1.3, 0.06, 0.94), Vector3(0.32, 0.55, 0), Color(0.55, 0.42, 0.42))   # el cobertor, arrugado
	_caja(p, Vector3(0.35, 0.1, 0.6), Vector3(-0.78, 0.58, 0), LOZA)                       # la almohada
	_caja(p, Vector3(0.06, 1.0, 0.98), Vector3(-1.0, 0.5, 0), MADERA * 0.85)               # la cabecera


func _cama_sin_sabanas(p: Node3D) -> void:
	_caja(p, Vector3(1.95, 0.05, 0.9), Vector3(0, 0.45, 0), METAL)
	_caja(p, Vector3(1.9, 0.14, 0.86), Vector3(0, 0.55, 0), Color(0.66, 0.72, 0.76))     # el colchón pelado
	for x in [-0.92, 0.92]:
		for z in [-0.4, 0.4]:
			_caja(p, Vector3(0.04, 0.45, 0.04), Vector3(x, 0.225, z), METAL)
	_caja(p, Vector3(0.04, 0.6, 0.9), Vector3(-0.98, 0.75, 0), METAL)
	for z in [-0.47, 0.47]:
		_caja(p, Vector3(1.0, 0.02, 0.02), Vector3(-0.2, 0.75, z), METAL)                   # las barandas


func _cama_huespedes(p: Node3D) -> void:
	_cama_casa(p)
	_caja(p, Vector3(0.5, 0.2, 0.32), Vector3(0.65, 0.68, 0.1), Color(0.24, 0.27, 0.32))  # una maleta sobre la cama


func _maleta_abierta(p: Node3D) -> void:
	_caja(p, Vector3(0.42, 0.14, 0.6), Vector3(0, 0.07, 0), Color(0.24, 0.27, 0.32))
	var tapa := _caja(p, Vector3(0.42, 0.6, 0.04), Vector3(0, 0.33, -0.32), Color(0.24, 0.27, 0.32))
	tapa.rotation.x = -0.25
	_caja(p, Vector3(0.36, 0.05, 0.5), Vector3(0, 0.15, 0.02), ROPA)


# --- sala y comedor ---

func _fila_sillas(p: Node3D) -> void:
	_caja(p, Vector3(1.9, 0.05, 0.06), Vector3(0, 0.38, -0.05), METAL)
	for x in [-0.8, 0.8]:
		_caja(p, Vector3(0.05, 0.4, 0.45), Vector3(x, 0.2, 0), METAL)
	for x in [-0.6, 0.0, 0.6]:
		_caja(p, Vector3(0.5, 0.04, 0.44), Vector3(x, 0.44, 0.02), PLASTICO)
		_caja(p, Vector3(0.5, 0.4, 0.04), Vector3(x, 0.66, -0.2), PLASTICO)


func _sofa(p: Node3D) -> void:
	_caja(p, Vector3(2.0, 0.42, 0.85), Vector3(0, 0.21, 0), TELA_VERDE)
	_caja(p, Vector3(2.0, 0.45, 0.2), Vector3(0, 0.6, -0.33), TELA_VERDE)
	for x in [-0.92, 0.92]:
		_caja(p, Vector3(0.16, 0.25, 0.85), Vector3(x, 0.52, 0), TELA_VERDE)
	for x in [-0.45, 0.45]:
		_caja(p, Vector3(0.85, 0.12, 0.6), Vector3(x, 0.48, 0.08), TELA_VERDE * 1.1)   # los almohadones
	var cojin := _caja(p, Vector3(0.35, 0.3, 0.1), Vector3(-0.6, 0.66, -0.18), Color(0.62, 0.48, 0.38))
	cojin.rotation.z = 0.2


func _estanteria_metal(p: Node3D) -> void:
	for x in [-0.38, 0.38]:
		_caja(p, Vector3(0.03, 1.6, 0.3), Vector3(x, 0.8, 0), METAL)
	for alto in [0.05, 0.55, 1.05, 1.55]:
		_caja(p, Vector3(0.78, 0.02, 0.3), Vector3(0, alto, 0), METAL)
	_caja(p, Vector3(0.3, 0.18, 0.22), Vector3(-0.18, 0.15, 0), BLANCO)   # cajas de insumos
	_caja(p, Vector3(0.25, 0.14, 0.2), Vector3(0.2, 0.63, 0), CELESTE)


func _estante_libros(p: Node3D) -> void:
	_caja(p, Vector3(0.8, 1.6, 0.03), Vector3(0, 0.8, -0.135), MADERA)
	for x in [-0.385, 0.385]:
		_caja(p, Vector3(0.03, 1.6, 0.3), Vector3(x, 0.8, 0), MADERA)
	for alto in [0.03, 0.55, 1.05, 1.585]:
		_caja(p, Vector3(0.77, 0.03, 0.3), Vector3(0, alto, 0), MADERA)
	var colores := [Color(0.55, 0.3, 0.28), Color(0.3, 0.38, 0.5), Color(0.62, 0.55, 0.38), Color(0.35, 0.45, 0.36)]
	for estante in 3:
		var x := -0.34
		var i := estante
		while x < 0.3:
			var ancho := 0.035 + 0.02 * ((i * 7) % 3)
			var alto := 0.32 - 0.05 * ((i * 5) % 3)
			_caja(p, Vector3(ancho, alto, 0.2), Vector3(x + ancho / 2.0, 0.045 + estante * 0.51 + alto / 2.0, 0.02), colores[i % colores.size()])
			x += ancho + 0.005
			i += 1


func _mesa_plegable(p: Node3D) -> void:
	_caja(p, Vector3(1.2, 0.03, 0.75), Vector3(0, 0.73, 0), BLANCO)
	for x in [-0.5, 0.5]:
		_caja(p, Vector3(0.03, 0.72, 0.6), Vector3(x, 0.36, 0), METAL)
	_caja(p, Vector3(0.25, 0.01, 0.18), Vector3(0.2, 0.75, 0.1), CELESTE)   # unas revistas


func _mesa_comedor(p: Node3D) -> void:
	_caja(p, Vector3(1.2, 0.05, 0.8), Vector3(0, 0.73, 0), MADERA)
	for x in [-0.52, 0.52]:
		for z in [-0.32, 0.32]:
			_caja(p, Vector3(0.06, 0.71, 0.06), Vector3(x, 0.355, z), MADERA * 0.85)
	_cilindro(p, 0.1, 0.02, Vector3(0, 0.765, 0), LOZA)   # un plato solo


# --- cocina ---

func _gabinetes_blancos(p: Node3D) -> void:
	_caja(p, Vector3(2.0, 0.86, 0.58), Vector3(0, 0.43, 0), BLANCO)
	_caja(p, Vector3(2.0, 0.03, 0.6), Vector3(0, 0.875, 0), METAL)   # mesada de acero
	for x in [-0.66, 0.0, 0.66]:
		_caja(p, Vector3(0.006, 0.7, 0.01), Vector3(x, 0.43, 0.295), METAL_OSCURO)
	_caja(p, Vector3(0.5, 0.02, 0.38), Vector3(0.5, 0.89, 0), METAL_OSCURO)   # la pileta
	_cilindro(p, 0.015, 0.3, Vector3(0.5, 1.03, -0.22), METAL)
	_caja(p, Vector3(0.18, 0.25, 0.08), Vector3(-0.6, 1.3, -0.26), BLANCO)   # dispensador de jabón


func _mesada(p: Node3D) -> void:
	_caja(p, Vector3(2.0, 0.84, 0.58), Vector3(0, 0.42, 0), MADERA)
	_caja(p, Vector3(2.02, 0.04, 0.62), Vector3(0, 0.86, 0), Color(0.75, 0.72, 0.66))
	for x in [-0.66, 0.0, 0.66]:
		_caja(p, Vector3(0.006, 0.7, 0.01), Vector3(x, 0.42, 0.295), MADERA * 0.6)
	_caja(p, Vector3(0.5, 0.02, 0.38), Vector3(0.5, 0.885, 0), METAL)
	_cilindro(p, 0.015, 0.3, Vector3(0.5, 1.03, -0.22), METAL)
	for i in 3:
		_cilindro(p, 0.09, 0.02, Vector3(0.48 + i * 0.01, 0.9 + i * 0.02, 0.02), LOZA)   # platos en la pileta
	_cilindro(p, 0.05, 0.12, Vector3(-0.6, 0.94, -0.1), Color(0.4, 0.42, 0.45))         # una lata


func _armario_medicamentos(p: Node3D) -> void:
	_caja(p, Vector3(0.6, 1.8, 0.55), Vector3(0, 0.9, 0), BLANCO)
	_caja(p, Vector3(0.52, 0.8, 0.01), Vector3(0, 1.3, 0.28), Color(0.7, 0.8, 0.85))   # la puerta de vidrio
	for alto in [1.05, 1.3, 1.55]:
		_caja(p, Vector3(0.5, 0.01, 0.4), Vector3(0, alto, 0), METAL)
		_caja(p, Vector3(0.08, 0.1, 0.08), Vector3(-0.12, alto + 0.05, 0), CELESTE)
	_caja(p, Vector3(0.006, 0.7, 0.01), Vector3(0, 0.45, 0.28), METAL_OSCURO)


func _refrigerador(p: Node3D) -> void:
	_caja(p, Vector3(0.6, 1.8, 0.62), Vector3(0, 0.9, 0), Color(0.88, 0.86, 0.8))
	_caja(p, Vector3(0.58, 0.008, 0.01), Vector3(0, 1.25, 0.315), METAL_OSCURO)
	for alto in [0.8, 1.5]:
		_caja(p, Vector3(0.03, 0.3, 0.04), Vector3(0.24, alto, 0.33), METAL)
	_caja(p, Vector3(0.1, 0.1, 0.01), Vector3(-0.1, 1.45, 0.32), Color(0.8, 0.6, 0.3))   # un imán con una nota


func _carro_curaciones(p: Node3D) -> void:
	for alto in [0.1, 0.5, 0.88]:
		_caja(p, Vector3(0.58, 0.02, 0.45), Vector3(0, alto, 0), METAL)
	for x in [-0.27, 0.27]:
		for z in [-0.2, 0.2]:
			_caja(p, Vector3(0.025, 0.86, 0.025), Vector3(x, 0.47, z), METAL)
	_caja(p, Vector3(0.2, 0.06, 0.15), Vector3(-0.1, 0.92, 0), BLANCO)   # gasas
	_cilindro(p, 0.04, 0.1, Vector3(0.15, 0.94, 0.05), CELESTE)


func _estufa(p: Node3D) -> void:
	_caja(p, Vector3(0.6, 0.86, 0.58), Vector3(0, 0.43, 0), Color(0.86, 0.85, 0.82))
	_caja(p, Vector3(0.5, 0.3, 0.01), Vector3(0, 0.35, 0.295), METAL_OSCURO)   # el horno
	for x in [-0.14, 0.14]:
		for z in [-0.12, 0.12]:
			_cilindro(p, 0.07, 0.01, Vector3(x, 0.87, z), METAL_OSCURO)
	_cilindro(p, 0.12, 0.14, Vector3(0.14, 0.95, 0.12), METAL)   # una olla


# --- lavado ---

func _carro_ropa(p: Node3D) -> void:
	for x in [-0.27, 0.27]:
		for z in [-0.25, 0.25]:
			_caja(p, Vector3(0.025, 0.85, 0.025), Vector3(x, 0.43, z), METAL)
	_caja(p, Vector3(0.52, 0.6, 0.48), Vector3(0, 0.5, 0), Color(0.72, 0.76, 0.8))   # la bolsa de tela
	_caja(p, Vector3(0.45, 0.08, 0.4), Vector3(0, 0.84, 0), BLANCO)                  # sábanas sucias


func _lavadora(p: Node3D) -> void:
	_caja(p, Vector3(0.6, 0.85, 0.6), Vector3(0, 0.425, 0), Color(0.9, 0.9, 0.88))
	var puerta := _cilindro(p, 0.18, 0.02, Vector3(0, 0.45, 0.31), METAL_OSCURO)
	puerta.rotation.x = PI / 2
	var vidrio := _cilindro(p, 0.14, 0.025, Vector3(0, 0.45, 0.315), Color(0.5, 0.55, 0.6))
	vidrio.rotation.x = PI / 2
	_caja(p, Vector3(0.5, 0.08, 0.02), Vector3(0, 0.78, 0.3), METAL)


func _carro_sabanas(p: Node3D) -> void:
	for alto in [0.1, 0.55, 1.0]:
		_caja(p, Vector3(0.88, 0.02, 0.42), Vector3(0, alto, 0), METAL)
		_caja(p, Vector3(0.75, 0.12, 0.35), Vector3(0, alto + 0.07, 0), BLANCO)
	for x in [-0.43, 0.43]:
		_caja(p, Vector3(0.025, 1.05, 0.025), Vector3(x, 0.52, 0.19), METAL)
		_caja(p, Vector3(0.025, 1.05, 0.025), Vector3(x, 0.52, -0.19), METAL)


func _tendedero(p: Node3D) -> void:
	for x in [-0.43, 0.43]:
		var pata := _caja(p, Vector3(0.02, 1.1, 0.02), Vector3(x, 0.55, 0), METAL)
		pata.rotation.x = 0.25
		var otra := _caja(p, Vector3(0.02, 1.1, 0.02), Vector3(x, 0.55, 0), METAL)
		otra.rotation.x = -0.25
	for z in [-0.12, 0.0, 0.12]:
		_caja(p, Vector3(0.86, 0.01, 0.01), Vector3(0, 1.0, z), METAL)
	for i in 3:
		_caja(p, Vector3(0.22, 0.35, 0.01), Vector3(-0.25 + i * 0.25, 0.82, -0.12 + i * 0.12), [ROPA, Color(0.8, 0.78, 0.72), TELA_VERDE][i])


# --- baños ---

func _lavamanos_hospital(p: Node3D) -> void:
	_caja(p, Vector3(0.55, 0.15, 0.42), Vector3(0, 0.8, 0.02), BLANCO)
	_caja(p, Vector3(0.1, 0.7, 0.1), Vector3(0, 0.37, -0.12), BLANCO)
	_cilindro(p, 0.015, 0.18, Vector3(0, 0.95, -0.15), METAL)
	_caja(p, Vector3(0.18, 0.02, 0.03), Vector3(0, 1.04, -0.12), METAL)   # la palanca para el codo
	_caja(p, Vector3(0.5, 0.03, 0.03), Vector3(0, 0.62, 0.25), METAL)    # la barra de apoyo


func _lavamanos_casa(p: Node3D) -> void:
	_caja(p, Vector3(0.55, 0.78, 0.42), Vector3(0, 0.39, 0.02), MADERA_CLARA)
	_caja(p, Vector3(0.57, 0.05, 0.45), Vector3(0, 0.8, 0.02), LOZA)
	_cilindro(p, 0.015, 0.15, Vector3(0, 0.92, -0.15), METAL)
	_caja(p, Vector3(0.3, 0.4, 0.03), Vector3(0.38, 0.6, -0.15), Color(0.5, 0.62, 0.66))   # una toalla colgada
	_cilindro(p, 0.025, 0.1, Vector3(-0.18, 0.88, -0.12), Color(0.85, 0.75, 0.6))         # un vaso


func _inodoro_barras(p: Node3D) -> void:
	_inodoro(p)
	for x in [-0.32, 0.32]:
		_caja(p, Vector3(0.03, 0.03, 0.55), Vector3(x, 0.7, 0.05), METAL)
		_caja(p, Vector3(0.03, 0.7, 0.03), Vector3(x, 0.35, 0.3), METAL)


func _inodoro(p: Node3D) -> void:
	_cilindro(p, 0.17, 0.4, Vector3(0, 0.2, 0.08), LOZA)
	_caja(p, Vector3(0.36, 0.04, 0.42), Vector3(0, 0.42, 0.08), LOZA)
	_caja(p, Vector3(0.38, 0.38, 0.16), Vector3(0, 0.62, -0.22), LOZA)   # el tanque


func _banera_barandas(p: Node3D) -> void:
	_banera(p)
	for x in [-0.5, 0.5]:
		_caja(p, Vector3(0.03, 0.35, 0.03), Vector3(x, 0.72, 0.36), METAL)
	_caja(p, Vector3(1.03, 0.03, 0.03), Vector3(0, 0.9, 0.36), METAL)
	_caja(p, Vector3(0.4, 0.04, 0.35), Vector3(-0.4, 0.42, 0), PLASTICO)   # la silla de ducha
	for x in [-0.55, -0.25]:
		_caja(p, Vector3(0.03, 0.4, 0.03), Vector3(x, 0.2, 0), METAL)


func _banera_cortina(p: Node3D) -> void:
	_banera(p)
	var barra := _cilindro(p, 0.012, 1.6, Vector3(0, 1.95, 0.36), METAL)
	barra.rotation.z = PI / 2
	for i in 6:
		var pliegue := _caja(p, Vector3(0.22, 1.35, 0.02), Vector3(-0.68 + i * 0.13, 1.25, 0.37 + 0.03 * (i % 2)), Color(0.72, 0.62, 0.55))
		pliegue.rotation.y = 0.35 * (1 if i % 2 == 0 else -1)


func _banera(p: Node3D) -> void:
	_caja(p, Vector3(1.6, 0.55, 0.75), Vector3(0, 0.275, 0), LOZA)
	_caja(p, Vector3(1.45, 0.02, 0.6), Vector3(0, 0.555, 0), Color(0.78, 0.8, 0.8))   # el fondo (adentro)


# --- estudio ---

func _archivador(p: Node3D) -> void:
	for x in [-0.25, 0.25]:
		_caja(p, Vector3(0.48, 1.3, 0.33), Vector3(x, 0.65, 0), Color(0.62, 0.66, 0.68))
		for alto in [0.2, 0.52, 0.84, 1.16]:
			_caja(p, Vector3(0.44, 0.006, 0.01), Vector3(x, alto + 0.14, 0.17), METAL_OSCURO)
			_caja(p, Vector3(0.1, 0.02, 0.02), Vector3(x, alto, 0.175), METAL)
	_caja(p, Vector3(0.35, 0.25, 0.25), Vector3(0.2, 1.43, 0), BLANCO)   # una caja de expedientes


func _librero(p: Node3D) -> void:
	_estante_libros(p)
	var arriba := Node3D.new()
	p.add_child(arriba)
	_caja(arriba, Vector3(0.1, 0.12, 0.2), Vector3(0.2, 1.67, 0), Color(0.8, 0.78, 0.72))   # un cuaderno parado
	for i in 2:
		_caja(p, Vector3(0.22, 0.3, 0.22), Vector3(-0.25 + i * 0.5, 1.8 - 0.05, 0), CARTON)


func _camilla(p: Node3D) -> void:
	_caja(p, Vector3(1.85, 0.08, 0.65), Vector3(0, 0.66, 0), CELESTE)
	_caja(p, Vector3(1.8, 0.004, 0.45), Vector3(0, 0.705, 0), BLANCO)   # el papel
	var cabecera := _caja(p, Vector3(0.5, 0.06, 0.65), Vector3(-0.78, 0.78, 0), CELESTE)
	cabecera.rotation.z = -0.4
	_caja(p, Vector3(1.75, 0.5, 0.55), Vector3(0, 0.36, 0), METAL)
	var rollo := _cilindro(p, 0.06, 0.66, Vector3(0.95, 0.72, 0), BLANCO)   # el rollo de papel
	rollo.rotation.x = PI / 2


func _sillon(p: Node3D) -> void:
	_caja(p, Vector3(0.9, 0.42, 0.8), Vector3(0.4, 0.21, 0.05), TELA)
	_caja(p, Vector3(0.9, 0.5, 0.18), Vector3(0.4, 0.62, -0.28), TELA)
	for x in [0.0, 0.8]:
		_caja(p, Vector3(0.12, 0.22, 0.8), Vector3(x, 0.52, 0.05), TELA)
	_caja(p, Vector3(0.45, 0.04, 0.4), Vector3(-0.5, 0.45, 0.0), MADERA)   # una mesita con una taza
	_caja(p, Vector3(0.04, 0.43, 0.04), Vector3(-0.5, 0.215, 0.0), MADERA)
	_cilindro(p, 0.035, 0.08, Vector3(-0.45, 0.51, 0.05), LOZA)


func _taburete(p: Node3D) -> void:
	_cilindro(p, 0.18, 0.06, Vector3(0, 0.55, 0), METAL_OSCURO)
	_cilindro(p, 0.025, 0.5, Vector3(0, 0.28, 0), METAL)
	for giro in 5:
		var pata := _caja(p, Vector3(0.26, 0.025, 0.03), Vector3(0, 0.04, 0), METAL)
		pata.rotation.y = giro * TAU / 5.0


func _silla_escritorio(p: Node3D) -> void:
	_caja(p, Vector3(0.46, 0.08, 0.44), Vector3(0, 0.48, 0), Color(0.25, 0.26, 0.28))
	_caja(p, Vector3(0.44, 0.5, 0.06), Vector3(0, 0.82, -0.2), Color(0.25, 0.26, 0.28))
	_cilindro(p, 0.025, 0.42, Vector3(0, 0.23, 0), METAL)
	for giro in 5:
		var pata := _caja(p, Vector3(0.28, 0.025, 0.03), Vector3(0, 0.04, 0), METAL_OSCURO)
		pata.rotation.y = giro * TAU / 5.0


# --- recibidor ---

func _banca_espera(p: Node3D) -> void:
	_caja(p, Vector3(0.8, 0.04, 0.28), Vector3(0, 0.44, 0), PLASTICO)
	for x in [-0.35, 0.35]:
		_caja(p, Vector3(0.04, 0.44, 0.24), Vector3(x, 0.22, 0), METAL)
	_caja(p, Vector3(0.1, 0.22, 0.08), Vector3(0.0, 1.25, -0.11), BLANCO)   # alcohol en gel, en la pared


func _zapatero(p: Node3D) -> void:
	_caja(p, Vector3(0.8, 0.45, 0.28), Vector3(0, 0.225, 0), MADERA)
	_caja(p, Vector3(0.74, 0.01, 0.01), Vector3(0, 0.22, 0.14), MADERA * 0.7)
	for x in [-0.15, 0.12]:
		_caja(p, Vector3(0.11, 0.08, 0.26), Vector3(x, 0.49, 0.0), Color(0.22, 0.2, 0.2))   # un par de zapatos


# --- ático ---

func _estantes_metal(p: Node3D) -> void:
	for x in [-0.58, 0.58]:
		_caja(p, Vector3(0.03, 1.8, 0.42), Vector3(x, 0.9, 0), METAL)
	for alto in [0.05, 0.6, 1.15, 1.7]:
		_caja(p, Vector3(1.18, 0.02, 0.42), Vector3(0, alto, 0), METAL)
	for estante in 3:
		for i in 2:
			_caja(p, Vector3(0.4, 0.3, 0.32), Vector3(-0.28 + i * 0.55, 0.22 + estante * 0.55, 0), [BLANCO, CELESTE][(i + estante) % 2])


func _cajas_mudanza(p: Node3D) -> void:
	var lugares := [Vector3(-0.35, 0.2, 0.0), Vector3(0.3, 0.2, 0.02), Vector3(-0.3, 0.6, 0.0), Vector3(0.0, 0.95, 0.0)]
	for i in lugares.size():
		var caja := _caja(p, Vector3(0.48, 0.4, 0.4), lugares[i], CARTON * (0.9 + 0.08 * i))
		caja.rotation.y = 0.12 * (i % 2) - 0.05
		_caja(p, Vector3(0.48, 0.006, 0.05), lugares[i] + Vector3(0, 0.2, 0), Color(0.75, 0.7, 0.55))   # la cinta


func _sillas_apiladas(p: Node3D) -> void:
	for i in 4:
		var silla := Node3D.new()
		silla.position = Vector3(-0.35, i * 0.08, 0.0)
		p.add_child(silla)
		_silla_plastico(silla)
	_caja(p, Vector3(0.5, 0.6, 0.4), Vector3(0.4, 0.3, 0), Color(0.72, 0.76, 0.8))   # una caja de sábanas


func _bicicleta(p: Node3D) -> void:
	for x in [-0.5, 0.5]:
		var rueda := _cilindro(p, 0.32, 0.03, Vector3(x, 0.33, 0), Color(0.15, 0.15, 0.15))
		rueda.rotation.x = PI / 2
	var cuadro := _caja(p, Vector3(0.9, 0.03, 0.03), Vector3(0, 0.6, 0), Color(0.55, 0.2, 0.18))
	cuadro.rotation.z = 0.1
	_caja(p, Vector3(0.03, 0.4, 0.03), Vector3(-0.15, 0.45, 0), Color(0.55, 0.2, 0.18))
	_caja(p, Vector3(0.18, 0.04, 0.08), Vector3(-0.15, 0.68, 0), Color(0.15, 0.15, 0.15))   # el asiento
	_caja(p, Vector3(0.03, 0.03, 0.4), Vector3(0.45, 0.8, 0), METAL)                        # el manubrio


func _cajas_insumos(p: Node3D) -> void:
	for i in 3:
		_caja(p, Vector3(0.3, 0.25, 0.4), Vector3(-0.32 + i * 0.32, 0.125, 0), [BLANCO, CELESTE, BLANCO][i])
	_caja(p, Vector3(0.3, 0.25, 0.4), Vector3(-0.16, 0.375, 0), BLANCO)


func _maleta_cajas(p: Node3D) -> void:
	_caja(p, Vector3(0.5, 0.65, 0.22), Vector3(-0.2, 0.33, 0.05), Color(0.24, 0.27, 0.32))   # una maleta parada
	_caja(p, Vector3(0.45, 0.4, 0.45), Vector3(0.28, 0.2, 0.0), CARTON)


# --- rellano ---

func _planta_plastico(p: Node3D) -> void:
	_cilindro(p, 0.14, 0.3, Vector3(0, 0.15, 0), BLANCO)
	for i in 6:
		var hoja := _caja(p, Vector3(0.05, 0.55, 0.12), Vector3(0, 0.55, 0), Color(0.42, 0.6, 0.45))
		hoja.rotation = Vector3(0.35, i * TAU / 6.0, 0.0)


func _lampara_pie(p: Node3D) -> void:
	_cilindro(p, 0.015, 1.4, Vector3(0, 0.7, 0), METAL_OSCURO)
	_cilindro(p, 0.13, 0.03, Vector3(0, 0.015, 0), METAL_OSCURO)
	_cilindro(p, 0.16, 0.22, Vector3(0, 1.45, 0), Color(0.9, 0.85, 0.72))


func _sillas_espera(p: Node3D) -> void:
	_caja(p, Vector3(1.0, 0.04, 0.06), Vector3(0, 0.38, -0.05), METAL)
	for x in [-0.25, 0.25]:
		_caja(p, Vector3(0.46, 0.04, 0.44), Vector3(x, 0.44, 0.02), PLASTICO)
		_caja(p, Vector3(0.46, 0.4, 0.04), Vector3(x, 0.66, -0.2), PLASTICO)
	for x in [-0.45, 0.45]:
		_caja(p, Vector3(0.04, 0.4, 0.4), Vector3(x, 0.2, 0), METAL)


func _sillon_lectura(p: Node3D) -> void:
	_caja(p, Vector3(0.8, 0.42, 0.75), Vector3(-0.15, 0.21, 0.02), TELA_VERDE)
	_caja(p, Vector3(0.8, 0.55, 0.15), Vector3(-0.15, 0.68, -0.27), TELA_VERDE)
	_cilindro(p, 0.015, 1.5, Vector3(0.38, 0.75, -0.15), METAL_OSCURO)   # la lámpara de pie
	_cilindro(p, 0.13, 0.03, Vector3(0.38, 0.015, -0.15), METAL_OSCURO)
	_cilindro(p, 0.16, 0.2, Vector3(0.38, 1.55, -0.15), Color(0.9, 0.85, 0.72))
	_caja(p, Vector3(0.2, 0.03, 0.28), Vector3(-0.15, 0.44, 0.1), Color(0.55, 0.3, 0.28))   # un libro abierto


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _material(color: Color) -> StandardMaterial3D:
	var clave := color.to_html()
	if not _materiales.has(clave):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.75
		_materiales[clave] = material
	return _materiales[clave]


func _caja(padre: Node3D, tamano: Vector3, en: Vector3, color: Color) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = tamano
	malla.mesh.material = _material(color)
	malla.position = en
	padre.add_child(malla)
	return malla


func _cilindro(padre: Node3D, radio: float, alto: float, en: Vector3, color: Color) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = CylinderMesh.new()
	malla.mesh.top_radius = radio
	malla.mesh.bottom_radius = radio
	malla.mesh.height = alto
	malla.mesh.radial_segments = 14
	malla.mesh.material = _material(color)
	malla.position = en
	padre.add_child(malla)
	return malla


static func _en_plano(x: float, y: float, piso: int) -> Vector3:
	return Vector3(x - CENTRO.x, ALTO_PISO if piso == 2 else 0.0, CENTRO.y - y)
