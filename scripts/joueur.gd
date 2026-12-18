class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur (vue de dessus).
## Déplacement : flèches ou ZQSD. Interaction : E, Espace ou Entrée.
## Si une image dont le nom contient « fitia » existe, elle remplace le rond vert.

@export var vitesse := 240.0
@export var couleur := Color("76B729")
@export var hauteur_sprite := 120.0 # À aligner sur la hauteur visuelle du joueur

## Vrai pendant une étape spéciale (ex. recherche du tampon) : les touches
## d'interaction sont ignorées mais le déplacement reste possible.
var interactions_bloquees := false

## Sens horizontal actuel de Fitia (1 = droite, -1 = gauche).
var _facing := 1.0
## Référence au dossier porté (pour le retourner avec Fitia).
var _dossier: Node2D
## Référence au sprite Fitia (pour le retourner avec Fitia).
var _sprite: Sprite2D

## Volume des pas : le fichier fourni est très doux, il faut le renforcer.
const VOLUME_PAS := 28.0
const DossierPorte := preload("res://scripts/dossier_porte.gd")


func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)
	# Dossier visible dans les bras de Fitia pendant la mission pour Anjara.
	_dossier = DossierPorte.new()
	_dossier.position = Vector2(22, 10)
	_dossier.z_index = 2
	add_child(_dossier)
	_sprite = get_node_or_null("Dr_fitia") as Sprite2D


func _exit_tree() -> void:
	Assets.arreter_son_boucle("pas")


func _physics_process(_delta: float) -> void:
	if Dialogue.actif or Transition.occupe:
		velocity = Vector2.ZERO
	else:
		velocity = Input.get_vector("gauche", "droite", "haut", "bas") * vitesse
	move_and_slide()
	if velocity.x != 0.0:
		var nouveau_facing: float = sign(velocity.x)
		if nouveau_facing != _facing:
			_facing = nouveau_facing
			queue_redraw()
		if _dossier != null and is_instance_valid(_dossier):
			_dossier.position.x = 22.0 * _facing
			_dossier.scale.x = _facing
			_dossier.queue_redraw()
		if _sprite != null and is_instance_valid(_sprite):
			_sprite.scale.x = absf(_sprite.scale.x) * _facing
	if velocity.length() > 0.0:
		Assets.jouer_son_boucle("pas", VOLUME_PAS)
	else:
		Assets.arreter_son_boucle("pas")


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe or interactions_bloquees:
		return
	if event.is_action_pressed("interagir"):
		var zone: Area2D = $ZoneInteraction
		for cible in zone.get_overlapping_areas():
			if cible.has_method("interagir"):
				get_viewport().set_input_as_handled()
				cible.interagir()
				return


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)


func _draw() -> void:
	# Si le sprite Fitia existe, c'est lui qui s'affiche (et se retourne) :
	# on ne redessine pas l'image ici pour éviter le double affichage.
	if _sprite != null and is_instance_valid(_sprite):
		return
	var image_fitia := Assets.image("Dr.Fitia")
	if image_fitia != null:
		if _facing < 0.0:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(image_fitia, Rect2(-32, -32, 64, 64), false)
		if _facing < 0.0:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0))
		return
	draw_circle(Vector2.ZERO, 18, couleur)
	draw_arc(Vector2.ZERO, 18, 0, TAU, 32, Color("222E76"), 3.0)
	if _facing < 0.0:
		draw_circle(Vector2(6, -4), 3, Color("222E76"))
		draw_circle(Vector2(-6, -4), 3, Color("222E76"))
	else:
		draw_circle(Vector2(-6, -4), 3, Color("222E76"))
		draw_circle(Vector2(6, -4), 3, Color("222E76"))
