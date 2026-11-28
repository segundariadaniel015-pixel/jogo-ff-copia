class_name MenuUI extends Control
# Menu principal: jogar, skins, ajustes e como jogar.

signal jogar

var touch: TouchUI
var estado := "principal"  # principal, ajustes, ajuda

func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_preset(Control.PRESET_FULL_RECT)
        touch = TouchUI.new()
        add_child(touch)
        touch.btn.connect(_on_btn)
        # Botões principais
        touch.add_botao("jogar", Vector2(0.5, 0.46), {"kind": "rect", "tam": Vector2(300, 56), "label": "JOGAR", "escala_txt": 22.0, "centrado": true})
        touch.add_botao("ajustes", Vector2(0.5, 0.64), {"kind": "rect", "tam": Vector2(170, 38), "label": "AJUSTES", "escala_txt": 15.0, "centrado": true})
        touch.add_botao("ajuda", Vector2(0.5, 0.725), {"kind": "rect", "tam": Vector2(170, 38), "label": "COMO JOGAR", "escala_txt": 15.0, "centrado": true})
        for i in range(Game.SKINS.size()):
                touch.add_botao("skin%d" % i, Vector2(0.5, 0.565), {"kind": "circle", "raio": 16.0, "label": "", "offset": Vector2((i - (Game.SKINS.size() - 1) * 0.5) * 42.0, 0)})
        touch.add_botao("sens_m", Vector2(0.30, 0.36), {"kind": "circle", "raio": 22.0, "label": "-"})
        touch.add_botao("sens_p", Vector2(0.70, 0.36), {"kind": "circle", "raio": 22.0, "label": "+"})
        touch.add_botao("bots_m", Vector2(0.30, 0.50), {"kind": "circle", "raio": 22.0, "label": "-"})
        touch.add_botao("bots_p", Vector2(0.70, 0.50), {"kind": "circle", "raio": 22.0, "label": "+"})
        touch.add_botao("qual_ciclo", Vector2(0.5, 0.645), {"kind": "rect", "tam": Vector2(200, 40), "label": "TROCAR", "escala_txt": 14.0, "centrado": true})
        touch.add_botao("som_ciclo", Vector2(0.5, 0.735), {"kind": "rect", "tam": Vector2(200, 40), "label": "LIGADO / DESLIGADO", "escala_txt": 13.0, "centrado": true})
        touch.add_botao("voltar", Vector2(0.5, 0.85), {"kind": "rect", "tam": Vector2(170, 40), "label": "VOLTAR", "escala_txt": 15.0, "centrado": true})
        touch.set_botao_visivel("sens_m", false)
        touch.set_botao_visivel("sens_p", false)
        touch.set_botao_visivel("bots_m", false)
        touch.set_botao_visivel("bots_p", false)
        touch.set_botao_visivel("qual_ciclo", false)
        touch.set_botao_visivel("som_ciclo", false)
        touch.set_botao_visivel("voltar", false)

func _on_btn(id: String, pressed: bool) -> void:
        if not pressed:
                return
        Game.play_ui("click")
        match id:
                "jogar":
                        Game.salvar_config()
                        jogar.emit()
                "ajustes":
                        estado = "ajustes"
                        _mostrar_ajustes(true)
                "ajuda":
                        estado = "ajuda"
                        touch.set_botao_visivel("voltar", true)
                "voltar":
                        estado = "principal"
                        _mostrar_ajustes(false)
                        touch.set_botao_visivel("voltar", false)
                        Game.salvar_config()
                "sens_m":
                        Game.settings["sens"] = maxf(0.4, float(Game.settings["sens"]) - 0.2)
                "sens_p":
                        Game.settings["sens"] = minf(2.6, float(Game.settings["sens"]) + 0.2)
                "bots_m":
                        Game.settings["bots"] = maxf(5, float(Game.settings["bots"]) - 5)
                "bots_p":
                        Game.settings["bots"] = minf(49, float(Game.settings["bots"]) + 5)
                "qual_ciclo":
                        Game.settings["qualidade"] = (int(Game.settings["qualidade"]) + 1) % 3
                "som_ciclo":
                        Game.settings["som"] = not bool(Game.settings["som"])
                _:
                        if id.begins_with("skin"):
                                Game.settings["skin"] = int(id.substr(4))

func _mostrar_ajustes(on: bool) -> void:
        touch.set_botao_visivel("jogar", not on)
        touch.set_botao_visivel("ajustes", not on)
        touch.set_botao_visivel("ajuda", not on)
        for i in range(Game.SKINS.size()):
                touch.set_botao_visivel("skin%d" % i, not on)
        touch.set_botao_visivel("sens_m", on)
        touch.set_botao_visivel("sens_p", on)
        touch.set_botao_visivel("bots_m", on)
        touch.set_botao_visivel("bots_p", on)
        touch.set_botao_visivel("qual_ciclo", on)
        touch.set_botao_visivel("som_ciclo", on)

func _font() -> Font:
        return ThemeDB.fallback_font

