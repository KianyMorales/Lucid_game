extends SceneTree

# Prueba automática de las reglas de la lucidez y la confianza (scripts/estado_juego.gd).
# Se corre sin abrir la ventana del juego:
#   godot --headless --path . --script res://herramientas/prueba_estado_juego.gd
# Al final dice cuántas comprobaciones pasaron y sale con código 1 si alguna falló.

const EstadoJuego := preload("res://scripts/estado_juego.gd")

var fallas := 0
var total := 0


func _init() -> void:
	_siempre_companero()
	_siempre_voces()
	_mezcla_con_voces_que_confunden()
	_niebla()
	_lucidez_nunca_baja()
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


func nuevo_estado() -> Node:
	var estado: Node = EstadoJuego.new()
	estado.reiniciar()
	return estado


# Juega los seis puzles con los caminos indicados (uno por puzle, en orden).
func jugar(estado: Node, caminos: Array) -> Array[float]:
	var lucidez_tras_cada_puzle: Array[float] = []
	var puzles := ["puerta_codigo", "habitacion_cerrada", "platos", "cuadro", "dos_capas", "celular"]
	for i in puzles.size():
		estado.resolver_puzle(puzles[i], caminos[i])
		lucidez_tras_cada_puzle.append(estado.lucidez)
	return lucidez_tras_cada_puzle


func _siempre_companero() -> void:
	print("Siempre con el Compañero")
	var estado := nuevo_estado()
	var c := EstadoJuego.COMPANERO
	var l := jugar(estado, [c, c, c, c, c, c])
	comprobar(l[0] == 10.0, "puzle 1 suma 10 (lucidez %s)" % l[0])
	comprobar(l[1] == 30.0, "al terminar el Acto I sube al piso 30 (lucidez %s)" % l[1])
	comprobar(l[3] == 60.0, "al terminar el Acto II sube al piso 60 (lucidez %s)" % l[3])
	comprobar(l[4] == 70.0, "puzle 5 suma 10 (lucidez %s)" % l[4])
	comprobar(l[5] == 100.0, "el celular la lleva a 100")
	comprobar(estado.tiene("final"), "llega al final")
	comprobar(estado.indice_confianza() == 4, "índice de confianza = +4 (es %d)" % estado.indice_confianza())
	estado.free()


func _siempre_voces() -> void:
	print("Siempre con las voces que ayudan (y el Compañero en el Acto III, donde no hay otra opción)")
	var estado := nuevo_estado()
	var v := EstadoJuego.VOCES_AYUDAN
	var c := EstadoJuego.COMPANERO
	var l := jugar(estado, [v, v, v, v, c, c])
	comprobar(l[0] == 5.0, "puzle 1 suma 5 (lucidez %s)" % l[0])
	comprobar(estado.acto == 3, "avanza de acto aunque siga a las voces")
	comprobar(l[3] == 60.0, "llega al piso 60 del Acto III")
	comprobar(l[5] == 100.0, "el celular la lleva a 100")
	comprobar(estado.tiene("final"), "también llega al final")
	comprobar(estado.indice_confianza() == -4, "índice de confianza = -4 (es %d)" % estado.indice_confianza())
	estado.free()


func _mezcla_con_voces_que_confunden() -> void:
	print("Voces que confunden: el puzle no se resuelve y cada intento cuenta")
	var estado := nuevo_estado()
	estado.empezar_acto(2)
	var antes: float = estado.lucidez
	var resuelto: bool = estado.resolver_puzle("platos", EstadoJuego.VOCES_CONFUNDEN)
	comprobar(not resuelto, "con las voces que confunden el puzle no se resuelve")
	comprobar(estado.lucidez == antes, "la lucidez no cambia (sigue en %s)" % estado.lucidez)
	estado.resolver_puzle("platos", EstadoJuego.VOCES_CONFUNDEN)
	estado.resolver_puzle("platos", EstadoJuego.COMPANERO)
	comprobar(estado.puzle_esta_resuelto("platos"), "después se puede resolver con otro camino")
	comprobar(estado.conteo_confianza[EstadoJuego.VOCES_CONFUNDEN] == 2, "los dos intentos con las voces que confunden se cuentan")
	comprobar(estado.indice_confianza() == -1, "índice = 1 - 2 = -1 (es %d)" % estado.indice_confianza())
	comprobar(estado.historial.size() == 3, "el historial guarda las tres decisiones")
	estado.resolver_puzle("platos", EstadoJuego.COMPANERO)
	comprobar(estado.conteo_confianza[EstadoJuego.COMPANERO] == 1, "un puzle ya resuelto no vuelve a contar")
	estado.free()


func _niebla() -> void:
	print("Niebla temporal")
	var estado := nuevo_estado()
	estado.resolver_puzle("puerta_codigo", EstadoJuego.COMPANERO)
	comprobar(not estado.niebla_activa(), "seguir al Compañero no nubla")
	estado.resolver_puzle("habitacion_cerrada", EstadoJuego.VOCES_AYUDAN)
	var guardada: float = estado.lucidez
	comprobar(estado.niebla_activa(), "seguir a las voces nubla el mundo")
	comprobar(estado.lucidez_visible() < guardada, "durante la niebla se ve menos lucidez (%s de %s)" % [estado.lucidez_visible(), guardada])
	estado._process(19.0)
	comprobar(estado.niebla_activa(), "a los 19 segundos sigue la niebla")
	estado._process(1.5)
	comprobar(not estado.niebla_activa(), "a los 20 segundos se despeja")
	comprobar(estado.lucidez == guardada and estado.lucidez_visible() == guardada, "la lucidez guardada no cambió")
	estado.free()


func _lucidez_nunca_baja() -> void:
	print("La lucidez nunca baja (todas las combinaciones de caminos en los actos I y II)")
	var caminos := EstadoJuego.CAMINOS
	var c := EstadoJuego.COMPANERO
	# un diccionario, porque las funciones anónimas copian las variables simples
	# y no podrían cambiarlas desde adentro
	var registro := {"nunca_bajo": true, "anterior": 0.0}
	var siempre_llego := true
	var combinaciones := 0
	for a in caminos:
		for b in caminos:
			for d in caminos:
				for e in caminos:
					var estado := nuevo_estado()
					registro.anterior = 0.0
					estado.lucidez_cambio.connect(func(valor):
						if valor < registro.anterior:
							registro.nunca_bajo = false
						registro.anterior = valor)
					# si la persona sigue a las voces que confunden, después lo resuelve con el Compañero
					for par in [["puerta_codigo", a], ["habitacion_cerrada", b], ["platos", d], ["cuadro", e]]:
						if not estado.resolver_puzle(par[0], par[1]):
							estado.resolver_puzle(par[0], c)
					estado.resolver_puzle("dos_capas", c)
					estado.resolver_puzle("celular", c)
					if not (estado.tiene("final") and estado.lucidez == 100.0):
						siempre_llego = false
					combinaciones += 1
					estado.free()
	comprobar(registro.nunca_bajo, "en las %d combinaciones la lucidez nunca bajó" % combinaciones)
	comprobar(siempre_llego, "todas las combinaciones llegan al final con lucidez 100")

	print("  (el ERROR que sigue es a propósito: se intenta volver al Acto II)")
	var estado := nuevo_estado()
	estado.empezar_acto(3)
	estado.empezar_acto(2)
	comprobar(estado.acto == 3 and estado.lucidez == 60.0, "no se puede volver a un acto anterior ni bajar la lucidez")
	estado.free()
