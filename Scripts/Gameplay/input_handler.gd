class_name InputHandler
extends Node

signal lane_pressed(lane: int)
signal lane_released(lane: int)
signal bar_pressed

# The player starts with no color shift.
var selected_color: int = Settings.NoteColor.COLOR_3


# Update the selected color using the configured keys.
func get_selected_color() -> int:

	var red_held: bool = Input.is_key_pressed(
		Settings.color_key_bindings[Settings.NoteColor.COLOR_1]
	)

	var blue_held: bool = Input.is_key_pressed(
		Settings.color_key_bindings[Settings.NoteColor.COLOR_2]
	)

	# Holding S selects red.
	if red_held and not blue_held:
		selected_color = Settings.NoteColor.COLOR_1

	# Holding L selects blue.
	elif blue_held and not red_held:
		selected_color = Settings.NoteColor.COLOR_2

	# Neither key held selects neutral.
	elif not red_held and not blue_held:
		selected_color = Settings.NoteColor.COLOR_3

	# If both keys are held, retain the previous color.
	return selected_color


func _input(event: InputEvent) -> void:

	if not event is InputEventKey:
		return

	# Ignore keyboard auto-repeat.
	if event.echo:
		return

	# Update color selection before processing lane input.
	get_selected_color()

	# Space activates the four-lane bar note.
	if event.keycode == KEY_SPACE and event.pressed:
		bar_pressed.emit()
		return

	# Check the player's configured lane bindings.
	for lane in Settings.lane_key_bindings:
		if event.keycode == Settings.lane_key_bindings[lane]:
			if event.pressed:
				lane_pressed.emit(lane)
			else:
				lane_released.emit(lane)
			break
