extends Node3D
## Gera o mapa do jogo: terreno, ruas, 4 POIs com prédios, árvores, rochas,
## carros e caixas de loot. Tudo com seed fixa (mapa sempre igual).

const TAM_MAPA := 320.0
const TILE_RUA := 12.0
const NOME_POIS := ["Vila Aurora", "Centro", "Porto Seco", "Fazenda Velha"]

var rng := RandomNumberGenerator.new()

func _ready() -> void:
        add_to_group("cenario")
        rng.seed = 2026
        _gerar_terreno()
        _gerar_ruas()
        _gerar_pois()
        _gerar_vegetacao()
        _gerar_carros()
        _gerar_loot()

## ---------------- TERRENO ----------------
func _gerar_terreno() -> void:
        var plane := PlaneMesh.new()
        plane.size = Vector2(TAM_MAPA, TAM_MAPA)
        plane.subdivide_width = 48
        plane.subdivide_depth = 48
        var mi := MeshInstance3D.new()
        mi.name = "Terreno"
        ## relevo suave, achatado perto dos POIs
        var md: Array = plane.get_mesh_arrays()
        var verts := PackedVector3Array(md[Mesh.ARRAY_VERTEX])
        var noise := FastNoiseLite.new()
        noise.seed = 11
        noise.frequency = 0.012
        for i in range(verts.size()):
                var v := verts[i]
                var perto := _distancia_para_poi(v)
                var h := noise.get_noise_2d(v.x * 2.0, v.y * 2.0) * 6.0
                var fator := clampf((perto - 22.0) / 30.0, 0.0, 1.0)
                v.y = h * fator
                verts[i] = v
        md[Mesh.ARRAY_VERTEX] = verts
        var am := ArrayMesh.new()
        am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, md)
        mi.mesh = am
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.38, 0.62, 0.3)
        mat.roughness = 1.0
        mi.material_override = mat
        add_child(mi)
        var col := StaticBody3D.new()
        var cs := CollisionShape3D.new()
        var shape := ConcavePolygonShape3D.new()
        shape.set_faces(_faces(verts, md[Mesh.ARRAY_INDEX]))
        cs.shape = shape
        col.add_child(cs)
        mi.add_child(col)

func _faces(verts: PackedVector3Array, idx: PackedInt32Array) -> PackedVector3Array:
        var out := PackedVector3Array()
        for i in range(0, idx.size(), 3):
                out.append(verts[idx[i]])
                out.append(verts[idx[i + 1]])
                out.append(verts[idx[i + 2]])
        return out

const POS_POIS: Array[Vector2] = [Vector2(-95, -85), Vector2(0, 0), Vector2(95, 90), Vector2(100, -95)]

func _distancia_para_poi(p: Vector3) -> float:
        var melhor := 999.0
        for poi in POS_POIS:
                var d := Vector2(p.x - poi.x, p.z - poi.y).length()
                melhor = minf(melhor, d)
        return melhor

## ---------------- RUAS ----------------
func _gerar_ruas() -> void:
        ## cruz central: linha X e linha Z passando pelos POIs
        var linhas_z := [0.0, -85.0, 90.0]
        var linhas_x := [0.0, -95.0, 100.0]
        for z in linhas_z:
                var x := -TAM_MAPA * 0.5 + TILE_RUA * 0.5
                while x < TAM_MAPA * 0.5:
                        _colocar_rua(Vector3(x, 0.02, z), 0.0)
                        x += TILE_RUA
        for x in linhas_x:
                var z := -TAM_MAPA * 0.5 + TILE_RUA * 0.5
                while z < TAM_MAPA * 0.5:
                        _colocar_rua(Vector3(x, 0.02, z), PI * 0.5)
                        z += TILE_RUA

func _colocar_rua(pos: Vector3, giro: float) -> void:
        var mi := Node3D.new()
        add_child(mi)
        mi.position = pos
        mi.rotation.y = giro
        Modelos.aplicar_por_nome(mi, "ruas", "Street_Straight.fbx", TILE_RUA)

## ---------------- POIs ----------------
func _gerar_pois() -> void:
        for i in range(POS_POIS.size()):
                var poi := POS_POIS[i]
                var base := Vector3(poi.x, 0.0, poi.y)
                match i:
                        0: _poi_vila(base)
                        1: _poi_centro(base)
                        2: _poi_porto(base)
                        3: _poi_fazenda(base)
                _gerar_arvores_poi(base, 6)

