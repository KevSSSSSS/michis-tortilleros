shader_type spatial;
// Miles de tortillas en un MultiMesh: cada una con su tono y sus manchas.
render_mode diffuse_lambert_wrap, specular_disabled;

uniform vec3 tinte = vec3(1.0);
varying vec3 local;
varying flat float semilla;

void vertex() {
	local = VERTEX;
	semilla = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5);
	float a = atan(VERTEX.z, VERTEX.x);
	VERTEX.xz *= 1.0 + 0.04 * sin(a * 3.0 + semilla * 40.0);
}

void fragment() {
	vec2 p = local.xz * 34.0 + semilla * 90.0;
	float n = sin(p.x) * sin(p.y * 1.3 + 1.0) + 0.5 * sin(p.x * 2.3 + p.y * 1.7);
	vec3 base = vec3(0.93, 0.70, 0.30) * tinte * mix(0.86, 1.06, semilla);
	ALBEDO = mix(base, vec3(0.42, 0.18, 0.05), smoothstep(0.75, 1.1, n) * 0.6);
	ROUGHNESS = 1.0;
}
