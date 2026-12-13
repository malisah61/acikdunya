extends RefCounted
## Şehir kaynakları: bina/zemin/su malzemeleri ve KayKit (CC0) model dizileri.
## hazirla() ana iş parçacığında BİR KEZ çağrılır; sonra arka plan iş parçacıkları yalnız OKUR.

## Binaların ikinci rengi (panjur, tente, kapı, vitrin çerçevesi) için palet
const PALET := [
	Color(0.24, 0.48, 0.30),   # 0 yeşil
	Color(0.62, 0.16, 0.18),   # 1 bordo
	Color(0.20, 0.32, 0.55),   # 2 lacivert
	Color(0.45, 0.30, 0.18),   # 3 kahverengi
	Color(0.80, 0.62, 0.20),   # 4 hardal
	Color(0.18, 0.55, 0.55),   # 5 turkuaz
	Color(0.42, 0.44, 0.47),   # 6 gri
	Color(0.85, 0.30, 0.22),   # 7 kırmızı-turuncu
]
## Duvar renkleri (screenshot'taki pastel İstanbul cepheleri)
const DUVAR := [
	Color(0.96, 0.74, 0.66), Color(0.98, 0.84, 0.70), Color(0.97, 0.90, 0.78), Color(0.92, 0.80, 0.86),
	Color(0.78, 0.86, 0.90), Color(0.86, 0.90, 0.78), Color(0.99, 0.93, 0.70), Color(0.94, 0.66, 0.56),
	Color(0.90, 0.88, 0.84), Color(0.80, 0.72, 0.62), Color(0.98, 0.78, 0.60), Color(0.82, 0.84, 0.92),
]

