extends RefCounted
## Koddan üretilen sokak eşyaları (atlas parçalarıyla; binalarla aynı birleşik meshe girer → ek çizim yok):
## süslü sokak lambası, ağaçlar (yuvarlak, servi, çınar), saksılı ağaç, çeşme, saat kulesi, simit tezgâhı,
## otobüs durağı, sahil korkuluğu. Saf fonksiyonlar (arka plan iş parçacığında çalışır).

const MY := preload("res://betikler/sehir/mesh_yapici.gd")


## Süslü dökme demir sokak lambası; fener camı gece yanar. Döndürür: fenerin dünya konumu.
static func lamba(my: MY, p: Vector3) -> Vector3:
	var met := MY.karo("metal")
	var eski := my.renk
	my.renk = Color(1, 1, 1, 1)
	my.u2.x = 0.0
	my.silindir(p, 0.2, 0.15, 0.45, 8, met)
	my.silindir(p + Vector3(0, 0.45, 0), 0.11, 0.075, 0.35, 8, met)
	my.silindir(p + Vector3(0, 0.8, 0), 0.07, 0.065, 2.6, 6, met, false)
	my.silindir(p + Vector3(0, 1.25, 0), 0.1, 0.1, 0.1, 8, met)
	my.silindir(p + Vector3(0, 3.35, 0), 0.07, 0.14, 0.18, 8, met)
	# fener: cam kutu + şapka
	my.u2.x = 1.0
	my.kutu(p + Vector3(0, 3.82, 0), Vector3(0.36, 0.5, 0.36), MY.karo("cam_duz"), MY.karo("cam_duz"), met)
	my.u2.x = 0.0
	my.kutu_tek(p + Vector3(0, 3.55, 0), Vector3(0.44, 0.06, 0.44), met)
	my.silindir(p + Vector3(0, 4.07, 0), 0.3, 0.02, 0.28, 4, met, false)
	my.silindir(p + Vector3(0, 4.33, 0), 0.03, 0.01, 0.18, 4, met, false)
	my.renk = eski
	return p + Vector3(0, 3.8, 0)


## Ağaç. tur: "yuvarlak", "servi", "cinar", "kucuk". Gövde çarpışması carp'a eklenir.
static func agac(my: MY, p: Vector3, rng: RandomNumberGenerator, tur := "yuvarlak", carp = null) -> void:
	var eski := my.renk
	my.u2.x = 0.0
	my.renk = Color(1, 1, 1, 1)
	var gov := MY.karo("govde")
	var yap := MY.karo("yaprak")
	var yesil := Color(0.42 + rng.randf() * 0.18, 0.62 + rng.randf() * 0.2, 0.3 + rng.randf() * 0.1)
	match tur:
		"servi":
			my.silindir(p, 0.16, 0.12, 0.9, 6, gov, false)
			my.renk = yesil.darkened(0.25)
			var boy := rng.randf_range(5.5, 8.0)
			my.kure(p + Vector3(0, 0.6 + boy * 0.5, 0), 1.0, Vector3(0.95, boy * 0.5, 0.95), 7, 6, yap)
		"cinar":
			var h := rng.randf_range(3.2, 4.0)
			my.silindir(p, 0.34, 0.24, h, 7, gov, false)
			my.renk = yesil
			for k in 4:
				var a := TAU * k / 4.0 + rng.randf()
				var o := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.9, 1.6)
				my.kure(p + o + Vector3(0, h + rng.randf_range(0.6, 1.6), 0), rng.randf_range(1.6, 2.2), Vector3(1, 0.8, 1), 8, 5, yap)
			my.kure(p + Vector3(0, h + 2.3, 0), 2.2, Vector3(1, 0.75, 1), 8, 5, yap)
		"kucuk":
			my.silindir(p, 0.08, 0.06, 1.3, 5, gov, false)
			my.renk = yesil
			my.kure(p + Vector3(0, 1.9, 0), 0.75, Vector3(1, 0.95, 1), 7, 5, yap)
		_:
			var h := rng.randf_range(2.0, 2.6)
			my.silindir(p, 0.18, 0.13, h, 6, gov, false)
			my.renk = yesil
			var r := rng.randf_range(1.3, 1.8)
			my.kure(p + Vector3(0, h + r * 0.6, 0), r, Vector3(1, 0.85, 1), 8, 5, yap)
			my.kure(p + Vector3(rng.randf_range(-0.6, 0.6), h + r * 1.1, rng.randf_range(-0.6, 0.6)), r * 0.7, Vector3(1, 0.85, 1), 7, 4, yap)
	my.renk = eski
	if carp != null:
		carp.append([p + Vector3(0, 1.2, 0), Vector3(0.5, 2.4, 0.5)])


