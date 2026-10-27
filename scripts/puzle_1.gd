extends Node3D

# Puzle 1: la puerta con código (tarea 1.4). Separa el pasillo del recibidor.
#
# - Camino del Compañero: hay cuatro números pintados en distintos cuartos, cada
#   uno junto a un dibujo: sol en el dormitorio, luna en el baño, hoja en el
#   estudio y gota en el pasillo. El calendario detenido del estudio tiene esos
#   dibujos marcados en cuatro días; el orden de los días da el orden de los
#   números: 3158. En cada cuarto, el Compañero mira hacia donde está el número,
#   sin señalarlo.
# - Camino de las voces que ayudan: la primera vez que se usa el teclado suena
#   "Siempre usas la misma clave. Tu cumpleaños." La fecha está en la pulsera
#   (tecla Q): 20/06, o sea 2006.
# - La puerta acepta las dos claves; la que se usó dice qué camino siguió.
#
# Las posiciones van en metros sobre el plano, como en blender_apartamento.py.

const Dibujo := preload("res://scripts/dibujo.gd")

const PUZLE := "puerta_codigo"
const CODIGO_COMPANERO := "3158"
const CODIGO_VOCES := "2006"
const SEGUNDOS_ANTES_DE_LA_VOZ := 1.5
const CENTRO := Vector2(7.0, 6.0)

# los números pintados en las paredes: dibujo, número, x, y, hacia dónde mira la pared
const NUMEROS := [
	[Dibujo.Forma.SOL, "3", 12.5, 11.93, "S"],    # dormitorio, pared norte
	[Dibujo.Forma.LUNA, "8", 4.5, 5.07, "N"],     # baño, pared sur
	[Dibujo.Forma.HOJA, "1", 0.07, 9.5, "E"],     # estudio, pared oeste
	[Dibujo.Forma.GOTA, "5", 6.07, 11.5, "E"],    # pasillo, al fondo
]
# el calendario detenido del estudio: un mes de hace semanas, con cuatro días marcados
const CALENDARIO := {
	"x": 4.8, "y": 11.93, "mira": "S", "mes": "SEPTIEMBRE",
	"primer_dia": 1,   # columna del día 1 (0 = lunes): septiembre de 2026 empieza en martes
	"dias": 30,
	"marcas": {4: Dibujo.Forma.SOL, 11: Dibujo.Forma.HOJA, 19: Dibujo.Forma.GOTA, 26: Dibujo.Forma.LUNA},
}
const TECLADO := {"x": 6.07, "y": 5.35, "alto": 1.35, "mira": "E"}
# hacia dónde mira el Compañero en cada superficie mientras el puzle no está resuelto
# (derecha o izquierda de la imagen, hacia el número de ese cuarto)
const GESTOS := {
	"ventana_dormitorio": "mirar_izquierda",
	"espejo_bano": "mirar_izquierda",
	"ventana_estudio_norte": "mirar_derecha",
	"ventana_estudio_oeste": "mirar_izquierda",
	"espejo_pasillo": "mirar_derecha",
}

@export var puerta: NodePath
@export var companero: NodePath
@export var superficies: NodePath

var teclado: StaticBody3D
var _voz_dicha := false


func _ready() -> void:
	for dato in NUMEROS:
		_pintar_numero(dato[0], dato[1], dato[2], dato[3], dato[4])
	_colgar_calendario()
	teclado = StaticBody3D.new()
	teclado.name = "teclado"
	teclado.set_script(load("res://scripts/teclado.gd"))
	teclado.transform = _en_pared(TECLADO.x, TECLADO.y, TECLADO.alto, TECLADO.mira)
	add_child(teclado)
	teclado.codigo_probado.connect(_al_probar)
	teclado.abierto.connect(_al_abrir_teclado)
	for nombre in GESTOS:
		_companero().poner_gesto.call_deferred(_superficie(nombre), GESTOS[nombre])
	add_to_group("restaurable")


# Al continuar una partida guardada (guardado.gd): si ya estaba resuelto, el
# teclado ya no se usa y el Compañero no mira los números. La puerta la pone el guardado.
func restaurar() -> void:
	if not esta_resuelto():
		return
	teclado.texto_pista = ""
	for nombre in GESTOS:
		_companero().quitar_gesto(_superficie(nombre))


# El código que se lee juntando el calendario y las paredes (lo usa la prueba).
static func codigo_del_calendario() -> String:
	var numero_de := {}
	for dato in NUMEROS:
		numero_de[dato[0]] = dato[1]
	var dias: Array = CALENDARIO.marcas.keys()
	dias.sort()
	return "".join(dias.map(func(dia): return numero_de[CALENDARIO.marcas[dia]]))


func esta_resuelto() -> bool:
	return _estado().puzle_esta_resuelto(PUZLE)


