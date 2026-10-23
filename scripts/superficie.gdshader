shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Superficie donde aparece el Compañero (espejo, ventana o pantalla).
// Viene del superficie.gdshader de campo-de-pruebas, sin lo del charco.
// Sin el Compañero se ve como vidrio oscuro. Con el Compañero muestra la imagen
// de su mundo (un SubViewport) con un leve brillo.

uniform sampler2D imagen_companero : source_color, filter_linear;
uniform float presencia : hint_range(0.0, 1.0) = 0.0;   // 0 = no está, 1 = se ve
uniform vec4 color_vidrio : source_color = vec4(0.05, 0.07, 0.1, 1.0);
uniform float opacidad_vidrio : hint_range(0.0, 1.0) = 1.0;  // ventanas: algo transparentes

float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 companero = texture(imagen_companero, uv).rgb;

	// al aparecer y desaparecer la imagen "parpadea" con líneas, como una señal que falla
	float lineas = step(0.5, ruido(vec2(floor(uv.y * 60.0), floor(TIME * 24.0))));
	float p = presencia;
	if (p > 0.01 && p < 0.99) {
		p *= mix(0.2, 1.4, lineas);
	}
	p = clamp(p, 0.0, 1.0);

	// con el Compañero presente la imagen es pura emisión: así no la cambian las
	// luces del apartamento y se ve con sus colores reales
	ALBEDO = mix(color_vidrio.rgb, vec3(0.0), p);
	EMISSION = companero * p;
	METALLIC = mix(0.85, 0.0, p);
	ROUGHNESS = mix(0.06, 1.0, p);
	SPECULAR = mix(0.8, 0.0, p);
	ALPHA = mix(opacidad_vidrio, 1.0, p);
}
