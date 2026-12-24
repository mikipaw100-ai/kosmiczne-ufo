class_name Ustawienia
extends Node
## Ustawienia gracza: jakość grafiki, czułość i licznik FPS. Zapisują się między uruchomieniami.

const PLIK := "user://ustawienia.cfg"
const POZIOMY: Array[String] = ["niska", "średnia", "wysoka"]

@export var statek: Statek
@export var otoczenie: WorldEnvironment
@export var slonce: DirectionalLight3D

## Indeks w POZIOMY.
var grafika := 2
## Procent czułości ustawionej w statku.
var czulosc := 100.0
var odwroc_y := false
var pokaz_fps := false

@onready var _mysz := statek.czulosc_myszy
@onready var _pad := statek.czulosc_pada


func _ready() -> void:
	if OS.has_feature("web"):
		grafika = 1
	var plik := ConfigFile.new()
	if plik.load(PLIK) == OK:
		grafika = clampi(int(plik.get_value("gra", "grafika", grafika)), 0, POZIOMY.size() - 1)
		czulosc = clampf(float(plik.get_value("gra", "czulosc", czulosc)), 20.0, 300.0)
		odwroc_y = bool(plik.get_value("gra", "odwroc_y", odwroc_y))
		pokaz_fps = bool(plik.get_value("gra", "pokaz_fps", pokaz_fps))
	zastosuj()


func _exit_tree() -> void:
	zapisz()


func zapisz() -> void:
	var plik := ConfigFile.new()
	plik.set_value("gra", "grafika", grafika)
	plik.set_value("gra", "czulosc", czulosc)
	plik.set_value("gra", "odwroc_y", odwroc_y)
	plik.set_value("gra", "pokaz_fps", pokaz_fps)
	plik.save(PLIK)


func zastosuj() -> void:
	statek.czulosc_myszy = _mysz * czulosc / 100.0
	statek.czulosc_pada = _pad * czulosc / 100.0
	statek.odwroc_y = odwroc_y

	var ekran := get_viewport()
	ekran.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][grafika]
	ekran.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if grafika == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	# Niska liczy obraz 3D w 70% rozdzielczości; napisy i celownik zostają ostre.
	ekran.scaling_3d_scale = 0.7 if grafika == 0 else 1.0
	otoczenie.environment.glow_enabled = grafika > 0
	slonce.shadow_enabled = grafika > 0
