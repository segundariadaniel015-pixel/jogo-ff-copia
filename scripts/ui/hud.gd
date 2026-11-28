class_name HUD extends Control
# HUD estilo Free Fire: bússola, VIVOS/ABATE, minimapa, kill feed,
# barra de vida 200, alavanca + botões de toque, fim de partida.

var touch: TouchUI
var player: Player
var match_ref

var _feed := []  # {txt, t}
var _hit_t := 0.0
var _kill_t := 0.0
var _dmg_t := 0.0
var _zone_msg := ""
var _zone_msg_t := 0.0
var _ping := 32
var _ping_t := 0.0
var _fim_on := false
var _fim_data := {}
var _t := 0.0

func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_preset(Control.PRESET_FULL_RECT)
        touch = TouchUI.new()
        add_child(touch)
        touch.btn.connect(_on_btn)
        touch.move_vec.connect(_on_move)
        touch.look_delta.connect(_on_look)
        # Botões de combate
        touch.add_botao("fogo", Vector2(0.868, 0.72), {"kind": "circle", "raio": 54.0, "label": "FOGO", "escala_txt": 17.0})
        touch.add_botao("mira", Vector2(0.755, 0.55), {"kind": "circle", "raio": 27.0, "label": "MIRA", "escala_txt": 13.0})
        touch.add_botao("salto", Vector2(0.945, 0.40), {"kind": "circle", "raio": 27.0, "label": "SALTO", "escala_txt": 13.0})
        touch.add_botao("agachar", Vector2(0.945, 0.585), {"kind": "circle", "raio": 23.0, "label": "AGA", "escala_txt": 12.0})
        touch.add_botao("recarregar", Vector2(0.755, 0.70), {"kind": "circle", "raio": 23.0, "label": "REC", "escala_txt": 12.0})
        touch.add_botao("kit", Vector2(0.215, 0.865), {"kind": "circle", "raio": 20.0, "label": "KIT", "sub": "x1", "escala_txt": 12.0})
        touch.add_botao("band", Vector2(0.305, 0.885), {"kind": "circle", "raio": 17.0, "label": "BAND", "sub": "x2", "escala_txt": 10.0})
        touch.add_botao("slot0", Vector2(0.545, 0.795), {"kind": "rect", "tam": Vector2(112, 46), "label": "1", "sub": ""})
        touch.add_botao("slot1", Vector2(0.675, 0.795), {"kind": "rect", "tam": Vector2(112, 46), "label": "2", "sub": ""})
        touch.add_botao("pegar", Vector2(0.5, 0.60), {"kind": "rect", "tam": Vector2(260, 42), "label": "PEGAR", "escala_txt": 15.0, "centrado": true, "visivel": false})
        touch.add_botao("saltar", Vector2(0.5, 0.74), {"kind": "rect", "tam": Vector2(250, 50), "label": "SALTAR DO AVIÃO", "escala_txt": 15.0, "centrado": true, "visivel": false})
        touch.add_botao("fim1", Vector2(0.5, 0.60), {"kind": "rect", "tam": Vector2(250, 48), "label": "JOGAR DE NOVO", "escala_txt": 16.0, "centrado": true, "visivel": false})
        touch.add_botao("fim2", Vector2(0.5, 0.70), {"kind": "rect", "tam": Vector2(250, 44), "label": "MENU PRINCIPAL", "escala_txt": 14.0, "centrado": true, "visivel": false})

func setup(p: Player, m) -> void:
        player = p
        match_ref = m

# ---------- sinais ----------

func _on_move(v: Vector2) -> void:
        if player != null:
                player.input_move(v)

func _on_look(d: Vector2) -> void:
        if player != null:
                player.input_look(d)

func _on_btn(id: String, pressed: bool) -> void:
        if player == null:
                return
        match id:
                "fogo":
                        player.input_fire(pressed)
                        return
                _:
                        if not pressed:
                                return
        match id:
                "mira":
                        player.input_aim()
                "salto", "saltar":
                        player.input_jump()
                "agachar":
                        player.input_crouch()
                "recarregar":
                        player.input_reload()
                "kit":
                        player.input_heal("kit")
                "band":
                        player.input_heal("band")
                "slot0":
                        player.input_slot(0)
                "slot1":
                        player.input_slot(1)
                "pegar":
                        player.input_pegar()
                "fim1":
                        Game.play_ui("click")
                        match_ref.reiniciar()
                "fim2":
                        Game.play_ui("click")
                        match_ref.ir_menu()
                _:
                        pass

