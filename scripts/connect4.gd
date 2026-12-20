extends Control

@onready var grid = $GridContainer
@onready var status_label = $status
@onready var score_label = $score

const ROWS = 6
const COLONS = 7

var buttons = []
var board = []           #matrice 6x7: ""=vuoto, "R"=rosso, "Y"=giallo
var current_turn = "R"
var game_finished = false
var vs_cpu = false
var round_id = 0      #serve per fermare i vecchi timer se premo reset o cambio modalita

#punteggi separati per le due modalita
var score_pvp = {"R": 0, "Y": 0}
var score_cpu = {"R": 0, "PC": 0}

#colori dei "gettoni"
var color_empty = Color("1e1e1eff")
var color_red = Color("ce2227ff")
var color_yellow = Color("ffdf00ff")
var color_win = Color("3cba23ff")
 


func _ready():
	buttons = grid.get_children()
	
	if buttons.size() > 0:
		
		var style = buttons[0].get_theme_stylebox("normal")
		
		#salva il colore base dei cerchi vuoti preso dall'inspector
		if style is StyleBoxFlat:
			color_empty = style.bg_color
	
	#collega il click di tutti i 42 bottoni alla stessa funzione
	for i in range(buttons.size()):
		buttons[i].pressed.connect(_on_cell_pressed.bind(i))
	
	update_score_text()
	start_new_round()


func start_new_round():
	round_id += 1
	game_finished = false
	
	#inizializza la matrice 6x7 vuota
	board.clear()
	
	for r in range(ROWS):
		var row = []
		for c in range(COLONS):
			row.append("")
		board.append(row)
		
	#resetta il colore di tutti i 42 cerchi
	for b in buttons:
		set_circle_color(b, color_empty)
	
	#sceglie casualmente chi inizia tra rosso e giallo
	current_turn = ["R", "Y"].pick_random()
	update_status_text()
	
	if vs_cpu and current_turn == "Y":
		cpu_move()
 

func _on_cell_pressed(index):
	if game_finished or (vs_cpu and current_turn == "Y"):
		return
	
	#il resto della divisione per 7 mi dice in quale colonna ho cliccato
	var col = index % COLONS
	drop_piece(col)

 
func drop_piece(col):
	var target_row = -1
	
	#parte dal basso (riga 5) e sale finche non trova un buco libero
	for r in range(ROWS - 1, -1, -1):
		
		if board[r][col] == "":
			target_row = r
			break
	
	if target_row == -1:
		return
	
	board[target_row][col] = current_turn
	
	# trasforma riga e colonna nel numero esatto del bottone (da 0 a 41)
	var button_index = target_row * COLONS + col
	var piece_color = color_red if current_turn == "R" else color_yellow
	set_circle_color(buttons[button_index], piece_color)
	
	var winning_cells = check_win(current_turn)
	
	if winning_cells.size() > 0:
		game_finished = true
		
		for idx in winning_cells:
			set_circle_color(buttons[idx], color_win)
		
		give_point(current_turn)
		
		var winner_name = "Red" if current_turn == "R" else "Yellow"
		
		if vs_cpu and current_turn == "Y":
			winner_name = "PC"
		start_countdown_round(winner_name + " won the game!")
	
	elif check_tie():
		game_finished = true
		start_countdown_round("The game finished tie!")
	
	else:
		current_turn = "Y" if current_turn == "R" else "R"
		update_status_text()
		
		if vs_cpu and current_turn == "Y":
			cpu_move()


func give_point(winner: String):
	if vs_cpu:
		if winner == "R":
			score_cpu["R"] += 1
		else:
			score_cpu["PC"] += 1
	else:
		score_pvp[winner] += 1
	update_score_text()


func update_score_text():
	if vs_cpu:
		score_label.text = "Red: %d\nPC: %d" % [score_cpu["R"], score_cpu["PC"]]
	else:
		score_label.text = "Red: %d\nYellow: %d" % [score_pvp["R"], score_pvp["Y"]]


func update_status_text():
	if vs_cpu and current_turn == "Y":
		status_label.text = "PC's turn..."
	elif current_turn == "R":
		status_label.text = "Red's turn!"
	else:
		status_label.text = "Yellow's turn!"


