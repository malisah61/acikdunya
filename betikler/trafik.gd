extends Node3D
## Şehir trafiği: havuzdan gelen arabalar ve taksiler yol ağında sağ şeritte gider, kavşakta döner,
## önünde oyuncu, yaya ya da başka araç varsa yavaşlayıp durur (uzun beklerse korna çalar).
## Yol ağı harita.gd'den: düğümler (60i, 60j) kavşakları, kenarlar yol_bati / yol_kuzey.
## Performans: araç başına tek çizim (KayKit modeli, paylaşılan mesh), gölge yalnız yakındakilerde,
## görüş dışına çıkan ya da uzaklaşan araç havuza döner ve görünmeyen bir yolda yeniden doğar.

const H := preload("res://betikler/sehir/harita.gd")
const KAYNAK := preload("res://betikler/sehir/kaynaklar.gd")
const MY := preload("res://betikler/sehir/mesh_yapici.gd")

const SAYI := 9
const ICERDE_SAYI := 3
const SERIT := 1.55
## Kavşak merkezinden düz yolun başladığı mesafe (kavşak dönüşü bunun içinde)
const KAVSAK_PAY := 6.5
const HIZ := 9.0
const HIZ_ARNAVUT := 6.0
const UZAK := 115.0
const MODELLER := ["araba_sedan", "araba_hatchback", "taksi", "araba_stationwagon", "taksi", "araba_sedan", "araba_hatchback", "taksi", "araba_stationwagon"]

var oyuncu: Node3D
var kamera: Node
var kalabalik: Node
var araclar: Array = []
var _rng := RandomNumberGenerator.new()
var _meshler := {}
var _sayac := 0.0


class Arac:
	var govde: AnimatableBody3D
	var mi: MeshInstance3D
	var aktif := false
	var a := Vector2i.ZERO      # çıkılan kavşak
	var b := Vector2i.ZERO      # gidilen kavşak
	var s := 0.0                # düz yolda alınan yol
	var uzun := 0.0
	var donus := false
	var t := 0.0                # dönüş eğrisi parametresi
	var p0 := Vector3.ZERO
	var p1 := Vector3.ZERO
	var p2 := Vector3.ZERO
	var don_uzun := 1.0
	var sonraki := Vector2i.ZERO
	var hiz := 0.0
	var hedef_hiz := HIZ
	var bekleme := 0.0
	var korna_t := 0.0
	var engel_sayac := 0.0
	var engelli := false


func kur() -> void:
	_rng.seed = 4242
	KAYNAK.hazirla()
	for ad in MODELLER:
		if not _meshler.has(ad):
			_meshler[ad] = _mesh_yap(ad)
	for k in SAYI:
		var ar := Arac.new()
		ar.govde = AnimatableBody3D.new()
		ar.govde.name = "Arac%d" % k
		ar.govde.collision_layer = 1
		ar.govde.collision_mask = 0
		ar.govde.sync_to_physics = false
		var cs := CollisionShape3D.new()
		var kutu := BoxShape3D.new()
		kutu.size = Vector3(1.9, 1.5, 4.2)
		cs.shape = kutu
		cs.position = Vector3(0, 0.75, 0)
		ar.govde.add_child(cs)
		ar.mi = MeshInstance3D.new()
		ar.mi.mesh = _meshler[MODELLER[k % MODELLER.size()]]
		ar.govde.add_child(ar.mi)
		ar.govde.visible = false
		ar.govde.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(ar.govde)
		araclar.append(ar)


func _mesh_yap(ad: String) -> Mesh:
	var d: Dictionary = KAYNAK.modeller.get(ad, {})
	if d.is_empty():
		# başsız çalışmada model yok: mantık aynı çalışsın diye basit kutu
		var bm := BoxMesh.new()
		bm.size = Vector3(1.8, 1.4, 4.0)
		return bm
	var my := MY.new()
	my.ekle_dizi(d, Transform3D.IDENTITY)
	return my.mesh(KAYNAK.paket_mat[d["paket"]])


