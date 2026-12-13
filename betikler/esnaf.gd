extends Node3D
## Dükkân önünde duran esnaf: sokağa bakar, hafifçe nefes alır, oyuncu yaklaşınca el sallayıp "Buyrun!" der.
## Kalabalık yöneticisinin havuzundan gelir (parça silinince geri bırakılır).

const Karakter := preload("res://betikler/karakter.gd")

var model: Node3D
var tur := ""
var bos := true
var _balon: Label3D
var _zaman := 0.0
var _selam := 0.0
var _selamlasti := false
var _oyuncu: Node3D
var _rng := RandomNumberGenerator.new()
const SOZ := {
	"manav": ["Taze domates, salatalık!", "Buyrun abla, buyrun abi!"],
	"cay_ocagi": ["Çay söyleyeyim mi?", "Taze demlendi!"],
	"kasap": ["Kuzu eti geldi bugün!", "Kıyma hazır, buyrun!"],
	"kuyumcu": ["Buyrun, bakmak bedava!", "Altın fiyatları uygun!"],
	"berber": ["Sıra yok, gel otur!", "Saç sakal, buyrun!"],
	"firin": ["Sıcak ekmek çıktı!", "Simitler taze!"],
	"lokanta": ["Günün yemeği kuru fasulye!", "Buyrun, sıcak yemek var!"],
	"emlakci": ["Kiralık daire lazım mı?", "Satılık evlerimiz var!"],
	"pastane": ["Baklava taze!", "Buyrun, tatlı yiyin!"],
	"kafe": ["Kahve içer misiniz?", "Buyrun, oturun!"],
	"bakkal": ["Buyrun komşu!", "Ne lazımdı?"],
	"terzi": ["Paça kısaltırız!", "Takım elbise dikeriz!"],
	"balikci": ["Taze hamsi var!", "Balık ekmek, buyrun!"],
	"kuafor": ["Fön çekelim mi?", "Buyrun, sıra yok!"],
}


func kur(g: Dictionary, t: String, tohum: int) -> void:
	tur = t
	_rng.seed = tohum
	model = Karakter.yap(g)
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


func yerles(p: Vector3, yon: Vector3) -> void:
	bos = false
	position = p
	model.rotation.y = atan2(yon.x, yon.z) + _rng.randf_range(-0.4, 0.4)
	visible = true
	set_process(true)
	_selamlasti = false


func birak() -> void:
	bos = true
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_zaman += delta
	if _oyuncu == null:
		_oyuncu = get_tree().get_first_node_in_group("oyuncu") as Node3D
	if _oyuncu:
		var d := global_position.distance_to(_oyuncu.global_position)
		if d > 45.0:
			return
		if not _selamlasti and d < 3.5:
			_selamlasti = true
			_selam = 3.0
			var l: Array = SOZ.get(tur, ["Buyrun!"])
			_balon.text = l[_rng.randi() % l.size()]
		elif _selamlasti and d > 9.0:
			_selamlasti = false
	if _selam > 0.0:
		_selam -= delta
		_balon.visible = _selam > 0.0
		if _oyuncu:
			var f := _oyuncu.global_position - global_position
			model.rotation.y = lerp_angle(model.rotation.y, atan2(f.x, f.z), clampf(6.0 * delta, 0.0, 1.0))
		if _selam > 1.8:
			Karakter.el_salla(model, _zaman)
			return
	Karakter.bekle(model, _zaman, tur in ["bakkal", "kuyumcu", "emlakci", "terzi"])
