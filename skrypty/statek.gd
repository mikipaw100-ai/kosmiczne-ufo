class_name Statek
extends CharacterBody3D
## Statek gracza: lot, celowanie, przechyły, miniguny i osłona.
##
## Lot liczy się w fizyce (120 Hz) i jest wygładzany przez interpolację silnika.
## Wszystko, co tylko widać (przechył, odrzut luf, płomienie), liczy się co klatkę.

## Wysyłany przy każdym strzale.
signal strzelono
## Wysyłany w chwili włączenia dopalacza.
signal zryw_dopalacza
## Wysyłany, gdy osłona oberwie. `skad` to kierunek w świecie, z którego przyszedł strzał.
signal trafiony(skad: Vector3, moc: float)
signal zniszczony
signal odrodzony

@export_group("Lot")
## Prędkość zwykła, m/s.
@export var predkosc := 42.0
## Prędkość z dopalaczem, m/s.
@export var predkosc_dopalacza := 95.0
## Jak szybko statek dochodzi do zadanej prędkości (1/s). Więcej = ostrzej.
@export var przyspieszenie := 2.8
## Jak szybko wytraca prędkość po puszczeniu sterów (1/s). Mniej = dłuższy ślizg.
@export var hamowanie := 1.3
## Jak szybko zawraca, gdy sterujesz pod prąd (1/s).
@export var kontra := 4.6
## Kopnięcie w chwili włączenia dopalacza, m/s.
@export var sila_zrywu := 24.0

@export_group("Celowanie")
## Czułość myszy, stopnie na piksel.
@export_range(0.01, 0.5) var czulosc_myszy := 0.11
## Prędkość obrotu prawą gałką, stopnie na sekundę.
@export_range(30.0, 360.0) var czulosc_pada := 165.0
@export var odwroc_y := false
## Jak szybko kadłub dogania celownik. Więcej = sztywniej.
@export var sprezyna_obrotu := 13.0
## 1 = bez przeregulowania, mniej = lekkie „dobicie”.
@export_range(0.3, 1.5) var tlumienie_obrotu := 0.78

@export_group("Miniguny")
## Pociski na sekundę, łącznie z obu działek.
@export var szybkostrzelnosc := 26.0
## Rozrzut, stopnie.
@export var rozrzut := 0.22
## Odległość, w której zbiegają się pociski z obu działek, m.
@export var zbieznosc := 220.0
## Ile każdy strzał popycha statek do tyłu, m/s.
@export var odrzut_statku := 0.22
## Jak daleko od kosmity może być celownik, żeby pociski same poleciały w niego, stopnie.
@export_range(0.0, 10.0) var pomoc_myszy := 2.6
@export_range(0.0, 10.0) var pomoc_pada := 4.5

@export_group("Osłona")
@export var oslona_pelna := 100.0
## Ile sekund bez trafienia, zanim osłona zacznie się ładować.
@export var czekanie_oslony := 3.5
## Ładowanie, punkty na sekundę.
@export var ladowanie_oslony := 20.0
## Promień trafienia, m.
@export var promien := 2.3

const MAX_POCHYLENIE := deg_to_rad(80.0)
const OBROTY_LUF := 30.0  # rad/s
const PROMIEN_LUF := 0.155  # odległość lufy od osi miniguna
const CZAS_ODRODZENIA := 2.6

@export var pociski: Pociski
@export var kamera: Camera3D
@export var wrogowie: Wrogowie

## Kierunek, w który celuje gracz (niezależny od kadłuba, który go dogania).
var cel_obrot := 0.0
var cel_pochylenie := 0.0
var dopalacz := false
## 0..1, jak mocno pracują silniki.
var ciag := 0.0
var strzela := false
## 0..1, rozkręcenie luf.
var rozkrecenie := 0.0
var oslona := 100.0
var zyje := true
## Ile sekund jeszcze nic nie może trafić statku.
var nietykalny := 0.0
## Baza prowadzi statek sama. Stery, broń i trafienia są wtedy wyłączone.
var autopilot := false
## 0..1, jak mocno mają pracować silniki na autopilocie.
var autopilot_ciag := 0.0
## Kosmita, w którego polecą pociski, albo null.
var na_celu: Wrog

