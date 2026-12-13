extends RefCounted
## Şehir parçası üretici (60×60 m): zemin, yollar, kaldırımlar, binalar, sokak eşyaları, park edilmiş arabalar.
## uret(cx, cz) SAF fonksiyondur: arka plan iş parçacığında çalışır, sahneye ana iş parçacığı ekler (akis.gd).

const H := preload("res://betikler/sehir/harita.gd")
const MY := preload("res://betikler/sehir/mesh_yapici.gd")
const BINA := preload("res://betikler/sehir/bina_yapici.gd")
const ESYA := preload("res://betikler/sehir/sokak_esyasi.gd")
const KAYNAK := preload("res://betikler/sehir/kaynaklar.gd")
const ATLAS := preload("res://betikler/sehir/atlas_harita.gd")

const CARSI_DUKKAN := ["firin", "kuyumcu", "berber", "terzi", "emlakci", "kirtasiye", "eczane", "manav", "kasap",
	"pastane", "lokanta", "cay_ocagi", "kafe", "saatci", "ayakkabici", "borekci", "kuafor", "kitapci"]
const MAHALLE_DUKKAN := ["bakkal", "market", "berber", "kuafor", "eczane", "kirtasiye", "firin", "manav", "emlakci", "cay_ocagi", "borekci"]
const SAHIL_DUKKAN := ["balikci", "lokanta", "cay_ocagi", "kafe", "pastane", "borekci", "balikci"]
const PENCERELER := ["pencere_a", "pencere_b", "pencere_c", "pencere_f", "pencere_g", "pencere_a2"]
const ARABALAR := ["araba_hatchback", "araba_sedan", "araba_stationwagon", "taksi", "araba_sedan", "araba_hatchback", "araba_stationwagon"]
## Zemin türleri (zemin_atlas hücreleri) ve metre başına tekrar
const Z := {"asfalt": [0, 0.22], "arnavut": [1, 0.42], "tas": [2, 0.4], "cimen": [3, 0.32], "parke": [4, 0.85],
	"kaldirim": [5, 0.3], "kum": [6, 0.2], "toprak": [7, 0.25], "beton": [8, 0.2], "karo": [9, 0.35]}


static func uret(cx: int, cz: int) -> Dictionary:
	var tur := H.tur(cx, cz)
	var s := {"cx": cx, "cz": cz, "tur": tur, "bina": MY.new(), "zemin": MY.new(), "kaykit": {}, "carp": [],
		"lambalar": [], "esnaf": []}
	if tur == "deniz":
		return s
	var rng := RandomNumberGenerator.new()
	rng.seed = cx * 7919 + cz * 104729 + 61 * 1000003
	var x0 := cx * H.PARCA
	var z0 := cz * H.PARCA
	_taban(s, tur, x0, z0)
	_yollar(s, cx, cz, tur, rng)
	match tur:
		"carsi":
			_carsi(s, x0, z0, rng)
		"mahalle":
			_mahalle(s, x0, z0, rng, false)
		"yesil":
			_mahalle(s, x0, z0, rng, true)
		"sanayi":
			_sanayi(s, x0, z0, rng)
		"park":
			_park(s, x0, z0, rng)
		"meydan":
			_meydan(s, x0, z0, rng)
		"sahil":
			_sahil(s, cx, x0, z0, rng)
		"orman":
			_orman(s, x0, z0, rng)
	return s


# ------------------------------------------------------------------ yardımcılar
static func _zq(s: Dictionary, tur: String, x0: float, z0: float, x1: float, z1: float, y: float, ton := Color.WHITE) -> void:
	var my: MY = s["zemin"]
	my.renk = ton
	my.u2 = Vector2(Z[tur][0], Z[tur][1])
	my.zemin(minf(x0, x1), minf(z0, z1), maxf(x0, x1), maxf(z0, z1), y)


## Bordür (kaldırım kenarı dikey yüzü), yüz yola bakar.
static func _bordur(s: Dictionary, a: Vector3, b: Vector3, tur: String) -> void:
	var my: MY = s["zemin"]
	my.renk = Color(0.85, 0.85, 0.85)
	my.u2 = Vector2(Z[tur][0], Z[tur][1])
	my.dortgen(a, b, b + Vector3(0, 0.09, 0), a + Vector3(0, 0.09, 0), Rect2())