func _poi_vila(base: Vector3) -> void:
        var nomes := ["1Story_Mat.fbx", "2Story_Mat.fbx", "2Story_GableRoof_Mat.fbx", "2Story_Balcony_Mat.fbx", "1Story_GableRoof_Mat.fbx"]
        var off := [Vector2(-18, -14), Vector2(-6, -18), Vector2(8, -16), Vector2(-20, 4), Vector2(-4, 6), Vector2(10, 8), Vector2(-16, 18), Vector2(6, 20)]
        for i in range(off.size()):
                _predio(nomes[i % nomes.size()], base + Vector3(off[i].x, 0, off[i].y), 10.0 + float(i % 3) * 2.0, rng.randf_range(0, TAU))

func _poi_centro(base: Vector3) -> void:
        var nomes := ["Building1_Large.fbx", "Building2_Large.fbx", "Building3_Big.fbx", "Building4.fbx"]
        var off := [Vector2(-16, -16), Vector2(14, -14), Vector2(-14, 14), Vector2(16, 16)]
        for i in range(off.size()):
                _predio(nomes[i % nomes.size()], base + Vector3(off[i].x, 0, off[i].y), 26.0, rng.randf_range(-0.1, 0.1))
        for i in range(4):
                var postes := Node3D.new()
                add_child(postes)
                postes.position = base + Vector3(cos(TAU * 0.25 * i) * 24.0, 0, sin(TAU * 0.25 * i) * 24.0)
                Modelos.aplicar_por_nome(postes, "ruas", "Streetlight_Single.fbx", 7.0)

func _poi_porto(base: Vector3) -> void:
        var nomes := ["2Story_Wide_Mat.fbx", "2Story_Slim_Mat.fbx", "2Story_Columns_Mat.fbx", "2Story_Sign_Mat.fbx"]
        var off := [Vector2(-20, -18), Vector2(-2, -20), Vector2(16, -14), Vector2(-18, 8), Vector2(2, 10), Vector2(18, 12)]
        for i in range(off.size()):
                _predio(nomes[i % nomes.size()], base + Vector3(off[i].x, 0, off[i].y), 11.0, rng.randf_range(-0.15, 0.15))

func _poi_fazenda(base: Vector3) -> void:
        var nomes := ["1Story_Mat.fbx", "1Story_GableRoof_Mat.fbx", "2Story_Double_Mat.fbx", "2Story_Mat.fbx"]
        var off := [Vector2(-16, -12), Vector2(4, -18), Vector2(18, -4), Vector2(-10, 10), Vector2(12, 16)]
        for i in range(off.size()):
                _predio(nomes[i % nomes.size()], base + Vector3(off[i].x, 0, off[i].y), 12.0, rng.randf_range(-0.3, 0.3))

func _predio(nome: String, pos: Vector3, tamanho: float, giro: float) -> void:
        var holder := Node3D.new()
        add_child(holder)
        holder.position = pos
        holder.rotation.y = giro
        var inst := Modelos.aplicar_por_nome(holder, "predios", nome, tamanho)
        if inst == null:
                holder.set_meta("sem_modelo", true)
                return
        ## colisão simples: caixa em volta do modelo
        await get_tree().process_frame
        var aabb := _aabb_de(holder)
        if aabb.size.length() > 0.01:
                var col := StaticBody3D.new()
                var cs := CollisionShape3D.new()
                var box := BoxShape3D.new()
                box.size = Vector3(aabb.size.x, aabb.size.y, aabb.size.z)
                cs.shape = box
                col.position = Vector3(0, box.size.y * 0.5, 0)
                col.add_child(cs)
                holder.add_child(col)

func _aabb_de(no: Node3D) -> AABB:
        var aabb := AABB()
        var primeira := true
        for m in no.find_children("*", "MeshInstance3D", true, false):
                var a := (m as MeshInstance3D).transform * (m as MeshInstance3D).get_aabb()
                if primeira:
                        aabb = a
                        primeira = false
                else:
                        aabb = aabb.merge(a)
        return aabb

func _gerar_arvores_poi(base: Vector3, qtd: int) -> void:
        for i in range(qtd):
                var ang := rng.randf_range(0, TAU)
                var dist := rng.randf_range(26.0, 42.0)
                _arvore(base + Vector3(cos(ang) * dist, 0, sin(ang) * dist))

## ---------------- VEGETAÇÃO ----------------
const ARVORES := ["CommonTree_1.fbx", "CommonTree_3.fbx", "PineTree_1.fbx", "PineTree_3.fbx", "PalmTree_2.fbx", "BirchTree_1.fbx"]

