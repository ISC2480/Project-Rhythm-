extends Node


# ==================================================
# PROJECT RHYTHM - SONG DATABASE
# ==================================================
# Stores song information, audio paths, chart paths,
# and available difficulties.
#
# Empty paths represent unavailable difficulties.
# ==================================================


var songs: Array[Dictionary] = [

	# =========================
	# SONG 1 - SAY GOOD NIGHT
	# =========================

	{
		"title": "Say Good Night",
		"artist": "Joakim Karud",
		"bpm": 170.0,

		"audio_path": "res://Songs/mp3 files/say_good_night.mp3",

		"charts": {
			"Easy": "res://Songs/songCharts/say_good_night_easy.sm",
			"Medium": "",
			"Hard": ""
		}
	},


	# =========================
	# SONG 2 - LA BRISE D'ETE
	# =========================

	{
		"title": "La Brise D'été",
		"artist": "ORANGE LOUNGE",
		"bpm": 100.0,

		"audio_path": "res://Songs/mp3 files/la_brise_dete.ogg",

		"charts": {
			"Easy": "res://Songs/songCharts/la_brise_d'ete_easy.sm",
			"Medium": "res://Songs/songCharts/la_brise_dete_medium.sm",
			"Hard": ""
		}
	},


	# =========================
	# SONG 3 - PLACEHOLDER
	# =========================

{
	"title": "Pleasant Memory",
	"artist": "ConcernedApe",
	"bpm": 99.0,
	"audio_path": "res://Songs/mp3 files/pleasant_memory.mp3",
	"charts": {
		"Easy": "",
		"Medium": "",
		"Hard": "res://Songs/songCharts/pleasant_memory_hard.sm"
	}
}
]


# ==================================================
# PLAYER SELECTION
# ==================================================

var selected_song: int = 0
var selected_difficulty: String = "Easy"


# ==================================================
# GET SELECTED SONG INFORMATION
# ==================================================

func get_selected_song() -> Dictionary:

	return songs[selected_song]


func get_song_title() -> String:

	return songs[selected_song]["title"]


func get_song_artist() -> String:

	return songs[selected_song]["artist"]


func get_song_bpm() -> float:

	return songs[selected_song]["bpm"]


# ==================================================
# GET AUDIO AND CHART FILES
# ==================================================

func get_audio_path() -> String:

	return songs[selected_song]["audio_path"]


func get_chart_path() -> String:

	return songs[selected_song]["charts"].get(
		selected_difficulty, ""
	)


# ==================================================
# CHECK DIFFICULTY AVAILABILITY
# ==================================================

func is_difficulty_available(difficulty: String) -> bool:

	var audio_path: String = get_audio_path()

	var chart_path: String = songs[selected_song]["charts"].get(
		difficulty, ""
	)

	# Disable difficulties without assigned files.
	if audio_path.is_empty() or chart_path.is_empty():
		return false

	# Verify that both files exist.
	return ResourceLoader.exists(audio_path) \
		and FileAccess.file_exists(chart_path)
