extends SceneTree

# Prueba automática del comienzo del puzle 6 (tarea 4.6): el celular rechaza a la
# persona, la puerta del dormitorio se cierra con candado y el candado abre con 1203.
#   godot --headless --path . --script res://herramientas/prueba_puzle_6.gd

const CENTRO := Vector2(7.0, 6.0)

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var puzle: Node3D
var puerta: Node3D
var momentos: Node3D
var jugador: CharacterBody3D


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	puzle = escena.get_node("puzle_6")
	puerta = escena.get_node("puertas/dormitorio")
	momentos = escena.get_node("momentos")
	jugador = escena.get_node("jugador")
	await _cuadros(5)

	print("Antes")
	comprobar(not puzle.candado.visible and puzle.candado.texto_pista == "", "en el Acto I no hay candado")
	comprobar(puzle.tomar.texto_pista == "", "en el Acto I el celular no se puede tomar")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
			"puzle_platos": true, "puzle_cuadro": true}})
	puzle.restaurar()
	await _fisica(3)
	comprobar(puzle.tomar.texto_pista == "", "en el Acto III, antes del puzle 5, todavía no se puede tomar")
	estado.resolver_puzle("dos_capas", estado.COMPANERO)
	await _fisica(3)
	comprobar(puzle.tomar.texto_pista == "[E] Tomar el celular", "después del puzle 5 se puede intentar tomar")
	var sobre: Vector3 = puzle.tomar.global_position - momentos.celular.global_position
	comprobar(Vector2(sobre.x, sobre.z).length() < 0.05 and absf(sobre.y - puzle.ALTO_TOMAR / 2.0) < 0.05, "lo que se toma está sobre el celular de la mesita")
	# con el rayo de verdad, desde varios lugares, con el hospital y con la casa
	# (con la casa la mesita es más baja y su choque tapaba el celular)
	var capa: Node = escena.get_node("capa_real")
	puerta.poner_como_estaba(false, true)
	var se_mira := true
	for valor in [0.0, 1.0]:
		capa.forzar(valor)
		capa.aplicar_ya()
		for lugar in [Vector2(10.45, 10.85), Vector2(10.0, 10.9), Vector2(10.9, 11.0), Vector2(10.45, 10.4)]:
			await _ir_a(lugar)
			await _cuadros(3)
			await _mirar(momentos.celular.global_position)
			se_mira = se_mira and jugador.objeto_mirado() == puzle.tomar
	capa.soltar()
	comprobar(se_mira, "se puede mirar el celular desde varios lugares, con el hospital y con la casa")
	comprobar(puzle.tomar.collision_layer & 1 == 0, "lo que se mira para tomarlo no choca con nadie")
	var espacio := jugador.get_world_3d().direct_space_state
	var desde: Vector3 = puzle.candado.global_position + Vector3(-0.4, 0, 0)
	var rayo := PhysicsRayQueryParameters3D.create(desde, puzle.candado.global_position + Vector3(0.4, 0, 0))
	rayo.exclude = [puzle.candado.get_rid()]
	var pared := espacio.intersect_ray(rayo)
	comprobar(not pared.is_empty() and absf(pared.position.x - puzle.candado.global_position.x) < 0.1,
			"el candado está pegado a la pared del pasillo, junto a la puerta")
	comprobar(puzle.candado.global_basis.z.x < -0.9, "el candado mira hacia el pasillo")

	print("El rechazo")
	puerta.poner_como_estaba(false, true)
	await _ir_a(Vector2(10.45, 10.85))
	jugador.look_at(momentos.celular.global_position * Vector3(1, 0, 1) + Vector3(0, jugador.global_position.y, 0))
	puzle.tomar.interactuar()
	await _fisica(2)
	comprobar(estado.tiene("celular_rechazado"), "al intentar tomarlo queda la bandera celular_rechazado")
	comprobar(jugador.bloqueado and puzle.empujando, "la persona pierde el control: la empujan")
	comprobar(_voces_sonando() >= 4, "los pensamientos suenan todos a la vez (%d)" % _voces_sonando())
	comprobar(puzle.tomar.texto_pista == "", "ya no se puede volver a intentar")
	await _fisica(20)
	comprobar(puzle.fuerza_de_la_distorsion() > 0.5, "la pantalla se distorsiona (%.2f)" % puzle.fuerza_de_la_distorsion())
	var inicio := _plano(jugador)
	var mira_al_celular := true
	var cuadros := 0
	while puzle.empujando and cuadros < 400:
		var al_celular := Vector3(momentos.celular.global_position.x - jugador.global_position.x, 0, momentos.celular.global_position.z - jugador.global_position.z).normalized()
		var adelante := -jugador.global_basis.z
		if _plano(jugador).x > 8.0:
			mira_al_celular = mira_al_celular and adelante.dot(al_celular) > 0.9
		await physics_frame
		cuadros += 1
	comprobar(not puzle.empujando, "el empujón termina")
	comprobar(puzle._empujado < puzle.SEGUNDOS_MAXIMO_EMPUJE, "llega empujada, sin trabarse (%.1f s)" % puzle._empujado)
	comprobar(mira_al_celular, "va hacia atrás: mientras se aleja sigue mirando el celular")
	var afuera := _plano(jugador)
	comprobar(afuera.x < 7.1 and afuera.distance_to(Vector2(6.5, 9.5)) < 0.3, "termina en el pasillo, fuera del dormitorio (%.2f, %.2f)" % [afuera.x, afuera.y])
	comprobar(inicio.distance_to(afuera) > 3.0, "la empujaron más de 3 metros (%.1f)" % inicio.distance_to(afuera))
	comprobar(not jugador.bloqueado and jugador.empuje == Vector3.ZERO, "después vuelve a tener el control")
	comprobar(not puerta.abierta and puerta.con_llave and puerta.llave == "codigo", "la puerta se cerró y quedó con candado")
	comprobar(puzle.golpe.playing, "suena el portazo")
	comprobar(puzle.candado.visible and puzle.candado.texto_pista == "[E] Usar el candado", "aparece el candado")
	await _segundos(0.8)
	comprobar(_voz("a3_no_es_para_ti") != null, "\"Eso no es para ti.\"")
	await _segundos(1.0)
	comprobar(puzle.fuerza_de_la_distorsion() == 0.0, "la distorsión se va")
	comprobar(momentos.celular.visible, "el celular sigue del otro lado")
	await _fisica(25)
	puerta.interactuar()
	await _fisica(3)
	comprobar(not puerta.abierta, "la puerta no se abre con la mano")

	print("El candado")
	puzle.candado.abrir()
	for d in "0000":
		puzle.candado.escribir(d)
	comprobar(not puerta.abierta and puzle.candado.mensaje.text != "", "con otro número no abre")
	for d in "1203":
		puzle.candado.escribir(d)
	await _fisica(3)
	comprobar(puerta.abierta and not puerta.con_llave, "con 1203 la puerta se abre")
	comprobar(not puzle.candado.visible and not puzle.candado.esta_abierto, "el candado se va")
	await _segundos(0.9)
	comprobar(momentos.momento == 1, "empiezan los tres momentos hacia el celular")
	momentos.terminar()

	print("Reducir parpadeos")
	root.get_node("Ajustes").reducir_parpadeos = true
	puzle._distorsionar(1.0, 0.1)
	comprobar(puzle._distorsion.material.get_shader_parameter("suave") == 1.0, "la distorsión es suave")
	puzle._distorsionar(0.0, 0.1)
	root.get_node("Ajustes").reducir_parpadeos = false
	await _segundos(0.3)

	print("Al restaurar")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_dos_capas": true, "celular_rechazado": true}})
	puzle.restaurar()
	await _fisica(3)
	comprobar(not puerta.abierta and puerta.con_llave and puzle.candado.visible, "si ya la rechazó: la puerta con candado")
	comprobar(puzle.tomar.texto_pista == "", "y el celular no se puede tomar otra vez")
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_dos_capas": true}})
	puerta.poner_como_estaba(false, false)
	puzle.restaurar()
	await _fisica(3)
	comprobar(not puzle.candado.visible and puerta.llave == "", "si no: sin candado")
	puerta.interactuar()
	await _fisica(3)
	comprobar(puerta.abierta, "y la puerta se abre normal")
	_terminar()


func _voces_sonando() -> int:
	var n := 0
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing:
			n += 1
	return n


func _voz(id: String) -> AudioStreamPlayer3D:
	for voz in escena.get_node("pensamientos").voces:
		if voz.playing and voz.get_meta("frase", "") == id:
			return voz
	return null


func _ir_a(en_plano: Vector2) -> void:
	jugador.global_position = Vector3(en_plano.x - CENTRO.x, 0.05, CENTRO.y - en_plano.y)
	jugador.velocity = Vector3.ZERO
	await _fisica(3)


func _mirar(punto: Vector3) -> void:
	jugador.look_at(Vector3(punto.x, jugador.global_position.y, punto.z))
	var pivote: Node3D = jugador.get_node("camara_pivot")
	var camara: Node3D = pivote.get_node("camara")
	var hacia := punto - camara.global_position
	pivote.rotation.x = atan2(hacia.y, Vector2(hacia.x, hacia.z).length())
	await _fisica(2)
	jugador.rayo.force_raycast_update()


func _plano(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x + CENTRO.x, CENTRO.y - n.global_position.z)


func _segundos(s: float) -> void:
	var fin := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fin:
		await process_frame


func _fisica(n: int) -> void:
	for i in n:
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
