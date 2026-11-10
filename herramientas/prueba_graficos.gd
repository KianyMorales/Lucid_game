extends SceneTree

# Prueba automática de cómo se ve (graficos.gd): la luz de madrugada, las sombras,
# el color y la neblina, el relieve, los reflejos
# y las tres calidades.
#   godot --headless --path . --script res://herramientas/prueba_graficos.gd

var fallas := 0
var total := 0


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	var ajustes: Node = root.get_node("Ajustes")
	var graficos: Node = root.get_node("Graficos")
	var ruta_antes: String = ajustes.ruta
	ajustes.ruta = "user://prueba_graficos_ajustes.cfg"
	ajustes.calidad = "media"
	var escena: Node = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	var camara := Camera3D.new()
	escena.add_child(camara)
	camara.current = true
	camara.position = Vector3(-4.0, 1.6, 3.0)   # en la sala
	for i in 5:
		await process_frame
	var entorno: Environment = graficos.entorno_del_mundo()

	print("La luz de madrugada")
	var madrugada: DirectionalLight3D = escena.get_node_or_null("luz_de_madrugada")
	comprobar(madrugada != null and madrugada == graficos.luz_de_madrugada, "el mundo tiene la luz de madrugada, sin cambiar la escena")
	comprobar(madrugada.light_color.b > madrugada.light_color.r and madrugada.shadow_enabled, "es azul grisácea y tiene sombra (entra por las ventanas)")
	var ventanas: Array = escena.get_node("superficies").get_children().filter(func(s): return s.tipo == 1)
	comprobar(ventanas.size() > 0 and ventanas.all(func(v): return v.pantalla.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),
			"el vidrio de las %d ventanas deja pasar la luz" % ventanas.size())
	comprobar(entorno.ssao_enabled and not entorno.sdfgi_enabled, "en calidad media: oclusión ambiental, sin la luz que rebota")

	print("Los focos")
	var focos: Array = get_nodes_in_group("focos")
	var con_sombra: Array = focos.filter(func(f): return f.luz.shadow_enabled)
	var cercano: Node3D = focos.filter(func(f): return f.encendido).reduce(func(a, b): return a if a.global_position.distance_to(camara.global_position) \
			< b.global_position.distance_to(camara.global_position) else b)
	comprobar(con_sombra.size() == 1 and con_sombra[0] == cercano, "solo el foco más cercano tiene sombra (las de todos juntos pesan mucho)")
	comprobar(focos.all(func(f): return f.luz.light_color.r > f.luz.light_color.b), "la luz de los focos es cálida")

	print("El color y la neblina")
	comprobar(entorno.tonemap_mode == Environment.TONE_MAPPER_AGX and entorno.glow_enabled, "tonemapping AgX y un poco de glow")
	var curva: Gradient = (entorno.adjustment_color_correction as GradientTexture1D).gradient
	var sombra := curva.sample(0.0)
	comprobar(sombra.b > sombra.r and entorno.fog_light_color.b > entorno.fog_light_color.r, "una corrección de color fría, y la bruma blanca pero fría")
	comprobar(entorno.volumetric_fog_enabled and graficos.neblinas.size() == ventanas.size() + 1, "neblina volumétrica, más espesa en las %d ventanas y en la escalera" % ventanas.size())
	comprobar(graficos.polvo.size() == ventanas.size() and graficos.polvo.all(func(p): return p.emitting), "polvo que flota en cada ventana")
	comprobar(graficos.grano != null and graficos.grano.layer < 0, "un grano de película, debajo del chat y de la pausa")
	comprobar(not focos.any(func(f): return f.luz.light_color.r > 0.99 and f.luz.light_color.g < 0.3), "sin rojos fuertes en las luces")

	print("Los materiales y los reflejos")
	var con_relieve := false
	for malla: MeshInstance3D in escena.get_node("apartamento").find_children("*", "MeshInstance3D", true, false):
		for i in malla.get_surface_override_material_count():
			var material := malla.get_surface_override_material(i) as ShaderMaterial
			if material and material.shader.code.contains("NORMAL = con_relieve"):
				con_relieve = true
	comprobar(con_relieve, "las paredes, el piso y el techo tienen relieve")
	var muebles: Node = load("res://modelos/muebles.glb").instantiate()
	var madera_con_relieve := false
	for malla: MeshInstance3D in muebles.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var material := malla.mesh.surface_get_material(i) as StandardMaterial3D
			if material and material.normal_enabled and material.normal_texture != null and material.albedo_texture != null:
				madera_con_relieve = true
	muebles.free()
	comprobar(madera_con_relieve, "la madera y la tela de los muebles tienen mapa de normales")
	comprobar(graficos.sondas.size() == 2 and graficos.sondas.all(func(s): return s.size.x > 5.0 and s.interior),
			"una sonda de reflejos por piso, del tamaño del apartamento")
	comprobar(not entorno.ssr_enabled and graficos.sondas.all(func(s): return not s.visible), "en media, sin reflejos (pesan: son de la calidad alta)")
	var tomas: int = graficos.tomas_de_reflejos
	var capa_real: Node = escena.get_node("capa_real")
	capa_real.forzar(1.0)
	capa_real.aplicar_ya()
	await create_timer(0.4).timeout
	comprobar(graficos.tomas_de_reflejos > tomas, "los reflejos se vuelven a tomar cuando aparece el apartamento real")
	capa_real.soltar()

	print("Las calidades")
	ajustes.cambiar_calidad("baja")
	comprobar(graficos.sondas.all(func(s): return not s.visible), "baja: sin sondas de reflejos")
	comprobar(not entorno.ssao_enabled and not madrugada.shadow_enabled and focos.all(func(f): return not f.luz.shadow_enabled),
			"baja: sin oclusión y sin sombras")
	comprobar(not entorno.volumetric_fog_enabled and graficos.polvo.all(func(p): return not p.emitting), "ni neblina volumétrica ni polvo")
	comprobar(madrugada.light_energy < graficos.MADRUGADA_FUERZA, "y la madrugada más débil (sin sombra atravesaría las paredes)")
	ajustes.cambiar_calidad("alta")
	await process_frame
	comprobar(entorno.sdfgi_enabled and entorno.ssil_enabled and focos.filter(func(f): return f.luz.shadow_enabled).size() == 3,
			"alta: la luz que rebota y sombra en los tres focos más cercanos")
	comprobar(entorno.ssr_enabled and graficos.sondas.all(func(s): return s.visible), "y los reflejos de pantalla, además de las sondas")
	var guardados := ConfigFile.new()
	comprobar(guardados.load(ajustes.ruta) == OK and guardados.get_value("pantalla", "calidad", "") == "alta", "la calidad elegida se guarda")
	ajustes.calidad = "otra"
	comprobar(graficos.calidad() == "media", "una calidad desconocida cuenta como media")

	DirAccess.remove_absolute(ajustes.ruta)
	ajustes.ruta = ruta_antes
	ajustes.calidad = "media"

	print("Las manchas, sin cortes")
	# con "sin(...) * 43758" el ruido sale cortado en rectángulos en la Intel UHD 770
	var con_sin := ["res://scripts/apartamento.gdshader", "res://scripts/polvo.gdshader"].filter(func(ruta):
		var codigo := FileAccess.get_file_as_string(ruta)
		var desde := codigo.find("float azar(")
		return desde < 0 or codigo.substr(desde, codigo.find("}", desde) - desde).contains("sin("))
	comprobar(con_sin.is_empty(), "el ruido de las paredes, el piso y el polvo no usa la fórmula con sin %s" % [con_sin])
	_terminar()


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
