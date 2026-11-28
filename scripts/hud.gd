extends Control
# HUD — interface desenhada por código (FF Lite v2)

var joy_id := -1
var look_id := -1
var fire_id := -1
var joy_base := Vector2.ZERO
var joy_knob := Vector2.ZERO
var raio := 90.0
var estado_anterior := 0
var pulso := 0.0

@onready var fonte: Font = ThemeDB.fallback_font

func _centro_tiro() -> Vector2:
    return Vector2(size.x * 0.90, size.y * 0.70)

func _centro_pulo() -> Vector2:
    return Vector2(size.x * 0.76, size.y * 0.86)

func _rect_botao() -> Rect2:
    return Rect2(size.x * 0.5 - 120.0, size.y * 0.62, 240.0, 44.0)

func _input(event: InputEvent) -> void:
    if Controle.menu:
        if event is InputEventScreenTouch and event.pressed:
            Controle.menu = false
            Sfx.play("loot", -8.0)
        return
    if Controle.estado != 0:
        if event is InputEventScreenTouch and event.pressed and _rect_botao().has_point(event.position):
            Controle.reiniciar()
            get_tree().reload_current_scene()
        return
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.distance_to(_centro_tiro()) < raio * 0.95:
                fire_id = event.index
                Controle.atirar = true
            elif event.position.distance_to(_centro_pulo()) < raio * 0.62:
                Controle.pular = true
            elif event.position.x < size.x * 0.45 and joy_id == -1:
                joy_id = event.index
                joy_base = event.position
                joy_knob = event.position
                Controle.movimento = Vector2.ZERO
            elif look_id == -1:
                look_id = event.index
        else:
            if event.index == joy_id:
                joy_id = -1
                Controle.movimento = Vector2.ZERO
            elif event.index == look_id:
                look_id = -1
            elif event.index == fire_id:
                fire_id = -1
                Controle.atirar = false
    elif event is InputEventScreenDrag:
        if event.index == joy_id:
            var d = event.position - joy_base
            if d.length() > raio:
                d = d.normalized() * raio
            joy_knob = joy_base + d
            Controle.movimento = Vector2(d.x, -d.y) / raio
        elif event.index == look_id:
            Controle.olhar += event.relative

func _process(delta: float) -> void:
    raio = minf(size.x, size.y) * 0.13
    pulso += delta
    Controle.hit_marker = maxf(0.0, Controle.hit_marker - delta)
    Controle.dano_flash = maxf(0.0, Controle.dano_flash - delta)
    Controle.aviso_timer = maxf(0.0, Controle.aviso_timer - delta)
    for i in range(Controle.feed.size()):
        var e = Controle.feed[i]
        e["tempo"] = maxf(0.0, e["tempo"] - delta)
        if e["tempo"] <= 0.0:
            Controle.feed.remove_at(i)
            break
    if Controle.estado == 0 and not Controle.menu:
        Controle.tempo_partida += delta
        if Controle.fase == 2 and Controle.vida > 0 and _contar_vivos() == 1:
            Controle.estado = 1
    if estado_anterior == 0 and Controle.estado == 1:
        Sfx.play("vitoria")
    elif estado_anterior == 0 and Controle.estado == 2:
        Sfx.play("derrota")
    estado_anterior = Controle.estado
    queue_redraw()

func _contar_vivos() -> int:
    var n := 1
    for b: Node3D in get_tree().get_nodes_in_group("bots"):
        if b.get("morto") == false:
            n += 1
    return n

func _nome_cardeal(ang: int) -> String:
    match ang:
        0: return "N"
        45: return "NE"
        90: return "L"
        135: return "SE"
        180: return "S"
        225: return "SO"
        270: return "O"
        315: return "NO"
    return ""

func _cardeal_aprox(rumo: float) -> String:
    var nomes: Array[String] = ["N", "NE", "L", "SE", "S", "SO", "O", "NO"]
    return nomes[posmod(roundi(rumo / 45.0), 8)]

