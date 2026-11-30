extends Control


# ==================================================
# DIFFICULTY SELECTION
# ==================================================

# References to the difficulty boxes.
@onready var difficulty_boxes = [
	$DifficultyList/EasyBox,
	$DifficultyList/MediumBox,
	$DifficultyList/HardBox,
	$DifficultyList/BackBox
]

# References to the difficulty labels.
@onready var difficulty_labels = [
	$DifficultyList/EasyLabel,
	$DifficultyList/MediumLabel,
	$DifficultyList/HardLabel,
	$DifficultyList/BackLabel
]

# Reference to the selected song title.
@onready var song_title = $DifficultyList/SongTitle

# Reference to the heading.
@onready var difficulty_heading = $DifficultyList/DifficultyHeading

# Available menu options.
var difficulties: Array[String] = [
	"Easy",
	"Medium",
	"Hard",
	"Back"
]

var selected_option: int = 0

# Stores whether each menu option is available.
var available_options: Array[bool] = [
	false,
	false,
	false,
	true
]

# Menu selection colors.
var normal_color: Color = Color("#FFFFFF")
var selected_color: Color = Color("#FFFF00")
var disabled_color: Color = Color(0.35, 0.35, 0.35, 0.5)


# ==================================================
# INITIAL SETUP
# ==================================================

func _ready() -> void:

	# Display the selected song's actual title.
	song_title.text = SongDatabase.get_song_title()

	# Prevent headings from blocking mouse interaction.
	song_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	difficulty_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Check which difficulties have valid chart files.
	for i in range(3):
		available_options[i] = SongDatabase.is_difficulty_available(
			difficulties[i]
		)

	# Back is always available.
	available_options[3] = true

	# Connect mouse interaction.
	for i in range(difficulty_boxes.size()):

		if available_options[i]:

			difficulty_boxes[i].mouse_filter = Control.MOUSE_FILTER_STOP

			difficulty_boxes[i].mouse_default_cursor_shape = (
				Control.CURSOR_POINTING_HAND
			)

			difficulty_boxes[i].mouse_entered.connect(
				_on_option_hovered.bind(i)
			)

			difficulty_boxes[i].gui_input.connect(
				_on_option_clicked.bind(i)
			)

		else:

			# Disable mouse interaction for unavailable difficulties.
			difficulty_boxes[i].mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Prevent labels from blocking clicks.
	for label in difficulty_labels:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Automatically select the first available difficulty.
	for i in range(available_options.size()):

		if available_options[i]:
			selected_option = i
			break

	update_selection()


# ==================================================
# MOUSE INPUT
# ==================================================

func _on_option_hovered(option_index: int) -> void:

	if not available_options[option_index]:
		return

	selected_option = option_index

	update_selection()


func _on_option_clicked(
	event: InputEvent,
	option_index: int
) -> void:

	if not available_options[option_index]:
		return

	if event is InputEventMouseButton:

		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:

			selected_option = option_index

			update_selection()

			confirm_selection()


# ==================================================
# KEYBOARD AND CONTROLLER INPUT
# ==================================================

func _unhandled_input(event: InputEvent) -> void:

	# Ignore repeated keyboard inputs.
	if event.is_echo():
		return

	# Move down using keyboard, D-pad or analog stick.
	if event.is_action_pressed("ui_down"):

		move_selection(1)

		get_viewport().set_input_as_handled()

	# Move up using keyboard, D-pad or analog stick.
	elif event.is_action_pressed("ui_up"):

		move_selection(-1)

		get_viewport().set_input_as_handled()

	# Confirm using Enter or controller Cross.
	elif event.is_action_pressed("ui_accept"):

		get_viewport().set_input_as_handled()

		confirm_selection()

	# Return using Escape or controller Circle.
	elif event.is_action_pressed("ui_cancel"):

		get_viewport().set_input_as_handled()

		go_back()


# ==================================================
# MENU NAVIGATION
# ==================================================

func move_selection(direction: int) -> void:

	# Skip unavailable difficulties.
	for i in range(difficulty_boxes.size()):

		selected_option = (
			selected_option
			+ direction
			+ difficulty_boxes.size()
		) % difficulty_boxes.size()

		if available_options[selected_option]:
			break

	update_selection()


# ==================================================
# VISUAL SELECTION
# ==================================================

func update_selection() -> void:

	for i in range(difficulty_boxes.size()):

		# Dim unavailable difficulties.
		if not available_options[i]:

			difficulty_boxes[i].modulate = disabled_color
			difficulty_labels[i].modulate = disabled_color

		# Highlight the selected difficulty.
		elif i == selected_option:

			difficulty_boxes[i].modulate = selected_color
			difficulty_labels[i].modulate = normal_color

		# Restore available, unselected options.
		else:

			difficulty_boxes[i].modulate = normal_color
			difficulty_labels[i].modulate = normal_color


# ==================================================
# CONFIRM DIFFICULTY
# ==================================================

func confirm_selection() -> void:

	# Back returns to the previous menu.
	if selected_option == 3:

		go_back()
		return

	# Prevent unavailable difficulties from starting.
	if not available_options[selected_option]:
		return

	# Save the selected difficulty globally.
	SongDatabase.selected_difficulty = difficulties[selected_option]

	# DEBUG START
	print("Selected Song: ", SongDatabase.get_song_title())
	print("Selected Difficulty: ", SongDatabase.selected_difficulty)
	print("Audio Path: ", SongDatabase.get_audio_path())
	print("Chart Path: ", SongDatabase.get_chart_path())
	# DEBUG END

	# Load the gameplay scene.
	get_tree().change_scene_to_file(
		"res://Scenes/gameplay.tscn"
	)


# ==================================================
# RETURN TO SONG SELECTION
# ==================================================

func go_back() -> void:

	get_tree().change_scene_to_file(
		"res://Scenes/song_selection.tscn"
	)
