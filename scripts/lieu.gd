class_name Lieu
extends Node2D
## Scène de base d'un lieu : un écran fixe de 1280 x 720.
## Chaque lieu du jeu est une scène qui utilise ce script.
##
## Le script gère :
##   - les murs autour de l'écran ;
##   - le placement du joueur sur le bon repère à l'arrivée ;
##   - le dialogue d'arrivée (joué une seule fois) ;
##   - le dialogue de félicitations au retour après la réussite du minijeu ;
##   - le lancement automatique du minijeu à la première arrivée ;
##   - une petite barre d'information (titre du lieu et objets) ;
##   - le fond et la musique facultatifs fournis par l'équipe design
##     (image dont le nom contient le nom du lieu, son « musique_<nom_lieu> ») ;
##   - le son d'entrée « transition » (intro-01), joué une seule fois par lieu.
##
## Repères attendus dans la scène (noeuds nommés) :
##   Joueur  : instance de joueur.tscn
##   Depart  : Marker2D, position par défaut du joueur
##   Borne   : (facultatif) Interactif pour relancer le minijeu

@export var nom_lieu := "lieu"
@export var titre := "Lieu"
@export var couleur_fond := Color("F3EFE6")
@export var dialogue_arrivee := ""
## Dialogue joué automatiquement au retour quand le minijeu du lieu est réussi.
@export var dialogue_succes := ""
## Dialogue joué automatiquement au retour quand le minijeu du lieu est raté.
@export var dialogue_echec := ""
## Dialogue à choix joué juste après le dialogue de succès (ex. Soatia demande
## de porter les fichiers à Anjara).
@export var dialogue_choix_succes := ""
## Étape de mission jouée à l'arrivée quand « drapeau_mission » est posé et
## « drapeau_mission_fin » ne l'est pas encore (ex. dépôt des fichiers).
@export var dialogue_mission := ""
@export var drapeau_mission := ""
@export var drapeau_mission_fin := ""
## Scène rejointe automatiquement à la fin du dialogue de mission.
@export_file("*.tscn") var scene_apres_mission := ""
## Repère d'arrivée sur la carte après le dialogue de remerciement.
@export var repere_retour_carte := ""
@export_file("*.tscn") var minijeu_scene := ""
@export var minijeu_nom := ""
@export var taille_ecran := Vector2(1280, 720)

const CARTE := "res://scenes/carte.tscn"

var _label_hud: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(couleur_fond)
	Assets.jouer_musique(nom_lieu)
	_jouer_son_entree()
	_creer_murs()
	_creer_hud()
	_placer_joueur()
	GameState.objet_ajoute.connect(_on_objet_ajoute)
	_sequence_arrivee()


func _draw() -> void:
	var fond := Assets.image(nom_lieu)
	if fond != null:
		draw_texture_rect(fond, Rect2(Vector2.ZERO, taille_ecran), false)


## Joue le son d'entrée « transition » à la première entrée dans ce lieu seulement.
## Au retour dans un lieu déjà vu (après un minijeu par exemple), rien ne joue.
func _jouer_son_entree() -> void:
	var cle := "son_entree_" + nom_lieu
	if not Transition.occupe or GameState.a_drapeau(cle):
		return
	GameState.poser_drapeau(cle)
	Assets.jouer_son("transition")
	
	## Arrête la musique actuellement en cours.


