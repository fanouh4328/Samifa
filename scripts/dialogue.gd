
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
const FICHIER_MG := "res://dialogues/dialogues_mg.json"

## Vrai pendant qu'un dialogue est affiché.
var actif := false

var _donnees: Dictionary = {}
var _donnees_mg: Dictionary = {}
var _lignes: Array = []
var _traductions: Array = []
var _index := 0
var _effets: Dictionary = {}
var _nom_defaut := ""
var _panneau: PanelContainer
var _label_nom: Label
var _label_texte: Label
var _label_trad: Label
var _tween: Tween
var _panneau_choix: PanelContainer
var _boite_choix: VBoxContainer
var _choix_actif := false
var _choix_options: Array = []
var _choix_index := 0
var _choix_boutons: Array = []
var _choix_mg: Array = []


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
	var effets: Dictionary = d.duplicate()
	effets.erase("choix")
	var traductions: Array = []
	if _donnees_mg.has(id) and _donnees_mg[id] is Dictionary:
		traductions = _donnees_mg[id].get("lignes", [])
	await _jouer_donnees(
		str(d.get("nom", "")),
		d.get("lignes", []),
		effets,
		traductions
	)
	if not d.has("choix"):
		return
	# Dialogue à choix : chaque option peut avoir des répliques ("reponse")
	# et des effets (pose_drapeau, donne_objet, aller_scene). "relancer"
	# repose la question après la réponse (ex. le joueur refuse).
	var options: Array = d.get("choix", [])
	var options_mg: Array = []
	if _donnees_mg.has(id) and _donnees_mg[id] is Dictionary:
		options_mg = _donnees_mg[id].get("choix", [])
	while not options.is_empty():
		var option: Dictionary = await _choisir(options, options_mg)
		var index_option := options.find(option)
		var reponse: Array = option.get("reponse", [])
		var reponse_mg: Array = []
		if index_option >= 0 and index_option < options_mg.size() \
				and options_mg[index_option] is Dictionary:
			reponse_mg = options_mg[index_option].get("reponse", [])
		if not reponse.is_empty():
			await _jouer_donnees(
				str(option.get("nom", d.get("nom", ""))),
				reponse,
				{},
				reponse_mg
			)
		if option.has("pose_drapeau"):
			GameState.poser_drapeau(str(option["pose_drapeau"]))
		if option.has("donne_objet"):
			GameState.ajouter_objet(str(option["donne_objet"]))
		if option.has("aller_scene"):
			Transition.aller_vers(str(option["aller_scene"]))
		if not option.get("relancer", false):
			break


func dire(nom: String, texte: String) -> void:
	await _jouer_donnees(nom, [texte], {})


func _jouer_donnees(nom: String, lignes: Array, effets: Dictionary, traductions: Array = []) -> void:
	if actif or lignes.is_empty():
		return

	actif = true
	_lignes = lignes
	_traductions = traductions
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

	# Traduction malgache de la réplique (facultative), sous le texte français.
	var trad := ""
	if _index < _traductions.size():
		var ligne_mg = _traductions[_index]
		if ligne_mg is Dictionary:
			trad = str(ligne_mg.get("texte", ""))
		else:
			trad = str(ligne_mg)

	_label_trad.text = trad
	_label_trad.visible = trad != ""
	_label_trad.visible_ratio = 0.0

	if _tween:
		_tween.kill()

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(
		_label_texte,
		"visible_ratio",
		1.0,
		maxf(0.2, texte.length() * 0.02)
	)
	if trad != "":
		_tween.tween_property(
			_label_trad,
			"visible_ratio",
			1.0,
			maxf(0.2, trad.length() * 0.02)
		)


func _input(event: InputEvent) -> void:
	if not actif:
		return

	if _choix_actif:
		if event is InputEventKey and event.pressed and not event.echo:
			var code: int = event.physical_keycode
			if code >= KEY_1 and code <= KEY_9:
				var index := code - KEY_1
				get_viewport().set_input_as_handled()
				if index < _choix_options.size():
					_choisir_index(index)
				return
		if event.is_action_pressed("haut"):
			get_viewport().set_input_as_handled()
			_deplacer_choix(-1)
		elif event.is_action_pressed("bas"):
			get_viewport().set_input_as_handled()
			_deplacer_choix(1)
		elif event.is_action_pressed("interagir"):
			get_viewport().set_input_as_handled()
			_choisir_index(_choix_index)
		return

	if event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()

		if _label_texte.visible_ratio < 1.0 or _label_trad.visible_ratio < 1.0:
			if _tween:
				_tween.kill()
			_label_texte.visible_ratio = 1.0
			_label_trad.visible_ratio = 1.0

		else:
			_index += 1

			if _index >= _lignes.size():
				_terminer()
			else:
				_afficher_ligne()


