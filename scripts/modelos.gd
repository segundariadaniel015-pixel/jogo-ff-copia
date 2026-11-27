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
    var nomes := listar(pasta, ".glb")
    if nomes.is_empty():
        return
    var cena := load("res://assets/modelos/" + pasta + "/" + nomes[indice % nomes.size()]) as PackedScene
    if cena == null:
        return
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
