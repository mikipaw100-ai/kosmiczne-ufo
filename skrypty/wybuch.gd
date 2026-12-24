class_name Wybuch
extends Node3D
## Wybuch w stylu gry: błysk, pierścień, kłęby jak z plasteliny i koziołkujące odłamki.

const KLEBY := 12
const ODLAMKI := 16
const CZAS := 1.9

@export var rozmiar := 5.0
@export var ogien := Color(0.52, 1.0, 0.10)
@export var dym := Color(0.17, 0.06, 0.33)
@export var material_dymu: ShaderMaterial
@export var odlamki: PackedScene

var predkosc := Vector3.ZERO
## Inny dźwięk niż zwykły wybuch, albo null.
var inny_dzwiek: AudioStream

var _wiek := 0.0
var _kleby: MultiMesh
var _klab_v: Array[Vector3] = []
var _klab_r: Array[float] = []
var _czesci: Array[MultiMesh] = []
var _odl_v: Array[Vector3] = []
var _odl_os: Array[Vector3] = []
var _odl_obrot: Array[float] = []
var _odl_skala: Array[float] = []

@onready var _blysk: MeshInstance3D = $Blysk
@onready var _pierscien: MeshInstance3D = $Pierscien
@onready var _swiatlo: OmniLight3D = $Swiatlo
@onready var _dzwiek: AudioStreamPlayer3D = $Dzwiek


func _ready() -> void:
	var kula := SphereMesh.new()
	kula.radius = 1.0
	kula.height = 2.0
	kula.radial_segments = 32
	kula.rings = 18
	_kleby = _siatka(kula, KLEBY, material_dymu)
	for i in KLEBY:
		_klab_v.append(_losowy() * randf_range(0.35, 1.45))
		_klab_r.append(randf_range(0.20, 0.44))
		_kleby.set_instance_custom_data(i, Color(randf() * 50.0, ogien.r, ogien.g, ogien.b))

	var wzor := odlamki.instantiate()
	for czesc: MeshInstance3D in wzor.find_children("*", "MeshInstance3D", true, false):
		_czesci.append(_siatka(czesc.mesh, ODLAMKI / 2, null))
	wzor.free()
	for i in ODLAMKI:
		_odl_v.append(_losowy() * randf_range(1.6, 4.6))
		_odl_os.append(_losowy())
		_odl_obrot.append(randf_range(4.0, 13.0))
		_odl_skala.append(randf_range(0.10, 0.26))
		var kolor := dym.lightened(0.12) if i % 3 else Color(0.06, 0.055, 0.08)
		_czesci[i % 2].set_instance_color(i / 2, kolor)

	_pierscien.rotation = Vector3(randf_range(-0.6, 0.6), randf() * TAU, randf_range(-0.6, 0.6))
	for wezel: MeshInstance3D in [_blysk, _pierscien]:
		wezel.set_instance_shader_parameter("kolor", ogien)
	_blysk.rotation.z = randf() * TAU
	_swiatlo.light_color = ogien
	_swiatlo.omni_range = rozmiar * 7.0
	if inny_dzwiek:
		_dzwiek.stream = inny_dzwiek
	_dzwiek.pitch_scale = clampf(1.35 - rozmiar * 0.055, 0.6, 1.2) * randf_range(0.94, 1.06)
	_dzwiek.play()
	_process(0.0)


func _siatka(ksztalt: Mesh, ile: int, material: Material) -> MultiMesh:
	var siatka := MultiMesh.new()
	siatka.transform_format = MultiMesh.TRANSFORM_3D
	siatka.use_colors = true
	siatka.use_custom_data = true
	siatka.mesh = ksztalt
	siatka.instance_count = ile
	var wezel := MultiMeshInstance3D.new()
	wezel.multimesh = siatka
	wezel.material_override = material
	wezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wezel.custom_aabb = AABB(Vector3.ONE * -rozmiar * 9.0, Vector3.ONE * rozmiar * 18.0)
	add_child(wezel)
	return siatka


func _losowy() -> Vector3:
	return Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)).normalized()


func _process(dt: float) -> void:
	_wiek += dt
	if _wiek > CZAS:
		queue_free()
		return
	position += predkosc * dt
	predkosc *= exp(-1.4 * dt)

	var rozped := 1.0 - exp(-5.5 * _wiek)
	for i in KLEBY:
		var zycie := clampf(1.0 - _wiek / (0.75 + _klab_r[i]), 0.0, 1.0)
		var r := rozmiar * _klab_r[i] * (0.25 + 0.95 * rozped)
		var t := Transform3D(Basis.from_scale(Vector3.ONE * maxf(r, 0.001)), _klab_v[i] * rozmiar * 0.55 * rozped)
		_kleby.set_instance_transform(i, t)
		_kleby.set_instance_color(i, Color(dym, zycie))

	var droga := (1.0 - exp(-1.5 * _wiek)) / 1.5
	var znika := 1.0 - smoothstep(CZAS - 0.8, CZAS, _wiek)
	for i in ODLAMKI:
		var baza := Basis(_odl_os[i], _odl_obrot[i] * _wiek + i)
		baza = baza.scaled(Vector3.ONE * maxf(rozmiar * _odl_skala[i] * znika, 0.001))
		_czesci[i % 2].set_instance_transform(i / 2, Transform3D(baza, _odl_v[i] * rozmiar * droga))

	var b := clampf(1.0 - _wiek / 0.22, 0.0, 1.0)
	_blysk.visible = b > 0.0
	_blysk.scale = Vector3.ONE * rozmiar * (2.0 + 2.2 * (1.0 - b))
	_blysk.set_instance_shader_parameter("moc", b)
	var p := clampf(_wiek / 0.6, 0.0, 1.0)
	_pierscien.visible = p < 1.0
	_pierscien.scale = Vector3.ONE * rozmiar * (0.4 + 4.0 * (1.0 - pow(1.0 - p, 3.0)))
	_pierscien.set_instance_shader_parameter("moc", (1.0 - p) * (1.0 - p))
	_swiatlo.light_energy = 14.0 * pow(maxf(1.0 - _wiek / 0.5, 0.0), 2.0)
