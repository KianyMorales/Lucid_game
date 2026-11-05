class_name Modelos
extends RefCounted

# Los objetos en 3D (modelos/objetos.glb, hechos en Blender con
# herramientas/blender_muebles.py): lo que se mira con E y lo que se toma.
# Cada script pide el modelo de su objeto por nombre; si no está, sigue
# armándolo con cajas.

const OBJETOS := "res://modelos/objetos.glb"

static var _mallas := {}   # nombre -> Mesh (se leen una sola vez)


# Pone una copia del modelo dentro de padre. Devuelve false si no hay modelo.
static func poner(padre: Node3D, nombre: String) -> bool:
	var modelo := copia(nombre)
	if modelo == null:
		return false
	padre.add_child(modelo)
	return true


# Una copia del modelo, para ponerla donde haga falta (o null si no hay).
static func copia(nombre: String) -> MeshInstance3D:
	if _mallas.is_empty():
		_leer()
	if not _mallas.has(nombre):
		return null
	var modelo := MeshInstance3D.new()
	modelo.name = nombre
	modelo.mesh = _mallas[nombre]
	return modelo


# Una copia con todas sus partes de un mismo color (los platos: más amarillentos si
# son viejos). Devuelve null si no hay modelo.
static func copia_con_tono(nombre: String, tono: Color) -> MeshInstance3D:
	var modelo := copia(nombre)
	if modelo == null:
		return null
	for i in modelo.mesh.get_surface_count():
		var original := modelo.mesh.surface_get_material(i) as StandardMaterial3D
		var propio: StandardMaterial3D = original.duplicate() if original else StandardMaterial3D.new()
		propio.albedo_color = tono
		modelo.set_surface_override_material(i, propio)
	return modelo


# Las mallas del .glb, sin crear sus nodos (cada objeto está en su origen).
static func _leer() -> void:
	var estado := (load(OBJETOS) as PackedScene).get_state()
	for i in estado.get_node_count():
		for j in estado.get_node_property_count(i):
			if estado.get_node_property_name(i, j) == "mesh":
				_mallas[String(estado.get_node_name(i))] = estado.get_node_property_value(i, j)
