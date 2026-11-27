extends Node3D

const VELOCIDADE := 12.0
var t := 0.0
var inicio := Vector3(-70.0, 60.0, -15.0)
var fim := Vector3(70.0, 60.0, -15.0)

@onready var jogador: Node3D = get_tree().get_first_node_in_group("jogador")

func _ready() -> void:
    Modelos.aplicar($Fuselagem, "veiculos_glb", 0, 7.0)

func _physics_process(delta: float) -> void:
    if Controle.estado != 0:
        return
    if Controle.fase == 0:
        t += delta * VELOCIDADE / inicio.distance_to(fim)
        var p := inicio.lerp(fim, minf(t, 1.0))
        global_position = p
        jogador.global_position = p
        Controle.altitude = p.y
        if Controle.pular or t >= 1.0:
            Controle.pular = false
            Controle.fase = 1
    else:
        global_position.x += VELOCIDADE * delta
        if global_position.x > 130.0:
            hide()
