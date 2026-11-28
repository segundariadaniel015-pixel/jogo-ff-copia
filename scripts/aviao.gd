extends Node3D
# Avião — trajeto de entrada da partida (FF Lite v2)
# Correção: na v1 quem não saltava era derrubado FORA do mapa e caía no vazio.

const VELOCIDADE := 12.0
var t := 0.0
var inicio := Vector3(-85.0, 60.0, 0.0)
var fim := Vector3(85.0, 60.0, 0.0)
var ejetou := false

var jogador: Node3D = null

@onready var som: AudioStreamPlayer3D = $SomAviao

func _ready() -> void:
    Modelos.aplicar($Fuselagem, "veiculos_glb", 0, 7.0)
    jogador = get_tree().get_first_node_in_group("jogador")
    som.stream = Sfx.stream("aviao")
    som.max_distance = 200.0
    som.unit_size = 60.0
    if som.stream != null:
        som.play()
        som.finished.connect(som.play)   # rumble contínuo

func _physics_process(delta: float) -> void:
    if Controle.estado != 0 or Controle.menu:
        som.stream_paused = true
        return
    som.stream_paused = false
    if Controle.fase == 0:
        t += delta * VELOCIDADE / inicio.distance_to(fim)
        var p := inicio.lerp(fim, minf(t, 1.0))
        global_position = p
        if jogador != null:
            jogador.global_position = p
        Controle.altitude = p.y
        # aviso para saltar antes de chegar no fim do trajeto
        if t > 0.62 and t < 0.78:
            Controle.aviso = "SALTAR AGORA!"
            Controle.aviso_timer = 0.3
        if Controle.pular or t >= 0.78:
            _ejetar()
    else:
        global_position.x += VELOCIDADE * delta
        if global_position.x > 130.0:
            som.stop()
            hide()

func _ejetar() -> void:
    Controle.pular = false
    Controle.fase = 1
    ejetou = true
    Sfx.play("salto")
