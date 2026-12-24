class_name Planeta
extends Node3D
## Jedna planeta w tle: obraca się powoli i świeci od strony słońca.

const POWIERZCHNIA := preload("res://shadery/planeta.gdshader")
const OTOCZKA := preload("res://shadery/atmosfera.gdshader")

## Obrót wokół osi, stopnie na sekundę.
@export var obrot := 0.6
@export var jasnosc := 1.0
@export var atmosfera := Color(0.35, 0.65, 1.0)
## 0 = bez poświaty.
@export_range(0.0, 2.0) var moc_atmosfery := 0.0
## Promień wewnętrzny i zewnętrzny pierścienia, który rzuca cień na planetę.
@export var pierscien := Vector2.ZERO

var _obracane: Array[Node3D] = []
var _materialy: Array[ShaderMaterial] = []


func _ready() -> void:
	for czesc: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var z_pierscienia := "pierscien" in String(czesc.name)
		var material := _material(POWIERZCHNIA)
		material.set_shader_parameter("jasnosc", jasnosc)
		material.set_shader_parameter("pierscien", pierscien)
		material.set_shader_parameter("to_pierscien", z_pierscienia)
		czesc.material_override = material
		czesc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not z_pierscienia:
			_obracane.append(czesc)
	if moc_atmosfery > 0.0:
		_dodaj_atmosfere()


## `slonce` to kierunek do słońca w świecie, `strona` to kierunek od gracza do planety.
func oswietl(slonce: Vector3, strona: Vector3) -> void:
	# Planety stojące pod słońce byłyby prawie czarne, więc dostają światło trochę od gracza.
	var brakuje := maxf(0.5 - slonce.dot(-strona), 0.0)
	var kierunek := (slonce - strona * brakuje).normalized()
	for material in _materialy:
		material.set_shader_parameter("slonce", kierunek)


func _process(dt: float) -> void:
	for czesc in _obracane:
		czesc.rotate_object_local(Vector3.UP, deg_to_rad(obrot) * dt)


func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_materialy.append(material)
	return material


func _dodaj_atmosfere() -> void:
	var kula := SphereMesh.new()
	kula.radius = 1.25
	kula.height = 2.5
	kula.radial_segments = 48
	kula.rings = 24
	var otoczka := MeshInstance3D.new()
	otoczka.mesh = kula
	otoczka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := _material(OTOCZKA)
	material.set_shader_parameter("kolor", atmosfera)
	material.set_shader_parameter("moc", moc_atmosfery)
	otoczka.material_override = material
	add_child(otoczka)
