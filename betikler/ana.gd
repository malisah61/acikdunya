extends Node3D
## Ana sahne: açık dünyayı (parça parça yüklenen şehir), merkez mahalleyi, oyuncuyu, kamerayı, kalabalığı ve arayüzü kurar;
## gece-gündüzü ve havayı yönetir. Deneme modları: -- --performans (kare süresi ölçümü), -- --onizleme=klasor (ekran görüntüleri).

const Dunya := preload("res://betikler/dunya.gd")
const OYUNCU := preload("res://betikler/oyuncu.gd")
const KAMERA := preload("res://betikler/kamera.gd")
const HUD := preload("res://betikler/hud.gd")
const AKIS := preload("res://betikler/sehir/akis.gd")
const KALABALIK := preload("res://betikler/kalabalik.gd")
const TRAFIK := preload("res://betikler/trafik.gd")
const SAHIL := preload("res://betikler/sahil_canli.gd")
const H := preload("res://betikler/sehir/harita.gd")
## Memurun cüzdanının düşebileceği yerler (bakkalın arkasındaki park; havuz ve bankların dışında)
const CUZDAN_YERLERI := [Vector3(-42, 0, -30), Vector3(-18, 0, -44), Vector3(-37, 0, -47), Vector3(-21, 0, -31), Vector3(-45, 0, -41), Vector3(-26, 0, -42)]
## Yağmur damlası sayısı (CPU parçacık; telefon için sınırlı)
const DAMLA_SAYISI := 450
const GOK_GUNDUZ := Color(0.58, 0.76, 0.95)

var gunes: DirectionalLight3D
var ortam: Environment
var oyuncu
var kamera
var hud
var akis
var kalabalik
var trafik
var bilgi: Dictionary
var aktif_bolgeler: Array = []
var _lambalar_acik := false
var _yagmur: CPUParticles3D
var _simsek := 0.0
var _gok_sayac := 25.0
var _cuzdan: Area3D
var _gece_isigi: OmniLight3D
var _semt := ""
var _semt_sayac := 0.0
# deneme modları
var _perf := false
var _perf_t := 0.0
var _perf_i := 0
var _perf_s := 0.0
var _perf_kare: Array = []
var _perf_islem: Array = []
var _perf_cizim: Array = []
var _onizleme := ""
var _oniz_i := -1
var _oniz_bekle := 0


func _ready() -> void:
	_ortam_kur()
	var arg := OS.get_cmdline_user_args()
	_perf = "--performans" in arg
	for a in arg:
		if a.begins_with("--onizleme"):
			_onizleme = a.get_slice("=", 1) if a.contains("=") else "user://onizleme"
	bilgi = Dunya.kur(self)

	oyuncu = OYUNCU.new()
	add_child(oyuncu)
	var bas: Vector3 = Oyun.oyuncu_konum if Oyun.konum_kayitli else bilgi["baslangic"]
	if bas.z > H.DENIZ_Z - 1.0:
		bas = bilgi["baslangic"]
	oyuncu.global_position = bas

	kamera = KAMERA.new()
	kamera.hedef = oyuncu
	add_child(kamera)
	kamera.make_current()
	kamera.yerles()

	kalabalik = KALABALIK.new()
	kalabalik.oyuncu = oyuncu
	add_child(kalabalik)
	akis = AKIS.new()
	akis.hedef = oyuncu
	akis.kamera = kamera
	add_child(akis)
	akis.parca_yuklendi.connect(kalabalik.parca_yuklendi)
	akis.parca_silindi.connect(kalabalik.parca_silindi)
	# oyuncunun çevresi beklemeden kurulur; gerisi arka planda gelir
	akis.hemen_yukle(oyuncu.global_position, 1)
	kalabalik.kur()
	kalabalik.ilk_yerlesim()
	trafik = TRAFIK.new()
	trafik.name = "Trafik"
	trafik.oyuncu = oyuncu
	trafik.kamera = kamera
	trafik.kalabalik = kalabalik
	add_child(trafik)
	trafik.kur()
	trafik.ilk_yerlesim()
	var sahil = SAHIL.new()
	sahil.name = "SahilCanli"
	sahil.oyuncu = oyuncu
	add_child(sahil)
	sahil.kur()

	hud = HUD.new()
	hud.oyuncu = oyuncu
	hud.kamera = kamera
	add_child(hud)
	hud.eylem_istendi.connect(_eylem)

	for b in bilgi["bolgeler"]:
		b.body_entered.connect(_bolgeye_girdi.bind(b))
		b.body_exited.connect(_bolgeden_cikti.bind(b))
	for a in bilgi["ic_mekanlar"]:
		a.oyuncu_girdi.connect(_ice_girdi.bind(a))
		a.oyuncu_cikti.connect(_disari_cikti.bind(a))
	Oyun.bayildi.connect(_bayildi)
	_yagmur_kur()
	Oyun.cuzdan_dustu.connect(_cuzdan_koy)
	if Oyun.yan_gorev == "cuzdan":
		_cuzdan_koy()
	# gece oyuncunun çevresindeki karakterleri aydınlatan tek yumuşak ışık (sokak lambaları gölgelendiricide)
	_gece_isigi = OmniLight3D.new()
	_gece_isigi.light_color = Color(1.0, 0.82, 0.6)
	_gece_isigi.omni_range = 9.0
	_gece_isigi.light_energy = 0.0
	_gece_isigi.shadow_enabled = false
	add_child(_gece_isigi)
	if _perf or _onizleme != "":
		Oyun.karakter_hazir = true
		Oyun.duraklat = false
		hud.karakter_paneli.visible = false
		Engine.max_fps = 0
	if _perf:
		# ölçüm rotası binaların içinden de geçer: oyuncu fiziği kapalı, doğrudan taşınır
		oyuncu.set_physics_process(false)
		oyuncu.collision_mask = 0
		oyuncu.global_position = PERF_YOL[0]


