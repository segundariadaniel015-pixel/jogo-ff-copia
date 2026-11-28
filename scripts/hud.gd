extends CanvasLayer
## HUD estilo FF: menu com skins, joystick, botoes, radar, bussola, killfeed.

const COR_UI := Color(1, 1, 1, 0.75)
const COR_FUNDO := Color(0.05, 0.07, 0.1, 0.55)
const COR_ZONA_AVISO := Color(1.0, 0.8, 0.2)

var joystick_base: Control = null
var joystick_dedo: ColorRect = null
var joystick_centro := Vector2.ZERO
var joystick_ativo := false

var mira: ColorRect = null
var barra_vida: ProgressBar = null
var barra_escudo: ProgressBar = null
var label_municao: Label = null
var label_nome_arma: Label = null
var label_altitude: Label = null
var label_aviso: Label = null
var killfeed: Label = null
var radar: Control = null
var bussola: Label = null
var btn_saltar: Button = null
var btn_pular: Button = null
var btn_pegar: Button = null
var btn_recarregar: Button = null
var btn_trocar: Button = null
var btn_atirar: Button = null
var tela_fim: Label = null
var btn_reiniciar: Button = null
var menu_fundo: ColorRect = null
var hit_timer := 0.0
var hit_frame: ColorRect = null
var btn_hits: Array[Button] = []

func _ready() -> void:
        layer = 10
        _construir_hud()
        _construir_menu()

## ---------- CONSTRUCAO ----------
func _construir_hud() -> void:
        var root := Control.new()
        root.name = "HUD"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(root)

        ## joystick esquerda
        joystick_base = _circulo(root, Vector2(150, 620), 110.0, COR_FUNDO)
        joystick_dedo = ColorRect.new()
        joystick_dedo.size = Vector2(56, 56)
        joystick_dedo.color = Color(1, 1, 1, 0.35)
        joystick_base.add_child(joystick_dedo)
        joystick_dedo.position = Vector2(27, 27)

        ## mira central
        mira = ColorRect.new()
        mira.color = Color(1, 1, 1, 0.85)
        mira.size = Vector2(4, 4)
        mira.set_anchors_preset(Control.PRESET_CENTER)
        mira.position += Vector2(-2, -2)
        root.add_child(mira)

        ## hit marker
        hit_frame = ColorRect.new()
        hit_frame.color = Color(1, 0.3, 0.2, 0.0)
        hit_frame.size = Vector2(16, 16)
        hit_frame.set_anchors_preset(Control.PRESET_CENTER)
        hit_frame.position += Vector2(-8, -8)
        root.add_child(hit_frame)

        ## barras de vida/escudo
        var painel := Panel.new()
        painel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
        painel.position = Vector2(-220, -64)
        painel.size = Vector2(440, 48)
        root.add_child(painel)
        barra_vida = ProgressBar.new()
        barra_vida.max_value = 100
        barra_vida.value = 100
        barra_vida.size = Vector2(420, 18)
        barra_vida.position = Vector2(10, 6)
        barra_vida.show_percentage = false
        barra_vida.modulate = Color(0.3, 1.0, 0.4)
        painel.add_child(barra_vida)
        barra_escudo = ProgressBar.new()
        barra_escudo.max_value = 50
        barra_escudo.value = 0
        barra_escudo.size = Vector2(420, 10)
        barra_escudo.position = Vector2(10, 30)
        barra_escudo.show_percentage = false
        barra_escudo.modulate = Color(0.35, 0.65, 1.0)
        painel.add_child(barra_escudo)

        ## munição e arma
        label_municao = _label(root, "", Vector2(60, 470), 30)
        label_nome_arma = _label(root, "", Vector2(60, 440), 20)
        label_altitude = _label(root, "", Vector2(560, 120), 22)
        label_altitude.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

        ## avisos (zona)
        label_aviso = _label(root, "", Vector2(340, 80), 24)
        label_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label_aviso.size = Vector2(600, 40)
        label_aviso.modulate = COR_ZONA_AVISO

        ## killfeed
        killfeed = _label(root, "", Vector2(900, 90), 16)
        killfeed.size = Vector2(360, 90)

        ## bússola
        bussola = _label(root, "", Vector2(540, 16), 18)
        bussola.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        bussola.size = Vector2(200, 26)

        ## radar
        radar = _circulo(root, Vector2(150, 160), 120.0, COR_FUNDO)

        ## botões direita
        btn_atirar = _botao(root, "ATIRAR", Vector2(1080, 500), Vector2(170, 100))
        btn_pular = _botao(root, "PULAR", Vector2(930, 580), Vector2(120, 70))
        btn_pegar = _botao(root, "PEGAR", Vector2(930, 470), Vector2(120, 70))
        btn_recarregar = _botao(root, "RECARGAR", Vector2(1090, 620), Vector2(150, 60))
        btn_trocar = _botao(root, "ARMA", Vector2(1090, 420), Vector2(120, 60))
        btn_saltar = _botao(root, "SALTAR", Vector2(1000, 500), Vector2(200, 110))

        btn_atirar.pressed.connect(func(): Controle.atirar = true)
        btn_pular.pressed.connect(func(): Controle.pular = true)
        btn_pegar.pressed.connect(func(): Controle.pegar = true)
        btn_recarregar.pressed.connect(func(): Controle.recarregar = true)
        btn_trocar.pressed.connect(func(): Controle.trocar_arma = true)
        btn_saltar.pressed.connect(func(): Controle.saltar = true)

        ## tela de fim
        tela_fim = _label(root, "", Vector2(340, 280), 64)
        tela_fim.size = Vector2(600, 80)
        tela_fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        btn_reiniciar = _botao(root, "JOGAR DE NOVO", Vector2(510, 400), Vector2(260, 80))
        btn_reiniciar.visible = false
        btn_reiniciar.pressed.connect(func():
                Controle.estado = 3
                get_tree().reload_current_scene())


