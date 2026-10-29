extends SceneTree

# Prueba automática del puzle 5, las dos capas (tarea 4.5):
#   godot --headless --path . --script res://herramientas/prueba_puzle_5.gd

const CENTRO := Vector2(7.0, 6.0)

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var puzle: Node3D
var capa: Node3D
var jugador: CharacterBody3D
var companero: Node


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	puzle = escena.get_node("puzle_5")
	capa = escena.get_node("capa_real")
	jugador = escena.get_node("jugador")
	companero = escena.get_node("companero")
	await _cuadros(5)

	print("Antes del Acto III")
	comprobar(not puzle.activo and not puzle.cable.visible and not puzle.paredes.visible and not puzle.cosas.visible, "en el Acto I no hay nada: ni cable, ni paredes, ni cosas")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
			"puzle_platos": true, "puzle_cuadro": true, "celular_aparecio": true}})
	escena.get_node("cuarto_tv").restaurar()
	for puerta in ["tv_libros", "escalera", "cocina", "puzle_1"]:
		escena.get_node("puertas/" + puerta).poner_como_estaba(false, true)
	await _ir_a(Vector2(3.0, 10.5), 2)
	await _cuadros(3)
	comprobar(not puzle.activo, "en el Acto III, mientras la persona está en el cuarto de TV, todavía no empieza")
	comprobar(not escena.get_node("celular").cable.visible, "el cable del Acto II ya no está")

	print("El camino")
	var lejos_de_las_cosas := true
	for cuerpo: Node3D in puzle.cosas.get_children():
		var forma: BoxShape3D = cuerpo.get_child(0).shape
		var al_camino := INF
		for p in puzle.camino:
			if absf(p.y - cuerpo.global_position.y) < 1.0:
				al_camino = minf(al_camino, _al_borde(cuerpo, forma, p))
		lejos_de_las_cosas = lejos_de_las_cosas and al_camino >= 0.45
	comprobar(lejos_de_las_cosas, "las cosas del apartamento no están sobre el camino real")
	var sobre_el_camino := true
	for pared: Node3D in puzle.paredes.get_children():
		var tamano: Vector3 = pared.mesh.size
		var cruza := false
		for i in puzle.camino.size() - 1:
			var a: Vector3 = puzle.camino[i]
			var b: Vector3 = puzle.camino[i + 1]
			if absf(a.y + 1.35 - pared.global_position.y) > 0.5:
				continue
			for k in 20:
				var p := a.lerp(b, k / 19.0) - pared.global_position
				cruza = cruza or (absf(p.x) <= tamano.x / 2.0 and absf(p.z) <= tamano.z / 2.0)
		sobre_el_camino = sobre_el_camino and cruza
	comprobar(sobre_el_camino, "cada pared del hospital está justo sobre el camino real (%d)" % puzle.paredes.get_child_count())
	comprobar(puzle.paredes.find_children("*", "CollisionShape3D", true, false).is_empty(), "las paredes del hospital no chocan")
	var en_la_escalera := true
	var espacio := jugador.get_world_3d().direct_space_state
	for i in range(puzle.indice_escalera + 1, puzle.indice_escalera + 18):
		var p: Vector3 = puzle.camino[i]
		var choque := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.6, 0)))
		en_la_escalera = en_la_escalera and not choque.is_empty() and absf(choque.position.y - p.y) < 0.2
	comprobar(en_la_escalera, "en la escalera, el cable baja pegado a los escalones")
	var ultimo: Vector3 = puzle.camino[-1]
	comprobar(Vector2(ultimo.x + CENTRO.x, CENTRO.y - ultimo.z).distance_to(Vector2(6.75, 0.5)) < 0.2 and ultimo.y < 0.1, "el camino termina en las cartas de la entrada")
	var fin_del_cable: Vector3 = puzle.hasta_el_celular.get_child(puzle.hasta_el_celular.get_child_count() - 1).global_position
	comprobar(Vector2(fin_del_cable.x + CENTRO.x, CENTRO.y - fin_del_cable.z).distance_to(Vector2(10.45, 11.55)) < 0.6, "y el cable sigue hasta la mesita del celular, en el dormitorio")

	print("Empieza al salir del cuarto de TV: domina el apartamento")
	await _ir_a(Vector2(6.6, 10.0), 2)
	await _cuadros(2)
	comprobar(puzle.activo and puzle.fase == "apartamento", "al salir al pasillo alto empieza, con el apartamento")
	await _llegar_a_la_capa(1.0)
	comprobar(puzle.cable.visible and puzle.cosas.visible and not puzle.paredes.visible, "se ve el cable y las cosas del apartamento; no las paredes del hospital")
	comprobar(not puzle.hasta_el_celular.visible, "el cable termina en las cartas: el tramo hasta el celular todavía no se ve")
	comprobar(puzle.cosas.find_children("*", "CollisionShape3D", true, false).filter(func(f): return f.get_parent() is StaticBody3D).all(func(f): return not f.disabled),
			"las cosas del apartamento chocan")
	comprobar(companero.actual == escena.get_node("superficies/ventana_rellano"), "el Compañero está en la ventana grande del rellano")

	print("Vuelve el hospital")
	puzle._en_fase = puzle.SEGUNDOS_APARTAMENTO - 0.01
	await _cuadros(3)
	comprobar(puzle.fase == "hospital", "después de %d segundos vuelve el hospital" % puzle.SEGUNDOS_APARTAMENTO)
	await _llegar_a_la_capa(0.0)
	comprobar(not puzle.cable.visible and not puzle.cosas.visible and puzle.paredes.visible, "el cable y las cosas ya no se ven; las paredes del hospital sí")
	for voz in puzle._voces:
		voz[0] = 0.01 + 0.2 * puzle._voces.find(voz)
	await _segundos(0.1)
	var primera := _voz("a3_por_aqui")
	await _segundos(0.3)
	var segunda := _voz("a3_por_alla")
	comprobar(primera != null and segunda != null, "las voces: \"Por aquí.\" y \"No, por allá.\"")
	comprobar(primera and segunda and signf(primera.get_meta("paneo")) != signf(segunda.get_meta("paneo")), "desde lados opuestos")

	print("Las cosas que no se ven chocan")
	jugador.global_position = _en_plano(6.75, 6.0, 2)
	var antes: Vector3 = jugador.global_position
	for i in 40:
		jugador.velocity = Vector3(0, 0, 2.4)   # hacia el sur del pasillo alto
		jugador.move_and_slide()
		await physics_frame
	var plano := _plano(jugador)
	comprobar(plano.y > 5.0 and antes.distance_to(jugador.global_position) > 0.5, "caminando hacia el sur, las cajas invisibles frenan a la persona (quedó en y = %.2f)" % plano.y)
	comprobar(puzle.choques >= 1, "y se anota el choque (%d)" % puzle.choques)
	puzle._desde_el_choque = 100.0
	escena.get_node("pensamientos").callar()
	await _ir_a(Vector2(6.75, 6.2), 2)
	var choques_antes: int = puzle.choques
	jugador.global_position = _en_plano(6.75, 5.2, 2)
	for i in 4:
		await physics_frame
	comprobar(puzle.choques > choques_antes and (_voz("a3_por_aqui") != null or _voz("a3_por_alla") != null), "al chocar, una voz dice para dónde ir")
	await _ir_a(Vector2(6.6, 9.0), 2)
	jugador.global_position = _en_plano(6.75, 8.4, 2)
	await physics_frame
	var antes_pared := _plano(jugador)
	for i in 20:
		jugador.velocity = Vector3(0, 0, 2.4)
		jugador.move_and_slide()
		await physics_frame
	comprobar(_plano(jugador).y < antes_pared.y - 0.5, "las paredes del hospital se atraviesan")

	print("No se puede perder")
	puzle._en_fase = puzle.MINIMO_EN_EL_HOSPITAL + 0.1
	await _ir_a(Vector2(2.0, 3.0), 2)   # en el ático, lejos del camino
	await _cuadros(2)
	comprobar(puzle.fase == "apartamento" and puzle.perdidas == 1, "si se aleja mucho del camino, el apartamento vuelve a dominar")

	print("Más lento con \"Reducir parpadeos\"")
	var ajustes := root.get_node("Ajustes")
	var normal := _paso_de_capa(false)
	var suave := _paso_de_capa(true)
	comprobar(suave < normal * 0.6, "en medio segundo la capa cambia %.2f (normal: %.2f)" % [suave, normal])
	ajustes.reducir_parpadeos = false

	print("Abajo: el Compañero en la ventana de la cocina")
	await _ir_a(Vector2(9.0, 4.5), 1)
	await _cuadros(3)
	comprobar(puzle.avance > puzle.indice_escalera, "bajando, el avance pasa la escalera")
	comprobar(companero.actual == escena.get_node("superficies/ventana_cocina"), "y el Compañero se queda en la ventana de la cocina")

	print("El camino real se puede recorrer caminando")
	var lucidez_antes: float = estado.lucidez
	await _ir_a(Vector2(6.5, 10.3), 2)
	var trabada := await _caminar_el_camino()
	comprobar(trabada == "", "desde el cuarto de TV hasta las cartas, con las cosas del apartamento puestas" + ("" if trabada == "" else " (se traba en %s)" % trabada))
	if not estado.puzle_esta_resuelto("dos_capas"):
		await _ir_a(Vector2(6.75, 1.1), 1)

	print("Al llegar a las cartas")
	await _cuadros(3)
	comprobar(estado.puzle_esta_resuelto("dos_capas") and not puzle.activo, "se resuelve")
	await _cuadros(2)
	comprobar(puzle.hasta_el_celular.visible, "ahora el cable sigue hasta el celular")
	comprobar(estado.lucidez > lucidez_antes and estado.acto == 3, "con el Compañero: sube la lucidez (%.0f) y sigue el Acto III" % estado.lucidez)
	comprobar(capa._forzada < 0.0, "la capa vuelve a su vaivén")
	await _segundos(puzle.SEGUNDOS_PARA_IRSE + 0.2)
	comprobar(not puzle.paredes.visible and not puzle.cosas.visible, "las paredes y las cosas se van")
	comprobar(puzle.cosas.find_children("*", "CollisionShape3D", true, false).filter(func(f): return f.get_parent() is StaticBody3D).all(func(f): return f.disabled),
			"y ya no chocan")
	await _segundos(puzle.SEGUNDOS_ANTES_DEL_COMPANERO)
	var momentos := escena.get_node("momentos")
	var donde := _plano(momentos.companero_real)
	comprobar(momentos.en_la_aparicion and Rect2(6.0, 0.0, 1.5, 5.0).has_point(donde) and donde.y > _plano(jugador).y + 1.0,
			"aparece el Compañero en tamaño real, en el recibidor, hacia el pasillo (%.2f, %.2f)" % [donde.x, donde.y])
	capa.forzar(1.0)
	capa.aplicar_ya()
	await _cuadros(2)
	comprobar(puzle.cable.visible, "el cable se sigue viendo cuando domina el apartamento")
	capa.soltar()

	print("Al continuar una partida")
	await _ir_a(Vector2(3.0, 10.5), 2)   # donde se guardó: el cuarto de TV, al empezar el Acto III
	estado.restaurar({"acto": 3, "lucidez": 70.0})
	puzle.restaurar()
	comprobar(not puzle.activo and puzle.avance == 0, "sin resolver: empieza de nuevo")
	await _cuadros(1)
	comprobar(puzle.cosas.find_children("*", "CollisionShape3D", true, false).filter(func(f): return f.get_parent() is StaticBody3D).all(func(f): return f.disabled),
			"y mientras no empieza, las cosas del apartamento no chocan")
	await _ir_a(Vector2(6.6, 10.0), 2)
	await _cuadros(2)
	comprobar(puzle.activo, "(al salir del cuarto de TV)")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_dos_capas": true}})
	puzle.restaurar()
	await _cuadros(3)
	comprobar(not puzle.activo and capa._forzada < 0.0, "resuelto: no vuelve a empezar")

	escena.queue_free()
	await _cuadros(2)
	_terminar()


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

