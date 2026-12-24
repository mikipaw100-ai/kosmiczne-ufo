class_name Wrog
extends Node3D
## Kosmita w swoim pojeździe (skuter, ślizgacz, osa, płaszczka, żuk): krąży przed graczem, robi naloty i strzela seriami.
##
## Lata względem gracza, więc nie zostaje w tyle, gdy statek przyspiesza.
## Celuje z lekkim błędem, żeby dało się uciec w bok.

@export_group("Lot")
## Prędkość względem gracza, m/s.
@export var predkosc := 36.0
## Jak ostro zmienia kierunek (1/s).
@export var zwrotnosc := 2.6
## Najbliższa i najdalsza odległość od gracza podczas krążenia, m.
@export var dystans := Vector2(21.0, 38.0)
## Szansa, że zamiast krążyć przeleci tuż obok gracza.
@export_range(0.0, 1.0) var szansa_nalotu := 0.45

@export_group("Walka")
## Ile pocisków gracza wytrzymuje.
@export var zycie := 12.0
## Ile kryształów z niego wypada.
@export var krysztaly := 3
## Promień trafienia, m. Trochę większy od modelu, żeby trafiało się przyjemnie.
@export var promien := 3.2
## Wyloty działek względem modelu (przed powiększeniem).
@export var wyloty: Array[Vector3] = []
## Wylot plazmy. Zostaw pusty, jeśli pojazd jej nie ma.
@export var wyloty_plazmy: Array[Vector3] = []
@export var seria := 3
## Jak często zamiast z działek strzela plazmą i ile kul wypuszcza naraz.
@export_range(0.0, 1.0) var szansa_plazmy := 0.6
@export var seria_plazmy := 2
@export var odstep := 0.13
## Najkrótsza i najdłuższa przerwa między seriami, s.
@export var przerwa := Vector2(2.0, 3.4)
## Jak długo świeci przed strzałem, żeby gracz zdążył zareagować, s.
@export var ladowanie := 0.4
## Rozrzut, stopnie.
@export var rozrzut := 2.0

@export_group("Wygląd")
@export var skala := 2.0
@export var animacja := "leci"
@export var rozmiar_wybuchu := 5.0

const MATERIAL := preload("res://shadery/wrog.gdshader")
const LIMONKA := Color(0.5, 1.0, 0.12)

static var _materialy := {}

var wrogowie: Wrogowie
var velocity := Vector3.ZERO
## Czy właśnie celuje albo strzela (zajmuje miejsce w kolejce do ataku).
var strzela := false
var zycie_pelne := 1.0

var _kierunek := Vector3.FORWARD  # miejsce wokół gracza, w którym chce być
var _odleglosc := 50.0
var _do_zmiany := 0.0
var _nalot := false
var _czeka := false  # gracz jest w bazie
var _cel_nalotu := Vector3.ZERO
var _czas := randf() * 100.0
var _przechyl := 0.0
var _beczka := 0.0
var _do_strzalu := randf_range(1.5, 3.0)
var _laduje := 0.0
var _zostalo := 0
var _plazma := false
var _ktory_wylot := 0
var _blask := 0.0
var _wejscie := 0.0
var _siatki: Array[MeshInstance3D] = []

@onready var _wizual: Node3D = $Wizual
@onready var _ladunek: MeshInstance3D = $Wizual/Ladunek
@onready var _dzwiek: AudioStreamPlayer3D = $Dzwiek
@onready var _dzwiek_ladowania: AudioStreamPlayer3D = $DzwiekLadowania


