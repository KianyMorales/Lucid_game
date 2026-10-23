class_name Objetos
extends RefCounted

# Los objetos que el personaje puede llevar: cómo se llaman en pantalla y su
# modelo 3D (el que se ve en el mundo, en la mano y en el inventario).
# Para agregar un objeto nuevo: su nombre en NOMBRES y su forma en modelo().

const NOMBRES := {
	"copia_llave": "la copia de la llave",
	"gancho": "el gancho de ropa",
	"llave_sala": "la llave de la sala",
	"recibo": "el recibo de la última compra",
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


static func modelo(id: String) -> Node3D:
	if id == "gancho":
		return gancho()
	if id == "recibo":
		return recibo()
	return llave(Color(0.8, 0.66, 0.3) if id != "llave_sala" else Color(0.62, 0.62, 0.66))


# Un papel angosto, como el de una caja registradora.
static func recibo() -> Node3D:
	var recibo_ := Node3D.new()
	var papel := StandardMaterial3D.new()
	papel.albedo_color = Color(0.96, 0.95, 0.9)
	var hoja := _caja(recibo_, Vector3(0.07, 0.002, 0.16), Vector3(0, 0.001, 0), papel)
	hoja.rotation.y = 0.25
	return recibo_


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
