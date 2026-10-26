extends SceneTree

# Prueba automática del modelo del Compañero y sus caras (tarea 2.5):
#   godot --headless --path . --script res://herramientas/prueba_modelo_companero.gd

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var companero: Node3D


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	escena.get_node("pensamientos").ambiente_activo = false
	companero = escena.get_node("companero")
	await _cuadros(5)

	print("El modelo (modelos/companero.glb)")
	var malla: MeshInstance3D = companero.malla_figura
	comprobar(malla != null and malla.is_inside_tree(), "el modelo está dentro del mundo del Compañero")
	var formas: Array = []
	for i in malla.mesh.get_blend_shape_count():
		formas.append(String(malla.mesh.get_blend_shape_name(i)))
	comprobar(formas == ["preocupado", "llanto", "boca"], "tiene las caras preocupado, llanto y boca (la base es neutral): %s" % [formas])
	var esqueleto: Skeleton3D = companero.figura.find_children("*", "Skeleton3D", true, false)[0]
	var huesos: Array = []
	for i in esqueleto.get_bone_count():
		huesos.append(esqueleto.get_bone_name(i))
	comprobar(huesos.has("cabeza") and huesos.has("mano.d") and huesos.has("mano.i") and huesos.size() == 12, "tiene el esqueleto simple (%d huesos)" % huesos.size())
	var caja := malla.get_aabb()
	var alto: float = caja.size.y * companero.ESCALA_MODELO
	comprobar(alto > 2.0 and alto < 2.6, "mide unos %.1f m con la estela" % alto)
	comprobar(malla.mesh.get_surface_count() == 1 and malla.material_override is ShaderMaterial, "lleva el material de holograma")

	print("Las caras")
	comprobar(companero.cara_actual() == "neutral", "en el Acto I empieza neutral")
	companero.poner_cara("llanto")
	await _segundos(1.0)
	comprobar(companero.peso_de_cara("llanto") > 0.99 and companero.peso_de_cara("preocupado") < 0.01, "poner_cara(\"llanto\") la cambia de a poco hasta llorar")
	companero.poner_cara("boca")
	await _segundos(0.3)
	var a_medias: float = companero.peso_de_cara("boca")
	comprobar(a_medias > 0.05 and a_medias < 0.95 and companero.peso_de_cara("llanto") > 0.05, "el cambio es suave, no de golpe (%.2f)" % a_medias)
	await _segundos(0.8)
	comprobar(companero.peso_de_cara("boca") > 0.99 and companero.peso_de_cara("llanto") < 0.01, "y termina en la boca abierta")
	companero.quitar_cara()
	await _segundos(1.0)
	comprobar(companero.cara_actual() == "neutral" and companero.peso_de_cara("boca") < 0.01, "quitar_cara() vuelve a la automática")

	print("La cara automática")
	estado.resolver_puzle("puerta_codigo", "voces_ayudan")   # niebla
	await _segundos(1.0)
	comprobar(companero.cara_actual() == "preocupado" and companero.peso_de_cara("preocupado") > 0.99, "con la niebla de las voces se preocupa")
	estado._process(estado.DURACION_NIEBLA)
	await _segundos(1.0)
	comprobar(companero.cara_actual() == "neutral", "cuando la niebla pasa, vuelve a neutral")
	estado.empezar_acto(2)
	await _segundos(1.0)
	comprobar(companero.cara_actual() == "preocupado", "en el Acto II está preocupado")
	estado.empezar_acto(3)
	await _segundos(1.0)
	comprobar(companero.cara_actual() == "neutral", "en el Acto III, neutral hasta que la historia pida otra")

	print("Los gestos de las pistas siguen funcionando")
	var espejo: Node3D = escena.get_node("superficies/espejo_pasillo")
	companero.poner_gesto(espejo, "mirar_abajo")
	companero.ir_a(espejo)
	await _segundos(1.0)
	comprobar(companero.gesto_actual() == "mirar_abajo" and companero.figura.rotation.x > 0.3, "mirar hacia abajo inclina la figura")

	_terminar()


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
