class_name Rakiety
extends Node3D
## Rakiety samonaprowadzające gracza: wybór celu, odpalanie, wybuchy i rakiety wiszące na statku.
##
## Zapas trzyma Postep. Dokupić je można tylko w bazie.

## Wysyłany, gdy gracz chce strzelić, a nie może.
signal nie_wyszlo(powod: String)

@export var statek: Statek
@export var kamera: Camera3D
@export var wrogowie: Wrogowie
@export var asteroidy: Asteroidy
@export var postep: Postep
@export var scena: PackedScene
## W co rakieta uderza po drodze. Każdy musi mieć sprawdz_trafienie(od, do, moc) -> bool.
@export var przeszkody: Array[Node] = []

@export_group("Siła")
## Ile życia zabiera środek wybuchu. Miniguny zabierają 26 na sekundę.
@export var moc := 45.0
## Jak daleko sięga wybuch, m.
@export var zasieg_wybuchu := 8.0
## Jak daleko może być cel, m.
@export var zasieg := 280.0
## Najkrótsza przerwa między rakietami, s.
@export var odstep := 0.28

## Kosmita, w którego poleci następna rakieta, albo null.
var cel: Wrog
var w_locie: Array[Rakieta] = []

var _przerwa := 0.0
var _chce := 0.0  # pamięta naciśnięcie przez chwilę
var _ktora := 0
var _zaladowana := [1.0, 1.0]  # 0..1, jak daleko wsunęła się nowa rakieta

@onready var _dzwiek: AudioStreamPlayer = $DzwiekStart
@onready var _dzwiek_brak: AudioStreamPlayer = $DzwiekBrak


func _ready() -> void:
	# Pokazuje rakietę raz daleko poza ekranem, żeby pierwszy strzał nie zaciął gry.
	var proba: Rakieta = scena.instantiate()
	add_child(proba)
	proba.set_process(false)
	proba.global_position = Vector3(0.0, -4000.0, 0.0)
	get_tree().create_timer(1.0).timeout.connect(proba.queue_free)


func _process(dt: float) -> void:
	_przerwa = maxf(_przerwa - dt, 0.0)
	_chce = maxf(_chce - dt, 0.0)
	var moze: bool = statek.zyje and not statek.autopilot and not kamera.w_wejsciu()
	var dotychczas: Wrog = cel if is_instance_valid(cel) else null
	cel = null
	if moze and postep.rakiety > 0:
		cel = wybierz_cel(kamera.global_position, -statek.baza_celu().z, dotychczas)
	if not moze:
		_chce = 0.0
	elif Input.is_action_just_pressed("rakieta"):
		_chce = odstep + 0.05
	if _chce > 0.0 and _przerwa <= 0.0:
		_chce = 0.0
		_sprobuj()
	_pokaz_na_statku(dt)


func _sprobuj() -> void:
	_przerwa = odstep
	if postep.rakiety > 0 and cel:
		_odpal()
		return
	_dzwiek_brak.play()
	nie_wyszlo.emit("Nie widać kosmitów dla rakiety" if postep.rakiety > 0 else "Nie masz rakiet. Kup je w bazie!")


func _odpal() -> void:
	postep.rakiety -= 1
	var i := _ktora
	_ktora = 1 - i
	_zaladowana[i] = 0.0
	var skad: Transform3D = statek.get_global_transform_interpolated() * statek.wyrzutnie[i].get_parent().transform
	var rakieta: Rakieta = scena.instantiate()
	rakieta.rakiety = self
	rakieta.cel = cel
	add_child(rakieta)
	w_locie.append(rakieta)
	var na_bok: Vector3 = skad.basis.x.normalized() * signf(statek.wyrzutnie[i].position.x)
	rakieta.odpal(skad * statek.wyrzutnie[i].position, -skad.basis.z.normalized(), na_bok, statek.velocity)
	statek.odrzut_rakiety(i)
	_dzwiek.pitch_scale = randf_range(0.94, 1.08)
	_dzwiek.play()


## Kosmita najbliżej kierunku `kierunek`. Pomija tych, na których leci już dość rakiet.
func wybierz_cel(skad: Vector3, kierunek: Vector3, dotychczas: Wrog = null, oprocz: Rakieta = null) -> Wrog:
	var najlepszy: Wrog = null
	var najmniej := INF
	for wrog in wrogowie.lista:
		var droga := wrog.global_position - skad
		if droga.length() > zasieg:
			continue
		var ocena := kierunek.angle_to(droga) + droga.length() / zasieg * 0.3
		if _leci_na(wrog, oprocz) * moc >= wrog.zycie:
			ocena += 4.0
		if wrog == dotychczas:
			ocena -= 0.06  # cel nie przeskakuje bez powodu
		if ocena < najmniej:
			najmniej = ocena
			najlepszy = wrog
	return najlepszy


func _leci_na(wrog: Wrog, oprocz: Rakieta) -> int:
	var ile := 0
	for rakieta in w_locie:
		ile += int(rakieta != oprocz and is_instance_valid(rakieta.cel) and rakieta.cel == wrog)
	return ile


## Wybuch rakiety rani wszystkich kosmitów dookoła i kruszy skały.
func wybuchnij(rakieta: Rakieta, gdzie: Vector3) -> void:
	w_locie.erase(rakieta)
	wrogowie.wybuch(gdzie, 5.5, rakieta.niesie * 0.6, Color(0.35, 1.0, 0.84), Color(0.24, 0.21, 0.31))
	wrogowie.uderz_wokol(gdzie, zasieg_wybuchu, moc)
	asteroidy.uderz_wokol(gdzie, zasieg_wybuchu * 0.7)
	kamera.wstrzasnij(0.5 * clampf(1.0 - gdzie.distance_to(kamera.global_position) / 70.0, 0.0, 1.0))
	rakieta.queue_free()


## Na statku wiszą najwyżej dwie. Po strzale z tyłu wsuwa się następna.
func _pokaz_na_statku(dt: float) -> void:
	for i in 2:
		_zaladowana[i] = minf(_zaladowana[i] + dt / 0.45, 1.0)
		var wyrzutnia := statek.wyrzutnie[i]
		wyrzutnia.visible = postep.rakiety > 0
		var rakieta: Node3D = wyrzutnia.get_node("Rakieta")
		# Ostatnia rakieta wisi po tej stronie, z której poleci.
		rakieta.visible = postep.rakiety > 1 or i == _ktora
		var ile := ease(_zaladowana[i], 0.35)
		rakieta.position.z = (1.0 - ile) * 0.9
		rakieta.scale = Vector3.ONE * maxf(ile, 0.01)
