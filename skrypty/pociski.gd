class_name Pociski
extends Node3D
## Wszystkie lecące pociski naraz, rysowane jednym poleceniem na część (MultiMesh).

## Wysyłany, gdy pocisk w coś trafi.
signal trafil

@export var model: PackedScene
## Świetlna smuga widoczna z daleka.
@export var poswiata: ShaderMaterial
## Długość tej smugi, m.
@export var dlugosc_smugi := 15.0
## Prędkość pocisku, m/s.
@export var predkosc := 260.0
## Czas życia, s.
@export var czas_zycia := 1.7
## Powiększenie modelu, żeby strzały były czytelne z kamery za statkiem.
@export var skala := 3.0
@export var limit := 512
## W co mogą trafić. Każdy musi mieć funkcję sprawdz_trafienie(od, do, moc) -> bool.
@export var cele: Array[Node] = []
## Ile osłony albo życia zabiera jedno trafienie.
@export var moc := 1.0
## Obrót wokół osi lotu, radiany na sekundę.
@export var obrot := 0.0

var _pozycje := PackedVector3Array()
var _predkosci := PackedVector3Array()
var _wiek := PackedFloat32Array()
var _siatki: Array[MultiMesh] = []
var _blask: MultiMesh


func _ready() -> void:
	var wzor := model.instantiate()
	for czesc: MeshInstance3D in wzor.find_children("*", "MeshInstance3D", true, false):
		_siatki.append(_dodaj_siatke(czesc.mesh, false))
	wzor.free()
	var kwadrat := QuadMesh.new()
	kwadrat.material = poswiata
	_blask = _dodaj_siatke(kwadrat, true)
	_siatki.append(_blask)


func _dodaj_siatke(ksztalt: Mesh, z_danymi: bool) -> MultiMesh:
	var siatka := MultiMesh.new()
	siatka.transform_format = MultiMesh.TRANSFORM_3D
	siatka.use_custom_data = z_danymi
	siatka.mesh = ksztalt
	siatka.instance_count = limit
	siatka.visible_instance_count = 0
	var wezel := MultiMeshInstance3D.new()
	wezel.multimesh = siatka
	wezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wezel.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	add_child(wezel)
	return siatka


func liczba() -> int:
	return _pozycje.size()


## `dodatkowa` to prędkość statku wzdłuż strzału, `spoznienie` to ułamek klatki do nadrobienia.
func wystrzel(skad: Vector3, kierunek: Vector3, dodatkowa: float, spoznienie := 0.0) -> void:
	wypusc(skad, kierunek * (predkosc + dodatkowa), spoznienie)


## Pocisk z dowolną prędkością `v` (m/s, w świecie).
func wypusc(skad: Vector3, v: Vector3, spoznienie := 0.0) -> void:
	if _pozycje.size() >= limit:
		return
	_pozycje.append(skad + v * spoznienie)
	_predkosci.append(v)
	_wiek.append(spoznienie)


func _process(dt: float) -> void:
	var i := 0
	while i < _pozycje.size():
		_wiek[i] += dt
		if _wiek[i] > czas_zycia:
			_usun(i)
			continue
		var skad := _pozycje[i]
		_pozycje[i] += _predkosci[i] * dt
		if _w_cos_trafil(skad, _pozycje[i]):
			trafil.emit()
			_usun(i)
			continue
		var kierunek := _predkosci[i].normalized()
		var gora := Vector3.UP if absf(kierunek.y) < 0.99 else Vector3.RIGHT
		# Pocisk wyrasta z lufy, a pod koniec lotu gaśnie.
		var wzrost := smoothstep(0.0, 0.05, _wiek[i])
		var gasnie := 1.0 - smoothstep(czas_zycia - 0.3, czas_zycia, _wiek[i])
		var grubosc := maxf(skala * gasnie, 0.01)
		var baza := Basis.looking_at(kierunek, gora, true)  # przód modelu to +Z
		if obrot != 0.0:
			baza = baza.rotated(kierunek, _wiek[i] * obrot)
		baza = baza.scaled_local(Vector3(grubosc, grubosc, maxf(skala * wzrost, 0.05)))
		var t := Transform3D(baza, _pozycje[i])
		for siatka in _siatki:
			siatka.set_instance_transform(i, t)
		# Smuga nigdy nie sięga za wylot lufy.
		var smuga := minf(dlugosc_smugi, _wiek[i] * _predkosci[i].length())
		_blask.set_instance_custom_data(i, Color(smuga, gasnie, 0.0, 0.0))
		i += 1
	for siatka in _siatki:
		siatka.visible_instance_count = i


func _w_cos_trafil(od: Vector3, do: Vector3) -> bool:
	for cel in cele:
		if cel.sprawdz_trafienie(od, do, moc):
			return true
	return false


func _usun(i: int) -> void:
	var ostatni := _pozycje.size() - 1
	_pozycje[i] = _pozycje[ostatni]
	_predkosci[i] = _predkosci[ostatni]
	_wiek[i] = _wiek[ostatni]
	_pozycje.resize(ostatni)
	_predkosci.resize(ostatni)
	_wiek.resize(ostatni)
