extends Camera3D
## Takip kamerası: kuzeye eğik bakar (cepheler görünsün diye 50°), oyuncunun biraz önüne bakar.
## Fare tekerleği / +- düğmeleri ile yakınlaşır; iç mekânda yaklaşıp dikleşir (çatı ve ön duvar gizlenir).

const EGIM := 50.0
const IC_EGIM := 60.0
const EN_YAKIN := 9.0
const EN_UZAK := 42.0
## Kamera oyuncunun bu kadar önüne bakar (oyuncu ekranın alt yarısında kalır, ileri görünür)
const ILERI := 3.0

var hedef: Node3D
var hedef_mesafe := 20.0
var mesafe := 20.0
var ic_mekan := 0
var _egim := EGIM


func _ready() -> void:
	fov = 45.0
	far = 260.0
	near = 0.3
	rotation_degrees = Vector3(-EGIM, 0.0, 0.0)


func _ofset() -> Vector3:
	var r := deg_to_rad(_egim)
	var ileri := ILERI if ic_mekan == 0 else 0.6
	return Vector3(0.0, sin(r), cos(r)) * mesafe + Vector3(0.0, 1.2, -ileri)


func yerles() -> void:
	if hedef:
		_egim = IC_EGIM if ic_mekan > 0 else EGIM
		rotation_degrees = Vector3(-_egim, 0.0, 0.0)
		global_position = hedef.global_position + _ofset()


func yakinlas(miktar: float) -> void:
	hedef_mesafe = clampf(hedef_mesafe + miktar, EN_YAKIN, EN_UZAK)


func _process(delta: float) -> void:
	if hedef == null:
		return
	var m := 10.0 if ic_mekan > 0 else hedef_mesafe
	mesafe = lerpf(mesafe, m, clampf(4.0 * delta, 0.0, 1.0))
	_egim = lerpf(_egim, IC_EGIM if ic_mekan > 0 else EGIM, clampf(3.0 * delta, 0.0, 1.0))
	rotation_degrees = Vector3(-_egim, 0.0, 0.0)
	global_position = global_position.lerp(hedef.global_position + _ofset(), clampf(10.0 * delta, 0.0, 1.0))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			yakinlas(-2.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			yakinlas(2.0)