## Yuvarlak taş saksı içinde küçük ağaç (çarşı kaldırımları).
static func saksi_agac(my: MY, p: Vector3, rng: RandomNumberGenerator, carp = null) -> void:
	var eski := my.renk
	my.renk = Color(1, 1, 1, 1)
	my.u2.x = 0.0
	my.silindir(p, 0.62, 0.68, 0.55, 8, MY.karo("tas"))
	my.silindir(p + Vector3(0, 0.55, 0), 0.6, 0.6, 0.01, 8, MY.karo("toprak"))
	my.renk = eski
	agac(my, p + Vector3(0, 0.5, 0), rng, "kucuk")
	if carp != null:
		carp.append([p + Vector3(0, 0.4, 0), Vector3(1.2, 0.8, 1.2)])


## Havuzlu çeşme (park ve meydan).
static func cesme(my: MY, p: Vector3, r := 3.0) -> void:
	var eski := my.renk
	my.renk = Color(1, 1, 1, 1)
	my.u2.x = 0.0
	var tas := MY.karo("tas")
	my.silindir(p, r, r, 0.55, 16, tas)
	my.silindir(p + Vector3(0, 0.56, 0), r - 0.25, r - 0.25, 0.01, 16, MY.karo("su"))
	my.silindir(p + Vector3(0, 0.5, 0), 0.35, 0.28, 1.4, 8, tas)
	my.silindir(p + Vector3(0, 1.9, 0), 0.3, 1.0, 0.3, 10, tas)
	my.silindir(p + Vector3(0, 2.21, 0), 0.85, 0.85, 0.01, 10, MY.karo("su"))
	my.silindir(p + Vector3(0, 2.2, 0), 0.12, 0.05, 0.6, 6, tas)
	my.renk = eski


## Saat kulesi (meydanın simgesi). Döndürür yüksekliği.
static func saat_kulesi(my: MY, p: Vector3, carp: Array) -> void:
	var eski := my.renk
	my.renk = Color(0.86, 0.68, 0.5, 1)
	my.u2.x = 0.0
	var tas := MY.karo("tas")
	var sus := MY.karo("sus")
	var siva := MY.karo("sus_renkli")
	my.kutu_tek(p + Vector3(0, 0.6, 0), Vector3(4.2, 1.2, 4.2), tas)
	my.kutu(p + Vector3(0, 6.2, 0), Vector3(3.2, 10.0, 3.2), siva, siva, sus)
	for y: float in [1.25, 5.0, 11.1]:
		my.kutu_tek(p + Vector3(0, y, 0), Vector3(3.5, 0.3, 3.5), sus)
	# saat kademesi
	my.kutu(p + Vector3(0, 12.8, 0), Vector3(3.6, 3.2, 3.6), siva, siva, sus)
	var sy := MY.karo("saat_yuzu")
	for k in 4:
		var t := Transform3D(Basis(Vector3.UP, k * PI / 2.0), Vector3.ZERO)
		var kayit := my.xf
		my.xf = my.xf * Transform3D(Basis(), p) * t
		my.u2.x = 1.0
		my.dortgen(Vector3(-1.2, 11.6, 1.82), Vector3(1.2, 11.6, 1.82), Vector3(1.2, 14.0, 1.82), Vector3(-1.2, 14.0, 1.82), sy)
		my.u2.x = 0.0
		my.xf = kayit
	my.kutu_tek(p + Vector3(0, 14.55, 0), Vector3(4.0, 0.35, 4.0), sus)
	# kubbe ve alem
	my.renk = Color(0.42, 0.5, 0.56, 1)
	my.kure(p + Vector3(0, 14.7, 0), 1.6, Vector3(1, 1.1, 1), 10, 5, MY.karo("sus_renkli"))
	my.renk = Color(1, 1, 1, 1)
	my.silindir(p + Vector3(0, 16.4, 0), 0.06, 0.04, 1.2, 4, MY.karo("metal"))
	my.renk = eski
	carp.append([p + Vector3(0, 7.0, 0), Vector3(4.2, 14.0, 4.2)])


