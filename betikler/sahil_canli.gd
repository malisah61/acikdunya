extends Node3D
## Sahilin canlılığı: iskeleye gelip giden vapur (yanaşır, düdük çalar, açılır, ufukta kaybolur, geri döner)
## ve kordonun üstünde süzülen martılar (MultiMesh: hepsi tek çizim). Oyuncu sahilden uzaksa uyur.

const H := preload("res://betikler/sehir/harita.gd")
const KAYNAK := preload("res://betikler/sehir/kaynaklar.gd")
const MY := preload("res://betikler/sehir/mesh_yapici.gd")

## İskelenin ucu (parca.gd → _iskele: x0 + 30, z = sahil parçasının güney kenarı)
const ISKELE := Vector3(30.0, 0.0, (H.SAHIL_Z + 1) * 60.0)
const YANASIK := Vector3(43.5, 0.0, (H.SAHIL_Z + 1) * 60.0 + 30.0)
const ACIK := Vector3(120.0, 0.0, (H.SAHIL_Z + 1) * 60.0 + 420.0)
const MARTI_SAY := 7

var oyuncu: Node3D
var vapur: AnimatableBody3D
var _durum := "yanasik"
var _t := 0.0
var _rota_t := 0.0
var martilar: MultiMeshInstance3D
var _marti_veri: Array = []
var _marti_ses := 4.0


func kur() -> void:
	KAYNAK.hazirla()
	vapur = AnimatableBody3D.new()
	vapur.name = "Vapur"
	vapur.collision_layer = 1
	vapur.collision_mask = 0
	vapur.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = Vector3(7.6, 4.0, 26.0)
	cs.shape = k
	cs.position = Vector3(0, 2.0, 0)
	vapur.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = _vapur_mesh()
	vapur.add_child(mi)
	add_child(vapur)
	vapur.global_position = YANASIK
	_t = randf_range(10.0, 40.0)
	# martılar
	martilar = MultiMeshInstance3D.new()
	martilar.name = "Martilar"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _marti_mesh()
	mm.instance_count = MARTI_SAY
	martilar.multimesh = mm
	martilar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(martilar)
	for i in MARTI_SAY:
		_marti_veri.append({"m": Vector3(randf_range(-10, 70), randf_range(6, 11), ISKELE.z + randf_range(-30, 25)),
			"r": randf_range(6.0, 16.0), "h": randf_range(0.25, 0.5) * (1.0 if randf() < 0.5 else -1.0), "a": randf() * TAU})


func _vapur_mesh() -> Mesh:
	var my := MY.new()
	my.renk = Color(1, 1, 1, 1)
	my.kutu(Vector3(0, 0.6, 0), Vector3(7.5, 2.2, 26.0), MY.karo("beyaz"), MY.karo("beyaz"), MY.karo("ahsap"))
	my.kutu_tek(Vector3(0, -0.2, 0), Vector3(7.6, 0.6, 26.1), MY.karo("siyah"))
	# baş (sivri pruva): iki eğik yüz
	my.renk = Color(0.95, 0.95, 0.93)
	my.u2.x = 1.0
	my.kutu(Vector3(0, 2.8, 0), Vector3(6.2, 2.2, 19.0), MY.karo("pencere_e"), MY.karo("pencere_e"), MY.karo("beyaz"))
	my.kutu(Vector3(0, 4.9, -1.0), Vector3(5.0, 2.0, 12.0), MY.karo("pencere_e"), MY.karo("pencere_e"), MY.karo("beyaz"))
	my.u2.x = 0.0
	# kamaralarda boydan boya cam şeritleri ve beyaz dikmeler, gövdede lacivert şerit
	var cam := MY.karo("cam_duz")
	var bey := MY.karo("beyaz")
	for kat in 2:
		var y := 2.95 if kat == 0 else 5.0
		var gx := 3.12 if kat == 0 else 2.52
		var uz := 18.6 if kat == 0 else 11.6
		var oz := 0.0 if kat == 0 else -1.0
		my.u2.x = 1.0
		for sx: float in [-1.0, 1.0]:
			my.kutu_tek(Vector3(gx * sx, y, oz), Vector3(0.04, 0.95, uz), cam)
		for sz: float in [-1.0, 1.0]:
			my.kutu_tek(Vector3(0, y, oz + (uz / 2.0 + 0.21) * sz), Vector3(gx * 2.0 - 0.6, 0.95, 0.04), cam)
		my.u2.x = 0.0
		var z := -uz / 2.0
		while z <= uz / 2.0 + 0.01:
			for sx: float in [-1.0, 1.0]:
				my.kutu_tek(Vector3((gx + 0.03) * sx, y, oz + z), Vector3(0.05, 1.0, 0.14), bey)
			z += 1.55
	my.renk = Color(0.12, 0.2, 0.42)
	for sx: float in [-1.0, 1.0]:
		my.kutu_tek(Vector3(3.77 * sx, 1.05, 0), Vector3(0.03, 0.28, 25.6), MY.karo("sus_renkli"))
	# güverte korkuluğu
	my.renk = Color(1, 1, 1, 1)
	for sx: float in [-1.0, 1.0]:
		my.kutu_tek(Vector3(3.6 * sx, 2.75, 0), Vector3(0.06, 0.06, 25.6), MY.karo("metal"))
	for sz: float in [-1.0, 1.0]:
		my.kutu_tek(Vector3(0, 2.75, 12.8 * sz), Vector3(7.2, 0.06, 0.06), MY.karo("metal"))
	# can simidi, bayrak direği
	my.renk = Color(0.9, 0.25, 0.2)
	my.silindir(Vector3(3.15, 2.2, 6.0), 0.35, 0.35, 0.12, 8, MY.karo("sus_renkli"))
	my.silindir(Vector3(-3.15, 2.2, -6.0), 0.35, 0.35, 0.12, 8, MY.karo("sus_renkli"))
	my.renk = Color(0.85, 0.2, 0.15)
	my.silindir(Vector3(0, 5.9, 1.0), 0.8, 0.7, 2.8, 10, MY.karo("sus_renkli"))
	my.renk = Color(0.15, 0.15, 0.15)
	my.silindir(Vector3(0, 8.7, 1.0), 0.72, 0.72, 0.3, 10, MY.karo("sus_renkli"))
	my.renk = Color(1, 1, 1, 1)
	my.kutu_tek(Vector3(0, 7.0, -6.5), Vector3(0.08, 2.4, 0.08), MY.karo("metal"))
	my.renk = Color(0.85, 0.1, 0.12)
	my.kutu_tek(Vector3(0, 7.8, -6.95), Vector3(0.03, 0.55, 0.85), MY.karo("sus_renkli"))
	return my.mesh(KAYNAK.bina_mat)