func _desenhar_menu() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.09, 0.92))
    var c := size * 0.5
    draw_string(fonte, Vector2(c.x - 120.0, c.y - 110.0), "FF LITE", HORIZONTAL_ALIGNMENT_LEFT, -1, 84, Color(1, 0.85, 0.2, 1))
    draw_string(fonte, Vector2(c.x - 130.0, c.y - 60.0), "BATTLE ROYALE · SOLO · 5 BOTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.75))
    var alpha := 0.55 + 0.45 * sin(pulso * 3.0)
    draw_string(fonte, Vector2(c.x - 150.0, c.y + 20.0), "TOQUE PARA COMEÇAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.4, 1, 0.6, alpha))
    draw_string(fonte, Vector2(c.x - 170.0, c.y + 90.0), "Joystick esquerdo: mover · Arrasto: olhar", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.5))
    draw_string(fonte, Vector2(c.x - 170.0, c.y + 112.0), "ATIRAR: botão direito · PULAR: botão menor", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.5))

func _desenhar_feed() -> void:
    var y := 62.0
    for e in Controle.feed:
        var alpha: float = minf(1.0, e["tempo"])
        draw_string(fonte, Vector2(16.0, y), e["texto"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, alpha * 0.95))
        y += 20.0

func _desenhar_radar() -> void:
    var r := minf(size.x, size.y) * 0.16
    var centro := Vector2(16.0 + r, 16.0 + r)
    draw_circle(centro, r, Color(0.05, 0.2, 0.12, 0.75))
    draw_arc(centro, r, 0.0, TAU, 64, Color(1, 1, 1, 0.5), 2.0)
    draw_arc(centro, r * 0.55, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 1.0)
    draw_string(fonte, Vector2(centro.x - 5.0, centro.y - r + 16.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7))
    var escala := (r - 8.0) / 65.0
    var jogador: Node3D = get_tree().get_first_node_in_group("jogador")
    if jogador == null:
        return
    var rel_z := Controle.zona_centro - jogador.global_position
    draw_arc(centro + Vector2(rel_z.x, rel_z.z) * escala, Controle.zona_raio * escala, 0.0, TAU, 64, Color(1, 1, 1, 0.75), 2.0)
    for b: Node3D in get_tree().get_nodes_in_group("bots"):
        if b.get("morto") == true:
            continue
        var rel := b.global_position - jogador.global_position
        var pos := Vector2(rel.x, rel.z) * escala
        if pos.length() > r - 6.0:
            pos = pos.normalized() * (r - 6.0)
        draw_circle(centro + pos, 4.0, Color(1, 0.25, 0.2, 0.95))
    draw_set_transform(centro, -Controle.cam_yaw, Vector2.ONE)
    draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(-6, 7), Vector2(6, 7)]), Color(1, 1, 1, 0.95))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _desenhar_bussola() -> void:
    var cx := size.x * 0.5
    var largura := size.x * 0.44
    var px_grau := largura / 130.0
    var rumo := fposmod(rad_to_deg(-Controle.cam_yaw), 360.0)
    draw_rect(Rect2(cx - largura * 0.5, 8.0, largura, 36.0), Color(0, 0, 0, 0.35))
    var base_ang := roundi(rumo / 15.0) * 15
    for i in range(-4, 5):
        var ang := posmod(base_ang + i * 15, 360)
        var delta := wrapf(float(ang) - rumo, -180.0, 180.0)
        var x := cx + delta * px_grau
        if absf(x - cx) > largura * 0.5 - 10.0:
            continue
        var rotulo := _nome_cardeal(ang)
        if rotulo != "":
            draw_string(fonte, Vector2(x - 9.0, 30.0), rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.85, 0.3, 1))
        else:
            draw_string(fonte, Vector2(x - 11.0, 28.0), str(ang), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.55))
        draw_line(Vector2(x, 36.0), Vector2(x, 43.0), Color(1, 1, 1, 0.5), 1.0)
    draw_line(Vector2(cx, 6.0), Vector2(cx, 44.0), Color(1, 0.85, 0.2, 1), 2.0)
    draw_rect(Rect2(cx - 42.0, 47.0, 84.0, 20.0), Color(0, 0, 0, 0.5))
    var txt := "%03d° %s" % [int(rumo), _cardeal_aprox(rumo)]
    draw_string(fonte, Vector2(cx - 30.0, 62.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.4, 1))

