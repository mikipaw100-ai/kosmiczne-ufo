class_name Wrogowie
extends Node3D
## Fale kosmitów: wpuszcza ich, pilnuje kolejki do strzelania i sprawdza trafienia.

signal nowa_fala(numer: int)
signal fala_odparta(numer: int)
signal trafiony(zestrzelony: bool)

## Dalej niż tyle od gracza kosmita wraca na wejście, m.
const ZA_DALEKO := 520.0
## Dalej niż tyle pociski gracza nie poprawiają już celu, m.
const ZASIEG_POMOCY := 150.0

@export var statek: Statek
@export var kamera: Camera3D
@export var zadla: Pociski
@export var plazmy: Pociski
@export var iskry: Iskry
@export var asteroidy: Asteroidy
@export var krysztaly: Krysztaly
@export var baza: Baza
@export var scena_skutera: PackedScene
@export var scena_slizgacza: PackedScene
@export var scena_osy: PackedScene
@export var scena_plaszczki: PackedScene
@export var scena_zuka: PackedScene
@export var scena_wybuchu: PackedScene
@export var dzwiek_zadla: AudioStream
@export var dzwiek_plazmy: AudioStream

@export_group("Fale")
@export var czynne := true
## Przerwa przed kolejną falą, s.
@export var przerwa := 3.5
@export var najwiecej_skuterow := 4
@export var najwiecej_slizgaczy := 2
@export var najwiecej_os := 3
@export var najwiecej_plaszczek := 2
@export var najwiecej_zukow := 2

var fala := 0
## Numer ostatniej odpartej fali.
var odparte := 0
var zestrzeleni := 0
var lista: Array[Wrog] = []

var _do_fali := 2.0
var _w_kolejce: Array[PackedScene] = []
var _do_wejscia := 0.0

@onready var _dzwiek_fali: AudioStreamPlayer = $DzwiekFali
@onready var _dzwiek_trafienia: AudioStreamPlayer = $DzwiekTrafienia


func _ready() -> void:
	statek.zniszczony.connect(_po_rozbiciu)
	_rozgrzej()


## Pokazuje wszystko raz daleko poza ekranem, żeby pierwszy wybuch nie zaciął gry.
func _rozgrzej() -> void:
	for scena: PackedScene in [scena_skutera, scena_slizgacza, scena_osy, scena_plaszczki, scena_zuka]:
		var wrog: Wrog = scena.instantiate()
		wrog.wrogowie = self
		add_child(wrog)
		wrog.set_process(false)  # dopiero po dodaniu, bo wcześniej Godot to ignoruje
		wrog.global_position = Vector3(0.0, -4000.0, 0.0)
		get_tree().create_timer(1.0).timeout.connect(wrog.queue_free)
	wybuch(Vector3(0.0, -4000.0, 0.0), 1.0, Vector3.ZERO, Color.WHITE, Color.WHITE)


func _process(dt: float) -> void:
	if not czynne or kamera.w_wejsciu():
		return
	if statek.autopilot:
		_do_fali = maxf(_do_fali, 2.0)  # gracz jest w bazie, więc nikt nowy nie przylatuje
		return
	if not _w_kolejce.is_empty():
		_do_wejscia -= dt
		if _do_wejscia <= 0.0:
			_wpusc(_w_kolejce.pop_front())
			_do_wejscia = 0.45
	elif lista.is_empty() and statek.zyje:
		_do_fali -= dt
		if _do_fali <= 0.0:
			_zacznij_fale()


func _zacznij_fale() -> void:
	fala += 1
	_do_fali = przerwa
	_w_kolejce = sklad_fali(fala)
	_do_wejscia = 0.8
	_dzwiek_fali.play()
	nowa_fala.emit(fala)


## Kto przylatuje w danej fali. Nowe statki dochodzą po kolei:
## osa od drugiej fali, płaszczka od trzeciej, a żuk od czwartej, co drugą falę.
func sklad_fali(numer: int) -> Array[PackedScene]:
	var osy := mini(numer / 2, najwiecej_os)
	var plaszczki := mini((numer - 1) / 2, najwiecej_plaszczek)
	var zuki := mini(1 + numer / 10, najwiecej_zukow) if numer >= 4 and numer % 2 == 0 else 0
	var slizgacze := mini(1 + (numer - 1) / 4, najwiecej_slizgaczy)
	var skutery := clampi(1 + numer - osy - plaszczki - zuki, 2, maxi(najwiecej_skuterow - zuki, 2))
	var sklad: Array[PackedScene] = []
	for para: Array in [[scena_skutera, skutery], [scena_osy, osy], [scena_slizgacza, slizgacze],
			[scena_plaszczki, plaszczki], [scena_zuka, zuki]]:
		for i: int in para[1]:
			sklad.append(para[0])
	return sklad


func _wpusc(scena: PackedScene) -> void:
	var wrog: Wrog = scena.instantiate()
	wrog.wrogowie = self
	add_child(wrog)
	lista.append(wrog)
	ustaw_na_wejsciu(wrog)


## Kosmita pojawia się daleko przed graczem i od razu leci w jego stronę.
func ustaw_na_wejsciu(wrog: Wrog) -> void:
	var kierunek := kierunek_przed_graczem()
	wrog.global_position = pozycja_gracza() + kierunek * randf_range(190.0, 240.0)
	wrog.global_basis = Basis.looking_at(-kierunek)
	wrog.velocity = statek.velocity - kierunek * 90.0
	wrog.wejdz()


func pozycja_gracza() -> Vector3:
	return statek.get_global_transform_interpolated().origin


