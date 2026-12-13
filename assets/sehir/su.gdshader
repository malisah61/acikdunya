shader_type spatial;
// Deniz: dalgalı renk, parıltı, kıyıda açık ton. Köşe sayısı az (tek düzlem), hareket parça gölgelendiricide.
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 derin : source_color = vec3(0.06, 0.32, 0.45);
uniform vec3 sig : source_color = vec3(0.22, 0.6, 0.68);
uniform float kiyi_z = 300.0;
uniform float gece = 0.0;

varying vec3 dunya;

void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float dalga(vec2 p, float t) {
	return sin(p.x * 0.35 + t * 0.9) * 0.5 + sin(p.y * 0.55 - t * 1.3 + p.x * 0.2) * 0.35 + sin((p.x + p.y) * 1.3 + t * 2.1) * 0.15;
}

void fragment() {
	float t = TIME;
	float d = dalga(dunya.xz, t);
	float yakin = clamp(1.0 - (dunya.z - kiyi_z) / 40.0, 0.0, 1.0);
	vec3 c = mix(derin, sig, yakin * 0.7 + d * 0.08);
	float parilti = pow(max(0.0, sin(dunya.x * 2.7 + t * 1.7) * sin(dunya.z * 3.1 - t * 1.1)), 12.0);
	c += vec3(0.9) * parilti * 0.35 * (1.0 - gece);
	ALBEDO = c * mix(1.0, 0.35, gece);
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	float e = 0.0006;
	vec3 nn = normalize(vec3(dalga(dunya.xz + vec2(e, 0.0), t) - d, e * 40.0, dalga(dunya.xz + vec2(0.0, e), t) - d));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn.x * 0.4, nn.y, nn.z * 0.4, 0.0)).xyz);
}