func _ready() -> void:
	zycie_pelne = zycie
	for siatka: MeshInstance3D in _wizual.find_children("*", "MeshInstance3D", true, false):
		for i in siatka.mesh.get_surface_count():
			var stary := siatka.mesh.surface_get_material(i)
			if stary and stary.resource_name in ["wrog", "skora", "oko"]:
				siatka.set_surface_override_material(i, _material(stary.resource_name))
				if siatka not in _siatki:
					_siatki.append(siatka)
	for odtwarzacz: AnimationPlayer in _wizual.find_children("AnimationPlayer", "", true, false):
		odtwarzacz.get_animation(animacja).loop_mode = Animation.LOOP_LINEAR
		odtwarzacz.play(animacja, -1.0, randf_range(0.9, 1.15))
		odtwarzacz.seek(randf() * 1.5)
	_ladunek.hide()
	wejdz()


## Zaczyna wejście: pojazd wyskakuje z punktu jak z nadświetlnej.
func wejdz() -> void:
	_wejscie = 0.0
	_nalot = false
	_do_zmiany = 0.0
	_wizual.scale = Vector3.ONE * 0.01


static func _material(nazwa: String) -> ShaderMaterial:
	if not _materialy.has(nazwa):
		var material := ShaderMaterial.new()
		material.shader = MATERIAL
		match nazwa:
			"skora":
				material.set_shader_parameter("swiecenie", Color(0.35, 0.80, 0.86))
				material.set_shader_parameter("moc_swiecenia", 0.30)
				material.set_shader_parameter("obwodka", Color(0.55, 1.0, 0.95))
			"oko":
				material.set_shader_parameter("chropowatosc", 0.25)
				material.set_shader_parameter("moc_obwodki", 0.0)
		_materialy[nazwa] = material
	return _materialy[nazwa]


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_czas += dt
	_wejscie = minf(_wejscie + dt / 0.55, 1.0)
	_lec(dt)
	_obroc(dt)
	_walcz(dt)
	if _blask > 0.0:
		_blask = maxf(_blask - dt / 0.12, 0.0)
		for siatka in _siatki:
			siatka.set_instance_shader_parameter("blask", _blask)


#region Lot
func _lec(dt: float) -> void:
	var gracz := wrogowie.pozycja_gracza()
	var ruch_gracza := wrogowie.statek.velocity
	_do_zmiany -= dt
	var w_bazie := wrogowie.statek.autopilot
	if _do_zmiany <= 0.0 or w_bazie != _czeka:
		_czeka = w_bazie
		_wybierz_manewr(gracz)

	var cel := gracz + _kierunek * _odleglosc
	var granica := predkosc
	if _nalot:
		_cel_nalotu += ruch_gracza * dt
		cel = _cel_nalotu
		granica = predkosc * 1.55
	else:
		# Falowanie, żeby nigdy nie wisiał nieruchomo.
		var bok := _kierunek.cross(Vector3.UP).normalized()
		cel += bok * sin(_czas * 1.3) * 6.0 + Vector3.UP * sin(_czas * 1.9 + 1.0) * 3.5

	var droga := cel - global_position
	if droga.length() > Wrogowie.ZA_DALEKO:
		wrogowie.ustaw_na_wejsciu(self)
		return
	# Z daleka goni szybciej, żeby walka nie zostawała w tyle.
	granica *= clampf(droga.length() / 70.0, 1.0, 4.0)
	var docelowa := ruch_gracza * 0.92 + (droga * 1.5).limit_length(granica) + _omijaj(gracz)
	velocity = velocity.lerp(docelowa, 1.0 - exp(-zwrotnosc * dt))
	global_position += velocity * dt
	global_position = wrogowie.baza.wypchnij(global_position, promien + 2.0)
	# Nigdy nie przenika przez statek gracza, tylko ślizga się po jego osłonie.
	var od_gracza := global_position - gracz
	var najblizej := promien + wrogowie.statek.promien
	if od_gracza.length() < najblizej:
		global_position = gracz + (od_gracza.normalized() if od_gracza.length() > 0.1 else Vector3.UP) * najblizej
	if _nalot and droga.length() < 18.0:
		_do_zmiany = 0.0


