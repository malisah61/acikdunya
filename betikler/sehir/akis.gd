extends Node3D
## Açık dünya akışı: oyuncunun çevresindeki parçaları ARKA PLANDA üretir (WorkerThreadPool),
## sahneye kare başına süre bütçesiyle ekler, uzaklaşanları siler → büyük harita, takılma yok.
## Gece: en yakın lambaların ışık lekeleri, pencere ışıkları ve oyuncuyu gösteren "delik" gölgelendiriciye verilir.

const H := preload("res://betikler/sehir/harita.gd")
const PARCA := preload("res://betikler/sehir/parca.gd")
const KAYNAK := preload("res://betikler/sehir/kaynaklar.gd")

## Oyuncunun parçası etrafında yüklü tutulan yarıçap (parça): 2 → 5x5 = 25 parça (300 m)
const YARICAP := 2
## Bundan uzak parçalar silinir (ileri-geri gidip gelmede yeniden üretmesin diye bir halka pay)
const SIL_YARICAP := 3
## Aynı anda en fazla kaç parça üretilir (telefonda iki çekirdeği boğmasın)
const ES_ZAMANLI := 2
## Bir karede sahneye ekleme için en fazla süre (ms)
const KARE_BUTCE := 3.0
## Gece ışık lekesi verilen en yakın lamba sayısı (gölgelendiricide 12 yer var)
const LAMBA_SAY := 12

signal parca_yuklendi(c: Vector2i, sonuc: Dictionary)
signal parca_silindi(c: Vector2i)

var hedef: Node3D
var kamera: Camera3D
var parcalar := {}
var _bekleyen := {}
var _hazir: Array = []
var _lambalar := {}
var _merkez := Vector2i(99999, 99999)
## Sahneye kademeli eklenen parça: [c, sonuç, kök düğüm, sıradaki adım]
var _ekleniyor: Array = []
## Silinecek parçalar (kare başına bir tane: takılma olmasın)
var _silinecek: Array = []
var _lamba_sayac := 0.0
var _gece := 0.0
var deniz: MeshInstance3D
## Ölçüm: parça üretim süreleri (ms) ve sahneye ekleme süreleri
var uretim_ms: Array = []
var ekleme_ms: Array = []


class IsKutusu:
	extends RefCounted
	var c := Vector2i.ZERO
	var sonuc := {}
	var ms := 0.0


func _ready() -> void:
	KAYNAK.hazirla()
	_sinirlar_kur()
	_deniz_kur()


## Başlangıçta oyuncunun çevresini beklemeden kurar (yükleme ekranı sırasında).
func hemen_yukle(p: Vector3, yaricap := 1) -> void:
	KAYNAK.hazirla()
	var m := H.parca_of(p)
	for dz in range(-yaricap, yaricap + 1):
		for dx in range(-yaricap, yaricap + 1):
			var c := m + Vector2i(dx, dz)
			if parcalar.has(c):
				continue
			var t0 := Time.get_ticks_usec()
			var s := PARCA.uret(c.x, c.y)
			uretim_ms.append((Time.get_ticks_usec() - t0) / 1000.0)
			_sahneye_ekle(c, s)
	_merkez = Vector2i(99999, 99999)


## Çıkarken arka plandaki işlerin bitmesini bekle (yoksa motor kapanırken çöker).
func _exit_tree() -> void:
	for c in _bekleyen.keys():
		WorkerThreadPool.wait_for_task_completion(_bekleyen[c]["id"])
	_bekleyen.clear()


func _uret_is(k: IsKutusu) -> void:
	var t0 := Time.get_ticks_usec()
	k.sonuc = PARCA.uret(k.c.x, k.c.y)
	k.ms = (Time.get_ticks_usec() - t0) / 1000.0


