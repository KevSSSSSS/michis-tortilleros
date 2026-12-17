shader_type spatial;
// Piso de tablas de madera, por posición en el mundo: cada fila corre desfasada.

uniform float ancho = 0.16;
uniform float largo = 1.3;
uniform vec3 color_a : source_color = vec3(0.64, 0.45, 0.29);
uniform vec3 color_b : source_color = vec3(0.52, 0.35, 0.21);
uniform vec3 junta : source_color = vec3(0.28, 0.18, 0.11);

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5);
}

void fragment() {
	vec2 p = mundo.xz;
	float fila = floor(p.y / ancho);
	float corrida = p.x / largo + azar(vec2(fila, 1.0));
	float tono = azar(vec2(fila, floor(corrida)));
	vec2 dentro = vec2(fract(corrida) * largo, fract(p.y / ancho) * ancho);
	float veta = sin((p.x * 3.0 + sin(p.x * 1.7 + fila) * 0.6) * 7.0 + tono * 20.0) * 0.5 + 0.5;
	vec3 color = mix(color_a, color_b, tono * 0.7 + veta * 0.3);
	float borde = min(min(dentro.x, largo - dentro.x), min(dentro.y, ancho - dentro.y));
	float suave = max(fwidth(p.x) + fwidth(p.y), 0.002);
	ALBEDO = mix(junta, color, smoothstep(0.0, 0.006 + suave, borde));
	ROUGHNESS = 0.72 - veta * 0.1;
}
