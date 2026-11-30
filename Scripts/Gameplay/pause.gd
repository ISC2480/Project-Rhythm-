extends Control

@export var settings_scene: PackedScene

@onready var animation_player = $AnimationPlayer


# =========================
# MENU BUTTON REFERENCES
# =========================

@onready var resume_button: Button = $MarginContainer/VBoxContainer/Resume
@onready var options_button: Button = $MarginContainer/VBoxContainer/Options
@onready var main_menu_button: Button = $"MarginContainer/VBoxContainer/Main Menu"
@onready var exit_button: Button = $MarginContainer/VBoxContainer/Exit

@onready var menu_buttons: Array[Button] = [
	resume_button,
	options_button,
	main_menu_button,
	exit_button
]

var paused: bool = false
var settings: Control


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	hide()

	paused = false

	process_mode = Node.PROCESS_MODE_ALWAYS

	add_to_group("pause")

	# Remove the inherited Quit connection
	# if the Main Menu button was duplicated from Exit.
	if main_menu_button.pressed.is_connected(_on_exit_pressed):
		main_menu_button.pressed.disconnect(_on_exit_pressed)

	# Connect the Main Menu button.
	if not main_menu_button.pressed.is_connected(_on_main_menu_pressed):
		main_menu_button.pressed.connect(_on_main_menu_pressed)

	# Configure keyboard and mouse navigation.
	for i in range(menu_buttons.size()):

		var button: Button = menu_buttons[i]

		# Enable keyboard focus.
		button.focus_mode = Control.FOCUS_ALL

		# Determine the previous and next buttons.
		var previous_index: int = (
			i - 1 + menu_buttons.size()
		) % menu_buttons.size()

		var next_index: int = (
			i + 1
		) % menu_buttons.size()

		# Configure Up and Down navigation.
		button.focus_neighbor_top = button.get_path_to(
			menu_buttons[previous_index]
		)

		button.focus_neighbor_bottom = button.get_path_to(
			menu_buttons[next_index]
		)

		# Display pointing hand cursor.
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		# Synchronize mouse and keyboard selection.
		button.mouse_entered.connect(button.grab_focus)

	# Restore keyboard focus when returning from Settings.
	visibility_changed.connect(_on_menu_visibility_changed)


# =========================
# RESTORE MENU FOCUS
# =========================

func _on_menu_visibility_changed() -> void:

	if is_visible_in_tree():
		resume_button.grab_focus()


# =========================
# PAUSE INPUT
# =========================

func _process(_delta: float) -> void:

	# Prevent pause input while Settings is open.
	if is_instance_valid(settings):
		return

	# Prevent opening Pause Menu during Game Over.
	if not paused and get_tree().paused:
		return

	if Input.is_action_just_pressed("pause"):
		pausemenu()


# =========================
# RESUME GAMEPLAY
# =========================

func _on_resume_pressed() -> void:

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	hide()

	get_tree().paused = false

	paused = false


# =========================
# OPEN SETTINGS
# =========================

func _on_options_pressed() -> void:

	# Prevent duplicate Settings menus.
	if is_instance_valid(settings):
		return

	# Load the shared Settings scene if none is assigned.
	if settings_scene == null:
		settings_scene = preload("res://Scenes/settings.tscn")

	# Create the Settings menu.
	settings = settings_scene.instantiate() as Control

	settings.process_mode = Node.PROCESS_MODE_ALWAYS

	# Tell Settings to return to the Pause Menu.
	settings.previous_menu = self

	get_parent().add_child(settings)

	# Hide Pause Menu while Settings is open.
	hide()

	settings.show()


# =========================
# RETURN TO MAIN MENU
# =========================

func _on_main_menu_pressed() -> void:

	# Restore the mouse cursor for menu interaction.
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Unpause the scene tree before leaving gameplay.
	get_tree().paused = false

	paused = false

	# Return to Angel's Main Menu.
	get_tree().change_scene_to_file(
		"res://Scenes/main_menu.tscn"
	)


# =========================
# EXIT GAME
# =========================

func _on_exit_pressed() -> void:

	get_tree().quit()


# =========================
# TOGGLE PAUSE MENU
# =========================

func pausemenu() -> void:

	if paused:

		_on_resume_pressed()

	else:

		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

		show()

		animation_player.play("PauseAnimation")

		get_tree().paused = true

		paused = true

		# Automatically highlight Resume.
		resume_button.grab_focus()
