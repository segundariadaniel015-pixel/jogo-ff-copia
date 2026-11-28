extends Node3D
# Zona — círculo que fecha em etapas (FF Lite v2)
# Correções vs v1: mapa maior, zona anda (novo centro dentro do antigo),
# alarme sonoro e aviso no feed quando começa a fechar.

const ETAPAS := [30.0, 14.0, 5.0]
const TEMPO_ESPERA := 25.0
const TEMPO_ENTRE := 15.0
const DANO_JOGADOR := 5
const DANO_BOT := 10

var raio := 52.0
var alvo := 52.0
var timer := TEMPO_ESPERA
var fechando := false
var etapa := 0
var tick := 0.0
var centro := Vector3.ZERO

@onready var parede: MeshInstance3D = $Parede

func _ready() -> void:
    centro = Vector3(randf_range(-10.0, 10.0), 0.0, randf_range(-10.0, 10.0))
    global_position = Vector3(centro.x, 0.0, centro.z)
    alvo = raio
    _aplicar()

func _aplicar() -> void:
    parede.scale = Vector3(raio, 1.0, raio)
    Controle.zona_raio = raio
    Controle.zona_centro = centro

func _process(delta: float) -> void:
    Controle.zona_timer = maxf(0.0, timer)
    Controle.zona_fechando = fechando
    if Controle.estado != 0 or Controle.fase < 2:
        return
    if fechando:
        raio = move_toward(raio, alvo, delta * 1.6)
        # novo centro desliza durante o fechamento (zona "anda" como no FF)
        if raio <= alvo + 0.01:
            fechando = false
            timer = TEMPO_ENTRE
    else:
        timer -= delta
        if timer <= 0.0 and etapa < ETAPAS.size():
            etapa += 1
            alvo = ETAPAS[etapa - 1]
            _novo_centro()
            fechando = true
            Controle.feed_add("A ZONA ESTÁ FECHANDO!")
            Sfx.play("alarme_zona", -4.0)
    tick -= delta
    if tick <= 0.0:
        tick = 1.0
        _dano_fora()
    _aplicar()

func _novo_centro() -> void:
    # o próximo círculo fica SEMPRE dentro do atual (na v1 podia sair para fora)
    var margem := maxf(raio - alvo, 2.0) * 0.6
    var ang := randf_range(0.0, TAU)
    var dist := randf_range(0.0, margem)
    centro = Vector3(centro.x + cos(ang) * dist, 0.0, centro.z + sin(ang) * dist)

func _dano_fora() -> void:
    var j := get_tree().get_first_node_in_group("jogador")
    if j != null and Controle.vida > 0:
        var dj := Vector2(j.global_position.x - centro.x, j.global_position.z - centro.z).length()
        if dj > raio:
            var antes := Controle.vida
            Controle.dano_player(DANO_JOGADOR)
            if antes > 0 and Controle.vida <= 0:
                Controle.feed_add("A ZONA ABATEU VOCÊ")
    for b in get_tree().get_nodes_in_group("bots"):
        if b.get("morto") == false:
            var db := Vector2(b.global_position.x - centro.x, b.global_position.z - centro.z).length()
            if db > raio:
                b.receber_dano(DANO_BOT, "zona")
