shader_type spatial;
// Açık Dünya — bina cephesi gölgelendiricisi (atlas + maske).
// Maske: R = duvar rengi (köşe rengi), G = gece yanan cam/vitrin/tabela, B = ikinci renk (palet).
// UV2.x: pencerenin gece yanma rastgelesi (1 = hep yanar), UV2.y: ikinci renk sırası / 8.
// Oyuncu ile kamera arasına giren duvar ve çatılar delinir (oyuncu hep görünür).
render_mode diffuse_lambert_wrap, specular_disabled, cull_back;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D maske : filter_linear_mipmap, repeat_disable;
uniform vec4 palet[8];
uniform float gece_isik = 0.0;   // 0..1: penceresi yanan evlerin oranı
uniform float isik_guc = 0.0;    // gece ışık gücü
uniform vec3 oyuncu = vec3(0.0, -100.0, 0.0);
uniform vec3 kamera = vec3(0.0, 100.0, 0.0);
uniform float delik = 4.2;
uniform vec4 lambalar[12];
uniform float lamba_guc = 0.0;

varying vec3 dunya;

void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float bayer(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int i = q.x + q.y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	// yalnız kamera geçişinde (gölge haritası ortografik: PROJECTION_MATRIX[3][3] = 1)
	if (PROJECTION_MATRIX[3][3] < 0.5) {
		// kameraya çok yakın yüzeyler (kamera bir binanın içine/yanına düşerse) silinir
		float kd = length(dunya - kamera);
		float esik = clamp((kd - 7.0) / 4.0, 0.0, 1.0);
		// oyuncunun güneyinde kalıp oyuncuyu örten duvar ve çatılar delinir (kamera hep kuzeye bakar)
		vec3 ab = oyuncu - kamera;
		float L = length(ab);
		vec3 yon = ab / max(L, 0.001);
		float t = dot(dunya - kamera, yon);
		if (t > 0.0 && t < L && dunya.z > oyuncu.z + 0.6 && dunya.y > 0.3) {
			float dd = length(dunya - (kamera + yon * t));
			float r = delik * clamp(t / L * 1.2, 0.35, 1.0);
			float kenar = 1.2;
			esik = min(esik, clamp((dd - (r - kenar)) / kenar, 0.0, 1.0));
		}
		if (esik < bayer(FRAGCOORD.xy)) {
			discard;
		}
	}
	vec3 t = texture(atlas, UV).rgb;
	vec3 m = texture(maske, UV).rgb;
	vec3 c = mix(t, t * COLOR.rgb, m.r);
	int pi = clamp(int(UV2.y * 8.0), 0, 7);
	c = mix(c, c * palet[pi].rgb * 1.1, m.b);
	ALBEDO = c * COLOR.a;
	ROUGHNESS = 0.9;
	float yanik = step(1.0 - gece_isik, UV2.x) * m.g;
	vec3 e = vec3(1.0, 0.74, 0.42) * yanik * isik_guc * (0.45 + 0.75 * dot(t, vec3(0.333)));
	if (lamba_guc > 0.001 && dunya.y < 7.0) {
		float isik = 0.0;
		for (int i = 0; i < 12; i++) {
			vec3 f = dunya - lambalar[i].xyz;
			float r = lambalar[i].w;
			float q = clamp(1.0 - dot(f, f) / (r * r), 0.0, 1.0);
			isik += q * q;
		}
		e += ALBEDO * vec3(1.0, 0.8, 0.55) * min(isik, 1.2) * lamba_guc;
	}
	EMISSION = e;
}
