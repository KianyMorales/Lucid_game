extends SceneTree

# Prueba automática del modo grabación (scripts/modo_grabacion.gd):
#   godot --headless --path . --script res://herramientas/prueba_modo_grabacion.gd

const CENTRO := Vector2(7.0, 6.0)
# la puerta que cierra cada puzle: tiene que seguir con llave al llegar a ese puzle
const PUERTA_DEL_PUZLE := {KEY_F2: "puzle_1", KEY_F3: "sala", KEY_F4: "escalera", KEY_F5: "tv_libros"}

var fallas := 0
var total := 0
var modo: Node
var estado: Node
var guardado: Node


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	modo = root.get_node("ModoGrabacion")
	estado = root.get_node("GameState")
	guardado = root.get_node("Guardado")

	print("Cuándo se enciende")
	var script: Script = modo.get_script()
	comprobar(not script.encendido(PackedStringArray([]), PackedStringArray([])), "sin opciones, apagado")
	comprobar(script.encendido(PackedStringArray([]), PackedStringArray(["--grabacion"])), "con --grabacion, encendido")
	comprobar(not script.encendido(PackedStringArray(["--script", "x.gd"]), PackedStringArray(["--grabacion"])), "nunca en las pruebas automáticas")
	comprobar(not modo.activo, "en esta prueba está apagado: las teclas no hacen nada")
	comprobar(modo.puntos.size() == 7 and modo.puntos.has(KEY_F1) and modo.puntos.has(KEY_F7), "siete puntos, de F1 a F7")

	print("No toca la partida de verdad")
	guardado.activo = true
	guardado.ruta = "user://prueba_modo_grabacion.json"
	if FileAccess.file_exists(guardado.ruta):
		DirAccess.remove_absolute(guardado.ruta)

	for tecla in modo.puntos:
		var punto: Dictionary = modo.puntos[tecla]
		print(punto.nombre)
		await modo.ir_a(tecla)
		await _cuadros(5)
		var mundo := current_scene
		comprobar(mundo != null and mundo.name == "principal", "se abre el apartamento")
		comprobar(estado.acto == punto.estado.acto, "es el Acto %d" % punto.estado.acto)
		comprobar(estado.lucidez >= float(punto.estado.lucidez), "la lucidez es la del punto (%.0f)" % estado.lucidez)
		for bandera in punto.estado.get("banderas", {}):
			comprobar(estado.tiene(bandera), "ya pasó: %s" % bandera)
		for nombre in punto.get("puertas", []):
			comprobar(not mundo.get_node("puertas/" + nombre).con_llave, "la puerta %s está sin llave" % nombre)
		for nombre in punto.get("abiertas", []):
			comprobar(mundo.get_node("puertas/" + nombre).abierta, "la puerta %s está abierta" % nombre)
		if PUERTA_DEL_PUZLE.has(tecla):
			comprobar(mundo.get_node("puertas/" + PUERTA_DEL_PUZLE[tecla]).con_llave, "la puerta de este puzle sigue cerrada (%s)" % PUERTA_DEL_PUZLE[tecla])
		if punto.get("intro", false):
			comprobar(mundo.has_node("introduccion"), "el personaje despierta en la cama")
		else:
			var jugador: Node3D = mundo.get_node("jugador")
			var en_plano := Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)
			comprobar(en_plano.distance_to(punto.lugar) < 0.3, "el personaje aparece donde va (%.2f, %.2f)" % [en_plano.x, en_plano.y])
			var piso_2: bool = jugador.global_position.y > 2.0
			comprobar(piso_2 == (punto.piso == 2), "en el piso %d" % punto.piso)
		if punto.get("vibra", false):
			comprobar(mundo.get_node("momentos").vibracion.playing, "el celular vibra")
		comprobar(not guardado.en_curso and not FileAccess.file_exists(guardado.ruta), "no se guarda la partida")

	print("Esconder la interfaz (F8)")
	var mundo := current_scene
	modo.poner_interfaz_oculta(true)
	comprobar(not mundo.get_node("jugador/hud").visible and not mundo.get_node("interfaz").visible, "se esconden la mira, la pista y los avisos")
	await modo.ir_a(KEY_F2)
	await _cuadros(3)
	comprobar(not current_scene.get_node("jugador/hud").visible, "sigue escondida después de saltar")
	modo.poner_interfaz_oculta(false)
	comprobar(current_scene.get_node("jugador/hud").visible and current_scene.get_node("interfaz").visible, "y vuelve a verse")

	_terminar()


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _terminar() -> void:
	print("\n%d de %d comprobaciones pasaron." % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  OK   ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)
