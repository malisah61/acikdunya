extends RefCounted
## Bina üretici: Türk sokağı cepheleri — pencereler, cumba, balkon, dükkân vitrini, tabela, tente,
## kat kornişleri, köşe pilastrları, düz dam ya da kiremit çatı.
## Bina yerelinde ön yüz +Z'dir; p["yon"] (0..3) ile 90°'lik dönüşler: 0 → +Z, 1 → +X, 2 → -Z, 3 → -X.
## Saf fonksiyon: sahne ağacına dokunmaz (arka plan iş parçacığında çalışır).

const MY := preload("res://betikler/sehir/mesh_yapici.gd")
const ESYA := preload("res://betikler/sehir/sokak_esyasi.gd")
## Denizliği karo tabanından ~0,73 m yukarıda olan (önüne çiçeklik konabilen) pencereler
const SAKSILI := ["pencere_a", "pencere_a2", "pencere_c", "pencere_g"]

const BAY := 3.0
## Kendi vitrini olmayan dükkânlar hangi vitrini kullanır
const VITRIN_ESLES := {"borekci": "firin", "balikci": "kasap", "market": "bakkal", "kuafor": "berber",
	"kitapci": "kirtasiye", "kahvehane": "cay_ocagi", "hastane": "eczane", "oto_tamir": ""}


static func vitrin_karo(tur: String) -> String:
	var t: String = VITRIN_ESLES.get(tur, tur)
	if t == "":
		return "kapi_garaj"
	return "vitrin_" + t


