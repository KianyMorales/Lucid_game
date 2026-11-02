extends SceneTree

# Prueba automática del Compañero en tamaño real y los tres momentos hacia el
# celular (tarea 4.2):
#   godot --headless --path . --script res://herramientas/prueba_momentos.gd

const CENTRO := Vector2(7.0, 6.0)

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var momentos: Node3D
var real: Node3D
var jugador: CharacterBody3D
var chat: CanvasLayer
var llego := [false]


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	momentos = escena.get_node("momentos")
	real = momentos.companero_real
	jugador = escena.get_node("jugador")
	chat = escena.get_node("chat")
	chat.velocidad = 0.05
	momentos.frente_al_celular.connect(func(): llego[0] = true)
	await _cuadros(5)

	print("El celular del Acto III, en el dormitorio")
	comprobar(not momentos.celular.visible and not real.visible, "en el Acto I no está, y el Compañero en tamaño real tampoco")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_dos_capas": true}})   # después del puzle 5
	await _cuadros(2)
	var donde := _plano(momentos.celular)
	comprobar(momentos.celular.visible and Rect2(7.5, 8.0, 6.5, 4.0).has_point(donde), "en el Acto III está en el dormitorio (%.2f, %.2f)" % [donde.x, donde.y])
	escena.get_node("muebles")._aplicar(0.0)
	await physics_frame
	var alto_hospital: float = momentos.celular.position.y
	escena.get_node("muebles")._aplicar(1.0)
	await physics_frame
	comprobar(absf(alto_hospital - momentos.celular.position.y) < 0.01, "sobre la mesita, que nunca cambia: siempre a la misma altura")
	var vibracion: AudioStreamWAV = momentos.vibracion.stream
	comprobar(vibracion.loop_mode == AudioStreamWAV.LOOP_FORWARD and momentos.vibracion.volume_db <= -20.0, "su vibración se repite y es muy débil (%.0f dB)" % momentos.vibracion.volume_db)

	print("El Compañero en tamaño real")
	escena.get_node("puertas/dormitorio").poner_como_estaba(false, true)
	await _ir_a(Vector2(6.75, 7.0))
	jugador.rotation.y = 0.0
	await _cuadros(2)
	momentos.aparecer_en_tamano_real()
	await _cuadros(2)
	var tapan := _sonando("a3_abre_la_puerta") or _sonando("a3_llama")
	await _segundos(1.2)
	var frente: Vector2 = _plano(real)
	comprobar(real.visible and real.visible_del_todo > 0.95, "aparece en el mundo, no en un vidrio")
	comprobar(frente.distance_to(Vector2(6.75, 7.0)) > 1.5 and frente.y > 7.0, "frente a la persona (%.2f, %.2f)" % [frente.x, frente.y])
	comprobar(absf(real.global_position.y - jugador.global_position.y) < 0.2, "sobre el piso: la estela sube desde el suelo")
	var cabeza: float = real.global_position.y + real.ALTO_CINTURA + 0.68 * real.ESCALA
	comprobar(cabeza > 1.6 and cabeza < 2.0, "del tamaño de una persona (la cabeza a %.2f m)" % cabeza)
	comprobar(_peso(real, "llanto") > 0.9, "está llorando")
	var boca_1 := _peso(real, "boca")
	await _segundos(0.2)
	comprobar(absf(_peso(real, "boca") - boca_1) > 0.01, "la boca se mueve, sin sonido")
	comprobar(real.peso_del_brazo() > 0.95, "señala hacia el dormitorio")
	comprobar(momentos.vibracion.playing, "en el dormitorio vibra el celular")
	comprobar(escena.get_node("companero").actual == null, "no está en ningún vidrio a la vez")
	comprobar(tapan, "los pensamientos tapan todo")
	await _ir_a(Vector2(6.75, 2.0))
	await _cuadros(3)
	comprobar(not momentos.en_la_aparicion, "si la persona se aleja, se va")

	print("Momento 1: avanzar hacia su mano")
	await _ir_a(Vector2(7.7, 9.5))
	momentos.empezar()
	comprobar(momentos.momento == 1 and jugador.carril_activo, "al empezar, la persona queda en un carril")
	comprobar(jugador.avance_en_el_carril == 0.0 and _plano(jugador).distance_to(momentos.CARRIL_DESDE) <= jugador.ANCHO_CARRIL, "desde la puerta del dormitorio")
	await _segundos(0.8)
	comprobar(_sonando("a3_vas_a_molestar"), "\"No lo tomes, vas a molestar.\"")
	comprobar(real.visible and real.peso_del_brazo() > 0.5, "el Compañero, en el camino, extiende la mano")
	await _ir_a(Vector2(8.4, 9.85))
	var avance: float = jugador.avance_en_el_carril
	await _ir_a(Vector2(7.6, 9.4))
	comprobar(jugador.avance_en_el_carril >= avance - 0.001, "no se puede volver atrás")
	await _ir_a(Vector2(8.6, 9.0))
	var lado := _distancia_al_camino(_plano(jugador))
	comprobar(lado <= jugador.ANCHO_CARRIL + 0.02, "ni salirse del camino (%.2f m del centro)" % lado)

	print("Momento 2: se disuelve y reaparece detrás")
	await _ir_a(_plano(real))
	await _cuadros(3)
	comprobar(momentos.momento == 2 and 1 in momentos.tiempos, "al llegar a su mano empieza el momento 2 (tardó %.1f s)" % momentos.tiempos.get(1, -1.0))
	comprobar(real.visible_del_todo < 0.9, "se disuelve al contacto")
	await _segundos(1.4)
	var detras := _plano(real)
	comprobar(real.visible and detras.distance_to(momentos.CELULAR) < detras.distance_to(momentos.CARRIL_DESDE), "y reaparece detrás, cerca del celular")
	comprobar(_sonando("a3_nadie_esta"), "\"¿Ves? No está aquí de verdad. Nadie está.\"")
	await _segundos(0.6)
	comprobar(chat.mensajes.any(func(m): return m.texto == "Estoy bien. Sigue."), "el Compañero escribe: \"Estoy bien. Sigue.\"")

	print("Momento 3: frente al celular")
	await _ir_a(momentos.CARRIL_HASTA)
	await _cuadros(3)
	comprobar(momentos.momento == 3 and llego[0], "frente al celular empieza el momento 3 (y avisa al puzle 6)")
	await _segundos(0.7)
	comprobar(real.visible_del_todo < 0.05, "el Compañero ya no aparece en ningún lado")
	var voces := 0
	var mas_fuerte := -100.0
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing:
			voces += 1
			mas_fuerte = maxf(mas_fuerte, voz.volume_db)
	comprobar(voces >= 4, "los pensamientos se encimen (%d a la vez)" % voces)
	comprobar(mas_fuerte > escena.get_node("pensamientos").VOLUMEN_POR_ACTO[3], "al máximo (%.0f dB)" % mas_fuerte)
	momentos.terminar()
	await _cuadros(2)
	comprobar(not jugador.carril_activo and not momentos.vibracion.playing and momentos.tiempos.size() == 3, "al terminar (la contraseña) se suelta el carril, y se anotaron los tres tiempos")

	escena.queue_free()
	await _cuadros(2)
	_terminar()


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _ir_a(en_plano: Vector2) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, 0.05, CENTRO.y - en_plano.y)
	jugador.velocity = Vector3.ZERO
	for i in 3:
		await physics_frame


func _distancia_al_camino(p: Vector2) -> float:
	var a: Vector2 = momentos.CARRIL_DESDE
	var b: Vector2 = momentos.CARRIL_HASTA
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a.lerp(b, t))


func _peso(figura: Node3D, cara: String) -> float:
	var indice: int = figura.malla.find_blend_shape_by_name(cara)
	return figura.malla.get_blend_shape_value(indice)


func _plano(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x + CENTRO.x, CENTRO.y - n.global_position.z)


func _sonando(id: String) -> bool:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return true
	return false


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