func _ortam_kur() -> void:
	ortam = Environment.new()
	ortam.background_mode = Environment.BG_COLOR
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ortam.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ortam.fog_enabled = true
	ortam.fog_density = 0.0035
	ortam.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = ortam
	add_child(we)
	gunes = DirectionalLight3D.new()
	gunes.shadow_enabled = true
	gunes.directional_shadow_max_distance = 55.0
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(gunes)


func _process(delta: float) -> void:
	var s := Oyun.dakika / 60.0
	var t := (s - 6.0) / 12.0
	var yukseklik := sin(t * PI)
	var gunduz := clampf(yukseklik * 3.0 + 0.3, 0.0, 1.0)
	var gun_batimi := clampf(1.0 - absf(yukseklik) * 4.0, 0.0, 1.0)
	gunes.rotation_degrees = Vector3(-12.0 - maxf(yukseklik, 0.05) * 52.0, lerpf(65.0, -65.0, clampf(t, 0.0, 1.0)), 0.0)
	gunes.light_energy = gunduz * 0.95
	gunes.light_color = Color(1.0, 0.93, 0.82).lerp(Color(1.0, 0.6, 0.35), gun_batimi)
	var gok := Color(0.02, 0.03, 0.08).lerp(GOK_GUNDUZ, gunduz)
	ortam.background_color = gok.lerp(Color(0.95, 0.55, 0.3), gun_batimi * 0.5)
	ortam.ambient_light_color = Color(0.32, 0.38, 0.62).lerp(Color(0.62, 0.68, 0.8), gunduz)
	ortam.ambient_light_energy = lerpf(0.45, 0.72, gunduz)
	ortam.fog_light_color = ortam.background_color
	ortam.fog_density = 0.0035
	_hava_uygula(delta, gunduz)
	var gece_orani := clampf(1.0 - gunduz * 1.25, 0.0, 1.0)
	akis.gece_ayarla(gece_orani)
	var gece := gunduz < 0.35
	if gece != _lambalar_acik:
		_lambalar_acik = gece
		for l in bilgi["lambalar"]:
			l.visible = gece
	_gece_isigi.light_energy = gece_orani * 0.7
	_gece_isigi.global_position = oyuncu.global_position + Vector3(0, 3.0, 1.0)
	Oyun.oyuncu_konum = oyuncu.global_position
	# semt adı (arayüzde)
	_semt_sayac -= delta
	if _semt_sayac <= 0.0:
		_semt_sayac = 0.5
		var sm := H.semt(oyuncu.global_position)
		if sm != _semt:
			_semt = sm
			Ses.semt = sm
			hud.semt_goster(H.SEMT_ADI.get(sm, ""))
			if sm in ["carsi", "sahil", "meydan"]:
				var ek := Oyun.gorev_ilerle("gez")
				if ek != "":
					Oyun.mesaj.emit(ek.strip_edges())
	if _perf:
		_performans_adim(delta)
	if _onizleme != "":
		_onizleme_adim()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E:
		_eylem()


