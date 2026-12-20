extends Control

@onready var grid = $GridContainer
@onready var status_label = $status
@onready var score_label = $score
@onready var timer_label = $timer
@onready var start_button = $"start-reset"


var buttons = []
var active_mole = -1                   #indice della buca (0..8) in cui c'è la talpa adesso (-1 = nessuna)
var score = 0
var time_left = 30
var is_playing = false
var game_id = 0                       #serve per bloccare i vecchi timer se premi Start/Reset durante una partita

#colori per talpa e colpo riuscito
var color_mole = Color("ff7300ff") #arancione acceso per la talpa
var color_hit = Color("3cba23ff")  #verde quando la colpisci



func _ready():
	buttons = grid.get_children()
	
	#salva il colore scuro base delle buche preso dall'Inspector
	if buttons.size() > 0:
		var style = buttons[0].get_theme_stylebox("normal")
	
	for i in range(buttons.size()):
		buttons[i].pressed.connect(_on_hole_pressed.bind(i))
	
	reset_board()
	
	start_button.text = "START"



func reset_board():
	active_mole = -1
	
	for b in buttons:
		b.text = ""
		reset_hole_style(b)


func start_game():
	game_id += 1
	var current_id = game_id
	
	#prepara lo stato iniziale e ferma eventuali partite in corso
	is_playing = false
	score = 0
	time_left = 30
	
	score_label.text = "Score: 0"
	timer_label.text = "Time: 30"
	start_button.text = "RESET"
	reset_board()
	
	#countdown preparatorio di 3 secondi
	for seconds in range(3, 0, -1):
		if current_id != game_id:
			return
		status_label.text = "Be ready to hit the moles!\nStarting in " + str(seconds) + "..."
		await get_tree().create_timer(1.0).timeout
	
	if current_id != game_id:
		return
	
	#inizia la partita vera e propria dopo i 3 secondi
	is_playing = true
	status_label.text = "Hit the moles!"
	run_countdown(current_id)
	spawn_moles(current_id)



#gestisce il timer da 30 a 0 secondi
func run_countdown(current_id):
	while time_left > 0 and is_playing and current_id == game_id:
		await get_tree().create_timer(1.0).timeout
		if not is_playing or current_id != game_id:
			return
		time_left -= 1
		timer_label.text = "Time: " + str(time_left)
	
	if current_id == game_id and is_playing:
		end_game()


#fa spuntare una talpa in una buca casuale a ritmo sempre più veloce
func spawn_moles(current_id):
	while is_playing and current_id == game_id:
		#sceglie una buca casuale diversa dall'ultima
		var next_hole = randi() % buttons.size()
		
		active_mole = next_hole
		set_hole_color(buttons[active_mole], color_mole)
		
		#la talpa resta fuori per un tempo tra 0.55 e 0.9 secondi (più veloce man mano che passa il tempo)
		var show_time = randf_range(0.55, 0.9)
		
		await get_tree().create_timer(show_time).timeout
		
		if not is_playing or current_id != game_id:
			return
		
		#se non è stata colpita in tempo, rientra nella buca
		if active_mole == next_hole:
			reset_hole_style(buttons[active_mole])
			active_mole = -1
		
		#piccola pausa prima della prossima talpa
		await get_tree().create_timer(0.25).timeout


func _on_hole_pressed(index):
	if not is_playing:
		return
	
	#se hai cliccato proprio la buca con la talpa attiva
	if index == active_mole:
		score += 1
		score_label.text = "Score: " + str(score)
		active_mole = -1 #evita doppi punti sullo stesso click
		
		#illumina la buca di verde per un attimo per dare feedback visivo
		set_hole_color(buttons[index], color_hit)
		
		await get_tree().create_timer(0.15).timeout
		if index != active_mole:
			reset_hole_style(buttons[index])


func reset_hole_style(button: Button):
	button.remove_theme_stylebox_override("normal")
	button.remove_theme_stylebox_override("hover")
	button.remove_theme_stylebox_override("pressed")


func end_game():
	is_playing = false
	active_mole = -1
	reset_board()
	status_label.text = "Time's up! Final Score: " + str(score)
	start_button.text = "START"


#duplica lo stile della singola buca per colorarla senza cambiare le altre 8
func set_hole_color(btn: Button, color: Color):
	var style = btn.get_theme_stylebox("normal").duplicate()
	if style is StyleBoxFlat:
		style.bg_color = color
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)


func _on_start_reset_pressed() -> void:
	start_game()

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
