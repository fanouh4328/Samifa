extends Minijeu
## Minijeu 2 : Tamponner les fiches.
## Huit cas (4 colonnes x 2 lignes). Des fiches apparaissent au calme dans les
## cas vides : des fiches OK (vertes) et des fausses fiches (rouges).
## Clique gauche sur une fiche OK pour la tamponner. Une fiche tamponnée reste
## affichée dans son cas, puis le cas se vide. Ne clique pas sur les fausses
## fiches : chaque clic fait perdre une vie.
## Réussite : objectif de fiches OK tamponnées avant la fin du chrono.
## Échec : plus de vies, ou temps écoulé.

const COLONNES := 4
const LIGNES := 2
const TAILLE_CASE := Vector2(250, 140)
const ESPACE := Vector2(24, 24)
const ORIGINE := Vector2(104, 230)
const PROBABILITE_FAUSSE := 0.3
## Nombre minimum de fausses fiches (pièges) toujours présentes sur le plateau.
const FAUSSES_MIN := 2

@export var duree := 20.0
## Nombre de fiches OK à tamponner pour gagner.
@export var objectif := 15
## Nombre de vies (une erreur enlève une vie).
@export var vies_max := 3
## Temps entre deux nouvelles fiches, en secondes.
@export var intervalle_apparition := 0.03
## Temps pendant lequel une fiche tamponnée reste affichée, en secondes.
@export var duree_tampon := 2.5
## Temps pendant lequel une fausse fiche reste affichée si on ne la touche pas.
@export var duree_fausse := 4.0
@export var couleur_ok := Color("2E9E6B")
@export var couleur_fausse := Color("C0392B")
@export var couleur_tampon := Color("1F6FB2")

## Une case : {"etat": "vide" | "attente" | "tamponnee" | "erreur",
##             "type": "" | "ok" | "fausse",
##             "restant": temps avant que la case se vide (0 = sans limite)}
var _cases: Array[Dictionary] = []
var _validees := 0
var _erreurs := 0
var _temps := 0.0
var _prochain := 0.0
var _actif := false
var _demarre := false
var _couleur_retour := Color.TRANSPARENT
var _label_info: Label
var _bouton_commencer: Button
var _style_vide: StyleBoxFlat
var _style_ok: StyleBoxFlat
var _style_fausse: StyleBoxFlat
var _style_erreur: StyleBoxFlat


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

	_style_vide = _creer_style(Color("FFFDF8"), Color("B8B8B8"))
	_style_ok = _creer_style(Color("E4F3EA"), couleur_ok)
	_style_fausse = _creer_style(Color("FBE5E5"), couleur_fausse)
	_style_erreur = _creer_style(Color("F6C9C9"), couleur_fausse)

	_cases.resize(COLONNES * LIGNES)
	for i in _cases.size():
		_cases[i] = {"etat": "vide", "type": "", "restant": 0.0}
	_actif = false
	_demarre = false
	set_process(false)
	queue_redraw()


