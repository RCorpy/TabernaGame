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
	"good": Color("8df0a0"),
	"danger": Color("ff6050"),
	"panel": Color("202028"),
	"ground": Color("50604a"),
	"plot": Color("5e7056"),
	"street": Color("77706a"),
	"stain": Color("6b5236"),
	"board": Color("806040"),
	"paper": Color("f0f0f0"),
	"sky_day": Color("7ec3ee"),
	"sky_evening": Color("f08a4b"),
	"sky_night": Color("232a55"),
	"sun": Color("ffdf6b"),
	"moon": Color("f4f0d8"),
}
const DEFAULT_TEXTS: Dictionary[String, String] = {
	"money": "{amount}",
	"hud_money": "{money}",
	"price": "{amount}",
	"closing": "!",
	"build_seats": "!",
	"start_info": "",
	"start": ">",
	"summary_title": "{day}",
	"summary_page": "{day} | {level}",
	"day_earned": "+",
	"day_tips": "++",
	"day_wages": "-",
	"day_served": "O",
	"day_lost": "X",
	"day_away": "x",
	"day_speed": "1",
	"day_quality": "2",
	"day_ambience": "3",
	"day_grade": "=",
	"day_reputation": "*",
	"percent": "{value} %",
	"change": "{before} > {after}",
	"to_board": "#",
	"to_unlock": "!",
	"to_move": ">",
	"to_ending": ">",
	"close_door": "X",
	"close_door_info": "",
	"day_cut": "",
	"pause": "=",
	"speed": "x{speed}",
	"pause_go": ">",
	"settings": "=",
	"credits": "*",
	"licenses": "§",
	"credits_game": "",
	"credits_models": "",
	"credits_music": "",
	"credits_sounds": "",
	"credits_fonts": "",
	"credits_engine": "",
	"play": ">",
	"to_menu": "<<",
	"to_menu_sure": "<<!",
	"back": "<",
	"music": "",
	"effects": "",
	"unlock_station_2_title": "!",
	"unlock_station_2": "",
	"unlock_staff_title": "!",
	"unlock_staff": "",
	"unlock_publicity_title": "!",
	"unlock_publicity": "",
	"unlock_station_3_title": "!",
	"unlock_station_3": "",
	"unlock_pantry_title": "!",
	"unlock_pantry": "",
	"pantry": "=",
	"pantry_title": "= {gold}",
	"pantry_used": "-{count}",
	"pantry_fill": "+ {cost}",
	"pantry_fill_some": "+ {cost}",
	"pantry_full": "OK",
	"pantry_info": "",
	"sold_out": "0",
	"gift_title": "+",
	"gift": "",
	"gift_staff": "",
	"level_up_workers": "",
	"move_title": "!",
	"move_letter": "",
	"move_terms": "",
	"move_accept": "",
	"move_sure": "",
	"move_waiting": "",
	"move_done_title": "!",
	"move_done": "",
	"unlock_station_4_title": "!",
	"unlock_station_4": "",
	"unlock_station_5_title": "!",
	"unlock_station_5": "",
	"unlock_station_6_title": "!",
	"unlock_station_6": "",
	"final_progress": "{streak}/{days} ({reputation})",
	"final_ready": "!",
	"final_letter": "",
	"final_rule": "-{fame}",
	"final_reward": "+{fame}",
	"final_delivered": "{name}",
	"final_complete": "",
	"final_done_title": "!",
	"final_done": "",
	"story_skip": ">",
	"ending_end": "!",
	"ending_thanks": "",
	"ending_go": ">",
	"unlock_guests_title": "!",
	"unlock_guests": "",
	"crowd_more": "+{percent} %",
	"crowd_less": "-{percent} %",
	"guest_1_info": "",
	"guest_1_good": "",
	"guest_1_fair": "",
	"guest_1_bad": "",
	"guest_2_info": "",
	"guest_2_good": "",
	"guest_2_bad": "",
	"guest_3_info": "",
	"guest_3_good": "",
	"guest_3_poor": "",
	"guest_3_bad": "",
	"guest_4_info": "",
	"guest_4_good": "",
	"guest_4_bad": "",
	"guest_5_info": "",
	"guest_5_good": "",
	"guest_5_bad": "",
	"build_storage": "+{count}",
	"unlock_team_title": "!",
	"unlock_team": "",
	"unlock_request_title": "!",
	"unlock_request": "",
	"request_goods": "{count} x {product}",
	"request_reward": "+{money} +{fame}",
	"request_risk": "-{fame}",
	"request_accept": "OK",
	"request_accepted": "OK",
	"request_taken": "OK",
	"day_missing": "{product}: -{count}",
	"day_no_seat": "0: -{count}",
	"hint_speed": "",
	"hint_quality": "",
	"hint_ambience": "",
	"publicity_seats": "{count}",
	"slot_delete_sure": "X?",
	"slots": "=",
	"slot": "{slot}: {level} · {day}",
	"slot_empty": "{slot}: -",
	"request_done": "{name}: +{money}",
	"request_missed": "{name}: {made}/{count}",
	"fame_level": "{level}",
	"fame_goal": "{fame}/{goal}",
	"fame": "{fame}",
	"level_reputation": "{next}: {reputation}",
	"level_progress": "{next}: {streak}/{days} ({reputation})",
	"sell_price": "+{amount}",
	"build_sell_sure": "{name}?",
	"build_undo": "<",
	"sell_sure": "+{amount}?",
	"level_up": "{level}!",
	"level_up_info": "",
	"level_top": "",
	"build": "+",
	"build_needs_level": "{level}",
	"resume": "+",
	"publicity": "!",
	"publicity_expected": "{count}",
	"publicity_option": "+{count}: {cost}",
	"publicity_done": "OK",
	"staff": "@",
	"staff_count": "{count}/{max}",
	"staff_title": "{count}/{max} | {gold}",
	"staff_candidates": "+",
	"staff_info": "",
	"staff_uncovered": "{jobs}: 0",
	"staff_empty": "",
	"staff_full": "",
	"staff_wage": "-{amount}",
	"staff_manager": "*",
	"player_color": "*",
	"build_info": "",
	"build_no_room": "X",
	"build_blocked": "X",
	"build_queue": "X",
	"build_area": "+",
	"build_bigger": "+",
	"build_improves": "{name}: {job} +{amount} %",
	"build_quality": "{job} +{amount} %",
	"build_stations": "",
	"build_furniture": "",
	"build_land": "",
	"build_upgrades": "",
	"section_stations": "1",
	"section_furniture": "2",
	"section_land": "3",
	"section_upgrades": "4",
	"build_full": "X",
	"upgrade_level": "{level}",
	"upgrade_servings": "#",
	"upgrade_quality": "%",
	"upgrade_price": "$",
	"upgrade_count": "{name} ×{count}",
	"build_max": "OK",
	"gain": "+{price}",
	"gain_tip": "+{price} +{tip}",
}

