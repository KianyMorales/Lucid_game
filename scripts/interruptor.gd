extends StaticBody3D

# se emite cada vez que el jugador usa el interruptor (lo usa el puzle)
signal presionado

# Luz que controla este interruptor (se asigna en el inspector).
# Si se deja vacia, el interruptor solo emite la senal "presionado".
@export var luz: Light3D
@export var encendida := true

@onready var palanca: Node3D = $Palanca
var clic: AudioStreamPlayer3D

func _ready():
	add_to_group("interruptores")
	clic = Sonidos.reproductor_3d(self, "clic", false, -4.0, 10.0)
	_actualizar()

func interactuar():
	encendida = not encendida
	_actualizar()
	clic.pitch_scale = randf_range(0.95, 1.05)
	clic.play()
	presionado.emit()

func _actualizar():
	if luz:
		luz.visible = encendida
	# la palanca apunta hacia arriba cuando esta encendida
	palanca.rotation.x = deg_to_rad(-20 if encendida else 20)