func _process(delta: float) -> void:
	if hedef == null:
		return
	var m := H.parca_of(hedef.global_position)
	if m != _merkez:
		_merkez = m
		_temizle()
	_planla()
	# biten işleri topla
	for c in _bekleyen.keys():
		var b: Dictionary = _bekleyen[c]
		if WorkerThreadPool.is_task_completed(b["id"]):
			WorkerThreadPool.wait_for_task_completion(b["id"])
			var k: IsKutusu = b["kutu"]
			uretim_ms.append(k.ms)
			_hazir.append([c, k.sonuc])
			_bekleyen.erase(c)
	# silme: kare başına bir parça
	if not _silinecek.is_empty():
		var n: Node = _silinecek.pop_back()
		if is_instance_valid(n):
			n.queue_free()
	# bütçeyle sahneye ekle (yakın olan önce), her parça birkaç adımda
	var t0 := Time.get_ticks_usec()
	while (Time.get_ticks_usec() - t0) / 1000.0 < KARE_BUTCE:
		if _ekleniyor.is_empty():
			if _hazir.is_empty():
				break
			_hazir.sort_custom(func(a, b) -> bool: return (a[0] - _merkez).length_squared() < (b[0] - _merkez).length_squared())
			var h: Array = _hazir.pop_front()
			var c: Vector2i = h[0]
			if absi(c.x - _merkez.x) > SIL_YARICAP or absi(c.y - _merkez.y) > SIL_YARICAP:
				continue
			_ekleniyor = [c, h[1], null, 0]
		var t1 := Time.get_ticks_usec()
		var bitti := _ekle_adim()
		ekleme_ms.append((Time.get_ticks_usec() - t1) / 1000.0)
		if bitti:
			_ekleniyor = []
	_lamba_sayac -= delta
	if _lamba_sayac <= 0.0:
		_lamba_sayac = 0.4
		_lambalari_guncelle()
	_golgelendirici_guncelle()


## Gerekli parçalar için arka plan işi başlatır (en yakın önce; aynı anda en fazla ES_ZAMANLI).
func _planla() -> void:
	KAYNAK.hazirla()
	if _bekleyen.size() >= ES_ZAMANLI:
		return
	var aday: Array = []
	for dz in range(-YARICAP, YARICAP + 1):
		for dx in range(-YARICAP, YARICAP + 1):
			var c := _merkez + Vector2i(dx, dz)
			if parcalar.has(c) or _bekleyen.has(c) or (not _ekleniyor.is_empty() and _ekleniyor[0] == c):
				continue
			var hazirda := false
			for h in _hazir:
				if h[0] == c:
					hazirda = true
					break
			if hazirda:
				continue
			aday.append(c)
	if aday.is_empty():
		return
	aday.sort_custom(func(a, b) -> bool: return (a - _merkez).length_squared() < (b - _merkez).length_squared())
	for c in aday:
		if _bekleyen.size() >= ES_ZAMANLI:
			break
		var k := IsKutusu.new()
		k.c = c
		var id := WorkerThreadPool.add_task(_uret_is.bind(k), false, "parca")
		_bekleyen[c] = {"id": id, "kutu": k}


func _temizle() -> void:
	for c in parcalar.keys():
		if absi(c.x - _merkez.x) > SIL_YARICAP or absi(c.y - _merkez.y) > SIL_YARICAP:
			var n: Node3D = parcalar[c]
			n.visible = false
			_silinecek.append(n)
			parcalar.erase(c)
			_lambalar.erase(c)
			parca_silindi.emit(c)


## Tek seferde (başlangıçta) parçayı tümüyle ekler.
func _sahneye_ekle(c: Vector2i, s: Dictionary) -> void:
	_ekleniyor = [c, s, null, 0]
	while not _ekle_adim():
		pass
	_ekleniyor = []


## Parçayı sahneye bir adım ekler (bina, zemin, KayKit, çarpışma 30'arlı gruplar); bitince true.
func _ekle_adim() -> bool:
	var c: Vector2i = _ekleniyor[0]
	var s: Dictionary = _ekleniyor[1]
	var adim: int = _ekleniyor[3]
	_ekleniyor[3] = adim + 1
	if adim == 0:
		var kok := Node3D.new()
		kok.name = "Parca_%d_%d" % [c.x, c.y]
		_ekleniyor[2] = kok
		var bina = s["bina"]
		if not bina.bos():
			var mi := MeshInstance3D.new()
			mi.mesh = bina.mesh(KAYNAK.bina_mat)
			kok.add_child(mi)
		return false
	var kok: Node3D = _ekleniyor[2]
	if adim == 1:
		var zemin = s["zemin"]
		if not zemin.bos():
			var mz := MeshInstance3D.new()
			mz.mesh = zemin.mesh(KAYNAK.zemin_mat)
			mz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kok.add_child(mz)
		for p in s["kaykit"]:
			var my = s["kaykit"][p]
			if my.bos():
				continue
			var mk := MeshInstance3D.new()
			mk.mesh = my.mesh(KAYNAK.paket_mat[p])
			kok.add_child(mk)
		add_child(kok)
		parcalar[c] = kok
		_lambalar[c] = s["lambalar"]
		return false
	# çarpışma kutuları 30'arlı
	var carp: Array = s["carp"]
	var bas := (adim - 2) * 30
	if bas < carp.size():
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		for i in range(bas, mini(bas + 30, carp.size())):
			var k: Array = carp[i]
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = k[1]
			cs.shape = sh
			cs.position = k[0]
			sb.add_child(cs)
		kok.add_child(sb)
		if bas + 30 < carp.size():
			return false
	parca_yuklendi.emit(c, s)
	return true


