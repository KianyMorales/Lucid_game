extends Node

# Los mensajes cortados del Acto II (tarea 3.2). Al Compañero se le corta la
# señal: cinco mensajes llegan al chat con una letra de menos. En orden, las
# letras que faltan forman CERCA, la contraseña del celular del Acto III
# ("Lee lo que no llegó."). Los pensamientos dicen que se está cansando.
#
# - Llegan solos desde que empieza el Acto II, aunque el chat esté cerrado: quedan
#   en el hilo y un aviso dice que hay un mensaje nuevo.
# - Solo llegan cuando la persona está libre (chat.gd: persona_libre): no mientras
#   arma el plano, escribe un código, lee una carta o suena un pensamiento. Si
#   tarda mucho en estar libre del todo (PACIENCIA), alcanza con que no esté
#   ocupada.
# - Cada vez que la persona avanza (resuelve un puzle o toma algo), el siguiente
#   se adelanta.
# - Si el Acto II termina antes, los que faltan llegan de a uno al empezar el
#   Acto III, más seguidos (no todos juntos).
# - El tiempo no corre en la pausa ni durante el recuerdo.

const MENSAJES := [   # de la historia, tal cual
	"Ya _asi llego",
	"Sigo aquí, _spérame",
	"Mi_a la ventana",
	"Te bus_o desde hace días",
	"_quí estoy",
]
const LETRAS := "CERCA"   # lo que no llegó
const PRIMERO_A_LOS := 30.0      # segundos desde que empieza el Acto II
const SEGUNDOS_ENTRE := 60.0
const SEGUNDOS_TRAS_AVANZAR := 6.0     # si la persona avanza, el siguiente llega enseguida
const SEGUNDOS_ENTRE_ACTO_3 := 8.0     # los que faltaban, al empezar el Acto III
const PACIENCIA := 20.0                # cuánto espera a que esté libre del todo
const AVISO := "Nuevo mensaje del Compañero"
const PENSAMIENTO := "a2_se_esta_cansando"

@export var chat: NodePath

var llegados := 0          # cuántos ya llegaron al chat
var _espera := PRIMERO_A_LOS


func _ready() -> void:
	add_to_group("mensajes_cortados")
	var estado := _estado()
	if estado:
		estado.acto_cambio.connect(_al_cambiar_de_acto)
		estado.puzle_resuelto.connect(func(_puzle, _camino): _al_avanzar())
		estado.objetos_cambio.connect(_al_avanzar)


func _process(delta: float) -> void:
	var estado := _estado()
	if estado == null or estado.acto < 2 or llegados >= MENSAJES.size() or _recuerdo_activo():
		return
	_espera -= delta
	if _espera > 0.0:
		return
	# ya toca (hace -_espera segundos): espera a que la persona esté libre; si tarda
	# mucho, alcanza con que no esté ocupada
	# con el chat abierto sí llega: espera en la fila del chat a que termine la
	# conversación (16/11/2026)
	if not get_node(chat).persona_libre(-_espera < PACIENCIA, false):
		return
	_espera = SEGUNDOS_ENTRE if estado.acto == 2 else SEGUNDOS_ENTRE_ACTO_3
	enviar_siguiente()


# La persona avanzó en el Acto II: el próximo mensaje no tarda.
func _al_avanzar() -> void:
	var estado := _estado()
	if estado and estado.acto == 2:
		_espera = minf(_espera, SEGUNDOS_TRAS_AVANZAR)


# Manda el próximo mensaje cortado al chat.
func enviar_siguiente(de_golpe := false) -> void:
	if llegados >= MENSAJES.size():
		return
	var numero := llegados
	llegados += 1
	get_node(chat).recibir_cortado(MENSAJES[numero], numero + 1, de_golpe)
	if not de_golpe:
		_avisar()
	if numero == 0:
		var pensamientos := get_tree().get_first_node_in_group("pensamientos")
		if pensamientos:
			pensamientos.decir(PENSAMIENTO)


# Al continuar una partida guardada: los que ya habían llegado vuelven al chat,
# sin aviso ni registro (no llegan de nuevo).
func restaurar(cuantos: int) -> void:
	llegados = clampi(cuantos, 0, MENSAJES.size())
	for numero in llegados:
		get_node(chat).poner_cortado(MENSAJES[numero], numero + 1)


# La letra que le falta a un mensaje (la que va en lugar de "_").
static func letra_que_falta(numero: int) -> String:
	return LETRAS[numero - 1]


func _al_cambiar_de_acto(numero: int) -> void:
	if numero == 2:
		_espera = PRIMERO_A_LOS
	elif numero >= 3 and llegados < MENSAJES.size():
		# los que faltaban llegan pronto, de a uno (cuando la persona esté libre)
		_espera = minf(_espera, SEGUNDOS_ENTRE_ACTO_3)


func _avisar() -> void:
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz and not get_node(chat).esta_abierto:
		interfaz.avisar(AVISO)


func _recuerdo_activo() -> bool:
	var recuerdo := get_tree().get_first_node_in_group("recuerdo")
	return recuerdo != null and recuerdo.activo


func _estado() -> Node:
	return get_node_or_null("/root/GameState")
