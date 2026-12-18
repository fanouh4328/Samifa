extends Minijeu
## Minijeu 1 : Tri de dossiers.
## Quinze dossiers arrivent un par un au centre, dans un ordre aléatoire. Flèche
## gauche (ou Q, ou clic sur le bac de gauche) : Archives. Flèche droite (ou D,
## ou clic sur le bac de droite) : Urgent.
## Réussite : objectif de bons tris atteint avant la fin du temps imparti.
## Échec : trop d'erreurs ou temps écoulé. Le joueur peut alors rejouer.
##
## À adapter : libellés et couleurs (panneau Inspecteur), images des objets,
## durée, objectif, erreurs maximales, retours visuels et sonores.

const TOTAL := 15
const CENTRE := Vector2(640, 250)
const ZONE_GAUCHE := Rect2(120, 400, 320, 240)
const ZONE_DROITE := Rect2(840, 400, 320, 240)

@export var libelle_gauche := "Archives"
@export var libelle_droite := "Urgent"
@export var couleur_gauche := Color("76B729")
@export var couleur_droite := Color("C0392B")
## Temps imparti, en secondes.
@export var duree := 23.0
## Nombre de dossiers correctement triés (sur TOTAL) pour gagner.
@export var objectif := 13
## Nombre d'erreurs tolérées (une erreur de plus = échec).
@export var erreurs_max := 3

var _numero := 0
var _score := 0
var _erreurs := 0
var _temps := 0.0
var _categorie := 0
var _titre_actuel := ""
var _dossiers := [
	{"titre": "Analyse thoracique", "categorie": 1},
	{"titre": "Consultation annuelle", "categorie": 0},
	{"titre": "Douleur abdominale aiguë", "categorie": 1},
	{"titre": "Bilan sanguin de routine", "categorie": 0},
	{"titre": "Traumatisme récent", "categorie": 1},
	{"titre": "Ancien dossier pédiatrique", "categorie": 0},
	{"titre": "Difficulté respiratoire", "categorie": 1},
	{"titre": "Vaccination de routine", "categorie": 0},
	{"titre": "Suivi post-opératoire stable", "categorie": 0},
	{"titre": "Réaction allergique sévère", "categorie": 1},
	{"titre": "Contrôle de tension stable", "categorie": 0},
	{"titre": "Certificat médical de sport", "categorie": 0},
	{"titre": "Fracture du poignet récente", "categorie": 1},
	{"titre": "Douleur thoracique intense", "categorie": 1},
	{"titre": "Résultats d'analyses normaux", "categorie": 0}
]
var _actif := false
var _demarre := false
var _couleur_retour := Color.TRANSPARENT
var _label_info: Label
var _bouton_commencer: Button


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("F3EFE6"))

	_label_info = Label.new()
	_label_info.position = Vector2(24, 16)
	_label_info.add_theme_font_override("font", Assets.police("texte"))
	_label_info.add_theme_font_size_override("font_size", 26)
	_label_info.add_theme_color_override("font_color", Color("222E76"))
	add_child(_label_info)

	_bouton_commencer = Button.new()
	_bouton_commencer.text = "COMMENCER"
	_bouton_commencer.position = Vector2(540, 400)
	_bouton_commencer.size = Vector2(200, 60)
	_bouton_commencer.add_theme_font_override("font", Assets.police("titre"))
	_bouton_commencer.pressed.connect(_commencer)
	add_child(_bouton_commencer)

	_actif = false
	_demarre = false
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	if not _actif:
		return
	_temps -= delta
	if _temps <= 0.0:
		_temps = 0.0
		_perdre()
		return
	_maj_info()


func _commencer() -> void:
	if _demarre:
		return
	_demarre = true
	_actif = true
	_temps = duree
	_bouton_commencer.hide()
	set_process(true)
	_dossiers.shuffle()
	_nouvel_objet()


