extends Node3D
## Kalabalık yöneticisi: oyuncunun çevresinde bir havuz sakin dolaştırır (büyük haritada sabit maliyet),
## uzaklaşanı görüş alanı dışından yeniden yerleştirir, gece ve yağmurda sokakları seyreltir.
## Dükkân önlerine de (parça yüklendikçe) esnaf koyar; esnaf da havuzdan gelir.

const NPC := preload("res://betikler/npc.gd")
const ESNAF := preload("res://betikler/esnaf.gd")
const Karakter := preload("res://betikler/karakter.gd")
const H := preload("res://betikler/sehir/harita.gd")

const GUNDUZ_SAYI := 34
const GECE_SAYI := 7
const UZAK := 100.0
## Görev için gereken tipler her zaman kalabalıkta bulunsun: [görünüm tipi, görev tipi]
const KARISIM := [["teyze", "teyze"], ["memur", "memur"], ["isci", "isci"], ["ogrenci", "ogrenci"], ["kadin", "kadin"],
	["amca", ""], ["genc", ""], ["teyze", "teyze"], ["memur", "memur"], ["isci", "isci"], ["kadin", "kadin"], ["amca", ""]]
const SEMT_YOGUNLUK := {"carsi": 1.0, "meydan": 1.0, "merkez": 0.95, "mahalle": 0.7, "sahil": 0.85, "park": 0.6,
	"yesil": 0.4, "sanayi": 0.35, "orman": 0.0, "deniz": 0.0}
## Esnaf havuzu boyu ve parça başına en fazla esnaf
const ESNAF_HAVUZ := 14
const PARCA_ESNAF := 3

var oyuncu: Node3D
var sakinler: Array = []
var _esnaf_havuz: Array = []
var _esnaf_parca := {}
var _sayac := 0.0
var _rng := RandomNumberGenerator.new()


func kur(sayi := GUNDUZ_SAYI) -> void:
	_rng.seed = 2024
	for i in sayi:
		var k: Array = KARISIM[i % KARISIM.size()]
		var n = NPC.new()
		add_child(n)
		n.kur(Karakter.sakin_gorunum(k[0], _rng), k[1], 1000 + i)
		n.evde = true
		n.visible = false
		sakinler.append(n)
	# esnaf havuzu: dükkân türlerine uygun birkaç görünüm
	var turler := ["manav", "cay_ocagi", "kasap", "kuyumcu", "berber", "firin", "lokanta", "emlakci", "pastane", "kafe", "bakkal", "terzi", "balikci", "kuafor"]
	for i in ESNAF_HAVUZ:
		var e = ESNAF.new()
		add_child(e)
		e.kur(Karakter.esnaf_gorunum(turler[i % turler.size()], _rng), turler[i % turler.size()], 5000 + i)
		e.birak()
		_esnaf_havuz.append(e)


## Oyun başında: sakinleri oyuncunun çevresine (görüş alanı dahil) dağıtır.
func ilk_yerlesim() -> void:
	var hedef := _hedef_sayi()
	var n := 0
	for s in sakinler:
		if n >= hedef:
			break
		if _yerlestir(s, true):
			n += 1


## Oyuncu ışınlanınca (önizleme, bayılma): sakinleri yeni yerin çevresine dağıtır.
func hepsini_yerlestir() -> void:
	for s in sakinler:
		_eve(s)
	ilk_yerlesim()


func _hedef_sayi() -> int:
	if Oyun.gece_mi():
		return GECE_SAYI
	return GUNDUZ_SAYI


func _aktif() -> int:
	var n := 0
	for s in sakinler:
		if not s.evde:
			n += 1
	return n


func _process(delta: float) -> void:
	if oyuncu == null:
		return
	_sayac -= delta
	if _sayac > 0.0:
		return
	_sayac = 0.4
	var hedef := _hedef_sayi()
	var aktif := _aktif()
	var p := oyuncu.global_position
	var yagmur := Oyun.hava == "yagmur"
	for s in sakinler:
		if s.evde:
			if aktif < hedef and not (yagmur and not s.semsiyesi_var()) and _rng.randf() < 0.35:
				if _yerlestir(s, false):
					aktif += 1
			continue
		var d: float = s.global_position.distance_to(p)
		s.golge(d < 24.0)
		var cik := d > UZAK
		if not cik and (aktif > hedef or (yagmur and not s.semsiyesi_var())) and not _gorunurde(s.global_position):
			cik = true
		if cik:
			if aktif <= hedef and d > UZAK and not (yagmur and not s.semsiyesi_var()):
				if not _yerlestir(s, false):
					_eve(s)
					aktif -= 1
			else:
				_eve(s)
				aktif -= 1


func _eve(s) -> void:
	s.evde = true
	s.visible = false


## Kamera kuzeye eğik bakar: oyuncunun ~22 m güneyinden ~50 m kuzeyine, ±34 m yana kadar görünür.
func _gorunurde(q: Vector3) -> bool:
	var p := oyuncu.global_position
	return q.z < p.z + 20.0 and q.z > p.z - 52.0 and absf(q.x - p.x) < 36.0


func _yerlestir(s, ilk: bool) -> bool:
	var p := oyuncu.global_position
	var pi := roundi(p.x / H.PARCA)
	var pj := roundi(p.z / H.PARCA)
	for deneme in 10:
		var i := pi + _rng.randi_range(-2, 2)
		var j := pj + _rng.randi_range(-2, 2)
		var k := _rng.randi_range(0, 3)
		var q := H.yaya_dugum(i, j, k)
		var d := q.distance_to(p)
		if d < 8.0 or d > 95.0:
			continue
		if not ilk and _gorunurde(q):
			continue
		if not H.kavsak(i, j):
			continue
		var semt := H.semt(q)
		if _rng.randf() > float(SEMT_YOGUNLUK.get(semt, 0.6)):
			continue
		s.yerles(Vector3i(i, j, k))
		return true
	return false


# ------------------------------------------------------------------ esnaf
## Parça sahneye eklendi: dükkân önlerinin bir kısmına esnaf koy.
func parca_yuklendi(c: Vector2i, sonuc: Dictionary) -> void:
	var noktalar: Array = sonuc.get("esnaf", [])
	if noktalar.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = c.x * 92821 + c.y * 68917 + 7
	var liste: Array = []
	for nk in noktalar:
		if liste.size() >= PARCA_ESNAF:
			break
		if r.randf() > 0.4:
			continue
		var e = _bos_esnaf(String(nk[2]))
		if e == null:
			break
		e.yerles(nk[0], nk[1])
		liste.append(e)
	if not liste.is_empty():
		_esnaf_parca[c] = liste


func parca_silindi(c: Vector2i) -> void:
	if _esnaf_parca.has(c):
		for e in _esnaf_parca[c]:
			e.birak()
		_esnaf_parca.erase(c)


func _bos_esnaf(tur: String):
	var yedek = null
	for e in _esnaf_havuz:
		if e.bos:
			if e.tur == tur:
				return e
			if yedek == null:
				yedek = e
	return yedek
