extends SceneTree

# Capturas de los puntos del modo grabación (scripts/modo_grabacion.gd), para
# revisar que cada salto deja al personaje en el lugar correcto. Necesita pantalla:
#   godot --path . --script res://herramientas/capturas_grabacion.gd -- <carpeta>

func _initialize() -> void:
	_capturar.call_deferred()


func _capturar() -> void:
	var carpeta: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://capturas_grabacion"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var modo := root.get_node("ModoGrabacion")
	modo.poner_interfaz_oculta(true)
	for tecla in modo.puntos:
		await modo.ir_a(tecla)
		modo.poner_interfaz_oculta(true)
		for i in 90:
			await process_frame
		var imagen := root.get_texture().get_image()
		var nombre := OS.get_keycode_string(tecla).to_lower()
		imagen.save_jpg("%s/%s.jpg" % [carpeta, nombre], 0.85)
		print("%s: %s (lucidez %.0f, acto %d)" % [nombre, modo.puntos[tecla].nombre, root.get_node("GameState").lucidez, root.get_node("GameState").acto])
	quit()
