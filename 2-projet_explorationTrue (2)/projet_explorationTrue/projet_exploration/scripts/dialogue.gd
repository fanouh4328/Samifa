
extends CanvasLayer
## Boîte de dialogue globale (autoload « Dialogue »).
##
## Usage :
##   await Dialogue.jouer("id_du_dialogue")
##   await Dialogue.dire("Nom", "Une réplique")
##
## Les répliques se modifient dans dialogues/dialogues.json.

signal dialogue_fini

const FICHIER := "res://dialogues/dialogues.json"

## Vrai pendant qu'un dialogue est affiché.
var actif := false

var _donnees: Dictionary = {}
var _lignes: Array = []
var _index := 0
var _effets: Dictionary = {}
var _nom_defaut := ""
var _panneau: PanelContainer
var _label_nom: Label
var _label_texte: Label
var _tween: Tween


func _ready() -> void:
	layer = 50
	_charger()
	_construire()
	_panneau.visible = false


func jouer(id: String) -> void:
	if not _donnees.has(id):
		push_warning("Dialogue introuvable : " + id)
		return

	var d: Dictionary = _donnees[id]
	await _jouer_donnees(
		str(d.get("nom", "")),
		d.get("lignes", []),
		d
	)


func dire(nom: String, texte: String) -> void:
	await _jouer_donnees(nom, [texte], {})


func _jouer_donnees(nom: String, lignes: Array, effets: Dictionary) -> void:
	if actif or lignes.is_empty():
		return

	actif = true
	_lignes = lignes
	_effets = effets
	_nom_defaut = nom
	_index = 0
	_panneau.visible = true

	_afficher_ligne()
	await dialogue_fini


func _afficher_ligne() -> void:
	var ligne = _lignes[_index]
	var nom_ligne := _nom_defaut
	var texte := ""

	# Nouvelle version : chaque réplique possède son propre nom.
	if ligne is Dictionary:
		nom_ligne = str(ligne.get("nom", _nom_defaut))
		texte = str(ligne.get("texte", ""))

	# Ancienne version : la réplique est une simple chaîne.
	else:
		texte = str(ligne)

	_label_nom.text = nom_ligne
	_label_nom.visible = nom_ligne != ""

	_label_texte.text = texte
	_label_texte.visible_ratio = 0.0

	if _tween:
		_tween.kill()

	_tween = create_tween()
	_tween.tween_property(
		_label_texte,
		"visible_ratio",
		1.0,
		maxf(0.2, texte.length() * 0.02)
	)


func _input(event: InputEvent) -> void:
	if not actif:
		return

	if event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()

		if _label_texte.visible_ratio < 1.0:
			if _tween:
				_tween.kill()
			_label_texte.visible_ratio = 1.0

		else:
			_index += 1

			if _index >= _lignes.size():
				_terminer()
			else:
				_afficher_ligne()


func _terminer() -> void:
	_panneau.visible = false
	actif = false

	# Effets facultatifs décrits dans le fichier JSON.
	if _effets.has("pose_drapeau"):
		GameState.poser_drapeau(str(_effets["pose_drapeau"]))

	if _effets.has("donne_objet"):
		GameState.ajouter_objet(str(_effets["donne_objet"]))

	if _effets.has("aller_scene"):
		Transition.aller_vers(str(_effets["aller_scene"]))

	dialogue_fini.emit()


func _charger() -> void:
	if not FileAccess.file_exists(FICHIER):
		push_warning("Fichier de dialogues introuvable : " + FICHIER)
		return

	var fichier := FileAccess.open(FICHIER, FileAccess.READ)
	var resultat = JSON.parse_string(fichier.get_as_text())

	if resultat is Dictionary:
		_donnees = resultat
	else:
		push_error(
			"dialogues.json est invalide : vérifiez les virgules et les guillemets."
		)


func _construire() -> void:
	_panneau = PanelContainer.new()

	var style := StyleBoxFlat.new()
	style.bg_color = Color("222E76")
	style.set_corner_radius_all(14)
	style.set_content_margin_all(18)

	_panneau.add_theme_stylebox_override("panel", style)
	add_child(_panneau)

	_panneau.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panneau.offset_left = 40
	_panneau.offset_right = -40
	_panneau.offset_top = -200
	_panneau.offset_bottom = -30
	_panneau.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	_panneau.add_child(boite)

	_label_nom = Label.new()
	_label_nom.add_theme_font_override("font", Assets.police("titre"))
	_label_nom.add_theme_font_size_override("font_size", 24)
	_label_nom.add_theme_color_override("font_color", Color("76B729"))
	boite.add_child(_label_nom)

	_label_texte = Label.new()
	_label_texte.add_theme_font_override("font", Assets.police("texte"))
	_label_texte.add_theme_font_size_override("font_size", 26)
	_label_texte.add_theme_color_override("font_color", Color.WHITE)
	_label_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_texte.custom_minimum_size = Vector2(1100, 70)
	boite.add_child(_label_texte)

	var aide := Label.new()
	aide.text = "Appuyez sur E, Espace ou Entrée"
	aide.add_theme_font_size_override("font_size", 16)
	aide.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boite.add_child(aide)
