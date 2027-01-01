class_name Room
extends RefCounted
## Definição de uma sala jogável: uma ou mais zonas em sequência.


func id() -> String:
	return ""


func title() -> String:
	return ""


func zone_lengths() -> Array[float]:
	return []


func build(_zone: Zone) -> void:
	pass
