extends Node3D
## Şehir sakini: büyük haritanın kaldırım ağında (her kavşağın dört köşesi) dolaşır.
## Kalabalık yöneticisi (kalabalik.gd) uzaklaşanı oyuncunun çevresine geri getirir; gece ve yağmurda evine çekilir.

const Karakter := preload("res://betikler/karakter.gd")
const H := preload("res://betikler/sehir/harita.gd")

var hiz := 1.4
var model: Node3D
## Bulunduğu ve gittiği düğüm: Vector3i(kavşak i, kavşak j, köşe k)
var dugum := Vector3i.ZERO
var _onceki := Vector3i(99999, 0, 0)
var _hedef := Vector3.ZERO
var _kayma := Vector3.ZERO
var _faz := 0.0
var _bekle := 0.0
var _rng := RandomNumberGenerator.new()
var _oyuncu: Node3D
var _balon: Label3D
var _selam_sure := 0.0
var _selamlasti := false
var _zaman := 0.0
## Sakinin tipi: "teyze", "kadin", "ogrenci", "memur", "isci" ya da "" (kendi repliğiyle selam verir)
var tip := ""
## Eve çekildi (gece / şemsiyesiz yağmur): görünmez, kalabalık yöneticisi geri getirir
var evde := false
var _semsiye: MeshInstance3D
static var _semsiye_malzeme: Array = []
## Tipine göre balonda görünen söz (assets/ses/replik/sakin_<tip>_selam.ogg ile aynı cümle)
const TIP_SOZ := {
	"teyze": "Aman evladım, hoş geldin!",
	"kadin": "Merhaba canım! Pazardan dönüyorum.",
	"ogrenci": "Selam abi! Sınav vardı bugün.",
	"memur": "Günaydın komşu, hayırlı işler.",
	"isci": "Kolay gelsin usta! Şantiyeden geliyorum.",
}


## g: görünüm sözlüğü (karakter.gd), t: tip, tohum: rastgelelik
func kur(g: Dictionary, t: String, tohum: int, diz: Array = []) -> void:
	_rng.seed = tohum
	tip = t
	hiz = _rng.randf_range(1.1, 1.6)
	_kayma = Vector3(_rng.randf_range(-0.5, 0.5), 0.0, _rng.randf_range(-0.5, 0.5))
	model = Karakter.yap(g, diz)
	add_child(model)
	_balon = Label3D.new()
	_balon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_balon.position.y = 2.35
	_balon.font_size = 40
	_balon.pixel_size = 0.006
	_balon.outline_size = 10
	_balon.no_depth_test = true
	_balon.visible = false
	add_child(_balon)
	if _rng.randf() < 0.7:
		_semsiye_kur()


## Kaldırım ağındaki bir düğüme yerleştirir.
func yerles(d: Vector3i) -> void:
	dugum = d
	_onceki = Vector3i(99999, 0, 0)
	position = H.yaya_dugum(d.x, d.y, d.z) + _kayma
	_hedef = position
	evde = false
	visible = true
	_selamlasti = false
	_bekle = _rng.randf_range(0.0, 2.0)


func _semsiye_kur() -> void:
	if _semsiye_malzeme.is_empty():
		for c in [Color(0.15, 0.15, 0.2), Color(0.75, 0.15, 0.2), Color(0.2, 0.35, 0.7), Color(0.9, 0.75, 0.2)]:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.roughness = 0.6
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_semsiye_malzeme.append(m)
	_semsiye = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.75
	cm.height = 0.3
	cm.radial_segments = 8
	cm.rings = 1
	cm.cap_bottom = false
	_semsiye.mesh = cm
	_semsiye.material_override = _semsiye_malzeme[_rng.randi() % _semsiye_malzeme.size()]
	_semsiye.position = Vector3(0.15, 2.2, 0.0)
	_semsiye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_semsiye.visible = false
	model.add_child(_semsiye)


var _golge := true


## Gölge yalnız oyuncuya yakınken (uzaktakiler gölge haritasına girmez: telefonda çizim tasarrufu).
func golge(acik: bool) -> void:
	if acik == _golge or model == null:
		return
	_golge = acik
	var mi := model.get_node_or_null("Iskelet/Govde") as GeometryInstance3D
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if acik else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func semsiyesi_var() -> bool:
	return _semsiye != null


