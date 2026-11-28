extends CharacterBody3D
# Bot — IA inimiga (FF Lite v2)

const VELOCIDADE := 2.5
const GRAVIDADE := 14.0
const VIDA_MAX := 100
const ALCANCE_TIRO := 25.0
const INTERVALO_TIRO := 0.9
const DANO := 10
const VELOCIDADE_QUEDA := -6.0
const Y_MORTE := -12.0

var vida := VIDA_MAX
var destino := Vector3.ZERO
var espera := 0.0
var morto := false
var flash := 0.0
var recarga := 0.0
var alvos: Array = []
var mat_flash: StandardMaterial3D = null
var caiu := false            # false = ainda descendo de paraquedas
var nome_bot := "BOT"
var travado := 0.0           # anti-travamento contra prédios
var ultima_pos := Vector3.ZERO
var sorteio_face := 0.0

var jogador: Node3D = null

@onready var malha: MeshInstance3D = $Malha
@onready var colisao: CollisionShape3D = $Colisao
@onready var paraquedas: Node3D = $Paraquedas
@onready var som_tiro: AudioStreamPlayer3D = $SomTiro

func _ready() -> void:
    add_to_group("bots")
    var indice := randi() % 3   # v1 usava índice fixo: todos os bots eram iguais
    Modelos.aplicar(malha, "personagens_glb", indice, 1.8)
    Modelos.aplicar(paraquedas, "extras_glb", 1, 3.2)
    var copa_bot := paraquedas.get_node_or_null("Copa")
    if copa_bot != null:
        copa_bot.visible = false
    paraquedas.visible = true
    mat_flash = StandardMaterial3D.new()
    mat_flash.albedo_color = Color(1, 1, 1, 1)
    for m in malha.find_children("*", "MeshInstance3D", true, false):
        alvos.append(m)
    jogador = get_tree().get_first_node_in_group("jogador")
    var lista := get_tree().get_nodes_in_group("bots")
    nome_bot = "BOT-%d" % (lista.size())
    som_tiro.stream = Sfx.stream("tiro")
    som_tiro.max_distance = 70.0
    sorteio_face = randf_range(0.0, TAU)
    _novo_destino()

func _novo_destino() -> void:
    # os bots agora entram na zona (na v1 ficavam parados fora e morriam sem reagir)
    var raio_z := minf(Controle.zona_raio, 26.0)
    var ang := randf_range(0.0, TAU)
    var dist := randf_range(4.0, raio_z * 0.8)
    destino = Vector3(Controle.zona_centro.x + cos(ang) * dist, 0.0, Controle.zona_centro.z + sin(ang) * dist)
    # mantém destino dentro do mapa (chão vai de -60 a 60)
    destino.x = clampf(destino.x, -28.0, 28.0)
    destino.z = clampf(destino.z, -28.0, 28.0)
    travado = 0.0

func receber_dano(qtd: int, origem := "zona") -> void:
    if morto:
        return
    vida -= qtd
    flash = 0.1
    if vida <= 0:
        morto = true
        # v1 somava abate para o jogador mesmo quando a zona matava o bot
        if origem == "jogador":
            Controle.abates += 1
            Controle.feed_add("VOCÊ ABATEU " + nome_bot)
        else:
            Controle.feed_add("A ZONA ABATEU " + nome_bot)
        colisao.set_deferred("disabled", true)
        paraquedas.visible = false
        malha.rotation.x = PI / 2.0
        malha.position.y = -0.5