## Sahneye eklenmiş bir parça hazır mı (oyuncu yürüyebilir mi).
func hazir_mi(p: Vector3) -> bool:
	return parcalar.has(H.parca_of(p))


func bekleyen_sayisi() -> int:
	return _bekleyen.size() + _hazir.size() + (0 if _ekleniyor.is_empty() else 1)


# ------------------------------------------------------------------ ışık ve gölgelendirici
## ana.gd her kare çağırır: gece 0..1 (1 = tam gece)
func gece_ayarla(g: float) -> void:
	_gece = g


func _lambalari_guncelle() -> void:
	var dizi: Array = []
	if _gece > 0.05 and hedef:
		var p := hedef.global_position
		var aday: Array = []
		for c in _lambalar:
			if absi(c.x - _merkez.x) > 1 or absi(c.y - _merkez.y) > 1:
				continue
			for l in _lambalar[c]:
				aday.append(l)
		aday.sort_custom(func(a, b) -> bool: return a.distance_squared_to(p) < b.distance_squared_to(p))
		for i in mini(LAMBA_SAY, aday.size()):
			var l: Vector3 = aday[i]
			dizi.append(Vector4(l.x, l.y, l.z, 9.0))
	while dizi.size() < LAMBA_SAY:
		dizi.append(Vector4(0, -1000, 0, 0.01))
	KAYNAK.bina_mat.set_shader_parameter("lambalar", dizi)
	KAYNAK.zemin_mat.set_shader_parameter("lambalar", dizi)


func _golgelendirici_guncelle() -> void:
	var g := _gece
	KAYNAK.bina_mat.set_shader_parameter("gece_isik", clampf(g * 1.1, 0.0, 0.62))
	KAYNAK.bina_mat.set_shader_parameter("isik_guc", g * 1.6)
	KAYNAK.bina_mat.set_shader_parameter("lamba_guc", g * 1.1)
	KAYNAK.zemin_mat.set_shader_parameter("lamba_guc", g * 1.2)
	KAYNAK.su_mat.set_shader_parameter("gece", g)
	if hedef and kamera:
		KAYNAK.bina_mat.set_shader_parameter("oyuncu", hedef.global_position + Vector3(0, 1.0, 0))
		KAYNAK.bina_mat.set_shader_parameter("kamera", kamera.global_position)


# ------------------------------------------------------------------ deniz ve dünya sınırları
func _deniz_kur() -> void:
	deniz = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 700)
	pm.subdivide_width = 0
	pm.subdivide_depth = 0
	deniz.mesh = pm
	deniz.material_override = KAYNAK.su_mat
	deniz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deniz.position = Vector3(0, -0.05, H.DENIZ_Z + 350.0)
	KAYNAK.su_mat.set_shader_parameter("kiyi_z", H.DENIZ_Z)
	add_child(deniz)
	# kıyıdaki sahil şeridi (deniz kenarı): deniz düzlemi kıyıdan başlar


func _physics_process(_delta: float) -> void:
	if hedef and deniz:
		deniz.position.x = snappedf(hedef.global_position.x, 60.0)


func _sinirlar_kur() -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var bati := (H.MIN_X - 1) * H.PARCA + 20.0
	var dogu := (H.MAX_X + 2) * H.PARCA - 20.0
	var kuzey := (H.MIN_Z - 1) * H.PARCA + 20.0
	var guney := H.DENIZ_Z - 0.3
	var kutular := [
		[Vector3(bati, 5, (kuzey + guney) / 2.0), Vector3(1, 10, guney - kuzey + 40)],
		[Vector3(dogu, 5, (kuzey + guney) / 2.0), Vector3(1, 10, guney - kuzey + 40)],
		[Vector3((bati + dogu) / 2.0, 5, kuzey), Vector3(dogu - bati, 10, 1)],
		# deniz kıyısı: iskele (x 26.5..33.5) boşluğu hariç
		[Vector3((bati + 26.5) / 2.0, 5, guney), Vector3(26.5 - bati, 10, 0.6)],
		[Vector3((33.5 + dogu) / 2.0, 5, guney), Vector3(dogu - 33.5, 10, 0.6)],
	]
	for k in kutular:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = k[1]
		cs.shape = sh
		cs.position = k[0]
		sb.add_child(cs)
	# her yeri taşıyan zemin düzlemi (parça yüklenmeden önce de düşülmez)
	var zcs := CollisionShape3D.new()
	zcs.shape = WorldBoundaryShape3D.new()
	sb.add_child(zcs)
	add_child(sb)
