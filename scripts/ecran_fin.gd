extends Node2D
## Écran de fin : départ en vacances. Proposé après la réussite du dernier
## minijeu (via l'effet « aller_scene » du dialogue final de Chef Lova).
## Affiche le message final, le résultat des mini-jeux, le rang (Bronze,
## Argent ou Or) et les boutons Recommencer / Quitter / Crédits.

const CARTE := "res://scenes/carte.tscn"

## Noms des mini-jeux tels qu'enregistrés dans GameState.
const NOMS_MINIJEUX := ["tri_dossiers", "tampon_fiches", "esquive_pot"]
## Libellés affichés pour chaque mini-jeu.
const LIBELLES_MINIJEUX := {
	"tri_dossiers": "Tri des dossiers",
	"tampon_fiches": "Tamponner les fiches",
	"esquive_pot": "Esquive",
}
## Score maximum brut de chaque mini-jeu.
const MAX_PAR_JEU := {
	"tri_dossiers": 15,
	"tampon_fiches": 15,
	"esquive_pot": 3,
}

var _couche: CanvasLayer
var _credits_couche: CanvasLayer


func _draw() -> void:
	# Image facultative de l'équipe design : un fichier dont le nom contient « ecran_fin ».
	var fond := Assets.image("ecran_fin")
	if fond != null:
		draw_texture_rect(fond, Rect2(0, 0, 1280, 720), false)


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("FBEFD9"))

	# Son de victoire finale : tous les mini-jeux sont terminés.
	Assets.jouer_son("Victory")
	Assets.jouer_musique("ecran_fin")

	_couche = CanvasLayer.new()
	add_child(_couche)

	# --- Titre ---
	var titre := Label.new()
	titre.text = "EN ROUTE, DOCTEUR !"
	titre.position = Vector2(400, 60)
	titre.size = Vector2(880, 70)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_override("font", Assets.police("titre"))
	titre.add_theme_font_size_override("font_size", 60)
	titre.add_theme_color_override("font_color", Color("14205C"))
	titre.add_theme_color_override("font_outline_color", Color("FFFDF6"))
	titre.add_theme_constant_override("outline_size", 8)
	_couche.add_child(titre)

	# --- Message final ---
	var message := Label.new()
	message.text = "Félicitations Fitia !\nVous avez terminé votre journée de travail !"
	message.position = Vector2(400, 150)
	message.size = Vector2(880, 90)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_override("font", Assets.police("texte"))
	message.add_theme_font_size_override("font_size", 28)
	message.add_theme_color_override("font_color", Color("14205C"))
	message.add_theme_color_override("font_outline_color", Color("FFFDF6"))
	message.add_theme_constant_override("outline_size", 6)
	_couche.add_child(message)

	# --- Résultats des mini-jeux ---
	var y := 260.0
	var total_normalise := 0
	for nom in NOMS_MINIJEUX:
		var score_brut := _score_minijeu(nom)
		var max_brut: int = int(MAX_PAR_JEU.get(nom, 1))
		var score_norm: int = 0
		if max_brut > 0:
			score_norm = int(round(float(score_brut) * 10.0 / float(max_brut)))
		score_norm = clampi(score_norm, 0, 10)
		total_normalise += score_norm

		var reussi := GameState.minijeu_reussi(nom)
		var statut := "Réussi" if reussi else "Raté"
		var ligne := Label.new()
		ligne.text = "%s : %s  (%d/%d)" % [str(LIBELLES_MINIJEUX.get(nom, nom)), statut, score_brut, max_brut]
		ligne.position = Vector2(540, y)
		ligne.size = Vector2(600, 34)
		ligne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ligne.add_theme_font_override("font", Assets.police("texte"))
		ligne.add_theme_font_size_override("font_size", 22)
		ligne.add_theme_color_override("font_color", Color("0B6B43") if reussi else Color("A31F14"))
		ligne.add_theme_color_override("font_outline_color", Color("FFFDF6"))
		ligne.add_theme_constant_override("outline_size", 5)
		_couche.add_child(ligne)
		y += 36.0

	# --- Score total ---
	var total_label := Label.new()
	total_label.text = "Score total : %d / 30" % total_normalise
	total_label.position = Vector2(400, y + 10)
	total_label.size = Vector2(880, 40)
	total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total_label.add_theme_font_override("font", Assets.police("titre"))
	total_label.add_theme_font_size_override("font_size", 30)
	total_label.add_theme_color_override("font_color", Color("14205C"))
	total_label.add_theme_color_override("font_outline_color", Color("FFFDF6"))
	total_label.add_theme_constant_override("outline_size", 6)
	_couche.add_child(total_label)

	# --- Rang final ---
	var rang := _calculer_rang(total_normalise)
	var rang_label := Label.new()
	rang_label.text = "Votre rang : " + rang
	rang_label.position = Vector2(400, y + 60)
	rang_label.size = Vector2(880, 60)
	rang_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rang_label.add_theme_font_override("font", Assets.police("titre"))
	rang_label.add_theme_font_size_override("font_size", 44)
	rang_label.add_theme_color_override("font_color", Color("8A5A00"))
	rang_label.add_theme_color_override("font_outline_color", Color("FFFDF6"))
	rang_label.add_theme_constant_override("outline_size", 6)
	_couche.add_child(rang_label)

	# --- Boutons ---
	var boutons_y := 620.0
	var btn_rejouer := Button.new()
	btn_rejouer.text = "RECOMMENCER"
	btn_rejouer.position = Vector2(180, boutons_y)
	btn_rejouer.size = Vector2(260, 60)
	btn_rejouer.add_theme_font_override("font", Assets.police("titre"))
	btn_rejouer.add_theme_font_size_override("font_size", 22)
	btn_rejouer.pressed.connect(_rejouer)
	_couche.add_child(btn_rejouer)

	var btn_credits := Button.new()
	btn_credits.text = "CRÉDITS"
	btn_credits.position = Vector2(510, boutons_y)
	btn_credits.size = Vector2(260, 60)
	btn_credits.add_theme_font_override("font", Assets.police("titre"))
	btn_credits.add_theme_font_size_override("font_size", 22)
	btn_credits.pressed.connect(_afficher_credits)
	_couche.add_child(btn_credits)

	var btn_quitter := Button.new()
	btn_quitter.text = "QUITTER"
	btn_quitter.position = Vector2(840, boutons_y)
	btn_quitter.size = Vector2(260, 60)
	btn_quitter.add_theme_font_override("font", Assets.police("titre"))
	btn_quitter.add_theme_font_size_override("font_size", 22)
	btn_quitter.pressed.connect(_quitter)
	_couche.add_child(btn_quitter)