func _wybierz_manewr(gracz: Vector3) -> void:
	if wrogowie.statek.autopilot:
		# Gracz siedzi w bazie: krąży dookoła niej i czeka, aż wyleci.
		_nalot = false
		_do_zmiany = randf_range(1.5, 3.0)
		_kierunek = Vector3(randf_range(-1.0, 1.0), randf_range(-0.15, 0.5), randf_range(-1.0, 1.0)).normalized()
		_odleglosc = randf_range(85.0, 115.0)
		return
	var od_gracza := global_position - gracz
	if not _nalot and randf() < szansa_nalotu and wrogowie.statek.zyje and od_gracza.length() < 110.0:
		# Nalot: prosto na gracza, ale bokiem albo górą, i dalej za jego plecy.
		_nalot = true
		_do_zmiany = 4.0
		var na_wprost := -od_gracza.normalized()
		var bok := na_wprost.cross(Vector3.UP).normalized().rotated(na_wprost, randf() * TAU)
		_cel_nalotu = gracz + na_wprost * 42.0 + bok * randf_range(12.0, 16.0)
		if randf() < 0.5:
			_beczka = TAU * signf(randf() - 0.5)
	else:
		_nalot = false
		_do_zmiany = randf_range(2.4, 4.6)
		_kierunek = wrogowie.kierunek_przed_graczem()
		_odleglosc = randf_range(dystans.x, dystans.y)


## Nie wpada na gracza ani na innych kosmitów.
func _omijaj(gracz: Vector3) -> Vector3:
	var suma := Vector3.ZERO
	for inny in wrogowie.lista:
		if inny != self:
			suma += _odepchnij(inny.global_position, promien + inny.promien + 5.0)
	# Zwykłe skały widać z daleka, więc je omija. Przed meteorytem nie zdąży.
	for skala in wrogowie.asteroidy.lista:
		if not skala.ognista and skala.cel != self:
			suma += _odepchnij(skala.global_position, promien + skala.promien + 7.0)
	return suma + _odepchnij(gracz, promien + 9.0) * 1.6


func _odepchnij(od: Vector3, zasieg: float) -> Vector3:
	var roznica := global_position - od
	var odleglosc := roznica.length()
	if odleglosc > zasieg or odleglosc < 0.01:
		return Vector3.ZERO
	return roznica / odleglosc * (1.0 - odleglosc / zasieg) * 45.0


func _obroc(dt: float) -> void:
	var do_gracza := (wrogowie.pozycja_gracza() - global_position).normalized()
	var wzgledna := (velocity - wrogowie.statek.velocity * 0.92) / predkosc
	# Leci dziobem do przodu, a przy strzale odwraca się do gracza.
	var przod := wzgledna * (0.25 if strzela else 1.0) + do_gracza * (1.6 if strzela else 0.45)
	if przod.length() < 0.05:
		przod = do_gracza
	przod = przod.normalized()
	if absf(przod.y) > 0.95:
		przod = Vector3(przod.x, signf(przod.y) * 0.95, przod.z + 0.05).normalized()
	var cel := Quaternion(Basis.looking_at(przod))
	var teraz := Quaternion(global_basis.orthonormalized())
	var nowy := teraz.slerp(cel, 1.0 - exp(-6.5 * dt))
	global_basis = Basis(nowy)

	var skret := (global_basis.inverse() * wzgledna).x
	_przechyl = lerpf(_przechyl, clampf(-skret * 0.9, -0.95, 0.95), 1.0 - exp(-5.0 * dt))
	_beczka = move_toward(_beczka, 0.0, dt * TAU / 0.75)
	var wjazd := ease(_wejscie, 0.3)
	_wizual.basis = Basis(Vector3.BACK, _przechyl + _beczka).scaled_local(
			Vector3(wjazd, wjazd, wjazd * (1.0 + (1.0 - _wejscie) * 4.0)) * skala)
#endregion


