extends CharacterBody3D

const VELOCIDADE := 2.5
const GRAVIDADE := 14.0
const VIDA_MAX := 100
const ALCANCE_TIRO := 25.0
const INTERVALO_TIRO := 0.9
const DANO := 10

var vida := VIDA_MAX
var destino := Vector3.ZERO
var espera := 0.0
var morto := false
var flash := 0.0
var recarga := 0.0
var alvos: Array = []
var mat_flash: StandardMaterial3D = null

@onready var malha: MeshInstance3D = $Malha
@onready var colisao: CollisionShape3D = $Colisao
@onready var jogador: Node3D = get_tree().get_first_node_in_group("jogador")

func _ready() -> void:
    add_to_group("bots")
    Modelos.aplicar(malha, "personagens_glb", 1, 1.8)
    mat_flash = StandardMaterial3D.new()
    mat_flash.albedo_color = Color(1, 1, 1, 1)
    for m in malha.find_children("*", "MeshInstance3D", true, false):
        alvos.append(m)
    _novo_destino()

func _novo_destino() -> void:
    destino = Vector3(randf_range(-24.0, 24.0), 0.0, randf_range(-24.0, 24.0))

func receber_dano(qtd: int) -> void:
    if morto:
        return
    vida -= qtd
    flash = 0.1
    if vida <= 0:
        morto = true
        Controle.abates += 1
        colisao.set_deferred("disabled", true)
        malha.rotation.x = PI / 2.0
        malha.position.y = -0.5

func _physics_process(delta: float) -> void:
    if morto:
        return
    if Controle.estado != 0:
        velocity.x = 0.0
        velocity.z = 0.0
        move_and_slide()
        return
    flash = maxf(0.0, flash - delta)
    for m in alvos:
        (m as MeshInstance3D).material_override = mat_flash if flash > 0.0 else null
    if not is_on_floor():
        velocity.y -= GRAVIDADE * delta
    recarga = maxf(0.0, recarga - delta)
    var para_jogador := jogador.global_position - global_position
    var dist := Vector2(para_jogador.x, para_jogador.z).length()
    if Controle.fase == 2 and dist < ALCANCE_TIRO and Controle.vida > 0:
        var dir := para_jogador.normalized()
        velocity.x = 0.0
        velocity.z = 0.0
        malha.rotation.y = atan2(-dir.x, -dir.z)
        if recarga <= 0.0:
            recarga = INTERVALO_TIRO
            _atirar()
    else:
        var plano := Vector3(destino.x - global_position.x, 0.0, destino.z - global_position.z)
        if plano.length() < 1.0:
            espera -= delta
            velocity.x = 0.0
            velocity.z = 0.0
            if espera <= 0.0:
                _novo_destino()
                espera = randf_range(0.5, 2.0)
        else:
            var dir_andar := plano.normalized()
            velocity.x = dir_andar.x * VELOCIDADE
            velocity.z = dir_andar.z * VELOCIDADE
            malha.rotation.y = atan2(-dir_andar.x, -dir_andar.z)
    move_and_slide()

func _atirar() -> void:
    var espaco := get_world_3d().direct_space_state
    var origem := global_position + Vector3(0.0, 1.4, 0.0)
    var mira := jogador.global_position + Vector3(0.0, 1.2, 0.0)
    var direcao := (mira - origem).normalized()
    direcao = (direcao + Vector3(randf_range(-0.06, 0.06), randf_range(-0.04, 0.04), randf_range(-0.06, 0.06))).normalized()
    var params := PhysicsRayQueryParameters3D.create(origem, origem + direcao * ALCANCE_TIRO)
    var exclusao: Array[RID] = [get_rid()]
    params.exclude = exclusao
    var resultado := espaco.intersect_ray(params)
    if resultado.is_empty():
        return
    var alvo = resultado.collider
    if alvo is Node and alvo.is_in_group("jogador"):
        Controle.dano_player(DANO)
