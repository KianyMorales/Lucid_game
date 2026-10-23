shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Superficie reflectante (espejo, ventana o charco).
// Sin Eco se ve como vidrio / agua oscura que refleja el cielo.
// Con Eco muestra la imagen de su mundo (un SubViewport) con un leve brillo.

uniform sampler2D imagen_eco : source_color, filter_linear;
uniform float presencia : hint_range(0.0, 1.0) = 0.0;   // 0 = Eco no esta, 1 = Eco visible
uniform vec4 color_vidrio : source_color = vec4(0.05, 0.07, 0.1, 1.0);
uniform float opacidad_vidrio : hint_range(0.0, 1.0) = 1.0;  // ventanas: algo transparentes
uniform bool circular = false;      // charcos: forma redonda
uniform bool voltear = false;       // charcos: la imagen se ve invertida, como un reflejo en el agua
uniform float ondas : hint_range(0.0, 1.0) = 0.0;  // charcos: el agua tiembla un poco

float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	// forma irregular del charco
	if (circular) {
		vec2 c = uv - 0.5;
		float ang = atan(c.y, c.x);
		float borde = 0.47 + 0.03 * sin(ang * 5.0) + 0.02 * sin(ang * 9.0 + 1.3);
		if (length(c) > borde) {
			discard;
		}
	}
	if (ondas > 0.0) {
		uv.x += sin(uv.y * 40.0 + TIME * 2.0) * 0.004 * ondas;
		uv.y += sin(uv.x * 35.0 + TIME * 1.7) * 0.004 * ondas;
	}
	vec2 uv_eco = voltear ? vec2(uv.x, 1.0 - uv.y) : uv;
	vec3 eco = texture(imagen_eco, uv_eco).rgb;

	// al aparecer/desaparecer la imagen "parpadea" con lineas, como una señal que falla
	float lineas = step(0.5, ruido(vec2(floor(uv.y * 60.0), floor(TIME * 24.0))));
	float p = presencia;
	if (p > 0.01 && p < 0.99) {
		p *= mix(0.2, 1.4, lineas);
	}
	p = clamp(p, 0.0, 1.0);

	// con Eco presente la imagen es pura emision: sin luces de la casa ni brillos encima,
	// asi se ve con sus colores reales
	ALBEDO = mix(color_vidrio.rgb, vec3(0.0), p);
	EMISSION = eco * p;
	METALLIC = mix(0.85, 0.0, p);
	ROUGHNESS = mix(0.06, 1.0, p);
	SPECULAR = mix(0.8, 0.0, p);
	ALPHA = mix(opacidad_vidrio, 1.0, p);
}
