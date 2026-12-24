class_name Baza
extends Node3D
## Statek-baza: zawsze lata w pobliżu gracza. Kto wleci do hangaru, ten ląduje i widzi sklep.
## Można tam wlecieć także w czasie walki, bo kosmici czekają wtedy na zewnątrz.
##
## Dziób z wjazdem to +Z. Miejsca w hangarze są podane względem bazy, w metrach.

signal wyladowal

enum Stan { LATA, ZNIKA, PRZYLATUJE, WLATUJE, SKLEP, WYLATUJE }

## Wjazd: stąd dalej statek prowadzi baza.
const WJAZD := AABB(Vector3(-9.8, -4.4, -10.0), Vector3(19.6, 10.0, 67.0))
const LADOWISKO := Vector3(0.0, -2.65, -0.8)
const BRAMA := Vector3(0.0, 1.2, 47.0)
const WYLOT := Vector3(0.0, 1.2, 74.0)
const CZAS_PRZYLOTU := 0.9
const CZAS_ZNIKANIA := 0.7
const CZAS_OBROTU := 1.1
## Kadłub w przybliżeniu: połowy osi elipsoidy.
const KADLUB := Vector3(38.0, 20.0, 60.0)

@export var statek: Statek
@export var kamera: Camera3D
@export var iskry: Iskry
@export var sklep: Sklep

@export_group("Lot obok gracza")
## Tak daleko od gracza baza chce być, m.
@export var dystans := 185.0
## Bliżej niż tyle od wjazdu baza staje i czeka, m.
@export var stoi_blizej := 95.0
@export var predkosc := 34.0
## Stopnie na sekundę.
@export var szybkosc_obrotu := 16.0
## Dalej niż tyle od gracza baza dogania go skokiem, m.
@export var skok_dalej_niz := 430.0

@export_group("Wylot")
## Prędkość statku po wylocie z hangaru, m/s.
@export var predkosc_wylotu := 72.0

@export_group("Kamera w hangarze")
@export var oko := Vector3(8.2, 1.9, 12.4)
@export var patrzy_na := Vector3(-0.6, -3.9, -1.2)
@export var kat_widzenia := 58.0

var stan := Stan.LATA

var _czas := 0.0  # od początku obecnego stanu, liczony co klatkę
var _lot := 0.0  # to samo, ale liczone w fizyce, żeby statek leciał gładko
var _zegar := 0.0
var _ruch := Vector3.ZERO
var _skret := 0.0
var _od_skoku := 0.0
var _tor: Array[Vector3] = []  # cztery punkty krzywej lotu na autopilocie
var _czas_toru := 1.0
var _tempo := Vector2.ZERO  # prędkość na początku i na końcu toru, w długościach toru
var _obrot_od := 0.0
var _widok := 0.0
var _praca := 0.0  # ramiona robotów pracują przy statku
var _do_iskry := 0.0
var _ksztalty: Array[CollisionShape3D] = []
var _ramiona: Array[Node3D] = []
var _anteny: Array[Node3D] = []

@onready var _model: Node3D = $Model
@onready var _swiatla: Node3D = $Swiatla
@onready var _kadlub: AnimatableBody3D = $Kadlub
@onready var _dzwiek_skoku: AudioStreamPlayer = $DzwiekSkoku
@onready var _dzwiek_ladowania: AudioStreamPlayer = $DzwiekLadowania
@onready var _dzwiek_kupna: AudioStreamPlayer = $DzwiekKupna
@onready var _stuk: AudioStreamPlayer = $Stuk


func _ready() -> void:
	for nazwa: String in ["ramie_L", "ramie_P"]:
		var ramie := _czesc(nazwa)
		var lampka := _czesc("turkus_" + nazwa)
		lampka.reparent(ramie)
		_ramiona.append(ramie)
	_anteny = [_czesc("antena"), _czesc("turkus_antena")]
	for czesc: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var nazwa := String(czesc.name).trim_prefix("baza_")
		# Cień rzuca tylko poszycie. Dwustronny, żeby słońce nie świeciło do hangaru przez dach.
		czesc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nazwa in ["kadlub", "hangar", "plyty", "dziob_plyty", "rampa"]:
			czesc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		if nazwa in ["kadlub", "pas", "hangar", "rampa"]:
			_dodaj_zderzenia(czesc)
	for ksztalt: CollisionShape3D in _kadlub.get_children():
		_ksztalty.append(ksztalt)
	_ustaw_zderzenia(false)
	sklep.odlot.connect(_wylec)
	sklep.kupiono.connect(_po_kupnie)
	# Wnętrze widać tylko z bliska, więc z daleka się go nie rysuje.
	for nazwa: String in ["podloga", "hangar_zebra", "ladowisko", "ramie_L", "ramie_P", "warsztat", "towar", "sklep", "ladunek"]:
		(_czesc(nazwa) as MeshInstance3D).visibility_range_end = 330.0
	# Na starcie wisi z lewej strony przed graczem.
	var przod := -(Basis(Vector3.UP, statek.rotation.y + deg_to_rad(27.0))).z
	_postaw(statek.position + przod * dystans - Vector3.UP * BRAMA.y, -przod)


