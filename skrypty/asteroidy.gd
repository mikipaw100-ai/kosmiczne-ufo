class_name Asteroidy
extends Node3D
## Skały i meteoryty: przylatują z daleka i uderzają w gracza albo w kosmitów.
## Można je rozstrzelać, a za dużymi da się schować przed pociskami.

signal uderzyla_w_gracza
signal zmiotla_kosmite
## Meteoryt leci prosto w gracza. Wysyłany raz na skałę.
signal leci_na_gracza

## Dalej niż tyle od gracza skała znika, m.
const ZA_DALEKO := 380.0

@export var czynne := true
@export var statek: Statek
@export var kamera: Camera3D
@export var wrogowie: Wrogowie
@export var iskry: Iskry
@export var baza: Baza
@export var krysztaly: Krysztaly
@export var scena: PackedScene
@export var dzwiek_rozpadu: AudioStream

@export_group("Jak często")
## Najkrótsza i najdłuższa przerwa między skałami, s. Mają być rzadką niespodzianką.
@export var przerwa := Vector2(40.0, 80.0)
@export var najwiecej := 8
## Jaka część to płonące meteoryty.
@export_range(0.0, 1.0) var szansa_ognistej := 0.65
## Jaka część leci w kosmitów, a nie w gracza.
@export_range(0.0, 1.0) var szansa_w_kosmite := 0.5

@export_group("Uderzenia")
## Ile kryształów wypada ze skały rozstrzelanej przez gracza.
@export var krysztaly_ze_skaly := 5
## Ile osłony zabiera meteoryt, duża skała i mały odłamek.
@export var moc_meteorytu := 28.0
@export var moc_skaly := 38.0
@export var moc_odlamka := 10.0

var lista: Array[Asteroida] = []

var _do_nastepnej := randf_range(20.0, 40.0)
var _gracz_przed := Vector3.ZERO

@onready var _uwaga: AudioStreamPlayer = $Uwaga
@onready var _stuk: AudioStreamPlayer = $Stuk


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	var gracz := wrogowie.pozycja_gracza()
	if czynne and wrogowie.fala > 0 and statek.zyje and not statek.autopilot and not kamera.w_wejsciu():
		_do_nastepnej -= dt
		if _do_nastepnej <= 0.0:
			_do_nastepnej = randf_range(przerwa.x, przerwa.y)
			if lista.size() < najwiecej:
				wypusc(randf() < szansa_ognistej, randf() < szansa_w_kosmite)
	for skala: Asteroida in lista.duplicate():
		if skala in lista:  # mogła zniknąć przy zderzeniu innej
			_lec(skala, gracz, dt)
	_gracz_przed = gracz


## Nowa skała nadlatuje z tej strony, w którą patrzy gracz, żeby było ją widać.
func wypusc(ognista: bool, w_kosmite: bool) -> Asteroida:
	var gracz := wrogowie.pozycja_gracza()
	var kierunek := wrogowie.kierunek_przed_graczem()
	var skala := _nowa(ognista, randf_range(1.7, 2.9) if ognista else randf_range(3.4, 6.2),
			gracz + kierunek * (randf_range(250.0, 310.0) if ognista else randf_range(150.0, 200.0)))
	skala.szybkosc = randf_range(58.0, 78.0) if ognista else randf_range(16.0, 26.0)
	skala.zycie = skala.promien * (3.0 if ognista else 4.2)
	var cele := wrogowie.lista.filter(func(w: Wrog) -> bool: return w.global_position.distance_to(gracz) < 120.0)
	var dokad := gracz
	if w_kosmite and not cele.is_empty():
		skala.cel = cele.pick_random()
		dokad = skala.cel.global_position
	else:
		# Celuje w okolice gracza: część trafi, jeśli się nie ruszy, a część przeleci tuż obok.
		dokad += Asteroida._losowy() * randf_range(0.0, 6.0)
	skala.velocity = statek.velocity * 0.9 + (dokad - skala.global_position).normalized() * skala.szybkosc
	return skala


func _nowa(ognista: bool, promien: float, gdzie: Vector3) -> Asteroida:
	var skala: Asteroida = scena.instantiate()
	skala.ognista = ognista
	skala.promien = promien
	skala.position = gdzie
	add_child(skala)
	lista.append(skala)
	return skala


