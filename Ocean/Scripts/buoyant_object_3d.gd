class_name BuoyantObject3D extends Node3D

@export var float_force := 3.0
@export var probe_container : Node
@export var buoyant_object : RigidBody3D
@export var water_plane : Ocean

@onready var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
#@onready var boat = $RigidBody3D
#@onready var probes = $RigidBody3D/ProbeContainer.get_children()
@onready var physics_material = PhysicsMaterial.new()

var wave_data : Array[WaveData]

#var wave_a = Vector3(1.0, 0.4, 10.0)
#var wave_a_dir = Vector2(1.0, 0.0)
#var wave_b = Vector3(1.0, 0.25, 20.0)
#var wave_b_dir = Vector2(1.0, 1.0)
#var wave_c = Vector3(1.0, 0.15, 1.0)
#var wave_c_dir = Vector2(1.0, 0.5)

var time: float = 0.0
var submerged := false

func _ready():
	float_force = float_force / probe_container.get_child_count()
	physics_material.friction = 0
	buoyant_object.physics_material_override = physics_material
	update_wave_parameters()

func _physics_process(delta):
	time += delta
	submerged = false
	#update_wave_parameters() # Ensure parameters are up-to-date
	update_probes()
	for p in probe_container.get_children():
		var water_height = get_height(p.global_position)
		var depth = water_height - p.global_position.y
		if depth > 0:
			submerged = true
			apply_buoyancy_force(p, depth)

func update_wave_parameters():
	var waves = water_plane.material.get_shader_parameter("waves")
	print(waves)
	#for wave in waves:
		#print(wave.amplitude)
	#wave_a = water_material.get_shader_parameter("wave_a")
	#wave_a_dir = water_material.get_shader_parameter("wave_a_dir")
	#wave_b = water_material.get_shader_parameter("wave_b")
	#wave_b_dir = water_material.get_shader_parameter("wave_b_dir")
	#wave_c = water_material.get_shader_parameter("wave_c")
	#wave_c_dir = water_material.get_shader_parameter("wave_c_dir")

func get_gerstner_wave_height(amplitude : float, steepness : float, wavelength : float, wave_dir : Vector2, given_position : Vector3, given_time : float) -> float:
	
	var wave_number : float  = 2.0 * PI / wavelength
	var spatial_frequency : float  = sqrt(9.8 / wave_number)
	var dir : Vector2 = wave_dir.normalized()
	var f : float = wave_number * (dir.dot(Vector2(given_position.x, given_position.z)) - (spatial_frequency * given_time))
	var a : float  = steepness / wave_number
	
	return amplitude * a * sin(f)

func get_height(given_position : Vector3) -> float:
	var height = 0.0
	for wave in wave_data:
		height += get_gerstner_wave_height(wave.amplitude, wave.steepness, wave.wavelength, wave.direction, given_position, time / 2.0)
	
	return height

func apply_buoyancy_force(p : Node3D, depth : float) -> void:
	var buoyancy_force = Vector3.UP * float_force * gravity * depth
	buoyant_object.apply_force(buoyancy_force, p.global_position - buoyant_object.global_transform.origin)

func update_probes():
	for p in probe_container.get_children():
		p.global_transform = p.global_transform

#func apply_dampening():
	