## Simit tezgâhı (kırmızı araba + camlı kutu).
static func simit_tezgahi(my: MY, p: Vector3, aci: float, carp: Array) -> void:
	var kayit := my.xf
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	var eski := my.renk
	my.u2.x = 0.0
	my.renk = Color(0.85, 0.15, 0.12, 1)
	var kirmizi := MY.karo("sus_renkli")
	my.kutu_tek(Vector3(0, 0.75, 0), Vector3(1.4, 0.5, 0.8), kirmizi)
	my.renk = Color(1, 1, 1, 1)
	my.kutu(Vector3(0, 1.3, 0), Vector3(1.2, 0.6, 0.65), MY.karo("vitrin_firin"), MY.karo("cam_duz"), MY.karo("metal"))
	my.renk = Color(0.85, 0.15, 0.12, 1)
	my.kutu_tek(Vector3(0, 1.66, 0), Vector3(1.35, 0.1, 0.8), kirmizi)
	my.renk = Color(1, 1, 1, 1)
	for s: float in [-0.55, 0.55]:
		my.silindir(Vector3(s, 0.0, 0.42), 0.25, 0.25, 0.08, 8, MY.karo("siyah"))
		my.silindir(Vector3(s, 0.0, -0.5), 0.25, 0.25, 0.08, 8, MY.karo("siyah"))
	my.silindir(Vector3(0.75, 0.0, 0), 0.03, 0.03, 0.55, 4, MY.karo("metal"), false)
	my.renk = eski
	my.xf = kayit
	carp.append([p + Vector3(0, 0.8, 0), Vector3(1.6, 1.6, 1.6)])


## Otobüs durağı: çatı, arka cam, tabela.
static func durak(my: MY, p: Vector3, aci: float, carp: Array) -> void:
	var kayit := my.xf
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	var eski := my.renk
	my.renk = Color(1, 1, 1, 1)
	my.u2.x = 0.0
	var met := MY.karo("metal")
	for x: float in [-1.6, 1.6]:
		my.kutu_tek(Vector3(x, 1.25, -0.6), Vector3(0.1, 2.5, 0.1), met)
		my.kutu_tek(Vector3(x, 1.25, 0.6), Vector3(0.1, 2.5, 0.1), met)
	my.kutu(Vector3(0, 2.55, 0), Vector3(3.6, 0.12, 1.5), met, met, MY.karo("beyaz"))
	my.kutu(Vector3(0, 1.4, -0.62), Vector3(3.2, 1.8, 0.05), MY.karo("cam_duz"), met, met)
	my.kutu_tek(Vector3(0, 0.5, -0.35), Vector3(2.6, 0.08, 0.45), MY.karo("ahsap"))
	my.u2.x = 1.0
	my.kutu(Vector3(1.95, 2.25, 0.6), Vector3(0.08, 0.5, 0.5), MY.karo("tabela_market"), met, met)
	my.u2.x = 0.0
	my.renk = eski
	my.xf = kayit
	carp.append([p + Vector3(0, 1.3, -0.6), Vector3(3.4, 2.6, 0.3)])


## Sahil korkuluğu: x0..x1 boyunca z'de; çarpışma kutusu da eklenir.
static func sahil_korkulugu(my: MY, x0: float, x1: float, z: float, carp: Array) -> void:
	var eski := my.renk
	my.renk = Color(1, 1, 1, 1)
	my.u2.x = 0.0
	var met := MY.karo("metal")
	my.kutu_tek(Vector3((x0 + x1) / 2.0, 0.2, z), Vector3(x1 - x0, 0.4, 0.5), MY.karo("tas"))
	my.kutu_tek(Vector3((x0 + x1) / 2.0, 1.15, z), Vector3(x1 - x0, 0.07, 0.08), met)
	my.kutu_tek(Vector3((x0 + x1) / 2.0, 0.75, z), Vector3(x1 - x0, 0.04, 0.05), met)
	var x := x0 + 0.2
	while x < x1:
		my.kutu_tek(Vector3(x, 0.78, z), Vector3(0.06, 0.75, 0.06), met)
		x += 1.6
	my.renk = eski
	carp.append([Vector3((x0 + x1) / 2.0, 1.0, z), Vector3(x1 - x0, 2.0, 0.6)])


