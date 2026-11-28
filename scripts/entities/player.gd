class_name Player extends CharacterBody3D
# Jogador: avião -> queda -> paraquedas -> chão. Controles estilo FF.

var match_ref
var hud
var fxi
var view: CharacterView

var cam_yaw_node: Node3D
var cam_pitch: Node3D
var arm: SpringArm3D
var cam: Camera3D

var state := "plano"  # plano, queda, paraquedas, chao, morto
var hp := 200.0
var hp_max := 200.0
var armor := 0.0
var armor_max := 50.0
var kills := 0
var weapons := [null, null]  # {"id": String, "mag": int}
var slot := 0
var ammo := {"leve": 0, "pesada": 0, "cart": 0}
var meds := {"kit": 1, "band": 2}
var pack_lvl := 0

var aim := false
var crouch := false
var fire_held := false
var shoot_cd := 0.0
var reload_t := 0.0
var reload_w := ""
var heal_t := 0.0
var heal_total := 0.0
var heal_kind := ""

var jump_req := false
var move_in := Vector2.ZERO
var look_acc := Vector2.ZERO
var cam_yaw := 0.0
var cam_pitch_ang := -0.10

var near_pickups := []
var prompt_pickup: Pickup = null
var _desktop := false
var _gun_atual: Node3D = null
var _muzzle: Node3D = null
var _cam_pos_alvo := 1.62

func _ready() -> void:
        add_to_group("player")
        add_to_group("entity")
        collision_layer = 2
        collision_mask = 1
        var cs := CollisionShape3D.new()
        var cap := CapsuleShape3D.new()
        cap.radius = 0.36
        cap.height = 1.7
        cs.shape = cap
        cs.position = Vector3(0, 0.9, 0)
        add_child(cs)
        var skin: Dictionary = Game.SKINS[int(Game.settings["skin"]) % Game.SKINS.size()]
        view = CharacterView.new(skin)
        add_child(view)
        view.set_pack_level(0)
        # Câmera em 3ª pessoa
        cam_yaw_node = Node3D.new()
        cam_yaw_node.position = Vector3(0, 1.62, 0)
        add_child(cam_yaw_node)
        cam_pitch = Node3D.new()
        cam_yaw_node.add_child(cam_pitch)
        arm = SpringArm3D.new()
        arm.spring_length = 4.3
        arm.margin = 0.25
        arm.collision_mask = 1
        arm.add_excluded_object(get_rid())
        cam_pitch.add_child(arm)
        cam = Camera3D.new()
        cam.fov = 75.0
        cam.near = 0.1
        cam.far = 600.0
        arm.add_child(cam)
        cam.make_current()
        _desktop = not OS.has_feature("mobile")

func setup(m, h, fx) -> void:
        match_ref = m
        hud = h
        fxi = fx
        if _desktop:
                Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _exit_tree() -> void:
        if _desktop:
                Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

# ---------- entrada (chamada pelo HUD) ----------

func input_move(v: Vector2) -> void:
        move_in = v

func input_look(d: Vector2) -> void:
        look_acc += d

func input_fire(pressed: bool) -> void:
        fire_held = pressed

func input_aim() -> void:
        aim = not aim
        if hud != null:
                hud.touch.set_botao_ligado("mira", aim)

func input_jump() -> void:
        if state == "plano":
                sair_aviao()
        elif state == "chao" and is_on_floor():
                jump_req = true

func input_crouch() -> void:
        if state == "chao":
                crouch = not crouch
                if hud != null:
                        hud.touch.set_botao_ligado("agachar", crouch)

func input_reload() -> void:
        if state == "chao":
                _recarregar()

func input_heal(kind: String) -> void:
        if state != "chao" or heal_t > 0.0:
                return
        if meds[kind] <= 0:
                hud.feed_msg("SEM " + ("KIT MÉDICO" if kind == "kit" else "BANDAGEM"))
                return
        if hp >= hp_max:
                hud.feed_msg("VIDA CHEIA")
                return
        meds[kind] -= 1
        heal_kind = kind
        heal_total = 3.0 if kind == "kit" else 2.0
        heal_t = heal_total

func input_slot(i: int) -> void:
        if state != "chao":
                return
        slot = i
        _atualizar_gun()

func input_pegar() -> void:
        if prompt_pickup != null and is_instance_valid(prompt_pickup):
                _pegar(prompt_pickup)

# ---------- física ----------

