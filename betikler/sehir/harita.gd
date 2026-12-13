extends RefCounted
## Şehrin haritası: hangi 60 m'lik parça hangi semt, yollar nerede. Tamamen deterministik
## (aynı parça her seferinde aynı çıkar) ve saf: arka plan iş parçacığından da çağrılabilir.
## Parça (cx, cz): x ∈ [60cx, 60cx+60), z ∈ [60cz, 60cz+60). Yollar 60'ın katlarında, 10 m genişlikte;
## kaldırım yol ortasından 5..8 m; bina cepheleri 8 m'de.

const PARCA := 60.0
const YOL_YARIM := 5.0
const KALDIRIM_DIS := 8.0
## Yayaların yürüdüğü hat (yol ortasından)
const YAYA := 7.0
## Dünya sınırları (parça): dışı orman; güneyde deniz
const MIN_X := -14
const MAX_X := 13
const MIN_Z := -14
const SAHIL_Z := 4
const DENIZ_Z := 300.0

const SEMT_ADI := {
	"merkez": "Merkez Mahalle", "carsi": "Çarşı", "meydan": "Saat Kulesi Meydanı", "mahalle": "Mahalle",
	"sahil": "Sahil — Kordon", "sanayi": "Sanayi Sitesi", "park": "Park", "orman": "Koru", "deniz": "Deniz",
	"yesil": "Yeşilköy",
}
## Haritada semt renkleri (mini harita)
const SEMT_RENK := {
	"merkez": Color(0.95, 0.85, 0.6), "carsi": Color(0.95, 0.65, 0.45), "meydan": Color(0.95, 0.75, 0.4),
	"mahalle": Color(0.85, 0.82, 0.78), "sahil": Color(0.9, 0.85, 0.6), "sanayi": Color(0.7, 0.7, 0.72),
	"park": Color(0.45, 0.7, 0.4), "orman": Color(0.25, 0.5, 0.28), "deniz": Color(0.2, 0.45, 0.65),
	"yesil": Color(0.7, 0.85, 0.6),
}


static func karistir(a: int, b: int, c := 0) -> float:
	var h := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / float(0x1000000)


static func tur(cx: int, cz: int) -> String:
	if cz > SAHIL_Z:
		return "deniz"
	if cx < MIN_X or cx > MAX_X or cz < MIN_Z:
		return "orman"
	if cz == SAHIL_Z:
		return "sahil"
	if (cx == -1 or cx == 0) and (cz == -1 or cz == 0):
		return "merkez"
	if cx == -1 and cz == -3:
		return "meydan"
	if cz <= -2 and cz >= -6 and cx >= -3 and cx <= 2:
		return "carsi"
	if cx >= 4 and cz >= -6 and cz <= 2:
		return "sanayi"
	if cx == 1 and cz == 1:
		return "park"
	if karistir(cx, cz, 5) < 0.12 and absi(cx) + absi(cz) > 2:
		return "park"
	if cx <= -6 and cz <= 2:
		return "yesil"
	return "mahalle"


static func sehir_mi(t: String) -> bool:
	return t != "orman" and t != "deniz"


static func parca_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / PARCA), floori(p.z / PARCA))


static func semt(p: Vector3) -> String:
	var c := parca_of(p)
	return tur(c.x, c.y)


## Parçanın batı kenarındaki (x = 60cx) kuzey-güney yol parçası var mı?
static func yol_bati(cx: int, cz: int) -> bool:
	return sehir_mi(tur(cx, cz)) and sehir_mi(tur(cx - 1, cz))


## Parçanın kuzey kenarındaki (z = 60cz) doğu-batı yol parçası var mı?
static func yol_kuzey(cx: int, cz: int) -> bool:
	return sehir_mi(tur(cx, cz)) and sehir_mi(tur(cx, cz - 1))


## (60cx, 60cz) kavşağına yol bağlanıyor mu?
static func kavsak(cx: int, cz: int) -> bool:
	return yol_bati(cx, cz) or yol_bati(cx, cz - 1) or yol_kuzey(cx, cz) or yol_kuzey(cx - 1, cz)


## Yol kaplaması: çarşı ve merkezde Arnavut kaldırımı, başka yerde asfalt.
static func yol_arnavut(t1: String, t2: String) -> bool:
	for t in [t1, t2]:
		if t == "carsi" or t == "meydan" or t == "merkez":
			return true
	return false


## Nokta bir yolun ya da kaldırımın üstünde mi (adım sesi için).
static func yolda_mi(p: Vector3) -> bool:
	var fx := fposmod(p.x, PARCA)
	var fz := fposmod(p.z, PARCA)
	var dx := minf(fx, PARCA - fx)
	var dz := minf(fz, PARCA - fz)
	if dx < KALDIRIM_DIS:
		var c := Vector2i(roundi(p.x / PARCA), floori(p.z / PARCA))
		if yol_bati(c.x, c.y):
			return true
	if dz < KALDIRIM_DIS:
		var c := Vector2i(floori(p.x / PARCA), roundi(p.z / PARCA))
		if yol_kuzey(c.x, c.y):
			return true
	return false


## Yaya ağının düğümü: (i, j) kavşağının köşesi (k = 0..3: KB, KD, GB, GD). Dünya konumu.
static func yaya_dugum(i: int, j: int, k: int) -> Vector3:
	var sx := -YAYA if k % 2 == 0 else YAYA
	var sz := -YAYA if k < 2 else YAYA
	return Vector3(i * PARCA + sx, 0.0, j * PARCA + sz)
