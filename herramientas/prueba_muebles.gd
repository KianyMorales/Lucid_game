extends SceneTree

# Prueba automática de los muebles de la casa y del hospital (tarea 4.7):
#   godot --headless --path . --script res://herramientas/prueba_muebles.gd
#
# (Que el jugador pueda recorrer todo con los muebles puestos lo revisan las
# pruebas del jugador, de las luces, del Compañero y de los puzles.)

const CENTRO := Vector2(7.0, 6.0)
const ESPACIO_LIBRE := 0.45   # metros entre un mueble y una puerta, un interruptor o una pista
# los cuartos que tienen que tener muebles nuevos (piso, x0, y0, x1, y1)
const CUARTOS := {
	"dormitorio": [1, 7.5, 8.0, 14.0, 12.0], "sala y comedor": [1, 0.0, 0.0, 6.0, 9.0], "cocina": [1, 7.5, 0.0, 14.0, 5.0],
	"lavado": [1, 7.5, 5.0, 10.5, 8.0], "baño": [1, 3.0, 5.0, 6.0, 7.5], "estudio": [1, 0.0, 9.0, 6.0, 12.0],
	"recibidor": [1, 6.0, 0.0, 7.5, 5.0], "ático": [2, 0.0, 0.0, 6.0, 9.0], "baño con bañera": [2, 3.0, 5.0, 6.0, 9.0],
	"rellano": [2, 7.5, 5.0, 10.5, 8.0], "huéspedes": [2, 7.5, 8.0, 14.0, 12.0],
}