func _construir_menu() -> void:
        menu_fundo = ColorRect.new()
        menu_fundo.name = "Menu"
        menu_fundo.color = Color(0.06, 0.09, 0.14, 0.96)
        menu_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
        add_child(menu_fundo)

        var fundo := menu_fundo

        var titulo := _label(fundo, "FF LITE", Vector2(440, 90), 72)
        titulo.modulate = Color(1.0, 0.85, 0.25)

        var sub := _label(fundo, "Battle Royale - projeto livre (assets CC0)", Vector2(440, 180), 20)
        sub.modulate = Color(0.8, 0.85, 0.95)

        _label(fundo, "Escolha a skin:", Vector2(540, 260), 26)

        for i in range(Modelos.SKINS.size()):
                var x := 470.0 + (i % 6) * 70.0
                var b := Button.new()
                b.position = Vector2(x, 320)
                b.size = Vector2(60, 60)
                b.text = "%d" % (i + 1)
                b.add_theme_font_size_override("font_size", 22)
                var cor: Color = Modelos.SKINS[i][0]
                b.add_theme_color_override("font_color", cor)
                b.pressed.connect(func():
                        Controle.skin = i
                        _atualizar_skins(fundo))
                fundo.add_child(b)
                btn_hits.append(b)

        var jogar := _botao(fundo, "JOGAR", Vector2(510, 480), Vector2(260, 90))
        jogar.add_theme_font_size_override("font_size", 36)
        jogar.pressed.connect(func():
                Controle.iniciar_partida()
                fundo.visible = false)

        var nota := _label(fundo, "Pulo do aviao: olhe com o joystick esquerdo, toque em SALTAR.\nLoot: perto de caixas vermelhas (vida), azuis (escudo), amarelas (municao) e armas.", Vector2(240, 620), 16)
        nota.modulate = Color(0.7, 0.78, 0.9)

        _atualizar_skins(fundo)

