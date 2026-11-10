extends SceneTree

# Prueba automática de los textos del juego: que ninguno le dé género al personaje
# ni al Compañero (regla del proyecto: los textos del juego no tienen género).
# Lee los textos entre comillas de scripts/ y escenas/ y busca:
#   - «él», «ella», «ellos», «ellas»;
#   - «sola», «solos», «solas» (no «solo», que casi siempre es «solamente»);
#   - una frase que describe a alguien («estás», «eres», «te sientes»…) seguida de
#     una palabra que termina en -o o -a, como «estás cansado».
# Si un texto nuevo da un falso aviso, la palabra va en PALABRAS_SIN_GENERO.
#   godot --headless --path . --script res://herramientas/prueba_textos.gd

const CARPETAS := ["res://scripts", "res://escenas"]
const PRONOMBRES := "(?<!\\p{L})([ÉéEe]l(?:la|los|las)?|sola|solas|solos)(?!\\p{L})"
const DESCRIBE := "(?<!\\p{L})(?i:estás|estas|eres|estoy|soy|te sientes|me siento|sentirte|te ves|te quedaste|me quedé|vas a estar|sigues)" \
		+ "\\s+(?:(?i:muy|tan|más|un poco|demasiado|bien|mal|tan)\\s+)?(\\p{L}+(?:o|a|os|as))(?!\\p{L})"
# palabras que terminan en -o o -a pero no tienen género
const PALABRAS_SIN_GENERO := ["cerca", "nada", "afuera", "fuera", "ahora", "arriba", "abajo", "adentro", "dentro",
		"aquí", "acá"]

var fallas := 0
var total := 0
var _pronombres := RegEx.create_from_string(PRONOMBRES)
var _describe := RegEx.create_from_string(DESCRIBE)
var _comillas := RegEx.create_from_string("\"((?:[^\"\\\\\\n]|\\\\.)*)\"")


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	print("La prueba sabe reconocer el género")
	comprobar(_problema("Estás cansado.") != "", "avisa en «Estás cansado.»")
	comprobar(_problema("¿Te sientes sola?") != "", "avisa en «¿Te sientes sola?»")
	comprobar(_problema("Ella te espera.") != "", "avisa en «Ella te espera.»")
	comprobar(_problema("Él no vuelve.") != "", "avisa en «Él no vuelve.»")
	comprobar(_problema("Está cerrada con llave.") == "", "no avisa en «Está cerrada con llave.» (es la puerta)")
	comprobar(_problema("¿Me escuchaste? Estoy cerca.") == "", "no avisa en «Estoy cerca.»")
	comprobar(_problema("Fue solo ayer. El calendario del estudio.") == "", "no avisa en «solo» ni en el artículo «el»")
	comprobar(_problema("Estás siguiendo la línea. Una sola palabra.") == "", "no avisa en «estás siguiendo» ni en «una sola palabra»")
	comprobar(_problema("Estás sola. Una sola vez.") != "", "pero sí en «Estás sola»")

	print("Los textos del juego")
	var textos := 0
	var con_genero: Array[String] = []
	for carpeta in CARPETAS:
		for archivo in DirAccess.get_files_at(carpeta):
			if not (archivo.ends_with(".gd") or archivo.ends_with(".tscn")):
				continue
			var ruta: String = carpeta + "/" + archivo
			var lineas := FileAccess.get_file_as_string(ruta).split("\n")
			for n in lineas.size():
				var linea: String = lineas[n]
				if linea.strip_edges().begins_with("#"):
					continue   # los comentarios no los ve nadie
				for coincide in _comillas.search_all(linea):
					var texto := coincide.get_string(1)
					if texto.length() < 3 or texto.begins_with("res://") or texto.begins_with("user://"):
						continue
					textos += 1
					var problema := _problema(texto)
					if problema != "":
						con_genero.append("%s:%d «%s» (%s)" % [archivo, n + 1, texto, problema])
	comprobar(textos > 300, "se leyeron %d textos" % textos)
	for falla in con_genero:
		print("        ", falla)
	comprobar(con_genero.is_empty(), "ningún texto le da género al personaje ni al Compañero (%d con género)" % con_genero.size())
	_terminar()


# Devuelve la palabra con género que encontró, o "" si el texto no tiene.
func _problema(texto: String) -> String:
	for pronombre in _pronombres.search_all(texto):
		var palabra := pronombre.get_string(1)
		if palabra == "el" or palabra == "El":
			continue   # el artículo
		var antes := texto.substr(0, pronombre.get_start(1)).to_lower()
		if palabra.begins_with("sol") and (antes.ends_with("una ") or antes.ends_with("un ")):
			continue   # «una sola palabra»: es «única», habla de la cosa
		return palabra
	for describe in _describe.search_all(texto):
		var palabra := describe.get_string(1).to_lower()
		if PALABRAS_SIN_GENERO.has(palabra) or palabra.ends_with("ndo"):
			continue   # «estás siguiendo»: los verbos en -ando/-iendo no tienen género
		return palabra
	return ""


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