## ad: [paket, dosya, ölçek]  (KayKit modelleri farklı birimlerde; ölçek gerçek boya getirir)
const KAYKIT := {
	"araba_hatchback": ["kaykit_sehir", "car_hatchback", 4.5],
	"araba_sedan": ["kaykit_sehir", "car_sedan", 4.5],
	"araba_stationwagon": ["kaykit_sehir", "car_stationwagon", 4.5],
	"taksi": ["kaykit_sehir", "car_taxi", 4.5],
	"polis": ["kaykit_sehir", "car_police", 4.5],
	"bank": ["kaykit_sehir", "bench", 4.4],
	"cali": ["kaykit_sehir", "bush", 3.0],
	"cop_konteyner": ["kaykit_sehir", "dumpster", 3.2],
	"yangin_musluk": ["kaykit_sehir", "firehydrant", 3.4],
	"koli": ["kaykit_sehir", "box_A", 3.5],
	"trafik_lambasi": ["kaykit_sehir", "trafficlight_A", 4.4],
	"yatak_tek": ["kaykit_mobilya", "bed_single_A", 0.68],
	"yatak_cift": ["kaykit_mobilya", "bed_double_A", 0.68],
	"kanepe": ["kaykit_mobilya", "couch_pillows", 0.68],
	"koltuk": ["kaykit_mobilya", "armchair_pillows", 0.68],
	"masa_orta": ["kaykit_mobilya", "table_medium", 0.75],
	"sehpa": ["kaykit_mobilya", "table_low", 0.7],
	"masa_kucuk": ["kaykit_mobilya", "table_small", 0.75],
	"sandalye_ahsap": ["kaykit_mobilya", "chair_A_wood", 0.72],
	"sandalye_ahsap2": ["kaykit_mobilya", "chair_B_wood", 0.72],
	"tabure": ["kaykit_mobilya", "chair_stool_wood", 0.8],
	"raf_buyuk": ["kaykit_mobilya", "shelf_A_big", 0.8],
	"raf_dolu": ["kaykit_mobilya", "shelf_B_large_decorated", 0.8],
	"raf_kucuk_dolu": ["kaykit_mobilya", "shelf_B_small_decorated", 0.8],
	"dolap_dolu": ["kaykit_mobilya", "cabinet_medium_decorated", 0.75],
	"dolap_kucuk": ["kaykit_mobilya", "cabinet_small", 0.75],
	"lambader": ["kaykit_mobilya", "lamp_standing", 0.68],
	"masa_lambasi": ["kaykit_mobilya", "lamp_table", 0.5],
	"hali": ["kaykit_mobilya", "rug_rectangle_stripes_A", 0.9],
	"hali_oval": ["kaykit_mobilya", "rug_oval_A", 0.9],
	"tablo": ["kaykit_mobilya", "pictureframe_large_A", 0.8],
	"tablo_kucuk": ["kaykit_mobilya", "pictureframe_medium", 0.8],
	"kitaplar": ["kaykit_mobilya", "book_set", 0.6],
	"kaktus": ["kaykit_mobilya", "cactus_medium_A", 0.6],
	"yastik": ["kaykit_mobilya", "pillow_A", 0.7],
	"yuvarlak_masa": ["kaykit_restoran", "table_round_A_small", 0.58],
	"buyuk_masa": ["kaykit_restoran", "table_round_A", 0.5],
	"sandalye": ["kaykit_restoran", "chair_A", 0.72],
	"sandalye2": ["kaykit_restoran", "chair_B", 0.72],
	"bar_tabure": ["kaykit_restoran", "chair_stool", 0.8],
	"tezgah": ["kaykit_restoran", "kitchencounter_straight_A", 0.9],
	"tezgah_dolu": ["kaykit_restoran", "kitchencounter_straight_A_decorated", 0.9],
	"evye": ["kaykit_restoran", "kitchencounter_sink", 0.9],
	"ocak": ["kaykit_restoran", "stove_multi_countertop", 0.9],
	"firin_makine": ["kaykit_restoran", "oven", 0.9],
	"buzdolabi": ["kaykit_restoran", "fridge_A", 0.85],
	"ust_dolap": ["kaykit_restoran", "kitchencabinet", 0.9],
	"kasa_domates": ["kaykit_restoran", "crate_tomatoes", 0.45],
	"kasa_patates": ["kaykit_restoran", "crate_potatoes", 0.45],
	"kasa_sogan": ["kaykit_restoran", "crate_onions", 0.45],
	"kasa_havuc": ["kaykit_restoran", "crate_carrots", 0.45],
	"kasa_marul": ["kaykit_restoran", "crate_lettuce", 0.45],
	"kasa_ekmek": ["kaykit_restoran", "crate_buns", 0.45],
	"kasa_bos": ["kaykit_restoran", "crate", 0.45],
	"kavanoz_buyuk": ["kaykit_restoran", "jar_A_large", 0.5],
	"kavanoz": ["kaykit_restoran", "jar_B_medium", 0.5],
	"kavanoz_kucuk": ["kaykit_restoran", "jar_C_small", 0.5],
	"raf_mutfak": ["kaykit_restoran", "shelf_papertowel_decorated", 0.8],
	"tabak": ["kaykit_restoran", "plate", 0.28],
	"kase": ["kaykit_restoran", "bowl", 0.28],
	"tencere": ["kaykit_restoran", "pot_A", 0.4],
	"tava": ["kaykit_restoran", "pan_A", 0.4],
	"kesme_tahtasi": ["kaykit_restoran", "cuttingboard", 0.4],
	"yemek_tabagi": ["kaykit_restoran", "food_dinner", 0.3],
	"menu": ["kaykit_restoran", "menu", 0.4],
	"bulasik_rafi": ["kaykit_restoran", "dishrack_plates", 0.5],
	"mutfak_masasi": ["kaykit_restoran", "kitchentable_A", 0.85],
	"mutfak_masasi_uzun": ["kaykit_restoran", "kitchentable_B_large", 0.85],
}
const PAKET_DOKU := {
	"kaykit_sehir": "res://assets/cc0/kaykit_sehir/citybits_texture.png",
	"kaykit_mobilya": "res://assets/cc0/kaykit_mobilya/furniturebits_texture.png",
	"kaykit_restoran": "res://assets/cc0/kaykit_restoran/restaurantbits_texture.png",
}

static var hazir := false
static var bina_mat: ShaderMaterial
static var zemin_mat: ShaderMaterial
static var su_mat: ShaderMaterial
static var paket_mat := {}
static var modeller := {}


