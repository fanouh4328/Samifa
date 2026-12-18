extends Node
## Images et sons de l'équipe design (autoload « Assets »).
##
## Déposer les fichiers dans res://assets/images/ (png, jpg, jpeg, webp, svg)
## et res://assets/sons/ (ogg, mp3, wav). Un fichier est reconnu quand son nom
## contient le nom demandé par le code, sans tenir compte des majuscules, des
## accents, des espaces ni des tirets : « Fond Bureau.png » ou « fond_bureau.png »
## pour le fond du Bureau, « Fitia face.png » pour Fitia, « son tampon.wav » pour
## le tampon. S'il n'y a pas de fichier correspondant, le jeu garde son dessin
## et reste silencieux.

const DOSSIER_IMAGES := "res://assets/images/"
const DOSSIER_SONS := "res://assets/sons/"
const EXTENSIONS_IMAGES := ["png", "jpg", "jpeg", "webp", "svg"]
const EXTENSIONS_SONS := ["ogg", "mp3", "wav"]
const ACCENTS := {
	"é": "e", "è": "e", "ê": "e", "ë": "e", "à": "a", "â": "a", "ä": "a",
	"î": "i", "ï": "i", "ô": "o", "ö": "o", "ù": "u", "û": "u", "ü": "u",
	"ç": "c", "œ": "oe",
}

var _images: Dictionary = {}
var _sons: Dictionary = {}
var _musique: AudioStreamPlayer
var _musique_nom := ""


func _ready() -> void:
	_musique = AudioStreamPlayer.new()
	_musique.volume_db = -6.0
	add_child(_musique)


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
		if fichier.get_extension().to_lower() in extensions \
				and _normaliser(fichier.get_basename()).contains(recherche):
			return dossier + fichier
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