var fallas := 0
var total := 0
var escena: Node
var muebles: Node3D
var capa: Node3D


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	var estado := root.get_node("GameState")
	estado.reiniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	muebles = escena.get_node("muebles")
	capa = escena.get_node("capa_real")
	for i in 5:
		await process_frame

	print("Los muebles")
	var cuerpos: Array = muebles.get_children().filter(func(n): return n is StaticBody3D)
	comprobar(cuerpos.size() == muebles.MUEBLES.size(), "están los %d muebles de la tabla" % cuerpos.size())
	var fijos: Array = muebles.SIEMPRE_DE_HOSPITAL
	comprobar(cuerpos.all(func(c): return c.name in fijos or (c.has_node("hospital") and c.has_node("casa") and c.get_node("hospital").get_child_count() > 0 \
			and c.get_node("casa").get_child_count() > 0)), "cada uno tiene su versión de hospital y su versión de casa")
	comprobar(fijos == ["mesita_dormitorio"] and fijos.all(func(n): return muebles.has_node(n + "/hospital") and not muebles.has_node(n + "/casa")),
			"menos la mesita del celular: solo tiene la de hospital")
	comprobar(cuerpos.all(func(c): return c.find_children("*", "CollisionShape3D", false, false).size() == 1), "cada uno tiene choque: no se atraviesan")
	comprobar(cuerpos.all(func(c): return not c.has_method("interactuar")), "son solo decoración: no se miran con E")
	var cama: Node3D = escena.get_node("acto_1_objetos/cama")
	comprobar(cama.has_node("hospital") and cama.has_node("casa") and muebles.muebles.has("cama_dormitorio"), "la cama del dormitorio también tiene su versión de casa")
	var en_su_lugar: bool = cama.get_node("hospital").get_child_count() >= 1 and cama.get_node("casa").get_child_count() >= 1
	for version in ["hospital", "casa"]:
		for pieza: Node3D in cama.get_node(version).find_children("*", "MeshInstance3D", true, false):
			en_su_lugar = en_su_lugar and pieza.global_position.distance_to(cama.global_position) < 1.3
	comprobar(en_su_lugar, "y las piezas de las dos camas están donde está la cama (no se movieron)")
	for cuarto in CUARTOS:
		var datos: Array = CUARTOS[cuarto]
		var cuantos := cuerpos.filter(func(c): return _piso(c) == datos[0] and Rect2(datos[1], datos[2], datos[3] - datos[1], datos[4] - datos[2]).has_point(_plano(c))).size()
		comprobar(cuantos > 0, "%s: %d" % [cuarto, cuantos])
	var detalles: Array = muebles.DETALLES.map(func(d): return muebles.get_node(d[0]))
	comprobar(detalles.size() == 12 and detalles.all(func(d): return not d is CollisionObject3D and d.find_children("*", "CollisionShape3D", true, false).is_empty()),
			"y %d detalles en la pared, el techo o el piso, sin choque" % detalles.size())
	var solo_casa: Array = muebles.DETALLES.filter(func(d): return d[6] == "").map(func(d): return d[0])
	comprobar(detalles.all(func(d): return d.has_node("casa") and d.get_node("casa").get_child_count() > 0 \
			and (d.name in solo_casa or (d.has_node("hospital") and d.get_node("hospital").get_child_count() > 0)))
			and solo_casa == ["alfombra_bano", "alfombra_dormitorio"], "cada detalle tiene sus dos versiones, menos las alfombras: solo en la casa")
	var mallas: Array = muebles.find_children("*", "MeshInstance3D", true, false)
	comprobar(mallas.all(func(m): return m.material_overlay != null), "todos llevan polvo encima (%d piezas)" % mallas.size())

	print("Los muebles en 3D")
	var del_modelo := func(version: Node3D) -> bool:
		var piezas := version.find_children("*", "MeshInstance3D", true, false)
		return piezas.size() == 1 and piezas[0].mesh is ArrayMesh
	# todos los muebles y detalles, de los dos pisos, están en 3D
	var sin_modelo := func(tabla: Array) -> Array[String]:
		var faltan: Array[String] = []
		for d in tabla:
			for version in ["hospital", "casa"]:
				var nodo: Node3D = muebles.muebles[d[0]][version]
				if nodo and not del_modelo.call(nodo):
					faltan.append("%s/%s" % [d[0], version])
		return faltan
	var faltan_muebles: Array[String] = sin_modelo.call(muebles.MUEBLES)
	comprobar(faltan_muebles.is_empty(), "los %d muebles de los dos pisos usan su modelo en 3D, en el hospital y en la casa %s" % [muebles.MUEBLES.size(), faltan_muebles])
	var faltan_detalles: Array[String] = sin_modelo.call(muebles.DETALLES)
	comprobar(faltan_detalles.is_empty(), "y los %d detalles también %s" % [muebles.DETALLES.size(), faltan_detalles])
	comprobar(del_modelo.call(muebles.muebles["cama_dormitorio"].casa), "la cama del dormitorio, en la casa, también")
	comprobar((muebles.muebles["sofa"].casa.get_child(0) as MeshInstance3D).material_overlay != null
			and (muebles.muebles["cama_dormitorio"].casa.get_child(0) as MeshInstance3D).material_overlay != null, "los muebles en 3D también llevan polvo")

	print("Los objetos en 3D")
	var un_modelo := func(nodo: Node, nombre: String) -> bool:
		var piezas: Array = nodo.get_children().filter(func(n): return n is MeshInstance3D)
		return piezas.size() == 1 and piezas[0].name == nombre and piezas[0].mesh is ArrayMesh
	var objetos: Node3D = escena.get_node("acto_1_objetos")
	var del_acto_1: Array = objetos.OBJETOS.map(func(d): return d[0]).filter(func(n): return n != "cama")
	comprobar(del_acto_1.all(func(n): return un_modelo.call(objetos.get_node(n), n)) and un_modelo.call(cama.get_node("hospital"), "cama_hospital"),
			"lo que se mira con E en el Acto I usa su modelo (%s y la cama)" % ", ".join(del_acto_1))
	comprobar(un_modelo.call(objetos.get_node("mesa_cocina"), "mesa_cocina"), "la mesa de la cocina, donde se juntan los platos, también")
	comprobar(is_equal_approx(objetos.get_node("foto").position.y, 1.32), "la foto sigue colgada en la pared")
	var foto: Dictionary = muebles.muebles.get("foto_sala", {})
	var textura := func(lado: String) -> String:
		var imagen: MeshInstance3D = foto[lado].get_child(0)
		return imagen.mesh.material.albedo_texture.resource_path
	comprobar(foto.has("hospital") and foto.has("casa") and textura.call("hospital").ends_with("foto_sala_borrosa.jpg") \
			and textura.call("casa").ends_with("foto_sala.jpg"), "la foto de la sala: borrosa en el hospital, nítida en la casa")
	var tomados := {"copia_llave": "llave_dorada", "llave_sala": "llave_sala", "llave_tv": "llave_tv", "gancho": "gancho"}
	comprobar(tomados.keys().all(func(id): var m := Objetos.modelo(id); var ok: bool = m is MeshInstance3D and m.name == tomados[id]; m.free(); return ok),
			"las llaves y el gancho (en el mundo, en la mano y en el inventario) usan su modelo")
	var celular: Node = escena.get_node("celular")
	comprobar(un_modelo.call(celular.silla, "silla_celular") and celular.celular.has_node("celular"), "el celular del Acto II y su silla usan su modelo")
	var pantalla: Array = celular.celular.get_children().filter(func(n): return n is MeshInstance3D and n.mesh is BoxMesh)
	comprobar(pantalla.size() == 1 and (pantalla[0].mesh.material as StandardMaterial3D).emission_enabled, "y la pantalla encendida sigue aparte, con su luz")
	comprobar(escena.get_node("momentos").celular.has_node("celular"), "el celular del Acto III también")
	# la parte 2 (05/11/2026)
	var platos: Node = escena.get_node("capa_real/platos")
	comprobar(platos.get_children().filter(func(n): return String(n.name).begins_with("plato_")).all(func(p): return p.has_node("plato"))
			and platos.get_node("olla").mesh is ArrayMesh, "los 23 platos, las tazas y la olla usan su modelo")
	comprobar(escena.get_node("capa_real/cartas").get_children().all(func(c): return un_modelo.call(c, "carta")), "las cartas de la entrada también")
	var puzle_3: Node = escena.get_node("puzle_3")
	comprobar(puzle_3.candado.has_node("teclado") and get_nodes_in_group("teclados").all(func(t): return t.has_node("teclado")),
			"los teclados y candados de los puzles usan su modelo")
	var rejillas: Array = puzle_3.get_children().filter(func(n): return String(n.name).begins_with("rejilla_"))
	comprobar(rejillas.size() == 2 and rejillas.all(func(r): return un_modelo.call(r, "rejilla")), "las dos rejillas del ducto también")
	var tv: Node = escena.get_node("cuarto_tv")
	comprobar(un_modelo.call(tv.get_node("sofa"), "sofa_tv") and un_modelo.call(tv.get_node("mueble_tele"), "mueble_tele")
			and un_modelo.call(tv.get_node("libros"), "libros_tv") and tv.has_node("marco_tele") and tv.get_node("enchufe").mesh is ArrayMesh,
			"el cuarto de TV: el sofá con la cobija, la tele, los libros y el enchufe")
	var recuerdo: Node = escena.get_node("recuerdo")
	comprobar(recuerdo.disparador.has_node("silla_abrigo") and recuerdo.disparador.has_node("bolsa_compras")
			and recuerdo.escena_del_recuerdo.has_node("perchero_abrigo"), "el recuerdo: la silla con el abrigo, las bolsas y el perchero")
	var hogar: Node = escena.get_node("detalles_hogar")
	comprobar(hogar.MODELOS.keys().all(func(n): return un_modelo.call(hogar.detalles[n].nodo, hogar.MODELOS[n])),
			"los detalles del hogar (manta, lámpara, alfombra y cortinas) usan su modelo")
	comprobar(un_modelo.call(escena.get_node("cuadro_movil/cuadro"), "cuadro_movil"), "el cuadro que cambia de lugar también")

	print("Los escenarios en 3D")
	var apartamento: Node = escena.get_node("apartamento")
	comprobar(apartamento.find_child("Marcos*", true, false) is MeshInstance3D, "las puertas y ventanas tienen marco (y las ventanas, alféizar)")
	var pasamanos := apartamento.find_child("Pasamanos*", true, false)
	var baranda := apartamento.find_child("Baranda*", true, false)
	comprobar(pasamanos is MeshInstance3D and baranda != null and not baranda is MeshInstance3D and baranda.find_children("*", "CollisionShape3D").size() > 0,
			"la escalera tiene baranda de metal; la que choca sigue ahí, invisible")
	var columna := apartamento.find_child("Columna*", true, false)
	comprobar(columna is MeshInstance3D and columna.find_children("*", "CollisionShape3D").size() > 0, "y la columna del centro sigue chocando")
	var entrada := apartamento.find_child("Puerta_entrada*", true, false)
	comprobar(entrada is MeshInstance3D and (entrada as MeshInstance3D).mesh.get_surface_count() >= 2, "la puerta de entrada es de madera, con su manija")
	var puertas := get_nodes_in_group("puertas")
	comprobar(puertas.all(func(p): return p.hoja.has_node("puerta_hoja") and p.hoja.has_node("puerta_herrajes")),
			"las %d puertas que se abren usan su modelo (la hoja, la manija y las bisagras)" % puertas.size())
	var angosta: Node = puertas.filter(func(p): return p.ancho < 0.8)[0]
	comprobar(is_equal_approx(angosta.hoja.get_node("puerta_hoja").scale.x, (angosta.ancho - 0.02) / 0.88), "la hoja se ajusta al ancho de cada puerta")
	# la hoja gira sobre su esquina: cerrada, en el centro del hueco; abierta, sin
	# meterse en la pared ni en el marco del lado de las bisagras
	var mal_cerradas := puertas.filter(func(p):
		var giro: float = p.bisagra.rotation.y
		p.bisagra.rotation.y = 0.0
		var centro: Vector3 = p.global_transform.affine_inverse() * p.hoja.global_position
		p.bisagra.rotation.y = giro
		return not centro.is_equal_approx(Vector3(0, p.alto / 2, 0)))
	comprobar(mal_cerradas.is_empty(), "cerradas, las hojas quedan en el centro del hueco, como antes")
	var con_roce := puertas.filter(func(p):
		var giro: float = p.bisagra.rotation.y
		p.bisagra.rotation.y = deg_to_rad(-p.GIRO)
		var a_la_puerta: Transform3D = p.global_transform.affine_inverse() * p.hoja.global_transform
		p.bisagra.rotation.y = giro
		var medio: Vector3 = Vector3(p.ancho - 0.02, p.alto - 0.01, p.MEDIO_GROSOR * 2) / 2
		# las dos caras de la hoja, de punta a punta: lo que queda dentro de la
		# pared o a la altura de la moldura (0,06 + 0,015 m) no pasa del hueco
		for i in 21:
			for cara in [-1.0, 1.0]:
				var punto: Vector3 = a_la_puerta * Vector3(lerpf(-medio.x, medio.x, i / 20.0), 0, cara * medio.z)
				if punto.z < 0.06 + 0.015 + 0.005 and punto.x < -p.ancho / 2 - 0.001:
					return true
		return false)
	comprobar(con_roce.is_empty(), "abiertas, ninguna hoja se mete en la pared ni en el marco %s" % [con_roce.map(func(p): return p.name)])
	comprobar(get_nodes_in_group("interruptores").all(func(i): return i.get_node("placa").mesh is ArrayMesh and i.palanca.mesh is ArrayMesh),
			"los interruptores de la luz también")

	print("Los enchufes")
	var enchufes: Array = escena.get_node("muebles/enchufes").get_children()
	comprobar(enchufes.size() == escena.get_node("muebles").ENCHUFES.size() and enchufes.all(func(e): return e.mesh is ArrayMesh),
			"hay %d enchufes en las paredes" % enchufes.size())
	var espacio := root.world_3d.direct_space_state
	var con_pared := enchufes.filter(func(e):
		var atras: Vector3 = e.global_transform.basis.x * 0.15   # el enchufe mira hacia -x: la pared queda hacia +x
		var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(e.global_position, e.global_position + atras))
		return not golpe.is_empty() and apartamento.is_ancestor_of(golpe.collider))
	comprobar(con_pared.size() == enchufes.size(), "todos tienen la pared detrás (%d de %d)" % [con_pared.size(), enchufes.size()])
	# lo que hay delante de cada uno: ningún mueble, objeto, puerta ni ventana
	var cajas: Array = []
	for g: GeometryInstance3D in escena.find_children("*", "GeometryInstance3D", true, false):
		if not apartamento.is_ancestor_of(g) and not enchufes.has(g) and not g is GPUParticles3D:
			cajas.append(g.global_transform * g.get_aabb())
	var enchufes_tapados := enchufes.filter(func(e):
		var adelante: Vector3 = -e.global_transform.basis.x
		var zona := AABB(e.global_position, Vector3.ZERO).grow(0.12).expand(e.global_position + adelante * 0.4)
		return cajas.any(func(c): return c.intersects(zona)))
	comprobar(enchufes_tapados.is_empty(), "ninguno queda tapado ni metido en un mueble %s" % [enchufes_tapados.map(func(e): return e.global_position)])

	print("Hospital o casa, según la capa real")
	capa.forzar(0.0)
	await _cuadros(2)
	comprobar(_se_ve("hospital") and not _se_ve("casa"), "Acto I: solo el hospital")
	capa.soltar()
	estado.restaurar({"acto": 2, "lucidez": 60.0})
	capa.aplicar_ya()
	await _cuadros(2)
	comprobar(capa.capa >= 0.49 and _se_ve("hospital") and not _se_ve("casa"), "Acto II, con la capa al máximo (%.2f): sigue siendo el hospital" % capa.capa)
	capa.forzar(0.68)
	capa.aplicar_ya()
	await _cuadros(2)
	var una: Node3D = muebles.muebles["sofa"].casa
	var otra: Node3D = muebles.muebles["sofa"].hospital
	var malla_casa: GeometryInstance3D = una.find_children("*", "GeometryInstance3D", true, false)[0]
	var malla_hospital: GeometryInstance3D = otra.find_children("*", "GeometryInstance3D", true, false)[0]
	comprobar(una.visible and otra.visible and malla_casa.transparency > 0.05 and malla_hospital.transparency > 0.05, "a mitad de camino se ven las dos, disolviéndose")
	capa.forzar(1.0)
	capa.aplicar_ya()
	await _cuadros(2)
	comprobar(_se_ve("casa") and not _se_ve("hospital"), "con la capa al máximo (el destello): todo de casa")
	comprobar(malla_casa.transparency < 0.01, "y del todo")
	var mesita: Node3D = muebles.muebles["mesita_dormitorio"].hospital
	comprobar(mesita.visible and mesita.find_children("*", "GeometryInstance3D", true, false).all(func(m): return m.transparency == 0.0),
			"la mesita del celular no cambia, ni con todo de casa")
	capa.soltar()
	estado.restaurar({"acto": 3, "lucidez": 70.0})
	var hubo_hospital := false
	var hubo_casa := false
	for i in 300:
		capa._tiempo = i * 0.2
		capa.aplicar_ya()
		muebles._process(0.0)
		hubo_hospital = hubo_hospital or muebles.real < 0.1
		hubo_casa = hubo_casa or muebles.real > 0.9
	comprobar(hubo_hospital and hubo_casa, "Acto III: con el vaivén van y vienen entre hospital y casa")

	print("No tapan nada")
	var puntos := _lugares_a_respetar()
	var tapados := []
	for c in cuerpos:
		for punto in puntos:
			if punto[1] == _piso(c) and _distancia(c, punto[2]) < ESPACIO_LIBRE and not _pared_en_el_medio(c, punto[2]):
				tapados.append("%s tapa %s" % [c.name, punto[0]])
	comprobar(tapados.is_empty(), "ningún mueble queda sobre una puerta, un interruptor o una pista de un puzle (%d lugares)%s" % [puntos.size(), "" if tapados.is_empty() else ": " + ", ".join(tapados)])
	var en_la_pared := []
	for d in muebles.DETALLES:
		if d[4] != "pared":
			continue
		var nodo: Node3D = muebles.get_node(d[0])
		for punto in puntos:
			if punto[1] == d[1] and _distancia_detalle(nodo, d[5], punto[2]) < ESPACIO_LIBRE and not _pared_entre(nodo, punto[2]):
				en_la_pared.append("%s tapa %s" % [d[0], punto[0]])
	comprobar(en_la_pared.is_empty(), "ningún detalle de pared tapa una puerta, un interruptor o una pista" + ("" if en_la_pared.is_empty() else ": " + ", ".join(en_la_pared)))
	var encimados := []
	for i in cuerpos.size():
		for j in range(i + 1, cuerpos.size()):
			if _piso(cuerpos[i]) == _piso(cuerpos[j]) and _rect(cuerpos[i]).intersects(_rect(cuerpos[j])):
				encimados.append("%s y %s" % [cuerpos[i].name, cuerpos[j].name])
	comprobar(encimados.is_empty(), "ningún mueble se encima con otro" + ("" if encimados.is_empty() else ": " + ", ".join(encimados)))

	_terminar()


