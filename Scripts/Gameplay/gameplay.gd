extends Node3D

# =========================
# NODE REFERENCES
# =========================

@onready var note_manager: NoteManager = $NoteManager
@onready var input_handler: InputHandler = $InputHandler
@onready var judgement_system: JudgementSystem = $JudgementSystem
@onready var hud = $HUD
@onready var music_player: AudioStreamPlayer = $MusicPlayer

var song_time: float = 0.0

# Prevent gameplay from running until loading is complete.
var song_loaded: bool = false


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	input_handler.lane_pressed.connect(_on_lane_pressed)
	input_handler.lane_released.connect(_on_lane_released)
	input_handler.bar_pressed.connect(_on_bar_pressed)
	note_manager.note_missed.connect(_on_note_missed)

	# Load the selected song and difficulty.
	load_selected_song()


# ==================================================
# DYNAMIC SONG AND CHART LOADING
# ==================================================

func load_selected_song() -> void:

	song_loaded = false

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
	# Supports both MP3 and OGG audio.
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

	# Load the selected chart into NoteManager.
	note_manager.load_chart(imported_chart)

	# Assign the selected audio to MusicPlayer.
	music_player.stream = audio_stream

	# Reset gameplay timing.
	song_time = 0.0

	# Allow gameplay to begin.
	song_loaded = true

	# Start music after everything has loaded.
	music_player.play()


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
	print("Total Notes: ", imported_chart.notes.size())
	print("================================")

	# DEBUG END


# =========================
# GAMEPLAY TIMING
# =========================

func _process(_delta: float) -> void:

	# Do not run gameplay if loading failed.
	if not song_loaded:
		return

	# Synchronize gameplay with music and compensate
	# for audio latency.
	if music_player.playing:

		song_time = maxf(
			song_time,
			music_player.get_playback_position()
			+ AudioServer.get_time_since_last_mix()
			- AudioServer.get_output_latency()
		)

	# TEMPORARY DEBUG FUNCTION:
	# Disabled for manually charted songs.
	# note_manager.generate_endless_test_notes(song_time)

	# Spawn, move, and judge notes normally.
	note_manager.update_notes(song_time)


# =========================
# PLAYER INPUT AND JUDGMENT
# =========================

func _on_lane_pressed(lane: int) -> void:

	if not song_loaded:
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

	# Get the player's currently selected color.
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

		# Register a MISS using the existing miss system.
		_on_note_missed(note)

		# Remove the note to prevent duplicate MISS penalties.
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

func _on_lane_released(lane: int) -> void:

	if not song_loaded:
		return

	note_manager.release_hold(lane, song_time)


# =========================
# BAR NOTE JUDGMENT
# =========================

# Bar notes are activated with Space.
# They are independent of the player's selected color.

func _on_bar_pressed() -> void:

	if not song_loaded:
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

	# Print the missed note for debugging.
	print(
		"MISS | Lane: ", note.lane,
		" | Color: ",
		Settings.NoteColor.keys()[note.note_color]
	)

	# Display MISS on the HUD.
	hud.show_judgment("MISS")

	# Deduct health when a note is missed.
	hud.apply_judgment_health("MISS")
