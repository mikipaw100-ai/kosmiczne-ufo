extends Control
## Część ekranu do walki: osłona, wynik, znaczniki kosmitów, trafienia i napisy fal.

@export var statek: Statek
@export var kamera: Camera3D
@export var wrogowie: Wrogowie
@export var asteroidy: Asteroidy
@export var obrazenia: ColorRect
@export var baza: Baza
@export var postep: Postep
@export var rakiety: Rakiety
@export var ikona_rakiety: Texture2D

const TURKUS := Color(0.55, 1.0, 0.92)
const LIMONKA := Color(0.62, 1.0, 0.25)
const ALARM := Color(1.0, 0.33, 0.26)
const OGIEN := Color(1.0, 0.62, 0.16)
const ROZ := Color(1.0, 0.55, 0.80)
const TLO := Color(0.05, 0.05, 0.12, 0.75)
const CZAS_LUKU := 1.1

var _trafienie := 0.0
var _zestrzelenie := 0.0
var _bol := 0.0
var _luki: Array[Dictionary] = []  # kierunki, z których gracz oberwał
var _napis_czas := 0.0
var _czas := 0.0
var _zebrano := 0.0  # podskok licznika kryształów
var _stac := false
var _info_czas := 0.0

@onready var _wynik: Label = $Wynik
@onready var _napis_oslony: Label = $Oslona
@onready var _napis: Label = $Napis
@onready var _krysztaly: Label = $Krysztaly
@onready var _info: Label = $Info


func _ready() -> void:
	_napis.modulate.a = 0.0
	_krysztaly.text = str(postep.krysztaly)
	postep.zmiana.connect(func() -> void:
		_krysztaly.text = str(postep.krysztaly)
		_zebrano = 1.0
		# Podpowiedź pojawia się tylko w chwili, gdy uzbiera się na coś nowego.
		if postep.na_cos_stac() and not _stac:
			_powiedz("Masz kryształy na ulepszenie: wleć do bazy!", 7.0)
		_stac = postep.na_cos_stac())
	rakiety.nie_wyszlo.connect(func(powod: String) -> void: _powiedz(powod, 2.5))
	wrogowie.nowa_fala.connect(func(numer: int) -> void: _pokaz("Fala %d" % numer, LIMONKA))
	wrogowie.fala_odparta.connect(func(_numer: int) -> void: _pokaz("Fala odparta!", TURKUS))
	wrogowie.trafiony.connect(func(zestrzelony: bool) -> void:
		_trafienie = 1.0
		if zestrzelony:
			_zestrzelenie = 1.0)
	statek.pociski.trafil.connect(func() -> void: _trafienie = 1.0)
	asteroidy.zmiotla_kosmite.connect(func() -> void:
		if not wrogowie.lista.is_empty():
			_pokaz("Meteoryt zmiótł kosmitę!", OGIEN))
	statek.zniszczony.connect(func() -> void: _pokaz("Statek zniszczony!", ALARM))
	statek.odrodzony.connect(func() -> void: _pokaz("Wracasz do walki!", TURKUS))
	statek.trafiony.connect(func(skad: Vector3, moc: float) -> void:
		_bol = minf(_bol + 0.3 + moc * 0.02, 1.0)
		_luki.append({"skad": skad, "czas": CZAS_LUKU}))


func _pokaz(tekst: String, kolor: Color) -> void:
	_napis.text = tekst
	_napis.add_theme_color_override("font_color", kolor)
	_napis_czas = 2.2


## Mała podpowiedź na dole ekranu.
func _powiedz(tekst: String, czas: float) -> void:
	_info.text = tekst
	_info_czas = czas


func _process(dt: float) -> void:
	_czas += dt
	_trafienie = maxf(_trafienie - dt / 0.14, 0.0)
	_zestrzelenie = maxf(_zestrzelenie - dt / 0.45, 0.0)
	_bol = maxf(_bol - dt / 0.6, 0.0)
	_napis_czas = maxf(_napis_czas - dt, 0.0)
	_zebrano = maxf(_zebrano - dt / 0.25, 0.0)
	for luk in _luki:
		luk.czas -= dt
	_luki = _luki.filter(func(luk: Dictionary) -> bool: return luk.czas > 0.0)

	var gra: bool = not kamera.w_wejsciu()
	# W hangarze widać tylko sklep.
	modulate.a = move_toward(modulate.a, 0.0 if baza.stan == Baza.Stan.SKLEP or baza.stan == Baza.Stan.WLATUJE else 1.0, dt / 0.3)
	visible = gra and modulate.a > 0.0
	_krysztaly.scale = Vector2.ONE * (1.0 + 0.35 * _zebrano)
	_krysztaly.modulate = ROZ.lerp(Color.WHITE, _zebrano)
	_info_czas = 0.0 if statek.autopilot else maxf(_info_czas - dt, 0.0)
	_info.modulate.a = clampf(_info_czas, 0.0, 1.0)
	_napis.modulate.a = smoothstep(0.0, 0.5, _napis_czas) * smoothstep(2.2, 2.05, _napis_czas)
	_wynik.text = "Fala %d     Zestrzeleni: %d" % [wrogowie.fala, wrogowie.zestrzeleni]
	_wynik.visible = wrogowie.fala > 0
	_napis_oslony.text = "Osłona" if statek.nietykalny <= 0.0 else "Osłona: nietykalny"

	var ile := statek.oslona / statek.oslona_pelna
	var slabo := (0.32 + 0.12 * sin(_czas * 6.0)) * smoothstep(0.35, 0.1, ile)
	obrazenia.material.set_shader_parameter("moc", maxf(_bol, maxf(slabo, 0.0 if statek.zyje else 0.8)))
	queue_redraw()


