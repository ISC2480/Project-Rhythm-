extends CanvasLayer


# =========================
# NODE REFERENCES
# =========================

@onready var health_bar = $Healthbar

@onready var judgment_container = $JudementContainer
@onready var judgment_display = $JudementContainer/JudgmentDisplay

@onready var score_value: Label = $ScoreValue


# =========================
# PLAYER STATISTICS
# =========================

var current_health: float = 100.0

var current_score: int = 0

var current_combo: int = 0
var highest_combo: int = 0

var perfect_count: int = 0
var great_count: int = 0
var good_count: int = 0
var miss_count: int = 0


# =========================
# SCORING VALUES
# =========================

const PERFECT_POINTS: int = 1000
const GREAT_POINTS: int = 750
const GOOD_POINTS: int = 500
const MISS_POINTS: int = 0


# =========================
# JUDGMENT DISPLAY TIMER
# =========================

const JUDGMENT_DURATION: float = 0.75

var judgment_time_remaining: float = 0.0


# =========================
# INITIAL SETUP
# =========================

func _ready() -> void:

	# Start with full health.
	set_health(100.0)

	# Start with zero points.
	reset_score()

	# Hide judgment messages until a note is judged.
	judgment_container.hide()


# =========================
# JUDGMENT DISPLAY TIMING
# =========================

func _process(delta: float) -> void:

	if judgment_time_remaining > 0.0:

		judgment_time_remaining -= delta

		if judgment_time_remaining <= 0.0:

			judgment_container.hide()


# =========================
# HEALTH SYSTEM
# =========================

func set_health(amount: float) -> void:

	# Keep health between 0 and 100.
	current_health = clampf(amount, 0.0, 100.0)

	health_bar.value = current_health


func apply_judgment_health(judgment: String) -> void:

	match judgment:

		"MISS":
			set_health(current_health - 10.0)

		"GOOD":
			set_health(current_health + 2.0)

		"GREAT":
			set_health(current_health + 4.0)

		"PERFECT":
			set_health(current_health + 6.0)

	# Update the score using the same judgment.
	apply_judgment_score(judgment)

	# DEBUG START
	print("Current Health: ", current_health)
	# DEBUG END


# =========================
# SCORE SYSTEM
# =========================

func apply_judgment_score(judgment: String) -> void:

	match judgment:

		"PERFECT":

			current_score += PERFECT_POINTS

			perfect_count += 1

			current_combo += 1

		"GREAT":

			current_score += GREAT_POINTS

			great_count += 1

			current_combo += 1

		"GOOD":

			current_score += GOOD_POINTS

			good_count += 1

			current_combo += 1

		"MISS":

			current_score += MISS_POINTS

			miss_count += 1

			# Missing a note breaks the combo.
			current_combo = 0

	# Record the highest combo achieved.
	highest_combo = maxi(
		highest_combo,
		current_combo
	)

	# Update the visible score.
	update_score_display()

	# DEBUG START
	print(
		"Score: ", current_score,
		" | Combo: ", current_combo,
		" | Highest Combo: ", highest_combo
	)
	# DEBUG END


# =========================
# UPDATE SCORE DISPLAY
# =========================

func update_score_display() -> void:

	# Display the score using at least seven digits.
	# Example: 0001000
	score_value.text = "%07d" % current_score


# =========================
# RESET PLAYER STATISTICS
# =========================

func reset_score() -> void:

	current_score = 0

	current_combo = 0
	highest_combo = 0

	perfect_count = 0
	great_count = 0
	good_count = 0
	miss_count = 0

	update_score_display()


# =========================
# ACCURACY CALCULATION
# =========================

func get_total_judgments() -> int:

	return (
		perfect_count
		+ great_count
		+ good_count
		+ miss_count
	)


func get_accuracy() -> float:

	var total_judgments: int = get_total_judgments()

	# Avoid dividing by zero.
	if total_judgments == 0:
		return 0.0

	# Calculate the maximum possible points
	# for the judgments recorded so far.
	var maximum_score: float = (
		total_judgments * PERFECT_POINTS
	)

	return (
		float(current_score)
		/ maximum_score
	) * 100.0


# =========================
# JUDGMENT DISPLAY
# =========================

func show_judgment(judgment: String) -> void:

	# Update the displayed judgment.
	judgment_display.text = judgment

	# Show the box and text together.
	judgment_container.show()

	# Restart the display timer whenever
	# a new judgment occurs.
	judgment_time_remaining = JUDGMENT_DURATION