## Çay seti: bakır çaydanlık (iki katlı) ve tepside ince belli bardaklar. p: tepsinin ortası.
static func cay_seti(my: MY, p: Vector3, bardak := 4) -> void:
	var eski := my.renk
	my.u2.x = 0.0
	my.renk = Color(0.75, 0.42, 0.2, 1)
	var bakir := MY.karo("sus_renkli")
	my.silindir(p + Vector3(-0.12, 0, 0), 0.11, 0.13, 0.16, 10, bakir)
	my.silindir(p + Vector3(-0.12, 0.16, 0), 0.13, 0.08, 0.06, 10, bakir)
	my.silindir(p + Vector3(-0.12, 0.22, 0), 0.07, 0.08, 0.09, 10, bakir)
	my.silindir(p + Vector3(-0.12, 0.31, 0), 0.08, 0.02, 0.05, 8, bakir)
	my.kutu_tek(p + Vector3(0.0, 0.1, 0), Vector3(0.12, 0.02, 0.02), bakir)
	my.renk = Color(0.8, 0.8, 0.82, 1)
	my.silindir(p + Vector3(0.18, 0, 0), 0.17, 0.17, 0.015, 12, MY.karo("sus_renkli"))
	my.renk = Color(1, 1, 1, 1)
	for i in bardak:
		var a := TAU * i / bardak
		var q := p + Vector3(0.18 + cos(a) * 0.09, 0.015, sin(a) * 0.09)
		my.renk = Color(0.6, 0.15, 0.06, 1)
		my.silindir(q, 0.022, 0.016, 0.035, 6, MY.karo("sus_renkli"), false)
		my.silindir(q + Vector3(0, 0.035, 0), 0.016, 0.026, 0.045, 6, MY.karo("sus_renkli"))
	my.renk = eski


## Raf/dolap: önü atlastaki vitrin karosunun raf kısmı (ürünler boyalı) → tek kutu, dolu görünür.
static func raf(my: MY, m: Vector3, boyut: Vector3, vitrin: String, aci := 0.0) -> void:
	var kayit := my.xf
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), m)
	var eski := my.renk
	my.renk = Color(0.72, 0.55, 0.38, 1)
	my.u2.x = 0.0
	var on := MY.karo_parca(vitrin, 0.06, 0.13, 0.63, 0.85)
	my.kutu(Vector3(0, boyut.y / 2.0, 0), boyut, on, MY.karo("ahsap"), MY.karo("ahsap"))
	my.renk = eski
	my.xf = kayit


## Tavla tahtası (kahvehane masası üstü).
static func tavla(my: MY, p: Vector3, aci := 0.0) -> void:
	var kayit := my.xf
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	var eski := my.renk
	my.renk = Color(0.55, 0.32, 0.16, 1)
	my.kutu_tek(Vector3(0, 0.025, 0), Vector3(0.52, 0.05, 0.36), MY.karo("ahsap"))
	my.renk = Color(0.92, 0.85, 0.7, 1)
	my.kutu_tek(Vector3(-0.13, 0.052, 0), Vector3(0.22, 0.006, 0.3), MY.karo("sus_renkli"))
	my.kutu_tek(Vector3(0.13, 0.052, 0), Vector3(0.22, 0.006, 0.3), MY.karo("sus_renkli"))
	my.renk = eski
	my.xf = kayit


# ------------------------------------------------------------------ cephe ve dükkân önü ayrıntıları
## (Hepsi düz renkli "sus_renkli" karosunu köşe rengiyle boyar; binayla aynı birleşik meshe girer.)

const CICEK_RENK := [Color(0.95, 0.3, 0.45), Color(0.98, 0.85, 0.25), Color(0.9, 0.2, 0.2), Color(0.98, 0.6, 0.8),
	Color(0.75, 0.45, 0.95), Color(1.0, 1.0, 1.0), Color(1.0, 0.55, 0.2)]
