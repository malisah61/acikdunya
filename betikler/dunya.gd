extends RefCounted
## Merkez Mahalle (oyuncunun evinin olduğu 4 parça): içine girilen binalar (ev, bakkal, kahvehane, hastane, fırın),
## park, otopark ve çevredeki apartmanlar. Yollar, kaldırımlar ve lambalar şehrin geri kalanı gibi akis.gd'den gelir.
## Koordinatlar: -Z kuzey (kameradan uzak), +Z güney. İçine girilen binaların kapıları +Z'ye bakar.
## Eşyalar: KayKit (CC0) mobilya/mutfak modelleri + koddan raflar, çay seti, tavla.

const IC_MEKAN := preload("res://betikler/ic_mekan.gd")
const BOLGE := preload("res://betikler/bolge.gd")
const Karakter := preload("res://betikler/karakter.gd")
const ESNAF := preload("res://betikler/esnaf.gd")
const MY := preload("res://betikler/sehir/mesh_yapici.gd")
const BINA := preload("res://betikler/sehir/bina_yapici.gd")
const ESYA := preload("res://betikler/sehir/sokak_esyasi.gd")
const KAYNAK := preload("res://betikler/sehir/kaynaklar.gd")
const PARCA := preload("res://betikler/sehir/parca.gd")

static var _onbellek := {}


## Eski yardımcılar (cüzdan vb. hâlâ kullanıyor)
static func malzeme(renk: Color, doku := "", olcek := 0.25) -> StandardMaterial3D:
	var anahtar := "%s|%s|%s" % [renk.to_html(), doku, olcek]
	if _onbellek.has(anahtar):
		return _onbellek[anahtar]
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = 0.9
	_onbellek[anahtar] = m
	return m