func _al_abrir_teclado() -> void:
	if _voz_dicha or esta_resuelto():
		return
	_voz_dicha = true
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_LA_VOZ).timeout
	var pensamientos := get_tree().get_first_node_in_group("pensamientos")
	if pensamientos and not esta_resuelto():
		pensamientos.decir("a1_cumpleanos")


func _al_probar(codigo: String) -> void:
	var camino := ""
	if codigo == CODIGO_COMPANERO:
		camino = _estado().COMPANERO
	elif codigo == CODIGO_VOCES:
		camino = _estado().VOCES_AYUDAN
	_registrar("codigo_probado", {"puzle": PUZLE, "correcto": camino != ""})
	if camino == "":
		teclado.rechazar()
		return
	teclado.cerrar()
	if esta_resuelto():
		return
	_estado().resolver_puzle(PUZLE, camino)
	teclado.texto_pista = ""
	get_node(puerta).desbloquear(true)
	for nombre in GESTOS:
		_companero().quitar_gesto(_superficie(nombre))
	if camino == _estado().VOCES_AYUDAN:
		await get_tree().create_timer(1.0).timeout
		var pensamientos := get_tree().get_first_node_in_group("pensamientos")
		if pensamientos:
			pensamientos.decir("aqui_estas_bien")


# ------------------------------------------------------------------
# lo que se ve: números, dibujos y calendario
# ------------------------------------------------------------------

func _pintar_numero(forma: int, numero: String, x: float, y: float, mira: String) -> void:
	var lugar := Node3D.new()
	lugar.transform = _en_pared(x, y, 0.0, mira)
	add_child(lugar)
	var dibujo := Node3D.new()
	dibujo.set_script(Dibujo)
	dibujo.forma = forma
	dibujo.tamano = 0.3
	dibujo.position = Vector3(0, 2.0, 0)
	lugar.add_child(dibujo)
	var texto := Label3D.new()
	texto.text = numero
	texto.font_size = 180
	texto.pixel_size = 0.002
	texto.modulate = Color(0.22, 0.27, 0.36)
	texto.outline_size = 0
	texto.position = Vector3(0, 1.5, 0.003)
	lugar.add_child(texto)


func _colgar_calendario() -> void:
	var lugar := Node3D.new()
	lugar.name = "calendario"
	lugar.transform = _en_pared(CALENDARIO.x, CALENDARIO.y, 1.5, CALENDARIO.mira)
	add_child(lugar)
	var papel := MeshInstance3D.new()
	papel.mesh = BoxMesh.new()
	papel.mesh.size = Vector3(0.62, 0.78, 0.01)
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.95, 0.94, 0.9)
	papel.mesh.material = blanco
	lugar.add_child(papel)
	var tinta := Color(0.15, 0.15, 0.18)
	_texto(lugar, CALENDARIO.mes, Vector2(0, 0.32), 40, tinta)
	var letras := ["L", "M", "M", "J", "V", "S", "D"]
	for columna in 7:
		_texto(lugar, letras[columna], _celda(columna, -1) + Vector2(0, 0.02), 24, tinta)
	for dia in range(1, CALENDARIO.dias + 1):
		var indice: int = CALENDARIO.primer_dia + dia - 1
		var celda := _celda(indice % 7, floori(indice / 7.0))
		_texto(lugar, str(dia), celda + Vector2(0, 0.02), 24, tinta)
		if CALENDARIO.marcas.has(dia):
			var marca := Node3D.new()
			marca.set_script(Dibujo)
			marca.forma = CALENDARIO.marcas[dia]
			marca.tamano = 0.05
			marca.color = Color(0.65, 0.12, 0.12)
			marca.color_fondo = blanco.albedo_color
			marca.position = Vector3(celda.x, celda.y - 0.035, 0.007)
			lugar.add_child(marca)


func _celda(columna: int, fila: int) -> Vector2:
	return Vector2(-0.24 + columna * 0.08, 0.18 - (fila + 1) * 0.105)


func _texto(padre: Node3D, texto: String, en: Vector2, tamano: int, color: Color) -> void:
	var etiqueta := Label3D.new()
	etiqueta.text = texto
	etiqueta.font_size = tamano
	etiqueta.pixel_size = 0.0012
	etiqueta.modulate = color
	etiqueta.outline_size = 0
	etiqueta.position = Vector3(en.x, en.y, 0.006)
	padre.add_child(etiqueta)


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

# Un lugar en una pared: x, y en el plano, a cierta altura, mirando hacia N, S, E u O.
static func _en_pared(x: float, y: float, alto: float, mira: String) -> Transform3D:
	var grados: float = {"S": 0.0, "N": 180.0, "E": 90.0, "O": -90.0}[mira]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(grados)), Vector3(x - CENTRO.x, alto, CENTRO.y - y))


func _estado() -> Node:
	return get_node("/root/GameState")


func _companero() -> Node:
	return get_node(companero)


func _superficie(nombre: String) -> Node3D:
	return get_node(superficies).get_node(nombre)


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)
