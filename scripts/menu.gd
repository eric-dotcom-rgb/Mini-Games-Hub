extends Control

func _on_tic_tac_toe_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/tic tac toe.tscn")


func _on_memory_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/memory.tscn")


func _on_connect_4_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/connect4.tscn")


func _on_whack_a_mole_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/whack a mole.tscn")