## Binayı my'ye ekler. carp: çarpışma kutuları [merkez, boyut] (dünya). esnaf: dükkân önü noktaları.
static func bina(my: MY, p: Dictionary, carp: Array, esnaf: Array) -> void:
	var w: float = p.get("w", 9.0)
	var d: float = p.get("d", 11.0)
	var yon: int = p.get("yon", 0)
	var kat: int = maxi(1, p.get("kat", 3))
	var zb: float = p.get("zb", 3.7)
	var kb: float = p.get("kb", 3.1)
	var H := zb + (kat - 1) * kb
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.get("tohum", 1))
	# süs ayrıntıları (çiçeklik, klima, çamaşır, çanak) ayrı sayıdan: eski yerleşim değişmesin
	var rs := RandomNumberGenerator.new()
	rs.seed = int(p.get("tohum", 1)) * 31 + 7
	var merkez := Vector3(p.get("x", 0.0), 0.0, p.get("z", 0.0))
	var eski_xf := my.xf
	my.xf = Transform3D(Basis(Vector3.UP, yon * PI / 2.0), merkez)
	my.renk = p.get("duvar", Color(0.95, 0.8, 0.7))
	my.renk.a = 1.0
	var ikinci := (int(p.get("ikinci", 0)) + 0.5) / 8.0
	my.u2 = Vector2(0.0, ikinci)
	var pencere: String = p.get("pencere", "pencere_a")
	var pencere2: String = p.get("pencere2", pencere)
	var dukkan: String = p.get("dukkan", "")
	var sanayi: bool = p.get("sanayi", false)
	var cumba: bool = p.get("cumba", false) and kat >= 2 and w >= 5.5
	var balkon: bool = p.get("balkon", false) and kat >= 2
	var nb := maxi(1, roundi(w / BAY))
	var bw := w / nb
	var hw := w / 2.0
	var hd := d / 2.0
	# kapı bölmesi: dükkânlı binada kenarda, dükkânsızda ortada
	var kapi_bolme := -1
	if p.get("kapi", true) and kat >= 2:
		if dukkan != "" and nb >= 3:
			kapi_bolme = nb - 1 if rng.randf() < 0.5 else 0
		elif dukkan == "":
			kapi_bolme = nb / 2
	if p.has("kapi_bolme"):
		kapi_bolme = p["kapi_bolme"]
	# içine girilen binalar iki parça üretir: "zemin" (zemin katın yan/arka dış duvarları, hep görünür)
	# ve "ust" (ön cephe, üst katlar, çatı: oyuncu içeri girince gizlenir). "" = hepsi.
	var parca: String = p.get("parca", "")
	var ust_ver := parca != "zemin"
	var zemin_ver := parca != "ust"
	# cumba aralığı
	var c0 := -1
	var c1 := -1
	if cumba:
		var genis := 2 if nb >= 4 else 1
		c0 = (nb - genis) / 2
		c1 = c0 + genis - 1

	# ---------------- ÖN CEPHE (+Z)
	var on_gorunur := _gorunur(my, Vector3.BACK)
	if not ust_ver:
		pass
	elif on_gorunur:
		var o := Vector3(-hw, 0, hd)
		for b in nb:
			var x0 := -hw + b * bw
			var karo := "zemin_pencere"
			my.u2.x = 0.0
			if sanayi:
				karo = "kapi_garaj" if b != kapi_bolme else "kapi_apartman"
			elif b == kapi_bolme:
				karo = "kapi_apartman"
			elif dukkan != "":
				karo = vitrin_karo(dukkan)
				my.u2.x = 1.0
			my.duvar(Vector3(x0, 0, hd), Vector3.RIGHT, bw, 0.0, zb, MY.karo(karo))
			if b == kapi_bolme:
				# kapı saçağı ve basamak
				my.u2.x = 0.0
				my.kutu_tek(Vector3(x0 + bw / 2.0, zb - 0.5, hd + 0.35), Vector3(bw * 0.75, 0.16, 0.7), MY.karo("sus"))
				my.kutu_tek(Vector3(x0 + bw / 2.0, 0.06, hd + 0.3), Vector3(bw * 0.7, 0.12, 0.6), MY.karo("tas"))
		# üst katlar
		for f in range(1, kat):
			var y0 := zb + (f - 1) * kb
			for b in nb:
				if cumba and b >= c0 and b <= c1:
					continue
				var x0 := -hw + b * bw
				var karo := pencere if (b + f) % 3 != 1 else pencere2
				if nb >= 3 and b == nb / 2 and f % 2 == 0 and not balkon:
					karo = "pencere_d"
				my.u2.x = rng.randf()
				my.duvar(Vector3(x0, 0, hd), Vector3.RIGHT, bw, y0, y0 + kb, MY.karo(karo))
				my.u2.x = 0.0
				if balkon and (b + f) % 2 == 0:
					_balkon(my, x0 + bw / 2.0, y0, hd, bw, rs)
				elif not sanayi and not (f == 1 and dukkan != ""):
					# (dükkânlı binada birinci kat penceresinin altı tabela bandı: oraya bir şey konmaz)
					var r := rs.randf()
					if karo in SAKSILI and r < 0.22:
						ESYA.pencere_saksisi(my, x0 + bw * 0.27, x0 + bw * 0.73, y0 + 0.72, hd, rs)
					elif r > 0.84:
						ESYA.klima(my, x0 + bw / 2.0 + rs.randf_range(-0.3, 0.3), y0 + 0.36, hd)
		my.u2.x = 0.0
		# kat kornişleri ve köşe pilastrları
		for f in range(1, kat):
			var y := zb + (f - 1) * kb
			my.kutu_tek(Vector3(0, y + 0.05, hd + 0.09), Vector3(w + 0.06, 0.24, 0.18), MY.karo("sus"))
		if kat >= 2:
			for s: float in [-1.0, 1.0]:
				my.kutu_tek(Vector3(s * (hw - 0.17), zb + (H - zb) / 2.0, hd + 0.06), Vector3(0.34, H - zb, 0.12), MY.karo("sus"))
		# cumba
		if cumba:
			_cumba(my, -hw + c0 * bw, -hw + (c1 + 1) * bw, zb, H - 0.35, kb, hd, c1 - c0 + 1)
		# dükkân: tabela bandı, tabela, tente
		if dukkan != "" and not sanayi:
			var sb0 := 0
			var sb1 := nb - 1
			if kapi_bolme == 0:
				sb0 = 1
			elif kapi_bolme == nb - 1:
				sb1 = nb - 2
			var sx0 := -hw + sb0 * bw + 0.12
			var sx1 := -hw + (sb1 + 1) * bw - 0.12
			var sg := sx1 - sx0
			my.u2.x = 0.0
			my.kutu(Vector3((sx0 + sx1) / 2.0, zb + 0.32, hd + 0.1), Vector3(sg, 0.92, 0.2), MY.karo("siyah"), MY.karo("siyah"), MY.karo("siyah"))
			var tg := minf(sg - 0.3, 0.86 * 4.4)
			my.u2.x = 1.0
			var tabela: String = p.get("tabela", dukkan)
			my.kutu(Vector3((sx0 + sx1) / 2.0, zb + 0.32, hd + 0.24), Vector3(tg, 0.86, 0.12), MY.karo("tabela_" + tabela), MY.karo("sus"), MY.karo("sus"))
			my.u2.x = 0.0
			if p.get("tente", false):
				_tente(my, sx0 + 0.05, sx1 - 0.05, zb - 0.22, hd)
			esnaf.append([my.xf * Vector3((sx0 + sx1) / 2.0 + rng.randf_range(-1.0, 1.0), 0, hd + 1.1), my.xf.basis * Vector3.BACK, dukkan])
		elif sanayi and dukkan != "":
			my.u2.x = 1.0
			my.kutu(Vector3(0, zb + 0.35, hd + 0.18), Vector3(minf(w - 0.8, 3.8), 0.86, 0.14), MY.karo("tabela_" + dukkan), MY.karo("sus"), MY.karo("sus"))
			my.u2.x = 0.0
	else:
		my.duvar(Vector3(-hw, 0, hd), Vector3.RIGHT, w, 0.0, H, MY.karo("duvar_duz"))

	# ---------------- YANLAR (±X) ve ARKA (-Z)
	var nbs := maxi(1, roundi(d / BAY))
	var bws := d / nbs
	for s: int in [-1, 1]:
		var yn := Vector3(s, 0, 0)
		var bitisik: bool = p.get("sol_bitisik" if s < 0 else "sag_bitisik", false)
		# sağ yüz (+X): +Z'den -Z'ye; sol yüz (-X): -Z'den +Z'ye
		var o := Vector3(s * hw, 0, hd if s > 0 else -hd)
		var sag := Vector3(0, 0, -1) if s > 0 else Vector3(0, 0, 1)
		if not _gorunur(my, yn):
			my.duvar(o, sag, d, 0.0 if zemin_ver else zb, H if ust_ver else zb, MY.karo("duvar_duz"))
			continue
		for b in nbs:
			var ob := o + sag * (b * bws)
			for f in kat:
				if (f == 0 and not zemin_ver) or (f > 0 and not ust_ver):
					continue
				var y0 := 0.0 if f == 0 else zb + (f - 1) * kb
				var y1 := zb if f == 0 else y0 + kb
				var karo := "duvar_duz"
				my.u2.x = 0.0
				if sanayi:
					karo = "tugla" if f == 0 else ("pencere_sanayi" if b % 2 == 0 else "tugla")
				elif not bitisik:
					if f == 0:
						karo = "zemin_pencere" if b % 2 == 1 else "duvar_duz"
					else:
						karo = "pencere_e" if (b + f) % 2 == 0 else pencere
						my.u2.x = rng.randf()
				my.duvar(ob, sag, bws, y0, y1, MY.karo(karo))
	my.u2.x = 0.0
	if _gorunur(my, Vector3.FORWARD):
		for b in nb:
			var ob := Vector3(hw - b * bw, 0, -hd)
			for f in kat:
				if (f == 0 and not zemin_ver) or (f > 0 and not ust_ver):
					continue
				var y0 := 0.0 if f == 0 else zb + (f - 1) * kb
				var y1 := zb if f == 0 else y0 + kb
				var karo := "duvar_duz"
				my.u2.x = 0.0
				if sanayi:
					karo = "tugla"
				elif f > 0:
					karo = "pencere_e" if b % 2 == 0 else pencere
					my.u2.x = rng.randf()
				elif b % 2 == 1:
					karo = "zemin_pencere"
				my.duvar(ob, Vector3.LEFT, bw, y0, y1, MY.karo(karo))
	else:
		my.duvar(Vector3(hw, 0, -hd), Vector3.LEFT, w, 0.0 if zemin_ver else zb, H if ust_ver else zb, MY.karo("duvar_duz"))
	my.u2.x = 0.0

	# ---------------- ÇATI
	if not ust_ver:
		pass
	elif p.get("cati", "duz") == "kiremit" and not sanayi:
		my.kutu_tek(Vector3(0, H + 0.12, 0), Vector3(w + 0.3, 0.3, d + 0.3), MY.karo("sus"))
		var e := 0.4
		if w >= d:
			_kiremit(my, hw + e, hd + e, H + 0.27, clampf(minf(w, d) * 0.3, 1.2, 3.2))
		else:
			var kayit := my.xf
			my.xf = my.xf * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
			_kiremit(my, hd + e, hw + e, H + 0.27, clampf(minf(w, d) * 0.3, 1.2, 3.2))
			my.xf = kayit
		if rng.randf() < 0.7:
			my.kutu_tek(Vector3(rng.randf_range(-hw * 0.5, hw * 0.5), H + 1.6, rng.randf_range(-hd * 0.3, hd * 0.3)), Vector3(0.55, 2.0, 0.55), MY.karo("tugla"))
	else:
		my.kutu_tek(Vector3(0, H + 0.12, 0), Vector3(w + 0.3, 0.3, d + 0.3), MY.karo("sus"))
		my.dortgen(Vector3(-hw, H + 0.28, hd), Vector3(hw, H + 0.28, hd), Vector3(hw, H + 0.28, -hd), Vector3(-hw, H + 0.28, -hd), MY.karo("dam_duz"))
		var pr := MY.karo("sus_renkli")
		var ph := 0.55
		my.kutu(Vector3(0, H + 0.27 + ph / 2.0, hd - 0.1), Vector3(w + 0.1, ph, 0.22), pr, pr, MY.karo("sus"))
		my.kutu(Vector3(0, H + 0.27 + ph / 2.0, -hd + 0.1), Vector3(w + 0.1, ph, 0.22), pr, pr, MY.karo("sus"))
		my.kutu(Vector3(hw - 0.1, H + 0.27 + ph / 2.0, 0), Vector3(0.22, ph, d - 0.2), pr, pr, MY.karo("sus"))
		my.kutu(Vector3(-hw + 0.1, H + 0.27 + ph / 2.0, 0), Vector3(0.22, ph, d - 0.2), pr, pr, MY.karo("sus"))
		# dam üstü: merdiven başı, su deposu, baca
		if w > 6.0 and d > 6.0 and rng.randf() < 0.6:
			var mx := rng.randf_range(-hw + 2.0, hw - 2.0)
			var mz := rng.randf_range(-hd + 2.0, hd - 2.0)
			my.kutu(Vector3(mx, H + 1.4, mz), Vector3(2.0, 2.3, 2.4), MY.karo("sus_renkli"), MY.karo("sus_renkli"), MY.karo("dam_duz"))
		if rng.randf() < 0.6:
			var dx := rng.randf_range(-hw + 1.0, hw - 1.0)
			var dz := rng.randf_range(-hd + 1.0, hd - 1.0)
			my.kutu_tek(Vector3(dx, H + 0.9, dz), Vector3(1.1, 0.9, 1.1), MY.karo("beyaz"))
			my.kutu_tek(Vector3(dx, H + 0.4, dz), Vector3(0.9, 0.3, 0.9), MY.karo("metal"))

	my.xf = eski_xf
	my.u2 = Vector2.ZERO
	# çarpışma (dünya ekseninde kutu)
	if not p.get("carp_yok", false):
		var boyut := Vector3(w, H, d) if yon % 2 == 0 else Vector3(d, H, w)
		carp.append([merkez + Vector3(0, H / 2.0, 0), boyut])