# Los lugares que no se pueden tapar: [qué, piso, (x, y) en el plano].
func _lugares_a_respetar() -> Array:
	var puntos := []
	for puerta in escena.get_tree().get_nodes_in_group("puertas"):
		if escena.is_ancestor_of(puerta):
			puntos.append(["la puerta " + puerta.name, 2 if puerta.global_position.y > 2.5 else 1, _plano(puerta)])
	for n in escena.find_children("*", "Node3D", true, false):
		if n.get_script() and String(n.get_script().resource_path).ends_with("interruptor.gd"):
			puntos.append(["el interruptor " + n.name, 2 if n.global_position.y > 2.5 else 1, _plano(n)])
	for dato in escena.get_node("puzle_1").NUMEROS:
		puntos.append(["el número " + dato[1], 1, Vector2(dato[2], dato[3])])
	puntos.append(["el calendario", 1, Vector2(4.8, 11.93)])
	for lugar in escena.get_node("cuadro_movil").LUGARES:
		puntos.append(["el cuadro (%s)" % lugar[0], 2, lugar[1]])
	for ruta in ["puzle_3/candado", "puzle_1/teclado", "golpes/puerta_entrada"]:
		var n: Node3D = escena.get_node(ruta)
		puntos.append([ruta, 2 if n.global_position.y > 2.5 else 1, _plano(n)])
	for lado in escena.get_node("puzle_3").REJILLAS:
		var r: Dictionary = escena.get_node("puzle_3").REJILLAS[lado]
		puntos.append(["la rejilla " + lado, 1, Vector2(r.x, r.y)])
	for punto in escena.get_node("celular").CABLE:
		puntos.append(["el cable", 2, punto])
	for linea in [escena.get_node("puzle_4").LINEA_AZUL, escena.get_node("puzle_4").LINEA_ROJA]:
		for punto in linea:
			puntos.append(["el camino de las voces", 2, punto])
	return puntos


