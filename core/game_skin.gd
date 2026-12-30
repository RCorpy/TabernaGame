class_name GameSkin
extends RefCounted
## La apariencia del juego: textos, nombres, colores e imágenes. Nunca precios ni reglas.
## Si falta algo usa un valor por defecto, para poder jugar con una skin a medias.

const FOLDER := "res://skins"
## Qué skin se usa. Cada juego exportado puede cambiarla con una etiqueta:
## en project.godot, «skin.spa="spa"», y la etiqueta «spa» en su exportación.
const SETTING := "game/skin"

const DEFAULT_COLORS: Dictionary[String, Color] = {
	"background": Color("303038"),
	"text": Color("f0f0f0"),
	"accent": Color("ffd966"),
}
const DEFAULT_TEXTS: Dictionary[String, String] = {
	"money": "{amount}",
	"product_line": "{product} · {station} · {price}",
}

var path: String
var name: String = ""
## id del idioma -> su nombre.
var languages: Dictionary = {}

var _data: Dictionary = {}
var _translation: Dictionary = {}


## La skin elegida en el proyecto.
static func current(language: String = "") -> GameSkin:
	var id: String = ProjectSettings.get_setting_with_override(SETTING)
	return from_folder(FOLDER.path_join(id), language)


static func from_folder(folder: String, language: String = "") -> GameSkin:
	var skin := GameSkin.new()
	skin.path = folder
	skin._data = JsonFile.read(folder.path_join("skin.json"))
	if not language.is_empty():
		skin._translation = JsonFile.read(folder.path_join("lang/%s.json" % language))
	skin.name = str(skin._translation.get("name", skin._data.get("name", "")))
	skin.languages = skin._section(skin._data, "languages")
	return skin


## Texto de la interfaz, con sus {huecos} rellenos.
func text(id: String, values: Dictionary = {}) -> String:
	return _find("texts", id, DEFAULT_TEXTS.get(id, id)).format(values)


## Cómo se llama en esta skin algo de las reglas: "product_1" -> "Jarra de cerveza".
func name_of(id: String) -> String:
	return _find("names", id, id)


## True si la skin le pone nombre. Lo usan las pruebas para avisar de lo que falta.
func has_name(id: String) -> bool:
	return _section(_data, "names").has(id)


func color(id: String) -> Color:
	var fallback: Color = DEFAULT_COLORS.get(id, Color.MAGENTA)
	return Color.from_string(str(_section(_data, "colors").get(id, "")), fallback)


## La imagen images/<id>.png, o null si la skin no la trae.
func image(id: String) -> Texture2D:
	var file := path.path_join("images/%s.png" % id)
	return load(file) if ResourceLoader.exists(file) else null


func _find(section: String, id: String, fallback: String) -> String:
	var original: Variant = _section(_data, section).get(id, fallback)
	return str(_section(_translation, section).get(id, original))


func _section(data: Dictionary, id: String) -> Dictionary:
	var section: Variant = data.get(id, {})
	return section if section is Dictionary else {}
