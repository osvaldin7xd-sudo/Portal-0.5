class_name UiFactory
extends RefCounted
## Peças de menu com tamanho confortável para toque.


static func column(parent: Control, title: String, translucent: bool = false) -> VBoxContainer:
	var background := ColorRect.new()
	background.color = Color(0.07, 0.09, 0.13, 0.94 if translucent else 1.0)
	parent.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.custom_minimum_size.x = 520.0
	center.add_child(box)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 40)
	box.add_child(label)
	return box


static func button(parent: Control, text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = 72.0
	result.add_theme_font_size_override("font_size", 28)
	result.pressed.connect(action)
	parent.add_child(result)
	return result