func _creer_style(fond: Color, bordure: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fond
	style.border_color = bordure
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	return style


func _process(delta: float) -> void:
	if not _actif:
		return
	_temps = maxf(0.0, _temps - delta)
	if _temps <= 0.0:
		_maj_info()
		_perdre()
		return

	# Une nouvelle fiche arrive de temps en temps, dans une case vide.
	_prochain -= delta
	if _prochain <= 0.0:
		if _ajouter_fiche():
			_prochain = intervalle_apparition
		else:
			_prochain = 0.25

	# Les fiches tamponnées ou ratées s'effacent à la fin de leur temps.
	for c in _cases:
		if c["restant"] > 0.0:
			c["restant"] -= delta
			if c["restant"] <= 0.0:
				_vider(c)

	_maj_info()
	queue_redraw()


func _commencer() -> void:
	if _demarre:
		return
	_demarre = true
	_actif = true
	_temps = duree
	_validees = 0
	_erreurs = 0
	_prochain = intervalle_apparition
	for c in _cases:
		_vider(c)
	# Le plateau démarre avec quelques fiches.
	for i in _cases.size():
		_ajouter_fiche()
	_bouton_commencer.hide()
	set_process(true)
	_maj_info()
	queue_redraw()


func _ajouter_fiche() -> bool:
	var vides: Array[int] = []
	for i in _cases.size():
		if _cases[i]["etat"] == "vide":
			vides.append(i)
	if vides.is_empty():
		return false
	var index: int = vides[randi() % vides.size()]
	var fausses := 0
	for c in _cases:
		if c["etat"] == "attente" and c["type"] == "fausse":
			fausses += 1
	var fausse := fausses < FAUSSES_MIN or randf() < PROBABILITE_FAUSSE
	_cases[index] = {
		"etat": "attente",
		"type": "fausse" if fausse else "ok",
		"restant": duree_fausse if fausse else 0.0
	}
	return true


func _vider(case: Dictionary) -> void:
	case["etat"] = "vide"
	case["type"] = ""
	case["restant"] = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not _demarre and event.is_action_pressed("ui_accept"):
		_commencer()
		return

	if not _actif:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_cliquer(event.position)


func _cliquer(position_clic: Vector2) -> void:
	for i in _cases.size():
		if _rect_case(i).has_point(position_clic):
			_cliquer_case(i)
			return


func _cliquer_case(index: int) -> void:
	if not _actif or _cases[index]["etat"] != "attente":
		return
	if _cases[index]["type"] == "ok":
		_cases[index]["etat"] = "tamponnee"
		_cases[index]["restant"] = duree_tampon
		_validees += 1
		Assets.jouer_son("tampon")
		_maj_info()
		queue_redraw()
		if _validees >= objectif:
			_gagner()
	else:
		_cases[index]["etat"] = "erreur"
		_cases[index]["restant"] = 1.0
		_erreurs += 1
		Assets.jouer_son("erreur")
		_maj_info()
		queue_redraw()
		if _erreurs >= vies_max:
			_perdre()
		else:
			_retour_echec()


func _gagner() -> void:
	_actif = false
	set_process(false)
	_label_info.text = "Terminé"
	terminer(true, _validees)


func _perdre() -> void:
	_actif = false
	set_process(false)
	_label_info.text = "Terminé"
	terminer(false, _validees)


func _maj_info() -> void:
	var pourcent := 0
	if objectif > 0:
		pourcent = int(round(100.0 * _validees / objectif))
	var vies := maxi(0, vies_max - _erreurs)
	_label_info.text = "Tamponner les fiches     Validées : %d / %d (%d %%)     Vies : %d / %d     Temps : %d s" % [
		_validees, objectif, pourcent, vies, vies_max, int(ceil(_temps))
	]


func _rect_case(index: int) -> Rect2:
	var colonne := index % COLONNES
	var ligne := floori(float(index) / COLONNES)
	var pos := ORIGINE + Vector2(
		colonne * (TAILLE_CASE.x + ESPACE.x),
		ligne * (TAILLE_CASE.y + ESPACE.y)
	)
	return Rect2(pos, TAILLE_CASE)


func _retour_echec() -> void:
	_couleur_retour = Color(0.9, 0.1, 0.1, 0.25)
	queue_redraw()
	await get_tree().create_timer(0.15).timeout
	_couleur_retour = Color.TRANSPARENT
	queue_redraw()


func _draw() -> void:
	if not _demarre:
		return
	var police := Assets.police("texte")
	if _couleur_retour != Color.TRANSPARENT:
		draw_rect(Rect2(0, 0, 1280, 720), _couleur_retour)
	# Image facultative : un fichier dont le nom contient « fiche »
	var image_fiche := Assets.image("fiche")
	for i in _cases.size():
		_dessiner_case(police, i, image_fiche)
	draw_string(police, Vector2(0, 700),
			"Clique seulement sur les fiches OK (vertes). Évite les fausses fiches (rouges).",
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 22, Color("222E76"))


func _dessiner_case(police: Font, index: int, image_fiche: Texture2D) -> void:
	var c: Dictionary = _cases[index]
	var rect := _rect_case(index)
	var etat: String = c["etat"]

	if image_fiche != null and etat != "vide":
		draw_texture_rect(image_fiche, rect, false)
	else:
		match etat:
			"vide":
				draw_style_box(_style_vide, rect)
			"attente":
				draw_style_box(_style_ok if c["type"] == "ok" else _style_fausse, rect)
			"tamponnee":
				draw_style_box(_style_ok, rect)
			_:
				draw_style_box(_style_erreur, rect)

	var centre := rect.position + Vector2(rect.size.x * 0.5, 52)
	var texte_y := rect.position.y + 102
	match etat:
		"vide":
			draw_string(police, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + 10),
					"—", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 28, Color("B8B8B8"))
		"attente":
			if c["type"] == "ok":
				_dessiner_coche(centre, couleur_ok)
				draw_string(police, Vector2(rect.position.x, texte_y), "Fiche OK",
						HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, couleur_ok)
			else:
				_dessiner_croix(centre, couleur_fausse)
				draw_string(police, Vector2(rect.position.x, texte_y), "Fausse fiche",
						HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, couleur_fausse)
		"tamponnee":
			var milieu := rect.get_center()
			draw_arc(milieu, 44, 0.0, TAU, 32, couleur_tampon, 6.0)
			draw_string(police, Vector2(rect.position.x, milieu.y + 9), "VALIDÉ",
					HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, couleur_tampon)
		"erreur":
			_dessiner_croix(centre, couleur_fausse)
			draw_string(police, Vector2(rect.position.x, texte_y), "RATÉ",
					HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, couleur_fausse)


func _dessiner_coche(centre: Vector2, couleur: Color) -> void:
	var points := PackedVector2Array([
		centre + Vector2(-16, 0),
		centre + Vector2(-5, 11),
		centre + Vector2(17, -13)
	])
	draw_polyline(points, couleur, 5.0)


func _dessiner_croix(centre: Vector2, couleur: Color) -> void:
	draw_line(centre + Vector2(-13, -13), centre + Vector2(13, 13), couleur, 5.0)
	draw_line(centre + Vector2(13, -13), centre + Vector2(-13, 13), couleur, 5.0)