func _txt(f: Font, txt: String, centro: Vector2, tam: float, cor: Color) -> void:
        var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam)).x
        draw_string(f, Vector2(centro.x - w * 0.5, centro.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), cor)

func _process(_delta: float) -> void:
        queue_redraw()

func _draw() -> void:
        var s := get_viewport_rect().size
        var f := _font()
        # Fundo
        draw_rect(Rect2(Vector2.ZERO, s), Color(0.055, 0.075, 0.12), true)
        draw_circle(Vector2(s.x * 0.5, s.y * 1.25), s.y * 0.95, Color(0.075, 0.10, 0.16))
        draw_circle(Vector2(s.x * 0.5, s.y * 1.25), s.y * 0.78, Color(0.09, 0.12, 0.19))
        # Título
        _txt(f, "FF LITE", Vector2(s.x * 0.5, s.y * 0.17), 56, Color(0.97, 0.80, 0.25))
        _txt(f, "BATTLE ROYALE", Vector2(s.x * 0.5, s.y * 0.17 + 26), 18, Color(1, 1, 1, 0.85))
        _txt(f, "projeto pessoal — assets originais", Vector2(s.x * 0.5, s.y * 0.17 + 48), 12, Color(1, 1, 1, 0.45))

        if estado == "principal":
                _txt(f, "APARÊNCIA", Vector2(s.x * 0.5, s.y * 0.50), 14, Color(1, 1, 1, 0.6))
                var sel := int(Game.settings["skin"])
                _txt(f, str(Game.SKINS[sel]["nome"]).to_upper(), Vector2(s.x * 0.5, s.y * 0.635), 13, Color(0.97, 0.80, 0.25))
                # Mostrar personagem de topo (mini prévia desenhada)
                var px := s.x * 0.5
                var py := s.y * 0.36
                var sk: Dictionary = Game.SKINS[sel]
                draw_rect(Rect2(px - 14, py - 26, 28, 30), sk["camisa"], true)
                draw_rect(Rect2(px - 9, py - 42, 18, 18), sk["pele"], true)
                draw_rect(Rect2(px - 10, py - 46, 20, 8), sk["capuz"], true)
                draw_rect(Rect2(px - 16, py + 4, 12, 30), sk["calca"], true)
                draw_rect(Rect2(px + 4, py + 4, 12, 30), sk["calca"], true)
                draw_rect(Rect2(px + 16, py - 24, 9, 26), sk["mochila"], true)
        elif estado == "ajustes":
                _txt(f, "AJUSTES", Vector2(s.x * 0.5, s.y * 0.20), 26, Color(0.97, 0.80, 0.25))
                _txt(f, "SENSIBILIDADE DA CÂMERA", Vector2(s.x * 0.5, s.y * 0.30), 14, Color(1, 1, 1, 0.8))
                _txt(f, "%.1f" % float(Game.settings["sens"]), Vector2(s.x * 0.5, s.y * 0.30 + 6), 20, Color(0.97, 0.80, 0.25))
                _txt(f, "BOTS NA PARTIDA", Vector2(s.x * 0.5, s.y * 0.44), 14, Color(1, 1, 1, 0.8))
                _txt(f, "%d" % int(Game.settings["bots"]), Vector2(s.x * 0.5, s.y * 0.44 + 6), 20, Color(0.97, 0.80, 0.25))
                _txt(f, "QUALIDADE: %s" % ["BAIXA", "MÉDIA", "ALTA"][int(Game.settings["qualidade"])], Vector2(s.x * 0.5, s.y * 0.58), 14, Color(1, 1, 1, 0.8))
                _txt(f, "SOM: %s" % ("LIGADO" if bool(Game.settings["som"]) else "DESLIGADO"), Vector2(s.x * 0.5, s.y * 0.675), 14, Color(1, 1, 1, 0.8))
                _txt(f, "Dica: em celulares fracos use BAIXA", Vector2(s.x * 0.5, s.y * 0.775), 12, Color(1, 1, 1, 0.4))
        else:
                var linhas := [
                        "COMO JOGAR",
                        "",
                        "ALAVANCA (esquerda): mover o personagem",
                        "DESLIZAR na tela: girar a câmera",
                        "Empurre a alavanca até a borda para CORRER",
                        "",
                        "SALTAR: pula do avião / salta obstáculos",
                        "MIRA: mira precisa (sniper usa luneta)",
                        "PEGAR: coleta arma, munição, kit, mochila",
                        "",
                        "Você cai SEM arma: procure loot nas casas,",
                        "depósito, containers e acampamento.",
                        "Fique DENTRO do círculo branco (zona).",
                        "Vence quem sobrar vivo por último!",
                ]
                var y := s.y * 0.18
                for i in range(linhas.size()):
                        var cor := Color(0.97, 0.80, 0.25) if i == 0 else Color(1, 1, 1, 0.85)
                        _txt(f, linhas[i], Vector2(s.x * 0.5, y + i * 26.0), 24 if i == 0 else 15, cor)
        _txt(f, "v2.0 — uso pessoal — não publique este projeto", Vector2(s.x * 0.5, s.y - 12), 11, Color(1, 1, 1, 0.35))
