class_name MapGenerator extends Node3D
# Gera a ilha estilo battle royale: chão, mar, estradas, cidades, farol,
# depósito, containers, acampamento, árvores, pedras e pontos de loot.

const R_ISLA := 205.0

var rng: RandomNumberGenerator
var qualidade := 1
var pois := []          # {"nome": String, "pos": Vector2}
var roads := []         # [[Vector2, Vector2], ...]
var loot_points := []   # [Vector3, ...]
var houses_pos := []    # para evitar árvores em cima de casas

var _beam: MeshInstance3D
var _grass_mm: MultiMesh
var _grass_node: MultiMeshInstance3D
var _mats := {}

static func _mat(c: Color, emissao := false, unshaded := false) -> StandardMaterial3D:
        var m := StandardMaterial3D.new()
        m.albedo_color = c
        m.roughness = 0.85
        if emissao:
                m.emission_enabled = true
                m.emission = c
                m.emission_energy_multiplier = 1.5
        if unshaded:
                m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        return m

func build(seed_rng: RandomNumberGenerator, q: int) -> void:
        rng = seed_rng
        qualidade = q
        _chao()
        _mar()
        _limite()
        _pois_e_estradas()
        _vegetacao()
        _loot_extra()

# ---------- materiais/meshes helpers ----------

func _box(pai: Node3D, sz: Vector3, c: Color, pos: Vector3, rot := Vector3.ZERO, corpo := true, emissao := false) -> MeshInstance3D:
        var mi := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = sz
        mi.mesh = bm
        mi.material_override = _mat(c, emissao)
        mi.position = pos
        mi.rotation = rot
        pai.add_child(mi)
        if corpo:
                var sb := StaticBody3D.new()
                sb.collision_layer = 1
                sb.collision_mask = 0
                var cs := CollisionShape3D.new()
                var sh := BoxShape3D.new()
                sh.size = sz
                cs.shape = sh
                sb.add_child(cs)
                mi.add_child(sb)
        return mi

func _cil(pai: Node3D, r_top: float, r_bot: float, h: float, c: Color, pos: Vector3, lados := 12, corpo := false) -> MeshInstance3D:
        var mi := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = r_top
        cm.bottom_radius = r_bot
        cm.height = h
        cm.radial_segments = lados
        mi.mesh = cm
        mi.material_override = _mat(c)
        mi.position = pos
        pai.add_child(mi)
        if corpo:
                var sb := StaticBody3D.new()
                sb.collision_layer = 1
                sb.collision_mask = 0
                var cs := CollisionShape3D.new()
                var sh := CylinderShape3D.new()
                sh.radius = maxf(r_top, r_bot)
                sh.height = h
                cs.shape = sh
                sb.add_child(cs)
                mi.add_child(sb)
        return mi

func _parede(pai: Node3D, a: Vector3, b: Vector3, h: float, c: Color, grossura := 0.18) -> void:
        var meio := (a + b) * 0.5
        var dist := Vector2(b.x - a.x, b.z - a.z).length()
        var mi := _box(pai, Vector3(grossura, h, dist + grossura), c, meio, Vector3.ZERO, true)
        mi.rotation.y = atan2(b.x - a.x, b.z - a.z)

# ---------- chão, mar e limite ----------

func _chao() -> void:
        var mi := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = R_ISLA
        cm.bottom_radius = R_ISLA + 12.0
        cm.height = 1.2
        cm.radial_segments = 40
        mi.mesh = cm
        mi.material_override = _mat(Color(0.38, 0.55, 0.32))
        mi.position = Vector3(0, -0.6, 0)
        add_child(mi)
        var sb := StaticBody3D.new()
        sb.collision_layer = 1
        var cs := CollisionShape3D.new()
        var sh := CylinderShape3D.new()
        sh.radius = R_ISLA
        sh.height = 1.2
        cs.shape = sh
        sb.add_child(cs)
        sb.position = Vector3(0, -0.6, 0)
        add_child(sb)
        # Anel de areia
        var torus := TorusMesh.new()
        torus.inner_radius = R_ISLA - 6.0
        torus.outer_radius = R_ISLA + 16.0
        var areia := MeshInstance3D.new()
        areia.mesh = torus
        areia.material_override = _mat(Color(0.86, 0.79, 0.58))
        areia.scale = Vector3(1, 0.10, 1)
        areia.position = Vector3(0, 0.02, 0)
        add_child(areia)