var path: String
var name: String = ""
## id del idioma -> su nombre.
var languages: Dictionary = {}

var _data: Dictionary = {}
var _translation: Dictionary = {}
## Las texturas del jugador ya teñidas, por color.
var _dyed: Dictionary[String, Texture2D] = {}


## La skin elegida en el proyecto.
static func current(language: String = "") -> GameSkin:
	var id: String = ProjectSettings.get_setting_with_override(SETTING)
	return from_folder(FOLDER.path_join(id), language)


static func from_folder(folder: String, language: String = "") -> GameSkin:
	var skin := GameSkin.new()
	skin.path = folder
	skin._data = JsonFile.read(folder.path_join("skin.json"))
	skin.set_language(language)
	skin.languages = skin._section(skin._data, "languages")
	return skin


## Cambia los textos a otro idioma. Si no lo tiene, quedan en el de la skin.
func set_language(language: String) -> void:
	_translation = {} if language.is_empty() else JsonFile.read(path.path_join("lang/%s.json" % language))
	name = str(_translation.get("name", _data.get("name", "")))


## Texto de la interfaz, con sus {huecos} rellenos.
func text(id: String, values: Dictionary = {}) -> String:
	return _find("texts", id, DEFAULT_TEXTS.get(id, id)).format(values)


## Quién ha hecho lo que trae la skin: [{"title": id de un texto, "lines": [...]}].
func credits() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var list: Variant = _data.get("credits", [])
	if list is Array:
		for section: Variant in list:
			if section is Dictionary and section.get("lines") is Array:
				result.append(section)
	return result


