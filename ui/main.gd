extends Control
## Pantalla provisional: demuestra que las reglas y la skin se cargan por separado.

@onready var _background: ColorRect = %Background
@onready var _title: Label = %Title
@onready var _money: Label = %Money
@onready var _products: Label = %Products


func _ready() -> void:
	var rules := GameRules.from_file()
	var skin := GameSkin.current(OS.get_locale_language())
	_background.color = skin.color("background")
	_title.text = skin.name
	_title.add_theme_color_override("font_color", skin.color("accent"))
	_money.text = skin.text("money", {"amount": roundi(rules.start_money)})
	_money.add_theme_color_override("font_color", skin.color("text"))
	var lines: PackedStringArray = []
	for product in rules.products:
		lines.append(skin.text("product_line", {
			"product": skin.name_of(product["id"]),
			"station": skin.name_of(product["station"]),
			"price": skin.text("money", {"amount": roundi(product["price"])}),
		}))
	_products.text = "\n".join(lines)
	_products.add_theme_color_override("font_color", skin.color("text"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