func _ice_girdi(a) -> void:
	kamera.ic_mekan += 1
	Ses.ic_mekan += 1
	Ses.ic_yer = String(a.ad).to_lower()
	var kapi: Vector3 = a.global_position
	Ses.cal("kapi", kapi)
	if a.ad == "BAKKAL":
		Ses.cal("bakkal_zili", kapi, 0.0)
	elif a.ad == "HASTANE":
		Ses.replik("hemsire_ayse", kapi + Vector3(1.2, 1.5, -3.0))
	elif a.ad == "KAHVEHANE" and Oyun.hava == "yagmur":
		Ses.soz("kahveci_riza_yagmur", 0.8)
		Oyun.mesaj.emit("Rıza Usta: \"Gel evlat, otur şöyle. Yağmur dinene kadar bir çay içeriz.\"")
	elif a.ad == "FIRIN" or a.ad == "BERBER":
		Ses.cal("bakkal_zili", kapi, 0.1)


func _disari_cikti(a) -> void:
	kamera.ic_mekan = maxi(0, kamera.ic_mekan - 1)
	Ses.ic_mekan = maxi(0, Ses.ic_mekan - 1)
	if Ses.ic_mekan == 0:
		Ses.ic_yer = ""
	Ses.cal("kapi", a.global_position)


func _bolgeye_girdi(body: Node3D, b) -> void:
	if body == oyuncu:
		aktif_bolgeler.append(b)
		Ses.replik(b.kisi, b.global_position)
		hud.eylem_goster(b.eylem, Oyun.eylem_metni(b.eylem, b.metin), b.kisi, b.kisi_ad)


func _bolgeden_cikti(body: Node3D, b) -> void:
	if body == oyuncu:
		aktif_bolgeler.erase(b)
		if aktif_bolgeler.is_empty():
			hud.eylem_gizle()
		else:
			var son = aktif_bolgeler.back()
			hud.eylem_goster(son.eylem, Oyun.eylem_metni(son.eylem, son.metin), son.kisi, son.kisi_ad)


func _eylem() -> void:
	if aktif_bolgeler.is_empty() or Oyun.duraklat:
		return
	var b = aktif_bolgeler.back()
	if Oyun.eylem(b.eylem):
		hud.karart()
	# ücret/unvan değişmiş olabilir (terfi): düğme yazısını yenile
	if not aktif_bolgeler.is_empty():
		var son = aktif_bolgeler.back()
		hud.eylem_goster(son.eylem, Oyun.eylem_metni(son.eylem, son.metin), son.kisi, son.kisi_ad)


func _bayildi() -> void:
	hud.karart()
	oyuncu.global_position = bilgi["ev_yatak"]
	akis.hemen_yukle(oyuncu.global_position, 1)
	kalabalik.hepsini_yerlestir()
	trafik.hepsini_yerlestir()


# --- hava durumu: yağmur damlaları, kapalı gök, sis, şimşek

func _yagmur_kur() -> void:
	_yagmur = CPUParticles3D.new()
	_yagmur.amount = DAMLA_SAYISI
	_yagmur.lifetime = 0.8
	_yagmur.emitting = false
	_yagmur.local_coords = false
	_yagmur.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_yagmur.emission_box_extents = Vector3(18, 0.5, 14)
	_yagmur.direction = Vector3(0.08, -1, 0.04)
	_yagmur.spread = 2.0
	_yagmur.gravity = Vector3(0, -9.8, 0)
	_yagmur.initial_velocity_min = 16.0
	_yagmur.initial_velocity_max = 20.0
	var damla := QuadMesh.new()
	damla.size = Vector2(0.025, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.78, 0.84, 0.95, 0.45)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	damla.material = m
	_yagmur.mesh = damla
	_yagmur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_yagmur)


## Yağış şiddetine (Oyun.yagis) göre gök kararır, güneş zayıflar, sis çöker; ara ara şimşek çakar.
func _hava_uygula(delta: float, gunduz: float) -> void:
	var y: float = Oyun.yagis
	_yagmur.global_position = oyuncu.global_position + Vector3(0, 13, -2)
	# iç mekânda damlalar çatıdan görünmesin
	var yagsin := y > 0.25 and Ses.ic_mekan == 0
	if _yagmur.emitting != yagsin:
		_yagmur.emitting = yagsin
	if y <= 0.001:
		return
	var gri := Color(0.42, 0.45, 0.5) * lerpf(0.15, 1.0, gunduz)
	ortam.background_color = ortam.background_color.lerp(gri, y * 0.85)
	gunes.light_energy *= lerpf(1.0, 0.4, y)
	ortam.ambient_light_color = ortam.ambient_light_color.lerp(Color(0.6, 0.65, 0.75), y * 0.5)
	ortam.fog_light_color = gri
	ortam.fog_density = 0.0035 + 0.012 * y
	# şimşek ve gök gürültüsü (sadece sağanak sürerken)
	if Oyun.hava == "yagmur" and not Oyun.duraklat:
		_gok_sayac -= delta
		if _gok_sayac <= 0.0:
			_gok_sayac = randf_range(18.0, 45.0)
			_simsek = 0.35
			Ses.cal("gok_gurultusu", null, 0.12, -6.0 if Ses.ic_mekan > 0 else 0.0)
	if _simsek > 0.0:
		_simsek -= delta
		var parlama := clampf(_simsek / 0.35, 0.0, 1.0) * (0.6 if fmod(_simsek, 0.12) > 0.06 else 1.0)
		ortam.background_color = ortam.background_color.lerp(Color(0.85, 0.88, 1.0), parlama * 0.7)
		ortam.ambient_light_energy += parlama * 0.8