## Las licencias que hay que enseñar enteras: de qué es cada una, en "title", y su archivo, en "file".
func licenses() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var list: Variant = _data.get("licenses", [])
	if list is Array:
		for entry: Variant in list:
			if entry is Dictionary and entry.has("file"):
				result.append({"title": str(entry.get("title", "")), "file": path.path_join(str(entry["file"]))})
	return result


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
	for type: String in ["svg", "png"]:
		var file := path.path_join("images/%s.%s" % [id, type])
		if ResourceLoader.exists(file):
			return load(file)
	return null


## La letra de los títulos y los botones: "title_font", en la skin. Lo que le falte a una lo pone la siguiente y, al final, la de siempre.
## Cada una: {"file", "weight" (lo gruesa, si es de las que se pueden cambiar)}.
func title_font() -> Font:
	var fonts: Array[Font] = []
	for data: Dictionary in _data.get("title_font", []):
		var file := path.path_join(str(data["file"]))
		if not ResourceLoader.exists(file):
			continue
		var font := FontVariation.new()
		font.base_font = load(file)
		if data.has("weight"):
			font.variation_opentype = {_tag("wght"): int(data["weight"])}
		fonts.append(font)
	fonts.append(ThemeDB.fallback_font)
	if fonts.size() == 1:
		return fonts[0]
	var first: FontVariation = fonts.pop_front()
	first.fallbacks = fonts
	# Números todos igual de altos, si los trae.
	first.opentype_features = {_tag("lnum"): 1}
	return first


func _tag(id: String) -> int:
	return TextServerManager.get_primary_interface().name_to_tag(id)


## Las piezas 3D de algo: "station_1", "wall"... Vacío si la skin no lo trae.
## Cada una: {"scene", "position", "turn" y "tilt" (grados: girar en el suelo y tumbar), "scale", "node_turns" (gira una pieza de dentro, como una puerta)}.
func model(id: String) -> Array[Dictionary]:
	return _parts(_section(_data, "models").get(id, []))


## Uno de los modelos entre los que se alterna algo que se repite, como las paredes: los de "variants", en orden. Si no los hay, el de siempre.
func variant(id: String, number: int) -> String:
	var options: Variant = _section(_data, "variants").get(id)
	return str(options[posmod(number, options.size())]) if options is Array and not options.is_empty() else id


## Lo que se reparte por fuera del local. Ver world/scenery.gd.
func scenery() -> Array:
	var groups: Variant = _data.get("scenery")
	return groups if groups is Array else []


## Adornos. No estorban ni cambian el juego. Los que llevan "site" solo están en ese local. Los de fuera ("outside") se quitan si el local
## llega hasta ellos, y los colgados ("wall": [x, y], hacia su pared) si la pared desaparece.
func decor() -> Array[Dictionary]:
	return _parts(_data.get("decor", []))


## Personajes y animaciones. Ver world/character_view.gd.
func characters() -> Dictionary:
	return _section(_data, "characters")


## La portada del menú inicial. Ver world/menu_stage.gd.
func menu() -> Dictionary:
	return _section(_data, "menu")


func menu_parts() -> Array[Dictionary]:
	return _parts(menu().get("pieces", []))


## Un cliente cualquiera, o un noble si la skin los trae.
func customer_file(variant: int, is_noble := false) -> String:
	var noble := _choose("nobles", variant) if is_noble else ""
	return _choose("customers", variant) if noble.is_empty() else noble