# ---------- mensagens / efeitos ----------

func feed_msg(txt: String) -> void:
        _feed.push_front({"txt": txt, "t": 4.5})
        if _feed.size() > 5:
                _feed.resize(5)

func hitmark() -> void:
        _hit_t = 0.14

func killmark() -> void:
        _kill_t = 0.30

func flash_dano() -> void:
        _dmg_t = 0.6

func aviso_zona(txt: String) -> void:
        _zone_msg = txt
        _zone_msg_t = 3.5

func mostrar_fim(win: bool, place: int, kills: int, tempo: float, total: int) -> void:
        _fim_on = true
        _fim_data = {"win": win, "place": place, "kills": kills, "tempo": tempo, "total": total}

# ---------- atualização ----------

func _process(delta: float) -> void:
        _t += delta
        queue_redraw()
        _hit_t = maxf(_hit_t - delta, 0.0)
        _kill_t = maxf(_kill_t - delta, 0.0)
        _dmg_t = maxf(_dmg_t - delta, 0.0)
        _zone_msg_t = maxf(_zone_msg_t - delta, 0.0)
        _ping_t -= delta
        if _ping_t <= 0.0:
                _ping_t = 2.0
                _ping = randi_range(24, 48)
        for e in _feed:
                e["t"] -= delta
        _feed = _feed.filter(func(e): return e["t"] > 0.0)
        if player == null:
                return
        var em_jogo: bool = player.state == "chao" and match_ref.fase != "fim"
        # Visibilidade dos botões
        touch.set_botao_visivel("fogo", em_jogo)
        touch.set_botao_visivel("mira", em_jogo)
        touch.set_botao_visivel("salto", em_jogo)
        touch.set_botao_visivel("agachar", em_jogo)
        touch.set_botao_visivel("recarregar", em_jogo)
        touch.set_botao_visivel("kit", em_jogo)
        touch.set_botao_visivel("band", em_jogo)
        touch.set_botao_visivel("slot0", em_jogo)
        touch.set_botao_visivel("slot1", em_jogo)
        touch.set_botao_visivel("pegar", em_jogo and player.prompt_pickup != null)
        touch.set_botao_visivel("saltar", player.state == "plano" and match_ref.fase != "fim")
        touch.set_botao_visivel("fim1", _fim_on)
        touch.set_botao_visivel("fim2", _fim_on)
        # Labels
        touch.set_botao_label("kit", "KIT", "x%d" % int(player.meds["kit"]))
        touch.set_botao_label("band", "BAND", "x%d" % int(player.meds["band"]))
        for i in range(2):
                var w = player.weapons[i]
                var nm := str(i + 1)
                var sub := ""
                if w != null:
                        var d = WeaponDefs.get_def(w["id"])
                        nm = "%d %s" % [i + 1, d["curto"]]
                        sub = "%d/%d" % [int(w["mag"]), int(player.ammo[d["tipo"]])]
                else:
                        nm = "%d —" % (i + 1)
                touch.set_botao_label("slot%d" % i, nm, sub)
        if player.prompt_pickup != null and is_instance_valid(player.prompt_pickup):
                touch.set_botao_label("pegar", "PEGAR — " + player.prompt_pickup.label())

func _font() -> Font:
        return ThemeDB.fallback_font

func _txt_c(f: Font, txt: String, centro: Vector2, tam: float, cor: Color) -> void:
        var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam)).x
        draw_string(f, Vector2(centro.x - w * 0.5, centro.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), cor)

func _txt_d(f: Font, txt: String, pos: Vector2, tam: float, cor: Color) -> void:
        draw_string(f, pos + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), Color(0, 0, 0, cor.a * 0.7))
        draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), cor)

# ---------- desenho ----------

