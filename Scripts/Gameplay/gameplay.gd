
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
	var imported_chart = ChartImporter.import_chart("res://Songs/test_chart.sm")

	if imported_chart != null:
		note_manager.load_chart(imported_chart)
	# DEBUG END

# =========================
# GAMEPLAY TIMING
# =========================

func _process(_delta: float) -> void:
	# Synchronize gameplay with music and compensate for audio latency.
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

	var note = note_manager.find_closest_note(lane, song_time)

	if note == null:
		return

	# Evaluate input against the scheduled hit time.
	var result = judgement_system.calculate_note_judgement(
		note.hit_time, song_time
	)

	if result == JudgementSystem.Judgement.MISS:
		return

	# NEW: Display the judgment on our HUD.
	hud.show_judgment(
		JudgementSystem.Judgement.keys()[result]
	)
	# Update health based on the judgment.
	hud.apply_judgment_health(
		JudgementSystem.Judgement.keys()[result]
	)

	print("Lane: ", lane,
		  " | Judgement: ", JudgementSystem.Judgement.keys()[result],
		  " | Time Difference: ",
		  snappedf(judgement_system.calculate_signed_time_difference(note.hit_time, song_time), 0.01), "ms ",
		  " | Hit Time: ", snappedf(note.hit_time, 0.001),
		  " | User Hit Time: ", snappedf(song_time, 0.001)
	)

	# Hold notes stay alive after their initial successful press.
	if note is HoldNote:
		note_manager.start_hold(note as HoldNote)
	else:
		note_manager.remove_note(note)


# Release an active hold when its lane key is released.
func _on_lane_released(lane: int) -> void:
	note_manager.release_hold(lane, song_time)


# Judge a bar note with Space using the same accuracy and HUD system.
func _on_bar_pressed() -> void:
	var note: Note = note_manager.find_closest_bar_note(song_time)
	if note == null:
		return
	var result = judgement_system.calculate_note_judgement(note.hit_time, song_time)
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
	print("MISS | Lane: ", note.lane)

	# Display MISS on the HUD.
	hud.show_judgment("MISS")

	# Deduct 10 health when a note is missed.
	hud.apply_judgment_health("MISS")
