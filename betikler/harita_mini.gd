extends Control
## Mini harita (sağ üst): oyuncunun çevresindeki semtler, yollar, önemli yerler; kuzey yukarıda.
## Dokununca büyük şehir haritası açılır/kapanır. Çizim ucuz: 0.25 sn'de bir yeniden çizilir.

const H := preload("res://betikler/sehir/harita.gd")
## Önemli yerler: [ad, konum, renk, harf]
const YERLER := [
	["Ev", Vector3(30, 0, -12), Color(1.0, 0.85, 0.2), "E"],
	["Bakkal", Vector3(-30, 0, -9), Color(0.3, 0.6, 1.0), "B"],
	["Fırın", Vector3(46.5, 0, -10.5), Color(0.95, 0.6, 0.25), "F"],
	["Kahvehane", Vector3(-30, 0, 51), Color(0.7, 0.45, 0.25), "K"],
	["Hastane", Vector3(30, 0, 51), Color(0.95, 0.25, 0.25), "+"],
	["Saat Kulesi", Vector3(-30, 0, -144), Color(0.95, 0.95, 0.95), "S"],
	["İskele", Vector3(30, 0, 300), Color(0.3, 0.8, 0.95), "İ"],
]

var oyuncu: Node3D
var buyuk := false
var _sayac := 0.0
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(190, 190)
	size = custom_minimum_size


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		buyuk = not buyuk
		var b := Vector2(560, 560) if buyuk else Vector2(190, 190)
		custom_minimum_size = b
		size = b
		position = Vector2(get_parent_area_size().x - b.x - 16.0, 16.0)
		queue_redraw()
		accept_event()


func _process(delta: float) -> void:
	_sayac -= delta
	if _sayac <= 0.0:
		_sayac = 0.25
		if not buyuk:
			position = Vector2(get_parent_area_size().x - size.x - 16.0, 16.0)
		queue_redraw()


func _draw() -> void:
	if oyuncu == null:
		return
	var b := size
	draw_rect(Rect2(Vector2.ZERO, b), Color(0.05, 0.06, 0.08, 0.72))
	var p := oyuncu.global_position
	# ölçek: küçük haritada 300 m, büyükte tüm şehir
	var merkez := p
	var olcek := b.x / 300.0
	if buyuk:
		var x0 := H.MIN_X * H.PARCA
		var x1 := (H.MAX_X + 1) * H.PARCA
		var z0 := H.MIN_Z * H.PARCA
		var z1 := H.DENIZ_Z + 120.0
		merkez = Vector3((x0 + x1) / 2.0, 0, (z0 + z1) / 2.0)
		olcek = minf(b.x / (x1 - x0), b.y / (z1 - z0)) * 0.96
	var donustur := func(q: Vector3) -> Vector2:
		return b / 2.0 + Vector2(q.x - merkez.x, q.z - merkez.z) * olcek
	# semt kareleri
	var yari := b / (2.0 * olcek)
	var c0 := H.parca_of(merkez - Vector3(yari.x, 0, yari.y))
	var c1 := H.parca_of(merkez + Vector3(yari.x, 0, yari.y))
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var t := H.tur(cx, cz)
			var r: Color = H.SEMT_RENK.get(t, Color.GRAY)
			var a: Vector2 = donustur.call(Vector3(cx * H.PARCA, 0, cz * H.PARCA))
			var rect := Rect2(a, Vector2(H.PARCA, H.PARCA) * olcek).intersection(Rect2(Vector2.ZERO, b))
			if rect.size.x > 0 and rect.size.y > 0:
				draw_rect(rect, Color(r.r, r.g, r.b, 0.55))
	# yollar
	var kalin := maxf(1.5, 10.0 * olcek)
	for cz in range(c0.y, c1.y + 2):
		for cx in range(c0.x, c1.x + 2):
			if H.yol_bati(cx, cz):
				var a: Vector2 = donustur.call(Vector3(cx * H.PARCA, 0, cz * H.PARCA))
				var e: Vector2 = donustur.call(Vector3(cx * H.PARCA, 0, (cz + 1) * H.PARCA))
				_cizgi(a, e, kalin, b)
			if H.yol_kuzey(cx, cz):
				var a: Vector2 = donustur.call(Vector3(cx * H.PARCA, 0, cz * H.PARCA))
				var e: Vector2 = donustur.call(Vector3((cx + 1) * H.PARCA, 0, cz * H.PARCA))
				_cizgi(a, e, kalin, b)
	# önemli yerler
	for y in YERLER:
		var q: Vector2 = donustur.call(y[1])
		if Rect2(Vector2.ZERO, b).grow(-4).has_point(q):
			draw_circle(q, 7.0 if not buyuk else 8.0, y[2])
			draw_string(_font, q + Vector2(-4, 5), y[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.BLACK)
			if buyuk:
				draw_string(_font, q + Vector2(10, 5), y[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	# oyuncu oku
	var o: Vector2 = donustur.call(p)
	var aci := 0.0
	if oyuncu.get("model"):
		aci = oyuncu.model.rotation.y
	var ileri := Vector2(sin(aci), cos(aci))
	var yan := Vector2(ileri.y, -ileri.x)
	var pts := PackedVector2Array([o + ileri * 9.0, o - ileri * 6.0 + yan * 6.0, o - ileri * 6.0 - yan * 6.0])
	draw_colored_polygon(pts, Color(1, 1, 1))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0, 0, 0), 1.5)
	draw_rect(Rect2(Vector2.ZERO, b), Color(1, 1, 1, 0.5), false, 2.0)
	draw_string(_font, Vector2(b.x / 2.0 - 4, 14), "K", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.9))
	if buyuk:
		draw_string(_font, Vector2(10, b.y - 10), "Şehir haritası — kapatmak için dokun", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))


func _cizgi(a: Vector2, e: Vector2, kalin: float, b: Vector2) -> void:
	var r := Rect2(Vector2.ZERO, b)
	if not r.has_point(a) and not r.has_point(e):
		var orta := (a + e) / 2.0
		if not r.has_point(orta):
			return
	a = a.clamp(Vector2.ZERO, b)
	e = e.clamp(Vector2.ZERO, b)
	draw_line(a, e, Color(0.92, 0.92, 0.9, 0.9), kalin)
