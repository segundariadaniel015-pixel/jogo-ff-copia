class_name Bot extends CharacterBody3D
# Bot inimigo: salta do avião, coleta loot, patrulha a zona e ataca
# o jogador e outros bots. A IA simples por máquina de estados.

var match_ref
var fxi
var view: CharacterView
var nome := "Bot"
var hp := 180.0
var state := "plano"  # plano, queda, paraquedas, chao, morto
var eject_t := 0.5
var alvo_pos := Vector3.ZERO
var alvo_entidade: Node3D = null

var weapon_id := ""
var mag := 0
var loots_feitos := 0
var sub_estado := "loot"
var _sub_t := 0.0
var _spot_t := 0.0
var _shot_t := 0.0
var _burst := 0
var _burst_pausa := 0.0
var _recarga_t := 0.0
var _desvio_t := 0.0
var _desvio_ang := 0.0
var _vel_base := 4.4
var _cura_t := 0.0
var _tick := 0.0

func _altura_solo() -> float:
        var espaco := get_world_3d().direct_space_state
        var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0, -80, 0), 1)
        var res := espaco.intersect_ray(q)
        if res.has("position"):
                return global_position.y - res["position"].y
        return 999.0

func _ready() -> void:
        add_to_group("entity")
        add_to_group("bot")
        collision_layer = 2
        collision_mask = 1
        var cs := CollisionShape3D.new()
        var cap := CapsuleShape3D.new()
        cap.radius = 0.36
        cap.height = 1.7
        cs.shape = cap
        cs.position = Vector3(0, 0.9, 0)
        add_child(cs)
        var skin: Dictionary = Game.SKINS[randi() % Game.SKINS.size()]
        view = CharacterView.new(skin)
        add_child(view)
        view.set_nome(nome)
        _vel_base = randf_range(4.0, 4.8)
        _spot_t = randf_range(0.0, 0.35)

func setup(m, fx) -> void:
        match_ref = m
        fxi = fx

func set_eject(t: float, alvo: Vector3) -> void:
        eject_t = t
        alvo_pos = alvo

# ---------- estados ----------

func ejetar() -> void:
        if state != "plano":
                return
        state = "queda"
        velocity = Vector3(0, -8, 0)

func _physics_process(delta: float) -> void:
        if state == "morto":
                return
        _tick += delta
        match state:
                "plano":
                        if match_ref != null and is_instance_valid(match_ref.plane):
                                global_position = match_ref.plane.global_position + Vector3(0, -3.0, 0)
                                velocity = Vector3.ZERO
                                view.state = "plano"
                                if match_ref.plane.t >= eject_t:
                                        ejetar()
                "queda":
                        velocity.y = maxf(velocity.y - 30.0 * delta, -52.0)
                        var d := Vector3(alvo_pos.x - global_position.x, 0, alvo_pos.z - global_position.z)
                        if d.length() > 1.0:
                                d = d.normalized()
                                velocity.x = move_toward(velocity.x, d.x * 15.0, 26.0 * delta)
                                velocity.z = move_toward(velocity.z, d.z * 15.0, 26.0 * delta)
                        if _altura_solo() < 45.0:
                                state = "paraquedas"
                "paraquedas":
                        velocity.y = move_toward(velocity.y, -7.5, 14.0 * delta)
                        var d2 := Vector3(alvo_pos.x - global_position.x, 0, alvo_pos.z - global_position.z)
                        if d2.length() > 1.5:
                                d2 = d2.normalized()
                                velocity.x = move_toward(velocity.x, d2.x * 9.0, 20.0 * delta)
                                velocity.z = move_toward(velocity.z, d2.z * 9.0, 20.0 * delta)
                        if is_on_floor() or _altura_solo() < 1.6:
                                state = "chao"
                                velocity = Vector3.ZERO
                                _pousou()
                "chao":
                        _pensa(delta)
        # Visual
        var vel_h := Vector3(velocity.x, 0, velocity.z).length()
        view.state = ("plano" if state == "plano" else ("queda" if state == "queda" else ("paraquedas" if state == "paraquedas" else "chao")))
        view.holding_gun = weapon_id != ""
        view.animate(delta, vel_h)
        # Emergência: caiu no mar -> volta para a ilha
        if state == "queda" or state == "paraquedas":
                if global_position.y < 1.0:
                        var hor := Vector2(global_position.x, global_position.z)
                        if hor.length() > 190.0:
                                hor = hor.normalized() * 190.0
                        global_position = Vector3(hor.x, 1.5, hor.y)
                        state = "chao"
                        velocity = Vector3.ZERO
                        _pousou()
        # Nome só aparece perto
        if match_ref != null and match_ref.player != null:
                view.name_tag.visible = global_position.distance_to(match_ref.player.global_position) < 45.0

func _pousou() -> void:
        sub_estado = "loot"
        _sub_t = 0.0
        _escolher_loot()

# ---------- IA no chão ----------

