extends Area3D
## Bir binanın içi. Oyuncu girince çatı ve ön duvar gizlenir (Commandos tarzı kesit görünüm).

signal oyuncu_girdi
signal oyuncu_cikti

var gizlenecekler: Array = []
## Binanın adı (tabela; ev için boş) — kapı/zil/karşılama sesleri için
var ad := ""
## İç eşyalar, iç esnaf, eylem halkaları, taban: oyuncu dışarıdayken ve binanın duvarı delinemeyecekken
## (bina oyuncunun kuzeyinde ya da yanında uzakta) gizlenir → dışarıda boşuna çizim çağrısı yok.
var ic_icerik: Array = []
var yari := Vector2(5, 5)
var _icerde := false
var _sayac := 0.0
var _gorunur := true


func _process(delta: float) -> void:
	_sayac -= delta
	if _sayac > 0.0 or ic_icerik.is_empty():
		return
	_sayac = 0.25
	var p: Vector3 = Oyun.oyuncu_konum
	var m := global_position
	# kamera kuzeye bakar; duvarı delen halka oyuncunun güneyinde, ±5 m genişlikte
	var goster := _icerde or (m.z + yari.y > p.z - 1.0 and absf(m.x - p.x) < yari.x + 6.0 and absf(m.z - p.z) < 40.0)
	if goster != _gorunur:
		_gorunur = goster
		for g in ic_icerik:
			if is_instance_valid(g):
				g.visible = goster


func _ready() -> void:
	body_entered.connect(_girdi)
	body_exited.connect(_cikti)


func _girdi(b: Node3D) -> void:
	if b.is_in_group("oyuncu"):
		for g in gizlenecekler:
			g.visible = false
		_icerde = true
		_sayac = 0.0
		oyuncu_girdi.emit()


func _cikti(b: Node3D) -> void:
	if b.is_in_group("oyuncu"):
		for g in gizlenecekler:
			g.visible = true
		_icerde = false
		oyuncu_cikti.emit()
