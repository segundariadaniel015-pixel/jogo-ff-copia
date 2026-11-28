extends CharacterBody3D
## Jogador: aviao -> queda -> chao, com armas reais, skins e sons.

const VELOCIDADE := 6.5
const SPRINT_MULT := 1.4
const FORCA_PULO := 5.5
const GRAVIDADE := 14.0
const SENSIBILIDADE := 0.005
const DIST_CAMERA := 5.0
const ALTURA_PARAQUEDAS := 35.0

var yaw := 0.0
var pitch := -0.22
var recarga_tiro := 0.0
var morto := false
var anim_player: AnimationPlayer = null

@onready var camera: Camera3D = $Camera3D
@onready var malha: Node3D = $Malha
@onready var paraquedas: Node3D = $Paraquedas
@onready var arma_ponto: Node3D = $Malha/ArmaPonto

func _ready() -> void:
        add_to_group("jogador")
        _aplicar_visual()

func _aplicar_visual() -> void:
        var inst := Modelos.aplicar(malha, "personagem", 0, 1.8, ".fbx", false)
        if inst != null:
                inst.scale = Vector3.ONE * 0.32
        Modelos.aplicar_skin(malha, Controle.skin)
        var aps := malha.find_children("*", "AnimationPlayer", true, false)
        if not aps.is_empty():
                anim_player = aps[0] as AnimationPlayer
                for chave in ["Idle", "Walk", "Run"]:
                        var nome := _nome_anim(chave)
                        if nome != "" and anim_player.has_animation(nome):
                                anim_player.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
                _tocar_anim("Idle")
        _equipar_modelo_arma()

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

func _equipar_modelo_arma() -> void:
        var def: Dictionary = Armas.LISTA[Controle.arma_atual]
        Modelos.aplicar_por_nome(arma_ponto, "armas", def["modelo"], float(def["tamanho"]))
        arma_ponto.position = Vector3(0.18, 0.95, -0.28)

func _physics_process(delta: float) -> void:
        if Controle.estado == 1 or Controle.estado == 2:
                if Controle.estado == 2 and not morto:
                        morto = true
                        _tocar_anim("Death")
                        malha.rotation.x = PI / 2.0
                        malha.position.y = -0.5
                velocity.x = 0.0
                velocity.z = 0.0
                if not is_on_floor():
                        velocity.y -= GRAVIDADE * delta
                move_and_slide()
                _atualizar_camera()
                return
        Controle.cam_yaw = yaw
        Controle.posicao_player = global_position
        Controle.altitude = global_position.y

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
                        _tocar_anim("Jump")

        var entrada := Controle.movimento
        var frente := Vector3(-sin(yaw), 0.0, -cos(yaw))
        var direita := Vector3(cos(yaw), 0.0, -sin(yaw))
        var direcao := direita * entrada.x + frente * entrada.y
        if direcao.length() > 1.0:
                direcao = direcao.normalized()
        var vel := VELOCIDADE * (SPRINT_MULT if entrada.length() > 0.92 else 1.0)
        velocity.x = direcao.x * vel
        velocity.z = direcao.z * vel
        if direcao.length() > 0.05:
                malha.rotation.y = lerp_angle(malha.rotation.y, atan2(-direcao.x, -direcao.z), 12.0 * delta)
                _tocar_anim("Run" if entrada.length() > 0.92 else "Walk")
                Som.passo(delta)
        else:
                _tocar_anim("Idle")
        move_and_slide()
        _atualizar_camera()

        _controles_de_arma(delta)
        _dano_zona(delta)