var _obrot_v := 0.0
var _pochylenie_v := 0.0
var _obrot := 0.0
var _pochylenie := 0.0
var _galka := Vector2.ZERO
var _przechyl := Vector2.ZERO  # x = pochylenie, y = przechył na bok
var _przechyl_v := Vector2.ZERO
var _ster := Vector3.ZERO
var _do_strzalu := 0.0
var _ktore_dzialko := 0
var _kat_luf := 0.0
var _odrzut := [0.0, 0.0]
var _odrzut_v := [0.0, 0.0]
var _blysk := [0.0, 0.0]
var _czas := 0.0
var _od_trafienia := 100.0
var _do_odrodzenia := 0.0
var _pad := false  # czym ostatnio celował gracz

var _lufy: Array[Node3D] = []
var _lufy_baza: Array[Vector3] = []

@onready var _wizual: Node3D = $Wizual
@onready var _pilot: Node3D = $Wizual/Pilot
@onready var _wyloty: Array[Node3D] = [$Wizual/WylotL, $Wizual/WylotP]
@onready var _plomienie: Array[MeshInstance3D] = [$Wizual/PlomienL, $Wizual/PlomienP]
## Uchwyty na rakiety po bokach kadłuba: lewy i prawy.
@onready var wyrzutnie: Array[Node3D] = [$Wizual/WyrzutniaL, $Wizual/WyrzutniaP]
@onready var _banka: MeshInstance3D = $Wizual/Oslona
@onready var _dzwiek_oslony: AudioStreamPlayer = $DzwiekOslony
@onready var _dzwiek_strzal: AudioStreamPlayer = $DzwiekStrzal
@onready var _dzwiek_silnik: AudioStreamPlayer = $DzwiekSilnik
@onready var _dzwiek_lufy: AudioStreamPlayer = $DzwiekLufy
@onready var _dzwiek_dopalacz: AudioStreamPlayer = $DzwiekDopalacz


func _ready() -> void:
	oslona = oslona_pelna
	var model := $Wizual/Model
	# Model jest obrócony o 180°, więc jego lewa lufa jest tu po prawej.
	for nazwa: String in ["Lufy_P", "Lufy_L"]:
		var lufa: Node3D = model.find_child(nazwa, true, false)
		_lufy.append(lufa)
		_lufy_baza.append(lufa.position)
	# Szkło kopuły nie rzuca cienia na pilota.
	var kopula: MeshInstance3D = model.find_child("Kopula", true, false)
	kopula.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var animacja: AnimationPlayer = _pilot.find_child("AnimationPlayer", true, false)
	animacja.get_animation("siedzi").loop_mode = Animation.LOOP_LINEAR
	animacja.play("siedzi")
	var bron: Node3D = _pilot.find_child("pilot_bron", true, false)
	if bron:
		bron.hide()

	for odtwarzacz: AudioStreamPlayer in [_dzwiek_silnik, _dzwiek_lufy]:
		var probka: AudioStreamWAV = odtwarzacz.stream
		probka.loop_mode = AudioStreamWAV.LOOP_FORWARD
		probka.loop_end = int(probka.get_length() * probka.mix_rate)
		odtwarzacz.volume_db = -60.0
		odtwarzacz.play()


## Układ współrzędnych celownika: -Z to kierunek, w który patrzy gracz.
func baza_celu() -> Basis:
	return Basis(Vector3.UP, cel_obrot) * Basis(Vector3.RIGHT, cel_pochylenie)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not autopilot:
		_pad = false
		_obroc_cel(-event.screen_relative * deg_to_rad(czulosc_myszy))


func _obroc_cel(o: Vector2) -> void:
	cel_obrot += o.x
	cel_pochylenie += -o.y if odwroc_y else o.y
	cel_pochylenie = clampf(cel_pochylenie, -MAX_POCHYLENIE, MAX_POCHYLENIE)


#region Lot (fizyka)
func _physics_process(dt: float) -> void:
	if autopilot:
		_ster = Vector3.ZERO
		dopalacz = autopilot_ciag >= 1.0
		ciag = lerpf(ciag, autopilot_ciag, 1.0 - exp(-9.0 * dt))
	else:
		_steruj(dt)
	_obroc_kadlub(dt)