# --- memurun kayıp cüzdanı (yan görev)

func _cuzdan_koy() -> void:
	if is_instance_valid(_cuzdan):
		return
	_cuzdan = Area3D.new()
	_cuzdan.collision_layer = 0
	_cuzdan.collision_mask = 2
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.0
	cs.shape = sh
	_cuzdan.add_child(cs)
	var doku: Texture2D = HUD.gorsel("ikon_cuzdan")
	if doku:
		var sp := Sprite3D.new()
		sp.texture = doku
		sp.pixel_size = 0.7 / maxf(doku.get_width(), 1.0)
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.position.y = 0.45
		sp.name = "Gorsel"
		_cuzdan.add_child(sp)
	else:
		var kutu := Dunya.kutu(_cuzdan, Vector3(0.35, 0.08, 0.25), Vector3(0, 0.3, 0), Dunya.malzeme(Color(0.4, 0.25, 0.12)), false)
		kutu.name = "Gorsel"
	# yerde parlayan halka: uzaktan görünsün
	var halka := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 0.7
	cm.height = 0.02
	halka.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 1.0, 0.5, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halka.material_override = m
	halka.position.y = 0.06
	_cuzdan.add_child(halka)
	_cuzdan.position = CUZDAN_YERLERI[randi() % CUZDAN_YERLERI.size()]
	add_child(_cuzdan)
	_cuzdan.body_entered.connect(func(body: Node3D) -> void:
		if body == oyuncu:
			Oyun.cuzdan_bul()
			_cuzdan.queue_free())
	# hafifçe zıplayan görsel
	var g: Node3D = _cuzdan.get_node("Gorsel")
	var tw := g.create_tween().set_loops()
	tw.tween_property(g, "position:y", g.position.y + 0.2, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "position:y", g.position.y, 0.6).set_trans(Tween.TRANS_SINE)


# --- deneme: performans ölçümü (şehri koşarak dolaşır, kare sürelerini yazar)

## Merkezden çarşıya, meydana, mahalleye, sanayiye, sahile ve geri giden rota (her yerden yol üstü).
const PERF_YOL := [Vector3(30, 0, -9), Vector3(30, 0, -60), Vector3(-60, 0, -60), Vector3(-60, 0, -240), Vector3(120, 0, -240),
	Vector3(120, 0, -120), Vector3(300, 0, -120), Vector3(300, 0, 120), Vector3(60, 0, 120), Vector3(60, 0, 240), Vector3(-180, 0, 240),
	Vector3(-180, 0, 0), Vector3(-420, 0, 0), Vector3(-420, 0, -60), Vector3(0, 0, -60)]
const PERF_HIZ := 14.0