const CAMASIR_RENK := [Color(0.95, 0.95, 0.95), Color(0.35, 0.55, 0.85), Color(0.95, 0.45, 0.45), Color(0.98, 0.85, 0.4),
	Color(0.5, 0.75, 0.5), Color(0.9, 0.6, 0.75), Color(0.3, 0.3, 0.4)]


static func _duz(my: MY, m: Vector3, s: Vector3, c: Color) -> void:
	my.renk = Color(c.r, c.g, c.b, 1.0)
	my.kutu_tek(m, s, MY.karo("sus_renkli"))


## Saksıda çiçek: toprak renkli saksı, yeşil yaprak öbeği, üstünde renkli çiçekler. p: saksı tabanı.
static func saksi_cicek(my: MY, p: Vector3, rng: RandomNumberGenerator, boy := 1.0) -> void:
	var eski := my.renk
	my.u2.x = 0.0
	my.renk = Color(0.74, 0.4, 0.24, 1)
	my.silindir(p, 0.13 * boy, 0.17 * boy, 0.24 * boy, 7, MY.karo("sus_renkli"))
	my.renk = Color(0.35 + rng.randf() * 0.15, 0.6 + rng.randf() * 0.15, 0.3, 1)
	my.kure(p + Vector3(0, 0.32 * boy, 0), 0.2 * boy, Vector3(1, 0.75, 1), 5, 3, MY.karo("yaprak"))
	var c: Color = CICEK_RENK[rng.randi() % CICEK_RENK.size()]
	my.renk = Color(c.r, c.g, c.b, 1)
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf()
		my.kutu_tek(p + Vector3(cos(a) * 0.12 * boy, 0.42 * boy, sin(a) * 0.12 * boy), Vector3.ONE * 0.09 * boy, MY.karo("sus_renkli"))
	my.renk = eski


## Pencere önü çiçekliği (yerel: x0..x1 boyunca, z duvar yüzü, y denizlik).
static func pencere_saksisi(my: MY, x0: float, x1: float, y: float, z: float, rng: RandomNumberGenerator) -> void:
	var eski := my.renk
	my.u2.x = 0.0
	var g := x1 - x0
	_duz(my, Vector3((x0 + x1) / 2.0, y + 0.1, z + 0.14), Vector3(g, 0.2, 0.26), Color(0.62, 0.36, 0.22))
	my.renk = Color(0.38, 0.62, 0.3, 1)
	var n := maxi(2, int(g / 0.28))
	my.renk = Color(0.33 + rng.randf() * 0.12, 0.58 + rng.randf() * 0.12, 0.28, 1)
	my.kure(Vector3((x0 + x1) / 2.0, y + 0.25, z + 0.14), 1.0, Vector3(g * 0.52, 0.16, 0.15), 6, 3, MY.karo("yaprak"))
	var c: Color = CICEK_RENK[rng.randi() % CICEK_RENK.size()]
	my.renk = Color(c.r, c.g, c.b, 1)
	for k in n + 1:
		var x := x0 + (k + 0.25) * g / (n + 1)
		my.kutu_tek(Vector3(x, y + 0.36 + rng.randf() * 0.06, z + 0.2 + rng.randf_range(-0.05, 0.05)), Vector3(0.1, 0.1, 0.1), MY.karo("sus_renkli"))
	my.renk = eski


## Klima dış ünitesi (yerel: duvar yüzü z, merkez x,y).
static func klima(my: MY, x: float, y: float, z: float) -> void:
	var eski := my.renk
	my.u2.x = 0.0
	_duz(my, Vector3(x, y, z + 0.16), Vector3(0.72, 0.5, 0.3), Color(0.93, 0.93, 0.9))
	_duz(my, Vector3(x - 0.1, y, z + 0.315), Vector3(0.34, 0.34, 0.02), Color(0.35, 0.36, 0.38))
	_duz(my, Vector3(x - 0.1, y, z + 0.33), Vector3(0.1, 0.1, 0.02), Color(0.75, 0.75, 0.75))
	for k in 3:
		_duz(my, Vector3(x + 0.22, y - 0.12 + k * 0.12, z + 0.315), Vector3(0.16, 0.03, 0.02), Color(0.6, 0.6, 0.6))
	# taşıyıcı ayaklar ve gider borusu
	_duz(my, Vector3(x - 0.28, y - 0.27, z + 0.17), Vector3(0.04, 0.04, 0.34), Color(0.4, 0.4, 0.42))
	_duz(my, Vector3(x + 0.28, y - 0.27, z + 0.17), Vector3(0.04, 0.04, 0.34), Color(0.4, 0.4, 0.42))
	_duz(my, Vector3(x + 0.4, y - 0.15, z + 0.05), Vector3(0.04, 0.5, 0.04), Color(0.88, 0.88, 0.86))
	my.renk = eski