func _lec(skala: Asteroida, gracz: Vector3, dt: float) -> void:
	# Lecąca w kosmitę lekko skręca za nim, inaczej prawie zawsze by chybiała.
	if is_instance_valid(skala.cel) and skala.cel.zycie > 0.0:
		var droga := skala.cel.global_position - skala.global_position
		if droga.length() > 12.0:
			var chce := skala.cel.velocity * 0.95 + droga.normalized() * skala.szybkosc
			skala.velocity = skala.velocity.lerp(chce, 1.0 - exp(-2.6 * dt))
	var przed := skala.global_position
	skala.global_position += skala.velocity * dt
	var wzgledem := skala.global_position - gracz
	if wzgledem.length() > ZA_DALEKO or (skala.wiek > 6.0 and wzgledem.length() > 200.0 and wzgledem.dot(skala.velocity - statek.velocity) > 0.0):
		lista.erase(skala)
		skala.queue_free()
		return
	if baza.przy_kadlubie(skala.global_position, skala.promien):
		skala.promien = minf(skala.promien, 2.9)  # o bazę kruszy się w pył, bez kawałków
		rozbij(skala, -skala.velocity)
		return
	_ocen_grozbe(skala, wzgledem)
	if skala.karencja > 0.0:
		return

	# Droga skały widziana ze statku, żeby przy małej liczbie klatek nic nie przeleciało na wylot.
	if statek.zyje and not statek.autopilot:
		var najblizej := Geometry3D.get_closest_point_to_segment(Vector3.ZERO, przed - _gracz_przed, wzgledem)
		if najblizej.length() < skala.promien * 0.85 + statek.promien:
			_uderz_gracza(skala, wzgledem)
			return
	for wrog: Wrog in wrogowie.lista:
		if wrog.global_position.distance_to(skala.global_position) < skala.promien * 0.9 + wrog.promien * 0.8:
			var wiezie := skala.velocity - wrog.velocity
			var zniszczony := wrog.oberwij(_moc(skala))
			rozbij(skala, -wiezie)
			if zniszczony:
				zmiotla_kosmite.emit()
			return


func _moc(skala: Asteroida) -> float:
	if skala.ognista:
		return moc_meteorytu
	return moc_skaly if skala.promien > 2.6 else moc_odlamka


func _uderz_gracza(skala: Asteroida, skad: Vector3) -> void:
	var pchniecie := (skala.velocity - statek.velocity).limit_length(60.0) * clampf(skala.promien / 9.0, 0.12, 0.6)
	if statek.nietykalny <= 0.0:
		statek.velocity += pchniecie
	statek.oberwij(skad, _moc(skala))
	rozbij(skala, skad)
	uderzyla_w_gracza.emit()


## Za ile sekund i jak blisko minie gracza, jeśli nikt nie skręci.
func _ocen_grozbe(skala: Asteroida, wzgledem: Vector3) -> void:
	skala.grozba = 0.0
	var v := skala.velocity - statek.velocity
	var czas := -wzgledem.dot(v) / maxf(v.length_squared(), 1.0)
	if not statek.zyje or czas < 0.0 or czas > 3.0 or skala.promien < 1.5:
		return
	if (wzgledem + v * czas).length() < skala.promien + statek.promien + 3.0:
		skala.grozba = 1.0 - czas / 3.0
		if not skala.ostrzegla:
			skala.ostrzegla = true
			_uwaga.play()
			leci_na_gracza.emit()


## Wołane przez pociski gracza i kosmitów. Odcinek od-do to droga pocisku w tej klatce.
func sprawdz_trafienie(od: Vector3, do: Vector3, moc: float) -> bool:
	for skala in lista:
		var gdzie := skala.global_position
		var punkt := Geometry3D.get_closest_point_to_segment(gdzie, od, do)
		if punkt.distance_to(gdzie) > skala.promien * 0.95:
			continue
		iskry.blysnij(punkt + (od - do).normalized() * skala.promien * 0.6, 1.8, Color(1.0, 0.72, 0.42), skala.velocity)
		_stuk.pitch_scale = randf_range(0.5, 0.7)
		_stuk.play()
		skala.blysnij()
		skala.velocity += (do - od).normalized() * 0.5 / maxf(skala.promien, 1.0)
		skala.zycie -= minf(moc, 3.0)
		if skala.zycie <= 0.0:
			_skrusz(skala, od - do)
		return true
	return false


## Wybuch rakiety kruszy wszystkie skały w pobliżu.
func uderz_wokol(gdzie: Vector3, zasieg: float) -> void:
	for skala: Asteroida in lista.duplicate():
		if skala.global_position.distance_to(gdzie) - skala.promien < zasieg:
			_skrusz(skala, gdzie - skala.global_position)


## Gracz rozbił skałę, więc dostaje za nią kryształy.
func _skrusz(skala: Asteroida, skad: Vector3) -> void:
	if skala.promien > 1.5:
		krysztaly.rozsyp(skala.global_position, skala.velocity * 0.4, krysztaly_ze_skaly)
	rozbij(skala, skad)


## Rozbija skałę. Duża pęka na mniejsze kawałki, które lecą dalej od strony uderzenia.
func rozbij(skala: Asteroida, skad: Vector3) -> void:
	lista.erase(skala)
	var gdzie := skala.global_position
	if skala.ognista:
		wrogowie.wybuch(gdzie, skala.promien * 2.3, skala.velocity * 0.35,
				Color(1.0, 0.24, 0.02), Color(0.13, 0.05, 0.05))
	else:
		wrogowie.wybuch(gdzie, skala.promien * 1.25, skala.velocity * 0.6,
				Color(0.62, 0.40, 0.28), Color(0.23, 0.20, 0.27), dzwiek_rozpadu)
	if skala.promien > 3.0:
		var od_uderzenia := -skad.normalized()
		for i in randi_range(2, 3):
			var bok := (Asteroida._losowy() + od_uderzenia * 0.9).normalized()
			var kawalek := _nowa(false, skala.promien * randf_range(0.30, 0.45), gdzie + bok * skala.promien * 0.6)
			kawalek.velocity = skala.velocity + bok * randf_range(9.0, 18.0)
			kawalek.zycie = 3.0
			kawalek.karencja = 0.7
			kawalek.wiek = 0.3
	skala.queue_free()