func _pensa(delta: float) -> void:
        if _recarga_t > 0.0:
                _recarga_t -= delta
        if _cura_t > 0.0:
                _cura_t -= delta
                if _cura_t <= 0.0:
                        hp = minf(hp + 60.0, 180.0)
        # Zona
        var fora: bool = match_ref.zone.ativa and match_ref.zone.fora_da_zona(global_position)
        # Procurar inimigo
        _spot_t -= delta
        if _spot_t <= 0.0:
                _spot_t = 0.35
                _procurar_alvo()
        # Atirar
        _shot_t -= delta
        if alvo_entidade != null and is_instance_valid(alvo_entidade) and _recarga_t <= 0.0:
                _lutar(delta)
                return
        elif alvo_entidade == null:
                # Medicar se ferido
                if hp < 90.0 and _cura_t <= 0.0 and randf() < 0.01:
                        _cura_t = 3.0
                # Mover
                if fora:
                        sub_estado = "zona"
                        alvo_pos = match_ref.zone.center + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))
                match sub_estado:
                        "loot":
                                _andar_para(alvo_pos, delta, 5.0)
                                if global_position.distance_to(alvo_pos) < 2.0:
                                        _sub_t -= delta
                                        if _sub_t <= 0.0:
                                                loots_feitos += 1
                                                if loots_feitos >= 2 or weapon_id != "":
                                                        sub_estado = "roam"
                                                        _novo_ponto_roam()
                                                else:
                                                        if weapon_id == "":
                                                                weapon_id = ["pistola", "smg", "shotgun", "rifle"][randi() % 4]
                                                                mag = int(WeaponDefs.get_def(weapon_id)["mag"])
                                                        _escolher_loot()
                        "roam":
                                _andar_para(alvo_pos, delta, _vel_base)
                                if global_position.distance_to(alvo_pos) < 2.5:
                                        _sub_t -= delta
                                        if _sub_t <= 0.0:
                                                _novo_ponto_roam()
                        "zona":
                                _andar_para(alvo_pos, delta, 5.6)
                                if not fora:
                                        sub_estado = "roam"
                                        _novo_ponto_roam()

func _escolher_loot() -> void:
        var melhor := Vector3.ZERO
        var melhor_d := 9999.0
        var achou := false
        for p in match_ref.loot.pickups:
                if is_instance_valid(p):
                        var d: float = global_position.distance_to(p.global_position)
                        if d < 45.0 and d < melhor_d:
                                melhor_d = d
                                melhor = p.global_position
                                achou = true
        if achou:
                alvo_pos = melhor
                _sub_t = 1.1
        else:
                sub_estado = "roam"
                _novo_ponto_roam()

func _novo_ponto_roam() -> void:
        var zona: Zone = match_ref.zone
        var ang := randf_range(0, TAU)
        var r := sqrt(randf()) * maxf(zona.radius - 8.0, 6.0)
        alvo_pos = zona.center + Vector3(cos(ang) * r, 0, sin(ang) * r)
        _sub_t = randf_range(4.0, 9.0)

func _andar_para(destino: Vector3, delta: float, vel: float) -> void:
        var dir := Vector3(destino.x - global_position.x, 0, destino.z - global_position.z)
        if dir.length() < 0.2:
                velocity.x = 0
                velocity.z = 0
                return
        dir = dir.normalized()
        # Desvio de obstáculo
        if _desvio_t > 0.0:
                _desvio_t -= delta
                dir = dir.rotated(Vector3.UP, _desvio_ang)
        else:
                var espaco := get_world_3d().direct_space_state
                var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.8, 0), global_position + Vector3(0, 0.8, 0) + dir * 1.8, 1)
                var res := espaco.intersect_ray(q)
                if res.has("collider"):
                        _desvio_t = 0.7
                        _desvio_ang = (PI * 0.5) * (1.0 if randf() < 0.5 else -1.0)
        velocity.x = dir.x * vel
        velocity.z = dir.z * vel
        velocity.y -= 16.0 * delta
        move_and_slide()
        # Olhar na direção do movimento
        cam_yaw()

func cam_yaw() -> void:
        var yaw := atan2(velocity.x, velocity.z)
        if velocity.length() > 0.5:
                view.rotation.y = lerp_angle(view.rotation.y, yaw + PI, 0.15)

func _procurar_alvo() -> void:
        var melhor: Node3D = null
        var melhor_d := 70.0
        var eu := global_position
        for ent in get_tree().get_nodes_in_group("entity"):
                if ent == self or ent.state != "chao" or not is_instance_valid(ent):
                        continue
                var d: float = eu.distance_to(ent.global_position)
                if d < melhor_d:
                        # vantagem para o jogador (mais interessante)
                        if ent.is_in_group("player"):
                                d *= 0.8
                        if d < melhor_d and _los_livre(ent):
                                melhor_d = d
                                melhor = ent
        if melhor != alvo_entidade:
                alvo_entidade = melhor
                _burst = 0

