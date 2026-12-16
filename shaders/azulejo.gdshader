shader_type spatial;
// Azulejo por posición en el mundo: liso (piso de barro) o con flor de talavera.
uniform float lado = 0.2;
uniform vec3 fondo : source_color = vec3(0.97, 0.94, 0.86);
uniform vec3 dibujo : source_color = vec3(0.12, 0.32, 0.66);
uniform vec3 acento : source_color = vec3(0.93, 0.62, 0.12);
uniform vec3 junta : source_color = vec3(0.78, 0.72, 0.62);
uniform float flor = 1.0;
uniform float brillo = 0.35;

varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = abs(normal_mundo);
	vec2 p = a.y > 0.5 ? mundo.xz : (a.x > 0.5 ? mundo.zy : mundo.xy);
	p /= lado;
	vec2 celda = floor(p);
	vec2 c = fract(p) - 0.5;
	float tono = fract(sin(dot(celda, vec2(12.99, 78.23))) * 43758.5);
	float r = length(c);
	float ang = atan(c.y, c.x);
	float suave = max(fwidth(p.x) + fwidth(p.y), 0.01);
	float petalo = 0.25 + 0.11 * cos(ang * 8.0);
	float d = smoothstep(suave, -suave, r - petalo) * smoothstep(-suave, suave, r - 0.12);
	// Cuartos de círculo en las esquinas, que se unen entre azulejos.
	float esquina = length(abs(c) - 0.5);
	d = max(d, smoothstep(suave, -suave, abs(esquina - 0.17) - 0.035));
	float centro = smoothstep(suave, -suave, r - 0.08) + smoothstep(suave, -suave, esquina - 0.08);
	vec3 color = fondo * mix(0.90, 1.06, tono);
	color = mix(color, dibujo, d * flor);
	color = mix(color, acento, clamp(centro, 0.0, 1.0) * flor);
	float orilla = max(abs(c.x), abs(c.y));
	float j = smoothstep(0.48 - suave, 0.48 + suave, orilla);
	ALBEDO = mix(color, junta, j);
	ROUGHNESS = mix(brillo, 1.0, j);
	SPECULAR = 0.4;
}
