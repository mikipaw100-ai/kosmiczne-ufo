class_name Rakieta
extends Node3D
## Jedna lecąca rakieta. Skręca za kosmitą coraz ostrzej, więc zawsze go dogoni.

## Prędkość względem celu, m/s.
@export var predkosc := 150.0
@export var przyspieszenie := 260.0
## Po tylu sekundach wybucha sama.
@export var czas_zycia := 7.0

const ZAPLON := 0.13  # tyle sekund tylko odpada od statku

var rakiety: Rakiety
var cel: Wrog
## Prędkość, z jaką porusza się cała walka (najpierw statku, potem celu), m/s.
var niesie := Vector3.ZERO

var _kierunek := Vector3.FORWARD
var _na_bok := Vector3.ZERO
var _szybkosc := 10.0
var _wiek := 0.0

@onready var _model: Node3D = $Model
@onready var _plomien: MeshInstance3D = $Plomien


func odpal(skad: Vector3, kierunek: Vector3, na_bok: Vector3, v: Vector3) -> void:
	global_position = skad
	_kierunek = kierunek
	_na_bok = na_bok * 7.0
	niesie = v
	_ustaw()


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_wiek += dt
	var leci := _wiek > ZAPLON
	if not is_instance_valid(cel) or cel.zycie <= 0.0:
		cel = rakiety.wybierz_cel(global_position, _kierunek, null, self)
	if cel:
		var droga := cel.global_position - global_position
		# Leci razem z celem, ale kosmita pędzący na gracza nie może jej cofać.
		var naprzeciw := minf(cel.velocity.dot(droga.normalized()), 0.0)
		niesie = niesie.lerp(cel.velocity - droga.normalized() * naprzeciw, 1.0 - exp(-4.0 * dt))
		if leci:
			_skrec(droga, dt)
	if leci:
		_szybkosc = move_toward(_szybkosc, predkosc, przyspieszenie * dt)
	_na_bok = _na_bok.lerp(Vector3.ZERO, 1.0 - exp(-3.0 * dt))

	var skad := global_position
	global_position += (niesie + _na_bok + _kierunek * _szybkosc) * dt
	_ustaw()
	_model.rotation.z += dt * 3.5
	var ogien := smoothstep(ZAPLON, ZAPLON + 0.12, _wiek)
	_plomien.scale = Vector3(0.7 + 0.3 * ogien, maxf(2.2 * ogien * (1.0 + 0.12 * sin(_wiek * 70.0)), 0.01), 0.7 + 0.3 * ogien)
	_sprawdz_zderzenia(skad)


func _skrec(droga: Vector3, dt: float) -> void:
	var chce := droga.normalized()
	var kat := _kierunek.angle_to(chce)
	if kat > 3.0:
		chce = (chce + global_basis.y * 0.5).normalized()  # cel dokładnie z tyłu: zawraca górą
		kat = _kierunek.angle_to(chce)
	if kat > 0.001:
		var skret := lerpf(2.0, 16.0, clampf((_wiek - ZAPLON) / 1.4, 0.0, 1.0)) * dt
		_kierunek = _kierunek.slerp(chce, minf(skret / kat, 1.0)).normalized()


func _ustaw() -> void:
	global_basis = Basis.looking_at(_kierunek, Vector3.UP if absf(_kierunek.y) < 0.98 else Vector3.RIGHT)


func _sprawdz_zderzenia(skad: Vector3) -> void:
	for wrog in rakiety.wrogowie.lista:
		var punkt := Geometry3D.get_closest_point_to_segment(wrog.global_position, skad, global_position)
		if punkt.distance_to(wrog.global_position) < wrog.promien * 0.75:
			rakiety.wybuchnij(self, punkt)
			return
	for przeszkoda in rakiety.przeszkody:
		if przeszkoda.sprawdz_trafienie(skad, global_position, 1.0):
			rakiety.wybuchnij(self, skad)
			return
	if _wiek > czas_zycia:
		rakiety.wybuchnij(self, global_position)


func miejsce_smugi(punkt: Node3D) -> Vector3:
	return punkt.global_position


func moc_smugi() -> float:
	return smoothstep(ZAPLON, ZAPLON + 0.15, _wiek)