func _marti_mesh() -> Mesh:
	var my := MY.new()
	my.ao_acik = false
	my.renk = Color(1, 1, 1, 1)
	var b := MY.karo("beyaz")
	my.kure(Vector3.ZERO, 1.0, Vector3(0.12, 0.11, 0.38), 6, 3, b)
	# kanatlar: hafif yukarı kıvrık (iki yüzlü)
	for s: float in [-1.0, 1.0]:
		var ic := Vector3(0.08 * s, 0.02, 0.05)
		var dis := Vector3(0.75 * s, 0.22, -0.05)
		var uc := Vector3(0.75 * s, 0.22, -0.25)
		var ar := Vector3(0.08 * s, 0.02, -0.15)
		my.dortgen(ic, dis, uc, ar, b)
		my.dortgen(ar, uc, dis, ic, b)
	my.renk = Color(0.25, 0.25, 0.27)
	for s: float in [-1.0, 1.0]:
		my.dortgen(Vector3(0.7 * s, 0.21, -0.04), Vector3(0.95 * s, 0.3, -0.1), Vector3(0.95 * s, 0.3, -0.22), Vector3(0.7 * s, 0.21, -0.24), MY.karo("sus_renkli"))
		my.dortgen(Vector3(0.7 * s, 0.21, -0.24), Vector3(0.95 * s, 0.3, -0.22), Vector3(0.95 * s, 0.3, -0.1), Vector3(0.7 * s, 0.21, -0.04), MY.karo("sus_renkli"))
	my.renk = Color(0.95, 0.75, 0.2)
	my.kutu_tek(Vector3(0, 0.0, 0.42), Vector3(0.05, 0.04, 0.1), MY.karo("sus_renkli"))
	return my.mesh(KAYNAK.bina_mat)


func _process(delta: float) -> void:
	if oyuncu == null or vapur == null:
		return
	var p := oyuncu.global_position
	var yakin := p.z > ISKELE.z - 150.0
	visible = yakin
	vapur.process_mode = Node.PROCESS_MODE_INHERIT if yakin else Node.PROCESS_MODE_DISABLED
	_vapur_adim(delta, p)
	if not yakin:
		return
	# martılar: kordonun üstünde geniş daireler çizer, kanat çırpmadan süzülür (hafif yatış)
	for i in MARTI_SAY:
		var d: Dictionary = _marti_veri[i]
		d["a"] += float(d["h"]) * delta
		var a: float = d["a"]
		var m: Vector3 = d["m"]
		var r: float = d["r"]
		var q := m + Vector3(cos(a) * r, sin(a * 2.3) * 0.6, sin(a) * r)
		var yon := Vector3(-sin(a), 0, cos(a)) * signf(float(d["h"]))
		var bas := Basis.looking_at(-yon, Vector3.UP)
		bas = bas * Basis(Vector3.BACK, -0.35 * signf(float(d["h"])))
		martilar.multimesh.set_instance_transform(i, Transform3D(bas.scaled(Vector3.ONE * 1.3), q))
	_marti_ses -= delta
	if _marti_ses <= 0.0:
		_marti_ses = randf_range(6.0, 14.0)
		if p.z > ISKELE.z - 60.0:
			var d: Dictionary = _marti_veri[randi() % MARTI_SAY]
			Ses.cal("marti", d["m"], 0.15, -6.0)


func _vapur_adim(delta: float, p: Vector3) -> void:
	_t -= delta
	match _durum:
		"yanasik":
			if _t <= 0.0:
				_durum = "kalkis"
				_rota_t = 0.0
				if p.distance_to(vapur.global_position) < 90.0:
					Ses.cal("vapur_duduk", vapur.global_position, 0.02, 4.0)
		"kalkis":
			# İstanbul vapuru gibi çift başlı: dönmeden açılır, ufka doğru hızlanır
			_rota_t += delta / 70.0
			var t := clampf(_rota_t, 0.0, 1.0)
			var e := t * t
			vapur.global_position = YANASIK.lerp(ACIK, e)
			if t >= 1.0:
				_durum = "acik"
				_t = randf_range(40.0, 80.0)
		"acik":
			if _t <= 0.0:
				_durum = "donus"
				_rota_t = 0.0
		"donus":
			_rota_t += delta / 70.0
			var t := clampf(_rota_t, 0.0, 1.0)
			var e := 1.0 - (1.0 - t) * (1.0 - t)
			vapur.global_position = ACIK.lerp(YANASIK, e)
			if t >= 1.0:
				_durum = "yanasik"
				_t = randf_range(50.0, 90.0)
				if p.distance_to(vapur.global_position) < 90.0:
					Ses.cal("vapur_duduk", vapur.global_position, 0.02, 2.0)
