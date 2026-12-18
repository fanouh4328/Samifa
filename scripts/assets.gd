extends Node
## Images et sons de l'équipe (autoload « Assets »).

const DOSSIER_IMAGES := "res://assets/images/"
const DOSSIER_SONS := "res://assets/sons/"
const EXTENSIONS_IMAGES := ["png", "jpg", "jpeg", "webp", "svg"]
const EXTENSIONS_SONS := ["ogg", "mp3", "wav"]
const ACCENTS := {
	"é": "e", "è": "e", "ê": "e", "ë": "e", "à": "a", "â": "a", "ä": "a",
	"î": "i", "ï": "i", "ô": "o", "ö": "o", "ù": "u", "û": "u", "ü": "u",
	"ç": "c", "œ": "oe",
}

## Fichiers fournis par l'équipe design dont le nom ne contient pas le mot-clé
## de l'événement : correspondance événement → extrait du nom du fichier.
const ALIAS_SONS := {
	"pas": "soft-snow-footsteps",
	"interaction": "uimvmt",
	"transition": "intro-01",
	"clic": "collected-item",
	"tampon": "collected-item",
	"erreur": "failure-01",
	"echec": "failure-01",
	"succes": "level-up-01",
	"esquive": "esquive",
}

## Le fichier « uimvmt » est un ensemble de plusieurs sons d'interface séparés
## par des silences : pour l'interaction, on ne joue que le premier.
const DUREE_MAX_SONS := {
	"interaction": 1.4,
}

## Polices fournies  : Fredoka pour les titres, Nunito Sans
## pour les textes.
const CHEMIN_POLICE_TITRE := "res://fonts/Fredoka-VariableFont_wdth,wght.ttf"
const CHEMIN_POLICE_TEXTE := "res://fonts/NunitoSans-VariableFont_YTLC,opsz,wdth,wght.ttf"

var _images: Dictionary = {}
var _sons: Dictionary = {}
var _musique: AudioStreamPlayer
var _musique_nom := ""
var _boucles: Dictionary = {}
var _police_titre: Font
var _police_texte: Font


func _ready() -> void:
	_police_texte = load(CHEMIN_POLICE_TEXTE) as Font
	_police_titre = load(CHEMIN_POLICE_TITRE) as Font
	if _police_texte != null:
		ThemeDB.fallback_font = _police_texte
	_musique = AudioStreamPlayer.new()
	_musique.volume_db = -6.0
	add_child(_musique)
	
## Arrête la musique actuellement en cours.
func arreter_musique() -> void:
	_musique.stop()
	_musique_nom = ""
	
	## Joue la musique d'introduction une seule fois.
func jouer_intro() -> void:
	_musique.stop()
	_musique_nom = "Commence"

	var flux := son("Commence")
	if flux == null:
		push_warning("Fichier Commence.mp3 introuvable.")
		return

	_musique.stream = flux
	_musique.play()


## Renvoie la police fournie  (« titre » ou « texte »).
func police(type := "texte") -> Font:
	if type == "titre":
		if _police_titre == null:
			_police_titre = load(CHEMIN_POLICE_TITRE) as Font
		if _police_titre != null:
			return _police_titre
	else:
		if _police_texte == null:
			_police_texte = load(CHEMIN_POLICE_TEXTE) as Font
		if _police_texte != null:
			return _police_texte
	return ThemeDB.fallback_font


## Renvoie l'image demandée, ou null si aucun fichier ne correspond.
func image(nom: String) -> Texture2D:
	if not _images.has(nom):
		var chemin := _trouver(DOSSIER_IMAGES, EXTENSIONS_IMAGES, nom)
		_images[nom] = _charger_image(chemin)
	return _images[nom]


## Renvoie le son demandé, ou null si aucun fichier ne correspond.
func son(nom: String) -> AudioStream:
	if not _sons.has(nom):
		var chemin := _trouver(DOSSIER_SONS, EXTENSIONS_SONS, nom)
		if chemin == "" and ALIAS_SONS.has(nom):
			chemin = _trouver(DOSSIER_SONS, EXTENSIONS_SONS, ALIAS_SONS[nom])
		_sons[nom] = _charger_son(chemin)
	return _sons[nom]


