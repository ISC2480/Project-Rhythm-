extends Node3D

# =========================
# NODE REFERENCES
# =========================

@onready var note_manager: NoteManager = $NoteManager
@onready var input_handler: InputHandler = $InputHandler
@onready var judgement_system: JudgementSystem = $JudgementSystem
@onready var hud = $HUD
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var countdown_label: Label = $HUD/CountdownLabel


# =========================
# GAMEPLAY VARIABLES
# =========================

var song_time: float = 0.0

# Prevent gameplay from running until loading is complete.
var song_loaded: bool = false

# Countdown configuration.
const COUNTDOWN_DURATION: float = 3.0

var countdown_remaining: float = COUNTDOWN_DURATION
var countdown_active: bool = false

# Duration of the GO! message.
var go_display_remaining: float = 0.0

# Track the total number of notes in the selected chart.
var total_chart_notes: int = 0

# Track whether the music has finished playing.
var music_finished: bool = false

# Prevent duplicate Results Screen transitions.
var song_completed: bool = false


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	input_handler.lane_pressed.connect(_on_lane_pressed)
	input_handler.lane_released.connect(_on_lane_released)
	input_handler.bar_pressed.connect(_on_bar_pressed)
	note_manager.note_missed.connect(_on_note_missed)

	# Detect when the selected music finishes.
	music_player.finished.connect(_on_music_finished)

	countdown_label.hide()

	# Load the selected song and difficulty.
	load_selected_song()


# ==================================================
# DYNAMIC SONG AND CHART LOADING
# ==================================================

func load_selected_song() -> void:

	song_loaded = false
	countdown_active = false
	music_finished = false
	song_completed = false
	total_chart_notes = 0

	# Stop any previously assigned music.
	music_player.stop()

	# Retrieve file paths from the global song database.
	var audio_path: String = SongDatabase.get_audio_path()
	var chart_path: String = SongDatabase.get_chart_path()

	# Check whether the selected difficulty is available.
	if not SongDatabase.is_difficulty_available(
		SongDatabase.selected_difficulty
	):
		push_error("Selected song or difficulty is unavailable.")
		return

	# Load the selected audio file.
	# Supports both MP3 and OGG audio resources.
	var audio_stream: AudioStream = load(audio_path) as AudioStream

	if audio_stream == null:
		push_error("Unable to load audio: " + audio_path)
		return

	# Import the selected difficulty chart.
	var imported_chart = ChartImporter.import_chart(chart_path)

	if imported_chart == null:
		push_error("Unable to load chart: " + chart_path)
		return

	# Assign song information from the database.
	imported_chart.chart_name = SongDatabase.get_song_title()
	imported_chart.difficulty = SongDatabase.selected_difficulty

	# Store the number of notes for final accuracy calculations.
	total_chart_notes = imported_chart.notes.size()

	# Load the selected chart into NoteManager.
	note_manager.load_chart(imported_chart)

	# Assign the selected audio to MusicPlayer.
	music_player.stream = audio_stream

	song_loaded = true

	# Start the countdown instead of immediately playing music.
	start_countdown()


	# =========================
	# DEBUGGING OUTPUT
	# =========================
	# DEBUG START

	print("================================")
	print("SONG LOADED SUCCESSFULLY")
	print("Song: ", SongDatabase.get_song_title())
	print("Artist: ", SongDatabase.get_song_artist())
	print("Difficulty: ", SongDatabase.selected_difficulty)
	print("BPM: ", imported_chart.bpm)
	print("Audio: ", audio_path)
	print("Chart: ", chart_path)
	print("Total Notes: ", total_chart_notes)
	print("================================")

	# DEBUG END


# =========================
# COUNTDOWN INITIALIZATION
# =========================

func start_countdown() -> void:

	countdown_remaining = COUNTDOWN_DURATION

	countdown_active = true

	go_display_remaining = 0.0

	# Begin three seconds before the actual song.
	song_time = -COUNTDOWN_DURATION

	countdown_label.text = str(ceili(countdown_remaining))

	countdown_label.show()

	# Spawn notes that are already due at countdown start.
	note_manager.update_notes(song_time)


# =========================
# COUNTDOWN PROCESSING
# =========================

func update_countdown(delta: float) -> void:

	# Reduce the remaining countdown time.
	countdown_remaining = maxf(
		countdown_remaining - delta,
		0.0
	)

	# Move song time toward zero.
	song_time = -countdown_remaining

	# Allow upcoming notes to spawn and move.
	note_manager.update_notes(song_time)

	# Display 3, 2, and 1.
	if countdown_remaining > 0.0:

		countdown_label.text = str(
			ceili(countdown_remaining)
		)

		return

	# Countdown has finished.
	countdown_active = false

	song_time = 0.0

	# Briefly display GO!
	countdown_label.text = "GO!"

	go_display_remaining = 0.5

	# Start the music.
	music_player.play()


# =========================
# GAMEPLAY TIMING
# =========================