func _atualizar_skins(fundo: Control) -> void:
        for i in range(btn_hits.size()):
                btn_hits[i].modulate = Color(1.4, 1.4, 1.4) if i == Controle.skin else Color(1, 1, 1)
        fundo.queue_redraw()

## ---------- HELPERS ----------
func _label(pai: Control, texto: String, pos: Vector2, tam: int) -> Label:
        var l := Label.new()
        l.text = texto
        l.position = pos
        l.add_theme_font_size_override("font_size", tam)
        l.add_theme_color_override("font_color", Color.WHITE)
        pai.add_child(l)
        return l

func _botao(pai: Control, texto: String, pos: Vector2, tam: Vector2) -> Button:
        var b := Button.new()
        b.text = texto
        b.position = pos
        b.size = tam
        b.add_theme_font_size_override("font_size", 24)
        b.add_theme_color_override("font_color", COR_UI)
        pai.add_child(b)
        return b

func _circulo(pai: Control, pos: Vector2, raio: float, cor: Color) -> Control:
        var c := ColorRect.new()
        c.color = cor
        c.size = Vector2(raio * 2, raio * 2)
        c.position = pos - Vector2(raio, raio)
        c.mouse_filter = Control.MOUSE_FILTER_IGNORE
        ## cantos redondos via estilo
        var st := StyleBoxFlat.new()
        st.bg_color = cor
        st.set_corner_radius_all(int(raio))
        var p := Panel.new()
        p.add_theme_stylebox_override("panel", st)
        p.size = c.size
        p.position = c.position
        p.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pai.add_child(p)
        return p

## ---------- ENTRADA ----------
func _input(event: InputEvent) -> void:
        if event is InputEventMouseButton:
                var mb := event as InputEventMouseButton
                if mb.button_index == MOUSE_BUTTON_LEFT:
                        if mb.pressed:
                                _joystick_toca(mb.position)
                        else:
                                _joystick_solta()
        elif event is InputEventScreenTouch:
                var t := event as InputEventScreenTouch
                if t.pressed:
                        _joystick_toca(t.position)
                else:
                        _joystick_solta()
        elif event is InputEventScreenDrag or event is InputEventMouseMotion:
                if joystick_ativo:
                        _joystick_arrasta(event.position)

func _joystick_toca(pos: Vector2) -> void:
        if pos.distance_to(joystick_base.position + joystick_base.size * 0.5) < 130.0:
                joystick_ativo = true
                joystick_centro = joystick_base.position + joystick_base.size * 0.5
                _joystick_arrasta(pos)

func _joystick_arrasta(pos: Vector2) -> void:
        var delta := pos - joystick_centro
        if delta.length() > 60.0:
                delta = delta.normalized() * 60.0
        joystick_dedo.position = Vector2(27, 27) + delta
        Controle.movimento = delta / 60.0
        Controle.olhar += delta * 0.9

func _joystick_solta() -> void:
        joystick_ativo = false
        joystick_dedo.position = Vector2(27, 27)
        Controle.movimento = Vector2.ZERO