func _czesc(nazwa: String) -> Node3D:
	return _model.find_child("baza_" + nazwa, true, false)


func _dodaj_zderzenia(czesc: MeshInstance3D) -> void:
	var ksztalt := CollisionShape3D.new()
	var siatka := ConcavePolygonShape3D.new()
	siatka.backface_collision = true
	siatka.set_faces(czesc.mesh.get_faces())
	ksztalt.shape = siatka
	_kadlub.add_child(ksztalt)


func _ustaw_zderzenia(tak: bool) -> void:
	for ksztalt in _ksztalty:
		ksztalt.disabled = not tak


func _zmien(nowy: Stan) -> void:
	stan = nowy
	_czas = 0.0
	_lot = 0.0


#region Lot obok gracza
## Baza trzyma się w pobliżu, odwraca wjazd do gracza, a z bliska staje, żeby łatwo było wlecieć.
func _lec(dt: float) -> void:
	var droga := statek.global_position - global_position
	var daleko := droga.length()
	var do_wjazdu := statek.global_position.distance_to(to_global(BRAMA))

	var plasko := Vector2(droga.x, droga.z)
	var skret := 0.0
	if plasko.length() > 40.0 and do_wjazdu > 55.0:
		var roznica := wrapf(atan2(droga.x, droga.z) - rotation.y, -PI, PI)
		skret = clampf(roznica * 0.6, -1.0, 1.0) * deg_to_rad(szybkosc_obrotu)
	_skret = lerpf(_skret, skret, 1.0 - exp(-1.5 * dt))
	rotate_y(_skret * dt)

	var chce := Vector3.ZERO
	if do_wjazdu > stoi_blizej:
		var gonitwa := clampf((daleko - dystans) / 120.0, 0.0, 1.0) * predkosc
		chce = Vector3(droga.x, 0.0, droga.z).normalized() * gonitwa
		chce += global_basis.x * sin(_zegar * 0.21) * 4.0
		chce.y = clampf((droga.y - BRAMA.y) * 0.25, -9.0, 9.0)
	_ruch = _ruch.lerp(chce, 1.0 - exp(-1.3 * dt))
	global_position += _ruch * dt

	# Gracz odleciał za daleko: baza dogania go skokiem, gdy skończy się dopalacz.
	_od_skoku += dt
	if daleko > skok_dalej_niz and not statek.dopalacz and statek.zyje and _od_skoku > 4.0:
		_ustaw_zderzenia(false)
		_zmien(Stan.ZNIKA)


## Miejsce niedaleko gracza, trochę z boku, żeby nie wskoczyć w sam środek walki.
func _wyskocz() -> void:
	var bok := statek.cel_obrot + deg_to_rad(randf_range(24.0, 38.0)) * (1.0 if randf() < 0.5 else -1.0)
	var przod := Vector3(-sin(bok), 0.0, -cos(bok))
	_postaw(statek.global_position + statek.velocity * 1.5 + przod * dystans - Vector3.UP * BRAMA.y, -przod)
	_dzwiek_skoku.play()
	_zmien(Stan.PRZYLATUJE)


func _postaw(gdzie: Vector3, dziob: Vector3) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, atan2(dziob.x, dziob.z)), gdzie)
	_ruch = Vector3.ZERO
	_skret = 0.0
	_od_skoku = 0.0


func _animuj_skok() -> void:
	var e := pow(1.0 - clampf(_czas / CZAS_PRZYLOTU, 0.0, 1.0), 4.0)  # wpada z daleka i ostro hamuje
	if stan == Stan.ZNIKA:
		e = pow(clampf(_czas / CZAS_ZNIKANIA, 0.0, 1.0), 3.0)
	_model.position = Vector3(0.0, 0.0, -1500.0 * e)
	_model.scale = Vector3(1.0 - 0.9 * e, 1.0 - 0.9 * e, 1.0 + 6.0 * e)
	_swiatla.position = _model.position


