extends CharacterBody3D
## Bot com estados: PATRULHA -> COMBATE -> pega loot. Mais esperto que o antigo.

const GRAVIDADE := 14.0
const VIDA_MAX := 100
const PATRULHA_VEL := 3.0
const COMBATE_VEL := 4.5
const VISAO := 28.0
const ALCANCE_TIRO := 32.0
const INTERVALO_TIRO := 1.1
const DANO := 9

static var contador := 0

var id := 0
var nome := "Bot"
var vida := VIDA_MAX
var morto := false
var estado := "patrulha"
var destino := Vector3.ZERO
var espera := 0.0
var flash := 0.0
var recarga := 0.0
var skin_idx := 1
var mat_flash: StandardMaterial3D = null
var alvos_visual: Array[MeshInstance3D] = []
var malha: Node3D
var jogador: Node3D
var anim_player: AnimationPlayer = null

func _ready() -> void:
        contador += 1
        id = contador
        nome = "Bot-%02d" % id
        add_to_group("bots")
        skin_idx = 1 + (randi() % 5)
        malha = $Malha
        var inst := Modelos.aplicar(malha, "personagem", 0, 1.8, ".fbx", false)
        if inst != null:
                inst.scale = Vector3.ONE * 0.32
        Modelos.aplicar_skin(malha, skin_idx)
        var aps := malha.find_children("*", "AnimationPlayer", true, false)
        if not aps.is_empty():
                anim_player = aps[0] as AnimationPlayer
                for chave in ["Idle", "Walk"]:
                        var nome := _nome_anim(chave)
                        if nome != "" and anim_player.has_animation(nome):
                                anim_player.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
                _tocar_anim("Idle")
        mat_flash = StandardMaterial3D.new()
        mat_flash.albedo_color = Color(1, 1, 1, 1)
        for m in malha.find_children("*", "MeshInstance3D", true, false):
                alvos_visual.append(m as MeshInstance3D)
        _novo_destino()
        jogador = get_tree().get_first_node_in_group("jogador")

func _novo_destino() -> void:
        ## Anda entre pontos de interesse (próximos de prédios quando possível)
        var cenario := get_tree().get_first_node_in_group("cenario")
        if cenario != null and cenario.has_method("ponto_de_interesse") and randf() < 0.7:
                destino = cenario.ponto_de_interesse()
        else:
                destino = Vector3(randf_range(-140.0, 140.0), 0.0, randf_range(-140.0, 140.0))

func _nome_anim(chave: String) -> String:
        if anim_player == null:
                return ""
        for a in anim_player.get_animation_list():
                if a.contains(chave) and not a.contains("Action"):
                        return a
        return ""

func _tocar_anim(chave: String) -> void:
        if anim_player == null:
                return
        var nome := _nome_anim(chave)
        if nome != "" and anim_player.current_animation != nome:
                anim_player.play(nome)

func receber_dano(qtd: int) -> void:
        if morto:
                return
        vida -= qtd
        estado = "combate"
        flash = 0.1
        if vida <= 0:
                morto = true
                Controle.registrar_abate(nome)
                _tocar_anim("Death")
                for c in get_children():
                        if c is CollisionShape3D:
                                c.set_deferred("disabled", true)
                malha.rotation.x = PI / 2.0
                malha.position.y = -0.5
                _derrubar_loot()

func _derrubar_loot() -> void:
        var cenario := get_tree().get_first_node_in_group("cenario")
        if cenario != null and cenario.has_method("criar_loot"):
                cenario.criar_loot(global_position + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)))

func _physics_process(delta: float) -> void:
        if morto:
                return
        if Controle.estado != 0:
                velocity.x = 0.0
                velocity.z = 0.0
                move_and_slide()
                return
        flash = maxf(0.0, flash - delta)
        for m in alvos_visual:
                if is_instance_valid(m):
                        m.material_override = mat_flash if flash > 0.0 else null
        if not is_on_floor():
                velocity.y -= GRAVIDADE * delta
        recarga = maxf(0.0, recarga - delta)

        if jogador == null:
                jogador = get_tree().get_first_node_in_group("jogador")
                return
        var para_jogador := jogador.global_position - global_position
        var dist := Vector2(para_jogador.x, para_jogador.z).length()

        ## Estado de combate se o jogador está visível e perto
        if Controle.fase == 2 and dist < VISAO and Controle.vida > 0 and Controle.estado == 0:
                estado = "combate"
        else:
                if dist > VISAO * 1.6 and estado == "combate" and Vector2(velocity.x, velocity.z).length() < 0.5:
                        estado = "patrulha"
                        _novo_destino()

        if estado == "combate":
                var dir := para_jogador.normalized()
                malha.rotation.y = atan2(-dir.x, -dir.z)
                if dist > ALCANCE_TIRO * 0.75:
                        velocity.x = dir.x * COMBATE_VEL
                        velocity.z = dir.z * COMBATE_VEL
                else:
                        ## circula o jogador enquanto atira
                        var lateral := Vector3(-dir.z, 0.0, dir.x) * (1.0 if (id % 2 == 0) else -1.0)
                        velocity.x = (dir * 0.25 + lateral).normalized().x * COMBATE_VEL * 0.8
                        velocity.z = (dir * 0.25 + lateral).normalized().z * COMBATE_VEL * 0.8
                if recarga <= 0.0 and dist < ALCANCE_TIRO:
                        recarga = INTERVALO_TIRO * randf_range(0.85, 1.25)
                        _atirar()
        else:
                var plano := Vector3(destino.x - global_position.x, 0.0, destino.z - global_position.z)
                if plano.length() < 1.2:
                        espera -= delta
                        velocity.x = 0.0
                        velocity.z = 0.0
                        if espera <= 0.0:
                                _novo_destino()
                                espera = randf_range(0.4, 1.5)
                else:
                        var dir_andar := plano.normalized()
                        velocity.x = dir_andar.x * PATRULHA_VEL
                        velocity.z = dir_andar.z * PATRULHA_VEL
                        malha.rotation.y = atan2(-dir_andar.x, -dir_andar.z)
                        _tocar_anim("Walk")
                        move_and_slide()
                        return
        move_and_slide()

func _atirar() -> void:
        Som.tocar("tiro_bot", -6.0)
        var espaco := get_world_3d().direct_space_state
        var origem := global_position + Vector3(0.0, 1.4, 0.0)
        var mira := jogador.global_position + Vector3(0.0, 1.2, 0.0)
        var direcao := (mira - origem).normalized()
        var esp := 0.075
        direcao = (direcao + Vector3(randf_range(-esp, esp), randf_range(-esp, esp), randf_range(-esp, esp))).normalized()
        var params := PhysicsRayQueryParameters3D.create(origem, origem + direcao * ALCANCE_TIRO)
        params.exclude = [get_rid()]
        var resultado := espaco.intersect_ray(params)
        if resultado.is_empty():
                return
        var alvo = resultado.collider
        if alvo is Node and alvo.is_in_group("jogador"):
                Controle.dano_player(DANO)
