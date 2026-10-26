shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

// El material de holograma del Compañero (tarea 1.7). Va sobre su figura, dentro
// de su propio mundo (el SubViewport de companero.gd); las fallas (glitch) las
// agrega después el vidrio donde aparece (superficie.gdshader).
//
// - Usa los colores pintados en el modelo (piel, pelo, camiseta...), con un poco
//   de tinte celeste de holograma. Sin colores en el modelo, se ve todo celeste.
// - El contorno brilla celeste, como la luz de un holograma.
// - Unas líneas finas suben despacio.
// - El brillo "respira" lento (menos de una vez por segundo: no parpadea).
// - Una sombra suave (como una luz de arriba y de frente) le da volumen a la cara.
// - La estela de abajo se hace transparente hacia la punta.

uniform vec4 color_luz : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform float tinte : hint_range(0.0, 1.0) = 0.3;        // cuánto celeste se mezcla con los colores
uniform float opacidad : hint_range(0.0, 1.0) = 0.97;    // en el centro de la figura
uniform float fuerza_borde : hint_range(0.0, 4.0) = 0.9;
uniform float lineas_por_metro = 60.0;
uniform float velocidad_lineas = 0.15;                  // metros por segundo
uniform float sombreado : hint_range(0.0, 1.0) = 0.45;
// la estela: desde qué altura empieza a borrarse y dónde ya no se ve (en metros del mundo)
uniform float estela_arriba = -0.3;
uniform float estela_abajo = -1.25;

varying float altura;

void vertex() {
	altura = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float lineas = 0.92 + 0.08 * step(0.5, fract((altura - TIME * velocidad_lineas) * lineas_por_metro));
	float respira = 0.94 + 0.06 * sin(TIME * 1.2);
	float estela = smoothstep(estela_abajo, estela_arriba, altura);

	float luz = clamp(dot(NORMAL, normalize(vec3(-0.45, 0.5, 0.75))), 0.0, 1.0);
	float sombra = mix(1.0, 0.45 + 0.7 * luz, sombreado);
	vec3 base = COLOR.rgb * mix(vec3(1.0), color_luz.rgb, tinte);   // tiñe sin aclarar lo oscuro
	ALBEDO = (base * sombra + color_luz.rgb * borde * fuerza_borde * 0.5) * respira * lineas;
	ALPHA = clamp((opacidad + borde * (1.0 - opacidad)) * estela, 0.0, 1.0);
}