# ------------------------------------------------------------------ yol ağı
static func dugum(c: Vector2i) -> Vector3:
	return Vector3(c.x * H.PARCA, 0.0, c.y * H.PARCA)


static func komsular(c: Vector2i) -> Array:
	var l := []
	if H.yol_kuzey(c.x, c.y):
		l.append(Vector2i(c.x + 1, c.y))
	if H.yol_kuzey(c.x - 1, c.y):
		l.append(Vector2i(c.x - 1, c.y))
	if H.yol_bati(c.x, c.y):
		l.append(Vector2i(c.x, c.y + 1))
	if H.yol_bati(c.x, c.y - 1):
		l.append(Vector2i(c.x, c.y - 1))
	return l


static func _yon(a: Vector2i, b: Vector2i) -> Vector3:
	return Vector3(b.x - a.x, 0.0, b.y - a.y).normalized()


static func _sag(d: Vector3) -> Vector3:
	return d.cross(Vector3.UP)


func _arnavut(a: Vector2i, b: Vector2i) -> bool:
	var m := (dugum(a) + dugum(b)) * 0.5
	# yolun iki yanındaki parçalar
	var d := _yon(a, b)
	var s := _sag(d) * 10.0
	return H.yol_arnavut(H.semt(m + s), H.semt(m - s))


## Düz yol: a'dan b'ye sağ şerit, kavşak paylarını bırakarak.
func _duz_bas(ar: Arac) -> Vector3:
	var d := _yon(ar.a, ar.b)
	return dugum(ar.a) + d * KAVSAK_PAY + _sag(d) * SERIT


func _sonraki_sec(ar: Arac) -> Vector2i:
	var l := komsular(ar.b)
	var secenek := []
	for c in l:
		if c != ar.a:
			secenek.append(c)
	if secenek.is_empty():
		return ar.a
	# düz gitmeyi biraz daha çok sever
	var duz: Vector2i = ar.b + (ar.b - ar.a)
	if duz in secenek and _rng.randf() < 0.45:
		return duz
	return secenek[_rng.randi() % secenek.size()]


func _donus_kur(ar: Arac) -> void:
	var d1 := _yon(ar.a, ar.b)
	var d2 := _yon(ar.b, ar.sonraki)
	var m := dugum(ar.b)
	ar.p0 = m - d1 * KAVSAK_PAY + _sag(d1) * SERIT
	ar.p2 = m + d2 * KAVSAK_PAY + _sag(d2) * SERIT
	if d1.dot(d2) > 0.9:
		ar.p1 = (ar.p0 + ar.p2) * 0.5
	elif d1.dot(d2) < -0.9:
		ar.p1 = m + d1 * 3.0
		ar.p0 = m - d1 * KAVSAK_PAY + _sag(d1) * SERIT
	else:
		ar.p1 = m + _sag(d1) * SERIT + _sag(d2) * SERIT
	# yaklaşık eğri uzunluğu
	var u := 0.0
	var on := ar.p0
	for k in range(1, 7):
		var q := _bezier(ar, k / 6.0)
		u += on.distance_to(q)
		on = q
	ar.don_uzun = maxf(u, 1.0)
	ar.donus = true
	ar.t = 0.0


static func _bezier(ar: Arac, t: float) -> Vector3:
	var u := 1.0 - t
	return ar.p0 * u * u + ar.p1 * 2.0 * u * t + ar.p2 * t * t


func _yolu_kur(ar: Arac, a: Vector2i, b: Vector2i, s: float) -> void:
	ar.a = a
	ar.b = b
	ar.uzun = H.PARCA - 2.0 * KAVSAK_PAY
	ar.s = s
	ar.donus = false
	ar.hedef_hiz = HIZ_ARNAVUT if _arnavut(a, b) else HIZ
	ar.sonraki = _sonraki_sec(ar)


# ------------------------------------------------------------------ yerleştirme
## Kamera kuzeye eğik bakar: oyuncunun ~22 m güneyinden ~50 m kuzeyine, ±36 m yana kadar görünür.
func _gorunurde(q: Vector3) -> bool:
	var p := oyuncu.global_position
	return q.z < p.z + 24.0 and q.z > p.z - 56.0 and absf(q.x - p.x) < 40.0