static func kutu(ebeveyn: Node3D, boyut: Vector3, konum: Vector3, mat: Material, carpisma := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = boyut
	mi.mesh = bm
	mi.material_override = mat
	mi.position = konum
	ebeveyn.add_child(mi)
	if carpisma:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = boyut
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


static func bolge(ebeveyn: Node3D, konum: Vector3, boyut: Vector3, eylem: String, metin: String, sonuc: Dictionary, kisi := "", kisi_ad := "") -> void:
	var a = BOLGE.new()
	a.eylem = eylem
	a.metin = metin
	a.kisi = kisi
	a.kisi_ad = kisi_ad
	a.collision_layer = 0
	a.collision_mask = 2
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = boyut
	cs.shape = sh
	a.add_child(cs)
	a.position = konum
	ebeveyn.add_child(a)
	# yerde parlayan halka
	var isaret := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 0.6
	cm.height = 0.02
	isaret.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.2, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	isaret.material_override = m
	isaret.position = Vector3(0, -konum.y + 0.09, 0)
	isaret.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(isaret)
	sonuc["bolgeler"].append(a)


## Dükkânda/işyerinde duran kişi (esnaf). tur: esnaf.gd sözleri; kim: esnaf görünümü.
static func esnaf_koy(ebeveyn: Node3D, konum: Vector3, aci: float, kim: String, tur: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = kim.hash()
	var e = ESNAF.new()
	ebeveyn.add_child(e)
	e.kur(Karakter.esnaf_gorunum(kim, r), tur, kim.hash())
	e.yerles(konum, Vector3(sin(aci), 0, cos(aci)))


## Oturan müşteri (kahvehane, hastane bekleme).
static func oturan(ebeveyn: Node3D, konum: Vector3, aci: float, tip: String, tohum: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var m := Karakter.yap(Karakter.sakin_gorunum(tip, r))
	m.position = konum
	m.rotation.y = aci
	ebeveyn.add_child(m)
	Karakter.otur(m)


## İçine girilen bina. p: bina_yapici ayarları (x, z, w, d, kat, duvar, ikinci, dukkan, tente, cati...)
## + ic_renk (iç duvar), taban ("parke"/"karo"/"beton"), ad (iç mekân adı: ses ve kapı için).
## Döndürür: binanın düğümü (yerel koordinatlarda eşya eklenir).
static func giris_binasi(kok: Node3D, p: Dictionary, sonuc: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(p["x"], 0, p["z"])
	n.name = "Bina_" + String(p.get("ad", "ev"))
	kok.add_child(n)
	var w: float = p["w"]
	var d: float = p["d"]
	var zb: float = p.get("zb", 3.7)
	var hw := w / 2.0
	var hd := d / 2.0
	var nb := maxi(1, roundi(w / BINA.BAY))
	var bw := w / nb
	var kapi_b := nb / 2
	var kapi_x := -hw + (kapi_b + 0.5) * bw
	var yerel := p.duplicate()
	yerel["x"] = 0.0
	yerel["z"] = 0.0
	yerel["yon"] = 0
	yerel["carp_yok"] = true
	yerel["kapi_bolme"] = kapi_b
	if int(yerel.get("kat", 2)) < 2:
		yerel["kat"] = 2
	# 1) hep görünen: zemin katın yan ve arka dış duvarları + iç duvar yüzleri
	var alt := MY.new()
	yerel["parca"] = "zemin"
	BINA.bina(alt, yerel, [], [])
	var ic: Color = p.get("ic_renk", Color(0.95, 0.9, 0.8))
	alt.renk = ic
	alt.u2 = Vector2.ZERO
	var iz := MY.karo("duvar_duz")
	alt.duvar(Vector3(-hw + 0.02, 0, -hd + 0.02), Vector3.RIGHT, w - 0.04, 0.0, zb, iz)
	alt.duvar(Vector3(-hw + 0.02, 0, hd - 0.02), Vector3.FORWARD, d - 0.04, 0.0, zb, iz)
	alt.duvar(Vector3(hw - 0.02, 0, -hd + 0.02), Vector3.BACK, d - 0.04, 0.0, zb, iz)
	# süpürgelik
	alt.renk = ic.darkened(0.45)
	alt.kutu_tek(Vector3(0, 0.06, -hd + 0.06), Vector3(w - 0.1, 0.12, 0.06), MY.karo("sus_renkli"))
	var mi_alt := MeshInstance3D.new()
	mi_alt.name = "Alt"
	mi_alt.mesh = alt.mesh(KAYNAK.bina_mat)
	n.add_child(mi_alt)
	# 2) içeri girince gizlenen: ön cephe, üst katlar, çatı, tabela, tente
	var ust := MY.new()
	yerel["parca"] = "ust"
	BINA.bina(ust, yerel, [], [])
	var mi_ust := MeshInstance3D.new()
	mi_ust.name = "Ust"
	mi_ust.mesh = ust.mesh(KAYNAK.bina_mat)
	n.add_child(mi_ust)
	# taban
	var zm := MY.new()
	var tz: Array = PARCA.Z[p.get("taban", "parke")]
	zm.u2 = Vector2(tz[0], tz[1])
	zm.renk = Color(1, 1, 1)
	zm.zemin(-hw + 0.02, -hd + 0.02, hw - 0.02, hd - 0.02, 0.04)
	var mi_z := MeshInstance3D.new()
	mi_z.mesh = zm.mesh(KAYNAK.zemin_mat)
	mi_z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi_z)
	# çarpışma: arka, yanlar, kapı boşluklu ön duvar
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var duvarlar := [
		[Vector3(0, zb / 2.0, -hd + 0.15), Vector3(w, zb, 0.3)],
		[Vector3(-hw + 0.15, zb / 2.0, 0), Vector3(0.3, zb, d)],
		[Vector3(hw - 0.15, zb / 2.0, 0), Vector3(0.3, zb, d)],
	]
	var sol := (kapi_x - 1.1) - (-hw)
	var sag := hw - (kapi_x + 1.1)
	if sol > 0.05:
		duvarlar.append([Vector3(-hw + sol / 2.0, zb / 2.0, hd - 0.15), Vector3(sol, zb, 0.3)])
	if sag > 0.05:
		duvarlar.append([Vector3(hw - sag / 2.0, zb / 2.0, hd - 0.15), Vector3(sag, zb, 0.3)])
	for k in duvarlar:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = k[1]
		cs.shape = sh
		cs.position = k[0]
		sb.add_child(cs)
	# üst katlar da katı (oyuncu çatıya çıkamaz zaten; kamera için gerekmez)
	n.add_child(sb)
	# iç ışık (gece yanar)
	var isik := OmniLight3D.new()
	isik.position = Vector3(0, zb - 0.6, 0)
	isik.omni_range = maxf(w, d) * 0.8
	isik.light_energy = 1.2
	isik.light_color = Color(1.0, 0.88, 0.7)
	isik.visible = false
	n.add_child(isik)
	sonuc["lambalar"].append(isik)
	# iç mekân alanı
	var a = IC_MEKAN.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var cs2 := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w - 0.6, zb, d - 0.6)
	cs2.shape = bs
	cs2.position.y = zb / 2.0
	a.add_child(cs2)
	a.gizlenecekler = [mi_ust]
	a.yari = Vector2(hw, hd)
	a.ad = String(p.get("tabela_ad", ""))
	n.add_child(a)
	sonuc["ic_mekanlar"].append(a)
	# kapıdan kaldırıma yürüyüş yolu
	sonuc["kapilar"].append(n.position + Vector3(kapi_x, 0, hd))
	return n


## İç eşyalar: [model adı, yerel konum, açı] listesi → paket başına tek mesh.
static func esyalar(n: Node3D, liste: Array) -> void:
	var l: Array = []
	for e in liste:
		l.append([e[0], Transform3D(Basis(Vector3.UP, e[2] if e.size() > 2 else 0.0), e[1])])
	var k := KAYNAK.esya_mesh(l)
	n.add_child(k)
	# büyük eşyalara çarpışma
	var sb := StaticBody3D.new()
	for e in liste:
		var d: Dictionary = KAYNAK.modeller.get(e[0], {})
		if d.is_empty():
			continue
		var ab: AABB = d["aabb"]
		if ab.size.y < 0.4 or ab.size.x * ab.size.z < 0.2:
			continue
		var b := Basis(Vector3.UP, e[2] if e.size() > 2 else 0.0)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = (b * ab.size).abs() * 0.9
		cs.shape = sh
		cs.position = e[1] + b * ab.get_center()
		sb.add_child(cs)
	n.add_child(sb)


static func _ic_atlas(n: Node3D, my: MY) -> void:
	if my.bos():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = my.mesh(KAYNAK.bina_mat)
	n.add_child(mi)


static func kur(kok: Node3D) -> Dictionary:
	KAYNAK.hazirla()
	var sonuc := {"lambalar": [], "bolgeler": [], "ic_mekanlar": [], "kapilar": [],
		"baslangic": Vector3(30, 0, -9), "ev_yatak": Vector3(30, 0, -15)}
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	var dis := MY.new()
	var dis_kk := {"bina": dis, "kaykit": {}, "carp": [], "esnaf": [], "lambalar": [], "zemin": MY.new()}

	# ---------------- EV (kuzeydoğu blok): iki katlı müstakil ev
	var ev := giris_binasi(kok, {"x": 30.0, "z": -16.0, "w": 10.0, "d": 8.0, "kat": 2, "zb": 3.4, "duvar": Color(0.98, 0.86, 0.7),
		"ikinci": 0, "pencere": "pencere_a", "pencere2": "pencere_f", "cati": "kiremit", "balkon": true, "tohum": 11,
		"ic_renk": Color(0.95, 0.9, 0.78), "taban": "parke", "tabela_ad": ""}, sonuc)
	esyalar(ev, [["yatak_cift", Vector3(-3.1, 0, -2.4), 0.0], ["kanepe", Vector3(2.6, 0, 1.5), PI], ["sehpa", Vector3(2.6, 0, 0.2), 0.0],
		["hali", Vector3(0.2, 0.01, 0.3), 0.0], ["dolap_dolu", Vector3(3.9, 0, -3.5), 0.0], ["masa_kucuk", Vector3(-0.6, 0, -2.6), 0.0],
		["sandalye_ahsap", Vector3(-0.6, 0, -1.9), PI], ["lambader", Vector3(-4.4, 0, 1.2), 0.0], ["tablo", Vector3(0.6, 1.5, -3.88), 0.0],
		["kitaplar", Vector3(3.9, 1.45, -3.5), 0.0], ["kaktus", Vector3(-4.3, 0, -3.4), 0.0], ["yastik", Vector3(-3.1, 0.62, -3.2), 0.0]])
	bolge(ev, Vector3(-3.1, 1, -1.2), Vector3(3.0, 2, 3.4), "uyu", "Uyu (sabah 07:00'ye kadar)", sonuc)
	PARCA._zq(dis_kk, "tas", 28.9, -12.0, 31.1, -8.0, 0.05)

	# ---------------- FIRIN (evin doğusu): yeni iş yeri
	var firin := giris_binasi(kok, {"x": 46.5, "z": -15.0, "w": 10.0, "d": 9.0, "kat": 3, "zb": 3.7, "duvar": Color(0.97, 0.9, 0.72),
		"ikinci": 1, "pencere": "pencere_b", "pencere2": "pencere_a", "dukkan": "firin", "tente": true, "cati": "duz", "cumba": true,
		"tohum": 23, "ic_renk": Color(0.96, 0.9, 0.8), "taban": "karo", "tabela_ad": "FIRIN"}, sonuc)
	esyalar(firin, [["firin_makine", Vector3(-3.4, 0, -3.3), 0.0], ["firin_makine", Vector3(-1.4, 0, -3.3), 0.0],
		["mutfak_masasi_uzun", Vector3(-2.2, 0, -0.9), 0.0], ["kasa_ekmek", Vector3(-4.2, 0, 0.9), 0.3], ["kasa_ekmek", Vector3(-3.1, 0, 1.4), -0.2],
		["tezgah", Vector3(2.6, 0, 1.3), PI], ["tezgah", Vector3(4.15, 0, 1.3), PI], ["kesme_tahtasi", Vector3(-2.2, 0.85, -0.9), 0.0]])
	var fm := MY.new()
	ESYA.raf(fm, Vector3(2.8, 0, -4.15), Vector3(3.6, 2.2, 0.5), "vitrin_firin")
	ESYA.raf(fm, Vector3(4.65, 0, -1.6), Vector3(2.4, 2.0, 0.5), "vitrin_pastane", -PI / 2.0)
	_ic_atlas(firin, fm)
	esnaf_koy(firin, Vector3(3.2, 0, 0.2), 0.0, "firinci_kemal", "firin")
	bolge(firin, Vector3(3.2, 1, 2.7), Vector3(3.0, 2, 1.6), "ekmek", "Taze ekmek al (15 TL)", sonuc, "firinci_kemal", "Fırıncı Kemal Usta")
	bolge(firin, Vector3(-2.2, 1, 0.5), Vector3(2.6, 2, 1.6), "firin_is", "Hamur yoğur, simit diz", sonuc, "firinci_kemal", "Fırıncı Kemal Usta")

	# komşu apartman ve evin arkasındaki sıra (çarşıya bakan)
	BINA.bina(dis, {"x": 14.0, "z": -16.0, "w": 9.0, "d": 9.0, "kat": 4, "duvar": Color(0.86, 0.88, 0.8), "ikinci": 2,
		"pencere": "pencere_c", "pencere2": "pencere_e", "balkon": true, "cati": "duz", "tohum": 31}, dis_kk["carp"], dis_kk["esnaf"])
	PARCA._sira(dis_kk, rng, Vector3(52.0, 0, -52.0), Vector3(-1, 0, 0), Vector3(0, 0, -1), 2, 44.0, 11.0,
		{"wmin": 10.0, "wmax": 14.0, "kmin": 3, "kmax": 5, "bitisik": false, "bmin": 2.0, "bmax": 4.0, "cumba": 0.4, "balkon": 0.6,
		"tente": 0.6, "kiremit": 0.5, "dukkan": 0.6, "dukkanlar": ["eczane", "kirtasiye", "berber", "market"]})
	for x in [22.0, 38.0]:
		ESYA.agac(dis, Vector3(x, 0, -10.5), rng, "yuvarlak", dis_kk["carp"])

	# ---------------- BAKKAL + PARK (kuzeybatı blok)
	var bakkal := giris_binasi(kok, {"x": -30.0, "z": -14.0, "w": 12.0, "d": 10.0, "kat": 3, "zb": 3.9, "duvar": Color(0.98, 0.93, 0.66),
		"ikinci": 2, "pencere": "pencere_a", "pencere2": "pencere_g", "dukkan": "bakkal", "tente": true, "cati": "kiremit", "cumba": false,
		"balkon": true, "tohum": 41, "ic_renk": Color(0.93, 0.92, 0.85), "taban": "karo", "tabela_ad": "BAKKAL"}, sonuc)
	esyalar(bakkal, [["tezgah_dolu", Vector3(3.2, 0, 1.0), PI], ["tezgah", Vector3(4.9, 0, 1.0), PI], ["buzdolabi", Vector3(5.0, 0, -3.8), 0.0],
		["kasa_domates", Vector3(-4.8, 0, 3.2), 0.0], ["kasa_patates", Vector3(-3.8, 0, 3.4), 0.0], ["kasa_sogan", Vector3(-2.8, 0, 3.2), 0.0],
		["kasa_havuc", Vector3(-4.8, 0, 2.2), 0.0], ["kavanoz_buyuk", Vector3(3.6, 0.88, 1.0), 0.0], ["kavanoz", Vector3(2.9, 0.88, 1.1), 0.0]])
	var bm := MY.new()
	ESYA.raf(bm, Vector3(-1.0, 0, -4.65), Vector3(6.0, 2.4, 0.5), "vitrin_bakkal")
	ESYA.raf(bm, Vector3(-4.5, 0, -1.4), Vector3(4.0, 1.9, 0.7), "vitrin_bakkal", PI / 2.0)
	ESYA.raf(bm, Vector3(-2.3, 0, -1.4), Vector3(4.0, 1.9, 0.7), "vitrin_kirtasiye", -PI / 2.0)
	_ic_atlas(bakkal, bm)
	esnaf_koy(bakkal, Vector3(3.5, 0, -0.1), 0.0, "bakkal_hasan", "bakkal")
	bolge(bakkal, Vector3(3.5, 1, 2.6), Vector3(3.0, 2, 1.6), "simit", "Simit + ayran al (25 TL)", sonuc, "bakkal_hasan", "Bakkal Hasan Amca")
	bolge(bakkal, Vector3(0.5, 1, -2.9), Vector3(2.4, 2, 1.6), "bakkal_is", "Rafları diz", sonuc, "bakkal_hasan", "Bakkal Hasan Amca")
	PARCA._zq(dis_kk, "tas", -31.1, -9.0, -28.9, -8.0, 0.05)
	BINA.bina(dis, {"x": -46.0, "z": -14.0, "w": 10.0, "d": 10.0, "kat": 3, "duvar": Color(0.94, 0.72, 0.62), "ikinci": 0,
		"pencere": "pencere_b", "pencere2": "pencere_f", "cumba": true, "cati": "kiremit", "tohum": 51}, dis_kk["carp"], dis_kk["esnaf"])
	# ---------------- BERBER (bakkalın doğusu): içine girilen dükkân — saç tıraşı ve berber çıraklığı
	var berber := giris_binasi(kok, {"x": -14.0, "z": -14.0, "w": 10.0, "d": 10.0, "kat": 4, "zb": 3.9, "duvar": Color(0.78, 0.84, 0.9),
		"ikinci": 6, "pencere": "pencere_e", "pencere2": "pencere_c", "dukkan": "berber", "tente": true, "balkon": true, "cati": "duz",
		"tohum": 52, "ic_renk": Color(0.93, 0.95, 0.96), "taban": "karo", "tabela_ad": "BERBER", "ad": "BERBER"}, sonuc)
	esyalar(berber, [["koltuk", Vector3(3.6, 0, 2.6), -PI / 2.0], ["koltuk", Vector3(3.6, 0, 1.2), -PI / 2.0],
		["sehpa", Vector3(3.9, 0, -0.4), 0.0], ["kitaplar", Vector3(3.9, 0.42, -0.4), 0.3], ["tablo", Vector3(4.85, 1.6, 1.9), -PI / 2.0],
		["kaktus", Vector3(4.3, 0, -3.9), 0.0], ["lambader", Vector3(-4.4, 0, 3.4), 0.0], ["dolap_kucuk", Vector3(1.4, 0, -4.3), 0.0]])
	var brm := MY.new()
	ESYA.berber_aynasi(brm, Vector3(-3.2, 0, -4.95), 0.0)
	ESYA.berber_aynasi(brm, Vector3(-1.2, 0, -4.95), 0.0)
	ESYA.berber_koltugu(brm, Vector3(-3.2, 0, -3.3), PI)
	ESYA.berber_koltugu(brm, Vector3(-1.2, 0, -3.3), PI)
	ESYA.berber_diregi(brm, Vector3(-4.6, 1.2, -4.75))
	ESYA.saksi_cicek(brm, Vector3(4.4, 0, 3.6), RandomNumberGenerator.new(), 1.8)
	_ic_atlas(berber, brm)
	oturan(berber, Vector3(-1.2, 0.15, -3.25), PI, "memur", 77)
	esnaf_koy(berber, Vector3(-0.5, 0, -2.2), PI * 0.85, "berber_cemil", "berber")
	bolge(berber, Vector3(-3.2, 1, -2.2), Vector3(2.0, 2, 2.0), "tiras", "Saç tıraşı ol (60 TL)", sonuc, "berber_cemil", "Berber Cemil Usta")
	bolge(berber, Vector3(0.6, 1, 0.2), Vector3(2.4, 2, 1.8), "berber_is", "Müşteri tıraşla", sonuc, "berber_cemil", "Berber Cemil Usta")
	PARCA._zq(dis_kk, "tas", -15.1, -9.0, -12.9, -8.0, 0.05)
	# park: çimen, havuzlu çeşme, banklar, ağaçlar (memurun cüzdanı buraya düşer)
	ESYA.cesme(dis, Vector3(-30, 0, -38), 2.4)
	dis_kk["carp"].append([Vector3(-30, 0.6, -38), Vector3(4.8, 1.2, 4.8)])
	PARCA._zq(dis_kk, "toprak", -52.0, -36.6, -8.0, -35.0, 0.03)
	for x in [-36.0, -24.0]:
		PARCA._kaykit(dis_kk, "bank", Vector3(x, 0, -33.0), 0.0)
	for i in 12:
		var tp := Vector3(-50 + rng.randf() * 40, 0, -52 + rng.randf() * 22)
		if tp.distance_to(Vector3(-30, 0, -38)) < 4.5 or absf(tp.z + 35.8) < 1.5:
			continue
		ESYA.agac(dis, tp, rng, "cinar" if i % 3 == 0 else "yuvarlak", dis_kk["carp"])
	for i in 5:
		PARCA._kaykit(dis_kk, "cali", Vector3(-48 + i * 9.0, 0, -50.5), rng.randf() * TAU, false)

	# ---------------- KAHVEHANE (güneybatı blok)
	var kahve := giris_binasi(kok, {"x": -30.0, "z": 46.0, "w": 14.0, "d": 10.0, "kat": 2, "zb": 3.9, "duvar": Color(0.92, 0.78, 0.62),
		"ikinci": 3, "pencere": "pencere_g", "pencere2": "pencere_b", "dukkan": "kahvehane", "tente": true, "cati": "kiremit",
		"tohum": 61, "ic_renk": Color(0.9, 0.82, 0.68), "taban": "parke", "tabela_ad": "KAHVEHANE"}, sonuc)
	var masalar := [Vector3(-4.2, 0, -1.2), Vector3(-0.6, 0, -1.2), Vector3(-4.2, 0, 2.4), Vector3(-0.6, 0, 2.4)]
	var kl: Array = [["tezgah", Vector3(3.6, 0, -3.3), 0.0], ["tezgah", Vector3(5.4, 0, -3.3), 0.0]]
	for m in masalar:
		kl.append(["yuvarlak_masa", m, 0.0])
		kl.append(["tabure", m + Vector3(-0.95, 0, 0), 0.0])
		kl.append(["tabure", m + Vector3(0.95, 0, 0), 0.0])
	esyalar(kahve, kl)
	var km := MY.new()
	ESYA.raf(km, Vector3(4.4, 0, -4.68), Vector3(3.6, 2.3, 0.4), "vitrin_cay_ocagi")
	ESYA.cay_seti(km, Vector3(3.8, 0.88, -3.3), 6)
	ESYA.tavla(km, masalar[0] + Vector3(0, 0.58, 0), 0.2)
	ESYA.tavla(km, masalar[3] + Vector3(0, 0.58, 0), -0.3)
	ESYA.cay_seti(km, masalar[1] + Vector3(0, 0.58, 0), 2)
	_ic_atlas(kahve, km)
	esnaf_koy(kahve, Vector3(4.5, 0, -4.2), 0.0, "kahveci_riza", "cay_ocagi")
	oturan(kahve, masalar[0] + Vector3(-0.95, 0.05, 0), PI / 2.0, "amca", 71)
	oturan(kahve, masalar[0] + Vector3(0.95, 0.05, 0), -PI / 2.0, "amca", 72)
	oturan(kahve, masalar[3] + Vector3(0.95, 0.05, 0), -PI / 2.0, "amca", 73)
	bolge(kahve, Vector3(4.5, 1, -1.9), Vector3(4.0, 2, 1.8), "cay", "Çay iç (10 TL)", sonuc, "kahveci_riza", "Kahveci Rıza Usta")
	bolge(kahve, Vector3(4.5, 1, 2.5), Vector3(2.4, 2, 2.0), "garson", "Garsonluk yap", sonuc, "kahveci_riza", "Kahveci Rıza Usta")
	# önündeki kaldırımda tabureler (kahvehane önü)
	for i in 3:
		var p := Vector3(-35.0 + i * 4.0, 0, 52.6)
		PARCA._kaykit(dis_kk, "yuvarlak_masa", p, 0.0)
		PARCA._kaykit(dis_kk, "tabure", p + Vector3(-0.9, 0, 0), 0.0, false)
		PARCA._kaykit(dis_kk, "tabure", p + Vector3(0.9, 0, 0), 0.0, false)
	BINA.bina(dis, {"x": -47.0, "z": 46.0, "w": 8.0, "d": 9.0, "kat": 3, "duvar": Color(0.96, 0.84, 0.72), "ikinci": 0,
		"pencere": "pencere_a", "pencere2": "pencere_f", "cati": "kiremit", "cumba": true, "tohum": 81}, dis_kk["carp"], dis_kk["esnaf"])
	BINA.bina(dis, {"x": -13.0, "z": 46.0, "w": 10.0, "d": 9.0, "kat": 4, "duvar": Color(0.84, 0.86, 0.78), "ikinci": 5,
		"pencere": "pencere_c", "pencere2": "pencere_e", "dukkan": "eczane", "tente": false, "balkon": true, "tohum": 82}, dis_kk["carp"], dis_kk["esnaf"])
	PARCA._sira(dis_kk, rng, Vector3(-8.0, 0, 8.0), Vector3(-1, 0, 0), Vector3(0, 0, -1), 2, 44.0, 10.0,
		{"wmin": 11.0, "wmax": 14.0, "kmin": 3, "kmax": 5, "bitisik": false, "bmin": 2.0, "bmax": 4.0, "cumba": 0.3, "balkon": 0.7,
		"tente": 0.5, "kiremit": 0.4, "dukkan": 0.3, "dukkanlar": ["market", "kuafor", "emlakci"]})

	# ---------------- HASTANE + OTOPARK (güneydoğu blok)
	var hst := giris_binasi(kok, {"x": 30.0, "z": 44.0, "w": 26.0, "d": 14.0, "kat": 4, "zb": 4.2, "duvar": Color(0.95, 0.96, 0.98),
		"ikinci": 6, "pencere": "pencere_e", "pencere2": "pencere_e", "dukkan": "hastane", "tabela": "hastane", "tente": false,
		"cati": "duz", "tohum": 91, "ic_renk": Color(0.92, 0.95, 0.96), "taban": "beton", "tabela_ad": "HASTANE"}, sonuc)
	var hl: Array = [["tezgah", Vector3(-1.0, 0, -1.9), PI], ["tezgah", Vector3(0.9, 0, -1.9), PI],
		["yatak_tek", Vector3(7.5, 0, -4.4), 0.0], ["yatak_tek", Vector3(9.8, 0, -4.4), 0.0], ["yatak_tek", Vector3(12.0, 0, -4.4), 0.0],
		["dolap_kucuk", Vector3(5.8, 0, -6.2), 0.0], ["dolap_kucuk", Vector3(-12.0, 0, -6.2), 0.0], ["kaktus", Vector3(-12.2, 0, 5.8), 0.0]]
	for i in 6:
		hl.append(["sandalye", Vector3(-10.5 + i * 0.85, 0, 2.2), PI])
	esyalar(hst, hl)
	var hm := MY.new()
	ESYA.raf(hm, Vector3(-4.5, 0, -6.68), Vector3(4.0, 2.2, 0.5), "vitrin_eczane")
	_ic_atlas(hst, hm)
	esnaf_koy(hst, Vector3(-1.0, 0, -3.0), 0.0, "doktor_selin", "")
	esnaf_koy(hst, Vector3(1.3, 0, -3.0), 0.0, "hemsire_ayse", "")
	oturan(hst, Vector3(-9.65, 0.05, 2.25), PI, "teyze", 95)
	oturan(hst, Vector3(-7.95, 0.05, 2.25), PI, "memur", 96)
	bolge(hst, Vector3(0, 1, -0.4), Vector3(5.0, 2, 1.8), "nobet", "Nöbete gir (8 saat, +400 TL)", sonuc, "doktor_selin", "Başhekim Dr. Selin")
	# otopark
	PARCA._zq(dis_kk, "asfalt", 10.0, 9.0, 50.0, 33.0, 0.03)
	dis.renk = Color(1, 1, 1)
	for i in 9:
		dis.yatay(12.9 + i * 4.0, 13.0, 13.1 + i * 4.0, 17.5, 0.04, MY.karo("beyaz"))
		dis.yatay(12.9 + i * 4.0, 24.5, 13.1 + i * 4.0, 29.0, 0.04, MY.karo("beyaz"))
	var arabalar := ["araba_sedan", "araba_hatchback", "taksi", "araba_stationwagon", "polis"]
	for i in 8:
		if rng.randf() < 0.75:
			PARCA._kaykit(dis_kk, arabalar[rng.randi() % arabalar.size()], Vector3(15.0 + i * 4.0, 0, 15.2 if i % 2 == 0 else 26.8), 0.0 if i % 2 == 0 else PI)
	for x in [12.0, 48.0]:
		ESYA.agac(dis, Vector3(x, 0, 36.0), rng, "servi", dis_kk["carp"])

	# ---------------- dış birleşik meshler ve çarpışma
	var dk := Node3D.new()
	dk.name = "MerkezDis"
	kok.add_child(dk)
	_ic_atlas(dk, dis)
	if not dis_kk["zemin"].bos():
		var mz := MeshInstance3D.new()
		mz.mesh = dis_kk["zemin"].mesh(KAYNAK.zemin_mat)
		mz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dk.add_child(mz)
	for p in dis_kk["kaykit"]:
		var mk := MeshInstance3D.new()
		mk.mesh = dis_kk["kaykit"][p].mesh(KAYNAK.paket_mat[p])
		dk.add_child(mk)
	var sb := StaticBody3D.new()
	for k in dis_kk["carp"]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = k[1]
		cs.shape = sh
		cs.position = k[0]
		sb.add_child(cs)
	dk.add_child(sb)
	sonuc["lamba_noktalari"] = dis_kk["lambalar"]
	# iç mekân içeriği (dışarıdayken gizlenebilir): eşyalar, iç atlas, taban, esnaf, oturanlar, eylem halkaları
	for a in sonuc["ic_mekanlar"]:
		var n: Node = a.get_parent()
		for ch in n.get_children():
			if ch == a or ch is StaticBody3D or ch is Light3D or ch.name == "Alt" or ch.name == "Ust":
				continue
			if ch is Node3D:
				a.ic_icerik.append(ch)
	return sonuc
