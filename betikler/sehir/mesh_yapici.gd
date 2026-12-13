extends RefCounted
## Birleşik mesh yapıcı: TEK yüzey için köşe dizilerini biriktirir.
## Sahne ağacına dokunmaz; arka plan iş parçacığında (WorkerThreadPool) güvenle çalışır.
## Ön yüz: dışarıdan bakınca saat yönü (Godot kuralı).

const ATLAS := preload("res://betikler/sehir/atlas_harita.gd")

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var c := PackedColorArray()
var ix := PackedInt32Array()
## Eklenen her şeye uygulanan dönüşüm (bina yerel → dünya)
var xf := Transform3D.IDENTITY
## Köşe rengi: rgb = binanın duvar rengi (maskeye göre uygulanır), a = ortam gölgesi çarpanı
var renk := Color(1, 1, 1, 1)
## UV2: x = gece ışığı rastgelesi (1 = hep yanar), y = ikinci renk sırası (palet)
var u2 := Vector2.ZERO
## Yükseklikle artan ortam gölgesi (zemine yakın kısımlar hafif koyu)
var ao_acik := true


## Atlas karosunun UV dikdörtgeni (taşmayı önlemek için birkaç piksel içeriden).
static func karo(ad: String) -> Rect2:
	var r: Rect2 = ATLAS.KARO.get(ad, ATLAS.KARO["duvar_duz"])
	var ic := 2.5
	var b := float(ATLAS.BOY)
	return Rect2((r.position.x + ic) / b, (r.position.y + ic) / b, (r.size.x - 2.0 * ic) / b, (r.size.y - 2.0 * ic) / b)


## Karonun bir parçası (u0..u1, v0..v1 karo içinde 0..1; v0 üst).
static func karo_parca(ad: String, u0: float, v0: float, u1: float, v1: float) -> Rect2:
	var r := karo(ad)
	return Rect2(r.position.x + r.size.x * u0, r.position.y + r.size.y * v0, r.size.x * (u1 - u0), r.size.y * (v1 - v0))


func _ao(y: float) -> float:
	if not ao_acik:
		return renk.a
	return renk.a * clampf(0.8 + y * 0.075, 0.8, 1.0)


## Dörtgen: a sol-alt, b sağ-alt, cc sağ-üst, d sol-üst (dışarıdan bakınca). r: UV dikdörtgeni.
func dortgen(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, r: Rect2) -> void:
	var s := v.size()
	var pa := xf * a
	var pb := xf * b
	var pc := xf * cc
	var pd := xf * d
	var nn := (pb - pa).cross(pd - pa)
	if nn.length_squared() < 1e-10:
		nn = (pc - pb).cross(pd - pb)
	nn = nn.normalized()
	v.append(pa)
	v.append(pb)
	v.append(pc)
	v.append(pd)
	for k in 4:
		n.append(nn)
		uv2.append(u2)
	uv.append(Vector2(r.position.x, r.end.y))
	uv.append(Vector2(r.end.x, r.end.y))
	uv.append(Vector2(r.end.x, r.position.y))
	uv.append(Vector2(r.position.x, r.position.y))
	c.append(Color(renk.r, renk.g, renk.b, _ao(pa.y)))
	c.append(Color(renk.r, renk.g, renk.b, _ao(pb.y)))
	c.append(Color(renk.r, renk.g, renk.b, _ao(pc.y)))
	c.append(Color(renk.r, renk.g, renk.b, _ao(pd.y)))
	ix.append(s)
	ix.append(s + 3)
	ix.append(s + 2)
	ix.append(s)
	ix.append(s + 2)
	ix.append(s + 1)


## Üçgen (a, b, cc dışarıdan bakınca saat yönünün tersi sırada verilir); UV'ler doğrudan.
func ucgen(a: Vector3, b: Vector3, cc: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var s := v.size()
	var pa := xf * a
	var pb := xf * b
	var pc := xf * cc
	var nn := (pb - pa).cross(pc - pa).normalized()
	v.append(pa)
	v.append(pb)
	v.append(pc)
	for k in 3:
		n.append(nn)
		uv2.append(u2)
	uv.append(ua)
	uv.append(ub)
	uv.append(uc)
	c.append(Color(renk.r, renk.g, renk.b, _ao(pa.y)))
	c.append(Color(renk.r, renk.g, renk.b, _ao(pb.y)))
	c.append(Color(renk.r, renk.g, renk.b, _ao(pc.y)))
	ix.append(s)
	ix.append(s + 2)
	ix.append(s + 1)


## Dikdörtgen duvar parçası: sol-alt köşe o, sağa doğru yön sag (birim), dışa doğru normal (yönü sağ × yukarı ile belirlenir).
func duvar(o: Vector3, sag: Vector3, gen: float, y0: float, y1: float, r: Rect2) -> void:
	var a := o + Vector3(0, y0, 0)
	var b := o + sag * gen + Vector3(0, y0, 0)
	dortgen(a, b, b + Vector3(0, y1 - y0, 0), a + Vector3(0, y1 - y0, 0), r)


## Kutu: merkez m, boyut s. Yüz UV'leri: on (+Z), yan (±X, -Z), ust (+Y). alt yüz eklenmez (alt = true ise eklenir).
func kutu(m: Vector3, s: Vector3, on: Rect2, yan: Rect2, ust: Rect2, alt := false, arka := true) -> void:
	var h := s / 2.0
	var x0 := m.x - h.x
	var x1 := m.x + h.x
	var y0 := m.y - h.y
	var y1 := m.y + h.y
	var z0 := m.z - h.z
	var z1 := m.z + h.z
	# ön (+Z)
	dortgen(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), on)
	# sağ (+X)
	dortgen(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), yan)
	# sol (-X)
	dortgen(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), yan)
	# arka (-Z)
	if arka:
		dortgen(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), yan)
	# üst
	dortgen(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), ust)
	if alt:
		dortgen(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), ust)