func _draw() -> void:
        if match_ref == null:
                return
        var s := get_viewport_rect().size
        var f := _font()
        if match_ref.fase == "lobby":
                draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.05, 0.08, 0.75), true)
                _txt_c(f, "BUSCANDO PARTIDA" + ".".repeat(1 + int(_t * 2.0) % 3), Vector2(s.x * 0.5, s.y * 0.42), 30, Color(1, 1, 1, 0.95))
                _txt_c(f, "RANQUEADA — SOLO 1/%d" % match_ref.total, Vector2(s.x * 0.5, s.y * 0.42 + 34), 16, Color(0.97, 0.80, 0.25))
                draw_arc(Vector2(s.x * 0.5, s.y * 0.52), 16, _t * 5.0, _t * 5.0 + 4.0, 20, Color(0.97, 0.80, 0.25, 0.9), 3.0, true)
                return
        # Painel de modo (topo esquerda)
        draw_rect(Rect2(12, 10, 260, 56), Color(0.05, 0.07, 0.10, 0.45), true)
        _txt_d(f, "RANQUEADA — SOLO 1/%d" % match_ref.total, Vector2(22, 32), 14, Color(1, 1, 1, 0.92))
        var tempo: float = match_ref.tempo_partida
        _txt_d(f, "%02d:%02d   PING %dms" % [int(tempo) / 60, int(tempo) % 60, _ping], Vector2(22, 54), 12, Color(1, 1, 1, 0.55))
        # Bússola (topo centro)
        if player != null and player.state != "morto":
                _bussola(f, s)
        # VIVOS / ABATE (topo direita)
        draw_rect(Rect2(s.x - 152, 10, 140, 66), Color(0.05, 0.07, 0.10, 0.45), true)
        _txt_d(f, "VIVOS %02d" % match_ref.vivos_total(), Vector2(s.x - 142, 32), 15, Color(0.55, 0.95, 0.6))
        _txt_d(f, "ABATE %02d" % (player.kills if player != null else 0), Vector2(s.x - 142, 54), 15, Color(0.99, 0.75, 0.3))
        _txt_d(f, "%d/%d" % [match_ref.total, match_ref.total], Vector2(s.x - 60, 54), 12, Color(1, 1, 1, 0.4))
        # Minimapa
        _minimapa(f, s)
        # Kill feed (abaixo do minimapa)
        var fy := 268.0
        for e in _feed:
                var a := clampf(e["t"] / 1.0, 0.0, 1.0)
                var txt: String = e["txt"]
                var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
                draw_string(f, Vector2(s.x - 16 - w + 1, fy + 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0, 0, 0, a * 0.8))
                draw_string(f, Vector2(s.x - 16 - w, fy), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, a * 0.95))
                fy += 20.0
        if player == null:
                return
        # Mensagem da zona
        var fora: bool = match_ref.zone.ativa and match_ref.zone.fora_da_zona(player.global_position)
        if fora and player.state == "chao":
                if fmod(_t, 0.8) < 0.5:
                        _txt_c(f, "VOCÊ ESTÁ FORA DA ZONA — CORRA PARA O CÍRCULO!", Vector2(s.x * 0.5, 58), 15, Color(1, 0.35, 0.3))
        elif _zone_msg_t > 0.0:
                _txt_c(f, _zone_msg, Vector2(s.x * 0.5, 58), 15, Color(1, 1, 1, clampf(_zone_msg_t, 0.0, 1.0)))
        elif player.state == "plano":
                _txt_c(f, "Deslize na tela para olhar — toque em SALTAR DO AVIÃO", Vector2(s.x * 0.5, 58), 14, Color(1, 1, 1, 0.85))
        elif player.state == "queda":
                _txt_c(f, "QUEDA LIVRE — o paraquedas abre sozinho", Vector2(s.x * 0.5, 58), 14, Color(1, 1, 1, 0.8))
        # Vida / colete / itens (base esquerda)
        _barra_vida(f, s)
        # Mira
        if player.state == "chao" and not _fim_on:
                _mira(f, s)
        # Barra de cura
        if player.heal_t > 0.0:
                var prog := 1.0 - player.heal_t / maxf(player.heal_total, 0.01)
                var bar := Rect2(s.x * 0.5 - 100, s.y - 130, 200, 10)
                draw_rect(bar, Color(0, 0, 0, 0.5), true)
                draw_rect(Rect2(bar.position, Vector2(bar.size.x * prog, bar.size.y)), Color(0.45, 0.85, 0.5), true)
                _txt_c(f, "USANDO %s..." % ("KIT MÉDICO" if player.heal_kind == "kit" else "BANDAGEM"), Vector2(s.x * 0.5, s.y - 136), 12, Color(1, 1, 1, 0.85))
        # Luneta da sniper
        var def_atual = player.def_atual()
        if player.aim and def_atual != null and float(def_atual["zoom"]) > 0.0 and player.state == "chao":
                _luneta(f, s)
        # Flash de dano
        if _dmg_t > 0.0:
                draw_rect(Rect2(Vector2.ZERO, s), Color(0.85, 0.1, 0.1, _dmg_t * 0.35), true)
        # Fim de partida
        if _fim_on:
                _tela_fim(f, s)
        # Versão
        _txt_c(f, "FF LITE v2.0", Vector2(s.x - 52, s.y - 10), 11, Color(1, 1, 1, 0.35))

