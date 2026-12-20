extends Control

@onready var grid = $GridContainer
@onready var prompt_text = $prompt
@onready var score_label = $score

var current_turn = "X"
var game_finished = false
var buttons = []
var vs_cpu = false
var round_id = 0

var score_pvp = {"X": 0, "O": 0}
var score_cpu = {"X": 0, "PC": 0}

var winner_moves = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]


func _ready():
	buttons = grid.get_children()
	
	for i in range(buttons.size()):
		buttons[i].pressed.connect(_on_buttons_pressed.bind(i))
	update_score_text()
	start_new_round()


func _on_buttons_pressed(index):
	if game_finished or buttons[index].text != "" or (vs_cpu and current_turn == "O"):
		return
	
	make_move(index)
	
	if vs_cpu and not game_finished and current_turn == "O":
		cpu_move()


func make_move(index):
	buttons[index].text = current_turn
	
	if current_turn == "X":
		set_button_color(buttons[index], Color("33ae00ff"))
	else:
		set_button_color(buttons[index], Color("d30000ff"))
	
	if check_win():
		game_finished = true
		give_point(current_turn)
		var winner_name = "PC" if (vs_cpu and current_turn == "O") else current_turn
		start_countdown_round(winner_name + " won the game!")
	
	elif check_tie():
		start_countdown_round("The game finished tie!")
		game_finished = true
	
	else:
		current_turn = "O" if current_turn == "X" else "X"
		update_turn_text()


func give_point(winner):
	if vs_cpu:
		if winner == "X":
			score_cpu["X"] += 1
		else:
			score_cpu["PC"] += 1
	else:
		score_pvp[winner] += 1
	update_score_text()


func update_score_text():
	if vs_cpu:
		score_label.text = "X: %d  -  PC: %d" % [score_cpu["X"], score_cpu["PC"]]
	else:
		score_label.text = "X: %d  -  O: %d" % [score_pvp["X"], score_pvp["O"]]


func update_turn_text():
	if vs_cpu and current_turn == "O":
		prompt_text.text = "PC's turn..."
	else:
		prompt_text.text = current_turn + "'s turn!"


func start_countdown_round(result_message):
	round_id += 1
	var current_id = round_id
	
	for seconds in range(3, 0, -1):
		if current_id != round_id:
			return
		prompt_text.text = result_message + "\nNew round ready in " + str(seconds) + "..."
		await get_tree().create_timer(1.0).timeout
	
	if current_id == round_id:
		start_new_round()
		

func start_new_round():
	round_id += 1
	game_finished = false
	
	for b in buttons:
		b.text = ""
		
		b.remove_theme_color_override("font_color")
		b.remove_theme_color_override("font_hover_color")
		b.remove_theme_color_override("font_pressed_color")
		b.remove_theme_color_override("font_focus_color")
	
	current_turn = ["X", "O"].pick_random()
	update_turn_text()
	
	if vs_cpu and current_turn == "O":
		cpu_move()


func cpu_move():
	var current_id = round_id
	await get_tree().create_timer(1).timeout
	
	if game_finished or current_id != round_id:
		return
	
	var move = find_move("O")
	
	if move == -1:
		move = find_move("X")
	
	if move == -1:
		var free = []
		
		for i in range(buttons.size()):
			if buttons[i].text == "":
				free.append(i)
		
		if  free.size() > 0:
			move = free.pick_random()
	
	if move != -1:
		make_move(move)


func find_move(symbol) -> int:
	for combo in winner_moves:
		var texts = [buttons[combo[0]].text, buttons[combo[1]].text, buttons[combo[2]].text]
		
		if texts.count(symbol) == 2 and texts.count("") == 1:
			return combo[texts.find("")]
	return -1


func check_win() -> bool:
	for combo in winner_moves:
		var a = buttons[combo[0]].text
		var b = buttons[combo[1]].text
		var c = buttons[combo[2]].text
		
		if a != "" and a == b and b == c:
			for i in combo:
				set_button_color(buttons[i], Color("7374e3ff"))
			
			return true
	return false


func check_tie() -> bool:
	for b in buttons:
		if b.text == "":
			return false
	return true


func _on_reset_pressed() -> void:
	if vs_cpu:
		score_cpu = {"X": 0, "PC": 0}
	else:
		score_pvp = {"X": 0, "O": 0}
	update_score_text()
	start_new_round()


func _on_cpu_toggle_toggled(toggled_on: bool) -> void:
	vs_cpu = toggled_on
	update_score_text()
	start_new_round()

func set_button_color(btn: Button, color: Color):
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", color)
	btn.add_theme_color_override("font_pressed_color", color)
	btn.add_theme_color_override("font_focus_color", color)


func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