func _mar() -> void:
        var mi := MeshInstance3D.new()
        var pm := PlaneMesh.new()
        pm.size = Vector2(1100, 1100)
        mi.mesh = pm
        var sh := Shader.new()
        sh.code = """
shader_type spatial;
uniform vec3 cor_a : source_color = vec3(0.13, 0.38, 0.58);
uniform vec3 cor_b : source_color = vec3(0.22, 0.55, 0.72);
varying float ond;
void vertex() {
        vec3 w = VERTEX;
        ond = sin(w.x * 0.07 + TIME * 1.3) + sin(w.z * 0.09 + TIME * 0.8);
        w.y += ond * 0.15;
        VERTEX = w;
}
void fragment() {
        ALBEDO = mix(cor_a, cor_b, 0.5 + 0.5 * sin(ond * 2.2));
        ROUGHNESS = 0.30;
        SPECULAR = 0.5;
}
"""
        var sm := ShaderMaterial.new()
        sm.shader = sh
        mi.material_override = sm
        mi.position = Vector3(0, -0.45, 0)
        add_child(mi)

func _limite() -> void:
        var sb := StaticBody3D.new()
        sb.collision_layer = 1
        var cs := CollisionShape3D.new()
        var sh := CylinderShape3D.new()
        sh.radius = R_ISLA - 4.0
        sh.height = 40.0
        cs.shape = sh
        sb.add_child(cs)
        sb.position = Vector3(0, 20, 0)
        add_child(sb)

# ---------- POIs e estradas ----------

func _pois_e_estradas() -> void:
        pois.append({"nome": "Centro", "pos": Vector2(0, 0)})
        var nomes := ["Vila Norte", "Farol", "Porto Seco", "Granja", "Depósito", "Acampamento"]
        var angulos := [20.0, 80.0, 145.0, 205.0, 262.0, 320.0]
        for i in range(nomes.size()):
                var ang := deg_to_rad(angulos[i] + rng.randf_range(-6, 6))
                var r := rng.randf_range(100, 145)
                pois.append({"nome": nomes[i], "pos": Vector2(cos(ang) * r, sin(ang) * r)})
        # Estradas: centro -> cada POI, e anel entre vizinhos
        for i in range(1, pois.size()):
                var a: Vector2 = pois[0]["pos"]
                var b: Vector2 = pois[i]["pos"]
                roads.append([a, b])
        for i in range(1, pois.size()):
                var j := 1 + (i % (pois.size() - 1))
                var a2: Vector2 = pois[i]["pos"]
                var b2: Vector2 = pois[j]["pos"]
                if a2.distance_to(b2) > 10.0:
                        roads.append([a2, b2])
        for r in roads:
                _estrada(r[0], r[1])
        # Constrói os POIs
        for p in pois:
                var nome: String = p["nome"]
                var pos: Vector2 = p["pos"]
                if nome == "Centro":
                        _cidade(pos, 7, "centro")
                elif nome == "Farol":
                        _farol(pos)
                        _cidade(pos + Vector2(14, 10), 3, "vila")
                elif nome == "Depósito":
                        _deposito(pos)
                        _cidade(pos + Vector2(18, 0), 3, "vila")
                elif nome == "Porto Seco":
                        _containers(pos)
                        _cidade(pos + Vector2(16, 8), 4, "vila")
                elif nome == "Acampamento":
                        _acampamento(pos)
                        _cidade(pos + Vector2(15, -10), 2, "vila")
                else:
                        _cidade(pos, rng.randi_range(5, 7), "vila")