func _bussola(f: Font, s: Vector2) -> void:
        var cx := s.x * 0.5
        var larg := 340.0
        draw_rect(Rect2(cx - larg * 0.5, 8, larg, 30), Color(0.05, 0.07, 0.10, 0.45), true)
        var heading := fposmod(rad_to_deg(-player.cam_yaw), 360.0)
        var rotulos := {0.0: "N", 45.0: "NE", 90.0: "E", 135.0: "SE", 180.0: "S", 225.0: "SW", 270.0: "W", 315.0: "NW"}
        for deg in range(0, 360, 15):
                var rel := fposmod(deg - heading + 180.0, 360.0) - 180.0
                if absf(rel) > 70.0:
                        continue
                var x := cx + rel * (larg * 0.5 / 70.0)
                var cor := Color(1, 1, 1, 0.75)
                if rotulos.has(float(deg)):
                        _txt_c(f, rotulos[float(deg)], Vector2(x, 27), 13, Color(1, 1, 1, 0.95))
                else:
                        draw_line(Vector2(x, 12), Vector2(x, 18), cor, 1.5)
        draw_polygon(PackedVector2Array([Vector2(cx, 40), Vector2(cx - 6, 32), Vector2(cx + 6, 32)]), PackedColorArray([Color(0.97, 0.80, 0.25)]))
        _txt_c(f, "%03d" % int(heading), Vector2(cx, 16), 11, Color(0.97, 0.80, 0.25, 0.9))

