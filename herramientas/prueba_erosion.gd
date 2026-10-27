extends SceneTree

# Prueba automática de la erosión visual del Acto II (tarea 3.1):
#   godot --headless --path . --script res://herramientas/prueba_erosion.gd

const CENTRO := Vector2(7.0, 6.0)

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var jugador: CharacterBody3D


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena.get_node("pensamientos").ambiente_activo = false
	jugador = escena.get_node("jugador")
	await _cuadros(5)

	print("Polvo sobre los muebles")
	var con_polvo := 0
	var sin_polvo := 0
	for ruta in ["acto_1_objetos", "puzle_2", "capa_real/platos"]:
		for malla: MeshInstance3D in escena.get_node(ruta).find_children("*", "MeshInstance3D", true, false):
			if malla.material_overlay is ShaderMaterial and malla.material_overlay.shader.resource_path == "res://scripts/polvo.gdshader":
				con_polvo += 1
			else:
				sin_polvo += 1
	comprobar(con_polvo > 50 and sin_polvo == 0, "la cama, el escritorio, las mesas y los platos tienen polvo encima (%d piezas)" % con_polvo)
	var polvo: ShaderMaterial = escena.get_node("capa_real").polvo
	comprobar(polvo.shader.code.contains("global uniform float capa_real"), "el polvo crece con la variable global capa_real")

	print("Los platos")
	var platos := escena.get_node("capa_real/platos")
	var lista: Array = platos.get_children().filter(func(n): return String(n.name).begins_with("plato_"))
	comprobar(lista.size() == 23, "hay 23 platos, los días desde que salió (%d)" % lista.size())
	comprobar(lista[0].name == "plato_01" and lista[22].name == "plato_23", "van del plato_01 (el más viejo) al plato_23")
	comprobar(lista[0].get_child_count() > lista[22].get_child_count(), "el más viejo tiene moho; el más nuevo, no")
	var loza_vieja: Color = (lista[0].get_child(0) as MeshInstance3D).mesh.material.albedo_color
	var loza_nueva: Color = (lista[22].get_child(0) as MeshInstance3D).mesh.material.albedo_color
	comprobar(loza_vieja.get_luminance() < loza_nueva.get_luminance(), "la loza vieja está más amarillenta")
	var recibo: Node3D = escena.get_node("acto_1_objetos/recibo")
	var dentro_de_la_mesa := true
	var lejos_del_recibo := true
	for plato: Node3D in lista:
		var local: Vector3 = plato.position
		if absf(local.x) > 0.6 - 0.062 or absf(local.z) > 0.4 - 0.062:
			dentro_de_la_mesa = false
		var a_recibo := Vector2(plato.global_position.x - recibo.global_position.x, plato.global_position.z - recibo.global_position.z)
		if a_recibo.length() < 0.1:
			lejos_del_recibo = false
	comprobar(dentro_de_la_mesa, "todos quedan dentro de la mesa, sin salirse del borde")
	comprobar(lejos_del_recibo, "ninguno tapa el recibo")

	print("El cuadro del pasillo del piso 2")
	var cuadro: Node3D = escena.get_node("cuadro_movil")
	var antes: int = cuadro.lugar
	await _ir_a(Vector2(6.75, 6.0), 3.05)
	await _ir_a(Vector2(12.0, 6.5), 3.05)   # al rellano
	comprobar(cuadro.lugar == antes, "en el Acto I no se mueve")
	estado.empezar_acto(2)
	await _ir_a(Vector2(6.75, 6.0), 3.05)
	comprobar(cuadro.persona_en_el_pasillo() and cuadro.lugar == antes, "mientras se está en el pasillo, no se mueve")
	await _ir_a(Vector2(12.0, 6.5), 3.05)
	var primero: int = cuadro.lugar
	comprobar(primero != antes, "en el Acto II, al salir del pasillo cambia de pared (%d -> %d)" % [antes, primero])
	await _ir_a(Vector2(6.75, 3.0), 3.05)
	await _ir_a(Vector2(6.75, 6.0), 0.05)   # al piso de abajo
	comprobar(cuadro.lugar != primero and cuadro.visitas == 3, "y cada vez que sale vuelve a cambiar (visitas: %d)" % cuadro.visitas)
	var datos: Array = cuadro.LUGARES[cuadro.lugar]
	var en_pared: bool = absf(datos[0].x - 6.07) < 0.01 or absf(datos[0].x - 7.43) < 0.01
	comprobar(en_pared and absf(cuadro.cuadro.global_position.y - 4.5) < 0.01, "siempre queda colgado en una pared del pasillo")

	print("El Compañero, más fragmentado en el Acto II")
	var companero: Node3D = escena.get_node("companero")
	companero.estabilidad = 0.5
	var en_acto_2: float = companero.falla()
	estado.acto = 1
	var en_acto_1: float = companero.falla()
	comprobar(en_acto_2 > en_acto_1 + 0.1, "con la misma lucidez falla más en el Acto II (%.2f contra %.2f)" % [en_acto_2, en_acto_1])
	estado.acto = 3
	comprobar(absf(companero.falla() - en_acto_1) < 0.001, "y en el Acto III vuelve a lo de siempre")

	_terminar()


func _ir_a(en_plano: Vector2, alto: float) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, alto, CENTRO.y - en_plano.y)
	for i in 4:
		await physics_frame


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
