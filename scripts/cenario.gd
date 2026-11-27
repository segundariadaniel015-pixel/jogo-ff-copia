extends Node3D

func _ready() -> void:
    var total := Modelos.listar("mapa_glb", ".glb").size()
    for i in range(mini(5, total)):
        var mi := MeshInstance3D.new()
        add_child(mi)
        Modelos.aplicar(mi, "mapa_glb", i, 6.0)
        mi.position = Vector3(-20.0 + i * 13.0, 0.0, -18.0 + (i % 2) * 10.0)