func _steruj(dt: float) -> void:
	_ster = Vector3(
			Input.get_axis("lewo", "prawo"),
			Input.get_axis("dol", "gora"),
			Input.get_axis("przod", "tyl"))
	if not zyje:
		_ster = Vector3.ZERO
	var baza := baza_celu()
	var kierunek := (baza * Vector3(_ster.x, 0.0, _ster.z) + Vector3.UP * _ster.y).limit_length(1.0)

	dopalacz = zyje and Input.is_action_pressed("dopalacz")
	if dopalacz and kierunek.length() < 0.1:
		kierunek = -baza.z  # sam dopalacz = pełny ogień do przodu
	if zyje and Input.is_action_just_pressed("dopalacz"):
		velocity += kierunek.normalized() * sila_zrywu
		zryw()

	var docelowa := kierunek * (predkosc_dopalacza if dopalacz else predkosc)
	var reakcja := przyspieszenie
	if kierunek.length() < 0.05:
		reakcja = hamowanie
	elif velocity.dot(docelowa) < 0.0:
		reakcja = kontra
	velocity = velocity.lerp(docelowa, 1.0 - exp(-reakcja * dt))
	move_and_slide()
	ciag = lerpf(ciag, kierunek.length() * (1.0 if dopalacz else 0.55), 1.0 - exp(-9.0 * dt))


## Dźwięk, wstrząs i wibracja w chwili włączenia dopalacza.
func zryw() -> void:
	zryw_dopalacza.emit()
	_dzwiek_dopalacz.pitch_scale = randf_range(0.95, 1.05)
	_dzwiek_dopalacz.play()
	_wibruj(0.6, 0.9, 0.28)


## Kadłub goni celownik jak na sprężynie.
func _obroc_kadlub(dt: float) -> void:
	_obrot_v += (sprezyna_obrotu * sprezyna_obrotu * (cel_obrot - _obrot)
			- 2.0 * tlumienie_obrotu * sprezyna_obrotu * _obrot_v) * dt
	_pochylenie_v += (sprezyna_obrotu * sprezyna_obrotu * (cel_pochylenie - _pochylenie)
			- 2.0 * tlumienie_obrotu * sprezyna_obrotu * _pochylenie_v) * dt
	_obrot += _obrot_v * dt
	_pochylenie += _pochylenie_v * dt
	basis = Basis(Vector3.UP, _obrot) * Basis(Vector3.RIGHT, _pochylenie)
#endregion


#region Wygląd, broń i dźwięk (co klatkę)
func _process(dt: float) -> void:
	_czas += dt
	_celuj_padem(dt)
	_dbaj_o_oslone(dt)
	_przechylaj(minf(dt, 0.05))
	_obsluz_bron(dt)
	_animuj_silniki(dt)


func _celuj_padem(dt: float) -> void:
	if autopilot:
		_galka = Vector2.ZERO
		return
	var surowa := Input.get_vector("celuj_lewo", "celuj_prawo", "celuj_dol", "celuj_gora")
	# Krzywa: precyzja przy lekkim wychyleniu, pełna prędkość na końcu gałki.
	var chce := surowa.normalized() * pow(surowa.length(), 1.9)
	_galka = _galka.lerp(chce, 1.0 - exp(-18.0 * dt))
	if _galka.length() > 0.0005:
		_pad = true
		_obroc_cel(Vector2(-_galka.x, _galka.y) * deg_to_rad(czulosc_pada) * dt)


func _przechylaj(dt: float) -> void:
	# UFO kładzie się w stronę ruchu i skrętu, a potem miękko się dobija.
	var lokalna := global_basis.inverse() * velocity / predkosc
	var cel := Vector2(
			clampf(lokalna.z * 0.10 + _ster.z * 0.10 - _pochylenie_v * 0.05, -0.32, 0.32),
			clampf(-lokalna.x * 0.26 - _ster.x * 0.14 + _obrot_v * 0.16, -0.75, 0.75))
	var kroki := 1 + int(dt * 120.0)
	var h := dt / kroki
	for i in kroki:
		_przechyl_v += ((cel - _przechyl) * 81.0 - _przechyl_v * 2.0 * 0.42 * 9.0) * h
		_przechyl += _przechyl_v * h

	var spokoj := 1.0 - clampf(velocity.length() / predkosc, 0.0, 1.0)
	_wizual.position = Vector3(0.0, sin(_czas * 1.7) * 0.09 * (0.3 + spokoj), 0.0)
	_wizual.rotation = Vector3(
			_przechyl.x + sin(_czas * 1.1) * 0.012,
			0.0,
			_przechyl.y + sin(_czas * 0.9 + 1.0) * 0.016)
	# Pilot buja się z opóźnieniem względem statku.
	_pilot.rotation = Vector3(-_przechyl_v.x * 0.035, PI, -_przechyl_v.y * 0.045)


