shader_type spatial;
// Tortilla flexible: la orilla sube o baja según "flexion".
render_mode diffuse_lambert_wrap, specular_disabled;

instance uniform float flexion = 0.0;
instance uniform float semilla = 0.0;
// Color del maíz: 1 es amarillo; otras zonas usan maíz azul o chile rojo.
instance uniform vec3 tinte = vec3(1.0);
varying vec3 local;

void vertex() {
	local = VERTEX;
	float r = length(VERTEX.xz) / 0.34;
	float a = atan(VERTEX.z, VERTEX.x);
	VERTEX.xz *= 1.0 + 0.02 * sin(a * 3.0 + semilla) + 0.012 * sin(a * 7.0 + semilla * 2.0);
	VERTEX.y += r * r * (flexion * (0.75 + 0.25 * cos(2.0 * a + semilla)) + 0.006 * sin(a * 4.0 + semilla));
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + semilla) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = local.xz;
	// Manchas de comal: pocas, irregulares y con orilla difusa.
	float n = ruido(p * 13.0) * 0.75 + ruido(p * 34.0) * 0.25;
	float t = smoothstep(0.62, 0.80, n);
	vec3 base = mix(vec3(0.93, 0.70, 0.30), vec3(0.85, 0.55, 0.20), smoothstep(0.27, 0.345, length(p)) * 0.5);
	ALBEDO = mix(base * tinte, vec3(0.42, 0.18, 0.05), t * 0.7);
	ROUGHNESS = 1.0;
}
