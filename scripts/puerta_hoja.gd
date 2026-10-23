extends AnimatableBody3D

# La hoja de una puerta: lo que el jugador mira y usa con E. Le pasa todo a
# la puerta (puerta.gd), que es su abuela en la escena (puerta > bisagra > hoja).

var texto_pista: String:
	get:
		return _puerta().texto_pista


func interactuar() -> void:
	_puerta().interactuar()


func _puerta() -> Node:
	return get_parent().get_parent()
