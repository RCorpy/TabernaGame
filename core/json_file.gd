class_name JsonFile
## Lee un JSON que contiene un diccionario. Vacío si no existe o está mal.


static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("JSON no válido: %s" % path)
		return {}
	return json.data