func _estrada(a: Vector2, b: Vector2) -> void:
        var meio := (a + b) * 0.5
        var dist := a.distance_to(b)
        var mi := MeshInstance3D.new()
        var pm := PlaneMesh.new()
        pm.size = Vector2(7.0, dist + 7.0)
        mi.mesh = pm
        mi.material_override = _mat(Color(0.30, 0.30, 0.33))
        mi.position = Vector3(meio.x, 0.05, meio.y)
        mi.rotation.y = atan2(b.x - a.x, b.y - a.y)
        add_child(mi)

func _cidade(centro: Vector2, n: int, estilo: String) -> void:
        for i in range(n):
                var ang := TAU * float(i) / float(n) + rng.randf_range(-0.25, 0.25)
                var r := rng.randf_range(7.0, 20.0)
                var pos := centro + Vector2(cos(ang) * r, sin(ang) * r)
                _casa(pos, centro, estilo)
        # loot espalhado na rua
        for i in range(2):
                var ang2 := rng.randf_range(0, TAU)
                var pos2 := centro + Vector2(cos(ang2) * rng.randf_range(3, 12), sin(ang2) * rng.randf_range(3, 12))
                loot_points.append(Vector3(pos2.x, 0.1, pos2.y))

func _casa(pos: Vector2, olhar_para: Vector2, estilo: String) -> void:
        var w := rng.randf_range(6.0, 9.0)
        var d := rng.randf_range(5.0, 8.0)
        var dois_andares := estilo == "centro" and rng.randf() < 0.4
        var h := 6.0 if dois_andares else 3.0
        var paleta_parede := [Color(0.90, 0.86, 0.76), Color(0.82, 0.66, 0.50), Color(0.72, 0.74, 0.70), Color(0.88, 0.78, 0.62), Color(0.78, 0.80, 0.84)]
        var paleta_teto := [Color(0.62, 0.28, 0.22), Color(0.45, 0.32, 0.24), Color(0.36, 0.44, 0.55), Color(0.50, 0.50, 0.52)]
        var c_parede: Color = paleta_parede[rng.randi() % paleta_parede.size()]
        var c_teto: Color = paleta_teto[rng.randi() % paleta_teto.size()]
        var grupo := Node3D.new()
        grupo.position = Vector3(pos.x, 0, pos.y)
        grupo.rotation.y = atan2(olhar_para.x - pos.x, olhar_para.y - pos.y) + PI * 0.5
        add_child(grupo)
        houses_pos.append(Vector3(pos.x, 0, pos.y))

        var hw := w * 0.5
        var hd := d * 0.5
        var door_w := 1.5
        # Parede fundo, esquerda, direita
        _parede(grupo, Vector3(-hw, 0, hd), Vector3(hw, 0, hd), h, c_parede)
        _parede(grupo, Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd), h, c_parede)
        _parede(grupo, Vector3(hw, 0, -hd), Vector3(hw, 0, hd), h, c_parede)
        # Parede da frente com porta (abertura central)
        var lado := (hw - door_w * 0.5)
        _parede(grupo, Vector3(-hw, 0, -hd), Vector3(-door_w * 0.5, 0, -hd), h, c_parede)
        _parede(grupo, Vector3(door_w * 0.5, 0, -hd), Vector3(hw, 0, -hd), h, c_parede)
        var top_h := maxf(h - 2.3, 0.6)
        var topo := _box(grupo, Vector3(door_w + 0.2, top_h, 0.18), c_parede, Vector3(0, 2.3 + top_h * 0.5, -hd), Vector3.ZERO, true)
        topo.rotation.y = 0
        # Janelas falsas (quads escuros)
        var c_janela := Color(0.18, 0.24, 0.30)
        _janela(grupo, Vector3(-hw + 0.02, 1.6, 0), PI * 0.5, c_janela)
        _janela(grupo, Vector3(hw - 0.02, 1.6, 0), -PI * 0.5, c_janela)
        _janela(grupo, Vector3(-w * 0.22, 1.6, hd - 0.02), 0, c_janela)
        _janela(grupo, Vector3(w * 0.22, 1.6, hd - 0.02), 0, c_janela)
        if dois_andares:
                _janela(grupo, Vector3(-hw + 0.02, 4.6, 0), PI * 0.5, c_janela)
                _janela(grupo, Vector3(hw - 0.02, 4.6, 0), -PI * 0.5, c_janela)
        # Telhado
        if rng.randf() < 0.65:
                var teto := _cil(grupo, 0.01, maxf(w, d) * 0.62, 1.4, c_teto, Vector3(0, h + 0.7, 0), 4)
                teto.rotation.y = PI * 0.25
        else:
                _box(grupo, Vector3(w + 0.6, 0.25, d + 0.6), c_teto, Vector3(0, h + 0.12, 0), Vector3.ZERO, false)
        # Loot dentro
        loot_points.append(grupo.to_global(Vector3(rng.randf_range(-1.5, 1.5), 0.1, rng.randf_range(-0.8, 1.2))))
        loot_points.append(grupo.to_global(Vector3(rng.randf_range(-2.5, 2.5), 0.1, 2.2)))

