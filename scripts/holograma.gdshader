shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

// El material de holograma del Compañero (tarea 1.7). Va sobre su figura, dentro
// de su propio mundo (el SubViewport de companero.gd); las fallas (glitch) las
// agrega después el vidrio donde aparece (superficie.gdshader).
//
// - El contorno brilla más que el centro, como la luz de un holograma.
// - Unas líneas finas suben despacio.
// - El brillo "respira" lento (menos de una vez por segundo: no parpadea).
// - La estela de abajo se hace transparente hacia la punta.
// Sirve igual para la figura provisional y para el modelo con cara de la tarea 2.5.

uniform vec4 color_luz : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform float opacidad : hint_range(0.0, 1.0) = 0.6;   // en el centro de la figura
uniform float fuerza_borde : hint_range(0.0, 4.0) = 1.6;
uniform float lineas_por_metro = 40.0;
uniform float velocidad_lineas = 0.15;                  // metros por segundo
// la estela: desde qué altura empieza a borrarse y dónde ya no se ve (en metros del mundo)
uniform float estela_arriba = -0.3;
uniform float estela_abajo = -1.25;

varying float altura;

void vertex() {
	altura = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float lineas = 0.75 + 0.25 * step(0.5, fract((altura - TIME * velocidad_lineas) * lineas_por_metro));
	float respira = 0.92 + 0.08 * sin(TIME * 1.2);
	float estela = smoothstep(estela_abajo, estela_arriba, altura);

	ALBEDO = color_luz.rgb * (1.0 + borde * fuerza_borde * 0.5) * respira;
	ALPHA = clamp((opacidad + borde * (1.0 - opacidad)) * lineas * estela, 0.0, 1.0);
}
