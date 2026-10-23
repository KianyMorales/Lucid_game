extends SceneTree

# Prueba automática de los focos y los interruptores de escenas/principal.tscn:
#   godot --headless --path . --script res://herramientas/prueba_luces.gd

var fallas := 0
var total := 0
var escena: Node
var jugador: CharacterBody3D


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	jugador = escena.get_node("jugador")
	_probar.call_deferred()


func _probar() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _esperar(10)
	var focos := get_nodes_in_group("focos")
	var interruptores := get_nodes_in_group("interruptores")

	print("Focos")
	comprobar(focos.size() == 19, "hay un foco por cada espacio (%d)" % focos.size())
	comprobar(focos.all(func(f): return f.encendido and f.luz.visible), "todos empiezan encendidos")
	var manejados := {}
	for interruptor in interruptores:
		for foco in interruptor._focos:
			manejados[foco] = true
	comprobar(focos.all(func(f): return manejados.has(f)), "cada foco tiene al menos un interruptor")

	print("Cada interruptor apaga y enciende solo los focos de su cuarto")
	for interruptor in interruptores:
		await _probar_interruptor(interruptor, focos)

	print("Los dos interruptores de la escalera manejan el mismo foco")
	var abajo: Node = escena.get_node("interruptores/piso_1/escalera_abajo")
	var arriba: Node = escena.get_node("interruptores/piso_2/escalera_arriba")
	var foco_escalera: Node = escena.get_node("luces/piso_1/escalera")
	abajo.interactuar()
	comprobar(not foco_escalera.encendido and not arriba.esta_encendido(), "se apaga abajo y arriba también dice apagado")
	comprobar(arriba.texto_pista == "[E] Encender la luz", "la pista de arriba cambia a \"%s\"" % arriba.texto_pista)
	arriba.interactuar()
	comprobar(foco_escalera.encendido and abajo.esta_encendido(), "se enciende arriba y abajo también dice encendido")

	print("Con el jugador: mirar el interruptor y presionar E")
	var sala: Node = escena.get_node("interruptores/piso_1/sala")
	# parado a 1 m del interruptor de la sala, mirándolo
	jugador.global_position = sala.global_position + sala.global_basis.z * 1.0 - Vector3(0, 1.2 - 0.05, 0)
	# el frente del interruptor es su +z y el del jugador es su -z: con el mismo giro quedan cara a cara
	jugador.rotation = Vector3(0, sala.rotation.y, 0)
	# los ojos están a 1,6 m y el interruptor a 1,2 m: mirar un poco hacia abajo
	jugador.get_node("camara_pivot").rotation.x = atan2(-0.4, 1.0)
	await _esperar(10)
	comprobar(jugador.objeto_mirado() == sala, "el rayo del jugador encuentra el interruptor")
	await process_frame
	await process_frame
	var pista: Label = jugador.get_node("hud/pista")
	comprobar(pista.visible and pista.text == "[E] Apagar la luz", "se ve \"%s\"" % pista.text)
	Input.action_press("interact")
	await _esperar(3)
	Input.action_release("interact")
	await _esperar(3)
	comprobar(not escena.get_node("luces/piso_1/sala").encendido, "con E se apaga la sala")
	comprobar(not escena.get_node("luces/piso_1/comedor").encendido, "y también el comedor (la sala-comedor tiene dos focos)")

	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


func _probar_interruptor(interruptor: Node, focos: Array) -> void:
	var nombre := "%s/%s" % [interruptor.get_parent().name, interruptor.name]
	# se ve y se puede usar: un rayo desde 1 m al frente choca con el interruptor y no con la pared
	var frente: Vector3 = interruptor.global_position + interruptor.global_basis.z * 1.0
	var consulta := PhysicsRayQueryParameters3D.create(frente, interruptor.global_position)
	consulta.exclude = [jugador.get_rid()]
	var choque: Dictionary = escena.get_world_3d().direct_space_state.intersect_ray(consulta)
	var alcanzable: bool = not choque.is_empty() and choque.collider == interruptor
	# solo cambian sus focos
	var antes := focos.map(func(f): return f.encendido)
	interruptor.interactuar()
	var bien := true
	for i in focos.size():
		var debe_cambiar: bool = focos[i] in interruptor._focos
		var cambio: bool = focos[i].encendido != antes[i]
		if debe_cambiar != cambio or focos[i].luz.visible != focos[i].encendido:
			bien = false
	interruptor.interactuar()
	var volvio := focos.map(func(f): return f.encendido) == antes
	comprobar(alcanzable and bien and volvio and not interruptor._focos.is_empty(),
			"%s: se alcanza%s y maneja %s" % [nombre, "" if alcanzable else " (NO: %s)" % [choque.get("collider")],
			interruptor._focos.map(func(f): return String(f.name))])


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await physics_frame