func _minimapa(f: Font, s: Vector2) -> void:
        var tam := 148.0
        var pos := Vector2(s.x - 162, 92)
        var esc := tam / 440.0
        draw_rect(Rect2(pos, Vector2(tam, tam)), Color(0.06, 0.10, 0.08, 0.6), true)
        var centro := pos + Vector2(tam * 0.5, tam * 0.5)
        # Estradas
        for r in match_ref.map.roads:
                var a: Vector2 = centro + (r[0] as Vector2) * esc
                var b: Vector2 = centro + (r[1] as Vector2) * esc
                draw_line(a, b, Color(0.8, 0.8, 0.8, 0.35), 2.0)
        # POIs
        for p in match_ref.map.pois:
                var pp: Vector2 = centro + (p["pos"] as Vector2) * esc
                draw_circle(pp, 2.5, Color(1, 1, 1, 0.85))
        # Zona
        var zona: Zone = match_ref.zone
        if zona.ativa:
                var cz := centro + Vector2(zona.center.x, zona.center.z) * esc
                draw_arc(cz, maxf(zona.radius * esc, 2.0), 0, TAU, 48, Color(1, 1, 1, 0.9), 1.8, true)
                draw_arc(cz, maxf(zona.target_radius * esc, 2.0), 0, TAU, 48, Color(1, 1, 1, 0.35), 1.2, true)
        # Linha do avião
        if match_ref.fase == "aviao" or (player != null and player.state == "plano"):
                var p0 := centro + Vector2(match_ref.plane.p0.x, match_ref.plane.p0.z) * esc
                var p1 := centro + Vector2(match_ref.plane.p1.x, match_ref.plane.p1.z) * esc
                draw_line(p0, p1, Color(1, 0.3, 0.25, 0.7), 2.0)
                var pp2 := centro + Vector2(match_ref.plane.global_position.x, match_ref.plane.global_position.z) * esc
                draw_circle(pp2, 3.5, Color(1, 0.3, 0.25, 0.95))
        # Jogador
        if player != null:
                var pj := centro + Vector2(player.global_position.x, player.global_position.z) * esc
                pj = Vector2(clampf(pj.x, pos.x + 4, pos.x + tam - 4), clampf(pj.y, pos.y + 4, pos.y + tam - 4))
                var ang := player.cam_yaw + PI
                var tri := PackedVector2Array([
                        pj + Vector2(sin(ang), -cos(ang)) * 6.0,
                        pj + Vector2(sin(ang + 2.4), -cos(ang + 2.4)) * 5.0,
                        pj + Vector2(sin(ang - 2.4), -cos(ang - 2.4)) * 5.0,
                ])
                draw_colored_polygon(tri, Color(0.95, 0.9, 0.3))
        draw_rect(Rect2(pos, Vector2(tam, tam)), Color(1, 1, 1, 0.3), false, 1.5)

func _barra_vida(f: Font, s: Vector2) -> void:
        var pos := Vector2(14, s.y - 66)
        var tam := Vector2(300, 52)
        draw_rect(Rect2(pos, tam), Color(0.05, 0.07, 0.10, 0.5), true)
        # Colete
        if player.armor > 0.0:
                draw_rect(Rect2(pos + Vector2(6, 6), Vector2((tam.x - 12) * player.armor / player.armor_max, 8)), Color(0.35, 0.62, 0.95), true)
        # Vida
        var frac := clampf(player.hp / player.hp_max, 0.0, 1.0)
        var cor_vida := Color(0.35, 0.82, 0.42)
        if frac < 0.25:
                cor_vida = Color(0.85, 0.25, 0.2)
        elif frac < 0.55:
                cor_vida = Color(0.92, 0.72, 0.25)
        draw_rect(Rect2(pos + Vector2(6, 18), Vector2(tam.x - 12, 15)), Color(1, 1, 1, 0.12), true)
        draw_rect(Rect2(pos + Vector2(6, 18), Vector2((tam.x - 12) * frac, 15)), cor_vida, true)
        _txt_d(f, "%d / %d" % [int(maxf(player.hp, 0.0)), int(player.hp_max)], Vector2(pos.x + 10, pos.y + 31), 12, Color(1, 1, 1, 0.95))
        var txt := "KIT x%d   BAND x%d   MOCHILA N%d" % [int(player.meds["kit"]), int(player.meds["band"]), int(player.pack_lvl)]
        if player.armor > 0.0:
                txt += "   COLETE %d" % int(player.armor)
        _txt_d(f, txt, Vector2(pos.x + 6, pos.y + 47), 11, Color(1, 1, 1, 0.6))

