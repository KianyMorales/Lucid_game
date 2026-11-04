class_name Objetos
extends RefCounted

# Los objetos que el personaje puede llevar: cómo se llaman en pantalla y su
# modelo 3D (el que se ve en el mundo, en la mano y en el inventario).
# Para agregar un objeto nuevo: su nombre en NOMBRES y su modelo en MODELOS (o su
# forma con cajas en modelo()).

const NOMBRES := {
	"copia_llave": "la copia de la llave",
	"gancho": "el gancho de ropa",
	"llave_sala": "la llave de la sala",
	"llave_tv": "la llave pequeña",   # puzle 4: escondida en la planta marchita
}


static func nombre(id: String) -> String:
	return NOMBRES.get(id, id)


# El nombre con mayúscula, para los títulos del inventario.
static func titulo(id: String) -> String:
	var texto := nombre(id)
	for articulo in ["la ", "el "]:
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
