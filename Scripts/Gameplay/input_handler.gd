class_name InputHandler
extends Node

signal lane_pressed(lane: int)
signal lane_released(lane: int)
signal bar_pressed

# The player starts with no color shift.
var selected_color: int = Settings.NoteColor.COLOR_3

# Controller lane actions.
const LANE_ACTIONS: Array[String] = [
	"lane1",
	"lane2",
	"lane3",
	"lane4"
]

var lane_states: Array[bool] = [
	false, false, false, false
]

var bar_held: bool = false


# =========================
# COLOR SHIFTING
# =========================

func get_selected_color() -> int:

	# Red: Keyboard S or controller L1.
	var red_held: bool = Input.is_key_pressed(
		Settings.color_key_bindings[Settings.NoteColor.COLOR_1]
	) or Input.is_action_pressed("switchColorRed")

	# Blue: Keyboard L or controller R1.
	var blue_held: bool = Input.is_key_pressed(
		Settings.color_key_bindings[Settings.NoteColor.COLOR_2]
	) or Input.is_action_pressed("switchColorBlue")

	if red_held and not blue_held:
		selected_color = Settings.NoteColor.COLOR_1

	elif blue_held and not red_held:
		selected_color = Settings.NoteColor.COLOR_2

	elif not red_held and not blue_held:
		selected_color = Settings.NoteColor.COLOR_3

	return selected_color


# =========================
# CHECK LANE STATE
# =========================

func is_lane_held(lane: int) -> bool:

	if lane < 0 or lane >= LANE_ACTIONS.size():
		return false

	var keyboard_held: bool = Input.is_key_pressed(
		Settings.lane_key_bindings[lane]
	)

	var controller_held: bool = false

	# Check every controller button assigned to this lane.
	for binding in InputMap.action_get_events(LANE_ACTIONS[lane]):

		if binding is InputEventJoypadButton:

			for device in Input.get_connected_joypads():

				if Input.is_joy_button_pressed(
					device, binding.button_index
				):
					controller_held = true

	return keyboard_held or controller_held


# =========================
# PLAYER INPUT
# =========================

func _input(event: InputEvent) -> void:

	# Ignore keyboard auto-repeat.
	if event.is_echo():
		return

	# Accept keyboard, controller buttons and triggers.
	if not (
		event is InputEventKey
		or event is InputEventJoypadButton
		or event is InputEventJoypadMotion
	):
		return

	# Update color selection.
	get_selected_color()

	# Process all four lanes.
	for lane in range(4):

		var currently_held: bool = is_lane_held(lane)

		if currently_held != lane_states[lane]:

			lane_states[lane] = currently_held

			if currently_held:
				lane_pressed.emit(lane)

			else:
				lane_released.emit(lane)

	# Space, L2 or R2 activates bar notes.
	var current_bar_state: bool = Input.is_action_pressed(
		"barNote"
	)

	if current_bar_state and not bar_held:
		bar_pressed.emit()

	bar_held = current_bar_state
