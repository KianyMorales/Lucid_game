extends PhysicsBody3D

# Objeto que el jugador puede usar con E (la llave, la puerta de salida...).
# Solo avisa con la senal "presionado"; quien lo use decide que pasa.
signal presionado

# Texto que se muestra en pantalla al mirarlo. Vacio = no se puede usar.
@export var texto_pista := "[E] Usar"

func interactuar():
	if texto_pista != "":
		presionado.emit()