func _skoncz_skok() -> void:
	_model.transform = Transform3D.IDENTITY
	_swiatla.position = Vector3.ZERO
	_zmien(Stan.LATA)
#endregion


#region Autopilot
func _physics_process(dt: float) -> void:
	_lot += dt
	match stan:
		Stan.LATA:
			var u := to_local(statek.global_position)
			if statek.zyje and WJAZD.has_point(u):
				_wlec(u)
			elif _ksztalty[0].disabled and not przy_kadlubie(statek.global_position, 3.0):
				_ustaw_zderzenia(true)
		Stan.WLATUJE:
			_prowadz(dt, global_rotation.y)
			if _lot >= _czas_toru:
				_wyladuj()
		Stan.SKLEP:
			statek.velocity = Vector3.ZERO
		Stan.WYLATUJE:
			_prowadz_wylot(dt)


func _wlec(skad: Vector3) -> void:
	statek.autopilot = true
	_ruch = Vector3.ZERO
	_skret = 0.0
	var v := global_basis.inverse() * statek.velocity
	_tor = [skad, Vector3(skad.x * 0.3, lerpf(skad.y, 1.0, 0.7), skad.z - 15.0),
			LADOWISKO + Vector3(0.0, 3.4, 13.0), LADOWISKO]
	var dlugosc := skad.distance_to(LADOWISKO)
	var szybkosc := maxf(-v.z, 12.0)
	_czas_toru = clampf(2.3 * dlugosc / szybkosc, 1.7, 3.0)
	_tempo = Vector2(minf(szybkosc * _czas_toru / dlugosc, 2.8), 0.0)
	statek.autopilot_ciag = 0.5
	_zmien(Stan.WLATUJE)


## Miejsce na torze i prędkość dla ułamka czasu 0..1.
func _na_torze(ulamek: float) -> Vector3:
	var x := clampf(ulamek, 0.0, 1.0)
	var s := (x * x * x - 2.0 * x * x + x) * _tempo.x + (3.0 * x * x - 2.0 * x * x * x) + (x * x * x - x * x) * _tempo.y
	return _tor[0].bezier_interpolate(_tor[1], _tor[2], _tor[3], s)


func _prowadz(dt: float, obrot: float) -> void:
	_przesun_statek(to_global(_na_torze(_lot / _czas_toru)), dt)
	var ile := 1.0 - exp(-3.6 * dt)
	statek.cel_obrot += wrapf(obrot - statek.cel_obrot, -PI, PI) * ile
	statek.cel_pochylenie = lerpf(statek.cel_pochylenie, 0.0, ile)


func _przesun_statek(gdzie: Vector3, dt: float) -> void:
	statek.velocity = (gdzie - statek.global_position) / dt
	statek.global_position = gdzie


func _wyladuj() -> void:
	statek.velocity = Vector3.ZERO
	statek.autopilot_ciag = 0.0
	statek.oslona = statek.oslona_pelna
	_dzwiek_ladowania.play()
	_zmien(Stan.SKLEP)
	sklep.otworz()
	wyladowal.emit()


## Najpierw obrót na lądowisku przodem do wyjazdu, potem rozpęd przez cały hangar.
func _wylec() -> void:
	_obrot_od = statek.cel_obrot
	statek.autopilot_ciag = 0.35
	_tor = [LADOWISKO + Vector3(0.0, 2.2, 0.0), LADOWISKO + Vector3(0.0, 3.4, 22.0), WYLOT - Vector3(0.0, 0.0, 24.0), WYLOT]
	var dlugosc := LADOWISKO.distance_to(WYLOT)
	_tempo = Vector2(0.0, 2.6)
	_czas_toru = _tempo.y * dlugosc / predkosc_wylotu
	_zmien(Stan.WYLATUJE)


func _prowadz_wylot(dt: float) -> void:
	if _lot < CZAS_OBROTU:
		var e := smoothstep(0.0, 1.0, _lot / CZAS_OBROTU)
		statek.cel_obrot = _obrot_od + PI * e
		_przesun_statek(to_global(LADOWISKO + Vector3(0.0, 2.2 * e, 0.0)), dt)
		return
	if statek.autopilot_ciag < 1.0:
		statek.autopilot_ciag = 1.0
		statek.zryw()
	var ulamek := (_lot - CZAS_OBROTU) / _czas_toru
	_przesun_statek(to_global(_na_torze(ulamek)), dt)
	if ulamek >= 1.0:
		statek.velocity = global_basis.z * predkosc_wylotu
		statek.autopilot = false
		statek.nietykalny = 2.0
		_zmien(Stan.LATA)