## Yanından geçen oyuncuyu durup selamlar (bir kere; oyuncu uzaklaşınca yeniden selamlayabilir).
func _selam_ver() -> void:
	var d := Oyun.dakika
	var sozler: Array = ["Selam komşu!", "Nasılsın?", "Hayırdır, nereye böyle?"]
	if d < 11.0 * 60.0:
		sozler.append("Günaydın!")
	elif d < 18.0 * 60.0:
		sozler.append("Kolay gelsin!")
	else:
		sozler.append("İyi akşamlar!")
	if Oyun.hava == "yagmur":
		sozler = ["Ooo, sırılsıklam olduk!", "Şemsiyesiz mi çıktın?", "Bu yağmur dinmez bugün."]
	_balon.text = sozler[_rng.randi() % sozler.size()]
	_selam_sure = 2.0
	# günlük görev / yan görev (ekmek, cüzdan, yemek): özel söz varsa balonda o görünür ve sesi Oyun çalar
	var ozel := Oyun.selamlasti(tip)
	if ozel != "":
		_balon.text = ozel
		_selam_sure = 4.5
	elif tip != "" and _rng.randf() < 0.5 and Oyun.hava != "yagmur":
		_balon.text = TIP_SOZ[tip]
		_selam_sure = 3.5
		Ses.replik("sakin_" + tip, global_position + Vector3(0, 1.6, 0))


## Gidilebilecek komşu düğümler (yol olan kaldırımlar ve yaya geçitleri).
func _komsular(d: Vector3i) -> Array:
	var i := d.x
	var j := d.y
	var k := d.z
	var l: Array = []
	var bati := k % 2 == 0
	var kuzey := k < 2
	# yol boyunca (kaldırım): kuzey/güney
	if kuzey:
		if H.yol_bati(i, j - 1):
			l.append(Vector3i(i, j - 1, k + 2))
	else:
		if H.yol_bati(i, j):
			l.append(Vector3i(i, j + 1, k - 2))
	# doğu/batı
	if bati:
		if H.yol_kuzey(i - 1, j):
			l.append(Vector3i(i - 1, j, k + 1))
	else:
		if H.yol_kuzey(i, j):
			l.append(Vector3i(i + 1, j, k - 1))
	# karşıya geçiş (aynı kavşağın komşu köşeleri)
	if H.kavsak(i, j):
		l.append(Vector3i(i, j, k ^ 1))
		l.append(Vector3i(i, j, k ^ 2))
	return l


func _yeni_hedef() -> void:
	var l := _komsular(dugum)
	if l.size() > 1:
		l.erase(_onceki)
	if l.is_empty():
		_bekle = 2.0
		return
	var s: Vector3i = l[_rng.randi() % l.size()]
	_onceki = dugum
	dugum = s
	_hedef = H.yaya_dugum(s.x, s.y, s.z) + _kayma
	if _rng.randf() < 0.2 and Oyun.hava != "yagmur":
		_bekle = _rng.randf_range(1.0, 4.0)


func _process(delta: float) -> void:
	if model == null or evde:
		return
	_zaman += delta
	var yagmur := Oyun.hava == "yagmur"
	if _semsiye and _semsiye.visible != (Oyun.yagis > 0.3):
		_semsiye.visible = Oyun.yagis > 0.3
	if _oyuncu == null:
		_oyuncu = get_tree().get_first_node_in_group("oyuncu") as Node3D
	if _oyuncu:
		var uzaklik := global_position.distance_to(_oyuncu.global_position)
		if uzaklik > 60.0:
			# uzakta: canlandırma yok, sadece yürür (ucuz)
			_yuru(delta, yagmur, false)
			return
		if not _selamlasti and uzaklik < 2.5:
			_selamlasti = true
			_selam_ver()
		elif _selamlasti and uzaklik > 7.0:
			_selamlasti = false
		if _selam_sure > 0.0:
			_selam_sure -= delta
			_balon.visible = _selam_sure > 0.0
			var f := _oyuncu.global_position - global_position
			model.rotation.y = lerp_angle(model.rotation.y, atan2(f.x, f.z), clampf(8.0 * delta, 0.0, 1.0))
			if _selam_sure > 1.2:
				Karakter.el_salla(model, _zaman)
			else:
				Karakter.bekle(model, _zaman)
			return
	_yuru(delta, yagmur, true)


func _yuru(delta: float, yagmur: bool, canlandir: bool) -> void:
	if _bekle > 0.0:
		_bekle -= delta
		if canlandir:
			Karakter.bekle(model, _zaman)
		return
	var fark := _hedef - position
	if fark.length() < 0.05:
		_yeni_hedef()
		return
	var yon := fark.normalized()
	# yağmurda adımlar hızlanır (şemsiyesiz olan koşar)
	var h := hiz
	if yagmur:
		h *= 1.35 if _semsiye else 2.2
	position += yon * minf(h * delta, fark.length())
	model.rotation.y = lerp_angle(model.rotation.y, atan2(yon.x, yon.z), clampf(8.0 * delta, 0.0, 1.0))
	_faz += delta * h * 4.0
	if canlandir:
		Karakter.yuru(model, _faz, 1.0)