## Uydu çanağı (yerel: taban p, ön yön +Z; yukarı ve öne eğik).
static func uydu_canagi(my: MY, p: Vector3, aci := 0.0) -> void:
	var kayit := my.xf
	var eski := my.renk
	my.u2.x = 0.0
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	_duz(my, Vector3(0, 0.3, 0), Vector3(0.05, 0.6, 0.05), Color(0.45, 0.45, 0.47))
	my.xf = my.xf * Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0, 0.62, 0.05))
	my.renk = Color(0.92, 0.92, 0.9, 1)
	my.kure(Vector3.ZERO, 0.36, Vector3(1, 0.22, 1), 8, 3, MY.karo("sus_renkli"))
	_duz(my, Vector3(0, 0.3, 0), Vector3(0.03, 0.6, 0.03), Color(0.5, 0.5, 0.5))
	_duz(my, Vector3(0, 0.6, 0), Vector3(0.08, 0.08, 0.1), Color(0.3, 0.3, 0.32))
	my.renk = eski
	my.xf = kayit


## Çamaşır ipi ve asılı çamaşırlar (yerel: x0..x1 boyunca, y ip yüksekliği, z).
static func camasir_ipi(my: MY, x0: float, x1: float, y: float, z: float, rng: RandomNumberGenerator) -> void:
	var eski := my.renk
	my.u2.x = 0.0
	_duz(my, Vector3((x0 + x1) / 2.0, y, z), Vector3(x1 - x0, 0.02, 0.02), Color(0.85, 0.85, 0.85))
	var x := x0 + 0.15
	while x < x1 - 0.35:
		var gen := rng.randf_range(0.25, 0.6)
		if x + gen > x1 - 0.1:
			break
		var boy := rng.randf_range(0.3, 0.75)
		var c: Color = CAMASIR_RENK[rng.randi() % CAMASIR_RENK.size()]
		_duz(my, Vector3(x + gen / 2.0, y - boy / 2.0, z), Vector3(gen, boy, 0.02), c)
		x += gen + rng.randf_range(0.06, 0.25)
	my.renk = eski


## Manav tezgâhı: basamaklı tahta sehpa üstünde meyve-sebze kasaları (yerel: p taban ortası, ön +Z).
static func manav_tezgahi(my: MY, p: Vector3, aci: float, rng: RandomNumberGenerator) -> void:
	var kayit := my.xf
	var eski := my.renk
	my.u2.x = 0.0
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	var ah := MY.karo("ahsap")
	my.renk = Color(0.85, 0.7, 0.55, 1)
	my.kutu_tek(Vector3(0, 0.3, -0.1), Vector3(1.3, 0.6, 0.3), ah)
	my.kutu_tek(Vector3(0, 0.15, 0.2), Vector3(1.3, 0.3, 0.3), ah)
	var meyve := [Color(0.85, 0.12, 0.1), Color(1.0, 0.55, 0.1), Color(0.98, 0.85, 0.2), Color(0.45, 0.75, 0.25),
		Color(0.45, 0.2, 0.45), Color(0.95, 0.35, 0.2), Color(0.6, 0.85, 0.35)]
	for sira in 2:
		var y := 0.6 if sira == 0 else 0.3
		var z := -0.1 if sira == 0 else 0.2
		for k in 3:
			var x := -0.43 + k * 0.43
			my.renk = Color(0.78, 0.6, 0.42, 1)
			my.kutu_tek(Vector3(x, y + 0.07, z), Vector3(0.4, 0.14, 0.28), ah)
			var c: Color = meyve[rng.randi() % meyve.size()]
			my.renk = Color(c.r, c.g, c.b, 1)
			my.kure(Vector3(x, y + 0.15, z), 0.2, Vector3(0.9, 0.35, 0.62), 6, 3, MY.karo("yaprak"))
	my.renk = eski
	my.xf = kayit