## Las escenas de "intro", "move" o "ending". Vacío si la skin no las trae. Ver world/story_stage.gd.
func story(id: String) -> Dictionary:
	return _section(_data, id)


func story_parts(id: String) -> Array[Dictionary]:
	return _parts(story(id).get("pieces", []))


## Lo que solo sale en algunas escenas, por grupos: "food", "throne"...
func story_set(id: String, group: String) -> Array[Dictionary]:
	return _parts(_section(story(id), "sets").get(group, []))


## El jugador. Puede vestir distinto en cada local: "player_2" es el del segundo.
func player_file(site: int) -> String:
	return str(characters().get("player_%d" % site, characters().get("player", "")))


## Los colores que puede elegir el jugador, en orden. El primero es el que ya trae su modelo.
func player_colors() -> Array[String]:
	var result: Array[String] = []
	result.assign(_section(characters(), "player_colors").keys())
	return result


## El color elegido, o el primero si no ha elegido o la skin ya no lo trae.
func player_color(id: String) -> String:
	var colors := player_colors()
	return id if colors.has(id) else "" if colors.is_empty() else colors[0]


## La textura del jugador con su ropa de ese color. Es una paleta de casillas, cada una de un tono, de claro a oscuro:
## "player_dye" dice cuáles son las de la ropa y cuánto se oscurece cada una.
func player_texture(original: Texture2D, id: String) -> Texture2D:
	var color := player_color(id)
	if original == null or color.is_empty() or color == player_colors()[0]:
		return original
	if _dyed.has(color):
		return _dyed[color]
	var tones: Array = _section(characters(), "player_colors")[color]
	var dye := _section(characters(), "player_dye")
	var cells := _section(dye, "cells")
	var columns := int(dye.get("columns", 1))
	var image: Image = original.get_image().duplicate()
	image.decompress()
	var side := Vector2i(image.get_width() / columns, image.get_height() / int(dye.get("rows", 1)))
	for cell: String in cells:
		var light := Color(str(tones[0])).darkened(float(cells[cell]))
		var dark := Color(str(tones[1])).darkened(float(cells[cell]))
		var corner := Vector2i(int(cell) % columns, int(cell) / columns) * side
		for line in side.y:
			image.fill_rect(Rect2i(corner.x, corner.y + line, side.x, 1), light.lerp(dark, float(line) / (side.y - 1)))
	_dyed[color] = ImageTexture.create_from_image(image)
	return _dyed[color]


## El personaje y el nombre propio de un empleado, según su número.
func worker_file(variant: int) -> String:
	return _choose("workers", variant)


## El aspecto de un cliente especial: su personaje y el color que lo tiñe. Si la skin no lo dice, como un cliente.
func guest_file(id: String) -> String:
	return str(_section(_section(characters(), "guests"), id).get("file", _choose("customers", 0)))


## Transparente si no lo tiñe.
func guest_tint(id: String) -> Color:
	return Color.from_string(str(_section(_section(characters(), "guests"), id).get("tint", "")), Color.TRANSPARENT)


## Cómo lleva lo suyo un cliente especial: uno de "grips".
func guest_grip(id: String) -> String:
	return str(_section(_section(characters(), "guests"), id).get("grip", "hand"))


## Cómo se lleva algo: {"animation": la postura, "bones": los que se quedan en ella, "bone": a qué va pegado, "position", "scale", "model": lo que va debajo, como una bandeja}.
func grip(id: String) -> Dictionary:
	return _section(_section(characters(), "grips"), id)


## Cómo se toma un producto: {"animation", "hold": lo que tiene en la mano, o nada}. Si "hold" es el producto, ya no está en la mesa.
func consuming(product: String) -> Dictionary:
	var data := _section(_section(characters(), "consuming"), product)
	return {"animation": str(data.get("animation", "sit")), "hold": str(data.get("hold", ""))}