## Joue un son court (« pas », « tampon », « succes »...).
func jouer_son(nom: String, volume_db := 0.0) -> void:
	var flux := son(nom)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = volume_db
	add_child(lecteur)
	lecteur.finished.connect(lecteur.queue_free)
	lecteur.play()
	var duree_max: float = DUREE_MAX_SONS.get(nom, 0.0)
	if duree_max > 0.0:
		get_tree().create_timer(duree_max).timeout.connect(_arreter_lecteur.bind(lecteur))


func _arreter_lecteur(lecteur: AudioStreamPlayer) -> void:
	if is_instance_valid(lecteur):
		lecteur.stop()
		lecteur.queue_free()


## Joue un son en boucle tant que l'événement dure (par exemple les pas).
## Le même son n'est pas relancé s'il joue déjà.
func jouer_son_boucle(nom: String, volume_db := 0.0) -> void:
	if _boucles.has(nom) and is_instance_valid(_boucles[nom]):
		return
	var flux := son(nom)
	if flux == null:
		return
	if flux is AudioStreamWAV:
		flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
		flux.loop_begin = 0
		flux.loop_end = maxi(1, int(flux.get_length() * flux.mix_rate))
	elif flux is AudioStreamMP3:
		flux.loop = true
	elif flux is AudioStreamOggVorbis:
		flux.loop = true
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = volume_db
	add_child(lecteur)
	lecteur.play()
	_boucles[nom] = lecteur


## Arrête un son lancé avec jouer_son_boucle.
func arreter_son_boucle(nom: String) -> void:
	if not _boucles.has(nom):
		return
	var lecteur = _boucles[nom]
	_boucles.erase(nom)
	if is_instance_valid(lecteur):
		lecteur.stop()
		lecteur.queue_free()


## Lance la musique de fond d'un lieu (« musique_bureau », « musique_carte »...).
## La même musique n'est pas relancée.
func jouer_musique(lieu: String) -> void:
	var nom := "musique_" + lieu
	if nom == _musique_nom and _musique.playing:
		return
	_musique_nom = nom
	_musique.stop()
	var flux := son(nom)
	if flux == null:
		return
	if flux is AudioStreamOggVorbis:
		flux.loop = true
	elif flux is AudioStreamMP3:
		flux.loop = true
	_musique.stream = flux
	_musique.play()


## Cherche dans le dossier le premier fichier dont le nom contient « nom ».
func _trouver(dossier: String, extensions: Array, nom: String) -> String:
	var dir := DirAccess.open(dossier)
	if dir == null:
		return ""
	var recherche := _normaliser(nom)
	var fichiers := dir.get_files()
	fichiers.sort()
	for fichier in fichiers:
		var vrai_fichier := fichier.trim_suffix(".import")
		if vrai_fichier.get_extension().to_lower() in extensions \
				and _normaliser(vrai_fichier.get_basename()).contains(recherche):
			return dossier + vrai_fichier
	return ""


func _charger_image(chemin: String) -> Texture2D:
	if chemin == "":
		return null
	if ResourceLoader.exists(chemin):
		return load(chemin) as Texture2D
	# Fichier non encore importé par l'éditeur : lecture directe.
	var donnees := Image.load_from_file(ProjectSettings.globalize_path(chemin))
	if donnees == null:
		return null
	return ImageTexture.create_from_image(donnees)


func _charger_son(chemin: String) -> AudioStream:
	if chemin == "":
		return null
	if ResourceLoader.exists(chemin):
		return load(chemin) as AudioStream
	# Fichier non encore importé par l'éditeur : lecture directe.
	var absolu := ProjectSettings.globalize_path(chemin)
	match chemin.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(absolu)
		"mp3":
			var flux := AudioStreamMP3.new()
			flux.data = FileAccess.get_file_as_bytes(chemin)
			return flux
		"wav":
			return AudioStreamWAV.load_from_file(absolu)
	return null


## Enlève accents, majuscules, espaces et tirets : « Fond Bureau.png » → « fondbureaupng ».
func _normaliser(texte: String) -> String:
	var resultat := ""
	for caractere in texte.to_lower():
		if (caractere >= "a" and caractere <= "z") or (caractere >= "0" and caractere <= "9"):
			resultat += caractere
		elif ACCENTS.has(caractere):
			resultat += ACCENTS[caractere]
	return resultat