func _yerlestir(ar: Arac, ilk: bool) -> bool:
	var p := oyuncu.global_position
	var pi := roundi(p.x / H.PARCA)
	var pj := roundi(p.z / H.PARCA)
	for deneme in 12:
		var a := Vector2i(pi + _rng.randi_range(-2, 2), pj + _rng.randi_range(-2, 1))
		var l := komsular(a)
		if l.is_empty():
			continue
		var b: Vector2i = l[_rng.randi() % l.size()]
		var s := _rng.randf_range(0.0, H.PARCA - 2.0 * KAVSAK_PAY)
		var d := _yon(a, b)
		var q := dugum(a) + d * (KAVSAK_PAY + s) + _sag(d) * SERIT
		var uz := q.distance_to(p)
		if uz < 14.0 or uz > 100.0:
			continue
		if not ilk and _gorunurde(q):
			continue
		if _dolu(q, ar):
			continue
		_yolu_kur(ar, a, b, s)
		ar.aktif = true
		ar.hiz = ar.hedef_hiz * 0.7
		ar.bekleme = 0.0
		ar.govde.visible = true
		ar.govde.process_mode = Node.PROCESS_MODE_INHERIT
		ar.govde.global_position = q
		ar.govde.rotation.y = atan2(d.x, d.z)
		return true
	return false


func _dolu(q: Vector3, haric: Arac) -> bool:
	for o in araclar:
		if o != haric and o.aktif and o.govde.global_position.distance_to(q) < 9.0:
			return true
	return false


func _havuza(ar: Arac) -> void:
	ar.aktif = false
	ar.govde.visible = false
	ar.govde.process_mode = Node.PROCESS_MODE_DISABLED
	ar.govde.global_position = Vector3(0, -50, 0)


func ilk_yerlesim() -> void:
	for ar in araclar:
		_yerlestir(ar, true)


func hepsini_yerlestir() -> void:
	for ar in araclar:
		_havuza(ar)
	ilk_yerlesim()


# ------------------------------------------------------------------ hareket
func _hedef_sayi() -> int:
	var n := SAYI
	if kamera != null and kamera.ic_mekan > 0:
		n = ICERDE_SAYI
	var saat := fmod(Oyun.dakika / 60.0, 24.0)
	if saat < 6.0 or saat > 23.0:
		n = mini(n, 3)
	return n


func _process(delta: float) -> void:
	if oyuncu == null or araclar.is_empty():
		return
	delta = minf(delta, 0.1)
	var p := oyuncu.global_position
	_sayac -= delta
	if _sayac <= 0.0:
		_sayac = 0.5
		_yonet(p)
	for ar: Arac in araclar:
		if ar.aktif:
			_sur(ar, delta, p)


func _yonet(p: Vector3) -> void:
	var hedef := _hedef_sayi()
	var aktif := 0
	for ar: Arac in araclar:
		if ar.aktif:
			aktif += 1
	for ar: Arac in araclar:
		if ar.aktif:
			var q := ar.govde.global_position
			var d := q.distance_to(p)
			ar.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d < 40.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# uzaklaşan ya da fazla olan (görünmüyorsa) havuza döner
			if d > UZAK or (aktif > hedef and not _gorunurde(q)):
				_havuza(ar)
				aktif -= 1
		elif aktif < hedef and _rng.randf() < 0.5:
			if _yerlestir(ar, false):
				aktif += 1


