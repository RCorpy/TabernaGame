class_name SaveFile
## Lee y escribe la partida en un archivo JSON. No sabe qué hay dentro.
## Conserva la copia anterior por si el móvil se apaga mientras se escribe.

const BACKUP := ".bak"
const TEMPORARY := ".tmp"


## Devuelve true si se ha guardado. Nunca escribe encima de la partida buena.
static func write(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path + TEMPORARY, FileAccess.WRITE)
	if file == null:
		push_warning("No se puede guardar la partida: %s" % path)
		return false
	var written := file.store_string(JSON.stringify(data, "\t", true, true))
	file.close()
	if not written:
		push_warning("No se puede guardar la partida: %s" % path)
		return false
	# Una partida rota no debe sustituir a la copia buena.
	if not _read_one(path).is_empty():
		DirAccess.rename_absolute(path, path + BACKUP)
	return DirAccess.rename_absolute(path + TEMPORARY, path) == OK


## Vacío si no hay partida. Si la última está rota, usa la copia anterior.
static func read(path: String) -> Dictionary:
	var data := _read_one(path)
	return data if not data.is_empty() else _read_one(path + BACKUP)


## Borra la partida y sus copias. No se puede deshacer.
static func delete(path: String) -> void:
	for suffix: String in ["", BACKUP, TEMPORARY]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


static func _read_one(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("Partida dañada: %s" % path)
		return {}
	return json.data