func _gerar_vegetacao() -> void:
        var tentativas := 220
        var colocadas := 0
        while tentativas > 0 and colocadas < 90:
                tentativas -= 1
                var pos := Vector3(rng.randf_range(-150, 150), 0, rng.randf_range(-150, 150))
                if _distancia_para_poi(pos) < 24.0:
                        continue
                if absf(pos.x) < 8.0 or absf(pos.z) < 8.0:
                        continue
                _arvore(pos)
                colocadas += 1
        for i in range(30):
                var pos := Vector3(rng.randf_range(-150, 150), 0, rng.randf_range(-150, 150))
                if _distancia_para_poi(pos) < 20.0:
                        continue
                var r := Node3D.new()
                add_child(r)
                r.position = pos
                var nomes := ["Rock_2.fbx", "Rock_Moss_3.fbx", "Bush_1.fbx", "BushBerries_1.fbx"]
                Modelos.aplicar_por_nome(r, "natureza", nomes[rng.randi() % nomes.size()], rng.randf_range(0.6, 1.6))

func _arvore(pos: Vector3) -> void:
        var r := Node3D.new()
        add_child(r)
        r.position = pos
        Modelos.aplicar_por_nome(r, "natureza", ARVORES[rng.randi() % ARVORES.size()], rng.randf_range(5.0, 9.0))
        var col := StaticBody3D.new()
        var cs := CollisionShape3D.new()
        var cyl := CylinderShape3D.new()
        cyl.radius = 0.45
        cyl.height = 6.0
        cs.shape = cyl
        col.position = Vector3(0, 3.0, 0)
        col.add_child(cs)
        r.add_child(col)

## ---------------- CARROS ----------------
const CARROS := ["NormalCar1.fbx", "NormalCar2.fbx", "SUV.fbx", "Taxi.fbx", "SportsCar.fbx"]

func _gerar_carros() -> void:
        for i in range(14):
                var ang := rng.randf_range(0, TAU)
                var dist := rng.randf_range(20.0, 40.0)
                var poi := POS_POIS[i % POS_POIS.size()]
                var pos := Vector3(poi.x, 0, poi.y) + Vector3(cos(ang) * dist, 0, sin(ang) * dist)
                var r := Node3D.new()
                add_child(r)
                r.position = pos
                r.rotation.y = rng.randf_range(0, TAU)
                Modelos.aplicar_por_nome(r, "carros", CARROS[i % CARROS.size()], 4.2)
                var col := StaticBody3D.new()
                var cs := CollisionShape3D.new()
                var box := BoxShape3D.new()
                box.size = Vector3(1.8, 1.3, 4.0)
                cs.shape = box
                col.position = Vector3(0, 0.65, 0)
                col.add_child(cs)
                r.add_child(col)

## ---------------- LOOT ----------------

func _gerar_loot() -> void:
        for i in range(POS_POIS.size()):
                var poi := POS_POIS[i]
                for j in range(6):
                        var pos := Vector3(poi.x, 0, poi.y) + Vector3(rng.randf_range(-18, 18), 0.6, rng.randf_range(-18, 18))
                        criar_loot(pos)
        for i in range(14):
                var pos := Vector3(rng.randf_range(-130, 130), 0.6, rng.randf_range(-130, 130))
                if _distancia_para_poi(pos) < 16.0:
                        continue
                criar_loot(pos)

func criar_loot(pos: Vector3) -> void:
        var l := Area3D.new()
        l.set_script(load("res://scripts/loot.gd"))
        var cs := CollisionShape3D.new()
        var esfera := SphereShape3D.new()
        esfera.radius = 1.2
        cs.shape = esfera
        l.add_child(cs)
        var malha := Node3D.new()
        malha.name = "Malha"
        l.add_child(malha)
        var dado := rng.randf()
        if dado < 0.32:
                l.tipo = "medkit"
        elif dado < 0.52:
                l.tipo = "municao"
        elif dado < 0.68:
                l.tipo = "escudo"
        else:
                l.tipo = "arma"
                l.chave_arma = Armas.aleatoria_excluindo([])
        l.position = pos
        add_child(l)

## ---------------- API para bots ----------------
func ponto_de_interesse() -> Vector3:
        var poi := POS_POIS[rng.randi() % POS_POIS.size()]
        return Vector3(poi.x + rng.randf_range(-14, 14), 0.0, poi.y + rng.randf_range(-14, 14))
