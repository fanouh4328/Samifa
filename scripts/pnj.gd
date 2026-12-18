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
## Étape à réussir avant le minijeu principal (ex. retrouver le tampon).
@export_file("*.tscn") var minijeu_avant_scene := ""
@export var minijeu_avant_nom := ""
@export var dialogue_avant_echec := ""
@export var hauteur_sprite := 80.0


func interagir() -> void:
	if Dialogue.actif or Transition.occupe:
		return
	Assets.jouer_son("interaction")

	# Raha efa vita ny minijeu, aseho ny dialogue faharoa.
	if dialogue_apres != "" and GameState.a_drapeau(drapeau_apres):
		await Dialogue.jouer(dialogue_apres)
		return

	# Étape préalable (ex. tampon perdu) : réussie ou déjà tentée ?
	var a_un_avant := minijeu_avant_scene != "" and minijeu_avant_nom != ""
	var avant_reussi := not a_un_avant or GameState.minijeu_reussi(minijeu_avant_nom)
	var avant_echoue := a_un_avant and GameState.minijeu_tente(minijeu_avant_nom) \
			and not GameState.minijeu_reussi(minijeu_avant_nom)

	# Déjà tenté sans réussite : dialogue d'échec, puis on repropose le minijeu.
	var deja_tente := minijeu_nom != "" and GameState.minijeu_tente(minijeu_nom) \
			and not GameState.minijeu_reussi(minijeu_nom)
	if dialogue_avant_echec != "" and avant_echoue:
		await Dialogue.jouer(dialogue_avant_echec)
	elif dialogue_echec != "" and deja_tente:
		await Dialogue.jouer(dialogue_echec)
	elif dialogue_id != "":
		await Dialogue.jouer(dialogue_id)

	# Rehefa vita ny dialogue voalohany, alefa ny minijeu.
	if minijeu_scene != "" and not GameState.minijeu_reussi(minijeu_nom):
		var scene := minijeu_scene
		var nom := minijeu_nom
		if not avant_reussi:
			scene = minijeu_avant_scene
			nom = minijeu_avant_nom
		GameState.minijeu_en_cours = nom
		GameState.lieu_retour = get_tree().current_scene.scene_file_path
		# Étape préalable faite directement dans la salle si possible.
		var racine := get_tree().current_scene
		if not avant_reussi and racine != null \
				and racine.has_method("lancer_etape_avant") \
				and racine.lancer_etape_avant(nom):
			return
		Transition.aller_vers(scene)


func _draw() -> void:
	var mots := nom_affiche.to_lower().split(" ", false)
	var image_pnj := Assets.image(mots[-1] if not mots.is_empty() else "pnj")
	var haut_tete := 44.0

	if image_pnj != null:
		var tex_size := image_pnj.get_size()
		var ratio := hauteur_sprite / maxf(tex_size.y, 1.0)
		var taille := tex_size * ratio
		var rect := Rect2(-taille.x * 0.5, -taille.y, taille.x, taille.y)

		# 4e argument = couleur blanche pour garder la teinte d'origine du PNG
		draw_texture_rect(image_pnj, rect, false, Color.WHITE)
		haut_tete = taille.y
	else:
		draw_circle(Vector2.ZERO, 22, couleur)
		draw_arc(Vector2.ZERO, 22, 0, TAU, 32, Color("030222ff"), 3.0)
		draw_circle(Vector2(-7, -5), 3, Color("030222ff"))
		draw_circle(Vector2(7, -5), 3, Color("030222ff"))

	_dessiner_texte(nom_affiche, Vector2(0, -haut_tete - 26.0))
	_dessiner_invite()