static func _kaykit(s: Dictionary, ad: String, konum: Vector3, aci: float, carp := true) -> void:
	var d: Dictionary = KAYNAK.modeller.get(ad, {})
	if d.is_empty():
		return
	var p: String = d["paket"]
	if not s["kaykit"].has(p):
		s["kaykit"][p] = MY.new()
	var t := Transform3D(Basis(Vector3.UP, aci), konum)
	s["kaykit"][p].ekle_dizi(d, t)
	if carp:
		var ab: AABB = d["aabb"]
		var b := Basis(Vector3.UP, aci)
		var boyut := (b * ab.size).abs()
		var m := t * ab.get_center()
		s["carp"].append([m, boyut])


static func _lamba(s: Dictionary, p: Vector3) -> void:
	var f := ESYA.lamba(s["bina"], p)
	s["lambalar"].append(f)
	s["carp"].append([p + Vector3(0, 1.5, 0), Vector3(0.35, 3.0, 0.35)])


static func _duvar_rengi(rng: RandomNumberGenerator) -> Color:
	return KAYNAK.DUVAR[rng.randi() % KAYNAK.DUVAR.size()]


# ------------------------------------------------------------------ zemin
static func _taban(s: Dictionary, tur: String, x0: float, z0: float) -> void:
	var z := "cimen"
	match tur:
		"carsi":
			z = "kaldirim"
		"meydan":
			z = "karo"
		"sanayi":
			z = "beton"
		"sahil":
			z = "cimen"
	_zq(s, z, x0, z0, x0 + H.PARCA, z0 + H.PARCA, 0.0, Color(0.8, 0.86, 0.74) if z == "cimen" else Color.WHITE)


# ------------------------------------------------------------------ yollar, kaldırımlar, lambalar
static func _yollar(s: Dictionary, cx: int, cz: int, tur: String, rng: RandomNumberGenerator) -> void:
	var x0 := cx * H.PARCA
	var z0 := cz * H.PARCA
	var my: MY = s["bina"]
	# --- batı (kuzey-güney) yol
	if H.yol_bati(cx, cz):
		var komsu := H.tur(cx - 1, cz)
		var arn := H.yol_arnavut(tur, komsu)
		var zs := z0 + 55.0
		if tur == "sahil" or komsu == "sahil":
			zs = z0 + 18.0
		_zq(s, "arnavut" if arn else "asfalt", x0 - 5.0, z0 + 5.0, x0 + 5.0, zs, 0.012)
		for sx: float in [-1.0, 1.0]:
			_zq(s, "tas", x0 + sx * 5.0, z0 + 5.0, x0 + sx * 8.0, zs, 0.09)
			if sx < 0:
				_bordur(s, Vector3(x0 - 5.0, 0, zs), Vector3(x0 - 5.0, 0, z0 + 5.0), "tas")
			else:
				_bordur(s, Vector3(x0 + 5.0, 0, z0 + 5.0), Vector3(x0 + 5.0, 0, zs), "tas")
		if not arn:
			_seritler(my, Vector3(x0, 0.03, z0 + 7.0), Vector3(0, 0, 1), zs - z0 - 9.0)
		_kaldirim_esyasi(s, rng, Vector3(x0, 0, z0), Vector3(0, 0, 1), Vector3(1, 0, 0), zs - z0, tur, komsu)
	# --- kuzey (doğu-batı) yol
	if H.yol_kuzey(cx, cz):
		var komsu := H.tur(cx, cz - 1)
		var arn := H.yol_arnavut(tur, komsu)
		_zq(s, "arnavut" if arn else "asfalt", x0 + 5.0, z0 - 5.0, x0 + 55.0, z0 + 5.0, 0.012)
		for sz: float in [-1.0, 1.0]:
			_zq(s, "tas", x0 + 5.0, z0 + sz * 5.0, x0 + 55.0, z0 + sz * 8.0, 0.09)
			if sz < 0:
				_bordur(s, Vector3(x0 + 5.0, 0, z0 - 5.0), Vector3(x0 + 55.0, 0, z0 - 5.0), "tas")
			else:
				_bordur(s, Vector3(x0 + 55.0, 0, z0 + 5.0), Vector3(x0 + 5.0, 0, z0 + 5.0), "tas")
		if not arn:
			_seritler(my, Vector3(x0 + 7.0, 0.03, z0), Vector3(1, 0, 0), 46.0)
		_kaldirim_esyasi(s, rng, Vector3(x0, 0, z0), Vector3(1, 0, 0), Vector3(0, 0, 1), 60.0, tur, komsu)
	# --- kavşak
	if H.kavsak(cx, cz):
		var arn := H.yol_arnavut(tur, H.tur(cx - 1, cz - 1))
		_zq(s, "arnavut" if arn else "asfalt", x0 - 5.0, z0 - 5.0, x0 + 5.0, z0 + 5.0, 0.012)
		for k in 4:
			var sx := -1.0 if k % 2 == 0 else 1.0
			var sz := -1.0 if k < 2 else 1.0
			_zq(s, "tas", x0 + sx * 5.0, z0 + sz * 5.0, x0 + sx * 8.0, z0 + sz * 8.0, 0.09)
		if not arn:
			var kollar := [H.yol_kuzey(cx, cz), H.yol_kuzey(cx - 1, cz), H.yol_bati(cx, cz), H.yol_bati(cx, cz - 1)]
			_yaya_gecidi(my, x0, z0, kollar)