#pausa di 6 secondi a fine partita prima di pulire la griglia
func start_countdown_round(result_message: String):
	round_id += 1
	var current_id = round_id
	
	#se nel frattempo ho premuto reset, esce e non fa nulla
	for seconds in range(6, 0, -1):
		if current_id != round_id:
			return
		status_label.text = result_message + "\nNew round ready in " + str(seconds) + "..."
		await get_tree().create_timer(1.0).timeout
	
	if current_id == round_id:
		start_new_round()


func cpu_move():
	var current_id = round_id
	
	await get_tree().create_timer(0.7).timeout
	
	if game_finished or current_id != round_id:
		return
	
	#1:controlla se il PC può vincere subito
	var chosen_col = find_winning_col("Y")
	
	#2:altrimenti blocca una vittoria immediata del Rosso
	if chosen_col == -1:
		chosen_col = find_winning_col("R")
	
	#3:altrimenti sceglie tra le colonne libere, evitando di farti da "pilastro" (80% di probabilità)
	if chosen_col == -1:
		var valid_colons = []
		var safe_colons = []
		
		for c in range(COLONS):
			if board[0][c] == "":
				valid_colons.append(c)
				if not gives_opponent_win(c):
					safe_colons.append(c)
		
		#80% delle volte (randf() < 0.8) sceglie solo tra le mosse "sicure" che non ti aiutano
		if safe_colons.size() > 0 and randf() < 0.8:
			safe_colons.shuffle()
			chosen_col = safe_colons[0]
		elif valid_colons.size() > 0:
			valid_colons.shuffle()
			chosen_col = valid_colons[0]
		
	if chosen_col != -1:
		drop_piece(chosen_col)
 

#simula la mossa del PC nella colonna 'col' e controlla se la casella subito sopra farebbe vincere "R"
func gives_opponent_win(col: int) -> bool:
	var target_row = -1
	
	for r in range(ROWS - 1, -1, -1):
		if board[r][col] == "":
			target_row = r
			break
	
	#se non c'è spazio o è l'ultima riga in alto (riga 0), non può farti da pilastro
	if target_row <= 0:
		return false
	
	#simula: il PC ("Y") mette il gettone in target_row, e R mette subito sopra (target_row - 1)
	board[target_row][col] = "Y"
	board[target_row - 1][col] = "R"
	var player_would_win = check_win("R").size() > 0
	
	#ripristina la matrice com'era prima della simulazione
	board[target_row - 1][col] = ""
	board[target_row][col] = ""
	
	return player_would_win


#prova a mettere un gettone finto in ogni colonna per vedere se fa 4
func find_winning_col(symbol: String) -> int:
	for c in range(COLONS):
		var target_row = -1
		
		for r in range(ROWS - 1, -1, -1):
			if board[r][c] == "":
				target_row = r
				break
		
		if target_row != -1:
			board[target_row][c] = symbol
			
			var wins = check_win(symbol).size() > 0
			
			board[target_row][c] = ""
			
			if wins:
				return c
	return -1


func check_win(symbol):
	#controlla 4 direzioni: orizzontale, verticale e le due diagonali
	var directions = [[0, 1], [1, 0], [1, 1], [1, -1]]
	
	for r in range(ROWS):
		for c in range(COLONS):
			if board[r][c] != symbol:
				continue
			
			for dir in directions:
				var line = [r * COLONS + c]
				
				for step in range(1, 4):
					var nr = r + dir[0] * step
					var nc = c + dir[1] * step
					
					if nr >= 0 and nr < ROWS and nc >= 0 and nc < COLONS and board[nr][nc] == symbol:
						line.append(nr * COLONS + nc)
					else:
						break
				
				if line.size() == 4:
					return line
	return []


#se anche solo una casella in cima (riga 0) è vuota, non e pareggio
func check_tie() -> bool:
	for c in range(COLONS):
		
		if board[0][c] == "":
			return false
	return true


func set_circle_color(button: Button, color: Color):
	# duplica lo stile del bottone cosi non cambia colore a tutti i 42 cerchi insieme
	var style = button.get_theme_stylebox("normal").duplicate()
	
	if style is StyleBoxFlat:
		style.bg_color = color
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)


func _on_reset_pressed() -> void:
	if vs_cpu:
		score_cpu = {"R": 0, "PC": 0}
	else:
		score_pvp = {"R": 0, "Y": 0}
	
	update_score_text()
	start_new_round()


func _on_vs_cpu_toggled(toggled_on: bool) -> void:
	vs_cpu = toggled_on
	update_score_text()
	start_new_round()


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