## Fırın/börekçi önü: örtülü küçük tezgâhta ekmekler ve simit yığını.
static func ekmek_tezgahi(my: MY, p: Vector3, aci: float, rng: RandomNumberGenerator) -> void:
	var kayit := my.xf
	var eski := my.renk
	my.u2.x = 0.0
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	my.renk = Color(0.6, 0.42, 0.28, 1)
	for sx: float in [-0.5, 0.5]:
		for sz: float in [-0.18, 0.18]:
			my.kutu_tek(Vector3(sx, 0.38, sz), Vector3(0.05, 0.76, 0.05), MY.karo("ahsap"))
	_duz(my, Vector3(0, 0.78, 0), Vector3(1.15, 0.05, 0.5), Color(0.95, 0.93, 0.88))
	_duz(my, Vector3(0, 0.66, 0.255), Vector3(1.15, 0.2, 0.01), Color(0.85, 0.25, 0.22))
	for k in 4:
		my.renk = Color(0.82, 0.58, 0.28, 1).darkened(rng.randf() * 0.15)
		my.kure(Vector3(-0.4 + k * 0.2, 0.86, -0.08), 0.12, Vector3(0.6, 0.55, 1.4), 6, 3, MY.karo("sus_renkli"))
	# simit yığını: halkalar küçük kürelerden
	my.renk = Color(0.72, 0.42, 0.2, 1)
	for kat in 3:
		var m := Vector3(0.32, 0.83 + kat * 0.045, 0.08)
		for k in 7:
			var a := TAU * k / 7.0
			my.kure(m + Vector3(cos(a) * 0.09, 0, sin(a) * 0.09), 0.035, Vector3(1, 0.8, 1), 4, 2, MY.karo("sus_renkli"))
	my.renk = eski
	my.xf = kayit


## Kafe/çay ocağı önü: yuvarlak mermer masa, iki hasır tabure, masada çay.
static func kafe_masasi(my: MY, p: Vector3, aci: float) -> void:
	var kayit := my.xf
	var eski := my.renk
	my.u2.x = 0.0
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	my.renk = Color(1, 1, 1, 1)
	my.silindir(Vector3.ZERO, 0.2, 0.2, 0.03, 8, MY.karo("metal"))
	my.silindir(Vector3(0, 0.03, 0), 0.03, 0.03, 0.66, 5, MY.karo("metal"), false)
	my.silindir(Vector3(0, 0.69, 0), 0.32, 0.32, 0.04, 10, MY.karo("beyaz"))
	for sx: float in [-0.55, 0.55]:
		my.renk = Color(0.55, 0.36, 0.2, 1)
		for q in 4:
			var o := Vector3((0.12 if q % 2 == 0 else -0.12), 0.22, (0.12 if q < 2 else -0.12))
			my.kutu_tek(Vector3(sx, 0, 0) + o, Vector3(0.035, 0.44, 0.035), MY.karo("ahsap"))
		_duz(my, Vector3(sx, 0.45, 0), Vector3(0.32, 0.05, 0.32), Color(0.88, 0.75, 0.45))
	my.renk = eski
	cay_seti(my, Vector3(-0.08, 0.73, 0), 2)
	my.xf = kayit


## Berber direği: kırmızı-beyaz çizgili döner silindir (yerel duvara tutturulmuş).
static func berber_diregi(my: MY, p: Vector3) -> void:
	var eski := my.renk
	var eu := my.u2
	my.renk = Color(1, 1, 1, 1)
	my.u2 = Vector2(0.0, (7 + 0.5) / 8.0)
	my.silindir(p, 0.11, 0.11, 0.8, 8, MY.karo("tente"))
	my.u2 = eu
	my.silindir(p + Vector3(0, -0.06, 0), 0.13, 0.13, 0.06, 8, MY.karo("metal"))
	my.silindir(p + Vector3(0, 0.8, 0), 0.13, 0.13, 0.06, 8, MY.karo("metal"))
	my.renk = eski