# La persona camina de punto en punto del camino (desde el pasillo alto), como
# con las teclas. Devuelve "" si llega a las cartas, o dónde se trabó.
func _caminar_el_camino() -> String:
	jugador.set_physics_process(false)
	var caida := 0.0
	for i in range(3, puzle.camino.size()):
		var meta: Vector3 = puzle.camino[i]
		var cuadros := 0
		while Vector2(jugador.global_position.x - meta.x, jugador.global_position.z - meta.z).length() > 0.3:
			var hacia := Vector3(meta.x - jugador.global_position.x, 0.0, meta.z - jugador.global_position.z).normalized()
			caida = 0.0 if jugador.is_on_floor() else caida - 9.8 / 60.0
			jugador.velocity = hacia * jugador.VELOCIDAD + Vector3(0, caida, 0)
			jugador.move_and_slide()
			await physics_frame
			cuadros += 1
			if cuadros > 240 or not puzle.activo and not estado.puzle_esta_resuelto("dos_capas"):
				jugador.set_physics_process(true)
				return "el punto %d (%.2f, %.2f, alto %.2f)" % [i, meta.x + CENTRO.x, CENTRO.y - meta.z, meta.y]
		if estado.puzle_esta_resuelto("dos_capas"):
			break
	jugador.set_physics_process(true)
	return "" if estado.puzle_esta_resuelto("dos_capas") else "el final, sin resolver"


