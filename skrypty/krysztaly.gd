class_name Krysztaly
extends Node3D
## Kryształy z rozbitych kosmitów. Na konto trafiają od razu, a te, które widać,
## tylko ładnie dolatują do statku.

const LIMIT := 160
## Tak blisko statku kryształ jest już zebrany, m.
const PROMIEN_ZBIERANIA := 3.0
## Dalej niż tyle kryształ nie zostaje w tyle, gdy leci do statku, m.
const NAJDALEJ := 260.0

@export var statek: Statek
@export var wrogowie: Wrogowie
@export var postep: Postep
@export var iskry: Iskry
@export var model: PackedScene
@export var material: ShaderMaterial
@export var material_blasku: ShaderMaterial
## Ile sekund kryształy rozsypują się, zanim polecą do statku.
@export var rozsypka := 0.55
@export var skala := 1.25

var _pozycje := PackedVector3Array()
var _predkosci := PackedVector3Array()
var _wiek := PackedFloat32Array()
var _leci := PackedFloat32Array()  # od ilu sekund leci do statku
var _siatka: MultiMesh
var _blask: MultiMesh
var _seria := 0
var _od_zebrania := 10.0

@onready var _dzwiek: AudioStreamPlayer = $Dzwiek


func _ready() -> void:
	var wzor := model.instantiate()
	var czesc: MeshInstance3D = wzor.find_children("*", "MeshInstance3D", true, false)[0]
	_siatka = _dodaj_siatke(czesc.mesh, material, false)
	wzor.free()
	_blask = _dodaj_siatke(QuadMesh.new(), material_blasku, true)


func _dodaj_siatke(ksztalt: Mesh, z_czego: Material, z_danymi: bool) -> MultiMesh:
	var siatka := MultiMesh.new()
	siatka.transform_format = MultiMesh.TRANSFORM_3D
	siatka.use_custom_data = z_danymi
	siatka.mesh = ksztalt
	siatka.instance_count = LIMIT
	siatka.visible_instance_count = 0
	var wezel := MultiMeshInstance3D.new()
	wezel.multimesh = siatka
	wezel.material_override = z_czego
	wezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wezel.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	add_child(wezel)
	return siatka


func liczba() -> int:
	return _pozycje.size()


## Dodaje `ile` kryształów do konta i wyrzuca je na wszystkie strony.
func rozsyp(gdzie: Vector3, v: Vector3, ile: int) -> void:
	postep.dodaj(ile)
	for i in mini(ile, LIMIT - _pozycje.size()):
		_pozycje.append(gdzie)
		_predkosci.append(v + Asteroida._losowy() * randf_range(7.0, 15.0))
		_wiek.append(randf() * -0.15)
		_leci.append(0.0)


func _process(dt: float) -> void:
	_od_zebrania += dt
	dt = minf(dt, 0.1)
	var gracz := wrogowie.pozycja_gracza()
	var i := 0
	while i < _pozycje.size():
		_wiek[i] += dt
		var droga := gracz - _pozycje[i]
		var odleglosc := droga.length()
		if statek.zyje and _wiek[i] > rozsypka:
			_leci[i] += dt
			if odleglosc > NAJDALEJ:
				_pozycje[i] = gracz - droga / odleglosc * NAJDALEJ
			var szybkosc := 22.0 + _leci[i] * _leci[i] * 150.0
			if odleglosc < PROMIEN_ZBIERANIA + szybkosc * dt:
				_zbierz(i)
				continue
			_predkosci[i] = _predkosci[i].lerp(statek.velocity + droga / odleglosc * szybkosc, 1.0 - exp(-9.0 * dt))
		else:
			_predkosci[i] = _predkosci[i].lerp(Vector3.ZERO, 1.0 - exp(-0.9 * dt))
		_pozycje[i] += _predkosci[i] * dt

		var wzrost := ease(clampf(_wiek[i] / 0.35, 0.001, 1.0), 0.35)
		var baza := Basis(Vector3.UP, _wiek[i] * 2.4 + i) * Basis(Vector3.RIGHT, 0.35)
		var t := Transform3D(baza.scaled(Vector3.ONE * wzrost * skala), _pozycje[i])
		_siatka.set_instance_transform(i, t)
		_blask.set_instance_transform(i, Transform3D(Basis.IDENTITY, _pozycje[i]))
		var tetno := 0.8 + 0.2 * sin(_wiek[i] * 6.0 + i * 1.7)
		_blask.set_instance_custom_data(i, Color(3.4 * wzrost, tetno, 0.0, 0.0))
		i += 1
	_siatka.visible_instance_count = i
	_blask.visible_instance_count = i


func _zbierz(i: int) -> void:
	# Każdy następny z serii brzmi trochę wyżej.
	_seria = mini(_seria + 1, 14) if _od_zebrania < 0.5 else 0
	_od_zebrania = 0.0
	_dzwiek.pitch_scale = pow(2.0, _seria / 12.0)
	_dzwiek.play()
	iskry.blysnij(_pozycje[i], 2.2, Color(1.0, 0.35, 0.7), statek.velocity)
	var ostatni := _pozycje.size() - 1
	_pozycje[i] = _pozycje[ostatni]
	_predkosci[i] = _predkosci[ostatni]
	_wiek[i] = _wiek[ostatni]
	_leci[i] = _leci[ostatni]
	_pozycje.resize(ostatni)
	_predkosci.resize(ostatni)
	_wiek.resize(ostatni)
	_leci.resize(ostatni)