## Yüz kameraya dönük olabilir mi (kamera hep kuzeye baktığından kuzeye bakan yüzler hiç görünmez).
static func _gorunur(my: MY, yerel_n: Vector3) -> bool:
	return (my.xf.basis * yerel_n).z > -0.7


static func _balkon(my: MY, x: float, y: float, hd: float, bw: float, rs: RandomNumberGenerator = null) -> void:
	var bg := bw * 0.78
	if rs != null:
		# balkonda saksılar, bazen çamaşır ipi, bazen uydu çanağı
		if rs.randf() < 0.5:
			ESYA.saksi_cicek(my, Vector3(x - bg / 2.0 + 0.25, y + 0.16, hd + 0.82), rs, 1.2)
		if rs.randf() < 0.3:
			ESYA.saksi_cicek(my, Vector3(x + bg / 2.0 - 0.25, y + 0.16, hd + 0.82), rs, 1.0)
		var r := rs.randf()
		if r < 0.3:
			ESYA.camasir_ipi(my, x - bg / 2.0 + 0.1, x + bg / 2.0 - 0.1, y + 1.75, hd + 0.75, rs)
		elif r > 0.85:
			ESYA.uydu_canagi(my, Vector3(x + bg / 2.0 - 0.35, y + 0.16, hd + 0.45))
	my.kutu_tek(Vector3(x, y + 0.08, hd + 0.55), Vector3(bg, 0.16, 1.1), MY.karo("sus"))
	var kr := MY.karo_parca("korkuluk", 0.0, 0.55, 1.0, 1.0)
	my.duvar(Vector3(x - bg / 2.0, 0, hd + 1.1), Vector3.RIGHT, bg, y + 0.16, y + 1.05, kr)
	my.duvar(Vector3(x + bg / 2.0, 0, hd + 1.1), Vector3.FORWARD, 1.1, y + 0.16, y + 1.05, kr)
	my.duvar(Vector3(x - bg / 2.0, 0, hd), Vector3.BACK, 1.1, y + 0.16, y + 1.05, kr)
	my.kutu_tek(Vector3(x, y + 1.08, hd + 1.08), Vector3(bg + 0.04, 0.07, 0.07), MY.karo("metal"))