func _paso_de_capa(suave: bool) -> float:
	root.get_node("Ajustes").reducir_parpadeos = suave
	puzle.fase = "apartamento"
	puzle._valor = 0.0
	puzle._cambiar_la_capa(0.5)
	return puzle._valor


func _llegar_a_la_capa(valor: float) -> void:
	puzle._valor = valor
	capa.forzar(valor)
	capa.aplicar_ya()
	await _cuadros(2)


# La distancia en el plano desde un punto hasta el borde de una caja.
func _al_borde(cuerpo: Node3D, forma: BoxShape3D, p: Vector3) -> float:
	var local := cuerpo.global_transform.affine_inverse() * p
	return Vector2(maxf(absf(local.x) - forma.size.x / 2.0, 0.0), maxf(absf(local.z) - forma.size.z / 2.0, 0.0)).length()


func _voz(id: String) -> AudioStreamPlayer3D:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return voz
	return null


func _ir_a(en_plano: Vector2, piso: int) -> void:
	jugador.global_position = _en_plano(en_plano.x, en_plano.y, piso)
	jugador.velocity = Vector3.ZERO
	for i in 3:
		await physics_frame


func _en_plano(x: float, y: float, piso: int) -> Vector3:
	return Vector3(x - CENTRO.x, 0.05 + (3.0 if piso == 2 else 0.0), CENTRO.y - y)


func _plano(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x + CENTRO.x, CENTRO.y - n.global_position.z)


func _segundos(s: float) -> void:
	var fin := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fin:
		await process_frame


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
