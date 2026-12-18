extends Node2D

const GuideCarte := preload("res://scripts/guide_carte.gd")

func _ready() -> void:
	Assets.jouer_intro()
	_placer_joueur()
	var guide := GuideCarte.new()
	add_child(guide)
	_jouer_intro()


## Joue le dialogue d'accueil du narrateur une seule fois (première arrivée).
func _jouer_intro() -> void:
	if GameState.a_drapeau("vu_carte_intro"):
		return
	GameState.poser_drapeau("vu_carte_intro")
	await Dialogue.jouer("carte_intro")


func _placer_joueur() -> void:
	var joueur := get_node_or_null("Joueur")
	if joueur == null:
		return
	var repere := GameState.point_arrivee
	if repere != "" and has_node(repere):
		joueur.position = get_node(repere).position
	elif has_node("Depart"):
		joueur.position = get_node("Depart").position
	GameState.point_arrivee = ""