## Tek karolu kutu (süs, korniş, bordür).
func kutu_tek(m: Vector3, s: Vector3, r: Rect2, alt := false) -> void:
	kutu(m, s, r, r, r, alt)


## Yatay (yukarı bakan) dörtgen, atlas UV'li (yol çizgisi, zebra).
func yatay(x0: float, z0: float, x1: float, z1: float, y: float, r: Rect2) -> void:
	dortgen(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), r)


## Zemin dörtgeni: dünya XZ'den UV (doku tekrar eder). olcek = 1 m'de kaç doku.
func zemin(x0: float, z0: float, x1: float, z1: float, y: float, olcek := 1.0) -> void:
	var s := v.size()
	var p := [Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)]
	for k in 4:
		var q: Vector3 = xf * p[k]
		v.append(q)
		n.append(Vector3.UP)
		uv.append(Vector2(q.x, q.z) * olcek)
		uv2.append(u2)
		c.append(renk)
	ix.append(s)
	ix.append(s + 3)
	ix.append(s + 2)
	ix.append(s)
	ix.append(s + 2)
	ix.append(s + 1)


## Silindir (yan yüz + üst kapak), birleşik meshe; UV = verilen dikdörtgen.
func silindir(m: Vector3, r_alt: float, r_ust: float, boy: float, dilim: int, r: Rect2, kapak := true) -> void:
	for k in dilim:
		var a0 := TAU * k / dilim
		var a1 := TAU * (k + 1) / dilim
		var p0 := Vector3(sin(a0), 0, cos(a0))
		var p1 := Vector3(sin(a1), 0, cos(a1))
		dortgen(m + p0 * r_alt, m + p1 * r_alt, m + p1 * r_ust + Vector3(0, boy, 0), m + p0 * r_ust + Vector3(0, boy, 0),
			Rect2(r.position.x + r.size.x * k / dilim, r.position.y, r.size.x / dilim, r.size.y))
		if kapak and r_ust > 0.001:
			var orta := r.get_center()
			ucgen(m + Vector3(0, boy, 0), m + p0 * r_ust + Vector3(0, boy, 0), m + p1 * r_ust + Vector3(0, boy, 0), orta, orta, orta)


## Küre (alçak çokgen, yumuşak normaller). olcek ile basık/uzun yapılır (ağaç tacı, çalı).
func kure(m: Vector3, r: float, olcek: Vector3, dilim: int, halka: int, uvr: Rect2) -> void:
	var s := v.size()
	for h in halka + 1:
		var t := PI * h / halka
		for d in dilim + 1:
			var a := TAU * d / dilim
			var yon := Vector3(sin(t) * sin(a), cos(t), sin(t) * cos(a))
			var p := m + Vector3(yon.x * olcek.x, yon.y * olcek.y, yon.z * olcek.z) * r
			var q := xf * p
			v.append(q)
			n.append((xf.basis * Vector3(yon.x / olcek.x, yon.y / olcek.y, yon.z / olcek.z)).normalized())
			uv.append(Vector2(uvr.position.x + uvr.size.x * d / dilim, uvr.position.y + uvr.size.y * h / halka))
			uv2.append(u2)
			c.append(Color(renk.r, renk.g, renk.b, _ao(q.y) * lerpf(1.0, 0.78, float(h) / halka)))
	for h in halka:
		for d in dilim:
			var a0 := s + h * (dilim + 1) + d
			var a1 := a0 + 1
			var b0 := a0 + dilim + 1
			var b1 := b0 + 1
			ix.append(b0)
			ix.append(a0)
			ix.append(a1)
			ix.append(b0)
			ix.append(a1)
			ix.append(b1)


## Başka bir hazır mesh dizisini (KayKit modeli vb.) dönüşümle ekler. renk köşe rengine yazılır.
func ekle_dizi(d: Dictionary, t: Transform3D) -> void:
	var s := v.size()
	var pv: PackedVector3Array = d["v"]
	var pn: PackedVector3Array = d["n"]
	var pu: PackedVector2Array = d["uv"]
	var pi: PackedInt32Array = d["i"]
	var tt := xf * t
	var tb := tt.basis.orthonormalized()
	for k in pv.size():
		v.append(tt * pv[k])
		n.append((tb * pn[k]).normalized())
		uv.append(pu[k])
		uv2.append(u2)
		c.append(renk)
	for k in pi.size():
		ix.append(pi[k] + s)


func bos() -> bool:
	return v.is_empty()


## Ana iş parçacığında çağır: ArrayMesh'e yüzey olarak ekler.
func meshe_ekle(m: ArrayMesh, mat: Material) -> void:
	if v.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(m.get_surface_count() - 1, mat)


## Ana iş parçacığında: tek yüzeyli yeni ArrayMesh.
func mesh(mat: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	meshe_ekle(m, mat)
	return m
