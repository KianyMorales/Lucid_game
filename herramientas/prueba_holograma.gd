extends SceneTree

# Prueba automática del holograma y sus fallas (tarea 1.7):
#   godot --headless --path . --script res://herramientas/prueba_holograma.gd
# Usa un archivo de ajustes de prueba y lo borra al terminar.

const AJUSTES_PRUEBA := "user://prueba_holograma_ajustes.cfg"

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var ajustes: Node
var mundo: Node
var companero: Node3D
var pensamientos: Node
var pausa: CanvasLayer


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	ajustes = root.get_node("Ajustes")
	ajustes.ruta = AJUSTES_PRUEBA
	ajustes.reducir_parpadeos = false
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	estado = root.get_node("GameState")
	estado.reiniciar()
	mundo = escena.get_node("lucidez_mundo")
	companero = escena.get_node("companero")
	pensamientos = escena.get_node("pensamientos")
	pensamientos.ambiente_activo = false
	pausa = escena.get_node("pausa")
	await _cuadros(5)

	print("La figura es un holograma")
	var mallas: Array = companero.figura.find_children("*", "MeshInstance3D", true, false)
	var con_holograma := 0
	for malla in mallas:
		var material: Material = malla.material_override
		if material is ShaderMaterial and material.shader.resource_path == "res://scripts/holograma.gdshader":
			con_holograma += 1
	comprobar(mallas.size() > 0 and con_holograma == mallas.size(), "el modelo del Compañero usa holograma.gdshader (%d de %d)" % [con_holograma, mallas.size()])
	var vidrio: Node3D = escena.get_node("superficies/ventana_sala")
	comprobar(vidrio.material.shader.code.contains("global uniform float falla"), "el vidrio usa la falla global")

	print("Falla más con poca lucidez")
	mundo.aplicar_ya()
	var falla_sin: float = companero.falla()
	comprobar(absf(falla_sin - companero.FALLA_SIN_ESTABILIDAD) < 0.01, "con lucidez 0 falla mucho (%.2f)" % falla_sin)
	estado.lucidez = 90.0
	estado.acto = 3
	mundo.aplicar_ya()
	var falla_con: float = companero.falla()
	comprobar(falla_con < 0.15, "con lucidez 90 casi no falla (%.2f)" % falla_con)

	print("Falla más con la niebla")
	estado.resolver_puzle("dos_capas", "voces_ayudan")   # en el Acto III no resuelve, pero trae niebla
	await _segundos(4.0)
	comprobar(companero.falla() > falla_con + 0.3, "con la niebla falla más (%.2f -> %.2f)" % [falla_con, companero.falla()])
	estado._process(estado.DURACION_NIEBLA)
	await _segundos(4.0)
	comprobar(absf(companero.falla() - falla_con) < 0.02, "cuando la niebla se va, vuelve (%.2f)" % companero.falla())

	print("Falla un momento cuando suena un pensamiento")
	pensamientos.decir("a1_no_es_momento")
	await _cuadros(2)
	comprobar(companero.falla() > falla_con + 0.4, "suena un pensamiento: falla (%.2f)" % companero.falla())
	await _segundos(1.2)
	comprobar(absf(companero.falla() - falla_con) < 0.02, "y en menos de un segundo se calma (%.2f)" % companero.falla())

	print("Reducir parpadeos (en la pausa)")
	comprobar(pausa.parpadeos is CheckButton and pausa.parpadeos.text == "Reducir parpadeos", "la pausa tiene \"Reducir parpadeos\"")
	comprobar(not pausa.parpadeos.button_pressed, "empieza apagado")
	pausa.parpadeos.button_pressed = true
	await _cuadros(2)
	comprobar(ajustes.reducir_parpadeos, "al marcarlo se activa")
	estado.lucidez = 0.0
	estado.acto = 1
	estado.reiniciar()
	mundo.aplicar_ya()
	comprobar(companero.falla() < 0.15, "con lucidez 0 casi no falla (%.2f)" % companero.falla())
	pensamientos.decir("a1_no_es_momento")
	await _cuadros(2)
	comprobar(companero.falla() < 0.25, "con un pensamiento tampoco (%.2f)" % companero.falla())
	var guardado := ConfigFile.new()
	guardado.load(AJUSTES_PRUEBA)
	comprobar(guardado.get_value("pantalla", "reducir_parpadeos", false) == true, "se guarda para la próxima vez")
	ajustes.reducir_parpadeos = false
	ajustes.cargar()
	comprobar(ajustes.reducir_parpadeos, "y se lee al volver a abrir el juego")
	pausa.parpadeos.button_pressed = false
	await _cuadros(2)
	comprobar(not ajustes.reducir_parpadeos, "se puede volver a apagar")

	_terminar()


func _segundos(s: float) -> void:
	var fin := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fin:
		await process_frame


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _terminar() -> void:
	DirAccess.remove_absolute(AJUSTES_PRUEBA)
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