func _draw() -> void:
	_rysuj_oslone()
	_rysuj_rakiety()
	for wrog in wrogowie.lista:
		_rysuj_znacznik(wrog)
	for skala in asteroidy.lista:
		if skala.grozba > 0.0:
			_rysuj_ostrzezenie(skala)
	if baza.stan == Baza.Stan.LATA and statek.zyje:
		_rysuj_baze()
	var s := size / 2.0
	if statek.zyje and _trafienie > 0.0:
		var kolor := (ALARM if _zestrzelenie > 0.0 else Color.WHITE)
		kolor.a = _trafienie
		for k in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(s + k * 15.0, s + k * 23.0, kolor, 3.0, true)
	for luk in _luki:
		var lokalny: Vector3 = kamera.global_basis.inverse() * luk.skad
		var kat := atan2(lokalny.x, -lokalny.z) - PI / 2.0
		var kolor := ALARM
		kolor.a = luk.czas / CZAS_LUKU
		draw_arc(s, 150.0, kat - 0.28, kat + 0.28, 16, kolor, 7.0, true)


func _rysuj_oslone() -> void:
	# Jedna kratka to 10 punktów, więc po ulepszeniu pasek jest dłuższy.
	var kratek := roundi(statek.oslona_pelna / 10.0)
	const SZER := 24.0
	var ile := statek.oslona / statek.oslona_pelna
	var kolor := TURKUS if ile > 0.35 else ALARM
	for i in kratek:
		var pole := Rect2(36.0 + i * (SZER + 3.0), size.y - 58.0, SZER, 16.0)
		draw_rect(pole.grow(2.0), TLO)
		var pelne := clampf(ile * kratek - i, 0.0, 1.0)
		if pelne > 0.0:
			draw_rect(Rect2(pole.position, Vector2(SZER * pelne, 16.0)), kolor)


## Zapas rakiet nad paskiem osłony i romb na kosmicie, w którego poleci następna.
func _rysuj_rakiety() -> void:
	var sa := postep.rakiety > 0
	var gdzie := Vector2(26.0, size.y - 168.0)
	draw_texture_rect(ikona_rakiety, Rect2(gdzie, Vector2(68.0, 68.0)), false, Color.WHITE if sa else Color(1.0, 1.0, 1.0, 0.35))
	var napis := "x%d" % postep.rakiety
	var font := get_theme_default_font()
	draw_string_outline(font, gdzie + Vector2(74.0, 45.0), napis, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 8, TLO)
	draw_string(font, gdzie + Vector2(74.0, 45.0), napis, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, TURKUS if sa else Color(0.62, 0.64, 0.74))
	if not is_instance_valid(rakiety.cel):
		return
	var p := _na_ekranie(rakiety.cel.global_position)
	var ekran := Vector2(p.x, p.y)
	if p.z <= 0.0 or not Rect2(Vector2.ZERO, size).grow(-24.0).has_point(ekran):
		return
	var r := clampf(rakiety.cel.promien * size.y / 1.35 / p.z, 14.0, 160.0) * 0.8 + 6.0 + 2.0 * sin(_czas * 8.0)
	var rogi: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	for i in 4:
		var a := ekran + rogi[i] * r
		var b := ekran + rogi[(i + 1) % 4] * r
		draw_line(a, a.lerp(b, 0.36), OGIEN, 3.0, true)
		draw_line(b, b.lerp(a, 0.36), OGIEN, 3.0, true)


## Miejsce punktu na ekranie. z > 0, gdy punkt jest przed kamerą.
func _na_ekranie(punkt: Vector3) -> Vector3:
	var p := kamera.global_transform.affine_inverse() * punkt
	var skala := size.y / 2.0 / tan(deg_to_rad(kamera.fov) / 2.0)
	var z := maxf(absf(p.z), 0.01)
	return Vector3(size.x / 2.0 + p.x / z * skala, size.y / 2.0 - p.y / z * skala, -p.z)


