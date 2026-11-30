extends Control


# =========================
# RESULTS LABEL REFERENCES
# =========================

@onready var final_score_value: Label = $ColorRect/FinalScoreValue
@onready var accuracy_label: Label = $ColorRect/AccuracyLabel
@onready var grade_label: Label = $ColorRect/GradeLabel
@onready var performance_label: Label = $ColorRect/PerformanceLabel


# =========================
# MENU BUTTON REFERENCES
# =========================

@onready var retry_button: Button = $ColorRect/VBoxContainer/Retry
@onready var song_select_button: Button = $ColorRect/VBoxContainer/SongSelect
@onready var main_menu_button: Button = $ColorRect/VBoxContainer/MainMenu

@onready var menu_buttons: Array[Button] = [
	retry_button,
	song_select_button,
	main_menu_button
]


# =========================
# PLAYER RESULTS
# =========================

var final_score: int = 0
var final_accuracy: float = 0.0

var final_grade: String = "D"
var performance_message: String = ""


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	# Ensure gameplay is no longer paused.
	get_tree().paused = false

	# Enable mouse interaction.
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Retrieve the final gameplay statistics.
	load_results()

	# Calculate the player's grade.
	calculate_grade()

	# Display the final results.
	update_results_display()

	# Connect the menu buttons.
	retry_button.pressed.connect(_on_retry_pressed)
	song_select_button.pressed.connect(_on_songselect_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

	# Configure keyboard and mouse navigation.
	setup_navigation()

	# Automatically highlight Retry.
	retry_button.grab_focus()


# =========================
# LOAD GAMEPLAY RESULTS
# =========================

func load_results() -> void:

	# Retrieve results saved before leaving gameplay.
	final_score = int(
		get_tree().get_meta("final_score", 0)
	)

	final_accuracy = clampf(
		float(get_tree().get_meta("final_accuracy", 0.0)),
		0.0,
		100.0
	)

	# Clear the stored results after retrieving them.
	if get_tree().has_meta("final_score"):
		get_tree().remove_meta("final_score")

	if get_tree().has_meta("final_accuracy"):
		get_tree().remove_meta("final_accuracy")


# =========================
# LETTER GRADE CALCULATION
# =========================

func calculate_grade() -> void:

	if final_accuracy >= 95.0:

		final_grade = "S"
		performance_message = "Excellent Performance!"

		grade_label.add_theme_color_override(
			"font_color", Color("#FFD447")
		)

	elif final_accuracy >= 85.0:

		final_grade = "A"
		performance_message = "Amazing Work!"

		grade_label.add_theme_color_override(
			"font_color", Color("#22D3EE")
		)

	elif final_accuracy >= 70.0:

		final_grade = "B"
		performance_message = "Great Job!"

		grade_label.add_theme_color_override(
			"font_color", Color("#45E59A")
		)

	elif final_accuracy >= 50.0:

		final_grade = "C"
		performance_message = "Nice Work!"

		grade_label.add_theme_color_override(
			"font_color", Color("#A66CFF")
		)

	else:

		final_grade = "D"
		performance_message = "Keep Going!"

		grade_label.add_theme_color_override(
			"font_color", Color("#FF9F43")
		)


# =========================
# UPDATE RESULTS DISPLAY
# =========================

func update_results_display() -> void:

	# Display the score using seven digits.
	final_score_value.text = "%07d" % final_score

	# Display accuracy to one decimal place.
	accuracy_label.text = (
		"Accuracy: %.1f%%" % final_accuracy
	)

	# Display the earned letter grade.
	grade_label.text = final_grade

	# Display the corresponding positive message.
	performance_label.text = performance_message


# =========================
# KEYBOARD AND MOUSE NAVIGATION
# =========================

func setup_navigation() -> void:

	for i in range(menu_buttons.size()):

		var button: Button = menu_buttons[i]

		button.focus_mode = Control.FOCUS_ALL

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
		button.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND
		)

		# Synchronize mouse and keyboard selection.
		button.mouse_entered.connect(button.grab_focus)


# =========================
# RETRY SONG
# =========================

func _on_retry_pressed() -> void:

	get_tree().paused = false

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# SongDatabase retains the selected song and difficulty.
	get_tree().change_scene_to_file(
		"res://Scenes/gameplay.tscn"
	)


# =========================
# RETURN TO SONG SELECTION
# =========================

func _on_songselect_pressed() -> void:

	get_tree().paused = false

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	get_tree().change_scene_to_file(
		"res://Scenes/song_selection.tscn"
	)


# =========================
# RETURN TO MAIN MENU
# =========================

func _on_main_menu_pressed() -> void:

	get_tree().paused = false

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	get_tree().change_scene_to_file(
		"res://Scenes/main_menu.tscn"
	)
