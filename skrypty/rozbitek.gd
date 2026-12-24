class_name Rozbitek
extends Node3D
## Kosmita wyrzucony z rozbitego pojazdu: koziołkuje, macha i znika.

const CZAS := 3.6

var _wiek := 0.0
var _v := Vector3.ZERO
var _os := Vector3.UP
var _obrot := 0.0
var _skala := 1.0


func przejmij(kosmita: Node3D, skala: float, v: Vector3) -> void:
	add_child(kosmita)
	# Obraca się wokół brzucha, a nie wokół stóp.
	kosmita.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, -0.9, 0.0))
	global_position += global_basis.y * 0.9 * skala
	_skala = skala
	_v = v * 0.75 + Vector3(randfn(0.0, 6.0), randf_range(5.0, 13.0), randfn(0.0, 6.0))
	_os = Vector3(randfn(0.0, 1.0), randfn(0.0, 0.4), randfn(0.0, 1.0)).normalized()
	_obrot = randf_range(2.0, 4.0)
	# Gasi biały błysk ostatniego trafienia.
	for siatka: MeshInstance3D in kosmita.find_children("*", "MeshInstance3D", true, false):
		siatka.set_instance_shader_parameter("blask", 0.0)
	var odtwarzacz: AnimationPlayer = kosmita.find_child("AnimationPlayer", true, false)
	odtwarzacz.get_animation("macha").loop_mode = Animation.LOOP_LINEAR
	odtwarzacz.play("macha", 0.25, 1.6)
	_process(0.0)


func _process(dt: float) -> void:
	_wiek += dt
	if _wiek > CZAS:
		queue_free()
		return
	global_position += _v * dt
	var baza := global_basis.orthonormalized().rotated(_os, _obrot * dt)
	global_basis = baza.scaled_local(Vector3.ONE * _skala * (1.0 - smoothstep(CZAS - 0.7, CZAS, _wiek) * 0.99))
