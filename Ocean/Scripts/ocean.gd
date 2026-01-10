class_name Ocean extends MeshInstance3D

@export var time: float = 0.0
#@export var wave_dirs : 
#@export var wave_data : Array[WaveData]
var material: ShaderMaterial

func _ready():
	material = mesh.surface_get_material(0)
	

func _process(delta):
	time += delta
	material.set_shader_parameter("time", time)
