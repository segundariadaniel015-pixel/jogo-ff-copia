extends CharacterBody3D
# Player — movimento, câmera, queda e tiro (FF Lite v2)

const VELOCIDADE := 6.0
const FORCA_PULO := 5.5
const GRAVIDADE := 14.0
const SENSIBILIDADE := 0.005
const DIST_CAMERA := 5.0
const DANO := 25
const ALCANCE := 120.0
const INTERVALO_TIRO := 0.12
const Y_MORTE := -12.0   # caiu do mapa -> derrota (corrige o soft-lock da v1)

var yaw := 0.0
var pitch := -0.22
var recarga_tiro := 0.0
var recarga_passo := 0.0
var morto := false

@onready var camera: Camera3D = $Camera3D
@onready var malha: MeshInstance3D = $Malha
@onready var paraquedas: Node3D = $Paraquedas
@onready var arma: MeshInstance3D = $Malha/Arma
@onready var som_tiro: AudioStreamPlayer3D = $SomTiro

func _ready() -> void:
    add_to_group("jogador")
    Modelos.aplicar($Malha, "personagens_glb", 0, 1.8)
    Modelos.aplicar($Malha/Arma, "armas_glb", 0, 0.9)
    Modelos.aplicar(paraquedas, "extras_glb", 1, 3.2)
    var copa := paraquedas.get_node_or_null("Copa")
    if copa != null:
        copa.visible = false
    som_tiro.stream = Sfx.stream("tiro")

func _physics_process(delta: float) -> void:
    if Controle.vida <= 0 and Controle.estado == 0 and not morto:
        morto = true
        Controle.estado = 2
        malha.rotation.x = PI / 2.0
        malha.position.y = -0.5
    Controle.cam_yaw = yaw
    if Controle.estado != 0 or Controle.menu:
        velocity.x = 0.0
        velocity.z = 0.0
        if not is_on_floor():
            velocity.y -= GRAVIDADE * delta
        move_and_slide()
        _atualizar_camera()
        return
    # MORTE POR QUEDA: antes o jogador caía no vazio para sempre (soft-lock)
    if global_position.y < Y_MORTE and not morto:
        morto = true
        Controle.vida = 0
        Controle.estado = 2
        Controle.feed_add("VOCÊ CAIU FORA DO MAPA")
        Sfx.play("derrota")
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
        # som de passos enquanto anda no chão
        recarga_passo -= delta
        if is_on_floor() and recarga_passo <= 0.0:
            recarga_passo = 0.42
            Sfx.play("passo", -10.0, randf_range(0.9, 1.1))
    move_and_slide()
    _atualizar_camera()
    recarga_tiro = maxf(0.0, recarga_tiro - delta)
    if Controle.atirar and recarga_tiro <= 0.0:
        recarga_tiro = INTERVALO_TIRO
        _atirar()

func _olhar(_delta: float) -> void:
    if Controle.menu:
        Controle.olhar = Vector2.ZERO
        return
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
    var desejada := alvo + giro * Vector3(0.0, 0.0, dist)
    # a câmera não atravessa paredes do chão/prédios: encurta o caminho se algo bloqueia
    var espaco := get_world_3d().direct_space_state
    var params := PhysicsRayQueryParameters3D.create(alvo, desejada)
    params.exclude = [get_rid()]
    var resultado := espaco.intersect_ray(params)
    if not resultado.is_empty():
        desejada = (resultado.position as Vector3) + (resultado.normal as Vector3) * 0.3
    camera.global_position = desejada
    camera.look_at(alvo, Vector3.UP)

func _atirar() -> void:
    var espaco := get_world_3d().direct_space_state
    var origem := camera.global_position
    var dir := -camera.global_transform.basis.z
    var params := PhysicsRayQueryParameters3D.create(origem, origem + dir * ALCANCE)
    params.exclude = [get_rid()]
    var resultado := espaco.intersect_ray(params)
    # ponto de impacto (para o tracer), mesmo quando o raio não acerta ninguém
    var fim := origem + dir * ALCANCE
    if not resultado.is_empty():
        fim = resultado.position
        var alvo = resultado.collider
        if alvo is Node and alvo.is_in_group("bots") and alvo.has_method("receber_dano"):
            alvo.receber_dano(DANO, "jogador")
            Controle.hit_marker = 0.15
            Sfx.play("hit", -6.0)
    # tracer visual do cano até o impacto + flash
    var ponta := arma.global_position + (-arma.global_transform.basis.z.normalized()) * 0.6
    _tracer(ponta, fim)
    _flash_ponta()
    som_tiro.pitch_scale = randf_range(0.92, 1.08)
    som_tiro.play()
    # recuo leve na câmera
    pitch = clampf(pitch + 0.01, -1.1, 0.5)

func _tracer(inicio: Vector3, fim: Vector3) -> void:
    var meio := (inicio + fim) * 0.5
    var comprimento := inicio.distance_to(fim)
    if comprimento < 0.5:
        return
    var no := Node3D.new()
    get_tree().current_scene.add_child(no)
    no.global_position = meio
    no.look_at(fim, Vector3.UP)
    var malha := MeshInstance3D.new()
    var caixa := BoxMesh.new()
    caixa.size = Vector3(0.02, 0.02, comprimento)
    malha.mesh = caixa
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(1.0, 0.9, 0.4, 0.85)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    malha.material_override = mat
    no.add_child(malha)
    get_tree().create_timer(0.07).timeout.connect(no.queue_free)

func _flash_ponta() -> void:
    var flash := MeshInstance3D.new()
    var esfera := SphereMesh.new()
    esfera.radius = 0.07
    esfera.height = 0.14
    flash.mesh = esfera
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(1.0, 0.8, 0.25, 1.0)
    flash.material_override = mat
    flash.position = Vector3(0.0, 0.02, -0.62)
    arma.add_child(flash)
    get_tree().create_timer(0.05).timeout.connect(flash.queue_free)
