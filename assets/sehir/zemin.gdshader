shader_type spatial;
// Açık Dünya — zemin gölgelendiricisi: tek dokuda 4x4 zemin atlası (asfalt, arnavut, taş, çimen...).
// UV2.x = zemin türü (hücre sırası), UV2.y = metre başına tekrar. Köşe rengi = ton.
// Gece: oyuncuya en yakın sokak lambalarının altına sıcak ışık lekesi (gerçek ışık yerine, telefonda ucuz).
render_mode diffuse_lambert_wrap, specular_disabled;

uniform sampler2D zemin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 lambalar[12];
uniform float lamba_guc = 0.0;

varying vec3 dunya;

void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float tur = floor(UV2.x + 0.5);
	vec2 hucre = vec2(mod(tur, 4.0), floor(tur / 4.0));
	vec2 p = dunya.xz * UV2.y;
	float pay = 16.0 / 512.0;
	float ic = 1.0 - 2.0 * pay;
	vec2 auv = (hucre + pay + fract(p) * ic) * 0.25;
	vec2 dx = dFdx(p) * ic * 0.25;
	vec2 dy = dFdy(p) * ic * 0.25;
	vec3 c = textureGrad(zemin, auv, dx, dy).rgb * COLOR.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.95;
	if (lamba_guc > 0.001) {
		float isik = 0.0;
		for (int i = 0; i < 12; i++) {
			vec2 f = dunya.xz - lambalar[i].xz;
			float r = lambalar[i].w;
			float q = clamp(1.0 - dot(f, f) / (r * r), 0.0, 1.0);
			isik += q * q;
		}
		EMISSION = c * vec3(1.0, 0.78, 0.5) * min(isik, 1.4) * lamba_guc;
	}
}