## Asfaltta kesik orta şerit çizgileri.
static func _seritler(my: MY, bas: Vector3, yon: Vector3, uzun: float) -> void:
	my.renk = Color(1, 1, 1, 1)
	my.u2 = Vector2.ZERO
	var r := MY.karo("beyaz")
	var t := 1.0
	while t < uzun - 2.0:
		var a := bas + yon * t
		var b := bas + yon * (t + 2.4)
		var yan := Vector3(absf(yon.z), 0, absf(yon.x)) * 0.08
		var p0 := Vector3(minf(a.x, b.x), 0, minf(a.z, b.z)) - yan
		var p1 := Vector3(maxf(a.x, b.x), 0, maxf(a.z, b.z)) + yan
		my.yatay(p0.x, p0.z, p1.x, p1.z, bas.y, r)
		t += 5.0


## Kavşağın dört koluna yaya geçidi (zebra).
static func _yaya_gecidi(my: MY, x0: float, z0: float, kollar: Array) -> void:
	my.renk = Color(1, 1, 1, 1)
	my.u2 = Vector2.ZERO
	var r := MY.karo("beyaz")
	for k in 4:
		if not kollar[k]:
			continue
		for i in 8:
			var o := -4.2 + i * 1.15
			match k:
				0:   # doğu kolu (x0+5..+8.5)
					my.dortgen(Vector3(x0 + 5.6, 0.03, z0 + o + 0.55), Vector3(x0 + 8.4, 0.03, z0 + o + 0.55), Vector3(x0 + 8.4, 0.03, z0 + o), Vector3(x0 + 5.6, 0.03, z0 + o), r)
				1:   # batı kolu
					my.dortgen(Vector3(x0 - 8.4, 0.03, z0 + o + 0.55), Vector3(x0 - 5.6, 0.03, z0 + o + 0.55), Vector3(x0 - 5.6, 0.03, z0 + o), Vector3(x0 - 8.4, 0.03, z0 + o), r)
				2:   # güney kolu
					my.dortgen(Vector3(x0 + o, 0.03, z0 + 8.4), Vector3(x0 + o + 0.55, 0.03, z0 + 8.4), Vector3(x0 + o + 0.55, 0.03, z0 + 5.6), Vector3(x0 + o, 0.03, z0 + 5.6), r)
				3:   # kuzey kolu
					my.dortgen(Vector3(x0 + o, 0.03, z0 - 5.6), Vector3(x0 + o + 0.55, 0.03, z0 - 5.6), Vector3(x0 + o + 0.55, 0.03, z0 - 8.4), Vector3(x0 + o, 0.03, z0 - 8.4), r)


