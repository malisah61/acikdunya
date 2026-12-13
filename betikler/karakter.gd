extends RefCounted
## İnsan modeli (oyuncu, sakinler, esnaf): koddan, iskeletli TEK mesh (tek çizim çağrısı).
## Kıyafetler katmanlı: gömlek, tişört, takım ceket + kravat, yelek, hırka, önlük, doktor önlüğü, hastane forması,
## mont, iş yeleği; pantolon / etek / uzun etek; başörtüsü, kasket, baret, aşçı şapkası; bıyık, sakal, gözlük, sırt çantası.
## Modelin önü +Z yönüne bakar. Yürüme, el sallama, taşıma pozları kemiklerle (Skeleton3D).

const KEMIKLER := ["kok", "govde", "bas", "kol_sol", "kol_sag", "onkol_sol", "onkol_sag", "bacak_sol", "bacak_sag"]
const KOK := 0
const GOVDE := 1
const BAS := 2
const KOL_SOL := 3
const KOL_SAG := 4
const ONKOL_SOL := 5
const ONKOL_SAG := 6
const BACAK_SOL := 7
const BACAK_SAG := 8
## Kemiklerin dinlenme konumu (ebeveynine göre)
const DINLENME := [
	Vector3(0, 0.92, 0), Vector3(0, 0.06, 0), Vector3(0, 0.52, 0),
	Vector3(-0.215, 0.44, 0), Vector3(0.215, 0.44, 0),
	Vector3(0, -0.29, 0), Vector3(0, -0.29, 0),
	Vector3(-0.095, -0.02, 0), Vector3(0.095, -0.02, 0),
]
const EBEVEYN := [-1, 0, 1, 1, 1, 3, 4, 0, 0]

static var _malzeme: StandardMaterial3D


static func malzeme() -> StandardMaterial3D:
	if _malzeme == null:
		_malzeme = StandardMaterial3D.new()
		_malzeme.vertex_color_use_as_albedo = true
		_malzeme.vertex_color_is_srgb = true
		_malzeme.roughness = 0.82
		_malzeme.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return _malzeme