func _janela(pai: Node3D, pos: Vector3, ry: float, c: Color) -> void:
        var mi := MeshInstance3D.new()
        var pm := PlaneMesh.new()
        pm.size = Vector2(1.0, 1.1)
        mi.mesh = pm
        mi.material_override = _mat(c)
        mi.position = pos
        mi.rotation.y = ry
        pai.add_child(mi)

func _farol(pos: Vector2) -> void:
        var grupo := Node3D.new()
        grupo.position = Vector3(pos.x, 0, pos.y)
        add_child(grupo)
        # Torre listrada vermelho/branco (como no print)
        var torre := _cil(grupo, 1.7, 2.5, 17.0, Color(0.93, 0.92, 0.88), Vector3(0, 8.5, 0), 14, true)
        torre.set_meta("rot", 0)
        for i in range(3):
                _cil(grupo, 1.75 - i * 0.28, 1.85 - i * 0.28, 2.2, Color(0.80, 0.22, 0.18), Vector3(0, 3.5 + i * 4.5, 0), 14, false)
        # Sala da luz
        _cil(grupo, 1.2, 1.3, 1.0, Color(0.15, 0.18, 0.22), Vector3(0, 17.6, 0), 10)
        var luz := _cil(grupo, 0.8, 0.8, 0.9, Color(1.0, 0.9, 0.4), Vector3(0, 17.6, 0), 10, false)
        luz.material_override = _mat(Color(1.0, 0.9, 0.4), true)
        # Feixe girando
        _beam = MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.5, 0.35, 26.0)
        _beam.mesh = bm
        _beam.material_override = _mat(Color(1.0, 0.92, 0.55, 0.35), true, true)
        var bm_mat: StandardMaterial3D = _beam.material_override
        bm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        _beam.position = Vector3(0, 17.6, 0)
        grupo.add_child(_beam)
        # Cabana do faroleiro
        _casa(pos + Vector2(9, 6), pos, "vila")
        # Catavento (como no print)
        var pole := _cil(grupo, 0.06, 0.06, 5.0, Color(0.4, 0.4, 0.45), Vector3(-6, 2.5, -4), 6)
        var cat := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 0.05
        cm.bottom_radius = 0.28
        cm.height = 1.2
        cm.radial_segments = 8
        cat.mesh = cm
        cat.material_override = _mat(Color(0.95, 0.55, 0.15))
        cat.position = Vector3(-6, 4.6, -4)
        cat.rotation.z = PI * 0.5
        grupo.add_child(cat)
        for i in range(3):
                loot_points.append(grupo.to_global(Vector3(cos(i * 2.1) * 6.0, 0.1, sin(i * 2.1) * 6.0)))

