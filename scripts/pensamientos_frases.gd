class_name PensamientosFrases
extends RefCounted

# Las frases de los pensamientos del personaje (tarea 1.3). Son susurros con la
# voz del propio personaje: miedo a molestar, autocrítica, postergación. No son
# alucinaciones ni culpan al personaje por vivir en soledad.
#
# Reglas: segunda persona, frases cortas y SIN género (nada de "solo/a",
# "cansado/a", "quieto/a"...).
#
# Tipos:
#   ambiente   suenan solas cada tanto, según el acto
#   ayudan     las voces que ayudan (un camino de los puzles)
#   confunden  las voces que confunden (un camino de los puzles del Acto II)
#   reaccion   las dice la historia en un momento puntual
#   coro       Acto III: suenan varias a la vez
#

# acto = 0 quiere decir "en cualquier acto".
#
# Si existe res://sonidos/pensamientos/<id>.ogg (o .wav), se usa esa grabación;
# si no, el juego genera un susurro provisional.

# ---- frases de la historia (LUCID_Historia_Soledad_v2) ----
const FRASES := {
	# Acto I
	"a1_no_es_momento": {"acto": 1, "tipo": "ambiente", "texto": "Todavía no es momento de salir."},
	"a1_manana_sales": {"acto": 1, "tipo": "ambiente", "texto": "Ya casi estás mejor. Mañana sales."},
	"a1_no_es_para_ti": {"acto": 1, "tipo": "reaccion", "texto": "No es para ti. Ya es tarde para contestar."},
	"a1_cumpleanos": {"acto": 1, "tipo": "ayudan", "texto": "Siempre usas la misma clave. Tu cumpleaños."},
	"a1_hazlo_tu": {"acto": 1, "tipo": "ayudan", "texto": "No necesitas a nadie. Hazlo tú."},
	# Acto II
	"a2_se_esta_cansando": {"acto": 2, "tipo": "ambiente", "texto": "¿Ves? Se está cansando. Todo el mundo se cansa."},
	"a2_otra_salida": {"acto": 2, "tipo": "ayudan", "texto": "No mires eso. Hay otra salida."},
	"a2_fue_ayer": {"acto": 2, "tipo": "confunden", "texto": "Fue solo ayer. Pon cero uno."},
	"a2_ni_eso": {"acto": 2, "tipo": "reaccion", "texto": "Ni eso te sale."},
	# puzle 4: las voces guían por el pasillo (BORRADOR, 19/11/2026: antes eran
	# líneas pintadas en el piso). "Por aquí..." y "Es por acá..." se repiten
	# mientras guían, desde el punto al que llevan.
	"a2_sigue_mi_voz": {"acto": 2, "tipo": "ayudan", "texto": "No hace falta salir de aquí. Sigue mi voz."},
	"a2_por_aqui": {"acto": 2, "tipo": "ayudan", "texto": "Por aquí..."},
	"a2_ven_conmigo": {"acto": 2, "tipo": "confunden", "texto": "No, por aquí. Ven conmigo."},
	"a2_es_por_aca": {"acto": 2, "tipo": "confunden", "texto": "Es por acá..."},
	"a2_puerta_de_al_lado": {"acto": 2, "tipo": "reaccion", "texto": "Es para la puerta de al lado. No es para ti."},
	"a2_no_abras": {"acto": 2, "tipo": "reaccion", "texto": "No abras. Te va a ver así. Se irá. Todo el mundo se va."},
	"a2_que_le_vas_a_decir": {"acto": 2, "tipo": "reaccion", "texto": "¿Y qué le vas a decir después de tanto tiempo?"},
	"a2_hiciste_bien": {"acto": 2, "tipo": "reaccion", "texto": "Mejor así. Hiciste bien en no contestar."},
	# Acto III
	"a3_abre_la_puerta": {"acto": 3, "tipo": "coro", "texto": "Abre la puerta."},
	"a3_no_te_muevas": {"acto": 3, "tipo": "coro", "texto": "No te muevas."},
	"a3_llama": {"acto": 3, "tipo": "coro", "texto": "Llama a alguien."},
	"a3_nadie_contesta": {"acto": 3, "tipo": "coro", "texto": "Nadie va a contestar."},
	"a3_por_aqui": {"acto": 3, "tipo": "coro", "texto": "Por aquí."},
	"a3_por_alla": {"acto": 3, "tipo": "coro", "texto": "No, por allá."},
	"a3_no_sirve": {"acto": 3, "tipo": "reaccion", "texto": "Esto no sirve de nada."},
	"a3_son_cuentas": {"acto": 3, "tipo": "reaccion", "texto": "No las abras. Son cuentas."},
	"a3_vas_a_molestar": {"acto": 3, "tipo": "reaccion", "texto": "No lo tomes, vas a molestar."},
	"a3_nadie_esta": {"acto": 3, "tipo": "reaccion", "texto": "¿Ves? No está aquí de verdad. Nadie está."},
	"a3_no_es_para_ti": {"acto": 3, "tipo": "reaccion", "texto": "Eso no es para ti."},
	# cualquier acto: cuando la persona sigue a las voces (párrafo "La lucidez")
	"aqui_estas_bien": {"acto": 0, "tipo": "reaccion", "texto": "¿Ves? Aquí estás bien."},

	# ---- frases de ambiente nuevas ----
	# Las redactó Claude a partir de los temas del plan (miedo a molestar, autocrítica,
	# postergación) y se aprobaron el 23 de octubre de 2026.
	# Acto I: todo parece tranquilo; postergar
	"b1_manana_si": {"acto": 1, "tipo": "ambiente", "texto": "Mañana. Mañana sí."},
	"b1_no_molestas": {"acto": 1, "tipo": "ambiente", "texto": "Aquí no molestas a nadie."},
	"b1_esperar": {"acto": 1, "tipo": "ambiente", "texto": "Mejor esperar un poco más."},
	"b1_responderas": {"acto": 1, "tipo": "ambiente", "texto": "Ya responderás cuando estés mejor."},
	"b1_quedarse": {"acto": 1, "tipo": "ambiente", "texto": "Hoy está bien no salir."},
	# Acto II: miedo a molestar y autocrítica
	"b2_cosas_importantes": {"acto": 2, "tipo": "ambiente", "texto": "Seguro tiene cosas más importantes que hacer."},
	"b2_explicar": {"acto": 2, "tipo": "ambiente", "texto": "Si escribes ahora, vas a tener que explicarlo todo."},
	"b2_por_que": {"acto": 2, "tipo": "ambiente", "texto": "Te va a preguntar por qué no contestaste."},
	"b2_acostumbraron": {"acto": 2, "tipo": "ambiente", "texto": "Ya se acostumbraron a que no estés."},
	"b2_nadie_puede_ver": {"acto": 2, "tipo": "ambiente", "texto": "Mira cómo está todo. Nadie puede ver esto."},
	# Acto III: urgentes y contradictorias
	"b3_tarde": {"acto": 3, "tipo": "ambiente", "texto": "Ya es demasiado tarde."},
	"b3_no_hagas_nada": {"acto": 3, "tipo": "ambiente", "texto": "No hagas nada."},
	"b3_vas_a_molestar": {"acto": 3, "tipo": "ambiente", "texto": "Vas a molestar."},
	"b3_nadie_va_a_venir": {"acto": 3, "tipo": "ambiente", "texto": "Nadie vino antes. Nadie va a venir."},
	"b3_apaga_todo": {"acto": 3, "tipo": "ambiente", "texto": "Apágalo. Apaga todo."},
}

# ---- BORRADOR: frases nuevas para revisar ----
# El juego NO usa las frases de aquí hasta que se aprueben y se pasen a FRASES.
const BORRADOR := {}


# Las frases de un acto y un tipo (incluye las de "cualquier acto").
static func de(acto: int, tipo: String) -> Array[String]:
	var ids: Array[String] = []
	for id in FRASES:
		var frase: Dictionary = FRASES[id]
		if frase.tipo == tipo and (frase.acto == acto or frase.acto == 0):
			ids.append(id)
	return ids
