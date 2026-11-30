extends Control
@export var hud: CanvasLayer
var game_over_triggered: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("game_over")
	hide()

func show_game_over() -> void:
	if game_over_triggered:
		return
	game_over_triggered = true
	show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true


func _process(delta: float) -> void:
	if game_over_triggered: 
		return
	if not is_instance_valid(hud):
		push_error("GameOver: HUD is not assigned.")
		set_process(false)
		return
	var health = hud.get("current_health")
	if health != null and health <= 0.0:
		show_game_over()



func _on_retry_pressed() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()



func _on_songselect_pressed() -> void:
	var tree := get_tree()
	var error := tree.change_scene_to_file("res://Scenes/song_selection.tscn")
	tree.paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	tree.paused = false


func _on_quit_pressed() -> void:
	get_tree().quit()