func _rysuj_znacznik(wrog: Wrog) -> void:
	var p := _na_ekranie(wrog.global_position)
	var ekran := Vector2(p.x, p.y)
	var kolor := ALARM if wrog.strzela else LIMONKA
	if p.z > 0.0 and Rect2(Vector2.ZERO, size).grow(-24.0).has_point(ekran):
		var r := clampf(wrog.promien * size.y / 1.35 / p.z, 14.0, 160.0)
		if r < 60.0:
			_trojkat(ekran - Vector2(0.0, r + 14.0), Vector2.DOWN, 7.0, kolor)
		if wrog == statek.na_celu:
			for k in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var rog: Vector2 = ekran + k * r
				draw_line(rog, rog - Vector2(k.x * r * 0.35, 0.0), TURKUS, 2.5, true)
				draw_line(rog, rog - Vector2(0.0, k.y * r * 0.35), TURKUS, 2.5, true)
		if wrog.zycie < wrog.zycie_pelne:
			var pasek := Rect2(ekran + Vector2(-22.0, r + 8.0), Vector2(44.0, 5.0))
			draw_rect(pasek.grow(1.5), TLO)
			draw_rect(Rect2(pasek.position, Vector2(44.0 * wrog.zycie / wrog.zycie_pelne, 5.0)), LIMONKA)
		return
	_strzalka(ekran, 15.0 if wrog.strzela else 11.0, kolor)


## Skała leci prosto w gracza: zaciskający się pierścień, a poza ekranem migająca strzałka.
func _rysuj_ostrzezenie(skala: Asteroida) -> void:
	var p := _na_ekranie(skala.global_position)
	var ekran := Vector2(p.x, p.y)
	var kolor := OGIEN.lerp(ALARM, skala.grozba)
	kolor.a = 0.65 + 0.35 * sin(_czas * lerpf(12.0, 30.0, skala.grozba))
	if p.z > 0.0 and Rect2(Vector2.ZERO, size).grow(-24.0).has_point(ekran):
		var r := clampf(skala.promien * size.y / 1.35 / p.z, 10.0, 220.0) * 1.35 + (1.0 - skala.grozba) * 34.0
		for i in 4:
			var od := i * PI / 2.0 + PI / 4.0 + _czas * 1.5
			draw_arc(ekran, r, od - 0.45, od + 0.45, 12, kolor, 3.5, true)
		_trojkat(ekran - Vector2(0.0, r + 16.0), Vector2.DOWN, 9.0, kolor)
		return
	_strzalka(ekran, 18.0, kolor)


## Wjazd do bazy: dwie strzałki w górę i odległość, a poza ekranem strzałka na brzegu.
func _rysuj_baze() -> void:
	var p := _na_ekranie(baza.to_global(Baza.BRAMA + Vector3(0.0, 13.5, 0.0)))
	var ekran := Vector2(p.x, p.y)
	var daleko := statek.global_position.distance_to(baza.to_global(Baza.BRAMA))
	if p.z <= 0.0 or not Rect2(Vector2.ZERO, size).grow(-24.0).has_point(ekran):
		_strzalka(ekran, 13.0, TURKUS)
		return
	if daleko < 40.0:
		return
	ekran.y -= 26.0 + 5.0 * sin(_czas * 4.0)
	var napis := "Baza  %d m" % roundi(daleko)
	draw_string_outline(get_theme_default_font(), ekran + Vector2(-100.0, -14.0), napis, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 19, 8, TLO)
	draw_string(get_theme_default_font(), ekran + Vector2(-100.0, -14.0), napis, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 19, TURKUS)
	_trojkat(ekran, Vector2.DOWN, 9.0, TURKUS)


## Strzałka na elipsie wokół środka pokazuje, w którą stronę się obrócić.
func _strzalka(ekran: Vector2, r: float, kolor: Color) -> void:
	var srodek := size / 2.0
	var kierunek := ekran - srodek
	kierunek = kierunek.normalized() if kierunek.length() > 1.0 else Vector2.DOWN
	_trojkat(srodek + kierunek * Vector2(size.x * 0.40, size.y * 0.38), kierunek, r, kolor)


func _trojkat(gdzie: Vector2, kierunek: Vector2, r: float, kolor: Color) -> void:
	var bok := kierunek.orthogonal()
	var punkty := func(k: float) -> PackedVector2Array:
		return [gdzie + kierunek * r * k, gdzie - kierunek * r * 0.7 * k + bok * r * 0.85 * k,
				gdzie - kierunek * r * 0.7 * k - bok * r * 0.85 * k]
	draw_colored_polygon(punkty.call(1.45), TLO)
	draw_colored_polygon(punkty.call(1.0), kolor)
