class_name TouchUI extends Control
# Camada de toque estilo Free Fire:
#  - lado esquerdo inferior = alavanca virtual (move o personagem)
#  - lado direito (e todo o resto) = deslizar gira a câmera
#  - botões redondos/quadrados desenhados aqui mesmo (sem depender de GUI)
# Funciona com toque real (celular) e com mouse (editor/testes).

signal move_vec(v: Vector2)
signal look_delta(d: Vector2)
signal btn(id: String, pressed: bool)

var botoes := []  # {id, ancora: Vector2, offset: Vector2, raio, tam: Vector2, kind, label, sub, visivel, ativo, ligado, escala_txt}
var joystick_ativo := false
var joystick_center := Vector2.ZERO
var joystick_knob := Vector2.ZERO
var joystick_raio := 78.0
var mostrar_hint := true
var joystick_hint_pos := Vector2(0.105, 0.72)  # âncora

var _touch_role := {}  # index -> {"role": "move"/"look"/"btn", "id": String}
var _look_id := -1
var _mouse_down := false

func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_preset(Control.PRESET_FULL_RECT)

func add_botao(id: String, ancora: Vector2, opts: Dictionary = {}) -> void:
        var b := {
                "id": id, "ancora": ancora,
                "offset": opts.get("offset", Vector2.ZERO),
                "raio": opts.get("raio", 28.0),
                "tam": opts.get("tam", Vector2(120, 46)),
                "kind": opts.get("kind", "circle"),
                "label": opts.get("label", ""),
                "sub": opts.get("sub", ""),
                "visivel": opts.get("visivel", true),
                "ativo": false, "ligado": false,
                "escala_txt": opts.get("escala_txt", 15.0),
                "cor": opts.get("cor", Color(1, 1, 1)),
                "centrado": opts.get("centrado", false),
        }
        botoes.append(b)

func set_botao_visivel(id: String, v: bool) -> void:
        for b in botoes:
                if b["id"] == id:
                        b["visivel"] = v
        queue_redraw()

func set_botao_label(id: String, txt: String, sub := "") -> void:
        for b in botoes:
                if b["id"] == id:
                        b["label"] = txt
                        b["sub"] = sub
        queue_redraw()

func set_botao_ligado(id: String, on: bool) -> void:
        for b in botoes:
                if b["id"] == id:
                        b["ligado"] = on
        queue_redraw()

func _rect(b: Dictionary) -> Rect2:
        var s := get_viewport_rect().size
        if b["kind"] == "circle":
                var r: float = b["raio"]
                var centro := Vector2(b["ancora"].x * s.x + b["offset"].x, b["ancora"].y * s.y + b["offset"].y)
                return Rect2(centro - Vector2(r, r), Vector2(r * 2.0, r * 2.0))
        var tl := Vector2.ZERO
        if bool(b.get("centrado", false)):
                tl = Vector2(b["ancora"].x * s.x + b["offset"].x, b["ancora"].y * s.y + b["offset"].y) - Vector2(b["tam"].x * 0.5, b["tam"].y * 0.5)
        else:
                tl = Vector2(b["ancora"].x * s.x + b["offset"].x, b["ancora"].y * s.y + b["offset"].y)
        return Rect2(tl, b["tam"])

# ---------- entrada ----------

func _unhandled_input(e: InputEvent) -> void:
        if e is InputEventScreenTouch:
                if e.pressed:
                        _toque(e.index, e.position)
                else:
                        _solta(e.index)
        elif e is InputEventScreenDrag:
                _arrasto(e.index, e.position, e.relative)
        elif e is InputEventMouseButton:
                if e.button_index == MOUSE_BUTTON_LEFT:
                        if e.pressed:
                                _mouse_down = true
                                _toque(99, e.position)
                        else:
                                _mouse_down = false
                                _solta(99)
        elif e is InputEventMouseMotion:
                if _mouse_down:
                        _arrasto(99, e.position, e.relative)

func _toque(idx: int, pos: Vector2) -> void:
        for i in range(botoes.size() - 1, -1, -1):
                var b: Dictionary = botoes[i]
                if bool(b["visivel"]) and _rect(b).has_point(pos):
                        _touch_role[idx] = {"role": "btn", "id": b["id"]}
                        b["ativo"] = true
                        btn.emit(b["id"], true)
                        queue_redraw()
                        return
        if pos.x < size.x * 0.45 and pos.y > size.y * 0.30:
                _touch_role[idx] = {"role": "move"}
                joystick_ativo = true
                joystick_center = pos
                joystick_knob = pos
                mostrar_hint = false
        else:
                if _look_id == -1:
                        _look_id = idx
                        _touch_role[idx] = {"role": "look"}
        queue_redraw()