## Quien anuncia el local. Si la skin no lo dice, el primer cliente.
func crier_file() -> String:
	return str(characters().get("crier", _choose("customers", 0)))


## El modelo del letrero para abrir el local: el primer producto, si la skin no dice otro.
func sign_model() -> String:
	return str(_data.get("sign", "product_1"))


func worker_name(variant: int) -> String:
	return _choose("worker_names", variant)


func _choose(list: String, variant: int) -> String:
	var options: Variant = characters().get(list)
	return str(options[variant % options.size()]) if options is Array and not options.is_empty() else ""


## Un efecto: uno de sus archivos al azar, y cada vez con un tono algo distinto. null si la skin no lo trae.
## Con "loop" es un solo archivo que se repite.
func sound(id: String) -> AudioStream:
	var data := _section(_section(_data, "sounds"), id)
	var files := _streams(data.get("files", []))
	if files.is_empty():
		return null
	if data.get("loop", false):
		if files[0] is AudioStreamWAV:
			files[0].loop_mode = AudioStreamWAV.LOOP_FORWARD
			files[0].loop_end = roundi(files[0].get_length() * files[0].mix_rate)
		elif files[0] is AudioStreamOggVorbis:
			files[0].loop = true
		return files[0]
	var result := AudioStreamRandomizer.new()
	result.random_pitch = float(data.get("pitch", 1.0))
	for file in files:
		result.add_stream(-1, file)
	return result


## En decibelios: 0 es tal como está grabado.
func sound_volume(id: String) -> float:
	return float(_section(_section(_data, "sounds"), id).get("volume", 0.0))


## Cuántos segundos pasan, como poco, hasta que se puede repetir.
func sound_gap(id: String) -> float:
	return float(_section(_section(_data, "sounds"), id).get("gap", 0.07))


## Las músicas de una pantalla. Si hay varias, se turnan.
func music(id: String) -> Array[AudioStream]:
	return _streams(_section(_data, "music").get(id, []))


## Archivos de la carpeta sounds/.
func _streams(list: Variant) -> Array[AudioStream]:
	var result: Array[AudioStream] = []
	for file: Variant in list if list is Array else []:
		var full := path.path_join("sounds").path_join(str(file))
		var found: AudioStream = load(full) as AudioStream if ResourceLoader.exists(full) else null
		if found == null:
			push_warning("%s: falta el sonido %s" % [path, file])
		else:
			result.append(found)
	return result


## Un archivo de la carpeta models/, o null si no está.
func scene(file: String) -> PackedScene:
	var full := path.path_join("models").path_join(file)
	return load(full) as PackedScene if ResourceLoader.exists(full) else null


func _parts(list: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for part: Variant in list if list is Array else []:
		var found: PackedScene = scene(str(part.get("file", ""))) if part is Dictionary else null
		if found == null:
			push_warning("%s: falta el modelo %s" % [path, part])
			continue
		var at: Array = part.get("position", [0, 0, 0])
		result.append({
			"scene": found,
			"position": Vector3(at[0], at[1], at[2]),
			"turn": float(part.get("turn", 0.0)),
			"tilt": float(part.get("tilt", 0.0)),
			"scale": float(part.get("scale", 1.0)),
			"node_turns": _section(part, "node_turns"),
			"site": int(part.get("site", 0)),
			"outside": bool(part.get("outside", false)),
			"clear": float(part.get("clear", 1.5)),
			"wall": GameRules.point(part.get("wall")),
			"supply": str(part.get("supply", "")),
			"from": int(part.get("from", 0)),
			"until": int(part.get("until", 0)),
			"levels": Array(part.get("levels", [])).map(func(level: Variant) -> int: return int(level)),
		})
	return result


func _find(section: String, id: String, fallback: String) -> String:
	var original: Variant = _section(_data, section).get(id, fallback)
	return str(_section(_translation, section).get(id, original))


func _section(data: Dictionary, id: String) -> Dictionary:
	var section: Variant = data.get(id, {})
	return section if section is Dictionary else {}