## Yol boyunca kaldırım eşyaları: lambalar, ağaçlar/saksılar, banklar, çöp kutuları, park etmiş arabalar.
## o: yol başı (kavşak), yon: yol boyu, yan: yolun sağa doğru dik yönü, uzun: yol boyu metre.
static func _kaldirim_esyasi(s: Dictionary, rng: RandomNumberGenerator, o: Vector3, yon: Vector3, yan: Vector3, uzun: float, t1: String, t2: String) -> void:
	var carsi := t1 == "carsi" or t2 == "carsi" or t1 == "meydan" or t2 == "meydan"
	var mahalle := t1 == "mahalle" or t2 == "mahalle" or t1 == "yesil" or t2 == "yesil" or t1 == "sanayi" or t2 == "sanayi"
	# lambalar: iki yanda, 20 m arayla, karşılıklı kaydırmalı
	for i in 3:
		var t := 12.0 + i * 20.0
		if t > uzun - 6.0:
			break
		var sy := 1.0 if i % 2 == 0 else -1.0
		_lamba(s, o + yon * t + yan * (5.6 * sy))
	# ağaçlar / saksılar
	var t := 22.0
	while t < uzun - 8.0:
		for sy: float in [-1.0, 1.0]:
			if rng.randf() < (0.8 if carsi else 0.55):
				var p := o + yon * (t + rng.randf_range(-1.0, 1.0)) + yan * (5.9 * sy)
				if carsi:
					ESYA.saksi_agac(s["bina"], p, rng, s["carp"])
				else:
					ESYA.agac(s["bina"], p, rng, "yuvarlak", s["carp"])
		t += 20.0
	# bank ve çöp kutusu (çarşıda daha sık)
	if rng.randf() < (0.7 if carsi else 0.3):
		var sy := 1.0 if rng.randf() < 0.5 else -1.0
		var p := o + yon * rng.randf_range(16.0, uzun - 16.0) + yan * (7.3 * sy)
		_kaykit(s, "bank", p, atan2(yon.x, yon.z) + PI / 2.0 + (PI if sy > 0 else 0.0))
	if rng.randf() < 0.35:
		var sy := 1.0 if rng.randf() < 0.5 else -1.0
		_kaykit(s, "yangin_musluk", o + yon * rng.randf_range(10.0, uzun - 10.0) + yan * (5.5 * sy), 0.0)
	# park etmiş arabalar (mahalle ve sanayi sokaklarında, kaldırım kenarında)
	if mahalle and not carsi:
		var a := 12.0
		while a < uzun - 10.0:
			for sy: float in [-1.0, 1.0]:
				if rng.randf() < 0.42:
					var p := o + yon * a + yan * (3.75 * sy)
					var aci := atan2(yon.x, yon.z) + (0.0 if sy > 0 else PI)
					_kaykit(s, ARABALAR[rng.randi() % ARABALAR.size()], p, aci)
			a += rng.randf_range(6.0, 9.0)
	elif carsi and rng.randf() < 0.5:
		var sy := 1.0 if rng.randf() < 0.5 else -1.0
		_kaykit(s, "taksi", o + yon * rng.randf_range(15.0, uzun - 15.0) + yan * (3.75 * sy), atan2(yon.x, yon.z))


# ------------------------------------------------------------------ bina sıraları
## Bir sıra bina dizer. bas: sıranın sol ucu (yerel -X), yonv: sıra boyunca dünya yönü (yerel +X),
## n: cephe normali, uzun: sıra uzunluğu, derin: bina derinliği. ayar: semt ayarları.
static func _sira(s: Dictionary, rng: RandomNumberGenerator, bas: Vector3, yonv: Vector3, n: Vector3, yon: int, uzun: float, derin: float, ayar: Dictionary) -> void:
	var liste := []
	var x := 0.0
	while x < uzun - 3.0:
		var w := rng.randf_range(ayar["wmin"], ayar["wmax"])
		if uzun - (x + w) < ayar["wmin"] and ayar["bitisik"]:
			w = uzun - x
		if x + w > uzun:
			break
		var m := bas + yonv * (x + w / 2.0) - n * (derin / 2.0)
		var p := {"x": m.x, "z": m.z, "w": w, "d": derin, "yon": yon, "tohum": rng.randi(),
			"kat": rng.randi_range(ayar["kmin"], ayar["kmax"]), "duvar": _duvar_rengi(rng), "ikinci": rng.randi() % 8,
			"pencere": PENCERELER[rng.randi() % PENCERELER.size()], "pencere2": PENCERELER[rng.randi() % PENCERELER.size()],
			"cumba": rng.randf() < ayar["cumba"], "balkon": rng.randf() < ayar["balkon"], "tente": rng.randf() < ayar["tente"],
			"cati": "kiremit" if rng.randf() < ayar["kiremit"] else "duz", "sanayi": ayar.get("sanayi", false)}
		var dukkanlar: Array = ayar["dukkanlar"]
		if not dukkanlar.is_empty() and rng.randf() < ayar["dukkan"]:
			p["dukkan"] = dukkanlar[rng.randi() % dukkanlar.size()]
		if ayar.get("zb", 0.0) > 0.0:
			p["zb"] = ayar["zb"]
		liste.append(p)
		x += w + (0.0 if ayar["bitisik"] else rng.randf_range(ayar["bmin"], ayar["bmax"]))
	for i in liste.size():
		liste[i]["sol_bitisik"] = ayar["bitisik"] and i > 0
		liste[i]["sag_bitisik"] = ayar["bitisik"] and i < liste.size() - 1
		var once: int = s["esnaf"].size()
		BINA.bina(s["bina"], liste[i], s["carp"], s["esnaf"])
		for k in range(once, s["esnaf"].size()):
			_dukkan_onu(s, rng, s["esnaf"][k], liste[i]["w"])


