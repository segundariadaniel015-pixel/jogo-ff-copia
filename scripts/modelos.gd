extends Node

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

func aplicar(mi: MeshInstance3D, pasta: String, indice: int, tamanho: float) -> void:
    if mi == null:
        return
    var meshes := listar(pasta, ".obj")
    if meshes.is_empty():
        return
    var m := load("res://assets/modelos/" + pasta + "/" + meshes[indice % meshes.size()])
    if m == null:
        return
    mi.mesh = m
    var mat := StandardMaterial3D.new()
    mat.cull_mode = 2
    var texs := listar(pasta, ".png")
    if not texs.is_empty():
        var t := load("res://assets/modelos/" + pasta + "/" + texs[indice % texs.size()])
        if t != null:
            mat.albedo_texture = t
    mi.material_override = mat
    var bb := m.get_aabb().size
    var h := maxf(bb.x, maxf(bb.y, bb.z))
    if h > 0.001:
        var s := tamanho / h
        mi.scale = Vector3(s, s, s)
