class_name Planety
extends Node3D
## Planety w tle. Cały zestaw leci razem z kamerą, więc zawsze wyglądają na bardzo odległe.
## Miejsce i wielkość każdej planety ustawia się w scenie planety.tscn.

@export var kamera: Camera3D
@export var slonce: DirectionalLight3D


func _ready() -> void:
	for planeta: Planeta in get_children():
		planeta.oswietl(slonce.global_basis.z, planeta.position.normalized())
	_process.call_deferred(0.0)


func _process(_dt: float) -> void:
	global_position = kamera.global_position