## Dükkân önüne taşan mallar ve süsler (çay ocağı gibi canlı sokak): manav kasaları, fırın tezgâhı,
## kafe masası, berber direği, kapı önü saksıları. e: [esnaf noktası (cepheden 1,1 m), cephe normali, dükkân türü].
static func _dukkan_onu(s: Dictionary, _rng: RandomNumberGenerator, e: Array, w: float) -> void:
	# ayrı rastgele sayı (bina yerleşimi değişmesin): dükkânın konumundan
	var rng := RandomNumberGenerator.new()
	rng.seed = int(e[0].x * 131.0) * 7 + int(e[0].z * 173.0)
	var n: Vector3 = e[1]
	var tur: String = e[2]
	var duvar: Vector3 = e[0] - n * 1.1
	var boy := n.cross(Vector3.UP)
	var aci := atan2(n.x, n.z)
	var my: MY = s["bina"]
	var yan := clampf(w * 0.5 - 1.2, 1.2, 2.6)
	var sy := 1.0 if rng.randf() < 0.5 else -1.0
	match tur:
		"manav":
			for k: float in [-1.0, 1.0]:
				var q := duvar + n * 0.42 + boy * (yan * k)
				ESYA.manav_tezgahi(my, q, aci, rng)
				s["carp"].append([q + Vector3(0, 0.4, 0), (Basis(Vector3.UP, aci) * Vector3(1.3, 0.8, 0.6)).abs()])
		"firin", "borekci", "pastane":
			var q := duvar + n * 0.4 + boy * (yan * sy)
			ESYA.ekmek_tezgahi(my, q, aci, rng)
			s["carp"].append([q + Vector3(0, 0.45, 0), (Basis(Vector3.UP, aci) * Vector3(1.2, 0.9, 0.55)).abs()])
		"kafe", "cay_ocagi", "kahvehane", "lokanta":
			var q := duvar + n * 0.5 + boy * (yan * sy)
			ESYA.kafe_masasi(my, q, aci + PI / 2.0)
			s["carp"].append([q + Vector3(0, 0.4, 0), (Basis(Vector3.UP, aci) * Vector3(1.5, 0.8, 0.7)).abs()])
		"berber", "kuafor":
			ESYA.berber_diregi(my, duvar + n * 0.16 + boy * (yan * sy) + Vector3(0, 1.75, 0))
		_:
			pass
	# kapı yanında saksı (her dükkânda değil)
	if rng.randf() < 0.45 and tur != "manav":
		ESYA.saksi_cicek(my, duvar + n * 0.25 + boy * (yan * -sy), rng, 1.6)


## Parçanın dört kenarına (sokaklara bakan) bina sıraları. derinlikler: [güney, kuzey, doğu, batı]
static func _dort_sira(s: Dictionary, rng: RandomNumberGenerator, x0: float, z0: float, ayar: Dictionary, derin: float, yanlar := true) -> void:
	var a := x0 + 8.0
	var b := x0 + 52.0
	var c := z0 + 8.0
	var d := z0 + 52.0
	# güney sıra: cephe +Z (z = d)
	_sira(s, rng, Vector3(a, 0, d), Vector3(1, 0, 0), Vector3(0, 0, 1), 0, b - a, derin, ayar)
	# kuzey sıra: cephe -Z (z = c), yerel +X = dünya -X
	_sira(s, rng, Vector3(b, 0, c), Vector3(-1, 0, 0), Vector3(0, 0, -1), 2, b - a, derin, ayar)
	if yanlar:
		# doğu sıra: cephe +X (x = b), yerel +X = dünya -Z; kuzey/güney sıraların arası
		_sira(s, rng, Vector3(b, 0, d - derin), Vector3(0, 0, -1), Vector3(1, 0, 0), 1, (d - c) - 2.0 * derin, derin, ayar)
		# batı sıra: cephe -X (x = a), yerel +X = dünya +Z
		_sira(s, rng, Vector3(a, 0, c + derin), Vector3(0, 0, 1), Vector3(-1, 0, 0), 3, (d - c) - 2.0 * derin, derin, ayar)


