
extends Minijeu
## Minijeu 3 : Esquive du pot d'adieu.
## Fitia traverse la cafétéria avec les flèches ou ZQSD.
## Réussite : atteindre la sortie à droite avec au moins une vie.
## Échec : perdre ses 3 vies ou temps écoulé.

const AIRE := Rect2(40, 70, 1200, 610)
const ZONE_SORTIE := Rect2(1160, 290, 80, 160)
const VITESSE := 260.0
const RAYON_JOUEUR := 16.0
const DEPART := Vector2(70, 375)

@export var duree := 12.0
@export var vies_max := 3
## Durée de l'invulnérabilité après un choc.
@export var invulnerabilite := 1.2

var _joueur := DEPART
var _facing := 1.0
var _vies := 3
var _temps := 0.0
var _invuln := 0.0
var _direction_precedente := Vector2.ZERO
var _temps_depuis_esquive := 0.0
var _obstacles: Array = []
var _actif := false
var _demarre := false
var _label_info: Label
var _bouton_commencer: Button


func _ready() -> void:
	print(Assets.son("dodge"))
	RenderingServer.set_default_clear_color(Color("FBEFD9"))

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


func _creer_obstacles() -> Array:
	return [
		{"x": 330.0, "y": 120.0, "rx": 23.0, "ry": 23.0, "vy": 170.0, "couleur": Color("E4572E"), "type": "collegue"},
		{"x": 330.0, "y": 560.0, "rx": 23.0, "ry": 23.0, "vy": -150.0, "couleur": Color("8E5BC0"), "type": "collegue"},
		{"x": 540.0, "y": 200.0, "rx": 50.0, "ry": 18.0, "vy": 190.0, "couleur": Color("B0B7C3"), "type": "plateau"},
		{"x": 540.0, "y": 620.0, "rx": 23.0, "ry": 23.0, "vy": -160.0, "couleur": Color("E4572E"), "type": "collegue"},
		{"x": 760.0, "y": 90.0, "rx": 26.0, "ry": 20.0, "vy": 210.0, "couleur": Color("E58FB0"), "type": "invitation"},
		{"x": 760.0, "y": 480.0, "rx": 26.0, "ry": 20.0, "vy": -180.0, "couleur": Color("E58FB0"), "type": "invitation"},
		{"x": 980.0, "y": 250.0, "rx": 50.0, "ry": 18.0, "vy": -200.0, "couleur": Color("B0B7C3"), "type": "plateau"},
		{"x": 980.0, "y": 600.0, "rx": 23.0, "ry": 23.0, "vy": 175.0, "couleur": Color("8E5BC0"), "type": "collegue"},
		{"x": 650.0, "y": 650.0, "rx": 26.0, "ry": 20.0, "vy": 160.0, "couleur": Color("E58FB0"), "type": "invitation"}
	]


func _process(delta: float) -> void:
	if not _actif:
		return

	_temps = maxf(0.0, _temps - delta)

	if _temps <= 0.0:
		_maj_info()
		_perdre()
		return

	_invuln = maxf(0.0, _invuln - delta)
	_temps_depuis_esquive += delta

	# Déplacement du joueur.
	var direction := Input.get_vector("gauche", "droite", "haut", "bas")
	if direction.x != 0.0:
		_facing = sign(direction.x)

	_joueur += direction * VITESSE * delta
	_joueur.x = clampf(_joueur.x, AIRE.position.x + RAYON_JOUEUR, AIRE.end.x - RAYON_JOUEUR)
	_joueur.y = clampf(_joueur.y, AIRE.position.y + RAYON_JOUEUR, AIRE.end.y - RAYON_JOUEUR)

	# Déplacement des obstacles.
	for obstacle in _obstacles:
		obstacle["y"] += obstacle["vy"] * delta

		if obstacle["y"] > AIRE.end.y + obstacle["ry"]:
			obstacle["y"] = AIRE.position.y - obstacle["ry"]
		elif obstacle["y"] < AIRE.position.y - obstacle["ry"]:
			obstacle["y"] = AIRE.end.y + obstacle["ry"]

	# Choc avec un obstacle.
	if _invuln <= 0.0 and _touche():
		_invuln = invulnerabilite
		_vies -= 1
		Assets.jouer_son("erreur")

		if _vies <= 0:
			_maj_info()
			_perdre()
			return

	# Sortie atteinte.
	if ZONE_SORTIE.has_point(_joueur):
		_gagner()
		return

	_maj_info()
	queue_redraw()


func _touche() -> bool:
	for obstacle in _obstacles:
		var rx: float = obstacle["rx"] + RAYON_JOUEUR
		var ry: float = obstacle["ry"] + RAYON_JOUEUR

		if absf(_joueur.x - obstacle["x"]) <= rx and absf(_joueur.y - obstacle["y"]) <= ry:
			return true

	return false


