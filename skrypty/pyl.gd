extends MultiMeshInstance3D
## Kosmiczny pył wokół kamery. W pustce tylko po nim widać prędkość.

@export var statek: Statek
@export var ile := 1100
@export var pudelko := 170.0


func _ready() -> void:
	var kwadrat := QuadMesh.new()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = kwadrat
	multimesh.instance_count = ile
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	var los := RandomNumberGenerator.new()
	los.seed = 11
	for i in ile:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		# Pozycja w pudełku i rozmiar; resztę liczy shader.
		multimesh.set_instance_custom_data(i, Color(los.randf() * pudelko, los.randf() * pudelko,
				los.randf() * pudelko, los.randf_range(0.02, 0.055)))
	(material_override as ShaderMaterial).set_shader_parameter("pudelko", pudelko)


func _process(_dt: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("predkosc", statek.velocity)
