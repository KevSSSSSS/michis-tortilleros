shader_type spatial;
// Ojo completo en una esfera: iris, pupila, brillos y párpado con pestaña.
uniform vec2 mirada = vec2(0.0);
uniform float cerrado : hint_range(0.0, 1.0) = 0.0;
uniform float radio = 0.1;
uniform vec3 iris_claro : source_color = vec3(0.72, 0.85, 0.35);
uniform vec3 iris_oscuro : source_color = vec3(0.16, 0.42, 0.22);
uniform vec3 piel : source_color = vec3(0.90, 0.48, 0.17);
uniform vec3 linea : source_color = vec3(0.16, 0.07, 0.05);

varying vec2 p;

void vertex() {
	p = VERTEX.xy / radio;
}

void fragment() {
	vec2 q = p - mirada;
	float r = length(q);
	vec3 color = mix(iris_claro, iris_oscuro, smoothstep(-0.7, 0.6, q.y));
	color = mix(color, linea, smoothstep(0.74, 0.82, r));
	color = mix(color, vec3(0.01), smoothstep(0.50, 0.45, length(q * vec2(1.12, 1.0))));
	vec3 brillo = vec3(smoothstep(0.23, 0.18, distance(p, vec2(-0.26, 0.36) + mirada * 0.4)));
	brillo += vec3(0.75 * smoothstep(0.12, 0.08, distance(p, vec2(0.28, -0.28) + mirada * 0.4)));
	// El párpado baja hasta quedar en un arco feliz "∩".
	float borde = mix(1.25, 0.02, cerrado) - p.x * p.x * mix(0.2, 0.75, cerrado);
	float abajo = mix(-1.3, 0.02, cerrado * cerrado) - p.x * p.x * mix(-0.2, 0.75, cerrado);
	float tapa = max(smoothstep(borde - 0.04, borde + 0.04, p.y), smoothstep(abajo + 0.04, abajo - 0.04, p.y));
	float pestana = smoothstep(0.20, 0.12, abs(p.y - borde)) * step(abs(p.x), 0.86);
	color = mix(color, piel, tapa);
	color = mix(color, linea, pestana * smoothstep(0.05, 0.3, cerrado));
	ALBEDO = color;
	ROUGHNESS = mix(0.12, 1.0, tapa);
	SPECULAR = mix(0.5, 0.0, tapa);
	EMISSION = brillo * (1.0 - tapa) * (1.0 - smoothstep(0.1, 0.3, cerrado) * pestana);
}
