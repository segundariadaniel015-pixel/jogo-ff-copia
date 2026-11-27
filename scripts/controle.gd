extends Node

var movimento := Vector2.ZERO
var olhar := Vector2.ZERO
var pular := false
var atirar := false
var abates := 0
var hit_marker := 0.0
var vida := 200
var escudo := 0
var cam_yaw := 0.0
var tempo_partida := 0.0
var dano_flash := 0.0
var estado := 0
var fase := 0
var paraquedas := false
var altitude := 60.0
var zona_raio := 45.0
var zona_centro := Vector3.ZERO
var zona_timer := 20.0
var zona_fechando := false
var aviso := ""
var aviso_timer := 0.0

func dano_player(qtd: int) -> void:
    var resto := qtd
    if escudo > 0:
        var absorve := mini(escudo, resto)
        escudo -= absorve
        resto -= absorve
    vida = maxi(0, vida - resto)
    dano_flash = 0.25

func reiniciar() -> void:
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
    zona_raio = 45.0
    zona_centro = Vector3.ZERO
    zona_timer = 20.0
    zona_fechando = false
    aviso = ""
    aviso_timer = 0.0
