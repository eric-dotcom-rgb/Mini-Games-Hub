extends Control

@onready var grid = $GridContainer
@onready var moves_label = $"moves counter"

var buttons = []
var card_scenes = []      # Contiene le 16 scene mescolate (8 coppie)
var card_ids = []         # Contiene i numeri da 0 a 7 per confrontare le coppie
var card_icons = []       # Riferimenti ai disegni istanziati dentro ogni pulsante

var first_card = -1
var second_card = -1
var can_click = true
var moves = 0
var pairs_found = 0

func _ready():
	buttons = grid.get_children()
	for i in range(buttons.size()):
		buttons[i].pressed.connect(_on_card_pressed.bind(i))
	start_game()

func start_game():
	first_card = -1
	second_card = -1
	can_click = true
	moves = 0
	pairs_found = 0
	moves_label.text = "Moves: 0"
	
	for icon in card_icons:
		if is_instance_valid(icon):
			icon.queue_free()
	card_icons.clear()
	
	var loaded_icons = []
	
	for i in range(1, 11):
		loaded_icons.append(load("res://scenes/memory icons/icon " + str(i) + ".tscn"))
	
	var deck = []
	
	for id in range(10):
		deck.append(id)
		deck.append(id)
	deck.shuffle()
	
	card_ids = deck
	card_scenes.clear()
	
	for i in range(buttons.size()):
		buttons[i].disabled = false
		var id = card_ids[i]
		var icon_instance = loaded_icons[id].instantiate()
		icon_instance.visible = false
		buttons[i].add_child(icon_instance)
		card_icons.append(icon_instance)

func _on_card_pressed(index):
	if not can_click or card_icons[index].visible or index == first_card:
		return
	
	card_icons[index].visible = true
	
	if first_card == -1:
		first_card = index
	else:
		second_card = index
		can_click = false
		moves += 1
		moves_label.text = "Moves: " + str(moves)
		check_match()

func check_match():
	if card_ids[first_card] == card_ids[second_card]:
		buttons[first_card].disabled = true
		buttons[second_card].disabled = true
		pairs_found += 1
		first_card = -1
		second_card = -1
		can_click = true
		
		if pairs_found == 10:
			moves_label.text = "You won in " + str(moves) + " moves!"
	else:
		await get_tree().create_timer(0.8).timeout
		card_icons[first_card].visible = false
		card_icons[second_card].visible = false
		first_card = -1
		second_card = -1
		can_click = true

func _on_reset_pressed() -> void:
	start_game()

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
