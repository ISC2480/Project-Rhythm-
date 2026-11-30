class_name ChartImporter
extends RefCounted


# ==================================================
# STEPMANIA CHART IMPORTER
# ==================================================
# Converts ArrowVortex .sm files into Project Rhythm
# SongChart and NoteData resources.
#
# Supported note symbols:
# 0 = Empty
# 1 = Neutral tap note
# 2 = Hold note start
# 3 = Hold note end
# M = Bar note (Spacebar)
# L = Red tap note (Hold S)
# F = Blue tap note (Hold L)
# ==================================================


static func import_chart(file_path: String) -> SongChart:

	# Check that the chart file exists.
	if not FileAccess.file_exists(file_path):
		push_error("Chart file not found: " + file_path)
		return null

	# Read the contents of the StepMania file.
	var content: String = FileAccess.get_file_as_string(file_path)

	# Create a new Project Rhythm chart.
	var chart = SongChart.new()

	chart.chart_name = get_tag(content, "TITLE")
	chart.difficulty = "Easy"


	# ==================================================
	# BPM AND OFFSET
	# ==================================================

	var bpm_text = get_tag(content, "BPMS")
	var bpm_parts = bpm_text.split("=")

	if bpm_parts.size() != 2:
		push_error("Only single-BPM charts are currently supported.")
		return null

	chart.bpm = bpm_parts[1].to_float()

	if chart.bpm <= 0.0:
		push_error("Invalid chart BPM.")
		return null

	var offset: float = get_tag(content, "OFFSET").to_float()

	# Calculate the duration of one beat in seconds.
	var seconds_per_beat: float = 60.0 / chart.bpm


	# ==================================================
	# READ NOTE DATA
	# ==================================================

	var notes_text = get_tag(content, "NOTES")
	var sections = notes_text.split(":", true, 5)

	if sections.size() < 6:
		push_error("Invalid StepMania note data.")
		return null

	# Extract the difficulty from the exported chart.
	chart.difficulty = sections[2].strip_edges()

	# Separate the chart into musical measures.
	var measures = sections[5].split(",")

	var measure_index: int = 0

	# Store the starting time of each active hold note.
	# Each lane can have its own active hold.
	var hold_start_times: Dictionary = {}


	for measure in measures:

		var rows: Array[String] = []

		# Collect valid four-lane note rows.
		for line in measure.split("\n"):

			# Remove comments from the exported chart.
			var row = line.split("//")[0].strip_edges()

			if row.length() == 4:
				rows.append(row)

		var row_count: int = rows.size()

		if row_count == 0:
			measure_index += 1
			continue


		# Process every row in this measure.
		for row_index in range(row_count):

			var row = rows[row_index]

			# Convert row positions into musical beats.
			var beat: float = (
				measure_index * 4.0
				+ float(row_index) * 4.0 / float(row_count)
			)

			# Convert musical beats into seconds.
			var hit_time: float = (
				beat * seconds_per_beat - offset
			)

			# Prevent multiple mines on the same row
			# from generating duplicate bar notes.
			var bar_created: bool = false


			# Check each of the four gameplay lanes.
			for lane_index in range(4):

				var note_symbol: String = row[lane_index]


				# ==================================================
				# TAP NOTES AND COLOR-SHIFTED NOTES
				# ==================================================
				# 1 = Neutral tap note
				# L = Red tap note (ArrowVortex Lift)
				# F = Blue tap note (ArrowVortex Fake)
				#
				# All three use the existing TAP note type.
				# Only their assigned color is different.

				if note_symbol == "1" or note_symbol == "L" or note_symbol == "F":

					var note = NoteData.new()

					note.hit_time = hit_time
					note.hold_duration = 0.0
					note.note_type = NoteData.NoteType.TAP
					note.lane = lane_index as Settings.Lane

					# Assign the note's color based on
					# the manually charted ArrowVortex symbol.

					match note_symbol:

						# Neutral note.
						"1":
							note.note_color = Settings.NoteColor.COLOR_3

						# Red note.
						# Player must hold S.
						"L":
							note.note_color = Settings.NoteColor.COLOR_1

						# Blue note.
						# Player must hold L.
						"F":
							note.note_color = Settings.NoteColor.COLOR_2

					chart.notes.append(note)


				# ==================================================
				# HOLD NOTE START
				# ==================================================
				# A value of 2 marks the beginning of a hold.

				elif note_symbol == "2":

					# Remember when this hold begins.
					hold_start_times[lane_index] = hit_time


				# ==================================================
				# HOLD NOTE END
				# ==================================================
				# A value of 3 marks the end of a hold.

				elif note_symbol == "3":

					# Make sure a hold was started in this lane.
					if not hold_start_times.has(lane_index):
						push_warning("Hold ending without a starting note.")
						continue

					var start_time: float = hold_start_times[lane_index]

					# Calculate how long the key must be held.
					var duration: float = hit_time - start_time

					var note = NoteData.new()

					note.hit_time = start_time
					note.hold_duration = duration
					note.note_type = NoteData.NoteType.HOLD
					note.note_color = Settings.NoteColor.COLOR_3
					note.lane = lane_index as Settings.Lane

					chart.notes.append(note)

					# Remove the completed hold from the dictionary.
					hold_start_times.erase(lane_index)


				# ==================================================
				# BAR NOTES (SPACEBAR)
				# ==================================================
				# ArrowVortex mines are represented by M.
				# Project Rhythm translates them into bar notes.

				elif note_symbol == "M":

					# Only create one bar note per timestamp.
					if bar_created:
						continue

					var note = NoteData.new()

					note.hit_time = hit_time
					note.hold_duration = 0.0
					note.note_type = NoteData.NoteType.BAR
					note.note_color = Settings.NoteColor.COLOR_SPECIAL

					# Bar notes are automatically centered
					# across all four lanes by NoteSpawner.
					note.lane = Settings.Lane.LANE_1

					chart.notes.append(note)

					# Prevent duplicate bar notes on this row.
					bar_created = true

		measure_index += 1


	# Warn if a hold note was never closed.
	if not hold_start_times.is_empty():
		push_warning("Chart contains unfinished hold notes.")


	# ==================================================
	# SORT NOTES BY HIT TIME
	# ==================================================
	# Sorting ensures that all note types are spawned
	# in the correct chronological order.

	chart.notes.sort_custom(
		func(a: NoteData, b: NoteData) -> bool:
			return a.hit_time < b.hit_time
	)


	# ==================================================
	# DEBUGGING OUTPUT
	# ==================================================
	# DEBUG START
	# Comment out the following print statements and
	# the entire for loop when debugging is finished.
	# Do not comment out the return chart statement.

	print("Chart imported: ", chart.chart_name)
	print("BPM: ", chart.bpm)
	print("Offset: ", offset)
	print("Total notes: ", chart.notes.size())

	for note in chart.notes:
		print(
			"Hit Time: ", note.hit_time,
			" | Lane: ", note.lane,
			" | Type: ", NoteData.NoteType.keys()[note.note_type],
			" | Color: ", Settings.NoteColor.keys()[note.note_color],
			" | Hold Duration: ", note.hold_duration
		)

	# DEBUG END

	return chart


# ==================================================
# HELPER FUNCTION
# ==================================================
# Extracts information from StepMania file tags.

static func get_tag(content: String, tag: String) -> String:

	var marker: String = "#" + tag + ":"
	var start_index: int = content.find(marker)

	if start_index == -1:
		return ""

	start_index += marker.length()

	var end_index: int = content.find(";", start_index)

	if end_index == -1:
		return ""

	return content.substr(
		start_index,
		end_index - start_index
	).strip_edges()