#endregion


func _process(dt: float) -> void:
	_czas += dt
	_zegar += dt
	match stan:
		Stan.LATA:
			_lec(dt)
		Stan.ZNIKA:
			_animuj_skok()
			if _czas >= CZAS_ZNIKANIA:
				_wyskocz()
				_animuj_skok()
		Stan.PRZYLATUJE:
			_animuj_skok()
			if _czas >= CZAS_PRZYLOTU:
				_skoncz_skok()
	_ustaw_kamere(dt)
	_ozyw(dt)


func _ustaw_kamere(dt: float) -> void:
	var w_hangarze := stan == Stan.SKLEP or (stan == Stan.WLATUJE and _czas > _czas_toru * 0.62)
	_widok = move_toward(_widok, 1.0 if w_hangarze else 0.0, dt / 1.15)
	kamera.ujecie_moc = smoothstep(0.0, 1.0, _widok)
	if _widok > 0.0:
		var skad := oko + Vector3(sin(_zegar * 0.31) * 0.5, sin(_zegar * 0.43) * 0.22, 0.0)
		kamera.ujecie = global_transform * Transform3D(Basis.looking_at(patrzy_na - skad), skad)
		kamera.ujecie_kat = kat_widzenia


## Ramiona robotów, anteny i iskry przy montażu.
func _ozyw(dt: float) -> void:
	_praca = maxf(_praca - dt / 1.5, 0.0)
	for i in _ramiona.size():
		var strona := 1.0 if i == 0 else -1.0
		var praca := sin(_praca * 26.0 + i) * 0.20 * _praca
		_ramiona[i].rotation.y = sin(_zegar * 0.7 + i * 2.1) * 0.16 + praca - strona * 0.22 * smoothstep(0.0, 0.3, _praca)
	for antena in _anteny:
		antena.rotation.y = _zegar * 0.5
	if _praca > 0.15:
		_do_iskry -= dt
		if _do_iskry <= 0.0:
			_do_iskry = 0.045
			var bok := Vector3(randf_range(-2.6, 2.6), randf_range(-0.6, 1.0), randf_range(-1.6, 2.2))
			iskry.blysnij(statek.global_position + global_basis * bok, randf_range(0.5, 1.5), Color(1.0, 0.72, 0.30))


func _po_kupnie(_nazwa: String) -> void:
	_praca = 1.0
	_dzwiek_kupna.play()
	statek.oslona = statek.oslona_pelna
	statek.pokaz_oslone()


## Czy punkt jest przy kadłubie bazy (zapas w metrach). Rozbijają się tu skały.
func przy_kadlubie(gdzie: Vector3, zapas: float) -> bool:
	if stan == Stan.ZNIKA or stan == Stan.PRZYLATUJE:
		return false
	return (to_local(gdzie) / (KADLUB + Vector3.ONE * zapas)).length_squared() < 1.0


## Najbliższe miejsce poza kadłubem. Dzięki temu kosmici nie przelatują przez bazę.
func wypchnij(gdzie: Vector3, zapas: float) -> Vector3:
	if not przy_kadlubie(gdzie, zapas):
		return gdzie
	var osie := KADLUB + Vector3.ONE * zapas
	var u := to_local(gdzie) / osie
	u = u.normalized() if u.length() > 0.01 else Vector3.UP
	return to_global(u * osie)


## Czy kamera ma uważać na ściany.
func ma_sciany() -> bool:
	return not _ksztalty[0].disabled and przy_kadlubie(statek.global_position, 25.0)


## Wołane przez wszystkie pociski: zatrzymują się na poszyciu, ale nic mu nie robią.
func sprawdz_trafienie(od: Vector3, do: Vector3, _moc: float) -> bool:
	if _ksztalty[0].disabled or not przy_kadlubie(do, 12.0):
		return false
	var pytanie := PhysicsRayQueryParameters3D.create(od, do, _kadlub.collision_layer, [statek.get_rid()])
	var trafienie := get_world_3d().direct_space_state.intersect_ray(pytanie)
	if trafienie.is_empty():
		return false
	iskry.blysnij(trafienie.position + trafienie.normal * 0.3, 1.8, Color(0.45, 1.0, 0.88))
	_stuk.pitch_scale = randf_range(0.7, 0.85)
	_stuk.play()
	return true
