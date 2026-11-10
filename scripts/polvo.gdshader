shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

// Polvo sobre los muebles y objetos (tarea 3.1). Va como "material_overlay"
// encima de su material de siempre (ver capa_real.gd): solo se dibuja en las caras
// que miran hacia arriba, en manchas, y crece con la variable global "capa_real".
// Con 0 (Acto I) no se ve nada.

global uniform float capa_real;

uniform vec4 color_polvo : source_color = vec4(0.6, 0.57, 0.52, 1.0);

varying vec3 pos_mundo;
varying vec3 normal_mundo;

// sin "sin(...) * 43758": en algunas tarjetas (la Intel UHD 770) esa fórmula da
// números un poco distintos a cada lado del borde de una celda y las manchas salen
// cortadas en rectángulos. Esta (de Dave Hoskins) no amplifica esos errores.
float azar(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), u.x),
			mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float hacia_arriba = smoothstep(0.35, 0.85, normal_mundo.y);
	float manchas = 0.55 + 0.45 * ruido(pos_mundo.xz * 9.0) + 0.15 * azar(floor(pos_mundo.xz * 200.0));
	ALBEDO = color_polvo.rgb;
	ROUGHNESS = 1.0;
	ALPHA = clamp(capa_real * 1.4 * hacia_arriba * manchas, 0.0, 0.8);
}