# ------------------------------------------------------------------ semtler
static func _carsi(s: Dictionary, x0: float, z0: float, rng: RandomNumberGenerator) -> void:
	var ayar := {"wmin": 6.0, "wmax": 9.5, "kmin": 3, "kmax": 5, "bitisik": true, "cumba": 0.5, "balkon": 0.0,
		"tente": 0.65, "kiremit": 0.45, "dukkan": 0.95, "dukkanlar": CARSI_DUKKAN, "zb": 3.9}
	_dort_sira(s, rng, x0, z0, ayar, 11.0)
	# iç avlu: birkaç ağaç
	for i in 3:
		ESYA.agac(s["bina"], Vector3(x0 + rng.randf_range(22, 38), 0, z0 + rng.randf_range(22, 38)), rng, "yuvarlak", s["carp"])


static func _mahalle(s: Dictionary, x0: float, z0: float, rng: RandomNumberGenerator, yesil: bool) -> void:
	var ayar := {"wmin": 10.0, "wmax": 14.5, "kmin": 3, "kmax": 6, "bitisik": false, "bmin": 2.0, "bmax": 5.0,
		"cumba": 0.25, "balkon": 0.65, "tente": 0.5, "kiremit": 0.5, "dukkan": 0.3, "dukkanlar": MAHALLE_DUKKAN}
	var derin := 11.0
	if yesil:
		ayar = {"wmin": 8.0, "wmax": 10.0, "kmin": 2, "kmax": 3, "bitisik": false, "bmin": 5.0, "bmax": 8.0,
			"cumba": 0.35, "balkon": 0.5, "tente": 0.0, "kiremit": 0.9, "dukkan": 0.05, "dukkanlar": ["bakkal"], "zb": 3.2}
		derin = 9.0
	_dort_sira(s, rng, x0, z0, ayar, derin, rng.randf() < 0.6)
	# avlu: ağaçlar, çalılar, park etmiş arabalar, konteyner
	var ic0 := Vector2(x0 + 8.0 + derin + 2.0, z0 + 8.0 + derin + 2.0)
	var ic1 := Vector2(x0 + 52.0 - derin - 2.0, z0 + 52.0 - derin - 2.0)
	for i in (6 if yesil else 4):
		var p := Vector3(rng.randf_range(ic0.x, ic1.x), 0, rng.randf_range(ic0.y, ic1.y))
		ESYA.agac(s["bina"], p, rng, "servi" if rng.randf() < 0.25 else "yuvarlak", s["carp"])
	for i in 3:
		_kaykit(s, "cali", Vector3(rng.randf_range(ic0.x, ic1.x), 0, rng.randf_range(ic0.y, ic1.y)), rng.randf() * TAU, false)
	if not yesil and rng.randf() < 0.6:
		_kaykit(s, "cop_konteyner", Vector3(rng.randf_range(ic0.x, ic1.x), 0, ic1.y), 0.0)


static func _sanayi(s: Dictionary, x0: float, z0: float, rng: RandomNumberGenerator) -> void:
	var ayar := {"wmin": 13.0, "wmax": 19.0, "kmin": 1, "kmax": 2, "bitisik": false, "bmin": 3.0, "bmax": 6.0,
		"cumba": 0.0, "balkon": 0.0, "tente": 0.0, "kiremit": 0.0, "dukkan": 0.6, "dukkanlar": ["oto_tamir"], "sanayi": true, "zb": 4.6}
	_dort_sira(s, rng, x0, z0, ayar, 14.0, false)
	for i in 5:
		_kaykit(s, "koli", Vector3(rng.randf_range(x0 + 14, x0 + 46), 0, rng.randf_range(z0 + 24, z0 + 36)), rng.randf() * TAU)
	for i in 3:
		_kaykit(s, ARABALAR[rng.randi() % ARABALAR.size()], Vector3(x0 + 16 + i * 9.0, 0, z0 + 30), PI / 2.0)
	_kaykit(s, "cop_konteyner", Vector3(x0 + 44, 0, z0 + 30), 0.0)


