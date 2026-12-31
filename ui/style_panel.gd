class_name StylePanel
extends PanelContainer
## Uma linha por escolha, com setas. Só mostra e avisa: quem decide é o Wardrobe.

signal change_requested(row: String, direction: int)
signal closed

var _values := {}  # row -> Label


func _ready() -> void:
	%DoneButton.pressed.connect(closed.emit)


func build(rows: Dictionary) -> void:
	for row: String in rows:
		var box := HBoxContainer.new()
		var title := Label.new()
		title.text = rows[row]
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value := Label.new()
		value.custom_minimum_size.x = 390
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_values[row] = value
		box.add_child(title)
		box.add_child(_arrow("‹", row, -1))
		box.add_child(value)
		box.add_child(_arrow("›", row, 1))
		%Rows.add_child(box)


func show_names(names: Dictionary) -> void:
	for row: String in names:
		_values[row].text = names[row]


func _arrow(text: String, row: String, direction: int) -> Button:
	var arrow := Button.new()
	arrow.text = text
	arrow.theme_type_variation = &"ArrowButton"
	arrow.custom_minimum_size = Vector2(110, 92)
	arrow.pressed.connect(change_requested.emit.bind(row, direction))
	return arrow