func _physics_process(delta: float) -> void:
        var sens: float = float(Game.settings["sens"])
        var mult := 0.0032 * sens * (0.55 if aim else 1.0)
        cam_yaw -= look_acc.x * mult
        cam_pitch_ang = clampf(cam_pitch_ang - look_acc.y * 0.0024 * sens * (0.55 if aim else 1.0), -1.25, 1.15)
        look_acc = Vector2.ZERO
        if _desktop:
                _input_desktop(delta)

        match state:
                "plano":
                        if match_ref != null and is_instance_valid(match_ref.plane):
                                global_position = match_ref.plane.global_position + Vector3(0, -3.0, 0)
                                velocity = Vector3.ZERO
                                view.state = "plano"
                "queda":
                        velocity.y = maxf(velocity.y - 30.0 * delta, -52.0)
                        var dir := _direcao_input()
                        velocity.x = move_toward(velocity.x, dir.x * 16.0, 30.0 * delta)
                        velocity.z = move_toward(velocity.z, dir.z * 16.0, 30.0 * delta)
                        if _altura_solo() < 42.0:
                                state = "paraquedas"
                                Game.play_3d("chute", global_position)
                "paraquedas":
                        velocity.y = move_toward(velocity.y, -7.5, 14.0 * delta)
                        var dir2 := _direcao_input()
                        velocity.x = move_toward(velocity.x, dir2.x * 10.0, 22.0 * delta)
                        velocity.z = move_toward(velocity.z, dir2.z * 10.0, 22.0 * delta)
                        if is_on_floor() or _altura_solo() < 1.6:
                                _pousar()
                "chao":
                        var fator := 1.0
                        if heal_t > 0.0:
                                fator = 0.55
                        if aim:
                                fator *= 0.62
                        var vel_alvo := 4.6
                        if crouch:
                                vel_alvo = 2.7
                        elif move_in.length() > 0.92 or _run_key():
                                vel_alvo = 6.6
                        var dir3 := _direcao_input() * vel_alvo * fator
                        velocity.x = dir3.x
                        velocity.z = dir3.z
                        velocity.y -= 16.0 * delta
                        if jump_req and is_on_floor():
                                velocity.y = 5.4
                        jump_req = false
                "morto":
                        velocity = Vector3.ZERO
        move_and_slide()
        # Emergência: caiu no mar -> resgatado para a praia
        if state == "queda" or state == "paraquedas":
                if global_position.y < 1.0:
                        var horiz := Vector2(global_position.x, global_position.z)
                        if horiz.length() > 190.0:
                                horiz = horiz.normalized() * 190.0
                        global_position = Vector3(horiz.x, 1.5, horiz.y)
                        _pousar()
        if state == "chao" and global_position.y < -3.0:
                global_position = Vector3(0, 2, 0)
        # Visual
        var vel_h := Vector3(velocity.x, 0, velocity.z).length()
        view.aiming = aim
        view.holding_gun = weapons[slot] != null
        view.animate(delta, vel_h)
        # Combate e timers
        shoot_cd -= delta
        if reload_t > 0.0:
                reload_t -= delta
                if reload_t <= 0.0:
                        _completar_recarga()
        if heal_t > 0.0:
                heal_t -= delta
                if heal_t <= 0.0:
                        hp = minf(hp + (100.0 if heal_kind == "kit" else 30.0), hp_max)
        if fire_held and state == "chao" and reload_t <= 0.0 and heal_t <= 0.0 and shoot_cd <= 0.0:
                _atirar()
        # Prompt de loot
        _atualizar_prompt()

func _input_desktop(_delta: float) -> void:
        if Input.is_key_pressed(KEY_SPACE):
                input_jump()
        if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
                fire_held = true
        if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
                if not aim:
                        input_aim()
        var mv := Vector2.ZERO
        if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
                mv.x -= 1.0
        if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
                mv.x += 1.0
        if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
                mv.y -= 1.0
        if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
                mv.y += 1.0
        if mv != Vector2.ZERO:
                move_in = mv.limit_length(1.0)

func _run_key() -> bool:
        return _desktop and (Input.is_key_pressed(KEY_SHIFT))

func _unhandled_key_input(e: InputEvent) -> void:
        if not _desktop or not (e is InputEventKey) or not e.pressed or e.echo:
                return
        match e.keycode:
                KEY_E:
                        input_pegar()
                KEY_R:
                        input_reload()
                KEY_1:
                        input_slot(0)
                KEY_2:
                        input_slot(1)
                KEY_C:
                        input_crouch()
                KEY_Q:
                        input_heal("kit")
                KEY_F:
                        input_heal("band")
                KEY_ESCAPE:
                        pass

