class_name Pnj
extends Interactif
## Personnage non joueur. Une pression sur E lance son dialogue.
##
## dialogue_id    : dialogue joué par défaut (identifiant dans dialogues.json)
## dialogue_apres : dialogue joué quand le drapeau « drapeau_apres » est posé
##                  (par exemple après la réussite d'un minijeu)
## dialogue_echec : dialogue joué quand le minijeu a déjà été tenté sans
##                  réussite, avant de proposer de rejouer

@export var nom_affiche := "PNJ"
@export var dialogue_id := ""
@export var dialogue_apres := ""
@export var dialogue_echec := ""
@export var drapeau_apres := ""
@export var couleur := Color("E4572E")
@export var minijeu_scene := ""
@export var minijeu_nom := ""


func interagir() -> void:
	if Dialogue.actif or Transition.occupe:
		return
	Assets.jouer_son("interaction")

	# Raha efa vita ny minijeu, aseho ny dialogue faharoa.
	if dialogue_apres != "" and GameState.a_drapeau(drapeau_apres):
		await Dialogue.jouer(dialogue_apres)
		return

	# Déjà tenté sans réussite : dialogue d'échec, puis on repropose le minijeu.
	var deja_tente := minijeu_nom != "" and GameState.minijeu_tente(minijeu_nom) \
			and not GameState.minijeu_reussi(minijeu_nom)
	if dialogue_echec != "" and deja_tente:
		await Dialogue.jouer(dialogue_echec)
	elif dialogue_id != "":
		await Dialogue.jouer(dialogue_id)

	# Rehefa vita ny dialogue voalohany, alefa ny minijeu.
	if minijeu_scene != "" and not GameState.minijeu_reussi(minijeu_nom):
		GameState.minijeu_en_cours = minijeu_nom
		GameState.lieu_retour = get_tree().current_scene.scene_file_path
		Transition.aller_vers(minijeu_scene)

func _draw() -> void:
	# Image facultative : un fichier dont le nom contient le nom du personnage
	# (« anjara.png », « chef lova.png »).
	var mots := nom_affiche.to_lower().split(" ", false)
	var image_pnj := Assets.image(mots[-1] if not mots.is_empty() else "pnj")
	if image_pnj != null:
		draw_texture_rect(image_pnj, Rect2(-40, -44, 80, 80), false)
	else:
		draw_circle(Vector2.ZERO, 22, couleur)
		draw_arc(Vector2.ZERO, 22, 0, TAU, 32, Color("222E76"), 3.0)
		draw_circle(Vector2(-7, -5), 3, Color("222E76"))
		draw_circle(Vector2(7, -5), 3, Color("222E76"))
	_dessiner_texte(nom_affiche, Vector2(0, -34))
	_dessiner_invite()