static func hazirla() -> void:
	if hazir:
		return
	hazir = true
	bina_mat = ShaderMaterial.new()
	bina_mat.shader = load("res://assets/sehir/bina.gdshader")
	bina_mat.set_shader_parameter("atlas", load("res://assets/sehir/atlas_bina.png"))
	bina_mat.set_shader_parameter("maske", load("res://assets/sehir/maske_bina.png"))
	bina_mat.set_shader_parameter("palet", PackedColorArray(PALET))
	zemin_mat = ShaderMaterial.new()
	zemin_mat.shader = load("res://assets/sehir/zemin.gdshader")
	zemin_mat.set_shader_parameter("zemin", load("res://assets/sehir/zemin_atlas.png"))
	su_mat = ShaderMaterial.new()
	su_mat.shader = load("res://assets/sehir/su.gdshader")
	for p in PAKET_DOKU:
		var m := StandardMaterial3D.new()
		if ResourceLoader.exists(PAKET_DOKU[p]):
			m.albedo_texture = load(PAKET_DOKU[p])
		m.roughness = 0.75
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		paket_mat[p] = m
	for ad in KAYKIT:
		var k: Array = KAYKIT[ad]
		var d := _model_dizisi(k[0], k[1], k[2])
		if not d.is_empty():
			modeller[ad] = d


## Modeli yükleyip tüm parçalarını tek diziye birleştirir (ölçek ve düğüm dönüşümleri uygulanmış).
static func _model_dizisi(paket: String, dosya: String, olcek: float) -> Dictionary:
	var yol := "res://assets/cc0/%s/%s.gltf" % [paket, dosya]
	if not ResourceLoader.exists(yol):
		return {}
	# başsız (headless) çalışmada mesh verisi okunamaz (sahte çizim sunucusu): modelsiz devam
	if DisplayServer.get_name() == "headless":
		return {}
	var ps = load(yol)
	if ps == null:
		return {}
	var kok: Node = ps.instantiate()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var yigin: Array = [kok]
	while not yigin.is_empty():
		var x: Node = yigin.pop_back()
		for c in x.get_children():
			yigin.append(c)
		if not (x is MeshInstance3D) or x.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var p: Node = x
		while p != null and p != kok:
			if p is Node3D:
				t = (p as Node3D).transform * t
			p = p.get_parent()
		t = Transform3D(Basis.from_scale(Vector3.ONE * olcek), Vector3.ZERO) * t
		var mesh: Mesh = x.mesh
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			if a.size() <= Mesh.ARRAY_INDEX or a[Mesh.ARRAY_VERTEX] == null:
				continue
			var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var pn = a[Mesh.ARRAY_NORMAL]
			var pu = a[Mesh.ARRAY_TEX_UV]
			var pi = a[Mesh.ARRAY_INDEX]
			var bas := v.size()
			var tb := t.basis.orthonormalized()
			for k in pv.size():
				v.append(t * pv[k])
				n.append((tb * pn[k]).normalized() if pn != null and k < pn.size() else Vector3.UP)
				uv.append(pu[k] if pu != null and k < pu.size() else Vector2.ZERO)
			if pi != null and pi.size() > 0:
				for k in pi.size():
					ix.append(pi[k] + bas)
			else:
				for k in pv.size():
					ix.append(bas + k)
	kok.free()
	if v.is_empty():
		return {}
	# en alt nokta zemine otursun (arabalarda tekerlek altı)
	var en_alt := INF
	var ab := AABB(v[0], Vector3.ZERO)
	for q in v:
		en_alt = minf(en_alt, q.y)
		ab = ab.expand(q)
	if paket == "kaykit_sehir" and en_alt < 0.0:
		for k in v.size():
			v[k].y -= en_alt
		ab.position.y -= en_alt
	return {"v": v, "n": n, "uv": uv, "i": ix, "paket": paket, "aabb": ab}


## Bir binanın içi gibi az sayıda eşya için: (model, dönüşüm) listesinden paket başına tek MeshInstance3D.
static func esya_mesh(liste: Array) -> Node3D:
	var MY = load("res://betikler/sehir/mesh_yapici.gd")
	var kok := Node3D.new()
	kok.name = "Esyalar"
	var yapicilar := {}
	for e in liste:
		var d: Dictionary = modeller.get(e[0], {})
		if d.is_empty():
			continue
		var p: String = d["paket"]
		if not yapicilar.has(p):
			yapicilar[p] = MY.new()
		yapicilar[p].ekle_dizi(d, e[1])
	for p in yapicilar:
		var mi := MeshInstance3D.new()
		mi.mesh = yapicilar[p].mesh(paket_mat[p])
		kok.add_child(mi)
	return kok
