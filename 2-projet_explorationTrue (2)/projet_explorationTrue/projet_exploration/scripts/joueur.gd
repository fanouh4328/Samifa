class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur (vue de dessus).
## Déplacement : flèches ou ZQSD. Interaction : E, Espace ou Entrée.
## Si une image dont le nom contient « fitia » existe, elle remplace le rond vert.

@export var vitesse := 240.0
@export var couleur := Color("76B729")

## Volume des pas : le fichier fourni est très doux, il faut le renforcer.
const VOLUME_PAS := 28.0


func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)


func _exit_tree() -> void:
	Assets.arreter_son_boucle("pas")


func _physics_process(_delta: float) -> void:
	if Dialogue.actif or Transition.occupe:
		velocity = Vector2.ZERO
	else:
		velocity = Input.get_vector("gauche", "droite", "haut", "bas") * vitesse
	move_and_slide()
	if velocity.length() > 0.0:
		Assets.jouer_son_boucle("pas", VOLUME_PAS)
	else:
		Assets.arreter_son_boucle("pas")


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe:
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
	var image_fitia := Assets.image("fitia")
	if image_fitia != null:
		draw_texture_rect(image_fitia, Rect2(-32, -32, 64, 64), false)
		return
	draw_circle(Vector2.ZERO, 18, couleur)
	draw_arc(Vector2.ZERO, 18, 0, TAU, 32, Color("222E76"), 3.0)
	draw_circle(Vector2(-6, -4), 3, Color("222E76"))
	draw_circle(Vector2(6, -4), 3, Color("222E76"))
