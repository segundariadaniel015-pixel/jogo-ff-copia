extends CharacterBody3D

const VELOCIDADE := 6.0
const FORCA_PULO := 5.5
const GRAVIDADE := 14.0
const SENSIBILIDADE := 0.005
const DIST_CAMERA := 5.0
const DANO := 25
const ALCANCE := 120.0
const INTERVALO_TIRO := 0.12

var yaw := 0.0
var pitch := -0.22
var recarga_tiro := 0.0

@onready var camera: Camera3D = $Camera3D
@onready var malha: MeshInstance3D = $Malha
@onready var paraquedas: Node3D = $Paraquedas

func _ready() -> void:
    add_to_group("jogador")
    Modelos.aplicar($Malha, "personagens_glb", 0, 1.8)
    Modelos.aplicar($Malha/Arma, "armas_glb", 0, 0.9)

func _physics_process(delta: float) -> void:
    if Controle.vida <= 0 and Controle.estado == 0:
        Controle.estado = 2
        malha.rotation.x = PI / 2.0
        malha.position.y = -0.5
    Controle.cam_yaw = yaw
    if Controle.estado != 0:
        velocity.x = 0.0
        velocity.z = 0.0
        if not is_on_floor():
            velocity.y -= GRAVIDADE * delta
        move_and_slide()
        _atualizar_camera()
        return
    if Controle.fase == 0:
        velocity = Vector3.ZERO
        _olhar(delta)
        _atualizar_camera()
        return
    if Controle.fase == 1:
        _queda(delta)
        return
    _olhar(delta)
    if not is_on_floor():
        velocity.y -= GRAVIDADE * delta
    if Controle.pular:
        Controle.pular = false
        if is_on_floor():
            velocity.y = FORCA_PULO
    var entrada := Controle.movimento
    var frente := Vector3(-sin(yaw), 0.0, -cos(yaw))
    var direita := Vector3(cos(yaw), 0.0, -sin(yaw))
    var direcao := direita * entrada.x + frente * entrada.y
    if direcao.length() > 1.0:
        direcao = direcao.normalized()
    velocity.x = direcao.x * VELOCIDADE
    velocity.z = direcao.z * VELOCIDADE
    if direcao.length() > 0.05:
        malha.rotation.y = lerp_angle(malha.rotation.y, atan2(-direcao.x, -direcao.z), 12.0 * delta)
    move_and_slide()
    _atualizar_camera()
    recarga_tiro = maxf(0.0, recarga_tiro - delta)
    if Controle.atirar and recarga_tiro <= 0.0:
        recarga_tiro = INTERVALO_TIRO
        _atirar()

func _olhar(_delta: float) -> void:
    yaw -= Controle.olhar.x * SENSIBILIDADE
    pitch = clampf(pitch - Controle.olhar.y * SENSIBILIDADE, -1.1, 0.5)
    Controle.olhar = Vector2.ZERO

func _queda(delta: float) -> void:
    _olhar(delta)
    var aberto := global_position.y < 22.0
    Controle.paraquedas = aberto
    paraquedas.visible = aberto
    var vel_queda := -4.0 if aberto else -18.0
    var vel_hor := 5.0 if aberto else 9.0
    var entrada := Controle.movimento
    var frente := Vector3(-sin(yaw), 0.0, -cos(yaw))
    var direita := Vector3(cos(yaw), 0.0, -sin(yaw))
    var dir := direita * entrada.x + frente * entrada.y
    if dir.length() > 1.0:
        dir = dir.normalized()
    velocity = Vector3(dir.x * vel_hor, vel_queda, dir.z * vel_hor)
    if dir.length() > 0.05:
        malha.rotation.y = lerp_angle(malha.rotation.y, atan2(-dir.x, -dir.z), 12.0 * delta)
    move_and_slide()
    Controle.altitude = global_position.y
    if is_on_floor():
        Controle.fase = 2
        Controle.paraquedas = false
        paraquedas.visible = false
    _atualizar_camera()

func _atualizar_camera() -> void:
    var dist := 12.0 if Controle.fase == 0 else (7.0 if Controle.fase == 1 else DIST_CAMERA)
    var alvo := global_position + Vector3(0.0, 1.6, 0.0)
    var giro := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
    camera.global_position = alvo + giro * Vector3(0.0, 0.0, dist)
    camera.look_at(alvo, Vector3.UP)

func _atirar() -> void:
    var espaco := get_world_3d().direct_space_state
    var origem := camera.global_position
    var dir := -camera.global_transform.basis.z
    var params := PhysicsRayQueryParameters3D.create(origem, origem + dir * ALCANCE)
    var exclusao: Array[RID] = [get_rid()]
    params.exclude = exclusao
    var resultado := espaco.intersect_ray(params)
    if resultado.is_empty():
        return
    var alvo = resultado.collider
    if alvo is Node and alvo.is_in_group("bots") and alvo.has_method("receber_dano"):
        alvo.receber_dano(DANO)
        Controle.hit_marker = 0.15
