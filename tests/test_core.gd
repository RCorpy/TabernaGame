extends SceneTree
## Pruebas del motor. Termina con código 1 si algo falla.

var _failed := 0


func _initialize() -> void:
	_test_rules()
	_test_skins_are_complete()
	_test_same_rules_other_skin()
	_test_skin_per_export()
	_test_save()
	print("Pruebas correctas" if _failed == 0 else "%d fallos" % _failed)
	quit(1 if _failed > 0 else 0)


func _test_rules() -> void:
	var rules := GameRules.from_file()
	_check(rules.errors.is_empty(), "rules.json: %s" % [rules.errors])
	_check(not rules.products.is_empty(), "hay productos")
	var broken := GameRules.from_data({"products": [{"id": "a", "station": "x"}, {"id": "a"}, 3]})
	_check(broken.errors.size() == 3, "avisa de ids repetidos, vacíos y puestos que no existen")


## Cada skin del juego nombra todo lo que hay en las reglas, en todos sus idiomas.
func _test_skins_are_complete() -> void:
	var ids := GameRules.from_file().ids()
	for id in DirAccess.get_directories_at(GameSkin.FOLDER):
		var folder := GameSkin.FOLDER.path_join(id)
		var skin := GameSkin.from_folder(folder)
		_check(not skin.name.is_empty(), "%s tiene nombre" % id)
		for item in ids:
			_check(skin.has_name(item), "%s nombra %s" % [id, item])
		for file in DirAccess.get_files_at(folder.path_join("lang")):
			var lang := JsonFile.read(folder.path_join("lang").path_join(file))
			var original := JsonFile.read(folder.path_join("skin.json"))
			for section: String in ["texts", "names"]:
				_check(lang.get(section, {}).keys() == original.get(section, {}).keys(),
						"%s/%s traduce todo «%s»" % [id, file, section])


func _test_same_rules_other_skin() -> void:
	var tavern := GameSkin.from_folder("res://skins/tavern")
	var other := GameSkin.from_folder("res://tests/skins/other")
	_check(tavern.name_of("product_1") == "Jarra de cerveza", "nombre en la taberna")
	_check(GameSkin.from_folder("res://skins/tavern", "en").name_of("product_1") == "Mug of beer", "traducción")
	_check(other.name_of("product_1") == "Masaje", "nombre en otra skin")
	_check(other.text("money", {"amount": 5}) == "5 €", "texto en otra skin")
	_check(other.name_of("worker_1") == "worker_1", "sin nombre usa el id")
	_check(other.color("text") == GameSkin.DEFAULT_COLORS["text"], "color no válido usa el normal")
	_check(other.image("product_1") == null, "sin imagen no falla")


## Un juego exportado con la etiqueta «spa» usa su propia skin.
func _test_skin_per_export() -> void:
	ProjectSettings.set_setting(GameSkin.SETTING + ".spa", "spa")
	var tagged: Variant = ProjectSettings.get_setting_with_override_and_custom_features(GameSkin.SETTING, ["spa"])
	_check(tagged == "spa", "la etiqueta cambia la skin")
	_check(ProjectSettings.get_setting_with_override(GameSkin.SETTING) == "tavern", "sin etiqueta, la normal")


func _test_save() -> void:
	var path := "user://test_save.json"
	SaveFile.delete(path)
	_check(SaveFile.write(path, {"money": 12.5}), "guarda")
	_check(SaveFile.read(path).get("money") == 12.5, "carga lo guardado")
	SaveFile.delete(path)
	_check(SaveFile.read(path).is_empty(), "borra")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("FALLA: ", what)
