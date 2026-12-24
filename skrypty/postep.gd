class_name Postep
extends Node
## Kryształy, ulepszenia, rakiety i ostatnia odparta fala. Zapisuje się samo,
## więc po ponownym włączeniu gra idzie dalej od tego miejsca.

## Wysyłany po każdej zmianie kryształów albo ulepszeń.
signal zmiana

const PLIK := "user://postep.cfg"
const NAJWYZSZY := 5
## Cena kolejnych poziomów, w kryształach.
const KOSZTY: Array[int] = [8, 14, 22, 32, 45]
const ULEPSZENIA: Array[String] = ["miniguny", "oslona", "dopalacz", "bateria"]
## Rakiety to nie ulepszenie: zużywają się i trzeba je dokupować.
const RAKIETY := "rakiety"
const NAJWIECEJ_RAKIET := 12
const PACZKA_RAKIET := 3
const CENA_RAKIETY := 2

@export var statek: Statek
@export var pociski: Pociski
@export var wrogowie: Wrogowie
## Wyłącz, żeby każda gra zaczynała się od zera.
@export var zapisuj := true

@export_group("Ile daje jeden poziom")
## O ile mocniejszy jest każdy pocisk (0.25 = 25%).
@export var moc_strzalu := 0.25
## Dodatkowe punkty osłony.
@export var punkty_oslony := 20.0
## Szybszy dopalacz, m/s.
@export var predkosc := 8.0
## Szybsze ładowanie osłony, punkty na sekundę.
@export var ladowanie := 6.0
## O ile krócej osłona czeka po trafieniu, s.
@export var krotsze_czekanie := 0.4

var krysztaly := 0
var rakiety := 0
var poziomy := {"miniguny": 0, "oslona": 0, "dopalacz": 0, "bateria": 0}

# Wartości statku bez żadnych ulepszeń.
@onready var _moc := pociski.moc
@onready var _skala := pociski.skala
@onready var _oslona := statek.oslona_pelna
@onready var _dopalacz := statek.predkosc_dopalacza
@onready var _zryw := statek.sila_zrywu
@onready var _ladowanie := statek.ladowanie_oslony
@onready var _czekanie := statek.czekanie_oslony


func _ready() -> void:
	_wczytaj()
	zastosuj()
	statek.oslona = statek.oslona_pelna
	wrogowie.fala_odparta.connect(func(_numer: int) -> void: zapisz())


func _exit_tree() -> void:
	zapisz()


func dodaj(ile: int) -> void:
	krysztaly += ile
	zmiana.emit()


## Cena następnego poziomu albo -1, gdy wszystko już kupione.
func koszt(nazwa: String) -> int:
	if nazwa == RAKIETY:
		return paczka() * CENA_RAKIETY if paczka() > 0 else -1
	return KOSZTY[poziomy[nazwa]] if poziomy[nazwa] < NAJWYZSZY else -1


## Ile rakiet kupuje się naraz: trzy, a mniej, gdy brakuje kryształów albo miejsca.
func paczka() -> int:
	var miejsce := mini(PACZKA_RAKIET, NAJWIECEJ_RAKIET - rakiety)
	return clampi(krysztaly / CENA_RAKIETY, 1, miejsce) if miejsce > 0 else 0


func stac(nazwa: String) -> bool:
	return koszt(nazwa) >= 0 and krysztaly >= koszt(nazwa)


func na_cos_stac() -> bool:
	return ULEPSZENIA.any(stac)


func kup(nazwa: String) -> bool:
	if not stac(nazwa):
		return false
	var ile := paczka()
	krysztaly -= koszt(nazwa)
	if nazwa == RAKIETY:
		rakiety += ile
	else:
		poziomy[nazwa] += 1
		zastosuj()
	zapisz()
	zmiana.emit()
	return true


## Liczba, którą zmienia ulepszenie, na podanym poziomie.
func wartosc(nazwa: String, poziom: int) -> float:
	match nazwa:
		"miniguny":
			return 100.0 * (1.0 + moc_strzalu * poziom)
		"oslona":
			return _oslona + punkty_oslony * poziom
		"dopalacz":
			return _dopalacz + predkosc * poziom
		_:
			return _ladowanie + ladowanie * poziom


## Wpisuje kupione ulepszenia do statku i pocisków.
func zastosuj() -> void:
	pociski.moc = _moc * wartosc("miniguny", poziomy.miniguny) / 100.0
	pociski.skala = _skala * (1.0 + 0.06 * poziomy.miniguny)
	statek.oslona_pelna = wartosc("oslona", poziomy.oslona)
	statek.predkosc_dopalacza = wartosc("dopalacz", poziomy.dopalacz)
	statek.sila_zrywu = _zryw + 3.0 * poziomy.dopalacz
	statek.ladowanie_oslony = wartosc("bateria", poziomy.bateria)
	statek.czekanie_oslony = maxf(_czekanie - krotsze_czekanie * poziomy.bateria, 0.5)


func zapisz() -> void:
	if not zapisuj:
		return
	var plik := ConfigFile.new()
	plik.set_value("postep", "krysztaly", krysztaly)
	plik.set_value("postep", "rakiety", rakiety)
	plik.set_value("postep", "fala", wrogowie.odparte)
	plik.set_value("postep", "zestrzeleni", wrogowie.zestrzeleni)
	for nazwa in ULEPSZENIA:
		plik.set_value("ulepszenia", nazwa, poziomy[nazwa])
	plik.save(PLIK)


## Kasuje postęp. Po tym trzeba wczytać scenę od nowa.
func wyczysc() -> void:
	krysztaly = 0
	rakiety = 0
	wrogowie.odparte = 0
	wrogowie.zestrzeleni = 0
	for nazwa in ULEPSZENIA:
		poziomy[nazwa] = 0
	zapisz()


func _wczytaj() -> void:
	var plik := ConfigFile.new()
	if not zapisuj or plik.load(PLIK) != OK:
		return
	krysztaly = maxi(int(plik.get_value("postep", "krysztaly", 0)), 0)
	rakiety = clampi(int(plik.get_value("postep", "rakiety", 0)), 0, NAJWIECEJ_RAKIET)
	wrogowie.odparte = maxi(int(plik.get_value("postep", "fala", 0)), 0)
	wrogowie.fala = wrogowie.odparte
	wrogowie.zestrzeleni = maxi(int(plik.get_value("postep", "zestrzeleni", 0)), 0)
	for nazwa in ULEPSZENIA:
		poziomy[nazwa] = clampi(int(plik.get_value("ulepszenia", nazwa, 0)), 0, NAJWYZSZY)
