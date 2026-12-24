class_name Karta
extends Button
## Jedno ulepszenie w sklepie: obrazek, nazwa, poziom, co daje i ile kosztuje.

const TURKUS := Color(0.55, 1.0, 0.92)
const ROZ := Color(1.0, 0.55, 0.80)
const ALARM := Color(1.0, 0.42, 0.36)
const TLO := Color(0.075, 0.07, 0.14, 0.93)
const PUSTE := Color(0.24, 0.23, 0.34)

## Nazwa ulepszenia z klasy Postep.
@export var ulepszenie := "miniguny"
@export var tytul := "Miniguny"
@export var opis := "Siła strzału"
@export var jednostka := "%"
@export var obrazek: Texture2D
@export var krysztal: Texture2D

var postep: Postep

var _wybrana := 0.0
var _kupno := 0.0
var _brak := 0.0


func _ready() -> void:
	for stan: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(stan, StyleBoxEmpty.new())
	# Pad, klawiatura i mysz wybierają tę samą kartę.
	mouse_entered.connect(grab_focus)


func kupiona() -> void:
	_kupno = 1.0


func za_droga() -> void:
	_brak = 1.0


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_wybrana = lerpf(_wybrana, float(has_focus()), 1.0 - exp(-16.0 * dt))
	_kupno = maxf(_kupno - dt / 0.6, 0.0)
	_brak = maxf(_brak - dt / 0.4, 0.0)
	queue_redraw()


func _draw() -> void:
	if postep == null:
		return
	var poziom: int = postep.poziomy[ulepszenie]
	var koszt := postep.koszt(ulepszenie)
	var stac := postep.stac(ulepszenie)
	var font := get_theme_default_font()
	draw_set_transform(Vector2(sin(_brak * 30.0) * 9.0 * _brak, -12.0 * _wybrana))

	var ramka := StyleBoxFlat.new()
	ramka.bg_color = TLO.lerp(Color(0.10, 0.17, 0.22, 0.96), _wybrana).lerp(TURKUS, _kupno * 0.45)
	ramka.border_color = Color(0.25, 0.32, 0.42).lerp(TURKUS, _wybrana).lerp(ALARM, _brak)
	ramka.set_border_width_all(roundi(2.0 + 2.0 * _wybrana))
	ramka.set_corner_radius_all(16)
	ramka.anti_aliasing_size = 1.0
	draw_style_box(ramka, Rect2(Vector2.ZERO, size))

	draw_texture_rect(obrazek, Rect2(16.0, 14.0, 112.0, 112.0), false)
	draw_string(font, Vector2(138.0, 54.0), tytul, HORIZONTAL_ALIGNMENT_LEFT, size.x - 148.0, 28)
	for i in Postep.NAJWYZSZY:
		var pole := Rect2(138.0 + i * 33.0, 76.0, 27.0, 13.0)
		var kolor := PUSTE
		if i < poziom:
			kolor = TURKUS.lerp(Color.WHITE, _kupno if i == poziom - 1 else 0.0)
		elif i == poziom and _wybrana > 0.5:
			kolor = PUSTE.lerp(TURKUS, 0.35 + 0.2 * sin(Time.get_ticks_msec() * 0.006))
		draw_rect(pole, kolor)

	var teraz := "%d%s" % [roundi(postep.wartosc(ulepszenie, poziom)), jednostka]
	draw_string(font, Vector2(20.0, 158.0), opis, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.72, 0.74, 0.86))
	if koszt < 0:
		draw_string(font, Vector2(20.0, 190.0), teraz, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, TURKUS)
		draw_string(font, Vector2(0.0, 232.0), "Maksimum", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, TURKUS)
		return
	var potem := "%d%s" % [roundi(postep.wartosc(ulepszenie, poziom + 1)), jednostka]
	draw_string(font, Vector2(20.0, 190.0), teraz, HORIZONTAL_ALIGNMENT_LEFT, -1, 25)
	var x := 20.0 + font.get_string_size(teraz, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 14.0
	draw_colored_polygon([Vector2(x, 173.0), Vector2(x + 13.0, 181.0), Vector2(x, 189.0)], TURKUS)
	draw_string(font, Vector2(x + 26.0, 190.0), potem, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, TURKUS)

	var cena := str(koszt)
	var szer := font.get_string_size(cena, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	var od := (size.x - szer - 40.0) / 2.0
	draw_texture_rect(krysztal, Rect2(od, 205.0, 36.0, 36.0), false, Color.WHITE if stac else Color(1.0, 1.0, 1.0, 0.45))
	draw_string(font, Vector2(od + 42.0, 233.0), cena, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, ROZ if stac else ALARM)
