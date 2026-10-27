extends Node

# Los mensajes cortados del Acto II (tarea 3.2). Al Compañero se le corta la
# señal: cinco mensajes llegan al chat con una letra de menos. En orden, las
# letras que faltan forman CERCA, la contraseña del celular del Acto III
# ("Lee lo que no llegó."). Los pensamientos dicen que se está cansando.
#
# - Llegan solos durante el Acto II, uno cada SEGUNDOS_ENTRE, aunque el chat esté
#   cerrado: quedan en el hilo y un aviso dice que hay un mensaje nuevo.
# - Si el Acto II termina antes, los que faltan llegan juntos al empezar el Acto III.
# - El tiempo no corre en la pausa ni durante el recuerdo.

const MENSAJES := [   # de la historia, tal cual
	"Ya _asi llego",
	"Sigo aquí, _spérame",
	"Mi_a la ventana",
	"Te bus_o desde hace días",
	"_quí estoy",
]
const LETRAS := "CERCA"   # lo que no llegó
const PRIMERO_A_LOS := 40.0      # segundos desde que empieza el Acto II
const SEGUNDOS_ENTRE := 90.0
const AVISO := "Nuevo mensaje del Compañero"
const PENSAMIENTO := "a2_se_esta_cansando"
const SEGUNDOS_ANTES_DEL_AVISO := 4.0   # cuando llegan los que faltaban, al empezar el Acto III

@export var chat: NodePath

var llegados := 0          # cuántos ya llegaron al chat
var _espera := PRIMERO_A_LOS


func _ready() -> void:
	add_to_group("mensajes_cortados")
	var estado := _estado()
	if estado:
		estado.acto_cambio.connect(_al_cambiar_de_acto)


func _process(delta: float) -> void:
	var estado := _estado()
	if estado == null or estado.acto != 2 or llegados >= MENSAJES.size() or _recuerdo_activo():
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = SEGUNDOS_ENTRE
		enviar_siguiente()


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
	elif numero >= 3:
		if llegados >= MENSAJES.size():
			return
		while llegados < MENSAJES.size():
			enviar_siguiente(true)
		# el aviso espera un poco: así no tapa lo que pasó justo antes (por ejemplo, la llave del puzle 4)
		get_tree().create_timer(SEGUNDOS_ANTES_DEL_AVISO).timeout.connect(_avisar)


func _avisar() -> void:
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz and not get_node(chat).esta_abierto:
		interfaz.avisar(AVISO)


func _recuerdo_activo() -> bool:
	var recuerdo := get_tree().get_first_node_in_group("recuerdo")
	return recuerdo != null and recuerdo.activo


func _estado() -> Node:
	return get_node_or_null("/root/GameState")