func _se_ve(version: String) -> bool:
	return muebles.muebles.keys().any(func(n): return not n in muebles.SIEMPRE_DE_HOSPITAL and muebles.muebles[n][version] != null and muebles.muebles[n][version].visible)


# Como _distancia, pero para un detalle de pared: su tamaño en el plano (largo, fondo)
# empieza en la cara de la pared y va hacia el cuarto.
func _distancia_detalle(nodo: Node3D, tamano: Vector2, punto: Vector2) -> float:
	var local := nodo.global_transform.affine_inverse() * Vector3(punto.x - CENTRO.x, nodo.global_position.y, CENTRO.y - punto.y)
	var afuera := Vector2(maxf(absf(local.x) - tamano.x / 2.0, 0.0), maxf(absf(local.z - tamano.y / 2.0) - tamano.y / 2.0, 0.0))
	return afuera.length()


# Como _pared_en_el_medio, pero desde un poco adentro del cuarto (el detalle está pegado a la pared).
func _pared_entre(nodo: Node3D, punto: Vector2) -> bool:
	var alto := nodo.global_position.y + 1.0
	var adentro := nodo.global_position + nodo.global_transform.basis.z * 0.1
	var desde := Vector3(punto.x - CENTRO.x, alto, CENTRO.y - punto.y)
	var consulta := PhysicsRayQueryParameters3D.create(desde, Vector3(adentro.x, alto, adentro.z))
	var choque := nodo.get_world_3d().direct_space_state.intersect_ray(consulta)
	return not choque.is_empty() and escena.get_node("apartamento").is_ancestor_of(choque.collider)