func _sur(ar: Arac, delta: float, p: Vector3) -> void:
	var q := ar.govde.global_position
	var ileri := Vector3(sin(ar.govde.rotation.y), 0.0, cos(ar.govde.rotation.y))
	# engel denetimi (her karede değil)
	ar.engel_sayac -= delta
	if ar.engel_sayac <= 0.0:
		ar.engel_sayac = 0.12
		ar.engelli = _engel_var(ar, q, ileri, p)
	var hedef := 0.0 if ar.engelli else ar.hedef_hiz * (0.6 if ar.donus else 1.0)
	if Oyun.hava == "yagmur":
		hedef *= 0.8
	var ivme := 9.0 if hedef < ar.hiz else 3.0
	ar.hiz = move_toward(ar.hiz, hedef, ivme * delta)
	# uzun bekleme: korna (oyuncu yoldaysa)
	if ar.engelli and ar.hiz < 0.3:
		ar.bekleme += delta
	elif ar.bekleme > 5.0 and ar.hiz < 2.0:
		ar.bekleme += delta
		if ar.bekleme > 2.5 and ar.korna_t <= 0.0 and q.distance_to(p) < 14.0:
			Ses.cal("korna", q)
			ar.korna_t = 6.0
	else:
		ar.bekleme = 0.0
	ar.korna_t = maxf(0.0, ar.korna_t - delta)
	var adim := ar.hiz * delta
	if adim <= 0.0:
		return
	var yeni := q
	var yon := ileri
	if not ar.donus:
		ar.s += adim
		var d := _yon(ar.a, ar.b)
		if ar.s >= ar.uzun:
			_donus_kur(ar)
			yeni = ar.p0
			yon = d
		else:
			yeni = _duz_bas(ar) + d * ar.s
			yon = d
	else:
		ar.t += adim / ar.don_uzun
		if ar.t >= 1.0:
			var on_a := ar.b
			_yolu_kur(ar, on_a, ar.sonraki, 0.0)
			var d := _yon(ar.a, ar.b)
			yeni = _duz_bas(ar)
			yon = d
		else:
			yeni = _bezier(ar, ar.t)
			var tt := minf(ar.t + 0.05, 1.0)
			var on := _bezier(ar, tt) - _bezier(ar, maxf(ar.t - 0.05, 0.0))
			if on.length_squared() > 1e-6:
				yon = on.normalized()
	ar.govde.global_position = yeni
	ar.govde.rotation.y = lerp_angle(ar.govde.rotation.y, atan2(yon.x, yon.z), minf(1.0, delta * 10.0))


## Önünde (şerit genişliğinde, durma mesafesinde) oyuncu, yaya ya da araç var mı?
func _engel_var(ar: Arac, q: Vector3, ileri: Vector3, p: Vector3) -> bool:
	var bak := 4.0 + ar.hiz * 0.9
	if _onunde(q, ileri, p, bak, 1.6):
		return true
	# uzun beklediyse (sıkışma) yaya ve araçlara aldırmadan yavaşça yoluna devam eder
	if ar.bekleme > 5.0:
		return false
	for o: Arac in araclar:
		if o == ar or not o.aktif:
			continue
		var oq := o.govde.global_position
		if absf(oq.x - q.x) > 14.0 or absf(oq.z - q.z) > 14.0:
			continue
		if _onunde(q, ileri, oq, bak + 2.5, 1.4):
			# karşılıklı kilitlenmeyi önle: ikisi de birbirini görüyorsa sağdaki geçsin
			var o_ileri := Vector3(sin(o.govde.rotation.y), 0.0, cos(o.govde.rotation.y))
			if o.engelli and _onunde(oq, o_ileri, q, bak + 2.5, 1.4) and ar.govde.get_instance_id() < o.govde.get_instance_id():
				continue
			return true
	if kalabalik != null:
		for s in kalabalik.sakinler:
			if s.evde:
				continue
			var sq: Vector3 = s.global_position
			if absf(sq.x - q.x) > 12.0 or absf(sq.z - q.z) > 12.0:
				continue
			if _onunde(q, ileri, sq, bak, 1.4):
				return true
	return false


static func _onunde(q: Vector3, ileri: Vector3, x: Vector3, bak: float, yan: float) -> bool:
	var f := x - q
	f.y = 0.0
	var on := f.dot(ileri)
	if on < 1.0 or on > bak + 2.1:
		return false
	var sag := ileri.cross(Vector3.UP)
	return absf(f.dot(sag)) < yan