func _commencer() -> void:
	if _demarre:
		return

	_demarre = true
	_actif = true
	_temps = duree
	_vies = vies_max
	_invuln = 0.0
	_direction_precedente = Vector2.ZERO
	_temps_depuis_esquive = 0.0
	_facing = 1.0
	_joueur = DEPART
	_obstacles = _creer_obstacles()

	_bouton_commencer.hide()
	set_process(true)
	_maj_info()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _demarre and event.is_action_pressed("ui_accept"):
		_commencer()
		return

	if not _actif or not event.is_pressed() or event.is_echo():
		return

	var nouvelle_direction := Vector2.ZERO

	if event.is_action_pressed("gauche"):
		nouvelle_direction = Vector2.LEFT
	elif event.is_action_pressed("droite"):
		nouvelle_direction = Vector2.RIGHT
	elif event.is_action_pressed("haut"):
		nouvelle_direction = Vector2.UP
	elif event.is_action_pressed("bas"):
		nouvelle_direction = Vector2.DOWN

	if nouvelle_direction == Vector2.ZERO:
		return

	if _direction_precedente != Vector2.ZERO:
		if nouvelle_direction != _direction_precedente:
			if _temps_depuis_esquive >= 0.25:
				Assets.jouer_son("dodge", -8.0)
				_temps_depuis_esquive = 0.0

	_direction_precedente = nouvelle_direction


func _gagner() -> void:
	_actif = false
	set_process(false)
	_label_info.text = "Terminé"
	terminer(true, _vies)


func _perdre() -> void:
	_actif = false
	set_process(false)
	_label_info.text = "Terminé"
	terminer(false, _vies)


func _maj_info() -> void:
	_label_info.text = "Vies : %d / %d     Temps : %d s" % [
		_vies, vies_max, int(ceil(_temps))
	]


func _draw() -> void:
	if not _demarre:
		return

	var police := Assets.police("texte")

	# La salle.
	draw_rect(AIRE, Color("FFF8EC"))
	draw_rect(AIRE, Color("222E76"), false, 3)

	# La sortie.
	draw_rect(ZONE_SORTIE, Color("2E9E6B"))
	draw_string(
		police,
		Vector2(ZONE_SORTIE.position.x, ZONE_SORTIE.position.y + 88),
		"SORTIE",
		HORIZONTAL_ALIGNMENT_CENTER,
		ZONE_SORTIE.size.x,
		16,
		Color.WHITE
	)

	# Les obstacles.
	for obstacle in _obstacles:
		_dessiner_obstacle(obstacle)

	# Fitia.
	if _invuln <= 0.0 or int(_invuln / 0.1) % 2 == 0:
		var image_fitia := Assets.image("fitia")

		if image_fitia != null:
			if _facing < 0.0:
				draw_set_transform(_joueur, 0.0, Vector2(-1.0, 1.0))
				draw_texture_rect(
					image_fitia,
					Rect2(Vector2(-24, -24), Vector2(48, 48)),
					false
				)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0))
			else:
				draw_texture_rect(
					image_fitia,
					Rect2(_joueur - Vector2(24, 24), Vector2(48, 48)),
					false
				)
		else:
			draw_circle(_joueur, RAYON_JOUEUR, Color("76B729"))
			draw_arc(_joueur, RAYON_JOUEUR, 0.0, TAU, 24, Color("222E76"), 2.5)
			if _facing < 0.0:
				draw_circle(_joueur + Vector2(5, -3), 2.5, Color("222E76"))
				draw_circle(_joueur + Vector2(-5, -3), 2.5, Color("222E76"))
			else:
				draw_circle(_joueur + Vector2(-5, -3), 2.5, Color("222E76"))
				draw_circle(_joueur + Vector2(5, -3), 2.5, Color("222E76"))

	# Aide.
	draw_string(
		police,
		Vector2(0, 708),
		"Flèches ou ZQSD : rejoins la sortie à droite en évitant les obstacles.",
		HORIZONTAL_ALIGNMENT_CENTER,
		1280,
		20,
		Color("222E76")
	)


func _dessiner_obstacle(obstacle: Dictionary) -> void:
	var centre := Vector2(obstacle["x"], obstacle["y"])
	var rx: float = obstacle["rx"]
	var ry: float = obstacle["ry"]
	var couleur: Color = obstacle["couleur"]
	var boite := Rect2(
		centre - Vector2(rx, ry),
		Vector2(rx * 2.0, ry * 2.0)
	)

	# Image facultative.
	var image_obstacle := Assets.image(obstacle["type"])

	if image_obstacle != null:
		draw_texture_rect(image_obstacle, boite, false)
		return

	match obstacle["type"]:
		"collegue":
			draw_circle(centre, rx, couleur)
			draw_arc(centre, rx, 0.0, TAU, 24, Color("222E76"), 2.5)
			draw_circle(centre + Vector2(-7, -4), 2.5, Color("222E76"))
			draw_circle(centre + Vector2(7, -4), 2.5, Color("222E76"))

		"plateau":
			draw_rect(boite, couleur)
			draw_rect(boite, Color("222E76"), false, 2.5)
			draw_circle(centre + Vector2(-rx * 0.55, -ry - 2.0), 6.0, Color("F5B700"))
			draw_circle(centre + Vector2(rx * 0.55, -ry - 2.0), 6.0, Color("F5B700"))

		"invitation":
			draw_rect(boite, couleur)
			draw_rect(boite, Color("222E76"), false, 2.5)
			draw_line(centre - Vector2(rx, ry), centre, Color("222E76"), 2.0)
			draw_line(centre + Vector2(rx, -ry), centre, Color("222E76"), 2.0)