func _unhandled_input(e: InputEvent) -> void:
        if _desktop and e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
                var sens: float = float(Game.settings["sens"])
                cam_yaw -= e.relative.x * 0.0022 * sens
                cam_pitch_ang = clampf(cam_pitch_ang - e.relative.y * 0.0018 * sens, -1.25, 1.15)

func _direcao_input() -> Vector3:
        var mv := move_in
        if mv == Vector2.ZERO:
                return Vector3.ZERO
        var dir := Vector3(mv.x, 0, -mv.y)
        return dir.rotated(Vector3.UP, cam_yaw)

func _altura_solo() -> float:
        var espaco := get_world_3d().direct_space_state
        var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0, -80, 0), 1)
        var res := espaco.intersect_ray(q)
        if res.has("position"):
                return global_position.y - res["position"].y
        return 999.0

func _pousar() -> void:
        state = "chao"
        velocity = Vector3.ZERO
        crouch = false
        Game.play_3d("chute", global_position, -8.0)

func sair_aviao() -> void:
        if state != "plano":
                return
        state = "queda"
        velocity = Vector3(0, -8, 0)
        if hud != null:
                hud.feed_msg("Você saltou do avião!")

# ---------- combate ----------

func def_atual():
        if weapons[slot] == null:
                return null
        return WeaponDefs.get_def(weapons[slot]["id"])

func spread_atual() -> float:
        var d = def_atual()
        var base: float = 1.2 if d == null else float(d["spread"])
        if aim:
                base *= 0.55
        base += vel_h() / 6.5 * 1.1
        if state == "queda" or state == "paraquedas":
                base += 3.0
        return base

func vel_h() -> float:
        return Vector3(velocity.x, 0, velocity.z).length()

func _atirar() -> void:
        if state != "chao":
                return
        var w = weapons[slot]
        if w == null:
                # Soco
                shoot_cd = 0.5
                view.recoil()
                _disparar_raio(2.3, 14, 0.5, false, 1)
                return
        var d = WeaponDefs.get_def(w["id"])
        if w["mag"] <= 0:
                _recarregar()
                return
        w["mag"] -= 1
        shoot_cd = WeaponDefs.intervalo(w["id"])
        view.recoil()
        cam_pitch_ang = clampf(cam_pitch_ang + float(d["recuo"]), -1.25, 1.15)
        Game.play_3d(w["id"], global_position, 0.0)
        _disparar_raio(float(d["alcance"]), float(d["dano"]), deg_to_rad(float(d["spread"])) * 0.5, true, int(d["pellets"]))
        if not bool(d["auto"]):
                fire_held = false
        if w["mag"] <= 0:
                _recarregar()

func _disparar_raio(alcance: float, dano: float, spread_rad: float, tracer := true, pellets := 1) -> void:
        var origem := cam.global_position
        var frente := -cam.global_transform.basis.z
        var up := cam.global_transform.basis.y
        var right := cam.global_transform.basis.x
        var muz_pos := origem + frente * 1.0
        if _gun_atual != null and _muzzle != null:
                muz_pos = _muzzle.global_position
        var espaco := get_world_3d().direct_space_state
        for i in range(pellets):
                var dir := frente.rotated(up, randf_range(-spread_rad, spread_rad)).rotated(right, randf_range(-spread_rad, spread_rad))
                var q := PhysicsRayQueryParameters3D.create(origem, origem + dir * alcance, 1 | 2, [get_rid()])
                var res := espaco.intersect_ray(q)
                var fim := origem + dir * alcance
                if res.has("collider"):
                        fim = res["position"]
                        var col: Object = res["collider"]
                        if col != null and col.is_in_group("entity") and col.has_method("receber_dano"):
                                var head: bool = fim.y > col.global_position.y + 1.42
                                var dmg := dano * (2.0 if head else 1.0)
                                col.receber_dano(dmg, self, dir)
                                if fxi != null:
                                        fxi.spark(fim, Color(0.9, 0.2, 0.15, 0.95), dir * 3.0)
                                if hud != null:
                                        hud.hitmark()
                        else:
                                if fxi != null:
                                        fxi.spark(fim, Color(1.0, 0.75, 0.3, 0.95))
                if tracer and fxi != null:
                        fxi.tracer(muz_pos, fim)
        if fxi != null:
                fxi.spark(muz_pos, Color(1.0, 0.9, 0.45, 1.0))

func _recarregar() -> void:
        var w = weapons[slot]
        if w == null or reload_t > 0.0:
                return
        var d = WeaponDefs.get_def(w["id"])
        var pool: int = int(ammo[d["tipo"]])
        if pool <= 0:
                hud.feed_msg("SEM MUNIÇÃO " + String(WeaponDefs.AMMO_LABEL[d["tipo"]]).to_upper())
                return
        reload_t = float(d["recarga"])
        reload_w = w["id"]
        Game.play_3d("reload", global_position)

