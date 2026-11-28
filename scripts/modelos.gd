extends Node
## Carregador de modelos (FBX/GLB) e sistema de skins.

const PASTA_ARMAZEM := "res://assets/"

var _cache := {}

func listar(pasta: String, ext: String) -> PackedStringArray:
        var nomes := PackedStringArray()
        var dir := DirAccess.open(PASTA_ARMAZEM + pasta)
        if dir == null:
                return nomes
        dir.list_dir_begin()
        var n := dir.get_next()
        while n != "":
                if not dir.current_is_dir() and n.to_lower().ends_with(ext):
                        nomes.append(n)
                n = dir.get_next()
        nomes.sort()
        return nomes

func cena(caminho: String) -> PackedScene:
        if _cache.has(caminho):
                return _cache[caminho]
        var c := load(caminho) as PackedScene
        if c != null:
                _cache[caminho] = c
        return c

## Aplica um modelo dentro de um MeshInstance3D/Node3D, normalizando a maior
## dimensao da AABB para `tamanho` metros. Retorna a instancia criada (ou null).
func aplicar(alvo: Node3D, pasta: String, indice: int, tamanho: float, fim: String = ".fbx", normalizar: bool = true) -> Node3D:
        if alvo == null:
                return null
        var nomes := listar(pasta, fim)
        if nomes.is_empty():
                return null
        var nome := nomes[indice % nomes.size()]
        return aplicar_por_nome(alvo, pasta, nome, tamanho, normalizar)

func aplicar_por_nome(alvo: Node3D, pasta: String, nome: String, tamanho: float, normalizar: bool = true) -> Node3D:
        if alvo == null:
                return null
        var cena_inst := cena(PASTA_ARMAZEM + pasta + "/" + nome)
        if cena_inst == null:
                return null
        _limpar_filhos(alvo)
        var inst := cena_inst.instantiate()
        if normalizar:
                var aabb := _aabb_total(inst)
                if aabb.size.length() > 0.0001:
                        var maior := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
                        if maior > 0.001:
                                inst.scale = Vector3.ONE * (tamanho / maior)
        inst.name = "Modelo"
        alvo.add_child(inst)
        return inst

func _limpar_filhos(alvo: Node3D) -> void:
        for c in alvo.get_children():
                if c is Node3D:
                        c.queue_free()

func _aabb_total(no: Node3D) -> AABB:
        var aabb := AABB()
        var primeira := true
        for m in no.find_children("*", "MeshInstance3D", true, false):
                var m3 := m as MeshInstance3D
                var a := m3.transform * m3.get_aabb()
                if primeira:
                        aabb = a
                        primeira = false
                else:
                        aabb = aabb.merge(a)
        return aabb

## ---------- SKINS ----------
## Cada skin: [cor roupa, cor calca, cor pele, cor cabelo]
const SKINS := [
        [Color(0.85, 0.25, 0.2), Color(0.2, 0.24, 0.32), Color(0.98, 0.8, 0.68), Color(0.15, 0.12, 0.1)],  # Vermelho
        [Color(0.2, 0.55, 0.9), Color(0.16, 0.18, 0.22), Color(0.45, 0.3, 0.2), Color(0.1, 0.08, 0.07)],   # Azul
        [Color(0.95, 0.75, 0.2), Color(0.25, 0.25, 0.2), Color(0.98, 0.8, 0.68), Color(0.5, 0.35, 0.15)],  # Amarelo
        [Color(0.2, 0.7, 0.4), Color(0.24, 0.3, 0.2), Color(0.9, 0.72, 0.6), Color(0.2, 0.15, 0.1)],       # Verde
        [Color(0.6, 0.35, 0.75), Color(0.2, 0.2, 0.25), Color(0.45, 0.3, 0.2), Color(0.12, 0.1, 0.09)],    # Roxo
        [Color(0.35, 0.36, 0.4), Color(0.18, 0.18, 0.2), Color(0.98, 0.8, 0.68), Color(0.85, 0.8, 0.7)],   # Tático
]

func aplicar_skin(no: Node3D, indice: int) -> void:
        if no == null:
                return
        var skin: Array = SKINS[indice % SKINS.size()]
        var meshes := no.find_children("*", "MeshInstance3D", true, false)
        for m in meshes:
                var mi := m as MeshInstance3D
                var base := mi.mesh
                if base == null:
                        continue
                var superficies := base.get_surface_count()
                for s in range(superficies):
                        var mat := StandardMaterial3D.new()
                        var nome_surf := ""
                        if base is ArrayMesh:
                                nome_surf = base.surface_get_name(s)
                        var n := nome_surf.to_lower()
                        if n.contains("skin") or n.contains("pele") or n.contains("face") or n.contains("head"):
                                mat.albedo_color = skin[2]
                        elif n.contains("leg") or n.contains("pants") or n.contains("shoe") or n.contains("bot"):
                                mat.albedo_color = skin[1]
                        elif n.contains("hair") or n.contains("cabelo"):
                                mat.albedo_color = skin[3]
                        else:
                                mat.albedo_color = skin[0]
                        mat.roughness = 0.85
                        mi.set_surface_override_material(s, mat)
