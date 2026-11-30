extends Control

@export var hud: CanvasLayer

var game_over_triggered: bool = false


# =========================
# MENU BUTTON REFERENCES
# =========================

@onready var retry_button: Button = $ColorRect/VBoxContainer/retry
@onready var song_select_button: Button = $ColorRect/VBoxContainer/songselect
@onready var quit_button: Button = $ColorRect/VBoxContainer/quit

@onready var menu_buttons: Array[Button] = [
	retry_button,
	song_select_button,
	quit_button
]


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	# Allow the menu to function while gameplay is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS

	add_to_group("game_over")

	# Configure keyboard and mouse navigation.
	for i in range(menu_buttons.size()):

		var button: Button = menu_buttons[i]

		# Enable keyboard focus.
		button.focus_mode = Control.FOCUS_ALL

		var previous_index: int = (
			i - 1 + menu_buttons.size()
		) % menu_buttons.size()

		var next_index: int = (
			i + 1
		) % menu_buttons.size()

		# Navigate between buttons using Up and Down.
		button.focus_neighbor_top = button.get_path_to(
			menu_buttons[previous_index]
		)

		button.focus_neighbor_bottom = button.get_path_to(
			menu_buttons[next_index]
		)

		# Display a pointing hand when hovering.
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		# Synchronize mouse and keyboard selection.
		button.mouse_entered.connect(button.grab_focus)

	# Hide the Game Over menu until health reaches zero.
	hide()


# =========================
# SHOW GAME OVER
# =========================

func show_game_over() -> void:

	if game_over_triggered:
		return

	game_over_triggered = true

	show()

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Pause gameplay.
	get_tree().paused = true

	# Automatically highlight Retry.
	retry_button.grab_focus()


# =========================
# HEALTH MONITORING
# =========================

func _process(_delta: float) -> void:

	if game_over_triggered:
		return

	if not is_instance_valid(hud):
		push_error("GameOver: HUD is not assigned.")
		set_process(false)
		return

	var health = hud.get("current_health")

	if health != null and health <= 0.0:
		show_game_over()


# =========================
# RETRY SONG
# =========================

func _on_retry_pressed() -> void:

	get_tree().paused = false

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Reload the current song and difficulty.
	get_tree().reload_current_scene()


# =========================
# RETURN TO SONG SELECTION
# =========================

func _on_songselect_pressed() -> void:

	var tree := get_tree()

	tree.paused = false

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	tree.change_scene_to_file(
		"res://Scenes/song_selection.tscn"
	)


# =========================
# QUIT GAME
# =========================

func _on_quit_pressed() -> void:

	get_tree().quit()