func _obsluz_bron(dt: float) -> void:
	strzela = zyje and not autopilot and Input.is_action_pressed("strzal")
	na_celu = null
	if wrogowie and zyje and not autopilot:
		na_celu = wrogowie.na_celowniku(kamera.global_position, -baza_celu().z, pociski.predkosc,
				deg_to_rad(pomoc_pada if _pad else pomoc_myszy))
	rozkrecenie = move_toward(rozkrecenie, 1.0 if strzela else 0.0, dt * (9.0 if strzela else 1.3))
	_kat_luf = fmod(_kat_luf + OBROTY_LUF * rozkrecenie * dt, TAU)

	for i in 2:
		_odrzut_v[i] += (-_odrzut[i] * 900.0 - _odrzut_v[i] * 38.0) * minf(dt, 0.02)
		_odrzut[i] = clampf(_odrzut[i] + _odrzut_v[i] * minf(dt, 0.02), -0.03, 0.2)
		_lufy[i].position = _lufy_baza[i] - Vector3(0.0, 0.0, _odrzut[i])
		_lufy[i].rotation.z = _kat_luf if i == 0 else -_kat_luf

	if strzela and rozkrecenie > 0.55:
		_do_strzalu -= dt
		while _do_strzalu <= 0.0:
			_strzel(-_do_strzalu)
			_do_strzalu += 1.0 / szybkostrzelnosc
	else:
		_do_strzalu = maxf(_do_strzalu - dt, 0.0)

	for i in 2:
		_blysk[i] = maxf(_blysk[i] - dt / 0.055, 0.0)
		_wyloty[i].get_node("Blysk").visible = _blysk[i] > 0.0
		_wyloty[i].get_node("Swiatlo").light_energy = _blysk[i] * 5.0

	_dzwiek_lufy.volume_db = linear_to_db(maxf(rozkrecenie * 0.16, 0.0005))
	_dzwiek_lufy.pitch_scale = 0.35 + rozkrecenie * 0.75


## Jeden pocisk. `spoznienie` to czas, o który strzał minął początek klatki (s).
func _strzel(spoznienie: float) -> void:
	var i := _ktore_dzialko
	_ktore_dzialko = 1 - i
	var kat := randf() * TAU
	var wizual := get_global_transform_interpolated() * _wizual.transform
	var wylot := wizual * (_wyloty[i].position + Vector3(cos(kat), sin(kat), 0.0) * PROMIEN_LUF)

	var baza := baza_celu()
	var punkt := kamera.global_position - baza.z * zbieznosc
	var kierunek := (punkt - wylot).normalized()
	if is_instance_valid(na_celu):
		# Pociski lecą tam, gdzie kosmita będzie, a nie tam, gdzie jest.
		var gdzie := na_celu.global_position
		var szybkosc := pociski.predkosc + maxf(velocity.dot(kierunek), 0.0)
		var czas := Wrogowie.czas_spotkania(wylot, gdzie, na_celu.velocity, szybkosc)
		kierunek = (gdzie + na_celu.velocity * czas - wylot).normalized()
	var r := deg_to_rad(rozrzut)
	kierunek = (kierunek + baza.x * randfn(0.0, r) + baza.y * randfn(0.0, r)).normalized()
	pociski.wystrzel(wylot, kierunek, maxf(velocity.dot(kierunek), 0.0), spoznienie)

	velocity -= kierunek * odrzut_statku
	_odrzut_v[i] += 4.2
	_przechyl_v += Vector2(0.05, 0.10 if i == 0 else -0.10)
	_blysk[i] = 1.0
	var blysk: Node3D = _wyloty[i].get_node("Blysk")
	blysk.rotation.z = randf() * TAU
	blysk.scale = Vector3.ONE * randf_range(0.75, 1.25)
	_dzwiek_strzal.pitch_scale = randf_range(0.93, 1.08)
	_dzwiek_strzal.play()
	_wibruj(0.28, 0.12, 0.06)
	strzelono.emit()


