extends Control


# =========================
# MENU BUTTON REFERENCES
# =========================

@onready var song_select_button: Button = $ColorRect/VBoxContainer/songselect
@onready var settings_button: Button = $ColorRect/VBoxContainer/settings
@onready var quit_button: Button = $ColorRect/VBoxContainer/quit

@onready var menu_buttons: Array[Button] = [
	song_select_button,
	settings_button,
	quit_button
]


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	# Configure keyboard and mouse navigation.
	for i in range(menu_buttons.size()):

		var button: Button = menu_buttons[i]

		# Allow keyboard focus.
		button.focus_mode = Control.FOCUS_ALL

		# Determine the previous and next buttons.
		var previous_index: int = (
			i - 1 + menu_buttons.size()
		) % menu_buttons.size()

		var next_index: int = (
			i + 1
		) % menu_buttons.size()

		# Allow navigation using Up and Down.
		button.focus_neighbor_top = button.get_path_to(
			menu_buttons[previous_index]
		)

		button.focus_neighbor_bottom = button.get_path_to(
			menu_buttons[next_index]
		)

		# Display the pointing hand cursor.
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		# Synchronize mouse hovering with keyboard selection.
		button.mouse_entered.connect(button.grab_focus)

	# Automatically select Song Select when the menu opens.
	song_select_button.grab_focus()

	# Restore keyboard focus when returning from Settings.
	visibility_changed.connect(_on_menu_visibility_changed)


# =========================
# RESTORE MENU FOCUS
# =========================

func _on_menu_visibility_changed() -> void:

	if is_visible_in_tree():
		song_select_button.grab_focus()


# =========================
# SONG SELECTION
# =========================

func _on_songselect_pressed() -> void:

	get_tree().change_scene_to_file(
		"res://Scenes/song_selection.tscn"
	)


# =========================
# SETTINGS
# =========================

func _on_settings_pressed() -> void:

	var settings = preload(
		"res://Scenes/settings.tscn"
	).instantiate()

	settings.previous_menu = self

	get_tree().root.add_child(settings)

	hide()


# =========================
# QUIT GAME
# =========================

func _on_quit_pressed() -> void:

	get_tree().quit()
