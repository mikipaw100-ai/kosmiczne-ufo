extends CanvasLayer
## Celownik, prędkość, podpowiedzi sterowania i pauza.

@export var statek: Statek
@export var ustawienia: Ustawienia
@export var postep: Postep
@export var sklep: Sklep

const TURKUS := Color(0.55, 1.0, 0.92)
const NA_CELU := Color(1.0, 0.60, 0.28)
const KLAWIATURA := "Mysz: celowanie    WASD: lot    Spacja / Ctrl: góra / dół    Shift: dopalacz    Lewy przycisk: ogień    Prawy: rakieta    Esc: pauza"
const PRZEGLADARKA := "Mysz: celowanie    WASD: lot    Spacja / C: góra / dół    Shift: dopalacz    Lewy przycisk: ogień    Prawy: rakieta    Esc: pauza"
const NOWA_GRA := "Zacznij od nowa"
const PAD := "Prawa gałka: celowanie    Lewa gałka: lot    A / B: góra / dół    LB: dopalacz    RB: ogień    LT: rakieta    Start: pauza"

var _rozwarcie := 0.0
var _podpowiedz := 12.0
var _web := OS.has_feature("web")
var _mysz_zlapana := false
var _pauza_od := 0
## Czy ostatnio użyty był pad (od tego zależą podpowiedzi).
var na_padzie := false

@onready var _celownik: Control = $Celownik
@onready var _predkosc: Label = $Predkosc
@onready var _fps: Label = $Fps
@onready var _sterowanie: Label = $Sterowanie
@onready var _pauza: Control = $Pauza


func _ready() -> void:
	_celownik.draw.connect(_rysuj_celownik)
	statek.strzelono.connect(func() -> void: _rozwarcie = minf(_rozwarcie + 3.2, 13.0))
	_ustaw_podpowiedzi(not Input.get_connected_joypads().is_empty())
	%Dalej.pressed.connect(_przelacz_pauze)
	%Wyjdz.pressed.connect(func() -> void: get_tree().quit())
	%Czulosc.value = ustawienia.czulosc
	%OdwrocY.button_pressed = ustawienia.odwroc_y
	%PokazFps.button_pressed = ustawienia.pokaz_fps
	%Czulosc.value_changed.connect(func(v: float) -> void:
		ustawienia.czulosc = v
		_odswiez_menu())
	%OdwrocY.toggled.connect(func(tak: bool) -> void:
		ustawienia.odwroc_y = tak
		_odswiez_menu())
	%PokazFps.toggled.connect(func(tak: bool) -> void:
		ustawienia.pokaz_fps = tak
		_odswiez_menu())
	%Grafika.pressed.connect(func() -> void:
		ustawienia.grafika = (ustawienia.grafika + 1) % Ustawienia.POZIOMY.size()
		_odswiez_menu())
	%NowaGra.pressed.connect(_nowa_gra)
	%NowaGra.focus_exited.connect(func() -> void: %NowaGra.text = NOWA_GRA)
	_odswiez_menu()
	_pauza.hide()
	if _web:
		_przygotuj_przegladarke()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _ustaw_podpowiedzi(pad: bool) -> void:
	na_padzie = pad
	_sterowanie.text = PAD if pad else _klawisze()
	sklep.ustaw_podpowiedz(pad)


## Kasuje postęp, ale dopiero po drugim naciśnięciu.
func _nowa_gra() -> void:
	if %NowaGra.text == NOWA_GRA:
		%NowaGra.text = "Skasować kryształy i zakupy?"
		return
	postep.wyczysc()
	ustawienia.zapisz()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _klawisze() -> String:
	return PRZEGLADARKA if _web else KLAWIATURA


## Przeglądarka oddaje mysz i dźwięk dopiero po kliknięciu, więc gra czeka na „Graj”.
func _przygotuj_przegladarke() -> void:
	# Ctrl + W zamyka kartę, dlatego w dół leci się tylko klawiszem C.
	for klawisz in InputMap.action_get_events("dol"):
		if klawisz is InputEventKey and klawisz.physical_keycode == KEY_CTRL:
			InputMap.action_erase_event("dol", klawisz)
	%Wyjdz.hide()
	%Tytul.text = "Kosmiczne UFO"
	%Dalej.text = "Graj"
	_przelacz_pauze()
	%Dalej.pressed.connect(func() -> void:
		%Tytul.text = "Pauza"
		%Dalej.text = "Graj dalej", CONNECT_ONE_SHOT)


func _odswiez_menu() -> void:
	ustawienia.zastosuj()
	%Grafika.text = "Grafika: " + Ustawienia.POZIOMY[ustawienia.grafika]
	%CzuloscOpis.text = "Czułość celowania: %d%%" % ustawienia.czulosc
	_fps.visible = ustawienia.pokaz_fps


func _input(event: InputEvent) -> void:
	var cofnij := get_tree().paused and event.is_action_pressed("ui_cancel")
	if _web and event is InputEventKey and get_tree().paused and Time.get_ticks_msec() - _pauza_od < 300:
		return  # ten sam Esc już oddał mysz i włączył pauzę
	if _web and not get_tree().paused and event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if cofnij or event.is_action_pressed("pauza"):
		_przelacz_pauze()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_ustaw_podpowiedzi(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		_ustaw_podpowiedzi(false)


func _notification(co: int) -> void:
	if co == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not get_tree().paused:
		_przelacz_pauze()


func _przelacz_pauze() -> void:
	var pauza := not get_tree().paused
	get_tree().paused = pauza
	_pauza.visible = pauza
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if pauza or sklep.otwarty() else Input.MOUSE_MODE_CAPTURED
	_mysz_zlapana = false
	if pauza:
		_pauza_od = Time.get_ticks_msec()
		%Dalej.grab_focus()
	else:
		ustawienia.zapisz()
		sklep.wroc()


func _process(dt: float) -> void:
	_fps.text = "%d FPS" % Engine.get_frames_per_second()
	if get_tree().paused:
		return
	if _web:
		# Esc w przeglądarce zabiera grze mysz bez wciśnięcia klawisza w grze.
		var zlapana := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if _mysz_zlapana and not zlapana and not sklep.otwarty():
			_przelacz_pauze()
			return
		_mysz_zlapana = zlapana
	_rozwarcie = lerpf(_rozwarcie, 0.0, 1.0 - exp(-9.0 * dt))
	_celownik.visible = statek.zyje and not statek.autopilot and not statek.kamera.w_wejsciu()
	_predkosc.visible = not statek.autopilot
	_celownik.queue_redraw()
	_predkosc.text = "%d m/s" % roundi(statek.velocity.length())
	_podpowiedz -= dt
	_sterowanie.modulate.a = clampf(_podpowiedz, 0.0, 1.0) * float(not statek.autopilot)


func _rysuj_celownik() -> void:
	var s := _celownik.size / 2.0
	var r := 11.0 + _rozwarcie
	var kolor := NA_CELU if statek.na_celu else TURKUS
	for para: Array in [[kolor.darkened(0.85), 5.0], [kolor, 2.5]]:  # obrys, potem linia
		for k in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_celownik.draw_line(s + k * r, s + k * (r + 9.0), para[0], para[1], true)
		_celownik.draw_circle(s, para[1] * 0.75, para[0])
