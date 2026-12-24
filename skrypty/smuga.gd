extends MeshInstance3D
## Świetlna wstęga ciągnąca się za silnikiem.

## Statek gracza albo kosmita: musi mieć miejsce_smugi(punkt) i moc_smugi().
@export var statek: Node3D
## Punkt wylotu silnika względem kadłuba.
@export var punkt: Node3D
@export var czas := 0.55
@export var szerokosc := 0.24
## Najmniejszy odstęp między punktami wstęgi, s. Więcej = lżej dla procesora.
@export var odstep := 0.0

var _punkty: Array[Vector3] = []
var _czasy: Array[float] = []
var _siatka := ImmediateMesh.new()


func _ready() -> void:
	mesh = _siatka
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)


func _process(dt: float) -> void:
	for i in _czasy.size():
		_czasy[i] += dt
	while not _czasy.is_empty() and _czasy[-1] > czas:
		_czasy.pop_back()
		_punkty.pop_back()
	var teraz: Vector3 = statek.miejsce_smugi(punkt)
	# Czoło wstęgi zawsze trzyma się silnika, a nowy punkt powstaje dopiero po odstępie.
	if _czasy.size() > 1 and _czasy[1] < odstep:
		_punkty.pop_front()
		_czasy.pop_front()
	_punkty.push_front(teraz)
	_czasy.push_front(0.0)

	_siatka.clear_surfaces()
	if _punkty.size() < 3:
		return
	var moc: float = statek.moc_smugi()
	var oko := get_viewport().get_camera_3d().global_position
	_siatka.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _punkty.size():
		var kierunek := _punkty[maxi(i - 1, 0)] - _punkty[mini(i + 1, _punkty.size() - 1)]
		var bok := kierunek.cross(oko - _punkty[i]).normalized()
		var zycie := 1.0 - _czasy[i] / czas
		_siatka.surface_set_color(Color(1.0, 1.0, 1.0, zycie * zycie * moc))
		_siatka.surface_set_uv(Vector2(0.0, zycie))
		_siatka.surface_add_vertex(_punkty[i] + bok * szerokosc * zycie)
		_siatka.surface_set_uv(Vector2(1.0, zycie))
		_siatka.surface_add_vertex(_punkty[i] - bok * szerokosc * zycie)
	_siatka.surface_end()
