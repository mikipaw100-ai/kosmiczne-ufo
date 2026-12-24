extends Camera3D
## Kamera za statkiem. Obrót idzie prosto z myszy (zero opóźnienia),
## a pozycja i kąt widzenia pracują miękko, żeby było czuć pęd.

@export var statek: Statek
@export var przesuniecie := Vector3(0.0, 3.7, 8.8)
@export var kat_widzenia := 68.0
## O ile metrów kamera zostaje w tyle przy zwykłej prędkości.
@export var opoznienie := 0.85
@export var sila_wstrzasow := 1.0
## Kamera nie wchodzi w ściany bazy.
@export var baza: Baza
## Czas wejścia kamery od przodu statku na starcie, s. 0 = bez wejścia.
@export var czas_wejscia := 3.2

## Ujęcie z hangaru: skąd i dokąd patrzy kamera, i jak bardzo ma je pokazać (0..1).
var ujecie := Transform3D.IDENTITY
var ujecie_kat := 60.0
var ujecie_moc := 0.0

var _lag := Vector3.ZERO
var _wstrzas := 0.0
var _czas := 0.0
var _wejscie_czas := 0.0
var _szum := FastNoiseLite.new()
@onready var _kat := fov


func _ready() -> void:
	_process.call_deferred(0.0)  # pierwszy kadr także wtedy, gdy gra startuje zapauzowana
	_szum.frequency = 1.0
	statek.strzelono.connect(func() -> void: _wstrzas = minf(_wstrzas + 0.07, 0.34))
	statek.trafiony.connect(func(_skad: Vector3, moc: float) -> void: _wstrzas = minf(_wstrzas + 0.25 + moc * 0.02, 1.0))
	statek.zniszczony.connect(func() -> void: _wstrzas = 1.35)
	statek.zryw_dopalacza.connect(func() -> void: _wstrzas = minf(_wstrzas + 0.55, 0.9))


func wstrzasnij(ile: float) -> void:
	_wstrzas = maxf(_wstrzas, ile)


func _process(dt: float) -> void:
	_czas += dt
	var patrzy := statek.baza_celu()
	var lokalna := patrzy.inverse() * statek.velocity / statek.predkosc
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
		_wejscie(srodek, patrzy)
		_kat = fov
		return
	global_transform = Transform3D(
			patrzy * Basis.from_euler(drganie * s * Vector3(0.05, 0.05, 0.09)),
			_przed_sciana(srodek, srodek + patrzy * (przesuniecie + _lag + drganie * s * 0.5)))

	var pelna := clampf(statek.velocity.length() / statek.predkosc_dopalacza, 0.0, 1.0)
	var cel := kat_widzenia + pelna * 8.0 + (11.0 if statek.dopalacz else 0.0)
	_kat = lerpf(_kat, cel, 1.0 - exp(-(7.0 if cel > _kat else 3.0) * dt))
	fov = _kat
	if ujecie_moc > 0.0:
		global_transform = global_transform.orthonormalized().interpolate_with(ujecie.orthonormalized(), ujecie_moc)
		fov = lerpf(_kat, ujecie_kat, ujecie_moc)


## Jeśli między statkiem a kamerą stoi ściana bazy, kamera podjeżdża bliżej.
func _przed_sciana(srodek: Vector3, skad: Vector3) -> Vector3:
	if baza == null or not baza.ma_sciany():
		return skad
	var pytanie := PhysicsRayQueryParameters3D.create(srodek, skad, 1, [statek.get_rid()])
	var trafienie := get_world_3d().direct_space_state.intersect_ray(pytanie)
	return skad if trafienie.is_empty() else trafienie.position + trafienie.normal * 0.5


func w_wejsciu() -> bool:
	return _wejscie_czas < czas_wejscia


## Na starcie kamera zagląda pilotowi do kabiny i odlatuje za statek.
func _wejscie(srodek: Vector3, patrzy: Basis) -> void:
	var p := smoothstep(0.25, 1.0, minf(_wejscie_czas / czas_wejscia, 1.0))
	var kat := lerpf(deg_to_rad(158.0), 0.0, p)
	var odleglosc := lerpf(5.2, przesuniecie.z, p)
	var wysokosc := lerpf(2.1, przesuniecie.y, p)
	var skad := srodek + patrzy * (Vector3(sin(kat) * odleglosc, wysokosc, cos(kat) * odleglosc) + _lag * p)
	var na_pilota := Basis.looking_at(srodek + patrzy * Vector3(0.0, 1.05, 0.0) - skad, Vector3.UP)
	global_transform = Transform3D(na_pilota.slerp(patrzy, smoothstep(0.55, 1.0, p)), skad)