## Berber koltuğu (CC0 hazır model bulunamadı → koddan): krom ayak, kırmızı deri oturak, sırt ve kafalık,
## kolçaklar, ayaklık. p: taban ortası, ön yön yerel +Z (aci ile döner).
static func berber_koltugu(my: MY, p: Vector3, aci := 0.0) -> void:
	var kayit := my.xf
	var eski := my.renk
	my.u2.x = 0.0
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	var krom := Color(0.78, 0.8, 0.84)
	var deri := Color(0.62, 0.1, 0.1)
	my.renk = Color(krom.r, krom.g, krom.b, 1)
	my.silindir(Vector3.ZERO, 0.32, 0.34, 0.05, 10, MY.karo("sus_renkli"))
	my.silindir(Vector3(0, 0.05, 0), 0.06, 0.06, 0.35, 8, MY.karo("sus_renkli"))
	_duz(my, Vector3(0, 0.42, 0), Vector3(0.6, 0.06, 0.6), krom)
	_duz(my, Vector3(0, 0.52, 0.02), Vector3(0.56, 0.14, 0.56), deri)
	_duz(my, Vector3(0, 0.95, -0.26), Vector3(0.54, 0.78, 0.12), deri)
	_duz(my, Vector3(0, 1.42, -0.27), Vector3(0.28, 0.16, 0.1), deri)
	for s: float in [-1.0, 1.0]:
		_duz(my, Vector3(0.31 * s, 0.72, 0.02), Vector3(0.08, 0.06, 0.5), deri)
		_duz(my, Vector3(0.31 * s, 0.62, 0.2), Vector3(0.04, 0.2, 0.04), krom)
	_duz(my, Vector3(0, 0.25, 0.42), Vector3(0.4, 0.04, 0.2), krom)
	_duz(my, Vector3(0, 0.35, 0.33), Vector3(0.04, 0.2, 0.04), krom)
	my.renk = eski
	my.xf = kayit


## Berber aynası ve tezgâhı (duvara dayalı): ahşap çerçeveli büyük ayna, mermer tezgâh, şişeler, makas, havlu.
static func berber_aynasi(my: MY, p: Vector3, aci := 0.0) -> void:
	var kayit := my.xf
	var eski := my.renk
	my.u2.x = 0.0
	my.xf = my.xf * Transform3D(Basis(Vector3.UP, aci), p)
	my.renk = Color(0.55, 0.36, 0.22, 1)
	my.kutu_tek(Vector3(0, 0.42, 0.22), Vector3(1.5, 0.84, 0.44), MY.karo("ahsap"))
	_duz(my, Vector3(0, 0.86, 0.23), Vector3(1.56, 0.04, 0.48), Color(0.93, 0.92, 0.9))
	my.renk = Color(0.55, 0.36, 0.22, 1)
	my.kutu_tek(Vector3(0, 1.65, 0.03), Vector3(1.3, 1.3, 0.06), MY.karo("ahsap"))
	my.renk = Color(1, 1, 1, 1)
	my.u2.x = 0.0
	_duz(my, Vector3(0, 1.65, 0.065), Vector3(1.14, 1.14, 0.02), Color(0.72, 0.84, 0.9))
	_duz(my, Vector3(-0.25, 1.85, 0.078), Vector3(0.08, 0.5, 0.01), Color(0.92, 0.96, 1.0))
	var sise := [Color(0.2, 0.55, 0.3), Color(0.75, 0.55, 0.15), Color(0.2, 0.35, 0.7), Color(0.9, 0.9, 0.9)]
	for k in 4:
		my.renk = Color(sise[k].r, sise[k].g, sise[k].b, 1)
		my.silindir(Vector3(-0.6 + k * 0.12, 0.88, 0.36), 0.035, 0.035, 0.18 + (k % 2) * 0.06, 6, MY.karo("sus_renkli"))
	_duz(my, Vector3(0.45, 0.9, 0.3), Vector3(0.36, 0.04, 0.26), Color(0.95, 0.95, 0.95))
	_duz(my, Vector3(0.1, 0.885, 0.32), Vector3(0.16, 0.015, 0.03), Color(0.75, 0.77, 0.8))
	my.renk = eski
	my.xf = kayit
