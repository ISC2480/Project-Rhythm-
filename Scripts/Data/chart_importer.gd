class_name ChartImporter
extends RefCounted


# =========================
# STEPMANIA CHART IMPORTER
# =========================
# Converts ArrowVortex .sm files into Project Rhythm
# SongChart and NoteData resources.


static func import_chart(file_path: String) -> SongChart:

	# Check that the chart file exists.
	if not FileAccess.file_exists(file_path):
		push_error("Chart file not found: " + file_path)
		return null

	# Read the contents of the StepMania file.
	var content: String = FileAccess.get_file_as_string(file_path)

	# Create a new Project Rhythm chart.
	var chart = SongChart.new()

	chart.chart_name = "Say Good Night"
	chart.difficulty = "Easy"

	# =========================
	# BPM AND OFFSET
	# =========================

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


	# =========================
	# READ NOTE DATA
	# =========================

	var notes_text = get_tag(content, "NOTES")
	var sections = notes_text.split(":", true, 5)

	if sections.size() < 6:
		push_error("Invalid StepMania note data.")
		return null

	# Extract difficulty from the exported chart.
	chart.difficulty = sections[2].strip_edges()

	# Separate the chart into musical measures.
	var measures = sections[5].split(",")

	var measure_index: int = 0

	for measure in measures:

		var rows: Array[String] = []

		# Collect valid four-lane note rows.
		for line in measure.split("\n"):
			var row = line.strip_edges()

			if row.length() == 4:
				rows.append(row)

		var row_count: int = rows.size()

		if row_count == 0:
			measure_index += 1
			continue

		# Process every row in this measure.
		for row_index in range(row_count):

			var row = rows[row_index]

			# Convert the row position into musical beats.
			var beat: float = (
				measure_index * 4.0
				+ float(row_index) * 4.0 / float(row_count)
			)

			# Convert musical beats into seconds.
			var hit_time: float = (
				beat * seconds_per_beat - offset
			)

			# Check each of the four gameplay lanes.
			for lane_index in range(4):

				# A value of 1 represents a tap note.
				if row[lane_index] == "1":

					var note = NoteData.new()

					note.hit_time = hit_time
					note.hold_duration = 0.0
					note.note_type = NoteData.NoteType.TAP
					note.note_color = Settings.NoteColor.COLOR_3
					note.lane = lane_index as Settings.Lane

					chart.notes.append(note)

		measure_index += 1


	# =========================
	# DEBUGGING OUTPUT
	# =========================
	# Comment out the following print statements
	# when chart import testing is finished.

	print("Chart imported: ", chart.chart_name)
	print("BPM: ", chart.bpm)
	print("Total notes: ", chart.notes.size())

	for note in chart.notes:
		print("Hit Time: ", note.hit_time, " | Lane: ", note.lane)

	return chart


# =========================
# HELPER FUNCTION
# =========================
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
