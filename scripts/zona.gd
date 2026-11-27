extends Node3D

var raio := 45.0
var alvo := 45.0
var timer := 20.0
var fechando := false
var etapa := 0
var tick := 0.0
var centro := Vector3.ZERO

@onready var parede: MeshInstance3D = $Parede

func _ready() -> void:
    randomize()
    centro = Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0))
    global_position = centro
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
        if raio <= alvo + 0.01:
            fechando = false
            timer = 15.0
    else:
        timer -= delta
        if timer <= 0.0 and etapa < 3:
            etapa += 1
            alvo = [20.0, 9.0, 3.0][etapa - 1]
            fechando = true
    tick -= delta
    if tick <= 0.0:
        tick = 1.0
        _dano_fora()
    _aplicar()

func _dano_fora() -> void:
    var j := get_tree().get_first_node_in_group("jogador")
    if j != null:
        var dj := Vector2(j.global_position.x - centro.x, j.global_position.z - centro.z).length()
        if dj > raio:
            Controle.dano_player(5)
    for b in get_tree().get_nodes_in_group("bots"):
        if b.get("morto") == false:
            var db := Vector2(b.global_position.x - centro.x, b.global_position.z - centro.z).length()
            if db > raio:
                b.receber_dano(10)
