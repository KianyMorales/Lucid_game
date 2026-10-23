class_name RecursosAyuda
extends RefCounted

# Líneas de ayuda que muestra el juego: en la pausa segura (tarea 1.8) y en la
# pantalla final (tarea 4.4). Están en un solo lugar para que, si un número
# cambia, se corrija una sola vez.
#
# Verificadas el 23 de octubre de 2026. Hay que volver a verificarlas antes de
# la prueba piloto. El 800-800-1010 que aparecía en la historia NO se pudo
# confirmar como línea de la CCSS, y por eso no está aquí.

const VERIFICADAS := "2026-10-23"

const LINEAS := [
	{
		"nombre": "Emergencias",
		"numero": "9-1-1",
		"detalle": "Si estás en crisis o en peligro. Es gratis y atiende a cualquier hora.",
	},
	{
		"nombre": "Línea Aquí Estoy",
		"numero": "800-2737869 (800-AQESTOY)",
		"detalle": "Apoyo emocional gratuito del Colegio de Profesionales en Psicología de Costa Rica. "
				+ "Lunes a viernes de 2:00 p.m. a 10:00 p.m. y sábados de 9:00 a.m. a 4:00 p.m.",
		"fuente": "https://aquiestoy.cr/",
	},
]