## Losowe miejsce w polu widzenia gracza.
func kierunek_przed_graczem() -> Vector3:
	var bok := statek.cel_obrot + deg_to_rad(randf_range(-42.0, 42.0))
	var gora := clampf(statek.cel_pochylenie, -0.7, 0.7) + deg_to_rad(randf_range(-9.0, 21.0))
	return -(Basis(Vector3.UP, bok) * Basis(Vector3.RIGHT, gora)).z


#region Strzelanie kosmitów
## Naraz strzela tylko kilku, żeby zawsze dało się uciec.
func wolno_strzelac(wrog: Wrog) -> bool:
	if not statek.zyje or statek.autopilot or statek.nietykalny > 0.0:
		return false
	var roznica := wrog.global_position - pozycja_gracza()
	if roznica.length() > 95.0 or roznica.length() < 13.0:
		return false
	# Zza pleców strzelają rzadko, bo gracz ich nie widzi.
	if (-statek.baza_celu().z).dot(roznica.normalized()) < 0.3 and randf() > 0.004:
		return false
	var ilu := 0
	for inny in lista:
		ilu += int(inny.strzela)
	return ilu < mini(fala, 3)


## Po ilu sekundach pocisk spotka cel lecący ze stałą prędkością.
static func czas_spotkania(skad: Vector3, cel: Vector3, v: Vector3, predkosc: float) -> float:
	var d := cel - skad
	var a := v.length_squared() - predkosc * predkosc
	var b := 2.0 * d.dot(v)
	var c := d.length_squared()
	if absf(a) < 0.001:
		return d.length() / predkosc
	var delta := b * b - 4.0 * a * c
	if delta < 0.0:
		return d.length() / predkosc
	var pierwiastek := sqrt(delta)
	var t1 := (-b - pierwiastek) / (2.0 * a)
	var t2 := (-b + pierwiastek) / (2.0 * a)
	var t := minf(t1, t2) if minf(t1, t2) > 0.0 else maxf(t1, t2)
	return t if t > 0.0 else d.length() / predkosc
#endregion


#region Strzelanie gracza
## Kosmita najbliżej celownika, jeśli jest dość blisko (kąt w radianach), albo null.
func na_celowniku(oko: Vector3, kierunek: Vector3, predkosc: float, kat: float) -> Wrog:
	var najlepszy: Wrog = null
	var najmniej := 1.0
	for wrog in lista:
		var gdzie := wrog.global_position
		var odleglosc := gdzie.distance_to(oko)
		if odleglosc > ZASIEG_POMOCY:
			continue
		# Liczy się i sam kosmita, i miejsce, do którego doleci.
		var za_chwile := gdzie + wrog.velocity * czas_spotkania(oko, gdzie, wrog.velocity, predkosc)
		var blad := minf(kierunek.angle_to(gdzie - oko), kierunek.angle_to(za_chwile - oko))
		var ocena := blad / (kat + atan(wrog.promien / odleglosc))
		if ocena < najmniej:
			najmniej = ocena
			najlepszy = wrog
	return najlepszy


## Wołane przez pociski gracza. Odcinek od-do to droga pocisku w tej klatce.
func sprawdz_trafienie(od: Vector3, do: Vector3, moc: float) -> bool:
	for wrog in lista:
		var gdzie := wrog.global_position
		var punkt := Geometry3D.get_closest_point_to_segment(gdzie, od, do)
		if punkt.distance_squared_to(gdzie) > wrog.promien * wrog.promien:
			continue
		iskry.blysnij(punkt, 2.4, Color(0.45, 1.0, 0.88), wrog.velocity)
		_dzwiek_trafienia.pitch_scale = randf_range(0.9, 1.15)
		_dzwiek_trafienia.play()
		trafiony.emit(wrog.oberwij(moc))
		return true
	return false


## Wybuch rani wszystkich w pobliżu: w środku najmocniej, na brzegu o wiele słabiej.
func uderz_wokol(gdzie: Vector3, zasieg: float, moc: float) -> void:
	for wrog: Wrog in lista.duplicate():
		var daleko := maxf(wrog.global_position.distance_to(gdzie) - wrog.promien, 0.0)
		if daleko < zasieg:
			trafiony.emit(wrog.oberwij(moc * lerpf(1.0, 0.35, daleko / zasieg)))


func zestrzel(wrog: Wrog) -> void:
	zestrzeleni += 1
	lista.erase(wrog)
	wybuch(wrog.global_position, wrog.rozmiar_wybuchu, wrog.velocity * 0.5,
			Color(0.52, 1.0, 0.10), Color(0.17, 0.06, 0.33))
	krysztaly.rozsyp(wrog.global_position, wrog.velocity * 0.75, wrog.krysztaly)
	wrog.queue_free()
	if lista.is_empty() and _w_kolejce.is_empty() and statek.zyje:
		odparte = fala
		fala_odparta.emit(fala)


func wybuch(gdzie: Vector3, rozmiar: float, v: Vector3, ogien: Color, dym: Color, dzwiek: AudioStream = null) -> void:
	var nowy: Wybuch = scena_wybuchu.instantiate()
	nowy.rozmiar = rozmiar
	nowy.predkosc = v
	nowy.ogien = ogien
	nowy.dym = dym
	nowy.inny_dzwiek = dzwiek
	add_child(nowy)
	nowy.global_position = gdzie
#endregion


func _po_rozbiciu() -> void:
	wybuch(pozycja_gracza(), 8.5, statek.velocity * 0.4, Color(0.30, 1.0, 0.82), Color(0.42, 0.10, 0.07))