func _completar_recarga() -> void:
        var w = weapons[slot]
        if w == null:
                return
        var d = WeaponDefs.get_def(w["id"])
        var falta := int(d["mag"]) - int(w["mag"])
        var toma := mini(falta, int(ammo[d["tipo"]]))
        w["mag"] += toma
        ammo[d["tipo"]] = int(ammo[d["tipo"]]) - toma

func receber_dano(dano: float, atacante, _dir: Vector3) -> void:
        if state == "morto":
                return
        if armor > 0.0:
                var a := minf(armor, dano * 0.5)
                armor -= a
                dano -= a
        hp -= dano
        if hud != null:
                hud.flash_dano()
        if hp <= 0.0:
                morrer(atacante)

func add_kill(nome_vitima: String) -> void:
        kills += 1
        if hud != null:
                hud.killmark()
                hud.feed_msg("Você eliminou %s" % nome_vitima)
        Game.play_ui("kill")

func morrer(_atacante) -> void:
        if state == "morto":
                return
        state = "morto"
        view.die_pose()
        set_collision_layer_value(2, false)
        fire_held = false
        if match_ref != null:
                match_ref.on_player_morreu()

# ---------- loot ----------

func notify_pickup(p: Pickup, entrou: bool) -> void:
        if entrou:
                if not near_pickups.has(p):
                        near_pickups.append(p)
        else:
                near_pickups.erase(p)

func _atualizar_prompt() -> void:
        prompt_pickup = null
        var melhor := 999.0
        for p in near_pickups:
                if is_instance_valid(p):
                        var d: float = global_position.distance_to(p.global_position)
                        if d < melhor:
                                melhor = d
                                prompt_pickup = p
        for p in near_pickups.duplicate():
                if not is_instance_valid(p):
                        near_pickups.erase(p)

func _pegar(p: Pickup) -> void:
        match p.kind:
                "arma":
                        var novo := {"id": p.weapon_id, "mag": int(WeaponDefs.get_def(p.weapon_id)["mag"])}
                        var idx := slot
                        if weapons[0] == null:
                                idx = 0
                        elif weapons[1] == null:
                                idx = 1
                        var antigo = weapons[idx]
                        if antigo != null:
                                Game.play_3d("click", global_position)
                                match_ref.loot.soltar_arma(global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), antigo["id"])
                        weapons[idx] = novo
                        slot = idx
                        _atualizar_gun()
                "municao":
                        var cap := cap_ammo(p.ammo_tipo)
                        if int(ammo[p.ammo_tipo]) >= cap:
                                hud.feed_msg("MOCHILA CHEIA DE MUNIÇÃO")
                                return
                        ammo[p.ammo_tipo] = mini(int(ammo[p.ammo_tipo]) + p.ammo_qtd, cap)
                "kit":
                        var capk := 1 + pack_lvl
                        if int(meds["kit"]) >= capk:
                                hud.feed_msg("SEM ESPAÇO PARA KIT")
                                return
                        meds["kit"] = mini(int(meds["kit"]) + 1, capk)
                "bandagem":
                        var capb := 2 + pack_lvl * 2
                        if int(meds["band"]) >= capb:
                                hud.feed_msg("SEM ESPAÇO PARA BANDAGEM")
                                return
                        meds["band"] = mini(int(meds["band"]) + p.ammo_qtd, capb)
                "colete":
                        armor = armor_max
                        view.set_vest(true)
                "mochila":
                        if p.nivel > pack_lvl:
                                pack_lvl = p.nivel
                                view.set_pack_level(pack_lvl)
                        else:
                                Game.play_3d("click", global_position)
        p.queue_free()
        Game.play_3d("pickup", global_position)
        near_pickups.erase(p)

func cap_ammo(tipo: String) -> int:
        var base: int = {"leve": 30, "pesada": 20, "cart": 8}[tipo]
        var extra: int = {"leve": 40, "pesada": 25, "cart": 10}[tipo]
        return base + extra * pack_lvl

func _atualizar_gun() -> void:
        if _gun_atual != null:
                _gun_atual.queue_free()
                _gun_atual = null
                _muzzle = null
        var w = weapons[slot]
        if w != null:
                _gun_atual = WeaponDefs.mesh_for(w["id"])
                view.set_gun(_gun_atual)
                _muzzle = _gun_atual.get_node_or_null("Muzzle")
        else:
                view.set_gun(null)

func nome_exibicao() -> String:
        return "Você"