func _mira(f: Font, s: Vector2) -> void:
        var c := s * 0.5
        var gap := 7.0 + player.spread_atual() * 2.2
        var cor := Color(1, 1, 1, 0.85)
        var def_atual = player.def_atual()
        var alcance := 60.0
        if def_atual != null:
                alcance = float(def_atual["alcance"])
                # Vermelho quando mira em inimigo
                var espaco := player.get_world_3d().direct_space_state
                var frente := -player.cam.global_transform.basis.z
                var q := PhysicsRayQueryParameters3D.create(player.cam.global_position, player.cam.global_position + frente * alcance, 1 | 2, [player.get_rid()])
                var res := espaco.intersect_ray(q)
                if res.has("collider") and res["collider"] != null and res["collider"].is_in_group("entity"):
                        cor = Color(1, 0.3, 0.25, 0.95)
        draw_line(c + Vector2(-gap, 0), c + Vector2(-gap + 6, 0), cor, 2.0)
        draw_line(c + Vector2(gap, 0), c + Vector2(gap - 6, 0), cor, 2.0)
        draw_line(c + Vector2(0, -gap), c + Vector2(0, -gap + 6), cor, 2.0)
        draw_line(c + Vector2(0, gap), c + Vector2(0, gap - 6), cor, 2.0)
        draw_circle(c, 1.5, cor)
        # Hitmarker
        if _hit_t > 0.0:
                var hcor := Color(1, 1, 1, clampf(_hit_t / 0.14, 0.0, 1.0))
                if _kill_t > 0.0:
                        hcor = Color(1, 0.25, 0.2, clampf(_kill_t / 0.3, 0.0, 1.0))
                for i in range(4):
                        var a := PI * 0.25 + PI * 0.5 * i
                        draw_line(c + Vector2(cos(a), sin(a)) * 7.0, c + Vector2(cos(a), sin(a)) * 13.0, hcor, 2.0)
        # Progresso da recarga
        if player.reload_t > 0.0 and def_atual != null:
                var total_r: float = float(def_atual["recarga"])
                var frac := 1.0 - player.reload_t / maxf(total_r, 0.01)
                draw_arc(c, 20.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, Color(0.97, 0.80, 0.25, 0.9), 3.0, true)

func _luneta(f: Font, s: Vector2) -> void:
        var c := s * 0.5
        var r := minf(s.x, s.y) * 0.30
        draw_rect(Rect2(0, 0, s.x, c.y - r), Color(0, 0, 0, 0.92), true)
        draw_rect(Rect2(0, c.y + r, s.x, s.y - c.y - r), Color(0, 0, 0, 0.92), true)
        draw_rect(Rect2(0, c.y - r, c.x - r, r * 2), Color(0, 0, 0, 0.92), true)
        draw_rect(Rect2(c.x + r, c.y - r, s.x - c.x - r, r * 2), Color(0, 0, 0, 0.92), true)
        draw_arc(c, r, 0, TAU, 48, Color(0, 0, 0, 1), 4.0, true)
        draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), Color(1, 0.2, 0.2, 0.9), 1.5)
        draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), Color(1, 0.2, 0.2, 0.9), 1.5)

func _tela_fim(f: Font, s: Vector2) -> void:
        draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.03, 0.05, 0.65), true)
        var d := _fim_data
        var win: bool = d["win"]
        var painel := Rect2(s * 0.5 - Vector2(240, 170), Vector2(480, 300))
        draw_rect(painel, Color(0.06, 0.09, 0.13, 0.92), true)
        draw_rect(painel, Color(0.97, 0.80, 0.25, 0.9) if win else Color(0.85, 0.25, 0.2, 0.9), false, 3.0)
        if win:
                _txt_c(f, "BOOYAH!", Vector2(s.x * 0.5, s.y * 0.5 - 90), 52, Color(0.97, 0.80, 0.25))
        else:
                _txt_c(f, "VOCÊ FOI ELIMINADO", Vector2(s.x * 0.5, s.y * 0.5 - 90), 30, Color(0.9, 0.35, 0.3))
        _txt_c(f, "#%d DE %d" % [int(d["place"]), int(d["total"])], Vector2(s.x * 0.5, s.y * 0.5 - 40), 24, Color(1, 1, 1, 0.95))
        var tempo: float = d["tempo"]
        _txt_c(f, "ABATES %d    TEMPO %02d:%02d" % [int(d["kills"]), int(tempo) / 60, int(tempo) % 60], Vector2(s.x * 0.5, s.y * 0.5 - 8), 16, Color(1, 1, 1, 0.7))
        if win:
                _txt_c(f, "Último sobrevivente!", Vector2(s.x * 0.5, s.y * 0.5 + 22), 13, Color(0.55, 0.95, 0.6, 0.8))
        else:
                _txt_c(f, "Tente de novo — procure loot e fique na zona!", Vector2(s.x * 0.5, s.y * 0.5 + 22), 13, Color(1, 1, 1, 0.5))