func _desenhar_badges() -> void:
    draw_rect(Rect2(size.x - 252.0, 10.0, 112.0, 26.0), Color(0.08, 0.55, 0.25, 0.9))
    draw_string(fonte, Vector2(size.x - 244.0, 29.0), "VIVOS  %02d" % _contar_vivos(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 1))
    draw_rect(Rect2(size.x - 132.0, 10.0, 122.0, 26.0), Color(0.55, 0.12, 0.65, 0.9))
    draw_string(fonte, Vector2(size.x - 124.0, 29.0), "ABATES  %02d" % Controle.abates, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 1))

func _desenhar_zona() -> void:
    var txt := "ZONA FECHANDO!" if Controle.zona_fechando else "ZONA EM %02ds" % int(Controle.zona_timer)
    var cor := Color(1, 0.35, 0.3, 1) if Controle.zona_fechando else Color(1, 1, 1, 0.8)
    draw_string(fonte, Vector2(size.x - 252.0, 56.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cor)
    if Controle.fase == 2:
        var j := get_tree().get_first_node_in_group("jogador")
        if j != null:
            var d := Vector2(j.global_position.x - Controle.zona_centro.x, j.global_position.z - Controle.zona_centro.z).length()
            if d > Controle.zona_raio:
                draw_string(fonte, Vector2(size.x * 0.5 - 165.0, 96.0), "FORA DA ZONA! VOLTE PRO CÍRCULO", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.3, 0.25, 1))

func _desenhar_vida() -> void:
    var bx := size.x * 0.5 - 160.0
    var by := size.y - 62.0
    draw_rect(Rect2(bx, by, 320.0, 22.0), Color(0, 0, 0, 0.55))
    draw_rect(Rect2(bx + 44.0, by + 4.0, 272.0 * clampf(float(Controle.vida) / 200.0, 0.0, 1.0), 14.0), Color(0.2, 0.9, 0.35, 1))
    draw_string(fonte, Vector2(bx + 6.0, by + 17.0), str(Controle.vida), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 1))
    draw_rect(Rect2(bx, by + 26.0, 320.0, 14.0), Color(0, 0, 0, 0.55))
    draw_rect(Rect2(bx + 44.0, by + 29.0, 272.0 * clampf(float(Controle.escudo) / 100.0, 0.0, 1.0), 8.0), Color(0.25, 0.55, 1, 1))
    draw_string(fonte, Vector2(bx + 6.0, by + 38.0), str(Controle.escudo), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 1))

func _desenhar_painel() -> void:
    var py := size.y * 0.30
    draw_rect(Rect2(12.0, py, 244.0, 66.0), Color(0, 0, 0, 0.45))
    draw_string(fonte, Vector2(20.0, py + 20.0), "RANQUEADA · SOLO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.4, 1, 0.6, 1))
    var t := int(Controle.tempo_partida)
    draw_string(fonte, Vector2(20.0, py + 40.0), "TEMPO  %02d:%02d" % [floori(t / 60.0), t % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.9))
    draw_string(fonte, Vector2(20.0, py + 59.0), "REGIÃO | ARQUIPÉLAGO VERDE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.85, 0.3, 1))

func _desenhar_fase() -> void:
    if Controle.fase == 0:
        draw_string(fonte, Vector2(size.x * 0.5 - 215.0, size.y * 0.30), "TOQUE EM SALTAR PARA PULAR DO AVIÃO", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.9, 0.3, 1))
    elif Controle.fase == 1:
        var txt := "PARAQUEDAS ABERTO" if Controle.paraquedas else "MERGULHANDO..."
        var cor := Color(0.4, 1, 0.6, 1) if Controle.paraquedas else Color(1, 0.8, 0.3, 1)
        draw_string(fonte, Vector2(size.x * 0.5 - 115.0, size.y * 0.30), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, cor)
        draw_string(fonte, Vector2(size.x * 0.5 - 70.0, size.y * 0.30 + 28.0), "ALTITUDE %d m" % int(Controle.altitude), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.9))

