extends Control

@onready var grid = $GridContainer
@onready var prompt_text = $prompt

var current_turn = "X"
var game_finished = false
var buttons = []
var vs_cpu = false

var winner_moves = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]


func _ready():
	buttons = grid.get_children()
	for i in range(buttons.size()):
		buttons[i].pressed.connect(_on_buttons_pressed.bind(i))


func _on_buttons_pressed(index):
	if game_finished or buttons[index].text != "" or (vs_cpu and current_turn == "O"):
		return
	
	make_move(index)
	
	if vs_cpu and not game_finished and current_turn == "0":
		cpu_move()


func make_move(index):
	buttons[index].text = current_turn
	
	if check_win():
		prompt_text.text = current_turn + " won the game!"
		game_finished = true
	
	elif check_tie():
		prompt_text.text = "The game finished tie!"
		game_finished = true
	
	else:
		current_turn = "0" if current_turn == "X" else "X"
		prompt_text.text = current_turn + "'s turn!"


func cpu_move():
	await get_tree().create_timer(0.4).timeout
	
	if game_finished:
		return
	
	var move = find_move("0")
	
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
			return true
	return false


func check_tie() -> bool:
	for b in buttons:
		if b.text == "":
			return false
	return true


func _on_reset_pressed() -> void:
	current_turn = "X"
	game_finished = false
	prompt_text.text = "X's turn!"
	for b in buttons:
		b.text = ""


func _on_cpu_toggle_toggled(toggled_on: bool) -> void:
	vs_cpu = toggled_on
	_on_reset_pressed()