func _score_minijeu(nom: String) -> int:
	if not GameState.minijeu_tente(nom):
		return 0
	var donnees: Dictionary = GameState.minijeux.get(nom, {}) as Dictionary
	return int(donnees.get("score", 0))


func _calculer_rang(total: int) -> String:
	if total >= 24:
		return "OR 🥇"
	elif total >= 15:
		return "ARGENT 🥈"
	else:
		return "BRONZE 🥉"


func _rejouer() -> void:
	GameState.reinitialiser()
	Transition.aller_vers(CARTE)


func _quitter() -> void:
	get_tree().quit()


func _afficher_credits() -> void:
	if _credits_couche != null and is_instance_valid(_credits_couche):
		return
	_credits_couche = CanvasLayer.new()
	_credits_couche.layer = 30
	add_child(_credits_couche)

	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 0.75)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_credits_couche.add_child(fond)

	var panneau := Panel.new()
	panneau.position = Vector2(240, 100)
	panneau.size = Vector2(800, 520)
	var style_credits := StyleBoxFlat.new()
	style_credits.bg_color = Color("222E76")
	style_credits.set_corner_radius_all(14)
	panneau.add_theme_stylebox_override("panel", style_credits)
	_credits_couche.add_child(panneau)

	var texte := Label.new()
	texte.text = "CRÉDITS\n\n" + _lire_credits()
	texte.position = Vector2(20, 20)
	texte.size = Vector2(760, 440)
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.add_theme_font_override("font", Assets.police("texte"))
	texte.add_theme_font_size_override("font_size", 18)
	texte.add_theme_color_override("font_color", Color("F5E6B8"))
	panneau.add_child(texte)

	var btn_fermer := Button.new()
	btn_fermer.text = "FERMER"
	btn_fermer.position = Vector2(300, 460)
	btn_fermer.size = Vector2(200, 45)
	btn_fermer.add_theme_font_override("font", Assets.police("titre"))
	btn_fermer.add_theme_font_size_override("font_size", 20)
	btn_fermer.pressed.connect(_fermer_credits)
	panneau.add_child(btn_fermer)


func _fermer_credits() -> void:
	if _credits_couche != null and is_instance_valid(_credits_couche):
		_credits_couche.queue_free()
		_credits_couche = null


func _lire_credits() -> String:
	return "Sons :\n" + \
		"- Pas du Docteur : Soft snow footsteps (Freesound, CC0)\n" + \
		"- Ouverture de porte : Intro 01 (Freesound, CC0)\n" + \
		"- Dialogue : Game User Interface Sound (Freesound, CC0)\n" + \
		"- Réussite : Collected Item (Freesound, CC0)\n" + \
		"- Échec : Failure 01 (Freesound, CC0)\n\n" + \
		"Merci d'avoir joué !"
