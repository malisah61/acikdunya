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