static func _park(s: Dictionary, x0: float, z0: float, rng: RandomNumberGenerator) -> void:
	var m := Vector3(x0 + 30.0, 0, z0 + 30.0)
	_zq(s, "toprak", x0 + 8, z0 + 28, x0 + 52, z0 + 32, 0.02)
	_zq(s, "toprak", x0 + 28, z0 + 8, x0 + 32, z0 + 52, 0.021)
	_zq(s, "karo", m.x - 5.5, m.z - 5.5, m.x + 5.5, m.z + 5.5, 0.025)
	ESYA.cesme(s["bina"], m, 3.2)
	s["carp"].append([m + Vector3(0, 0.6, 0), Vector3(6.4, 1.2, 6.4)])
	for k in 4:
		var a := k * PI / 2.0
		var yon := Vector3(sin(a), 0, cos(a))
		_kaykit(s, "bank", m + yon * 6.8, a + PI)
		_lamba(s, m + yon * 13.0 + Vector3(yon.z, 0, -yon.x) * 2.6)
	var turler := ["cinar", "yuvarlak", "servi", "yuvarlak"]
	for i in 16:
		var p := Vector3(x0 + rng.randf_range(10, 50), 0, z0 + rng.randf_range(10, 50))
		if absf(p.x - m.x) < 4.5 or absf(p.z - m.z) < 4.5:
			continue
		ESYA.agac(s["bina"], p, rng, turler[rng.randi() % 4], s["carp"])
	for i in 6:
		var p := Vector3(x0 + rng.randf_range(10, 50), 0, z0 + rng.randf_range(10, 50))
		if absf(p.x - m.x) < 3.5 or absf(p.z - m.z) < 3.5:
			continue
		_kaykit(s, "cali", p, rng.randf() * TAU, false)
	# çay bahçesi köşesi
	var cb := Vector3(x0 + 42, 0, z0 + 42)
	_zq(s, "beton", cb.x - 6, cb.z - 6, cb.x + 7, cb.z + 7, 0.022)
	for i in 4:
		var p := cb + Vector3((i % 2) * 5.0 - 2.5, 0, (i / 2) * 5.0 - 2.5)
		_kaykit(s, "yuvarlak_masa", p, 0.0)
		for k in 2:
			_kaykit(s, "sandalye", p + Vector3(0, 0, -1.0 if k == 0 else 1.0), 0.0 if k == 1 else PI, false)