func _deposito(pos: Vector2) -> void:
        var grupo := Node3D.new()
        grupo.position = Vector3(pos.x, 0, pos.y)
        grupo.rotation.y = rng.randf_range(0, TAU)
        add_child(grupo)
        var c := Color(0.55, 0.58, 0.62)
        var w := 14.0
        var d := 10.0
        var h := 6.0
        var hw := w * 0.5
        var hd := d * 0.5
        _parede(grupo, Vector3(-hw, 0, hd), Vector3(hw, 0, hd), h, c)
        _parede(grupo, Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd), h, c)
        _parede(grupo, Vector3(hw, 0, -hd), Vector3(hw, 0, hd), h, c)
        _parede(grupo, Vector3(-hw, 0, -hd), Vector3(-3.5, 0, -hd), h, c)
        _parede(grupo, Vector3(3.5, 0, -hd), Vector3(hw, 0, -hd), h, c)
        _box(grupo, Vector3(w + 0.8, 0.3, d + 0.8), Color(0.40, 0.44, 0.50), Vector3(0, h + 0.15, 0), Vector3.ZERO, false)
        # Caixas dentro
        for i in range(5):
                var bx := rng.randf_range(-hw + 1.5, hw - 1.5)
                var bz := rng.randf_range(-hd + 1.5, hd - 1.5)
                _box(grupo, Vector3(1.2, 1.2, 1.2), Color(0.62, 0.48, 0.30), Vector3(bx, 0.6, bz))
        for i in range(5):
                loot_points.append(grupo.to_global(Vector3(rng.randf_range(-hw + 2, hw - 2), 0.1, rng.randf_range(-hd + 2, hd - 2))))

func _containers(pos: Vector2) -> void:
        var cores := [Color(0.75, 0.25, 0.20), Color(0.22, 0.45, 0.72), Color(0.30, 0.62, 0.35), Color(0.85, 0.65, 0.18), Color(0.50, 0.30, 0.55)]
        var grupo := Node3D.new()
        grupo.position = Vector3(pos.x, 0, pos.y)
        add_child(grupo)
        for i in range(8):
                var cx := rng.randf_range(-10, 10)
                var cz := rng.randf_range(-10, 10)
                var rot := rng.randf_range(0, PI)
                var cor: Color = cores[rng.randi() % cores.size()]
                var empilhado := rng.randf() < 0.35
                var y := 1.3 + (2.6 if empilhado else 0.0)
                _box(grupo, Vector3(6.0, 2.6, 2.4), cor, Vector3(cx, y, cz), Vector3(0, rot, 0), true)
        # loot no meio dos containers
        for i in range(5):
                loot_points.append(grupo.to_global(Vector3(rng.randf_range(-9, 9), 0.1, rng.randf_range(-9, 9))))

func _acampamento(pos: Vector2) -> void:
        var grupo := Node3D.new()
        grupo.position = Vector3(pos.x, 0, pos.y)
        add_child(grupo)
        for i in range(5):
                var tx := rng.randf_range(-9, 9)
                var tz := rng.randf_range(-9, 9)
                var barraca := MeshInstance3D.new()
                var pm := PrismMesh.new()
                pm.size = Vector3(3.2, 2.2, 3.4)
                barraca.mesh = pm
                var verde := [Color(0.30, 0.42, 0.28), Color(0.45, 0.38, 0.26)]
                barraca.material_override = _mat(verde[rng.randi() % verde.size()])
                barraca.position = Vector3(tx, 1.1, tz)
                barraca.rotation.y = rng.randf_range(0, TAU)
                grupo.add_child(barraca)
        for i in range(3):
                _box(grupo, Vector3(1.0, 1.0, 1.0), Color(0.62, 0.48, 0.30), Vector3(rng.randf_range(-6, 6), 0.5, rng.randf_range(-6, 6)))
        for i in range(4):
                loot_points.append(grupo.to_global(Vector3(rng.randf_range(-8, 8), 0.1, rng.randf_range(-8, 8))))

# ---------- vegetação / pedras / grama ----------

func _pos_valida(p: Vector2, margem := 8.0) -> bool:
        if p.length() > R_ISLA - 10.0:
                return false
        for h in houses_pos:
                if Vector2(h.x, h.z).distance_to(p) < 9.0:
                        return false
        for poi in pois:
                if (poi["pos"] as Vector2).distance_to(p) < 13.0:
                        return false
        for r in roads:
                if _dist_ponto_segmento(p, r[0], r[1]) < margem:
                        return false
        return true

func _dist_ponto_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
        var ab := b - a
        var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
        return p.distance_to(a + ab * t)

