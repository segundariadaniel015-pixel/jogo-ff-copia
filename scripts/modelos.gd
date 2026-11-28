extends Node
# Autoload Modelos — aplica os modelos .glb nas malhas dos nós em tempo de execução

func listar(pasta: String, ext: String) -> PackedStringArray:
    var nomes := PackedStringArray()
    var dir := DirAccess.open("res://assets/modelos/" + pasta)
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

# Substitui a malha de "mi" pelo modelo de índice "indice" da pasta,
# escalando para que a maior dimensão fique com o tamanho pedido.
# Aceita MeshInstance3D (limpa a malha original) ou Node3D qualquer.
# Retorna a instância adicionada (ou null se falhou).
func aplicar(mi: Node3D, pasta: String, indice: int, tamanho: float) -> Node3D:
    if mi == null:
        return null
    var nomes := listar(pasta, ".glb")
    if nomes.is_empty():
        return null
    var cena := load("res://assets/modelos/" + pasta + "/" + nomes[indice % nomes.size()]) as PackedScene
    if cena == null:
        return null
    if mi is MeshInstance3D:
        mi.mesh = null
    for c in mi.get_children():
        if c.name.begins_with("GLB_"):
            c.queue_free()
    var inst := cena.instantiate()
    inst.name = "GLB_" + pasta
    var aabb := AABB()
    var primeira := true
    for m in inst.find_children("*", "MeshInstance3D", true, false):
        var m3 := m as MeshInstance3D
        var a := m3.transform * m3.get_aabb()
        if primeira:
            aabb = a
            primeira = false
        else:
            aabb = aabb.merge(a)
    if not primeira:
        var h := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
        if h > 0.001:
            var s := tamanho / h
            inst.scale = Vector3(s, s, s)
    mi.add_child(inst)
    return inst

# Adiciona colisão estática a todos os meshes de um modelo aplicado
# (usada no cenário: prédios e árvores bloqueiam tiros e movimentação)
func adicionar_colisao(raiz: Node3D) -> void:
    for m in raiz.find_children("*", "MeshInstance3D", true, false):
        var m3 := m as MeshInstance3D
        if m3.mesh == null:
            continue
        var shape := m3.mesh.create_trimesh_shape()
        if shape == null:
            continue
        var corpo := StaticBody3D.new()
        m3.add_child(corpo)
        var forma := CollisionShape3D.new()
        forma.shape = shape
        corpo.add_child(forma)
