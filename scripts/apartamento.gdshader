shader_type spatial;

// Paredes, piso y techo del apartamento (tarea 1.9): el hospital blanco con la
// "capa real" debajo, el apartamento con semanas de abandono encima.
// Cuánto se ve la capa real lo decide la variable global "capa_real" (0 a 1,
// ver capa_real.gd). Con 0 se ve exactamente el color de siempre.
//
// - Paredes: manchas de humedad que suben desde el piso, y papel tapiz con
//   flores que se asoma donde la pintura blanca se descascara.
// - Piso: polvo.
// - Techo: manchas de humedad.
// Todo se dibuja con código (ruido) mientras no haya texturas de un artista.

global uniform float capa_real;

uniform int tipo = 0;   // 0 = pared, 1 = piso, 2 = techo
uniform vec4 color_base : source_color = vec4(0.72, 0.72, 0.7, 1.0);
uniform float alto_piso = 3.0;   // metros entre un piso y el otro

const vec3 COLOR_HUMEDAD = vec3(0.55, 0.47, 0.33);
const vec3 COLOR_POLVO = vec3(0.47, 0.44, 0.39);
const vec3 COLOR_PAPEL = vec3(0.63, 0.56, 0.42);
const vec3 COLOR_FLOR = vec3(0.56, 0.32, 0.3);

varying vec3 pos_mundo;
varying vec3 normal_mundo;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// ruido suave: valores al azar en una grilla, mezclados entre sí
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), u.x),
			mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), u.x), u.y);
}

// varias capas de ruido, de manchas grandes a detalles chicos (0 a 1)
float manchas(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.1 + 7.3) * 0.3 + ruido(p * 4.3 + 1.7) * 0.15;
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 color = color_base.rgb;
	float capa = clamp(capa_real, 0.0, 1.0);

	if (tipo == 0) {
		// a lo largo de la pared (las paredes van de norte a sur o de este a oeste)
		float u = abs(normal_mundo.x) > 0.5 ? pos_mundo.z : pos_mundo.x;
		float altura = mod(pos_mundo.y + 0.001, alto_piso);

		// el papel tapiz: rayas suaves y flores, donde la pintura se descascara
		float pintura = manchas(vec2(u * 0.7 + 13.0, pos_mundo.y * 0.7));
		float descascarado = smoothstep(1.0 - capa * 0.65, 1.0 - capa * 0.65 + 0.04, pintura);
		vec3 papel = COLOR_PAPEL * (0.94 + 0.06 * step(0.5, fract(u * 6.0)));
		vec2 celda = fract(vec2(u * 5.0, pos_mundo.y * 5.0) + vec2(0.0, 0.5 * step(0.5, fract(u * 2.5))));
		papel = mix(papel, COLOR_FLOR, step(length(celda - 0.5), 0.14));
		color = mix(color, papel, descascarado);

		// la humedad sube desde el piso, con bordes irregulares y más oscuros
		float h = manchas(vec2(u * 1.2, pos_mundo.y * 0.8));
		float zona = smoothstep(1.6, 0.0, altura + (h - 0.5) * 1.2);
		float humedad = clamp(zona * (0.5 + h), 0.0, 1.0);
		float mancha = smoothstep(1.0 - capa * 1.2, 1.15 - capa * 1.2, humedad);
		float borde = mancha * (1.0 - mancha) * 4.0;
		color = mix(color, COLOR_HUMEDAD, mancha * 0.6);
		color *= 1.0 - borde * 0.12;

		// un poco de polvo y grisura en todo
		color = mix(color, color * 0.85 + 0.04, capa * 0.5 * manchas(pos_mundo.xy * 0.5 + pos_mundo.zy * 0.5));
	} else if (tipo == 1) {
		// el polvo del piso, más espeso en unos lugares que en otros
		float polvo = manchas(pos_mundo.xz * 1.5);
		color = mix(color, COLOR_POLVO, capa * (0.35 + 0.55 * polvo));
	} else {
		// manchas de humedad en el techo
		float h = manchas(pos_mundo.xz * 0.6 + 4.0);
		float mancha = smoothstep(1.0 - capa * 0.8, 1.1 - capa * 0.8, h);
		color = mix(color, COLOR_HUMEDAD, mancha * 0.55);
	}

	ALBEDO = color;
	ROUGHNESS = 0.9;
}
