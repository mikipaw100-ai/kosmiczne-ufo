extends Camera3D
## Kamera za statkiem. Obrót idzie prosto z myszy (zero opóźnienia),
## a pozycja i kąt widzenia pracują miękko, żeby było czuć pęd.

@export var statek: Statek
@export var przesuniecie := Vector3(0.0, 3.7, 8.8)
@export var kat_widzenia := 68.0
## O ile metrów kamera zostaje w tyle przy zwykłej prędkości.
@export var opoznienie := 0.85
@export var sila_wstrzasow := 1.0
## Czas wejścia kamery od przodu statku na starcie, s. 0 = bez wejścia.
@export var czas_wejscia := 3.2

var _lag := Vector3.ZERO
var _wstrzas := 0.0
var _czas := 0.0
var _wejscie_czas := 0.0
var _szum := FastNoiseLite.new()


func _ready() -> void:
	_process.call_deferred(0.0)  # pierwszy kadr także wtedy, gdy gra startuje zapauzowana
	_szum.frequency = 1.0
	statek.strzelono.connect(func() -> void: _wstrzas = minf(_wstrzas + 0.07, 0.34))
	statek.trafiony.connect(func(_skad: Vector3, moc: float) -> void: _wstrzas = minf(_wstrzas + 0.25 + moc * 0.02, 1.0))
	statek.zniszczony.connect(func() -> void: _wstrzas = 1.35)
	statek.zryw_dopalacza.connect(func() -> void: _wstrzas = minf(_wstrzas + 0.55, 0.9))


func _process(dt: float) -> void:
	_czas += dt
	var baza := statek.baza_celu()
	var lokalna := baza.inverse() * statek.velocity / statek.predkosc
	_lag = _lag.lerp((-lokalna * opoznienie).limit_length(2.0), 1.0 - exp(-5.0 * dt))

	_wstrzas = maxf(_wstrzas - dt * 1.5, 0.0)
	var s := _wstrzas * _wstrzas * sila_wstrzasow
	var drganie := Vector3(_szum.get_noise_2d(_czas * 22.0, 0.0),
			_szum.get_noise_2d(_czas * 22.0, 50.0), _szum.get_noise_2d(_czas * 22.0, 99.0))

	var srodek := statek.get_global_transform_interpolated().origin
	if w_wejsciu():
		# Pierwszy ruch gracza przyspiesza wejście, żeby nie czekał na kamerę.
		var pospiech := statek.strzela or statek.ciag > 0.1 or statek.baza_celu().z.z < 0.995
		_wejscie_czas += dt * (4.0 if pospiech else 1.0)
		_wejscie(srodek, baza)
		return
	global_transform = Transform3D(
			baza * Basis.from_euler(drganie * s * Vector3(0.05, 0.05, 0.09)),
			srodek + baza * (przesuniecie + _lag + drganie * s * 0.5))

	var pelna := clampf(statek.velocity.length() / statek.predkosc_dopalacza, 0.0, 1.0)
	var cel := kat_widzenia + pelna * 8.0 + (11.0 if statek.dopalacz else 0.0)
	fov = lerpf(fov, cel, 1.0 - exp(-(7.0 if cel > fov else 3.0) * dt))


func w_wejsciu() -> bool:
	return _wejscie_czas < czas_wejscia


## Na starcie kamera zagląda pilotowi do kabiny i odlatuje za statek.
func _wejscie(srodek: Vector3, baza: Basis) -> void:
	var p := smoothstep(0.25, 1.0, minf(_wejscie_czas / czas_wejscia, 1.0))
	var kat := lerpf(deg_to_rad(158.0), 0.0, p)
	var odleglosc := lerpf(5.2, przesuniecie.z, p)
	var wysokosc := lerpf(2.1, przesuniecie.y, p)
	var skad := srodek + baza * (Vector3(sin(kat) * odleglosc, wysokosc, cos(kat) * odleglosc) + _lag * p)
	var na_pilota := Basis.looking_at(srodek + baza * Vector3(0.0, 1.05, 0.0) - skad, Vector3.UP)
	global_transform = Transform3D(na_pilota.slerp(baza, smoothstep(0.55, 1.0, p)), skad)