func _multimesh(mesh: Mesh, n: int) -> MultiMesh:
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = mesh
        mm.instance_count = n
        return mm

func _vegetacao() -> void:
        var n_arvores := 220 if qualidade >= 1 else 110
        var troncos := []
        var copas_pine := []
        var copas_bola := []
        var copas_palm := []
        var tentados := 0
        while troncos.size() < n_arvores and tentados < n_arvores * 6:
                tentados += 1
                var ang := rng.randf_range(0, TAU)
                var r := rng.randf_range(12.0, R_ISLA - 14.0)
                var p := Vector2(cos(ang) * r, sin(ang) * r)
                if not _pos_valida(p):
                        continue
                var y := rng.randf_range(0.85, 1.15)
                var esc := rng.randf_range(0.8, 1.4)
                var base := Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis.from_euler(Vector3(0, 0, rng.randf_range(-0.06, 0.06))).scaled(Vector3(esc, esc, esc)), Vector3(p.x, 0, p.y))
                troncos.append(base)
                var tipo := rng.randf()
                if tipo < 0.45:
                        copas_pine.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), Vector3(p.x, y + 1.6, p.y)))
                elif tipo < 0.85:
                        copas_bola.append(Transform3D(Basis(), Vector3(p.x, y + 1.3, p.y)))
                else:
                        copas_palm.append(Transform3D(Basis(), Vector3(p.x, y + 1.4, p.y)))
        # Troncos
        var mm_t := _multimesh(_cilindro_mesh(0.17, 0.22, 1.9, Color(0.40, 0.30, 0.20)), troncos.size())
        for i in range(troncos.size()):
                mm_t.set_instance_transform(i, troncos[i])
        var node_t := MultiMeshInstance3D.new()
        node_t.multimesh = mm_t
        add_child(node_t)
        # Copas pinheiro
        if copas_pine.size() > 0:
                var mm_p := _multimesh(_cone_mesh(1.4, 2.8, Color(0.20, 0.38, 0.22)), copas_pine.size())
                for i in range(copas_pine.size()):
                        mm_p.set_instance_transform(i, copas_pine[i])
                var node_p := MultiMeshInstance3D.new()
                node_p.multimesh = mm_p
                add_child(node_p)
        # Copas redondas
        if copas_bola.size() > 0:
                var mm_b := _multimesh(_bola_mesh(1.35, 1.9, Color(0.30, 0.52, 0.26)), copas_bola.size())
                for i in range(copas_bola.size()):
                        mm_b.set_instance_transform(i, copas_bola[i])
                var node_b := MultiMeshInstance3D.new()
                node_b.multimesh = mm_b
                add_child(node_b)
        # Copas de palmeira (na beira da praia)
        if copas_palm.size() > 0:
                var mm_pl := _multimesh(_cone_mesh(1.9, 0.9, Color(0.35, 0.58, 0.28)), copas_palm.size())
                for i in range(copas_palm.size()):
                        mm_pl.set_instance_transform(i, copas_palm[i])
                var node_pl := MultiMeshInstance3D.new()
                node_pl.multimesh = mm_pl
                add_child(node_pl)
        # Pedras
        var pedras := []
        tentados = 0
        while pedras.size() < 45 and tentados < 300:
                tentados += 1
                var ang := rng.randf_range(0, TAU)
                var r := rng.randf_range(10.0, R_ISLA - 12.0)
                var p := Vector2(cos(ang) * r, sin(ang) * r)
                if not _pos_valida(p):
                        continue
                var esc := rng.randf_range(0.5, 1.6)
                pedras.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(esc, esc * 0.6, esc)), Vector3(p.x, 0.15 * esc, p.y)))
        if pedras.size() > 0:
                var mm_r := _multimesh(_bola_mesh(1.0, 1.0, Color(0.52, 0.52, 0.54)), pedras.size())
                for i in range(pedras.size()):
                        mm_r.set_instance_transform(i, pedras[i])
                var node_r := MultiMeshInstance3D.new()
                node_r.multimesh = mm_r
                add_child(node_r)
        # Arbustos
        var bushez := []
        tentados = 0
        while bushez.size() < 70 and tentados < 300:
                tentados += 1
                var ang := rng.randf_range(0, TAU)
                var r := rng.randf_range(8.0, R_ISLA - 12.0)
                var p := Vector2(cos(ang) * r, sin(ang) * r)
                if not _pos_valida(p, 6.0):
                        continue
                var esc := rng.randf_range(0.5, 1.1)
                bushez.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(esc, esc * 0.7, esc)), Vector3(p.x, 0.3 * esc, p.y)))
        if bushez.size() > 0:
                var mm_bu := _multimesh(_bola_mesh(0.9, 1.0, Color(0.26, 0.44, 0.24)), bushez.size())
                for i in range(bushez.size()):
                        mm_bu.set_instance_transform(i, bushez[i])
                var node_bu := MultiMeshInstance3D.new()
                node_bu.multimesh = mm_bu
                add_child(node_bu)
        # Grama (qualidade média/alta)
        if qualidade >= 1:
                var n_grama := 900 if qualidade >= 2 else 400
                var pm := PlaneMesh.new()
                pm.size = Vector2(0.45, 0.75)
                _grass_mm = MultiMesh.new()
                _grass_mm.transform_format = MultiMesh.TRANSFORM_3D
                _grass_mm.mesh = pm
                _grass_mm.use_colors = true
                _grass_mm.instance_count = n_grama
                var tons := [Color(0.42, 0.62, 0.30), Color(0.50, 0.68, 0.34), Color(0.36, 0.56, 0.28)]
                for i in range(n_grama):
                        var ang := rng.randf_range(0, TAU)
                        var r := rng.randf_range(5.0, R_ISLA - 8.0)
                        var p := Vector2(cos(ang) * r, sin(ang) * r)
                        var b := Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3(1, 0, 0), PI * 0.5)
                        _grass_mm.set_instance_transform(i, Transform3D(b, Vector3(p.x, 0.35, p.y)))
                        _grass_mm.set_instance_color(i, tons[rng.randi() % tons.size()])
                _grass_node = MultiMeshInstance3D.new()
                _grass_node.multimesh = _grass_mm
                var gm := _mat(Color.WHITE)
                gm.vertex_color_use_as_albedo = true
                _grass_node.material_override = gm
                add_child(_grass_node)