## Affiche les options et attend le choix du joueur (touches 1/2, flèches
## haut/bas puis E, ou clic de souris). Renvoie l'option choisie.
func _choisir(options: Array, options_mg: Array = []) -> Dictionary:
	_choix_options = options
	_choix_mg = options_mg
	_choix_index = 0
	_choix_actif = true
	actif = true
	for bouton in _choix_boutons:
		bouton.queue_free()
	_choix_boutons.clear()
	for i in options.size():
		var bouton := Button.new()
		bouton.flat = true
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var hauteur := 38
		if i < options_mg.size() and options_mg[i] is Dictionary \
				and str(options_mg[i].get("texte", "")) != "":
			hauteur = 66
		bouton.custom_minimum_size = Vector2(0, hauteur)
		bouton.add_theme_font_override("font", Assets.police("texte"))
		bouton.add_theme_font_size_override("font_size", 24)
		bouton.add_theme_color_override("font_hover_color", Color("222E76"))
		bouton.pressed.connect(_choisir_index.bind(i))
		_boite_choix.add_child(bouton)
		_choix_boutons.append(bouton)
	_maj_choix()
	_panneau_choix.show()
	while _choix_actif:
		await get_tree().process_frame
	_panneau_choix.hide()
	for bouton in _choix_boutons:
		bouton.queue_free()
	_choix_boutons.clear()
	actif = false
	return _choix_options[_choix_index]


func _choisir_index(index: int) -> void:
	if not _choix_actif or index < 0 or index >= _choix_options.size():
		return
	_choix_index = index
	_choix_actif = false


func _deplacer_choix(delta: int) -> void:
	if not _choix_actif or _choix_options.is_empty():
		return
	_choix_index = wrapi(_choix_index + delta, 0, _choix_options.size())
	_maj_choix()


func _maj_choix() -> void:
	for i in _choix_boutons.size():
		var bouton: Button = _choix_boutons[i]
		var option: Dictionary = _choix_options[i]
		var selectionne := i == _choix_index
		bouton.text = ("▶ " if selectionne else "   ") \
				+ "%d. %s" % [i + 1, str(option.get("texte", ""))]
		if i < _choix_mg.size() and _choix_mg[i] is Dictionary:
			var texte_mg := str(_choix_mg[i].get("texte", ""))
			if texte_mg != "":
				bouton.text += "\n     " + texte_mg
		bouton.add_theme_color_override(
			"font_color", Color("222E76") if selectionne else Color("6E6E7A")
		)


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

	if FileAccess.file_exists(FICHIER_MG):
		var fichier_mg := FileAccess.open(FICHIER_MG, FileAccess.READ)
		var resultat_mg = JSON.parse_string(fichier_mg.get_as_text())
		if resultat_mg is Dictionary:
			_donnees_mg = resultat_mg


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
	_panneau.offset_top = -270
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
	_label_texte.custom_minimum_size = Vector2(1100, 35)
	boite.add_child(_label_texte)

	_label_trad = Label.new()
	_label_trad.add_theme_font_override("font", Assets.police("texte"))
	_label_trad.add_theme_font_size_override("font_size", 20)
	_label_trad.add_theme_color_override("font_color", Color("D9E2FF"))
	_label_trad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_trad.custom_minimum_size = Vector2(1100, 0)
	boite.add_child(_label_trad)

	var aide := Label.new()
	aide.text = "Appuyez sur E, Espace ou Entrée"
	aide.add_theme_font_size_override("font_size", 16)
	aide.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boite.add_child(aide)

	# Panneau des réponses à choix, juste au-dessus de la boîte de dialogue.
	_panneau_choix = PanelContainer.new()
	var style_choix := StyleBoxFlat.new()
	style_choix.bg_color = Color("FFFDF6")
	style_choix.border_color = Color("F5B700")
	style_choix.set_border_width_all(4)
	style_choix.set_corner_radius_all(14)
	style_choix.set_content_margin_all(16)
	_panneau_choix.add_theme_stylebox_override("panel", style_choix)
	add_child(_panneau_choix)
	_panneau_choix.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panneau_choix.offset_left = 40
	_panneau_choix.offset_right = -40
	_panneau_choix.offset_top = -430
	_panneau_choix.offset_bottom = -212
	_panneau_choix.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var boite_choix := VBoxContainer.new()
	boite_choix.add_theme_constant_override("separation", 6)
	_panneau_choix.add_child(boite_choix)

	var titre_choix := Label.new()
	titre_choix.text = "Choisis une réponse : 1 / 2 (ou flèches puis E)"
	titre_choix.add_theme_font_override("font", Assets.police("texte"))
	titre_choix.add_theme_font_size_override("font_size", 16)
	titre_choix.add_theme_color_override("font_color", Color("6E6E7A"))
	boite_choix.add_child(titre_choix)

	_boite_choix = VBoxContainer.new()
	_boite_choix.add_theme_constant_override("separation", 4)
	boite_choix.add_child(_boite_choix)

	_panneau_choix.visible = false