## Cumba (Osmanlı çıkması): x0..x1 arası, ys'den ye'ye, duvardan 0.95 m dışarı.
static func _cumba(my: MY, x0: float, x1: float, ys: float, ye: float, kb: float, hd: float, bolme: int) -> void:
	var dc := 0.95
	var zf := hd + dc
	var genis := x1 - x0
	var bg := genis / bolme
	var kat_say := maxi(1, int(round((ye - ys) / kb)))
	var kh := (ye - ys) / kat_say
	for f in kat_say:
		var y0 := ys + f * kh
		for b in bolme:
			my.u2.x = randf_kuru(x0 + b * 7.0 + f * 13.0)
			my.duvar(Vector3(x0 + b * bg, 0, zf), Vector3.RIGHT, bg, y0, y0 + kh, MY.karo("pencere_cumba"))
		my.u2.x = 0.0
		var yan := MY.karo_parca("pencere_cumba", 0.12, 0.0, 0.5, 1.0)
		my.duvar(Vector3(x1, 0, zf), Vector3.FORWARD, dc, y0, y0 + kh, yan)
		my.duvar(Vector3(x0, 0, hd), Vector3.BACK, dc, y0, y0 + kh, yan)
		my.kutu_tek(Vector3((x0 + x1) / 2.0, y0 + 0.05, zf + 0.04), Vector3(genis + 0.12, 0.16, 0.14), MY.karo("sus"))
	# alt eğim (ahşap) ve konsollar
	var ah := MY.karo("ahsap")
	my.dortgen(Vector3(x0, ys - 0.85, hd), Vector3(x1, ys - 0.85, hd), Vector3(x1, ys, zf), Vector3(x0, ys, zf), ah)
	var u := ah.get_center()
	my.ucgen(Vector3(x1, ys - 0.85, hd), Vector3(x1, ys, hd), Vector3(x1, ys, zf), u, u, u)
	my.ucgen(Vector3(x0, ys, hd), Vector3(x0, ys - 0.85, hd), Vector3(x0, ys, zf), u, u, u)
	# başlık
	my.kutu_tek(Vector3((x0 + x1) / 2.0, ye + 0.12, hd + dc / 2.0 + 0.05), Vector3(genis + 0.3, 0.26, dc + 0.25), MY.karo("sus"))
	my.u2.x = 0.0


