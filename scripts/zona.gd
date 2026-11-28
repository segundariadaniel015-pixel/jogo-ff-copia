extends Node3D
## Zona que fecha em 4 fases, com cilindro visual e avisos no HUD.

const FASES := [
        {"raio": 150.0, "aviso": 30.0, "duracao": 25.0, "dano": 2.0},
        {"raio": 95.0, "aviso": 25.0, "duracao": 22.0, "dano": 4.0},
        {"raio": 55.0, "aviso": 20.0, "duracao": 18.0, "dano": 8.0},
        {"raio": 26.0, "aviso": 18.0, "duracao": 16.0, "dano": 12.0},
]
const RAIO_FINAL := 12.0
const DANO_FINAL := 18.0
const ALTURA := 80.0

var fase_idx := 0
var centro := Vector3.ZERO
var raio := 150.0
var alvo_raio := 150.0
var raio_inicial := 150.0
var alvo_centro := Vector3.ZERO
var centro_inicial := Vector3.ZERO
var duracao_atual := 20.0
var timer := 0.0
var avisando := false
var fechando := false
var dano_atual := 2.0
var pronta := false

@onready var cilindro: MeshInstance3D = $Cilindro

func _ready() -> void:
        add_to_group("zona")
        raio = float(FASES[0]["raio"])
        alvo_raio = raio
        var rng := RandomNumberGenerator.new()
        rng.seed = 2026
        centro = Vector3(rng.randf_range(-30, 30), 0.0, rng.randf_range(-30, 30))
        alvo_centro = centro
        timer = float(FASES[0]["aviso"])
        avisando = true
        Controle.zona_centro = centro
        Controle.zona_raio = raio
        Controle.zona_avisando = avisando
        Controle.zona_segundos = int(timer)
        _atualizar_visual()

func _physics_process(delta: float) -> void:
        if Controle.estado != 0:
                return
        timer -= delta
        Controle.zona_segundos = maxi(0, int(ceil(timer)))
        if timer <= 0.0:
                _avancar()
        if fechando:
                var progresso := 1.0 - clampf(timer / maxf(0.1, duracao_atual), 0.0, 1.0)
                raio = lerpf(raio_inicial, alvo_raio, progresso)
                centro = centro_inicial.lerp(alvo_centro, progresso)
                Controle.zona_centro = centro
                Controle.zona_raio = raio
                _atualizar_visual()
        Controle.zona_avisando = avisando
        var player := get_tree().get_first_node_in_group("jogador") as Node3D
        if player != null:
                var d := Vector2(player.global_position.x - centro.x, player.global_position.z - centro.z).length()
                if d > raio:
                        Controle.fora_da_zona = true

func _avancar() -> void:
        if fase_idx < FASES.size():
                var f: Dictionary = FASES[fase_idx]
                raio_inicial = raio
                centro_inicial = centro
                alvo_raio = float(f["raio"])
                var rng := RandomNumberGenerator.new()
                rng.randomize()
                var max_desloc := maxf(0.0, raio - alvo_raio) * 0.55
                alvo_centro = centro + Vector3(rng.randf_range(-max_desloc, max_desloc), 0.0, rng.randf_range(-max_desloc, max_desloc))
                dano_atual = float(f["dano"])
                duracao_atual = float(f["duracao"])
                avisando = false
                fechando = true
                timer = duracao_atual
                fase_idx += 1
        else:
                if not pronta:
                        raio_inicial = raio
                        centro_inicial = centro
                        pronta = true
                        alvo_raio = RAIO_FINAL
                        alvo_centro = centro
                        dano_atual = DANO_FINAL
                        duracao_atual = 15.0
                        avisando = false
                        fechando = true
                        timer = 15.0
                else:
                        ## zona final parada, dano contínuo
                        timer = 5.0

func _atualizar_visual() -> void:
        if cilindro == null:
                return
        cilindro.position = Vector3(centro.x, ALTURA * 0.5, centro.z)
        cilindro.scale = Vector3(raio * 2.0, ALTURA, raio * 2.0)

## Dano ao player quando fora (chamado do player por segundo)
func dano_segundos() -> float:
        return dano_atual