func _sequence_arrivee() -> void:
	# Attend la fin du fondu d'ouverture avant de commencer.
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	# Mission à l'arrivée (ex. Fitia porte les fichiers à Anjara).
	if dialogue_mission != "" and drapeau_mission != "" \
			and GameState.a_drapeau(drapeau_mission) \
			and not GameState.a_drapeau(drapeau_mission_fin):
		await Dialogue.jouer(dialogue_mission)
		GameState.poser_drapeau(drapeau_mission_fin)
		if not Transition.occupe:
			if scene_apres_mission != "":
				Transition.aller_vers(scene_apres_mission)
			else:
				# Retour à la carte ; le joueur entre ensuite au lieu suivant.
				GameState.point_arrivee = repere_retour_carte
				Transition.aller_vers(CARTE)
		return
	# Minijeu du lieu raté : message d'échec (par exemple Chef Lova).
	if dialogue_echec != "" and minijeu_nom != "" \
			and GameState.dernier_minijeu == minijeu_nom \
			and not GameState.dernier_minijeu_reussi:
		GameState.dernier_minijeu = ""
		await Dialogue.jouer(dialogue_echec)
		return
	# Minijeu du lieu réussi : message de félicitations, joué une seule fois.
	if dialogue_succes != "" and minijeu_nom != "" \
			and GameState.minijeu_reussi(minijeu_nom) \
			and not GameState.a_drapeau("vu_succes_" + nom_lieu):
		GameState.poser_drapeau("vu_succes_" + nom_lieu)
		GameState.dernier_minijeu = ""
		await Dialogue.jouer(dialogue_succes)
		# Choix proposé juste après les remerciements (une seule fois).
		if dialogue_choix_succes != "" \
				and not GameState.a_drapeau("vu_choix_" + nom_lieu):
			GameState.poser_drapeau("vu_choix_" + nom_lieu)
			await Dialogue.jouer(dialogue_choix_succes)
		# Après le dialogue de remerciement, retour à la carte.
		# (Sauf si le dialogue mène déjà ailleurs, comme le dialogue final.)
		if not Transition.occupe:
			GameState.point_arrivee = repere_retour_carte
			Transition.aller_vers(CARTE)
		return
	GameState.dernier_minijeu = ""
	if dialogue_arrivee != "" and not GameState.a_drapeau("vu_" + nom_lieu):
		GameState.poser_drapeau("vu_" + nom_lieu)
		await Dialogue.jouer(dialogue_arrivee)
	


## Lance une étape préalable directement dans la salle (ex. chercher le
## tampon perdu) si un enfant du lieu sait la démarrer.
func lancer_etape_avant(nom: String) -> bool:
	for enfant in get_children():
		if enfant.has_method("demarrer_etape") and enfant.get("nom_etape") == nom:
			enfant.demarrer_etape()
			return true
	return false


## Lance le minijeu du lieu (appelée à l'arrivée ou par la borne).
func lancer_minijeu() -> void:
	if minijeu_scene == "" or Dialogue.actif or Transition.occupe:
		return
	if GameState.minijeu_reussi(minijeu_nom):
		Dialogue.dire("", "Ce défi est déjà réussi.")
		return
	GameState.minijeu_en_cours = minijeu_nom
	GameState.lieu_retour = scene_file_path
	Transition.aller_vers(minijeu_scene)


func _placer_joueur() -> void:
	var joueur := get_node_or_null("Joueur")
	if joueur == null:
		push_warning("Aucun noeud « Joueur » dans ce lieu.")
		return
	var repere := GameState.point_arrivee
	if repere != "" and has_node(repere):
		joueur.position = get_node(repere).position
	elif has_node("Depart"):
		joueur.position = get_node("Depart").position
	GameState.point_arrivee = ""


func _creer_murs() -> void:
	var murs := StaticBody2D.new()
	murs.name = "Murs"
	add_child(murs)
	var e := 60.0
	var l := taille_ecran.x
	var h := taille_ecran.y
	var definitions := [
		[Vector2(l / 2.0, -e / 2.0), Vector2(l, e)],
		[Vector2(l / 2.0, h + e / 2.0), Vector2(l, e)],
		[Vector2(-e / 2.0, h / 2.0), Vector2(e, h)],
		[Vector2(l + e / 2.0, h / 2.0), Vector2(e, h)],
	]
	for d in definitions:
		var forme := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = d[1]
		forme.shape = rectangle
		forme.position = d[0]
		murs.add_child(forme)


func _creer_hud() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 10
	add_child(couche)
	_label_hud = Label.new()
	_label_hud.position = Vector2(24, 16)
	_label_hud.add_theme_font_override("font", Assets.police("titre"))
	_label_hud.add_theme_font_size_override("font_size", 22)
	_label_hud.add_theme_color_override("font_color", Color("222E76"))
	couche.add_child(_label_hud)
	_maj_hud()


func _maj_hud() -> void:
	var objets := ", ".join(PackedStringArray(GameState.inventaire))
	var texte := titre
	if objets != "":
		texte += "   |   Objets : " + objets
	_label_hud.text = texte


func _on_objet_ajoute(_nom: String) -> void:
	_maj_hud()