func _desenhar_fim() -> void:
    if Controle.estado == 0:
        return
    draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
    var titulo := "VITÓRIA!" if Controle.estado == 1 else "DERROTA"
    var cor := Color(1, 0.85, 0.2, 1) if Controle.estado == 1 else Color(1, 0.3, 0.25, 1)
    draw_string(fonte, Vector2(size.x * 0.5 - 110.0, size.y * 0.38), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, cor)
    var t := int(Controle.tempo_partida)
    draw_string(fonte, Vector2(size.x * 0.5 - 150.0, size.y * 0.38 + 52.0), "ABATES %02d   TEMPO %02d:%02d" % [Controle.abates, floori(t / 60.0), t % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.9))
    draw_rect(_rect_botao(), Color(0.15, 0.6, 0.3, 0.95))
    draw_string(fonte, Vector2(size.x * 0.5 - 92.0, size.y * 0.62 + 29.0), "JOGAR DE NOVO", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 1))

func _draw() -> void:
    if Controle.menu:
        _desenhar_menu()
        return
    var base := joy_base if joy_id != -1 else Vector2(size.x * 0.16, size.y * 0.78)
    var knob := joy_knob if joy_id != -1 else base
    draw_circle(base, raio, Color(1, 1, 1, 0.12))
    draw_arc(base, raio, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
    draw_circle(knob, raio * 0.4, Color(1, 1, 1, 0.4))
    var t := _centro_tiro()
    draw_circle(t, raio * 0.95, Color(1, 1, 1, 0.12))
    draw_arc(t, raio * 0.95, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
    draw_string(fonte, t + Vector2(-raio * 0.5, 6.0), "ATIRAR", HORIZONTAL_ALIGNMENT_LEFT, -1, int(raio * 0.3), Color(1, 1, 1, 0.85))
    var p := _centro_pulo()
    draw_circle(p, raio * 0.62, Color(1, 1, 1, 0.12))
    draw_arc(p, raio * 0.62, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
    var rot_pulo := "SALTAR" if Controle.fase == 0 else "PULAR"
    draw_string(fonte, p + Vector2(-raio * 0.42, 5.0), rot_pulo, HORIZONTAL_ALIGNMENT_LEFT, -1, int(raio * 0.26), Color(1, 1, 1, 0.85))
    var c := size * 0.5
    var cor_mira := Color(1, 1, 1, 0.9)
    draw_line(c + Vector2(-14, 0), c + Vector2(-5, 0), cor_mira, 2.0)
    draw_line(c + Vector2(5, 0), c + Vector2(14, 0), cor_mira, 2.0)
    draw_line(c + Vector2(0, -14), c + Vector2(0, -5), cor_mira, 2.0)
    draw_line(c + Vector2(0, 5), c + Vector2(0, 14), cor_mira, 2.0)
    if Controle.hit_marker > 0.0:
        var vm := Color(1, 0.25, 0.2, 0.95)
        draw_line(c + Vector2(-10, -10), c + Vector2(-4, -4), vm, 3.0)
        draw_line(c + Vector2(10, -10), c + Vector2(4, -4), vm, 3.0)
        draw_line(c + Vector2(-10, 10), c + Vector2(-4, 4), vm, 3.0)
        draw_line(c + Vector2(10, 10), c + Vector2(4, 4), vm, 3.0)
    _desenhar_radar()
    _desenhar_bussola()
    _desenhar_badges()
    _desenhar_zona()
    _desenhar_vida()
    _desenhar_painel()
    _desenhar_fase()
    _desenhar_feed()
    if Controle.aviso_timer > 0.0:
        draw_string(fonte, Vector2(size.x * 0.5 - 70.0, size.y - 90.0), Controle.aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.85, 0.3, minf(1.0, Controle.aviso_timer)))
    if Controle.dano_flash > 0.0:
        draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0, 0, 0.18 * (Controle.dano_flash / 0.25)))
    _desenhar_fim()
