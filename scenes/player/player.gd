
extends CharacterBody3D

@export var speed: float = 3.0
@export var mouse_sensitivity: float = 0.002

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:

	# Appliquer la gravité
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Récupérer les commandes du joueur
	var input_dir := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)

	# Calculer la direction du déplacement
	var direction := transform.basis * Vector3(
		input_dir.x,
		0,
		input_dir.y
	)

	# Appliquer la vitesse horizontale
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	# Déplacer le personnage avec les collisions
	move_and_slide()
	
	
func _unhandled_input(event: InputEvent) -> void:

	# Libérer la souris avec Échap
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	# Capturer à nouveau la souris avec un clic gauche
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Contrôler la rotation de la caméra
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

			# Rotation horizontale du joueur
			rotate_y(-event.screen_relative.x * mouse_sensitivity)

			# Rotation verticale de la caméra
			camera.rotation.x -= event.screen_relative.y * mouse_sensitivity

			# Limiter la rotation verticale
			camera.rotation.x = clampf(
				camera.rotation.x,
				deg_to_rad(-85),
				deg_to_rad(85)
			)

func _process(_delta: float) -> void:
	Engine.get_frames_per_second()