## ---------- ATUALIZACAO ----------
func _process(delta: float) -> void:
        if menu_fundo != null:
                menu_fundo.visible = Controle.estado == 3
        if Controle.estado == 3:
                return
        hit_timer = maxf(0.0, hit_timer - delta)
        if Controle.hit_marker > 0.0:
                Controle.hit_marker -= delta
                hit_frame.color.a = clampf(Controle.hit_marker * 4.0, 0.0, 0.9)
        else:
                hit_frame.color.a = 0.0

        barra_vida.value = Controle.vida
        barra_escudo.value = Controle.escudo
        var def: Dictionary = Armas.LISTA[Controle.arma_atual]
        label_nome_arma.text = str(def["nome"])
        if Controle.recarregando > 0.0:
                label_municao.text = "RECARGANDO..."
        else:
                label_municao.text = "%d / %d" % [Controle.municoes.get(Controle.arma_atual, 0), Controle.municoes_reserva]

        ## fases
        btn_saltar.visible = Controle.fase == 0
        btn_pular.visible = Controle.fase == 2
        btn_atirar.visible = Controle.fase == 2
        btn_pegar.visible = Controle.fase == 2
        btn_recarregar.visible = Controle.fase == 2
        btn_trocar.visible = Controle.fase == 2
        label_altitude.visible = Controle.fase == 1
        if Controle.fase == 1:
                label_altitude.text = "PARAQUEDAS %s\nALTITUDE %d m" % ["ABERTO" if Controle.paraquedas else "FECHADO", int(Controle.altitude)]
        elif Controle.fase == 0:
                label_altitude.text = "TOQUE EM SALTAR PARA PULAR DO AVIAO"
                label_altitude.visible = true

        ## zona
        if Controle.zona_avisando and Controle.fase == 2:
                label_aviso.text = "A ZONA VAI FECHAR EM %d s" % Controle.zona_segundos
                label_aviso.visible = true
        elif Controle.fase == 2 and _fora_zona():
                label_aviso.text = "SAIA DA ZONA!"
                label_aviso.modulate = Color(1.0, 0.3, 0.2)
                label_aviso.visible = true
        else:
                label_aviso.visible = false

        ## killfeed
        killfeed.text = "\n".join(Controle.killfeed)

        ## radar: jogador no centro, bots relativos, zona como círculo
        _desenhar_radar()

        ## bússola
        var graus := int(rad_to_deg(Controle.cam_yaw)) % 360
        if graus < 0:
                graus += 360
        bussola.text = _texto_bussola(graus)

        ## fim de jogo
        if Controle.estado == 1:
                tela_fim.text = "VITORIA!"
                tela_fim.modulate = Color(0.4, 1.0, 0.5)
                btn_reiniciar.visible = true
        elif Controle.estado == 2:
                tela_fim.text = "DERROTA"
                tela_fim.modulate = Color(1.0, 0.35, 0.3)
                btn_reiniciar.visible = true

func _texto_bussola(graus: int) -> String:
        var pontos := ["N", "NE", "L", "SE", "S", "SO", "O", "NO"]
        return pontos[graus / 45] + "  %d°" % graus

func _fora_zona() -> bool:
        return Controle.fora_da_zona

var _pontos_radar: Array[ColorRect] = []

func _desenhar_radar() -> void:
        for p in _pontos_radar:
                p.queue_free()
        _pontos_radar.clear()
        var centro_radar := Vector2(150, 160)
        var escala := 100.0 / maxf(60.0, Controle.zona_raio)

        ## zona (círculo contorno)
        var zona_rect := ColorRect.new()
        var tam := Controle.zona_raio * escala * 2.0
        var dz := Controle.zona_centro - Controle.posicao_player
        var rel_zona := Vector2(dz.x, dz.z).rotated(Controle.cam_yaw) * escala
        zona_rect.color = Color(0.3, 0.7, 1.0, 0.35)
        zona_rect.size = Vector2(tam, tam)
        zona_rect.position = centro_radar + rel_zona - Vector2(tam * 0.5, tam * 0.5)
        radar.add_child(zona_rect)
        _pontos_radar.append(zona_rect)

        ## bots (direto da árvore de cenas)
        for b in get_tree().get_nodes_in_group("bots"):
                var pos: Vector3 = (b as Node3D).global_position
                if b.get("morto"):
                        continue
                var d := (pos - Controle.posicao_player)
                var rel := Vector2(d.x, d.z).rotated(Controle.cam_yaw) * escala
                if rel.length() > 95.0:
                        rel = rel.normalized() * 95.0
                var p := ColorRect.new()
                p.color = Color(1.0, 0.25, 0.2)
                p.size = Vector2(6, 6)
                p.position = centro_radar + rel - Vector2(3, 3)
                radar.add_child(p)
                _pontos_radar.append(p)