func _physics_process(delta: float) -> void:
    if morto:
        return
    if global_position.y < Y_MORTE:
        receber_dano(999, "zona")
        return
    if Controle.estado != 0:
        velocity.x = 0.0
        velocity.z = 0.0
        if not is_on_floor():
            velocity.y -= GRAVIDADE * delta
        move_and_slide()
        return
    flash = maxf(0.0, flash - delta)
    var mostra_flash := flash > 0.0
    for m in alvos:
        var mi := m as MeshInstance3D
        # v1 redefinia material_override de todos os meshes TODO FRAME
        if mi.material_override != (mat_flash if mostra_flash else null):
            mi.material_override = mat_flash if mostra_flash else null
    if not caiu:
        # descendo de paraquedas em direção ao destino
        paraquedas.visible = true
        var plano_q := Vector3(destino.x - global_position.x, 0.0, destino.z - global_position.z)
        var dir_q := plano_q.normalized() if plano_q.length() > 1.0 else Vector3.ZERO
        velocity = Vector3(dir_q.x * 4.0, VELOCIDADE_QUEDA, dir_q.z * 4.0)
        if dir_q.length() > 0.05:
            malha.rotation.y = atan2(-dir_q.x, -dir_q.z)
        move_and_slide()
        if is_on_floor():
            caiu = true
            paraquedas.visible = false
        return
    if jogador == null:
        jogador = get_tree().get_first_node_in_group("jogador")
        if jogador == null:
            return
    if not is_on_floor():
        velocity.y -= GRAVIDADE * delta
    recarga = maxf(0.0, recarga - delta)
    var para_jogador := jogador.global_position - global_position
    var dist := Vector2(para_jogador.x, para_jogador.z).length()
    if Controle.fase == 2 and dist < ALCANCE_TIRO and Controle.vida > 0:
        _combate(delta, para_jogador)
    else:
        _patrulha(delta)
    move_and_slide()
    # anti-travamento: preso num prédio? escolhe outro destino
    if global_position.distance_to(ultima_pos) < 0.2 and velocity.length() > 0.5:
        travado += delta
        if travado > 1.5:
            _novo_destino()
    else:
        travado = 0.0
    ultima_pos = global_position

func _combate(delta: float, para_jogador: Vector3) -> void:
    var dir := para_jogador.normalized()
    velocity.x = 0.0
    velocity.z = 0.0
    malha.rotation.y = atan2(-dir.x, -dir.z)
    # andar de lado (strafe) enquanto atira, como num BR de verdade
    var perp := Vector3(-dir.z, 0.0, dir.x)
    var s := sin(Time.get_ticks_msec() / 1000.0 * 2.5 + sorteio_face)
    velocity.x = perp.x * s * 1.6
    velocity.z = perp.z * s * 1.6
    if recarga <= 0.0:
        recarga = INTERVALO_TIRO
        _atirar()

func _patrulha(delta: float) -> void:
    # se o destino caiu fora da zona nova, troca
    var fora := Vector2(destino.x - Controle.zona_centro.x, destino.z - Controle.zona_centro.z).length() > Controle.zona_raio - 2.0
    var plano := Vector3(destino.x - global_position.x, 0.0, destino.z - global_position.z)
    if fora or plano.length() < 1.0:
        espera -= delta
        velocity.x = 0.0
        velocity.z = 0.0
        if fora or espera <= 0.0:
            _novo_destino()
            espera = randf_range(0.5, 2.0)
    else:
        var dir_andar := plano.normalized()
        velocity.x = dir_andar.x * VELOCIDADE
        velocity.z = dir_andar.z * VELOCIDADE
        malha.rotation.y = atan2(-dir_andar.x, -dir_andar.z)

func _atirar() -> void:
    if jogador == null:
        return
    var espaco := get_world_3d().direct_space_state
    var origem := global_position + Vector3(0.0, 1.4, 0.0)
    var mira := jogador.global_position + Vector3(0.0, 1.2, 0.0)
    var direcao := (mira - origem).normalized()
    direcao = (direcao + Vector3(randf_range(-0.06, 0.06), randf_range(-0.04, 0.04), randf_range(-0.06, 0.06))).normalized()
    var params := PhysicsRayQueryParameters3D.create(origem, origem + direcao * ALCANCE_TIRO)
    params.exclude = [get_rid()]
    var resultado := espaco.intersect_ray(params)
    var fim := origem + direcao * ALCANCE_TIRO
    if not resultado.is_empty():
        fim = resultado.position
        var alvo = resultado.collider
        if alvo is Node and alvo.is_in_group("jogador"):
            Controle.dano_player(DANO)
            if Controle.vida <= 0:
                Controle.feed_add(nome_bot + " ABATEU VOCÊ")
    _tracer(origem, fim)
    som_tiro.pitch_scale = randf_range(0.9, 1.1)
    som_tiro.play()

func _tracer(inicio: Vector3, fim: Vector3) -> void:
    var comprimento := inicio.distance_to(fim)
    if comprimento < 0.5:
        return
    var no := Node3D.new()
    get_tree().current_scene.add_child(no)
    no.global_position = (inicio + fim) * 0.5
    no.look_at(fim, Vector3.UP)
    var malha_t := MeshInstance3D.new()
    var caixa := BoxMesh.new()
    caixa.size = Vector3(0.02, 0.02, comprimento)
    malha_t.mesh = caixa
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(1.0, 0.45, 0.3, 0.85)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    malha_t.material_override = mat
    no.add_child(malha_t)
    get_tree().create_timer(0.07).timeout.connect(no.queue_free)
