class_name Objetos
extends RefCounted

# Los objetos que el personaje puede llevar: cómo se llaman en pantalla, qué dice
# el inventario de cada uno, qué se hace con ellos y su modelo 3D (el que se ve en
# el mundo y en la mano).
# Para agregar un objeto nuevo: su nombre en NOMBRES, su frase en DESCRIPCIONES y
# su modelo en MODELOS (o su forma con cajas en modelo()).
# - Los que van juntos (como los pedazos del plano: pedazo_plano_1, _2...) se
#   ponen en GRUPOS con cuántos son en total: el inventario los muestra en una
#   sola casilla con un contador (2/4).
# - Los que no se toman en la mano sino que abren algo van en ABREN: el texto del
#   botón, el grupo del nodo que lo abre y su función.

const NOMBRES := {
	"copia_llave": "la copia de la llave",
	"gancho": "el gancho de ropa",
	"llave_sala": "la llave de la sala",
	"llave_tv": "la llave pequeña",   # puzle 4: escondida en la planta marchita
	"pedazo_plano": "los pedazos del plano",   # puzle 4: todos en una casilla
}

const DESCRIPCIONES := {
	"copia_llave": "Una copia de la llave. No sabes de qué puerta es.",
	"gancho": "Un gancho de alambre. Es largo y delgado.",
	"llave_sala": "La llave de la sala.",
	"llave_tv": "Una llave pequeña, con tierra seca.",
	"pedazo_plano": "Pedazos de papel con partes de un dibujo.",
}

# id del grupo -> cuántos son en total (cada uno se llama <grupo>_1, <grupo>_2...)
const GRUPOS := {"pedazo_plano": 4}

# los que se usan abriendo algo, en vez de tomarlos en la mano
const ABREN := {
	"pedazo_plano": {"texto": "Armar el plano", "grupo": "puzle_4", "funcion": "abrir_visor"},
}


# Lo que se dice al tomar un objeto, o en una puerta cerrada con la mano vacía:
# los objetos solo sirven en la mano, y eso se elige en el inventario.
const AVISO_TOMAR_EN_LA_MANO := "Para usar un objeto, abre el inventario (Tab) y elige «Tomar en la mano»."
const AVISO_ABRIR := "Abre el inventario (Tab) y elige «%s»."
const SEGUNDOS_AVISO_USAR := 5.0


# Cómo se usa ese objeto: tomándolo en la mano, o abriendo lo suyo (ABREN).
static func como_usar(id: String) -> String:
	var abre: Dictionary = ABREN.get(grupo(id), {})
	return AVISO_ABRIR % abre.texto if not abre.is_empty() else AVISO_TOMAR_EN_LA_MANO


static func nombre(id: String) -> String:
	return NOMBRES.get(id, id)


static func descripcion(id: String) -> String:
	return DESCRIPCIONES.get(id, "")


# El grupo al que pertenece (pedazo_plano_2 -> pedazo_plano), o el mismo id si va solo.
static func grupo(id: String) -> String:
	for nombre_grupo: String in GRUPOS:
		if id.begins_with(nombre_grupo + "_") and id.substr(nombre_grupo.length() + 1).is_valid_int():
			return nombre_grupo
	return id


# Lo que lleva, como lo muestra el inventario: una casilla por objeto, y una sola
# por grupo con cuántos tiene de cuántos. Cada casilla: {id, cuantos, total, partes}.
static func casillas(objetos: Array) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var por_grupo := {}
	for objeto: String in objetos:
		var id := grupo(objeto)
		if not GRUPOS.has(id):
			lista.append({"id": id, "cuantos": 1, "total": 0, "partes": [objeto]})
		elif por_grupo.has(id):
			por_grupo[id].cuantos += 1
			por_grupo[id].partes.append(objeto)
		else:
			por_grupo[id] = {"id": id, "cuantos": 1, "total": GRUPOS[id], "partes": [objeto]}
			lista.append(por_grupo[id])
	return lista


# ¿Se toma en la mano? (si no, abre algo: ABREN)
static func se_toma_en_la_mano(id: String) -> bool:
	return not ABREN.has(grupo(id))


# El nombre con mayúscula, para los títulos del inventario.
static func titulo(id: String) -> String:
	var texto := nombre(id)
	for articulo in ["la ", "el ", "las ", "los "]:
		if texto.begins_with(articulo):
			texto = texto.substr(articulo.length())
	return texto[0].to_upper() + texto.substr(1) if texto != "" else texto


# su modelo en 3D (modelos/objetos.glb, ver modelos.gd)
const MODELOS := {"copia_llave": "llave_dorada", "llave_sala": "llave_sala", "llave_tv": "llave_tv", "gancho": "gancho"}


static func modelo(id: String) -> Node3D:
	var en_3d := Modelos.copia(MODELOS.get(id, ""))
	if en_3d:
		return en_3d
	if id == "gancho":
		return gancho()
	if id == "llave_tv":
		return llave(Color(0.66, 0.5, 0.38))   # de bronce, más oscura
	return llave(Color(0.8, 0.66, 0.3) if id != "llave_sala" else Color(0.62, 0.62, 0.66))


static func llave(color: Color) -> Node3D:
	var llave_ := Node3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = color
	metal.metallic = 0.8
	metal.roughness = 0.35
	var aro := MeshInstance3D.new()
	aro.mesh = TorusMesh.new()
	aro.mesh.inner_radius = 0.012
	aro.mesh.outer_radius = 0.025
	aro.mesh.material = metal
	aro.position = Vector3(-0.04, 0.005, 0)
	llave_.add_child(aro)
	_caja(llave_, Vector3(0.07, 0.006, 0.012), Vector3(0.02, 0.005, 0), metal)
	_caja(llave_, Vector3(0.012, 0.006, 0.02), Vector3(0.05, 0.005, 0.01), metal)
	return llave_


# Un gancho de ropa de alambre, en el plano YZ (de lado mira hacia X).
static func gancho() -> Node3D:
	var gancho_ := Node3D.new()
	var alambre := StandardMaterial3D.new()
	alambre.albedo_color = Color(0.2, 0.2, 0.22)
	alambre.metallic = 0.6
	_caja(gancho_, Vector3(0.012, 0.012, 0.36), Vector3(0, -0.1, 0), alambre)
	for lado in [-1, 1]:
		var brazo := _caja(gancho_, Vector3(0.012, 0.012, 0.21), Vector3(0, -0.035, lado * 0.09), alambre)
		brazo.rotation.x = lado * 0.66
	_caja(gancho_, Vector3(0.012, 0.07, 0.012), Vector3(0, 0.065, 0), alambre)
	return gancho_


static func _caja(padre: Node3D, tamano: Vector3, en: Vector3, material: Material) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = tamano
	malla.mesh.material = material
	malla.position = en
	padre.add_child(malla)
	return malla
