class_name Iskry
extends MultiMeshInstance3D
## Krótkie błyski: trafienia i wyloty działek kosmitów. Wszystkie rysowane jednym poleceniem.

const ILE := 96
const CZAS := 0.16

var _wiek := PackedFloat32Array()
var _v := PackedVector3Array()
var _wielkosc := PackedFloat32Array()
var _nastepna := 0


func _ready() -> void:
	var kwadrat := QuadMesh.new()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = kwadrat
	multimesh.instance_count = ILE
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	_wiek.resize(ILE)
	_wiek.fill(CZAS)
	_v.resize(ILE)
	_wielkosc.resize(ILE)
	for i in ILE:
		multimesh.set_instance_custom_data(i, Color(0.0, 1.0, 0.0, 0.0))


func blysnij(gdzie: Vector3, wielkosc: float, kolor: Color, v := Vector3.ZERO) -> void:
	var i := _nastepna
	_nastepna = (_nastepna + 1) % ILE
	_wiek[i] = 0.0
	_v[i] = v
	_wielkosc[i] = wielkosc * randf_range(0.8, 1.25)
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, gdzie))
	multimesh.set_instance_color(i, kolor)
	multimesh.set_instance_custom_data(i, Color(_wielkosc[i], 0.0, randf() * TAU, 0.0))


func _process(dt: float) -> void:
	for i in ILE:
		if _wiek[i] >= CZAS:
			continue
		_wiek[i] = minf(_wiek[i] + dt, CZAS)
		var t := multimesh.get_instance_transform(i)
		t.origin += _v[i] * dt
		multimesh.set_instance_transform(i, t)
		var dane := multimesh.get_instance_custom_data(i)
		dane.g = _wiek[i] / CZAS
		if dane.g >= 1.0:
			dane.r = 0.0
		multimesh.set_instance_custom_data(i, dane)