func _performans_adim(delta: float) -> void:
	_perf_t += delta
	if _perf_t > 1.5 and delta > 0.025:
		print("perf: uzun kare %.1f ms, konum=%s, işlem=%.1f ms" % [delta * 1000.0, str(oyuncu.global_position.snapped(Vector3.ONE)), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	if _perf_t > 1.5:
		_perf_kare.append(delta * 1000.0)
		_perf_islem.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		_perf_cizim.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if _perf_i >= PERF_YOL.size() - 1:
		_performans_rapor()
		return
	var a: Vector3 = PERF_YOL[_perf_i]
	var b: Vector3 = PERF_YOL[_perf_i + 1]
	var yon := (b - a).normalized()
	_perf_s += PERF_HIZ * minf(delta, 0.05)
	if _perf_s >= a.distance_to(b):
		_perf_s = 0.0
		_perf_i += 1
		oyuncu.global_position = b
	else:
		oyuncu.global_position = a + yon * _perf_s
	Oyun.enerji = 90.0
	Oyun.tokluk = 90.0
	oyuncu.model.rotation.y = atan2(yon.x, yon.z)


func _performans_rapor() -> void:
	var srt := _perf_kare.duplicate()
	srt.sort()
	var top := 0.0
	for x in _perf_kare:
		top += x
	var n := maxi(1, _perf_kare.size())
	var p99: float = srt[int(srt.size() * 0.99)] if srt.size() > 0 else 0.0
	var en: float = srt.back() if srt.size() > 0 else 0.0
	var sivri := 0
	for x in _perf_kare:
		if x > 33.4:
			sivri += 1
	var islem_en := 0.0
	for x in _perf_islem:
		islem_en = maxf(islem_en, x)
	var cizim_en := 0
	var cizim_top := 0
	for x in _perf_cizim:
		cizim_en = maxi(cizim_en, x)
		cizim_top += x
	var u := 0.0
	var u_en := 0.0
	for x in akis.uretim_ms:
		u += x
		u_en = maxf(u_en, x)
	var e := 0.0
	var e_en := 0.0
	for x in akis.ekleme_ms:
		e += x
		e_en = maxf(e_en, x)
	print("PERFORMANS: kare=%d ort=%.2f ms  %%99=%.2f ms  en kötü=%.2f ms  33ms üstü=%d" % [_perf_kare.size(), top / n, p99, en, sivri])
	print("PERFORMANS: en uzun _process=%.2f ms  çizim çağrısı ort=%d en=%d" % [islem_en, cizim_top / n, cizim_en])
	print("PERFORMANS: parça üretimi (arka plan) %d adet ort=%.1f ms en=%.1f ms; sahneye ekleme ort=%.2f ms en=%.2f ms" % [akis.uretim_ms.size(), u / maxi(1, akis.uretim_ms.size()), u_en, e / maxi(1, akis.ekleme_ms.size()), e_en])
	print("PERFORMANS: yüklü parça=%d, düğüm=%d, sakin=%d" % [akis.parcalar.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), kalabalik.sakinler.size()])
	print("PERFORMANS TAMAM")
	get_tree().quit()


# --- deneme: ekran görüntüleri (önizleme)

## [konum, kamera mesafesi, saat (dakika), ad]
const ONIZ := [
	[Vector3(30, 0, -9), 18.0, 10 * 60, "01_ev_onu"],
	[Vector3(-14, 0, -63), 20.0, 11 * 60, "02_carsi"],
	[Vector3(-30, 0, -128), 34.0, 12 * 60, "03_meydan_saat_kulesi"],
	[Vector3(-30, 0, -10), 14.0, 9 * 60, "04_bakkal"],
	[Vector3(-30, 0, 47), 11.0, 15 * 60, "05_kahvehane_ici"],
	[Vector3(32, 0, 338), 30.0, 17 * 60, "06_sahil_iskele"],
	[Vector3(150, 0, 123), 22.0, 13 * 60, "07_mahalle"],
	[Vector3(-14, 0, -63), 20.0, 22 * 60, "08_carsi_gece"],
	[Vector3(46.5, 0, -15), 11.0, 8 * 60, "09_firin_ici"],
	[Vector3(-117, 0, 118), 26.0, 16 * 60, "10_trafik_kavsak"],
	[Vector3(-14, 0, -12), 11.0, 10 * 60, "11_berber_ici"],
]


func _onizleme_adim() -> void:
	if _oniz_bekle > 0:
		_oniz_bekle -= 1
		if _oniz_bekle == 0:
			var c: Array = ONIZ[_oniz_i]
			DirAccess.make_dir_recursive_absolute(_onizleme)
			var yol := _onizleme.path_join(c[3] + ".png")
			get_viewport().get_texture().get_image().save_png(yol)
			print("ÖNİZLEME: %s  çizim=%d üçgen=%d düğüm=%d" % [yol, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		return
	if _oniz_i >= 0 and akis.bekleyen_sayisi() > 0:
		return
	_oniz_i += 1
	if _oniz_i >= ONIZ.size():
		print("ÖNİZLEME TAMAM")
		get_tree().quit()
		return
	var c: Array = ONIZ[_oniz_i]
	oyuncu.global_position = c[0]
	Oyun.dakika = float(c[2])
	kamera.hedef_mesafe = c[1]
	kamera.mesafe = c[1]
	kamera.yerles()
	akis.hemen_yukle(c[0], 1)
	kalabalik.hepsini_yerlestir()
	trafik.hepsini_yerlestir()
	_oniz_bekle = 25