# ------------------------------------------------------------------ mesh yapıcı (kemikli, köşe renkli)
class Yapici:
	extends RefCounted
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var ix := PackedInt32Array()

	func _ekle(p: Vector3, nn: Vector3, renk: Color, kemik: int) -> void:
		v.append(p)
		n.append(nn)
		c.append(renk)
		b.append_array(PackedInt32Array([kemik, 0, 0, 0]))
		w.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))

	## Elipsoit (küre): merkez m, yarıçaplar r. kesik: üstten/alttan kesmek için enlem aralığı (0..PI).
	func elips(m: Vector3, r: Vector3, renk: Color, kemik: int, dilim := 10, halka := 7, t0 := 0.0, t1 := PI, a0 := 0.0, a1 := TAU) -> void:
		var s := v.size()
		for h in halka + 1:
			var t := lerpf(t0, t1, float(h) / halka)
			for d in dilim + 1:
				var a := lerpf(a0, a1, float(d) / dilim)
				var y := Vector3(sin(t) * sin(a), cos(t), sin(t) * cos(a))
				_ekle(m + Vector3(y.x * r.x, y.y * r.y, y.z * r.z), Vector3(y.x / r.x, y.y / r.y, y.z / r.z).normalized(), renk, kemik)
		for h in halka:
			for d in dilim:
				var i0 := s + h * (dilim + 1) + d
				var j0 := i0 + dilim + 1
				ix.append_array(PackedInt32Array([j0, i0, i0 + 1, j0, i0 + 1, j0 + 1]))

	## Eliptik kesitli konik boru: alt merkez a (yarıçap ra), üst merkez u (yarıçap ru). Kapaklar isteğe bağlı.
	func boru(a: Vector3, ra: Vector2, u: Vector3, ru: Vector2, renk: Color, kemik: int, dilim := 10, kapak := true) -> void:
		var s := v.size()
		for k in dilim + 1:
			var aci := TAU * k / dilim
			var yon := Vector3(sin(aci), 0, cos(aci))
			var nn := Vector3(yon.x / maxf(ra.x, 0.001), 0.15, yon.z / maxf(ra.y, 0.001)).normalized()
			_ekle(a + Vector3(yon.x * ra.x, 0, yon.z * ra.y), nn, renk, kemik)
			_ekle(u + Vector3(yon.x * ru.x, 0, yon.z * ru.y), nn, renk, kemik)
		for k in dilim:
			var p := s + k * 2
			ix.append_array(PackedInt32Array([p, p + 1, p + 3, p, p + 3, p + 2]))
		if kapak:
			for uc in [[a, ra, -1.0], [u, ru, 1.0]]:
				var m: Vector3 = uc[0]
				var r: Vector2 = uc[1]
				var yon_y: float = uc[2]
				var o := v.size()
				_ekle(m, Vector3(0, yon_y, 0), renk, kemik)
				for k in dilim + 1:
					var aci := TAU * k / dilim
					_ekle(m + Vector3(sin(aci) * r.x, 0, cos(aci) * r.y), Vector3(0, yon_y, 0), renk, kemik)
				for k in dilim:
					if yon_y > 0:
						ix.append_array(PackedInt32Array([o, o + k + 2, o + k + 1]))
					else:
						ix.append_array(PackedInt32Array([o, o + k + 1, o + k + 2]))

	## Kutu (yassı parçalar: kravat, önlük, yaka, ayakkabı tabanı, gözlük).
	func kutu(m: Vector3, s: Vector3, renk: Color, kemik: int) -> void:
		var h := s / 2.0
		var yuzler := [
			[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
			[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
			[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		]
		for y in yuzler:
			var nn: Vector3 = y[0]
			var sag: Vector3 = y[1]
			var ust: Vector3 = y[2]
			var o := v.size()
			var merkez := m + Vector3(nn.x * h.x, nn.y * h.y, nn.z * h.z)
			var sx := absf(sag.x) * h.x + absf(sag.y) * h.y + absf(sag.z) * h.z
			var sy := absf(ust.x) * h.x + absf(ust.y) * h.y + absf(ust.z) * h.z
			_ekle(merkez - sag * sx - ust * sy, nn, renk, kemik)
			_ekle(merkez + sag * sx - ust * sy, nn, renk, kemik)
			_ekle(merkez + sag * sx + ust * sy, nn, renk, kemik)
			_ekle(merkez - sag * sx + ust * sy, nn, renk, kemik)
			ix.append_array(PackedInt32Array([o, o + 3, o + 2, o, o + 2, o + 1]))

	func diziler() -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_BONES] = b
		a[Mesh.ARRAY_WEIGHTS] = w
		a[Mesh.ARRAY_INDEX] = ix
		return a


# ------------------------------------------------------------------ görünüm
## Görünüm sözlüğü varsayılanları (eksik anahtarlar bunlardan alınır).
const VARSAYILAN := {
	"ten": Color(0.94, 0.76, 0.6), "sac": Color(0.15, 0.1, 0.07), "sac_model": 0, "sakal": false, "biyik": false,
	"gozluk": false, "sapka": "", "sapka_renk": Color(0.3, 0.28, 0.25), "ust": "gomlek", "ust_renk": Color(0.2, 0.4, 0.75),
	"ic_renk": Color(0.95, 0.95, 0.95), "kravat": Color(0, 0, 0, 0), "alt": "pantolon", "alt_renk": Color(0.15, 0.2, 0.35),
	"ayakkabi": Color(0.12, 0.09, 0.07), "canta": Color(0, 0, 0, 0), "boy": 1.0, "kilo": 1.0, "esarp": Color(0.6, 0.3, 0.4),
}


static func _g(g: Dictionary, k: String):
	return g.get(k, VARSAYILAN[k])


## Görünümden kemikli mesh dizileri (saf; iş parçacığında da çağrılabilir).
static func diziler(g: Dictionary) -> Array:
	var y := Yapici.new()
	var ten: Color = _g(g, "ten")
	var sac: Color = _g(g, "sac")
	var ust: String = _g(g, "ust")
	var ust_renk: Color = _g(g, "ust_renk")
	var ic: Color = _g(g, "ic_renk")
	var alt: String = _g(g, "alt")
	var alt_renk: Color = _g(g, "alt_renk")
	var ayak: Color = _g(g, "ayakkabi")
	var k: float = _g(g, "kilo")
	var koyu := ust_renk.darkened(0.25)
	# gömleğin rengi: ceket/yelek/önlük/hırka altında iç renk, yoksa üst renk
	var govde_renk := ust_renk
	if ust in ["ceket", "yelek", "onluk", "doktor", "hirka", "is_yelegi"]:
		govde_renk = ic
	var kol_renk := ust_renk
	if ust in ["yelek", "onluk", "is_yelegi"]:
		kol_renk = ic
	var kisa_kol := ust in ["tisort", "forma"] or (ust == "is_yelegi")

	# --- bacaklar ve ayakkabılar
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var kemik := BACAK_SOL if i == 0 else BACAK_SAG
		var x := s * 0.095
		var bacak := alt_renk if alt == "pantolon" else ten.darkened(0.05)
		if alt == "pantolon":
			y.boru(Vector3(x, 0.09, 0.0), Vector2(0.058, 0.062), Vector3(x, 0.9, 0.0), Vector2(0.083 * k, 0.09), bacak, kemik, 9, false)
		else:
			y.boru(Vector3(x, 0.09, 0.0), Vector2(0.045, 0.05), Vector3(x, 0.62, 0.0), Vector2(0.06, 0.065), bacak, kemik, 8, false)
		y.elips(Vector3(x, 0.07, 0.045), Vector3(0.062, 0.06, 0.13), ayak, kemik, 8, 5, 0.0, PI * 0.55)
		y.kutu(Vector3(x, 0.018, 0.045), Vector3(0.12, 0.036, 0.27), ayak.darkened(0.4), kemik)
	# --- kalça / etek
	if alt == "pantolon":
		y.elips(Vector3(0, 0.9, 0), Vector3(0.175 * k, 0.1, 0.115 * k), alt_renk, KOK, 10, 5)
		y.boru(Vector3(0, 0.93, 0), Vector2(0.172 * k, 0.112 * k), Vector3(0, 0.97, 0), Vector2(0.168 * k, 0.11 * k), alt_renk.darkened(0.35), KOK, 10, false)
	elif alt == "etek":
		y.boru(Vector3(0, 0.52, 0), Vector2(0.24 * k, 0.2 * k), Vector3(0, 0.98, 0), Vector2(0.16 * k, 0.11 * k), alt_renk, KOK, 12)
	else:
		y.boru(Vector3(0, 0.16, 0), Vector2(0.26 * k, 0.22 * k), Vector3(0, 0.98, 0), Vector2(0.16 * k, 0.11 * k), alt_renk, KOK, 12)
	# --- gövde (gömlek)
	y.boru(Vector3(0, 0.95, 0), Vector2(0.16 * k, 0.11 * k), Vector3(0, 1.36, 0), Vector2(0.19 * k, 0.12 * k), govde_renk, GOVDE, 12, false)
	y.elips(Vector3(0, 1.36, 0), Vector3(0.19 * k, 0.07, 0.12 * k), govde_renk if ust != "ceket" else ust_renk, GOVDE, 12, 4, 0.0, PI * 0.5)
	# --- üst giysi katmanları
	match ust:
		"ceket":
			# ceket: gövde kabuğu (önü açık V), yakalar, kravat, düğmeler, etek kısmı
			for s in [-1.0, 1.0]:
				y.boru(Vector3(s * 0.085 * k, 0.84, 0.0), Vector2(0.1 * k, 0.122 * k), Vector3(s * 0.1 * k, 1.37, 0.0), Vector2(0.105 * k, 0.128 * k), ust_renk, GOVDE, 8, false)
				y.kutu(Vector3(s * 0.055, 1.27, 0.123 * k), Vector3(0.03, 0.2, 0.012), koyu, GOVDE)
			var kr: Color = _g(g, "kravat")
			if kr.a > 0.0:
				y.kutu(Vector3(0, 1.2, 0.118 * k), Vector3(0.04, 0.3, 0.01), kr, GOVDE)
				y.kutu(Vector3(0, 1.34, 0.12 * k), Vector3(0.05, 0.035, 0.012), kr.darkened(0.2), GOVDE)
			for by in [1.07, 0.98]:
				y.elips(Vector3(0.03, by, 0.13 * k), Vector3(0.012, 0.012, 0.008), koyu.darkened(0.4), GOVDE, 6, 3)
		"yelek", "is_yelegi":
			var yr := ust_renk
			for s in [-1.0, 1.0]:
				y.boru(Vector3(s * 0.085 * k, 0.93, 0.0), Vector2(0.095 * k, 0.118 * k), Vector3(s * 0.1 * k, 1.35, 0.0), Vector2(0.1 * k, 0.124 * k), yr, GOVDE, 8, false)
			if ust == "is_yelegi":
				y.kutu(Vector3(0, 1.08, 0.124 * k), Vector3(0.34 * k, 0.035, 0.012), Color(0.95, 0.95, 0.85), GOVDE)
				y.kutu(Vector3(0, 1.08, -0.124 * k), Vector3(0.34 * k, 0.035, 0.012), Color(0.95, 0.95, 0.85), GOVDE)
			else:
				for by in [1.2, 1.12, 1.04]:
					y.elips(Vector3(0.0, by, 0.124 * k), Vector3(0.011, 0.011, 0.007), Color(0.85, 0.75, 0.4), GOVDE, 6, 3)
		"hirka":
			for s in [-1.0, 1.0]:
				y.boru(Vector3(s * 0.09 * k, 0.78, 0.0), Vector2(0.1 * k, 0.124 * k), Vector3(s * 0.1 * k, 1.37, 0.0), Vector2(0.104 * k, 0.127 * k), ust_renk, GOVDE, 8, false)
			for by in [1.22, 1.1, 0.98, 0.86]:
				y.elips(Vector3(0.025, by, 0.13 * k), Vector3(0.011, 0.011, 0.007), koyu.darkened(0.3), GOVDE, 6, 3)
		"onluk":
			var on := ust_renk
			y.kutu(Vector3(0, 0.92, 0.125 * k), Vector3(0.3 * k, 0.62, 0.014), on, GOVDE)
			y.kutu(Vector3(0, 1.27, 0.122 * k), Vector3(0.16, 0.12, 0.012), on, GOVDE)
			y.kutu(Vector3(0, 1.0, 0.0), Vector3(0.34 * k, 0.03, 0.245 * k), on.darkened(0.2), GOVDE)
			y.kutu(Vector3(0.06, 0.95, 0.134 * k), Vector3(0.09, 0.08, 0.006), on.darkened(0.15), GOVDE)
		"doktor":
			for s in [-1.0, 1.0]:
				y.boru(Vector3(s * 0.1 * k, 0.5, 0.0), Vector2(0.115 * k, 0.13 * k), Vector3(s * 0.1 * k, 1.37, 0.0), Vector2(0.105 * k, 0.128 * k), ust_renk, GOVDE, 8, false)
			y.kutu(Vector3(-0.1, 1.17, 0.129 * k), Vector3(0.07, 0.06, 0.006), ust_renk.darkened(0.1), GOVDE)
			# steteskop
			y.boru(Vector3(0, 1.38, 0), Vector2(0.09, 0.07), Vector3(0, 1.4, 0), Vector2(0.09, 0.07), Color(0.15, 0.15, 0.18), GOVDE, 10, false)
			y.kutu(Vector3(0.05, 1.24, 0.13 * k), Vector3(0.012, 0.16, 0.012), Color(0.15, 0.15, 0.18), GOVDE)
		"mont":
			y.boru(Vector3(0, 0.88, 0), Vector2(0.185 * k, 0.135 * k), Vector3(0, 1.38, 0), Vector2(0.205 * k, 0.138 * k), ust_renk, GOVDE, 12, false)
			for by in [1.25, 1.1, 0.95]:
				y.boru(Vector3(0, by, 0), Vector2(0.21 * k, 0.142 * k), Vector3(0, by + 0.02, 0), Vector2(0.21 * k, 0.142 * k), koyu, GOVDE, 12, false)
			y.kutu(Vector3(0, 1.12, 0.139 * k), Vector3(0.012, 0.5, 0.008), koyu.darkened(0.3), GOVDE)
	# kemer
	if alt == "pantolon" and ust in ["gomlek", "tisort", "forma"]:
		y.boru(Vector3(0, 0.95, 0), Vector2(0.163 * k, 0.113 * k), Vector3(0, 0.985, 0), Vector2(0.163 * k, 0.113 * k), Color(0.12, 0.09, 0.07), GOVDE, 10, false)
	if ust == "gomlek":
		y.kutu(Vector3(0, 1.38, 0.105 * k), Vector3(0.11, 0.04, 0.03), govde_renk.lightened(0.1), GOVDE)
		for by in [1.28, 1.18, 1.08]:
			y.elips(Vector3(0, by, 0.12 * k), Vector3(0.009, 0.009, 0.006), govde_renk.darkened(0.3), GOVDE, 6, 3)
	var canta: Color = _g(g, "canta")
	if canta.a > 0.0:
		y.kutu(Vector3(0, 1.15, -0.17 * k), Vector3(0.26, 0.32, 0.12), canta, GOVDE)
		y.kutu(Vector3(0, 1.08, -0.235 * k), Vector3(0.2, 0.14, 0.03), canta.darkened(0.2), GOVDE)
		for s in [-1.0, 1.0]:
			y.kutu(Vector3(s * 0.11, 1.24, 0.0), Vector3(0.03, 0.04, 0.26 * k), canta.darkened(0.3), GOVDE)
	# --- kollar
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var ok := KOL_SOL if i == 0 else KOL_SAG
		var ak := ONKOL_SOL if i == 0 else ONKOL_SAG
		var x := s * 0.215 * (0.95 + 0.05 * k)
		var omuz := ust_renk if ust in ["ceket", "hirka", "doktor", "mont", "tisort", "forma", "gomlek"] else kol_renk
		y.elips(Vector3(x, 1.38, 0), Vector3(0.068, 0.068, 0.072), omuz, ok, 8, 5)
		if kisa_kol:
			y.boru(Vector3(x, 1.22, 0), Vector2(0.056, 0.058), Vector3(x, 1.38, 0), Vector2(0.064, 0.066), omuz, ok, 8, false)
			y.boru(Vector3(x, 1.14, 0), Vector2(0.044, 0.046), Vector3(x, 1.23, 0), Vector2(0.048, 0.05), ten, ok, 7, false)
			y.boru(Vector3(x, 0.9, 0), Vector2(0.038, 0.04), Vector3(x, 1.14, 0), Vector2(0.046, 0.048), ten, ak, 7, false)
		else:
			y.boru(Vector3(x, 1.14, 0), Vector2(0.05, 0.053), Vector3(x, 1.38, 0), Vector2(0.06, 0.063), omuz, ok, 8, false)
			y.boru(Vector3(x, 0.92, 0), Vector2(0.044, 0.046), Vector3(x, 1.15, 0), Vector2(0.051, 0.054), omuz, ak, 8, false)
			y.boru(Vector3(x, 0.905, 0), Vector2(0.046, 0.048), Vector3(x, 0.93, 0), Vector2(0.047, 0.049), omuz.darkened(0.2), ak, 8, false)
		y.elips(Vector3(x, 0.86, 0.008), Vector3(0.042, 0.06, 0.036), ten, ak, 7, 5)
	# --- boyun ve baş
	y.boru(Vector3(0, 1.38, 0), Vector2(0.048, 0.05), Vector3(0, 1.52, 0), Vector2(0.046, 0.048), ten, BAS, 8, false)
	var hy := 1.635
	y.elips(Vector3(0, hy, 0.005), Vector3(0.112, 0.128, 0.118), ten, BAS, 12, 9)
	y.elips(Vector3(0, hy - 0.065, 0.03), Vector3(0.088, 0.065, 0.088), ten, BAS, 10, 5)
	for s in [-1.0, 1.0]:
		y.elips(Vector3(s * 0.112, hy - 0.005, 0.0), Vector3(0.02, 0.034, 0.024), ten.darkened(0.05), BAS, 6, 4)
		# göz: beyaz + koyu bebek, kaş
		y.elips(Vector3(s * 0.041, hy, 0.108), Vector3(0.02, 0.018, 0.013), Color(0.97, 0.97, 0.95), BAS, 7, 4)
		y.elips(Vector3(s * 0.041, hy - 0.002, 0.117), Vector3(0.011, 0.013, 0.007), Color(0.12, 0.08, 0.06), BAS, 6, 3)
		y.kutu(Vector3(s * 0.043, hy + 0.032, 0.11), Vector3(0.042, 0.011, 0.014), sac.darkened(0.1), BAS)
	y.elips(Vector3(0, hy - 0.025, 0.119), Vector3(0.02, 0.028, 0.022), ten.darkened(0.06), BAS, 6, 4)
	y.kutu(Vector3(0, hy - 0.07, 0.115), Vector3(0.042, 0.009, 0.012), Color(0.55, 0.25, 0.22), BAS)
	if _g(g, "biyik"):
		y.elips(Vector3(0, hy - 0.052, 0.113), Vector3(0.046, 0.014, 0.014), sac.darkened(0.1), BAS, 8, 4)
	if _g(g, "sakal"):
		y.elips(Vector3(0, hy - 0.075, 0.05), Vector3(0.1, 0.072, 0.085), sac, BAS, 10, 5, PI * 0.4, PI)
		y.elips(Vector3(0, hy - 0.052, 0.113), Vector3(0.046, 0.014, 0.014), sac.darkened(0.1), BAS, 8, 4)
	if _g(g, "gozluk"):
		for s in [-1.0, 1.0]:
			y.kutu(Vector3(s * 0.041, hy + 0.016, 0.127), Vector3(0.05, 0.008, 0.006), Color(0.1, 0.1, 0.1), BAS)
			y.kutu(Vector3(s * 0.041, hy - 0.016, 0.127), Vector3(0.05, 0.008, 0.006), Color(0.1, 0.1, 0.1), BAS)
			y.kutu(Vector3(s * 0.066, hy, 0.127), Vector3(0.006, 0.034, 0.006), Color(0.1, 0.1, 0.1), BAS)
			y.kutu(Vector3(s * 0.016, hy, 0.127), Vector3(0.006, 0.034, 0.006), Color(0.1, 0.1, 0.1), BAS)
			y.kutu(Vector3(s * 0.1, hy + 0.016, 0.065), Vector3(0.006, 0.008, 0.12), Color(0.1, 0.1, 0.1), BAS)
	# saç / başörtüsü
	var sm: int = _g(g, "sac_model")
	match sm:
		0:   # kısa
			y.elips(Vector3(0, hy + 0.05, -0.012), Vector3(0.121, 0.105, 0.128), sac, BAS, 12, 6, 0.0, PI * 0.5)
			y.elips(Vector3(0, hy - 0.005, -0.03), Vector3(0.119, 0.095, 0.106), sac, BAS, 10, 6, PI * 0.2, PI * 0.72)
		1:   # uzun
			y.elips(Vector3(0, hy + 0.05, -0.012), Vector3(0.125, 0.11, 0.13), sac, BAS, 12, 6, 0.0, PI * 0.52)
			y.elips(Vector3(0, hy + 0.0, -0.02), Vector3(0.126, 0.13, 0.12), sac, BAS, 12, 6, PI * 0.3, PI * 0.8, 0.9, TAU - 0.9)
			y.boru(Vector3(0, 1.34, -0.05), Vector2(0.13, 0.07), Vector3(0, hy + 0.02, -0.04), Vector2(0.125, 0.1), sac, BAS, 10, false)
		2:   # kel (yanlarda ince saç)
			y.elips(Vector3(0, hy - 0.005, -0.03), Vector3(0.119, 0.07, 0.106), sac, BAS, 10, 5, PI * 0.35, PI * 0.7)
		3:   # başörtüsü: yüz açıklığı bırakan kabuk + alın örtüsü + boyun dökümü
			var es: Color = _g(g, "esarp")
			y.elips(Vector3(0, hy + 0.012, -0.008), Vector3(0.135, 0.146, 0.137), es, BAS, 14, 8, PI * 0.25, PI * 0.78, 0.62, TAU - 0.62)
			y.elips(Vector3(0, hy + 0.012, -0.008), Vector3(0.135, 0.146, 0.137), es, BAS, 14, 4, 0.0, PI * 0.26)
			y.boru(Vector3(0, 1.36, -0.005), Vector2(0.15, 0.13), Vector3(0, hy - 0.09, -0.015), Vector2(0.115, 0.115), es, BAS, 12, false)
			y.boru(Vector3(0, 1.28, -0.01), Vector2(0.21, 0.155), Vector3(0, 1.37, -0.005), Vector2(0.15, 0.13), es.darkened(0.1), BAS, 12, false)
		4:   # topuz
			y.elips(Vector3(0, hy + 0.05, -0.012), Vector3(0.123, 0.108, 0.13), sac, BAS, 12, 6, 0.0, PI * 0.55)
			y.elips(Vector3(0, hy - 0.005, -0.03), Vector3(0.12, 0.095, 0.106), sac, BAS, 10, 6, PI * 0.2, PI * 0.7)
			y.elips(Vector3(0, hy + 0.09, -0.115), Vector3(0.058, 0.054, 0.054), sac, BAS, 8, 5)
		5:   # kıvırcık
			y.elips(Vector3(0, hy + 0.05, -0.014), Vector3(0.13, 0.115, 0.135), sac, BAS, 10, 6, 0.0, PI * 0.55)
			for k2 in 7:
				var a := TAU * k2 / 7.0
				y.elips(Vector3(sin(a) * 0.1, hy + 0.085, cos(a) * 0.1 - 0.03), Vector3(0.045, 0.045, 0.045), sac, BAS, 6, 4)
	# şapka
	var sapka: String = _g(g, "sapka")
	var sr: Color = _g(g, "sapka_renk")
	match sapka:
		"kasket":
			y.elips(Vector3(0, hy + 0.08, 0.0), Vector3(0.132, 0.06, 0.14), sr, BAS, 12, 5, 0.0, PI * 0.5)
			y.kutu(Vector3(0, hy + 0.075, 0.135), Vector3(0.18, 0.015, 0.07), sr.darkened(0.2), BAS)
		"baret":
			y.elips(Vector3(0, hy + 0.06, 0.0), Vector3(0.14, 0.12, 0.15), Color(0.98, 0.78, 0.1), BAS, 12, 6, 0.0, PI * 0.5)
			y.kutu(Vector3(0, hy + 0.06, 0.0), Vector3(0.3, 0.015, 0.32), Color(0.95, 0.75, 0.1), BAS)
		"asci":
			y.boru(Vector3(0, hy + 0.07, 0), Vector2(0.12, 0.125), Vector3(0, hy + 0.2, 0), Vector2(0.14, 0.145), Color(0.97, 0.97, 0.97), BAS, 10)
			y.elips(Vector3(0, hy + 0.22, 0), Vector3(0.15, 0.06, 0.155), Color(0.97, 0.97, 0.97), BAS, 10, 4)
	return y.diziler()


## Görünüm sözlüğünden iskeletli model kurar (ana iş parçacığı). diz: önceden hesaplanmış diziler (yoksa hesaplanır).
static func yap(g: Dictionary, diz: Array = []) -> Node3D:
	var kok := Node3D.new()
	kok.name = "Model"
	var iskelet := Skeleton3D.new()
	iskelet.name = "Iskelet"
	for i in KEMIKLER.size():
		iskelet.add_bone(KEMIKLER[i])
		iskelet.set_bone_parent(i, EBEVEYN[i])
		iskelet.set_bone_rest(i, Transform3D(Basis(), DINLENME[i]))
	iskelet.reset_bone_poses()
	iskelet.set_bone_pose_scale(BAS, Vector3.ONE * 1.1)
	kok.add_child(iskelet)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, diz if not diz.is_empty() else diziler(g))
	mesh.surface_set_material(0, malzeme())
	var skin := Skin.new()
	for i in KEMIKLER.size():
		skin.add_bind(i, iskelet.get_bone_global_rest(i).affine_inverse())
	var mi := MeshInstance3D.new()
	mi.name = "Govde"
	mi.mesh = mesh
	mi.skin = skin
	iskelet.add_child(mi)
	mi.skeleton = NodePath("..")
	var boy: float = _g(g, "boy")
	kok.scale = Vector3.ONE * boy
	return kok


## Eski arayüz (oyuncunun karakter ekranı): ten, saç rengi/modeli, gömlek, pantolon, sakal.
static func olustur(ten: Color, sac: Color, sac_model: int, gomlek: Color, pantolon: Color, sakal: bool) -> Node3D:
	return yap({"ten": ten, "sac": sac, "sac_model": sac_model, "ust_renk": gomlek, "alt_renk": pantolon, "sakal": sakal})


static func _iskelet(model: Node3D) -> Skeleton3D:
	if model == null:
		return null
	return model.get_node_or_null("Iskelet") as Skeleton3D


## Yürüme salınımı. miktar 0 = durur (hafif nefes alır).
static func yuru(model: Node3D, faz: float, miktar: float) -> void:
	var sk := _iskelet(model)
	if sk == null:
		return
	var s := sin(faz) * miktar
	sk.set_bone_pose_rotation(BACAK_SOL, Quaternion(Vector3.RIGHT, s * 0.62))
	sk.set_bone_pose_rotation(BACAK_SAG, Quaternion(Vector3.RIGHT, -s * 0.62))
	sk.set_bone_pose_rotation(KOL_SOL, Quaternion(Vector3.RIGHT, -s * 0.48))
	sk.set_bone_pose_rotation(KOL_SAG, Quaternion(Vector3.RIGHT, s * 0.48))
	var bukum := -0.18 - absf(s) * 0.25
	sk.set_bone_pose_rotation(ONKOL_SOL, Quaternion(Vector3.RIGHT, bukum))
	sk.set_bone_pose_rotation(ONKOL_SAG, Quaternion(Vector3.RIGHT, bukum))
	sk.set_bone_pose_position(KOK, DINLENME[KOK] + Vector3(0, absf(cos(faz)) * 0.035 * miktar - 0.015 * miktar, 0))
	sk.set_bone_pose_rotation(GOVDE, Quaternion(Vector3.UP, s * 0.08) * Quaternion(Vector3.RIGHT, 0.05 * miktar))


## Oturma pozu (kahvehane müşterisi): bacaklar öne, gövde alçalır. Bir kez çağrılır.
static func otur(model: Node3D, kol_masada := true) -> void:
	var sk := _iskelet(model)
	if sk == null:
		return
	sk.set_bone_pose_position(KOK, DINLENME[KOK] + Vector3(0, -0.45, 0))
	sk.set_bone_pose_rotation(BACAK_SOL, Quaternion(Vector3.RIGHT, -1.45))
	sk.set_bone_pose_rotation(BACAK_SAG, Quaternion(Vector3.RIGHT, -1.45))
	if kol_masada:
		sk.set_bone_pose_rotation(KOL_SOL, Quaternion(Vector3.RIGHT, -0.7))
		sk.set_bone_pose_rotation(KOL_SAG, Quaternion(Vector3.RIGHT, -0.7))
		sk.set_bone_pose_rotation(ONKOL_SOL, Quaternion(Vector3.RIGHT, -0.8))
		sk.set_bone_pose_rotation(ONKOL_SAG, Quaternion(Vector3.RIGHT, -0.8))


## El sallama (selam): t = zaman. Sağ kol yukarıda, ön kol sallanır.
static func el_salla(model: Node3D, t: float) -> void:
	var sk := _iskelet(model)
	if sk == null:
		return
	sk.set_bone_pose_rotation(KOL_SAG, Quaternion(Vector3.BACK, 2.5) * Quaternion(Vector3.RIGHT, -0.3))
	sk.set_bone_pose_rotation(ONKOL_SAG, Quaternion(Vector3.BACK, sin(t * 9.0) * 0.45 - 0.2))
	sk.set_bone_pose_rotation(KOL_SOL, Quaternion(Vector3.RIGHT, 0.05))
	sk.set_bone_pose_rotation(BACAK_SOL, Quaternion.IDENTITY)
	sk.set_bone_pose_rotation(BACAK_SAG, Quaternion.IDENTITY)


## Ayakta bekleme (esnaf): hafif nefes ve kol duruşu. kollar_onde: tezgâhtar gibi eller önde birleşik.
static func bekle(model: Node3D, t: float, kollar_onde := false) -> void:
	var sk := _iskelet(model)
	if sk == null:
		return
	var nefes := sin(t * 1.6) * 0.012
	sk.set_bone_pose_position(KOK, DINLENME[KOK] + Vector3(0, nefes * 0.3, 0))
	sk.set_bone_pose_rotation(GOVDE, Quaternion(Vector3.RIGHT, nefes))
	if kollar_onde:
		sk.set_bone_pose_rotation(KOL_SOL, Quaternion(Vector3.RIGHT, -0.35) * Quaternion(Vector3.BACK, -0.25))
		sk.set_bone_pose_rotation(KOL_SAG, Quaternion(Vector3.RIGHT, -0.35) * Quaternion(Vector3.BACK, 0.25))
		sk.set_bone_pose_rotation(ONKOL_SOL, Quaternion(Vector3.RIGHT, -1.1) * Quaternion(Vector3.UP, 0.5))
		sk.set_bone_pose_rotation(ONKOL_SAG, Quaternion(Vector3.RIGHT, -1.1) * Quaternion(Vector3.UP, -0.5))
	else:
		sk.set_bone_pose_rotation(KOL_SOL, Quaternion(Vector3.BACK, -0.08))
		sk.set_bone_pose_rotation(KOL_SAG, Quaternion(Vector3.BACK, 0.08))
		sk.set_bone_pose_rotation(ONKOL_SOL, Quaternion(Vector3.RIGHT, -0.12))
		sk.set_bone_pose_rotation(ONKOL_SAG, Quaternion(Vector3.RIGHT, -0.12))
	sk.set_bone_pose_rotation(BACAK_SOL, Quaternion.IDENTITY)
	sk.set_bone_pose_rotation(BACAK_SAG, Quaternion.IDENTITY)


# ------------------------------------------------------------------ hazır görünümler
const TEN := [Color(1.0, 0.86, 0.73), Color(0.95, 0.77, 0.62), Color(0.86, 0.66, 0.5), Color(0.72, 0.52, 0.38), Color(0.5, 0.35, 0.25)]
const SAC := [Color(0.08, 0.06, 0.05), Color(0.22, 0.14, 0.08), Color(0.42, 0.27, 0.14), Color(0.7, 0.55, 0.32), Color(0.62, 0.62, 0.62), Color(0.85, 0.85, 0.85)]
const GIYSI := [Color(0.2, 0.32, 0.55), Color(0.55, 0.15, 0.18), Color(0.25, 0.45, 0.3), Color(0.85, 0.82, 0.74), Color(0.35, 0.33, 0.32),
	Color(0.6, 0.45, 0.3), Color(0.15, 0.17, 0.22), Color(0.72, 0.5, 0.2), Color(0.45, 0.3, 0.5), Color(0.8, 0.4, 0.45)]
const PANTOLON := [Color(0.15, 0.2, 0.35), Color(0.12, 0.12, 0.13), Color(0.4, 0.34, 0.25), Color(0.3, 0.3, 0.33), Color(0.25, 0.35, 0.55)]


static func _sec(r: RandomNumberGenerator, a: Array):
	return a[r.randi() % a.size()]


## Sakin tipine göre rastgele görünüm: "teyze", "kadin", "ogrenci", "memur", "isci", "amca", "genc".
static func sakin_gorunum(tip: String, r: RandomNumberGenerator) -> Dictionary:
	var g := {"ten": _sec(r, TEN), "sac": _sec(r, SAC.slice(0, 4)), "ayakkabi": Color(0.1, 0.08, 0.07), "kilo": r.randf_range(0.92, 1.1), "boy": r.randf_range(0.95, 1.04)}
	match tip:
		"teyze":
			g.merge({"sac_model": 3, "esarp": _sec(r, [Color(0.75, 0.45, 0.55), Color(0.5, 0.55, 0.75), Color(0.85, 0.78, 0.6), Color(0.45, 0.6, 0.5), Color(0.9, 0.9, 0.88)]),
				"ust": "hirka", "ust_renk": _sec(r, [Color(0.45, 0.35, 0.3), Color(0.3, 0.35, 0.45), Color(0.6, 0.55, 0.5), Color(0.5, 0.3, 0.35)]),
				"ic_renk": Color(0.9, 0.88, 0.82), "alt": "uzun_etek", "alt_renk": _sec(r, [Color(0.3, 0.3, 0.35), Color(0.35, 0.28, 0.25), Color(0.25, 0.3, 0.4)]),
				"gozluk": r.randf() < 0.4, "kilo": r.randf_range(1.05, 1.2), "boy": r.randf_range(0.9, 0.96)}, true)
		"kadin":
			g.merge({"sac_model": _sec(r, [1, 4, 1]), "sac": _sec(r, SAC.slice(0, 4)), "ust": _sec(r, ["gomlek", "hirka", "mont"]),
				"ust_renk": _sec(r, GIYSI), "ic_renk": Color(0.95, 0.93, 0.9), "alt": _sec(r, ["etek", "pantolon", "uzun_etek"]),
				"alt_renk": _sec(r, PANTOLON), "kilo": r.randf_range(0.88, 1.0), "boy": r.randf_range(0.93, 0.99)}, true)
		"ogrenci":
			g.merge({"sac_model": _sec(r, [0, 5, 0]), "ust": _sec(r, ["tisort", "mont"]), "ust_renk": _sec(r, GIYSI),
				"alt_renk": Color(0.25, 0.35, 0.55), "canta": _sec(r, [Color(0.8, 0.2, 0.2), Color(0.2, 0.3, 0.6), Color(0.2, 0.2, 0.2)]),
				"ayakkabi": Color(0.92, 0.92, 0.92), "boy": r.randf_range(0.92, 0.98), "kilo": 0.9}, true)
		"memur":
			g.merge({"sac_model": _sec(r, [0, 0, 2]), "ust": "ceket", "ust_renk": _sec(r, [Color(0.2, 0.22, 0.3), Color(0.3, 0.3, 0.32), Color(0.35, 0.3, 0.25)]),
				"ic_renk": _sec(r, [Color(0.95, 0.95, 0.95), Color(0.75, 0.85, 0.95)]), "kravat": _sec(r, [Color(0.55, 0.12, 0.15), Color(0.15, 0.25, 0.5), Color(0.3, 0.3, 0.3)]),
				"alt_renk": Color(0.2, 0.22, 0.28), "biyik": r.randf() < 0.55, "gozluk": r.randf() < 0.45}, true)
		"isci":
			g.merge({"sac_model": 0, "ust": "is_yelegi", "ust_renk": Color(0.98, 0.5, 0.1), "ic_renk": _sec(r, [Color(0.3, 0.35, 0.45), Color(0.4, 0.4, 0.4)]),
				"alt_renk": Color(0.25, 0.3, 0.4), "sapka": "baret" if r.randf() < 0.6 else "", "biyik": r.randf() < 0.6, "sakal": r.randf() < 0.25,
				"ayakkabi": Color(0.3, 0.2, 0.1), "kilo": r.randf_range(1.0, 1.15)}, true)
		"amca":
			g.merge({"sac": _sec(r, [SAC[4], SAC[5], SAC[0]]), "sac_model": _sec(r, [0, 2]), "ust": _sec(r, ["yelek", "hirka", "ceket"]),
				"ust_renk": _sec(r, [Color(0.35, 0.3, 0.25), Color(0.25, 0.28, 0.35), Color(0.45, 0.38, 0.3)]), "ic_renk": _sec(r, [Color(0.85, 0.85, 0.8), Color(0.75, 0.8, 0.88)]),
				"alt_renk": _sec(r, [Color(0.3, 0.3, 0.32), Color(0.35, 0.3, 0.25)]), "biyik": true, "gozluk": r.randf() < 0.5,
				"sapka": "kasket" if r.randf() < 0.5 else "", "kilo": r.randf_range(1.0, 1.2), "boy": r.randf_range(0.93, 1.0)}, true)
		_:
			g.merge({"sac_model": _sec(r, [0, 0, 5]), "ust": _sec(r, ["gomlek", "tisort", "mont"]), "ust_renk": _sec(r, GIYSI),
				"alt_renk": _sec(r, PANTOLON), "sakal": r.randf() < 0.25, "biyik": r.randf() < 0.2}, true)
	return g


## Esnaf ve işyeri sahiplerinin görünümü.
static func esnaf_gorunum(kim: String, r: RandomNumberGenerator) -> Dictionary:
	match kim:
		"bakkal_hasan":
			return {"ten": TEN[1], "sac": SAC[4], "sac_model": 2, "biyik": true, "gozluk": true, "ust": "onluk", "ust_renk": Color(0.6, 0.62, 0.65),
				"ic_renk": Color(0.85, 0.8, 0.7), "alt_renk": Color(0.3, 0.28, 0.25), "kilo": 1.18, "boy": 0.97}
		"kahveci_riza":
			return {"ten": TEN[2], "sac": SAC[0], "sac_model": 0, "biyik": true, "ust": "yelek", "ust_renk": Color(0.12, 0.12, 0.14),
				"ic_renk": Color(0.96, 0.96, 0.96), "alt_renk": Color(0.12, 0.12, 0.14), "kilo": 1.05}
		"doktor_selin":
			return {"ten": TEN[0], "sac": SAC[2], "sac_model": 4, "ust": "doktor", "ust_renk": Color(0.97, 0.97, 0.97),
				"ic_renk": Color(0.45, 0.6, 0.75), "alt_renk": Color(0.2, 0.22, 0.3), "kilo": 0.9, "boy": 0.98}
		"hemsire_ayse":
			return {"ten": TEN[1], "sac": SAC[1], "sac_model": 4, "ust": "forma", "ust_renk": Color(0.3, 0.65, 0.68),
				"alt_renk": Color(0.3, 0.65, 0.68), "ayakkabi": Color(0.95, 0.95, 0.95), "kilo": 0.92, "boy": 0.96}
		"firinci_kemal":
			return {"ten": TEN[2], "sac": SAC[0], "sac_model": 0, "biyik": true, "ust": "onluk", "ust_renk": Color(0.96, 0.96, 0.94),
				"ic_renk": Color(0.96, 0.96, 0.94), "alt_renk": Color(0.3, 0.3, 0.32), "sapka": "asci", "kilo": 1.12}
		"berber_cemil":
			return {"ten": TEN[1], "sac": SAC[0], "sac_model": 0, "biyik": true, "ust": "onluk", "ust_renk": Color(0.97, 0.97, 0.97),
				"ic_renk": Color(0.25, 0.3, 0.45), "alt_renk": Color(0.15, 0.15, 0.18), "kilo": 1.0, "boy": 1.02}
		"kasap", "berber", "kuafor":
			var g := sakin_gorunum("genc", r)
			g.merge({"ust": "doktor" if kim != "berber" else "onluk", "ust_renk": Color(0.96, 0.96, 0.96), "ic_renk": Color(0.85, 0.3, 0.3) if kim == "kasap" else Color(0.3, 0.4, 0.6), "biyik": true}, true)
			return g
		"kuyumcu", "emlakci":
			return sakin_gorunum("memur", r)
		"manav", "bakkal", "market", "firin", "borekci", "pastane":
			var g := sakin_gorunum("amca", r)
			g.merge({"ust": "onluk", "ust_renk": _sec(r, [Color(0.25, 0.5, 0.3), Color(0.95, 0.95, 0.93), Color(0.4, 0.45, 0.55)]), "sapka": ""}, true)
			return g
		"cay_ocagi", "kahvehane", "lokanta", "kafe", "balikci":
			var g := sakin_gorunum("amca", r)
			g.merge({"ust": "yelek", "ust_renk": Color(0.12, 0.12, 0.14), "ic_renk": Color(0.96, 0.96, 0.96), "sapka": ""}, true)
			return g
	return sakin_gorunum(_sec(r, ["amca", "genc", "memur"]), r)