## Kopnięcie po odpaleniu rakiety z lewej (0) albo prawej (1) strony.
func odrzut_rakiety(strona: int) -> void:
	velocity += global_basis.z * 3.0
	_przechyl_v += Vector2(0.35, -0.9 if strona == 0 else 0.9)
	_wibruj(0.7, 0.6, 0.18)


func _animuj_silniki(dt: float) -> void:
	for plomien in _plomienie:
		var dlugosc := 0.25 + ciag * (3.4 if dopalacz else 1.9)
		dlugosc *= 1.0 + sin(_czas * 47.0 + plomien.position.x * 9.0) * 0.05
		plomien.scale.y = lerpf(plomien.scale.y, dlugosc, 1.0 - exp(-14.0 * dt))
		plomien.scale.x = 0.85 + ciag * 0.25
		plomien.scale.z = plomien.scale.x
	var szybkosc := velocity.length() / predkosc_dopalacza
	_dzwiek_silnik.volume_db = linear_to_db(0.10 + ciag * 0.26 + szybkosc * 0.10)
	_dzwiek_silnik.pitch_scale = 0.75 + ciag * 0.55 + szybkosc * 0.45


## Zanikanie wstęgi za silnikami.
func moc_smugi() -> float:
	return clampf(velocity.length() / predkosc, 0.0, 1.0) * (1.0 if dopalacz else 0.55) * float(zyje)


func miejsce_smugi(punkt: Node3D) -> Vector3:
	return get_global_transform_interpolated() * _wizual.transform * punkt.position


func _wibruj(slaby: float, mocny: float, czas: float) -> void:
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, slaby, mocny, czas)
#endregion


#region Osłona
## Wołane przez pociski kosmitów. Odcinek od-do to droga pocisku w tej klatce.
func sprawdz_trafienie(od: Vector3, do: Vector3, moc: float) -> bool:
	if not zyje or autopilot:
		return false
	var srodek := get_global_transform_interpolated().origin
	var punkt := Geometry3D.get_closest_point_to_segment(srodek, od, do)
	if punkt.distance_squared_to(srodek) > promien * promien:
		return false
	oberwij(od - do, moc)
	return true


func oberwij(skad: Vector3, moc: float) -> void:
	var material: ShaderMaterial = _banka.material_override
	material.set_shader_parameter("skad", _wizual.global_basis.inverse() * skad.normalized())
	material.set_shader_parameter("cala", 1.0 if nietykalny > 0.0 else 0.0)
	_dzwiek_oslony.pitch_scale = randf_range(0.92, 1.1) * (0.8 if moc > 12.0 else 1.0)
	_dzwiek_oslony.play()
	if nietykalny > 0.0:
		return
	_od_trafienia = 0.0
	oslona -= moc
	_przechyl_v += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * (0.8 + moc * 0.08)
	_wibruj(0.5, 0.8, 0.16)
	trafiony.emit(skad.normalized(), moc)
	if oslona <= 0.0:
		_rozbij()


## Pokazuje na chwilę całą bańkę osłony, na przykład po montażu ulepszenia.
func pokaz_oslone() -> void:
	_banka.material_override.set_shader_parameter("cala", 1.0)
	_od_trafienia = 0.0


func _rozbij() -> void:
	oslona = 0.0
	zyje = false
	_do_odrodzenia = CZAS_ODRODZENIA
	_wizual.hide()
	_wibruj(1.0, 1.0, 0.6)
	zniszczony.emit()


func _odrodz() -> void:
	zyje = true
	oslona = oslona_pelna
	nietykalny = 3.0
	velocity = Vector3.ZERO
	_wizual.show()
	odrodzony.emit()


func _dbaj_o_oslone(dt: float) -> void:
	if not zyje:
		_do_odrodzenia -= dt
		if _do_odrodzenia <= 0.0:
			_odrodz()
		return
	_od_trafienia += dt
	nietykalny = maxf(nietykalny - dt, 0.0)
	if _od_trafienia > czekanie_oslony:
		oslona = minf(oslona + ladowanie_oslony * dt, oslona_pelna)
	var blask := exp(-_od_trafienia * 5.0)
	if nietykalny > 0.0:
		blask = (0.55 + 0.35 * sin(_czas * 14.0)) * smoothstep(0.0, 0.4, nietykalny)
		_banka.material_override.set_shader_parameter("cala", 1.0)
	_banka.visible = blask > 0.01
	_banka.material_override.set_shader_parameter("moc", blask)
#endregion