static func randf_kuru(t: float) -> float:
	return fposmod(sin(t * 12.9898 + 78.233) * 43758.5453, 1.0)


## Çizgili tente: duvara y'de tutturulur, 1.35 m dışarı ve 0.7 m aşağı eğilir.
static func _tente(my: MY, x0: float, x1: float, y: float, hd: float) -> void:
	var r := MY.karo("tente")
	var cik := 1.35
	var dus := 0.72
	my.dortgen(Vector3(x0, y - dus, hd + cik), Vector3(x1, y - dus, hd + cik), Vector3(x1, y, hd + 0.02), Vector3(x0, y, hd + 0.02), r)
	my.duvar(Vector3(x0, 0, hd + cik), Vector3.RIGHT, x1 - x0, y - dus - 0.26, y - dus, MY.karo_parca("tente", 0.0, 0.7, 1.0, 1.0))
	var u := r.get_center()
	my.ucgen(Vector3(x1, y - dus - 0.26, hd + cik), Vector3(x1, y, hd + 0.02), Vector3(x1, y - dus, hd + cik), u, u, u)
	my.ucgen(Vector3(x0, y, hd + 0.02), Vector3(x0, y - dus - 0.26, hd + cik), Vector3(x0, y - dus, hd + cik), u, u, u)


