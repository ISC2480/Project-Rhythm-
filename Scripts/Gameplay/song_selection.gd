extends Control

# =========================
# SONG SELECTION
# =========================

# References to the three song boxes and Back box.
@onready var song_boxes = [
	$SongList/SongBox,
	$SongList/SongBox2,
	$SongList/SongBox3,
	$SongList/SongBox4
]

# References to the menu labels.
@onready var song_labels = [
	$SongList/Song1,
	$SongList/Song2,
	$SongList/Song3,
	$SongList/Song4
]

var selected_song: int = 0

# Selection colors.
var normal_color: Color = Color("#FFFFFF")
var selected_color: Color = Color("#FFFF00")


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	# Restore the previously selected song.
	selected_song = SongDatabase.selected_song

	# Automatically display song names from the database.
	for i in range(SongDatabase.songs.size()):
		song_labels[i].text = SongDatabase.songs[i]["title"]

	song_labels[3].text = "Back"

	# Connect mouse interaction for all menu boxes.
	for i in range(song_boxes.size()):

		song_boxes[i].mouse_filter = Control.MOUSE_FILTER_STOP
		song_boxes[i].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		song_boxes[i].mouse_entered.connect(
			_on_song_hovered.bind(i)
		)

		song_boxes[i].gui_input.connect(
			_on_song_clicked.bind(i)
		)

	# Prevent labels from blocking mouse interaction.
	for label in song_labels:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	update_selection()


# =========================
# MOUSE INPUT
# =========================

func _on_song_hovered(song_index: int) -> void:

	selected_song = song_index

	update_selection()


func _on_song_clicked(event: InputEvent, song_index: int) -> void:

	if event is InputEventMouseButton:

		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:

			selected_song = song_index

			update_selection()

			confirm_selection()


# =========================
# KEYBOARD AND CONTROLLER INPUT
# =========================

func _unhandled_input(event: InputEvent) -> void:

	# Ignore repeated keyboard inputs.
	if event.is_echo():
		return

	# Move down using keyboard, D-pad or analog stick.
	if event.is_action_pressed("ui_down"):

		selected_song = (
			selected_song + 1
		) % song_boxes.size()

		update_selection()

		get_viewport().set_input_as_handled()

	# Move up using keyboard, D-pad or analog stick.
	elif event.is_action_pressed("ui_up"):

		selected_song = (
			selected_song - 1 + song_boxes.size()
		) % song_boxes.size()

		update_selection()

		get_viewport().set_input_as_handled()

	# Confirm using Enter or controller Cross.
	elif event.is_action_pressed("ui_accept"):

		get_viewport().set_input_as_handled()

		confirm_selection()

	# Return using Escape or controller Circle.
	elif event.is_action_pressed("ui_cancel"):

		get_viewport().set_input_as_handled()

		go_back()


# =========================
# VISUAL SELECTION
# =========================

func update_selection() -> void:

	for i in range(song_boxes.size()):

		if i == selected_song:
			song_boxes[i].modulate = selected_color
		else:
			song_boxes[i].modulate = normal_color


# =========================
# CONFIRM SONG SELECTION
# =========================

func confirm_selection() -> void:

	# The fourth box is the Back option.
	if selected_song == 3:
		go_back()
		return

	# Save the selected song globally.
	SongDatabase.selected_song = selected_song

	# Reset difficulty selection.
	SongDatabase.selected_difficulty = "Easy"

	# Print the selected song for debugging.
	print("Selected Song: ", SongDatabase.get_song_title())

	# Open the difficulty selection submenu.
	get_tree().change_scene_to_file(
		"res://Scenes/difficulty_selection.tscn"
	)


# =========================
# RETURN TO MAIN MENU
# =========================

func go_back() -> void:

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	get_tree().change_scene_to_file(
		"res://Scenes/main_menu.tscn"
	)

	print("Returning to Main Menu")
