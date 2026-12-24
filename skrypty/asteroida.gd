class_name Asteroida
extends Node3D
## Jedna lecąca skała: zwykła koziołkuje, a ognista ma ogon jak meteoryt.
## Ruch i zderzenia liczy Asteroidy, tu jest tylko jej stan i wygląd.

@export var skaly: Array[PackedScene] = []
@export var meteoryt: PackedScene
@export var material: ShaderMaterial

static var _siatki := {}

var promien := 2.0
var velocity := Vector3.ZERO
var ognista := false
var zycie := 6.0
## Kosmita, w którego leci, albo null.
var cel: Wrog
## Prędkość względem walki, m/s.
var szybkosc := 60.0
## 0..1, jak pilnie gracz powinien uciekać.
var grozba := 0.0
var ostrzegla := false
## Świeży odłamek przez chwilę w nic nie uderza, s.
var karencja := 0.0
var wiek := 0.0

var _os := Vector3.UP
var _obrot := 0.0
var _blask := 0.0

@onready var _skala: MeshInstance3D = $Skala
@onready var _ogien: Node3D = $Ogien


func _ready() -> void:
	var scena: PackedScene = meteoryt if ognista else skaly.pick_random()
	_skala.mesh = _siatka(scena)
	_skala.material_override = material
	_skala.basis = Basis(_losowy(), randf() * TAU).scaled(Vector3.ONE * promien)
	_skala.set_instance_shader_parameter("zar", 1.0 if ognista else 0.0)
	_os = _losowy()
	_obrot = randf_range(1.5, 3.0) if ognista else randf_range(0.25, 0.9) * 4.0 / maxf(promien, 1.0)
	if ognista:
		_ogien.scale = Vector3.ONE * promien
		$Blask.scale = Vector3.ONE * promien * 6.0
		$Blask.set_instance_shader_parameter("kolor", Color(1.0, 0.45, 0.08))
		$Blask.set_instance_shader_parameter("moc", 0.55)
		$Smuga.szerokosc = promien * 0.75
		var probka: AudioStreamWAV = $Dzwiek.stream
		probka.loop_mode = AudioStreamWAV.LOOP_FORWARD
		probka.loop_end = int(probka.get_length() * probka.mix_rate)
		$Dzwiek.pitch_scale = clampf(2.6 / promien, 0.75, 1.4)
		$Dzwiek.play(randf())
	else:
		for wezel: Node in [_ogien, $Blask, $Smuga, $Dzwiek]:
			wezel.queue_free()
	_process(0.0)


static func _siatka(scena: PackedScene) -> Mesh:
	if not _siatki.has(scena):
		var wzor := scena.instantiate()
		_siatki[scena] = wzor.find_children("*", "MeshInstance3D", true, false)[0].mesh
		wzor.free()
	return _siatki[scena]


static func _losowy() -> Vector3:
	return Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)).normalized()


func _process(dt: float) -> void:
	wiek += dt
	karencja = maxf(karencja - dt, 0.0)
	_skala.rotate(_os, _obrot * dt)
	# Wyłania się z daleka, zamiast wyskakiwać znikąd.
	scale = Vector3.ONE * maxf(smoothstep(0.0, 0.5, wiek), 0.01)
	if ognista and velocity.length() > 1.0:
		var lot := velocity.normalized()
		_ogien.basis = (Basis.looking_at(lot, Vector3.UP if absf(lot.y) < 0.98 else Vector3.RIGHT)
				* Basis(Vector3.RIGHT, PI / 2.0)).scaled_local(Vector3.ONE * promien * 1.12)
		_skala.set_instance_shader_parameter("lot", lot)
	if _blask > 0.0:
		_blask = maxf(_blask - dt / 0.12, 0.0)
		_skala.set_instance_shader_parameter("blask", _blask)


func blysnij() -> void:
	_blask = 1.0


func miejsce_smugi(punkt: Node3D) -> Vector3:
	return punkt.global_position


func moc_smugi() -> float:
	return smoothstep(0.0, 0.5, wiek)