## Recarga, troca de arma, disparo
func _controles_de_arma(delta: float) -> void:
        recarga_tiro = maxf(0.0, recarga_tiro - delta)
        if Controle.recarregando > 0.0:
                Controle.recarregando -= delta
                if Controle.recarregando <= 0.0:
                        _recarregar_fim()
        if Controle.recarregar:
                Controle.recarregar = false
                if Controle.recarregando <= 0.0 and Controle.municoes.get(Controle.arma_atual, 0) < Armas.LISTA[Controle.arma_atual]["municao"] and Controle.municoes_reserva > 0:
                        Controle.recarregando = float(Armas.LISTA[Controle.arma_atual]["recarga"])
        if Controle.trocar_arma:
                Controle.trocar_arma = false
                var idx := Controle.armas_do_jogador.find(Controle.arma_atual)
                if idx >= 0 and Controle.armas_do_jogador.size() > 1:
                        var nova := Controle.armas_do_jogador[(idx + 1) % Controle.armas_do_jogador.size()]
                        Controle.trocar_arma_para(nova)
                        _equipar_modelo_arma()
        if Controle.pegar:
                Controle.pegar = false
                _tentar_pegar()
        if Controle.atirar and recarga_tiro <= 0.0 and Controle.recarregando <= 0.0:
                var def: Dictionary = Armas.LISTA[Controle.arma_atual]
                if int(Controle.municoes.get(Controle.arma_atual, 0)) <= 0:
                        if Controle.municoes_reserva > 0:
                                Controle.recarregando = float(def["recarga"])
                        return
                recarga_tiro = float(def["cadencia"])
                Controle.municoes[Controle.arma_atual] = int(Controle.municoes.get(Controle.arma_atual, 0)) - 1
                _atirar(def)

func _recarregar_fim() -> void:
        var def: Dictionary = Armas.LISTA[Controle.arma_atual]
        var chave := Controle.arma_atual
        var falta := int(def["municao"]) - int(Controle.municoes.get(chave, 0))
        var entra := mini(falta, Controle.municoes_reserva)
        Controle.municoes[chave] = int(Controle.municoes.get(chave, 0)) + entra
        Controle.municoes_reserva -= entra

func _atirar(def: Dictionary) -> void:
        Som.tocar(Controle.arma_atual, -2.0)
        var espaco := get_world_3d().direct_space_state
        var balas := int(def["balas"])
        for i in range(balas):
                var origem := camera.global_position
                var dir := -camera.global_transform.basis.z
                var esp := float(def["dispersao"])
                dir = (dir + Vector3(randf_range(-esp, esp), randf_range(-esp, esp), randf_range(-esp, esp))).normalized()
                var params := PhysicsRayQueryParameters3D.create(origem, origem + dir * float(def["alcance"]))
                params.exclude = [get_rid()]
                var resultado := espaco.intersect_ray(params)
                if resultado.is_empty():
                        continue
                var alvo = resultado.collider
                if alvo is Node and alvo.is_in_group("bots") and alvo.has_method("receber_dano"):
                        alvo.receber_dano(int(def["dano"]))
                        Controle.hit_marker = 0.15
                        Som.tocar("hit", -10.0)

func _tentar_pegar() -> void:
        var melhor: Node3D = null
        var melhor_d := 2.2
        for l in get_tree().get_nodes_in_group("loot"):
                var d := (l as Node3D).global_position.distance_to(global_position)
                if d < melhor_d:
                        melhor_d = d
                        melhor = l
        if melhor != null and melhor.has_method("coletar"):
                melhor.coletar(self)

func _dano_zona(delta: float) -> void:
        if Controle.fora_da_zona:
                Controle.dano_player(maxi(1, int(round(5.0 * delta))))
                Controle.fora_da_zona = false

func _olhar(_delta: float) -> void:
        yaw -= Controle.olhar.x * SENSIBILIDADE
        pitch = clampf(pitch - Controle.olhar.y * SENSIBILIDADE, -1.1, 0.5)
        Controle.olhar = Vector2.ZERO

func _queda(delta: float) -> void:
        _olhar(delta)
        var aberto := global_position.y < ALTURA_PARAQUEDAS
        Controle.paraquedas = aberto
        paraquedas.visible = aberto
        var vel_queda := -4.5 if aberto else -19.0
        var vel_hor := 6.0 if aberto else 10.0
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
        var dist := 14.0 if Controle.fase == 0 else (9.0 if Controle.fase == 1 else DIST_CAMERA)
        var alvo := global_position + Vector3(0.0, 1.6, 0.0)
        var giro := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
        camera.global_position = alvo + giro * Vector3(0.0, 0.0, dist)
        camera.look_at(alvo, Vector3.UP)