func _solta(idx: int) -> void:
        if not _touch_role.has(idx):
                return
        var r: Dictionary = _touch_role[idx]
        if r["role"] == "btn":
                for b in botoes:
                        if b["id"] == r["id"]:
                                b["ativo"] = false
                                btn.emit(b["id"], false)
        elif r["role"] == "move":
                joystick_ativo = false
                move_vec.emit(Vector2.ZERO)
        else:
                _look_id = -1
        _touch_role.erase(idx)
        queue_redraw()

func _arrasto(idx: int, pos: Vector2, rel: Vector2) -> void:
        if not _touch_role.has(idx):
                return
        var r: Dictionary = _touch_role[idx]
        if r["role"] == "move":
                var v := pos - joystick_center
                if v.length() > joystick_raio:
                        joystick_center += v - v.normalized() * joystick_raio
                joystick_knob = pos
                var out := (joystick_knob - joystick_center) / joystick_raio
                move_vec.emit(out.limit_length(1.0))
                queue_redraw()
        elif r["role"] == "look":
                look_delta.emit(rel)

# ---------- desenho ----------

func _font() -> Font:
        return ThemeDB.fallback_font

func _draw() -> void:
        var s := get_viewport_rect().size
        var f := _font()
        # Alavanca
        if joystick_ativo:
                draw_circle(joystick_center, joystick_raio, Color(1, 1, 1, 0.10))
                draw_arc(joystick_center, joystick_raio, 0, TAU, 40, Color(1, 1, 1, 0.45), 2.5, true)
                draw_circle(joystick_knob, 32.0, Color(1, 1, 1, 0.45))
                draw_arc(joystick_knob, 32.0, 0, TAU, 30, Color(1, 1, 1, 0.7), 2.0, true)
        elif mostrar_hint:
                var hc := Vector2(joystick_hint_pos.x * s.x, joystick_hint_pos.y * s.y)
                draw_circle(hc, 62.0, Color(1, 1, 1, 0.06))
                draw_arc(hc, 62.0, 0, TAU, 40, Color(1, 1, 1, 0.30), 2.0, true)
                draw_circle(hc, 26.0, Color(1, 1, 1, 0.16))
        # Botões
        for b in botoes:
                if not bool(b["visivel"]):
                        continue
                var r := _rect(b)
                var cor: Color = b["cor"]
                if b["kind"] == "circle":
                        var centro := r.position + r.size * 0.5
                        var fill := Color(1, 1, 1, 0.30) if bool(b["ativo"]) else (Color(cor.r, cor.g, cor.b, 0.30) if bool(b["ligado"]) else Color(1, 1, 1, 0.10))
                        draw_circle(centro, r.size.x * 0.5, fill)
                        var borda := Color(cor.r, cor.g, cor.b, 0.75) if bool(b["ligado"]) else Color(1, 1, 1, 0.55)
                        draw_arc(centro, r.size.x * 0.5, 0, TAU, 40, borda, 2.5, true)
                        _txt_centro(f, b["label"], centro + Vector2(0, -6), b["escala_txt"], Color(1, 1, 1, 0.95))
                        if b["sub"] != "":
                                _txt_centro(f, b["sub"], centro + Vector2(0, 12), 12.0, Color(1, 1, 1, 0.7))
                else:
                        var fill2 := Color(1, 1, 1, 0.32) if bool(b["ativo"]) else Color(0.08, 0.10, 0.14, 0.62)
                        draw_rect(r, fill2, true)
                        draw_rect(r, Color(1, 1, 1, 0.55), false, 2.0)
                        var c2 := r.position + r.size * 0.5
                        if b["sub"] != "":
                                _txt_centro(f, b["label"], c2 + Vector2(0, -9), b["escala_txt"], Color(1, 1, 1, 0.95))
                                _txt_centro(f, b["sub"], c2 + Vector2(0, 11), 13.0, Color(0.95, 0.85, 0.35, 0.95))
                        else:
                                _txt_centro(f, b["label"], c2, b["escala_txt"], Color(1, 1, 1, 0.95))

func _txt_centro(f: Font, txt: String, centro: Vector2, tam: float, cor: Color) -> void:
        if txt == "":
                return
        var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam)).x
        draw_string(f, Vector2(centro.x - w * 0.5, centro.y + tam * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), cor)
