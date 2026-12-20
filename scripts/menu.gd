extends Control

func _on_tic_tac_toe_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/tic tac toe.tscn")


func _on_memory_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/memory.tscn")