func _cilindro_mesh(r_top: float, r_bot: float, h: float, c: Color) -> Mesh:
        var m := CylinderMesh.new()
        m.top_radius = r_top
        m.bottom_radius = r_bot
        m.height = h
        m.radial_segments = 7
        m.rings = 1
        return _com_mat(m, c)

func _cone_mesh(r: float, h: float, c: Color) -> Mesh:
        var m := CylinderMesh.new()
        m.top_radius = 0.01
        m.bottom_radius = r
        m.height = h
        m.radial_segments = 8
        m.rings = 1
        return _com_mat(m, c)

func _bola_mesh(r: float, h: float, c: Color) -> Mesh:
        var m := SphereMesh.new()
        m.radius = r
        m.height = h
        m.radial_segments = 10
        m.rings = 5
        return _com_mat(m, c)

func _com_mat(m: Mesh, c: Color) -> Mesh:
        # Guarda material junto do mesh via meta para reuso simples
        if not _mats.has(c.to_html()):
                _mats[c.to_html()] = _mat(c)
        return m

func set_grass_visible(v: bool) -> void:
        if _grass_node != null:
                _grass_node.visible = v

func _loot_extra() -> void:
        # Loot espalhado perto das estradas
        var n := 26
        var tentados := 0
        while loot_points.size() < _min_alvo() and tentados < n * 8:
                tentados += 1
                var r: Array = roads[rng.randi() % roads.size()]
                var t := rng.randf_range(0.15, 0.85)
                var p: Vector2 = r[0].lerp(r[1], t)
                var off := Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
                p += off
                if p.length() > R_ISLA - 12.0:
                        continue
                loot_points.append(Vector3(p.x, 0.1, p.y))

func _min_alvo() -> int:
        return 140

func _process(delta: float) -> void:
        if _beam != null:
                _beam.rotation.y += delta * 0.8
