extends Control

# =========================
# SONG SELECTION
# =========================

# References to the four existing song boxes.
@onready var song_boxes = [
	$SongList/SongBox,
	$SongList/SongBox2,
	$SongList/SongBox3,
	$SongList/SongBox4
]

# References to the song labels.
@onready var song_labels = [
	$SongList/Song1,
	$SongList/Song2,
	$SongList/Song3,
	$SongList/Song4
]

# The first song is selected when the menu opens.
var selected_song: int = 0

# Colors for selected and unselected songs.
var normal_color: Color = Color("#FFFFFF")
var selected_color: Color = Color("#FFFF00")


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	# Connect mouse interaction for each song box.
	for i in range(song_boxes.size()):

		song_boxes[i].mouse_filter = Control.MOUSE_FILTER_STOP
		song_boxes[i].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		# Highlight the song when hovering over it.
		song_boxes[i].mouse_entered.connect(
			_on_song_hovered.bind(i)
		)

		# Detect mouse clicks on the song box.
		song_boxes[i].gui_input.connect(
			_on_song_clicked.bind(i)
		)

	# Prevent song labels from blocking mouse input.
	for label in song_labels:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Highlight the first song.
	update_selection()


# =========================
# MOUSE INPUT
# =========================

func _on_song_hovered(song_index: int) -> void:

	# Select the song currently underneath the mouse.
	selected_song = song_index

	update_selection()


func _on_song_clicked(event: InputEvent, song_index: int) -> void:

	# Only respond to mouse button events.
	if event is InputEventMouseButton:

		# Only respond to a left mouse click.
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:

			selected_song = song_index

			update_selection()

			start_song()


# =========================
# KEYBOARD INPUT
# =========================

func _unhandled_key_input(event: InputEvent) -> void:

	# Only respond to keyboard events.
	if not event is InputEventKey:
		return

	# Ignore key releases and repeated signals.
	if not event.pressed or event.echo:
		return

	# Move down to the next song.
	if event.keycode == KEY_DOWN:

		selected_song = (selected_song + 1) % song_boxes.size()

		update_selection()

	# Move up to the previous song.
	elif event.keycode == KEY_UP:

		selected_song = (
			selected_song - 1 + song_boxes.size()
		) % song_boxes.size()

		update_selection()

	# Enter starts the selected song.
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:

		start_song()


# =========================
# VISUAL SELECTION
# =========================

func update_selection() -> void:

	# Go through all four song boxes.
	for i in range(song_boxes.size()):

		# Highlight the selected box.
		if i == selected_song:
			song_boxes[i].modulate = selected_color

		# Restore the other boxes.
		else:
			song_boxes[i].modulate = normal_color


# =========================
# START GAMEPLAY
# =========================

func start_song() -> void:

	# Print which song was selected for testing.
	print("Starting Song ", selected_song + 1)

	# Load the existing gameplay scene.
	get_tree().change_scene_to_file("res://Scenes/gameplay.tscn")