func _los_livre(alvo: Node3D) -> bool:
        var espaco := get_world_3d().direct_space_state
        var de := global_position + Vector3(0, 1.5, 0)
        var ate := alvo.global_position + Vector3(0, 1.2, 0)
        var q := PhysicsRayQueryParameters3D.create(de, ate, 1, [get_rid()])
        var res := espaco.intersect_ray(q)
        return not res.has("collider")

func _lutar(delta: float) -> void:
        if weapon_id == "":
                weapon_id = "pistola"
                mag = 12
        var alvo = alvo_entidade
        if alvo == null or not is_instance_valid(alvo) or alvo.state == "morto":
                alvo_entidade = null
                return
        var dist := global_position.distance_to(alvo.global_position)
        var d = WeaponDefs.get_def(weapon_id)
        var alcance_max: float = float(d["alcance"])
        var fora_zona: bool = match_ref.zone.ativa and match_ref.zone.fora_da_zona(global_position)
        var visivel := _los_livre(alvo)
        if fora_zona and dist > 15.0:
                # Prioriza entrar na zona
                alvo_entidade = null
                return
        var dir_para: Vector3 = alvo.global_position - global_position
        dir_para.y = 0
        dir_para = dir_para.normalized()
        # Orienta o corpo para o alvo
        view.rotation.y = lerp_angle(view.rotation.y, atan2(dir_para.x, dir_para.z) + PI, 0.2)
        var vel := 0.0
        if not visivel or dist > alcance_max * 0.75:
                vel = 5.4
                velocity.x = dir_para.x * vel
                velocity.z = dir_para.z * vel
        else:
                # Strafe lateral
                var strafe: Vector3 = dir_para.cross(Vector3.UP) * sin(_tick * 2.2)
                velocity.x = strafe.x * 3.2
                velocity.z = strafe.z * 3.2
        velocity.y -= 16.0 * delta
        move_and_slide()
        # Atirar em rajadas
        if visivel and dist < alcance_max and _shot_t <= 0.0 and _recarga_t <= 0.0:
                if _burst <= 0:
                        _burst = randi_range(3, 6)
                        _burst_pausa = randf_range(0.6, 1.3)
                if _burst > 0:
                        _atirar_bot(alvo, d)
                        _burst -= 1
                        _shot_t = WeaponDefs.intervalo(weapon_id) * 1.4
                        if _burst == 0:
                                _shot_t = _burst_pausa
        if mag <= 0:
                _recarga_t = 2.4
                mag = int(d["mag"])

func _atirar_bot(alvo, d) -> void:
        if mag <= 0:
                return
        mag -= 1
        var de := global_position + Vector3(0, 1.45, 0)
        var ate: Vector3 = alvo.global_position + Vector3(0, 1.1, 0)
        var dir: Vector3 = (ate - de).normalized()
        var erro := deg_to_rad(randf_range(2.0, 5.5) + dist_para(alvo) * 0.03)
        dir = dir.rotated(Vector3.UP, randf_range(-erro, erro)).rotated(Vector3(1, 0, 0), randf_range(-erro, erro))
        var espaco := get_world_3d().direct_space_state
        var q := PhysicsRayQueryParameters3D.create(de, de + dir * float(d["alcance"]), 1 | 2, [get_rid()])
        var res := espaco.intersect_ray(q)
        var fim := de + dir * float(d["alcance"])
        if res.has("collider"):
                fim = res["position"]
                var col: Object = res["collider"]
                if col != null and col.is_in_group("entity") and col.has_method("receber_dano"):
                        col.receber_dano(float(d["dano"]), self, dir)
                        if fxi != null:
                                fxi.spark(fim, Color(0.9, 0.2, 0.15, 0.95))
                else:
                        if fxi != null:
                                fxi.spark(fim, Color(1.0, 0.75, 0.3, 0.95))
        if fxi != null:
                fxi.tracer(de, fim)
        Game.play_3d(weapon_id, global_position)

func dist_para(alvo) -> float:
        return global_position.distance_to(alvo.global_position)

func receber_dano(dano: float, atacante, _dir: Vector3) -> void:
        if state == "morto":
                return
        hp -= dano
        # Revida quem atacou
        if atacante != null and is_instance_valid(atacante) and atacante.is_in_group("entity"):
                alvo_entidade = atacante
                if hp < 55.0 and randf() < 0.5:
                        _cura_t = 3.0
        if hp <= 0.0:
                morrer(atacante)

func morrer(atacante) -> void:
        if state == "morto":
                return
        state = "morto"
        view.die_pose()
        set_collision_layer_value(2, false)
        # Dropa a arma
        if weapon_id != "" and match_ref != null:
                match_ref.loot.soltar_arma(global_position, weapon_id)
        if atacante != null and is_instance_valid(atacante) and atacante.is_in_group("player"):
                atacante.add_kill(nome)
        elif match_ref != null:
                match_ref.feed_erro(nome, atacante)
