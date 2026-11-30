extends Node3D

# =========================
# NODE REFERENCES
# =========================

@onready var note_manager: NoteManager = $NoteManager
@onready var input_handler: InputHandler = $InputHandler
@onready var judgement_system: JudgementSystem = $JudgementSystem

# Reference to our HUD scene.
@onready var hud = $HUD

# Reference to the music player for song synchronization.
@onready var music_player: AudioStreamPlayer = $debugMusicPlayer

var song_time: float = 0.0


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	input_handler.lane_pressed.connect(_on_lane_pressed)
	input_handler.lane_released.connect(_on_lane_released)
	input_handler.bar_pressed.connect(_on_bar_pressed)
	note_manager.note_missed.connect(_on_note_missed)

	# DEBUG START: Test ArrowVortex chart importing.
	var imported_chart = ChartImporter.import_chart(
		"res://Songs/songCharts/la_brise_d'ete_MEDIUM.sm"
	)

	if imported_chart != null:
		note_manager.load_chart(imported_chart)

	# DEBUG END


# =========================
# GAMEPLAY TIMING
# =========================

func _process(_delta: float) -> void:

	# Synchronize gameplay with music and compensate
	# for audio latency.
	song_time = (
		music_player.get_playback_position()
		+ AudioServer.get_time_since_last_mix()
		- AudioServer.get_output_latency()
	)

	# TEMPORARY: Generate endless test notes.
	# Comment out the next line when testing is finished.
	note_manager.generate_endless_test_notes(song_time)

	# Spawn, move, and judge notes normally.
	note_manager.update_notes(song_time)


# =========================
# PLAYER INPUT AND JUDGMENT
# =========================

func _on_lane_pressed(lane: int) -> void:

	# Find the closest available note in the pressed lane.
	var note = note_manager.find_closest_note(lane, song_time)

	if note == null:
		return

	# Evaluate input against the scheduled hit time.
	var result = judgement_system.calculate_note_judgement(
		note.hit_time, song_time
	)

	# Notes outside the timing window are handled
	# by the existing missed-note system.
	if result == JudgementSystem.Judgement.MISS:
		return


	# =========================
	# COLOR-SHIFT VALIDATION
	# =========================

	# Get the player's currently selected color.
	var active_color: int = input_handler.get_selected_color()

	# Check whether the player's color matches the note.
	# Neutral notes require no color shift.
	# Red notes require S.
	# Blue notes require L.

	if active_color != note.note_color:

		# Print additional information for debugging.
		print(
			"COLOR MISMATCH",
			" | Required: ",
			Settings.NoteColor.keys()[note.note_color],
			" | Selected: ",
			Settings.NoteColor.keys()[active_color]
		)

		# Register a MISS using the existing miss system.
		_on_note_missed(note)

		# Remove the note to prevent a second MISS
		# or duplicate health deduction.
		note_manager.remove_note(note)

		return


	# =========================
	# SUCCESSFUL JUDGMENT
	# =========================

	# The player has matched both timing and color.
	var label: String = JudgementSystem.Judgement.keys()[result]

	# Display the judgment on our HUD.
	hud.show_judgment(label)

	# Update health based on the judgment.
	hud.apply_judgment_health(label)

	# Print judgment information for debugging.
	print(
		"Lane: ", lane,
		" | Judgement: ", label,
		" | Color: ",
		Settings.NoteColor.keys()[note.note_color],
		" | Time Difference: ",
		snappedf(
			judgement_system.calculate_signed_time_difference(
				note.hit_time, song_time
			),
			0.01
		),
		"ms ",
		" | Hit Time: ", snappedf(note.hit_time, 0.001),
		" | User Hit Time: ", snappedf(song_time, 0.001)
	)

	# Hold notes stay alive after their initial
	# successful press.
	if note is HoldNote:
		note_manager.start_hold(note as HoldNote)
	else:
		note_manager.remove_note(note)


# =========================
# HOLD NOTE RELEASE
# =========================

# Release an active hold when its lane key is released.
func _on_lane_released(lane: int) -> void:

	note_manager.release_hold(lane, song_time)


# =========================
# BAR NOTE JUDGMENT
# =========================

# Bar notes are activated with Space.
# They are independent of the player's selected color.

func _on_bar_pressed() -> void:

	var note: Note = note_manager.find_closest_bar_note(song_time)

	if note == null:
		return

	var result = judgement_system.calculate_note_judgement(
		note.hit_time, song_time
	)

	if result == JudgementSystem.Judgement.MISS:
		return

	var label: String = JudgementSystem.Judgement.keys()[result]

	hud.show_judgment(label)
	hud.apply_judgment_health(label)

	note_manager.remove_note(note)


# =========================
# MISSED NOTES
# =========================

func _on_note_missed(note: Note) -> void:

	# Print the missed note for debugging.
	print(
		"MISS | Lane: ", note.lane,
		" | Color: ",
		Settings.NoteColor.keys()[note.note_color]
	)

	# Display MISS on the HUD.
	hud.show_judgment("MISS")

	# Deduct 10 health when a note is missed.
	hud.apply_judgment_health("MISS")