static func _meydan(s: Dictionary, x0: float, z0: float, rng: RandomNumberGenerator) -> void:
	var ayar := {"wmin": 6.5, "wmax": 9.5, "kmin": 3, "kmax": 5, "bitisik": true, "cumba": 0.6, "balkon": 0.0,
		"tente": 0.7, "kiremit": 0.6, "dukkan": 1.0, "dukkanlar": ["cay_ocagi", "pastane", "kafe", "lokanta", "kuyumcu", "borekci", "kitapci"], "zb": 3.9}
	# kuzey kenarda meydana bakan (güneye cepheli) sıra
	_sira(s, rng, Vector3(x0 + 8.0, 0, z0 + 20.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 0, 44.0, 12.0, ayar)
	var m := Vector3(x0 + 30.0, 0, z0 + 36.0)
	ESYA.saat_kulesi(s["bina"], m, s["carp"])
	for k in 4:
		var a := k * PI / 2.0 + PI / 4.0
		var p := m + Vector3(sin(a), 0, cos(a)) * 9.0
		ESYA.saksi_agac(s["bina"], p, rng, s["carp"])
		_kaykit(s, "bank", m + Vector3(sin(a + 0.5), 0, cos(a + 0.5)) * 8.0, a + 0.5 + PI)
	for k in 4:
		var a := k * PI / 2.0
		_lamba(s, m + Vector3(sin(a), 0, cos(a)) * 13.5)
	ESYA.simit_tezgahi(s["bina"], m + Vector3(-11, 0, 9), 0.3, s["carp"])
	ESYA.cesme(s["bina"], Vector3(x0 + 46, 0, z0 + 46), 2.0)
	s["carp"].append([Vector3(x0 + 46, 0.6, z0 + 46), Vector3(4.0, 1.2, 4.0)])


static func _sahil(s: Dictionary, cx: int, x0: float, z0: float, rng: RandomNumberGenerator) -> void:
	var ayar := {"wmin": 7.0, "wmax": 11.0, "kmin": 2, "kmax": 3, "bitisik": false, "bmin": 1.0, "bmax": 3.0,
		"cumba": 0.3, "balkon": 0.4, "tente": 0.85, "kiremit": 0.5, "dukkan": 0.85, "dukkanlar": SAHIL_DUKKAN, "zb": 3.6}
	# kordona (denize) bakan sıra
	_sira(s, rng, Vector3(x0 + 8.0, 0, z0 + 20.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 0, 44.0, 12.0, ayar)
	# kordon: taş döşeme, lambalar, banklar, ağaçlar, korkuluk
	_zq(s, "kaldirim", x0, z0 + 20.0, x0 + H.PARCA, z0 + H.PARCA, 0.02)
	_zq(s, "kum", x0, z0 + 57.0, x0 + H.PARCA, z0 + H.PARCA, 0.025)
	for i in 3:
		var x := x0 + 10.0 + i * 20.0
		_lamba(s, Vector3(x, 0, z0 + 44.0))
		_kaykit(s, "bank", Vector3(x + 6.0, 0, z0 + 54.0), 0.0)
		ESYA.agac(s["bina"], Vector3(x + 10.0, 0, z0 + 36.0), rng, "yuvarlak" if i % 2 == 0 else "servi", s["carp"])
	# kafe masaları
	for i in 4:
		var p := Vector3(x0 + 12.0 + i * 10.0 + rng.randf_range(-1, 1), 0, z0 + 25.5)
		_kaykit(s, "yuvarlak_masa", p, 0.0)
		_kaykit(s, "sandalye", p + Vector3(-1.0, 0, 0), PI / 2.0, false)
		_kaykit(s, "sandalye", p + Vector3(1.0, 0, 0), -PI / 2.0, false)
	if rng.randf() < 0.6:
		ESYA.simit_tezgahi(s["bina"], Vector3(x0 + rng.randf_range(15, 45), 0, z0 + 48.0), rng.randf() * 0.6, s["carp"])
	# korkuluk (iskelenin olduğu parçada orta boşluk)
	if cx == 0:
		ESYA.sahil_korkulugu(s["bina"], x0, x0 + 26.5, z0 + 59.6, s["carp"])
		ESYA.sahil_korkulugu(s["bina"], x0 + 33.5, x0 + H.PARCA, z0 + 59.6, s["carp"])
		_iskele(s, Vector3(x0 + 30.0, 0, z0 + H.PARCA))
	else:
		ESYA.sahil_korkulugu(s["bina"], x0, x0 + H.PARCA, z0 + 59.6, s["carp"])


## Vapur iskelesi (vapurun kendisi sahil_canli.gd: gelip gider).
static func _iskele(s: Dictionary, p: Vector3) -> void:
	var my: MY = s["bina"]
	my.renk = Color(1, 1, 1, 1)
	my.u2 = Vector2.ZERO
	var ah := MY.karo("ahsap")
	my.renk = Color(0.75, 0.6, 0.45)
	my.kutu_tek(p + Vector3(0, 0.0, 22.0), Vector3(7.0, 0.2, 44.0), ah)
	my.renk = Color(1, 1, 1, 1)
	for z in range(4, 44, 8):
		for sx: float in [-3.3, 3.3]:
			my.silindir(p + Vector3(sx, -1.5, z), 0.2, 0.2, 2.0, 6, MY.karo("govde"))
	for sx: float in [-3.45, 3.45]:
		my.kutu_tek(p + Vector3(sx, 1.0, 22.0), Vector3(0.12, 0.08, 44.0), MY.karo("metal"))
		s["carp"].append([p + Vector3(sx, 1.0, 22.0), Vector3(0.4, 2.0, 44.0)])
	s["carp"].append([p + Vector3(0, 1.0, 44.2), Vector3(7.0, 2.0, 0.4)])
	_lamba(s, p + Vector3(-3.0, 0.25, 14.0))
	_lamba(s, p + Vector3(3.0, 0.25, 34.0))
	# vapur: sahil_canli.gd (iskeleye gelip gider)


static func _orman(s: Dictionary, x0: float, z0: float, rng: RandomNumberGenerator) -> void:
	var turler := ["yuvarlak", "cinar", "servi", "yuvarlak", "cinar"]
	for i in 26:
		var p := Vector3(x0 + rng.randf_range(2, 58), 0, z0 + rng.randf_range(2, 58))
		ESYA.agac(s["bina"], p, rng, turler[rng.randi() % turler.size()], s["carp"])
	for i in 8:
		_kaykit(s, "cali", Vector3(x0 + rng.randf_range(2, 58), 0, z0 + rng.randf_range(2, 58)), rng.randf() * TAU, false)