# true si entre el punto y el mueble hay una pared (están en cuartos distintos).
func _pared_en_el_medio(cuerpo: Node3D, punto: Vector2) -> bool:
	var alto := cuerpo.global_position.y + 1.0
	var desde := Vector3(punto.x - CENTRO.x, alto, CENTRO.y - punto.y)
	var hasta := Vector3(cuerpo.global_position.x, alto, cuerpo.global_position.z)
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta)
	consulta.exclude = [cuerpo.get_rid()]
	var choque := cuerpo.get_world_3d().direct_space_state.intersect_ray(consulta)
	return not choque.is_empty() and escena.get_node("apartamento").is_ancestor_of(choque.collider)


# La distancia en el plano desde un punto hasta el borde del choque del mueble.
func _distancia(cuerpo: Node3D, punto: Vector2) -> float:
	var forma: BoxShape3D = cuerpo.find_children("*", "CollisionShape3D", false, false)[0].shape
	var local := cuerpo.global_transform.affine_inverse() * Vector3(punto.x - CENTRO.x, cuerpo.global_position.y, CENTRO.y - punto.y)
	var afuera := Vector2(maxf(absf(local.x) - forma.size.x / 2.0, 0.0), maxf(absf(local.z) - forma.size.z / 2.0, 0.0))
	return afuera.length()


func _rect(cuerpo: Node3D) -> Rect2:
	var forma: BoxShape3D = cuerpo.find_children("*", "CollisionShape3D", false, false)[0].shape
	var giro := absf(sin(cuerpo.rotation.y)) > 0.7
	var tam := Vector2(forma.size.z, forma.size.x) if giro else Vector2(forma.size.x, forma.size.z)
	return Rect2(_plano(cuerpo) - tam / 2.0, tam).grow(-0.01)


func _plano(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x + CENTRO.x, CENTRO.y - n.global_position.z)


func _piso(n: Node3D) -> int:
	return 2 if n.global_position.y > 2.5 else 1


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _terminar() -> void:
	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)
