extends Node2D
## Écran de fin : départ en vacances. Proposé après la réussite du dernier
## minijeu (via l'effet « aller_scene » du dialogue final de Chef Lova).

const CARTE := "res://scenes/carte.tscn"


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

	var couche := CanvasLayer.new()
	add_child(couche)

	var titre := Label.new()
	titre.text = "Départ en vacances !"
	titre.position = Vector2(0, 170)
	titre.size = Vector2(1280, 90)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_override("font", Assets.police("titre"))
	titre.add_theme_font_size_override("font_size", 64)
	titre.add_theme_color_override("font_color", Color("222E76"))
	couche.add_child(titre)

	var sous_titre := Label.new()
	sous_titre.text = "Mission accomplie : Fitia a terminé sa garde et peut partir en vacances.\nMerci d'avoir joué !"
	sous_titre.position = Vector2(140, 290)
	sous_titre.size = Vector2(1000, 110)
	sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sous_titre.add_theme_font_override("font", Assets.police("texte"))
	sous_titre.add_theme_font_size_override("font_size", 28)
	sous_titre.add_theme_color_override("font_color", Color("222E76"))
	couche.add_child(sous_titre)

	var bouton := Button.new()
	bouton.text = "REJOUER"
	bouton.position = Vector2(520, 550)
	bouton.size = Vector2(240, 70)
	bouton.add_theme_font_override("font", Assets.police("titre"))
	bouton.add_theme_font_size_override("font_size", 28)
	bouton.pressed.connect(_rejouer)
	couche.add_child(bouton)


func _rejouer() -> void:
	GameState.reinitialiser()
	Transition.aller_vers(CARTE)