func _process(delta: float) -> void:

	# Do not run gameplay if loading failed
	# or the results transition has started.
	if not song_loaded or song_completed:
		return

	# Process the countdown before normal gameplay.
	if countdown_active:

		update_countdown(delta)

		return

	# Hide the GO! message after its display duration.
	if go_display_remaining > 0.0:

		go_display_remaining -= delta

		if go_display_remaining <= 0.0:

			countdown_label.hide()

	# Synchronize gameplay with music and compensate
	# for audio latency.
	if music_player.playing:

		song_time = maxf(
			song_time,
			music_player.get_playback_position()
			+ AudioServer.get_time_since_last_mix()
			- AudioServer.get_output_latency()
		)

	# Continue advancing time after the music ends.
	# This allows any remaining notes to finish.
	elif music_finished:

		song_time += delta

	# TEMPORARY DEBUG FUNCTION:
	# Disabled for manually charted songs.
	# note_manager.generate_endless_test_notes(song_time)

	# Spawn, move, and judge notes normally.
	note_manager.update_notes(song_time)

	# Check whether the song is completely finished.
	if music_finished:

		check_song_completion()


# =========================
# PLAYER INPUT AND JUDGMENT
# =========================

func _on_lane_pressed(lane: int) -> void:

	# Disable judgments during loading, countdown,
	# or after the song has completed.
	if not song_loaded or countdown_active or song_completed:
		return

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

	var active_color: int = input_handler.get_selected_color()

	# Neutral notes require no color shift.
	# Red notes require S.
	# Blue notes require L.

	if active_color != note.note_color:

		print(
			"COLOR MISMATCH",
			" | Required: ",
			Settings.NoteColor.keys()[note.note_color],
			" | Selected: ",
			Settings.NoteColor.keys()[active_color]
		)

		# Register a MISS.
		_on_note_missed(note)

		# Prevent duplicate MISS penalties.
		note_manager.remove_note(note)

		return


	# =========================
	# SUCCESSFUL JUDGMENT
	# =========================

	var label: String = JudgementSystem.Judgement.keys()[result]

	hud.show_judgment(label)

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

	# Hold notes remain active after their initial press.
	if note is HoldNote:

		note_manager.start_hold(note as HoldNote)

	else:

		note_manager.remove_note(note)


# =========================
# HOLD NOTE RELEASE
# =========================

func _on_lane_released(lane: int) -> void:

	if not song_loaded or countdown_active or song_completed:
		return

	note_manager.release_hold(lane, song_time)


# =========================
# BAR NOTE JUDGMENT
# =========================

# Bar notes are activated with Space.
# They are independent of the player's selected color.

func _on_bar_pressed() -> void:

	if not song_loaded or countdown_active or song_completed:
		return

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

	# Prevent health penalties during the countdown
	# or after the song has completed.
	if countdown_active or song_completed:
		return

	print(
		"MISS | Lane: ", note.lane,
		" | Color: ",
		Settings.NoteColor.keys()[note.note_color]
	)

	hud.show_judgment("MISS")

	hud.apply_judgment_health("MISS")


# ==================================================
# MUSIC COMPLETION
# ==================================================

func _on_music_finished() -> void:

	music_finished = true

	print("Music playback finished.")

	# Ensure timing reaches the end of the audio.
	song_time = maxf(
		song_time,
		music_player.stream.get_length()
	)


# ==================================================
# CHECK SONG COMPLETION
# ==================================================

func check_song_completion() -> void:

	# Prevent duplicate results transitions.
	if song_completed:
		return

	# Game Over takes priority over the Results Screen.
	if hud.current_health <= 0.0:
		return

	# Wait until every chart note has been spawned.
	if note_manager.next_note_index < total_chart_notes:
		return

	# Wait until all remaining notes have been judged.
	if not note_manager.active_notes.is_empty():
		return

	# Wait until all active holds have finished.
	if not note_manager.active_holds.is_empty():
		return

	# The song and chart are now completely finished.
	complete_song()


# ==================================================
# FINAL RESULTS
# ==================================================

func complete_song() -> void:

	if song_completed:
		return

	song_completed = true

	# Calculate the maximum possible score for this chart.
	var maximum_score: int = total_chart_notes * hud.PERFECT_POINTS

	var final_accuracy: float = 0.0

	# Calculate accuracy using the entire chart,
	# rather than only the notes successfully judged.
	if maximum_score > 0:

		final_accuracy = clampf(
			float(hud.current_score)
			/ float(maximum_score) * 100.0,
			0.0,
			100.0
		)

	# Store results before the gameplay scene is removed.
	get_tree().set_meta(
		"final_score", hud.current_score
	)

	get_tree().set_meta(
		"final_accuracy", final_accuracy
	)

	# Store additional statistics for future results features.
	get_tree().set_meta(
		"highest_combo", hud.highest_combo
	)

	get_tree().set_meta(
		"perfect_count", hud.perfect_count
	)

	get_tree().set_meta(
		"great_count", hud.great_count
	)

	get_tree().set_meta(
		"good_count", hud.good_count
	)

	get_tree().set_meta(
		"miss_count", hud.miss_count
	)

	# DEBUG START
	print("================================")
	print("SONG COMPLETE")
	print("Final Score: ", hud.current_score)
	print("Maximum Score: ", maximum_score)
	print("Accuracy: ", final_accuracy, "%")
	print("Highest Combo: ", hud.highest_combo)
	print("Perfect: ", hud.perfect_count)
	print("Great: ", hud.great_count)
	print("Good: ", hud.good_count)
	print("Miss: ", hud.miss_count)
	print("================================")
	# DEBUG END

	# Restore mouse interaction for the Results Screen.
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	get_tree().paused = false

	# Open the Results Screen.
	get_tree().change_scene_to_file(
		"res://Scenes/results.tscn"
	)