func _unhandled_input(event: InputEvent) -> void:
	if not _demarre and event.is_action_pressed("ui_accept"):
		_commencer()
		return

	if not _actif:
		return

	if event.is_action_pressed("gauche"):
		_trier(0)
	elif event.is_action_pressed("droite"):
		_trier(1)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		# Clic sur un bac, ou fin d'un glisser-déposer du dossier vers un bac.
		if ZONE_GAUCHE.has_point(event.position):
			_trier(0)
		elif ZONE_DROITE.has_point(event.position):
			_trier(1)


func _trier(cote: int) -> void:
	if not _actif:
		return
	if cote == _categorie:
		_score += 1
		retour_succes()
		if _score >= objectif:
			_gagner()
			return
	else:
		_erreurs += 1
		retour_echec()
		if _erreurs > erreurs_max:
			_perdre()
			return
	_numero += 1
	if _numero >= TOTAL:
		_perdre()
	else:
		_nouvel_objet()


func _gagner() -> void:
	_actif = false
	set_process(false)
	_label_info.text = "Terminé"
	terminer(true, _score)


func _perdre() -> void:
	_actif = false
	set_process(false)
	_label_info.text = "Terminé"
	terminer(false, _score)


func _nouvel_objet() -> void:
	var dossier = _dossiers[_numero]
	_titre_actuel = dossier["titre"]
	_categorie = dossier["categorie"]
	_maj_info()
	queue_redraw()


func _maj_info() -> void:
	_label_info.text = "Dossier %d / %d     Score : %d / %d     Objectif : %d     Erreurs : %d / %d     Temps : %d s" % [
		_numero + 1, TOTAL, _score, TOTAL, objectif, _erreurs, erreurs_max, int(ceil(_temps))
	]


## Retours à compléter pendant la séance « game feel » :
## tween, son, particules, secousse de caméra...
func retour_succes() -> void:
	Assets.jouer_son("clic", -6.0)
	_couleur_retour = Color(0.2, 0.8, 0.3, 0.3)
	queue_redraw()
	effacer_retour()


func retour_echec() -> void:
	Assets.jouer_son("erreur")
	_couleur_retour = Color(0.9, 0.1, 0.1, 0.3)
	queue_redraw()
	effacer_retour()


func effacer_retour() -> void:
	await get_tree().create_timer(0.2).timeout
	_couleur_retour = Color.TRANSPARENT
	queue_redraw()


func _draw() -> void:
	if not _demarre:
		return
	if _couleur_retour != Color.TRANSPARENT:
		draw_rect(Rect2(0, 0, 1280, 720), _couleur_retour)
	var police := Assets.police("texte")
	draw_rect(Rect2(120, 400, 320, 240), couleur_gauche)
	draw_rect(Rect2(840, 400, 320, 240), couleur_droite)
	draw_string(police, Vector2(120, 530), libelle_gauche, HORIZONTAL_ALIGNMENT_CENTER, 320, 40, Color.WHITE)
	draw_string(police, Vector2(840, 530), libelle_droite, HORIZONTAL_ALIGNMENT_CENTER, 320, 40, Color.WHITE)
	# Fiche médicale (image facultative : un fichier dont le nom contient « dossier »)
	var image_dossier := Assets.image("dossier")
	if image_dossier != null:
		draw_texture_rect(image_dossier, Rect2(440, 130, 400, 220), false)
	else:
		draw_rect(Rect2(440, 130, 400, 220), Color.WHITE)
		draw_rect(Rect2(440, 130, 400, 220), Color("030222ff"), false, 3)

	# Dossier médical
	draw_string(
		police,
		Vector2(460, 190),
		"DOSSIER MÉDICAL",
		HORIZONTAL_ALIGNMENT_CENTER,
		360,
		22,
		Color("C0392B")
	)

	# Titre du dossier
	draw_string(
		police,
		Vector2(460, 245),
		_titre_actuel,
		HORIZONTAL_ALIGNMENT_CENTER,
		360,
		28,
		Color("030222ff")
	)
