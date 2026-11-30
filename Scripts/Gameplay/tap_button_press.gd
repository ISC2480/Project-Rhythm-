extends Node3D


@onready var button1_anim: AnimationPlayer = $Button1PressAnim
@onready var button2_anim: AnimationPlayer = $Button2PressAnim
@onready var button3_anim: AnimationPlayer = $Button3PressAnim
@onready var button4_anim: AnimationPlayer = $Button4PressAnim

# Reference to our shared input handler.
@onready var input_handler: InputHandler = get_node_or_null("../../../InputHandler") as InputHandler

# References to each button's visible face.
@onready var button_faces: Array[MeshInstance3D] = [
	$"Project_Rhythm_Button1/world/03_Button_Face",
	$"Project_Rhythm_Button2/world/03_Button_Face",
	$"Project_Rhythm_Button3/world/03_Button_Face",
	$"Project_Rhythm_Button4/world/03_Button_Face"
]

# Stores the original material for each of the four TapButtons.
# Used to restore their original colors after color shifting.
var original_materials: Array[Material] = []

# No visual color has been selected yet.
var selected_color: int = -1


# Runs once when the game starts.
func _ready() -> void:

	# Save the original material of each TapButton.
	for face in button_faces:
		original_materials.append(face.material_override)


# Runs every frame.
func _process(_delta: float) -> void:

	# =========================
	# BUTTON PRESS ANIMATIONS
	# =========================

	if Input.is_action_just_pressed("lane1"):
		button1_anim.play("Button1Press")

	if Input.is_action_just_pressed("lane2"):
		button2_anim.play("Button2Press")

	if Input.is_action_just_pressed("lane3"):
		button3_anim.play("Button3Press")

	if Input.is_action_just_pressed("lane4"):
		button4_anim.play("Button4Press")


	# =========================
	# SHARED COLOR SELECTION
	# =========================

	# Find the gameplay input handler if not already assigned.
	if input_handler == null:
		var current_scene = get_tree().current_scene

		if current_scene != null:
			input_handler = current_scene.get_node_or_null(
				"InputHandler"
			) as InputHandler

		if input_handler == null:
			return

	# Get the active color from our shared input handler.
	var active_color: int = input_handler.get_selected_color()

	# Restore original button colors when neutral.
	if active_color == Settings.NoteColor.COLOR_3:
		reset_button_colors()

	# Apply red or blue when a color shift is active.
	else:
		switch_color(active_color)


# =========================
# CHANGE BUTTON COLORS
# =========================

func switch_color(new_color: int) -> void:

	# Avoid applying the same color every frame.
	if selected_color == new_color:
		return

	# Store the currently selected visual color.
	selected_color = new_color

	# Get the selected color from settings.
	var color_value: Color = Settings.noteColors[new_color]

	# Go through all four TapButton faces.
	for face in button_faces:

		# Create a new material for the selected color.
		var material := StandardMaterial3D.new()

		# Change the material's color.
		material.albedo_color = color_value

		# Apply the material to the button face.
		face.material_override = material


# =========================
# RESTORE BUTTON COLORS
# =========================

func reset_button_colors() -> void:

	# Don't reset repeatedly when already neutral.
	if selected_color == -1:
		return

	# Set the current visual color back to neutral.
	selected_color = -1

	# Restore each button's original material.
	for i in range(button_faces.size()):
		button_faces[i].material_override = original_materials[i]
