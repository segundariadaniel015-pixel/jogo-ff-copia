extends Node
# Autoload Controle — estado global da partida (FF Lite v2)

var menu := true                 # tela inicial antes da partida
var movimento := Vector2.ZERO    # joystick esquerdo
var olhar := Vector2.ZERO        # arrasto da câmera
var pular := false
var atirar := false
var abates := 0
var hit_marker := 0.0
var vida := 200
var escudo := 0
var cam_yaw := 0.0
var tempo_partida := 0.0
var dano_flash := 0.0
var estado := 0                  # 0 jogando, 1 vitória, 2 derrota
var fase := 0                    # 0 avião, 1 queda, 2 chão
var paraquedas := false
var altitude := 60.0
var zona_raio := 52.0
var zona_centro := Vector3.ZERO
var zona_timer := 25.0
var zona_fechando := false
var aviso := ""
var aviso_timer := 0.0
var feed: Array = []             # feed de abates [{"texto": String, "tempo": float}]

func dano_player(qtd: int) -> void:
    if estado != 0 or vida <= 0:
        return
    var resto := qtd
    if escudo > 0:
        var absorve := mini(escudo, resto)
        escudo -= absorve
        resto -= absorve
    vida = maxi(0, vida - resto)
    dano_flash = 0.25

func feed_add(texto: String) -> void:
    feed.append({"texto": texto, "tempo": 4.0})
    if feed.size() > 4:
        feed.pop_front()

func reiniciar() -> void:
    menu = false
    movimento = Vector2.ZERO
    olhar = Vector2.ZERO
    pular = false
    atirar = false
    abates = 0
    hit_marker = 0.0
    vida = 200
    escudo = 0
    tempo_partida = 0.0
    dano_flash = 0.0
    estado = 0
    fase = 0
    paraquedas = false
    altitude = 60.0
    zona_raio = 52.0
    zona_centro = Vector3.ZERO
    zona_timer = 25.0
    zona_fechando = false
    aviso = ""
    aviso_timer = 0.0
    feed = []
