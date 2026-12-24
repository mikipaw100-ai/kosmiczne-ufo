class_name Sklep
extends Control
## Sklep w hangarze bazy: cztery ulepszenia, rakiety i przycisk odlotu. Działa na padzie, klawiaturze i myszy.

signal odlot
signal kupiono(nazwa: String)

@export var postep: Postep

var _pokaz := 0.0
var _otwarty := false

@onready var _karty: HBoxContainer = $Karty
@onready var _odlec: Button = $Odlec
@onready var _stan: Label = $Stan
@onready var _podpowiedz: Label = $Podpowiedz
@onready var _brak: AudioStreamPlayer = $DzwiekBrak
@onready var _wybor: AudioStreamPlayer = $DzwiekWybor


func _ready() -> void:
	hide()
	for karta: Karta in _karty.get_children():
		karta.postep = postep
		karta.pressed.connect(_kup.bind(karta))
		karta.focus_entered.connect(_stuknij)
		karta.focus_neighbor_bottom = karta.get_path_to(_odlec)
	_odlec.pressed.connect(zamknij)
	_odlec.focus_entered.connect(_stuknij)
	_odlec.mouse_entered.connect(_odlec.grab_focus)
	postep.zmiana.connect(_odswiez)
	_odswiez()


func otworz() -> void:
	_otwarty = true
	_pokaz = 0.0
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_odswiez()
	wroc()


## Zaznacza kartę: pierwszą, na którą gracza stać, a jak żadnej, to pierwszą z brzegu.
func wroc() -> void:
	if not _otwarty:
		return
	for karta: Karta in _karty.get_children():
		if postep.stac(karta.ulepszenie):
			karta.grab_focus()
			return
	_karty.get_child(0).grab_focus()


func zamknij() -> void:
	if not _otwarty:
		return
	_otwarty = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var zaznaczone := get_viewport().gui_get_focus_owner()
	if zaznaczone:
		zaznaczone.release_focus()
	odlot.emit()


func otwarty() -> bool:
	return _otwarty


func _input(event: InputEvent) -> void:
	if _otwarty and event.is_action_pressed("ui_cancel"):
		zamknij()
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	_pokaz = move_toward(_pokaz, float(_otwarty), dt / 0.35)
	visible = _otwarty or _pokaz > 0.0
	modulate.a = _pokaz
	_karty.position.y = size.y - 372.0 + (1.0 - ease(_pokaz, 0.4)) * 90.0
	if _otwarty and get_viewport().gui_get_focus_owner() == null:
		wroc()


func _stuknij() -> void:
	if _pokaz > 0.2:
		_wybor.play()


func _kup(karta: Karta) -> void:
	if not _otwarty or _pokaz < 0.6:
		return
	if postep.kup(karta.ulepszenie):
		karta.kupiona()
		kupiono.emit(karta.ulepszenie)
	else:
		karta.za_droga()
		_brak.play()


func _odswiez() -> void:
	_stan.text = str(postep.krysztaly)


## Podpowiedź zależy od tego, czym ktoś gra.
func ustaw_podpowiedz(na_padzie: bool) -> void:
	_podpowiedz.text = "A: kup     B: odleć" if na_padzie else "Strzałki albo mysz: wybór     Enter: kup     Esc: odleć"