## Kırma kiremit çatı: W ≥ D varsayılır (yarı genişlik/yarı derinlik, saçak dahil).
static func _kiremit(my: MY, W: float, D: float, H: float, hr: float) -> void:
	var r := W - D
	var serit := maxi(1, int(ceil(W * 2.0 / 3.5)))
	for k in serit:
		var t0 := float(k) / serit
		var t1 := float(k + 1) / serit
		var ax := lerpf(-W, W, t0)
		var bx := lerpf(-W, W, t1)
		var cx := lerpf(-r, r, t1)
		var dx := lerpf(-r, r, t0)
		var uv := MY.karo("kiremit")
		# ön (+Z) ve arka (-Z)
		my.dortgen(Vector3(ax, H, D), Vector3(bx, H, D), Vector3(cx, H + hr, 0), Vector3(dx, H + hr, 0), uv)
		my.dortgen(Vector3(-ax, H, -D), Vector3(-bx, H, -D), Vector3(-cx, H + hr, 0), Vector3(-dx, H + hr, 0), uv)
	var u := MY.karo("kiremit")
	var ua := Vector2(u.position.x, u.end.y)
	var ub := Vector2(u.end.x, u.end.y)
	var uc := Vector2(u.get_center().x, u.position.y)
	my.ucgen(Vector3(W, H, D), Vector3(W, H, -D), Vector3(r, H + hr, 0), ua, ub, uc)
	my.ucgen(Vector3(-W, H, -D), Vector3(-W, H, D), Vector3(-r, H + hr, 0), ua, ub, uc)
	# mahya
	my.kutu_tek(Vector3(0, H + hr + 0.05, 0), Vector3(maxf(r * 2.0, 0.3) + 0.2, 0.14, 0.22), MY.karo("kiremit"))