#region Strzelanie
func _walcz(dt: float) -> void:
	_do_strzalu -= dt
	if not strzela:
		if _do_strzalu <= 0.0 and wrogowie.wolno_strzelac(self):
			_zacznij_atak()
		return
	if not wrogowie.statek.zyje or wrogowie.statek.autopilot:
		_skoncz_atak()
		return

	if _laduje > 0.0:
		_laduje -= dt
		var ile := 1.0 - maxf(_laduje, 0.0) / _czas_ladowania()
		_ladunek.position = _wylot()
		_ladunek.scale = Vector3.ONE * (0.3 + ile * (1.5 if _plazma else 0.75)) * (1.0 + sin(_czas * 60.0) * 0.12)
		return
	if _do_strzalu <= 0.0:
		_strzel()
		_zostalo -= 1
		_do_strzalu = odstep * (3.2 if _plazma else 1.0)
		if _zostalo <= 0:
			_skoncz_atak()


func _zacznij_atak() -> void:
	strzela = true
	_plazma = not wyloty_plazmy.is_empty() and randf() < szansa_plazmy
	_zostalo = seria_plazmy if _plazma else seria
	_laduje = _czas_ladowania()
	_ladunek.show()
	if _plazma:
		_dzwiek_ladowania.play()


func _skoncz_atak() -> void:
	strzela = false
	_ladunek.hide()
	_do_strzalu = randf_range(przerwa.x, przerwa.y)


func _czas_ladowania() -> float:
	return ladowanie * (2.0 if _plazma else 1.0)


func _wylot() -> Vector3:
	var lista := wyloty_plazmy if _plazma else wyloty
	return lista[_ktory_wylot % lista.size()]


func _strzel() -> void:
	_ladunek.hide()
	var skad := _wizual.global_transform * _wylot()
	_ktory_wylot += 1
	var pociski := wrogowie.plazmy if _plazma else wrogowie.zadla
	var kierunek := (wrogowie.pozycja_gracza() - skad).normalized()
	var r := deg_to_rad(rozrzut)
	kierunek = (kierunek + global_basis.x * randfn(0.0, r) + global_basis.y * randfn(0.0, r)).normalized()
	# Pocisk przejmuje tylko część prędkości gracza, więc ruch w bok pomaga uciec, a stanie w miejscu nie.
	pociski.wypusc(skad, kierunek * pociski.predkosc + wrogowie.statek.velocity * randf_range(0.45, 1.0))
	wrogowie.iskry.blysnij(skad, 3.2 if _plazma else 1.9, LIMONKA, velocity)
	_dzwiek.stream = wrogowie.dzwiek_plazmy if _plazma else wrogowie.dzwiek_zadla
	_dzwiek.pitch_scale = randf_range(0.9, 1.12)
	_dzwiek.play()
#endregion


## Zwraca prawdę, jeśli to trafienie go zestrzeliło.
func oberwij(moc: float) -> bool:
	if zycie <= 0.0:
		return false
	zycie -= moc
	_blask = 1.0
	if zycie <= 0.0:
		_wyrzuc_kosmitow()
		wrogowie.zestrzel(self)
		return true
	# Pod ostrzałem skuter ucieka beczką w bok.
	if not strzela and not _nalot and _beczka == 0.0 and randf() < 0.12:
		_beczka = TAU * signf(randf() - 0.5)
		_do_zmiany = 0.0
	return false


## Kosmici wylatują z rozbitego pojazdu i machają na pożegnanie.
func _wyrzuc_kosmitow() -> void:
	for kosmita: Node3D in _wizual.get_children():
		if not kosmita.name.begins_with("Kosmita"):
			continue
		var gdzie := kosmita.global_transform
		var rozbitek := Rozbitek.new()
		wrogowie.add_child(rozbitek)
		rozbitek.global_transform = gdzie.orthonormalized()
		_wizual.remove_child(kosmita)
		rozbitek.przejmij(kosmita, skala, velocity)


func miejsce_smugi(punkt: Node3D) -> Vector3:
	return punkt.global_position


func moc_smugi() -> float:
	return 0.9 * _wejscie
