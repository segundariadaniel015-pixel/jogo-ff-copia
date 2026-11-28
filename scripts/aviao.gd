extends Node3D
## Aviao low-poly que cruza o mapa; o jogador voa junto ate saltar.

const DURACAO := 18.0

var t := 0.0
var inicio := Vector3.ZERO
var fim := Vector3.ZERO

@onready var corpo: Node3D = $Corpo
@onready var helice: MeshInstance3D = $Corpo/Helice

func _ready() -> void:
	inicio = Vector3(-190.0, 62.0, randf_range(-60.0, 60.0))
	fim = Vector3(190.0, 62.0, randf_range(-60.0, 60.0))
	corpo.look_at_from_position(inicio, fim, Vector3.UP)

func _process(delta: float) -> void:
	helice.rotation.z += delta * 22.0
	if Controle.fase != 0:
		return
	t += delta / DURACAO
	var pos := inicio.lerp(fim, clampf(t, 0.0, 1.0))
	corpo.global_position = pos
	Controle.altitude = maxf(0.0, pos.y - 60.0)
	## o jogador voa dentro do aviao
	var player := get_tree().get_first_node_in_group("jogador") as Node3D
	if player != null:
		player.global_position = pos + Vector3(0.0, -1.5, 0.0)
	if t >= 1.0:
		Controle.fase = 1
